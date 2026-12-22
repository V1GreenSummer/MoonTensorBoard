///|
priv struct Background {
  queue : @aqueue.Queue[Job]
  ack : @aqueue.Queue[Error?]
  owner : SummaryWriter
  uri : String?
  destination : @storage.Destination?
  mut front : EventWriter
  mut active : Bool
  buffer : Buffer
}

///|
priv enum Job {
  Write(Bytes)
  OpenSeries(String)
  Series(String, Bytes)
  Raw(Bytes)
  Reset
  Sync
  Finish
}

///|
/// The front stream lock serializes requests. Never leave an unmatched
/// acknowledgement behind when a producer is cancelled.
async fn Background::request(self : Background, job : Job) -> Unit nocancel {
  @async.protect_from_cancel() <| () => {
    self.queue.put(job)
    if self.ack.get() is Some(error) {
      raise error
    }
  }
}

///|
/// Drain the bounded queue before returning. The worker owns the file and
/// a flush request is acknowledged only after all preceding writes are synced.
pub async fn with_writer(
  logdir : String,
  body : async (SummaryWriter) -> Unit,
  max_queue~ : Int32 = 10,
  flush_secs~ : Int32 = 120,
  flush_interval? : Double,
  filename_suffix~ : String = "",
  purge_step? : Int64,
  write_to_disk~ : Bool = true,
) -> Unit {
  let interval = queue_interval(
    max_queue,
    flush_interval.unwrap_or(flush_secs.to_double()),
  )
  if write_to_disk && logdir.contains("://") {
    with_remote_run(
      logdir, body, max_queue, interval, filename_suffix, purge_step, false,
    )
    return
  }
  let w = SummaryWriter::create(
    logdir,
    filename_suffix~,
    purge_step?,
    write_to_disk~,
  )
  run_background(w, body, max_queue, interval)
}

///|
/// Scoped tensorboardX writer. Small records are buffered until the timer,
/// flush barrier, size limit or scope exit.
pub async fn with_open(
  body : async (SummaryWriter) -> Unit,
  log_dir? : String,
  comment~ : String = "",
  max_queue~ : Int32 = 10,
  flush_secs~ : Int32 = 120,
  flush_interval? : Double,
  filename_suffix~ : String = "",
  purge_step? : Int64,
  write_to_disk~ : Bool = true,
) -> Unit {
  let interval = compat_interval(
    flush_interval.unwrap_or(flush_secs.to_double()),
  )
  if write_to_disk && log_dir is Some(uri) && uri.contains("://") {
    with_remote_run(
      uri, body, max_queue, interval, filename_suffix, purge_step, true,
    )
    return
  }
  let dir = resolve_logdir(log_dir, comment)
  let buffer = Buffer()
  let w = buffered_writer(
    dir, filename_suffix, purge_step, write_to_disk, buffer,
  )
  run_background(w, body, max_queue, interval, buffer~)
}

///|
// The header belongs to the same buffered stream as the first data records.
async fn buffered_writer(
  dir : String,
  suffix : String,
  purge_step : Int64?,
  disk : Bool,
  buffer : Buffer,
) -> SummaryWriter {
  let stream = EventWriter::start(
    dir,
    filename_suffix=suffix,
    purge_step?,
    write_to_disk=disk,
    buffer~,
  )
  { ..writer_from_stream(dir, stream), tensorboardx: true, purge_step, }
}

///|
async fn with_remote_run(
  uri : String,
  body : async (SummaryWriter) -> Unit,
  max_queue : Int32,
  interval_ms : Int32,
  filename_suffix : String,
  purge_step : Int64?,
  compat : Bool,
) -> Unit {
  let destination = @storage.Destination::for_run(uri)
  let dir = @fs.tmpdir(prefix="moontensorboard")
  let mut retain = false
  defer (if !retain { @fs.remove(dir, recursive=true) })
  try {
    let buffer = Buffer()
    let w = if compat {
      buffered_writer(dir, filename_suffix, purge_step, true, buffer)
    } else {
      SummaryWriter::create(dir, filename_suffix~, purge_step?)
    }
    run_background(w, body, max_queue, interval_ms, destination~, uri~, buffer~)
    retain = !w.failed_assets.is_empty()
  } catch {
    err => {
      retain = true
      raise RemoteError::StagedWriteFailed(dir, err)
    }
  }
}

///|
fn compat_interval(seconds : Double) -> Int32 raise LogError {
  guard seconds.is_finite() else {
    raise LogError::Invalid("invalid flush interval")
  }
  queue_interval(0, if seconds < 0.0 { 0.0 } else { seconds })
}

///|
fn queue_interval(max_queue : Int32, seconds : Double) -> Int32 raise LogError {
  guard max_queue >= 0 && seconds >= 0.0 && seconds <= 2147483.647 else {
    raise LogError::Invalid("invalid queue settings")
  }
  (seconds * 1000.0).ceil().to_int()
}

///|
async fn run_background(
  w : SummaryWriter,
  body : async (SummaryWriter) -> Unit,
  max_queue : Int32,
  interval_ms : Int32,
  destination? : @storage.Destination,
  uri? : String,
  buffer~ : Buffer = Buffer(),
) -> Unit {
  defer w.close()
  let queue : @aqueue.Queue[Job] = @aqueue.Queue(
    kind=if max_queue <= 0 { Unbounded } else { Blocking(max_queue) },
  )
  let bg : Background = {
    queue,
    ack: @aqueue.Queue(kind=Blocking(1)),
    owner: w,
    uri,
    destination,
    front: { ..w.stream, busy: false, },
    active: true,
    buffer,
  }
  let view = { ..w, stream: bg.front, pending: Some(bg), }
  defer {
    bg.active = false
    bg.front.closed = true
  }
  @async.with_task_group() <| group => {
    let worker = group.spawn() <| () => {
      let mut failure : Error? = None
      defer {
        queue.close(error?=failure)
        bg.ack.close(error?=failure)
      }
      try
        @async.protect_from_cancel() <| () => {
          // Each series has its own framed buffer. Only the consumer
          // touches this map, including while the producer creates a series.
          let series : Map[String, Buffer] = Map([])
          let mut dirty = w.purge_step is Some(_) && buffer.length() > 0
          async fn sync_file(
            stream : EventWriter,
            data : Buffer,
            publish : Bool,
          ) -> Unit {
            if data.length() > 0 {
              stream.write_frames(data.to_bytes())
              data.reset()
            }
            stream.flush()
            if publish && destination is Some(target) {
              w.publish_stream(target, stream)
            }
          }
          async fn drain(all : Bool) -> Unit {
            for dir, data in series {
              if data.length() > 0 {
                sync_file(w.children[dir].stream, data, !all)
              }
            }
            if all || dirty {
              sync_file(w.stream, buffer, !all)
              dirty = false
            }
            if all && destination is Some(target) {
              for _, child in w.children {
                child.flush()
              }
              w.publish_run(target)
            }
          }

          if dirty && interval_ms == 0 {
            drain(false)
          }
          let period = interval_ms.to_int64()
          let mut deadline = @async.now() + period
          // Each child starts its own clock. Schedule only dirty streams.
          // The standard priority queue is a max heap, so negate deadlines.
          let due : @priority_queue.PriorityQueue[(Int64, String)] = Default::default()
          let clocks : Map[String, Int64] = Map([])
          let scheduled : Map[String, Bool] = Map([])
          while true {
            let now = @async.now()
            if interval_ms > 0 && deadline <= now {
              if dirty {
                sync_file(w.stream, buffer, true)
                dirty = false
              }
              deadline = @async.now() + period
              continue
            }
            let mut wake = deadline
            if due.peek() is Some((neg, dir)) {
              if -neg <= now {
                ignore(due.pop())
                scheduled.remove(dir)
                let data = series[dir]
                if data.length() > 0 {
                  sync_file(w.children[dir].stream, data, true)
                }
                clocks[dir] = @async.now() + period
                continue
              }
              wake = wake.min(-neg)
            }
            let left = (wake - now).to_int()
            let job = if interval_ms == 0 {
              Some(queue.get())
            } else {
              @async.with_timeout_opt(left, () => queue.get())
            }
            match job {
              None => continue
              Some(Write(bytes)) =>
                if w.tensorboardx && w.stream.file is Some(_) {
                  w.stream.buffer_record(buffer, bytes)
                  if interval_ms == 0 {
                    sync_file(w.stream, buffer, true)
                    dirty = false
                  } else {
                    dirty = true
                  }
                } else {
                  w.stream.add_event(bytes)
                  if interval_ms == 0 {
                    sync_file(w.stream, buffer, true)
                  } else {
                    dirty = true
                  }
                }
              Some(OpenSeries(dir)) => {
                // Open before the producer converts the first value. Failure
                // belongs to this request, not the whole background writer.
                let data = Buffer()
                let child = buffered_writer(
                  dir,
                  w.stream.suffix,
                  None,
                  true,
                  data,
                ) catch {
                  e => {
                    bg.ack.put(Some(e))
                    continue
                  }
                }
                w.children[dir] = child
                clocks[dir] = @async.now() + period
                series[dir] = data
                bg.ack.put(None)
              }
              Some(Series(dir, event)) => {
                let data = series[dir]
                w.children[dir].stream.buffer_record(data, event)
                if interval_ms == 0 {
                  sync_file(w.children[dir].stream, data, true)
                } else if !scheduled.contains(dir) {
                  let at = clocks[dir]
                  let now = @async.now()
                  // Advance idle clocks without scheduling empty flushes.
                  let next = if at <= now {
                    now + period - (now - at) % period
                  } else {
                    at
                  }
                  due.push((-next, dir))
                  scheduled[dir] = true
                }
              }
              Some(Raw(bytes)) => {
                w.stream.write_frames(bytes)
                if interval_ms == 0 {
                  sync_file(w.stream, buffer, true)
                } else {
                  dirty = true
                }
              }
              Some(Reset) => {
                series.clear()
                clocks.clear()
                due.clear()
                scheduled.clear()
                deadline = @async.now() + interval_ms.to_int64()
                dirty = w.purge_step is Some(_) && buffer.length() > 0
                if dirty && interval_ms == 0 {
                  drain(false)
                }
              }
              Some(Sync) => {
                drain(true)
                due.clear()
                scheduled.clear()
                bg.ack.put(None)
              }
              Some(Finish) => {
                if !w.stream.closed {
                  drain(true)
                }
                break
              }
            }
          }
        }
      catch {
        err => failure = Some(err)
      }
      if failure is Some(e) {
        raise e
      }
    }
    defer @async.protect_from_cancel(() => {
      queue.put(Finish)
      worker.wait()
    })
    body(view)
  }
}

///|
/// A scoped queue for pre-encoded bytes. No file header or TFRecord framing.
pub struct AsyncByteWriter {
  priv writer : SummaryWriter
}

///|
pub async fn with_byte_writer(
  path : String,
  body : async (AsyncByteWriter) -> Unit,
  max_queue~ : Int32 = 10,
  flush_secs~ : Int32 = 120,
  flush_interval? : Double,
) -> Unit {
  let interval = queue_interval(
    max_queue,
    flush_interval.unwrap_or(flush_secs.to_double()),
  )
  guard !path.contains("://") else {
    raise LogError::Invalid("raw byte writer expects a local path")
  }
  let stream = RecordWriter::create(path).stream
  run_background(
    writer_from_stream(path, stream),
    writer => body({ writer, }),
    max_queue,
    interval,
  )
}

///|
pub async fn AsyncByteWriter::write(
  self : AsyncByteWriter,
  bytes : Bytes,
) -> Unit {
  let w = self.writer
  w.stream.enter()
  defer {
    w.stream.busy = false
  }
  guard w.pending is Some(bg) else { raise LogError::Closed }
  bg.queue.put(Raw(bytes))
}

///|
pub async fn AsyncByteWriter::flush(self : AsyncByteWriter) -> Unit {
  self.writer.flush()
}

///|
pub async fn AsyncByteWriter::close(self : AsyncByteWriter) -> Unit nocancel {
  self.writer.close()
}
