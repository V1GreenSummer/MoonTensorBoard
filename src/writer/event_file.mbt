///|
/// Direct TensorBoard event stream. file_prefix includes the base name,
/// e.g. "runs/train/events". The parent directory must already exist.
pub struct EventsWriter {
  path : String
  priv records : RecordWriter
  priv lock : @async.Mutex
}

///|
pub async fn EventsWriter::create(
  file_prefix : String,
  filename_suffix~ : String = "",
) -> EventsWriter {
  let path = event_path(file_prefix, filename_suffix)
  let records = RecordWriter::create(path)
  errdefer records.close()
  records.write(version_event())
  { path, records, lock: @async.Mutex(), }
}

///|
/// Forward all wire fields without rewriting timestamps or steps.
pub async fn EventsWriter::write_event(
  self : EventsWriter,
  event : Event,
) -> Unit {
  self.write_serialized_event(event.raw)
}

///|
pub async fn EventsWriter::write_serialized_event(
  self : EventsWriter,
  bytes : Bytes,
) -> Unit {
  self.lock.acquire()
  defer self.lock.release()
  self.records.write(bytes)
}

///|
pub async fn EventsWriter::flush(self : EventsWriter) -> Bool {
  self.lock.acquire()
  defer self.lock.release()
  self.records.flush()
  true
}

///|
pub async fn EventsWriter::close(self : EventsWriter) -> Bool nocancel {
  @async.protect_from_cancel() <| () => {
    self.lock.acquire()
    defer self.lock.release()
    defer self.records.close()
    // Remote RecordWriter.close already publishes a durable snapshot.
    if self.records.destination is None {
      self.records.flush()
    }
    true
  }
}

///|
priv struct EventWorker {
  writer : SummaryWriter
  finish : @aqueue.Queue[Unit]
  task : @async.Task[Unit]
}

///|
/// A group owns the worker lifetime. Closing waits for queued records.
/// Leaving the group without closing also drains the worker.
pub struct EventFileWriter {
  priv group : @async.TaskGroup
  priv logdir : String
  priv max_queue : Int32
  priv flush_secs : Double
  priv suffix : String
  priv lock : @async.Mutex
  priv mut worker : EventWorker?
  priv mut expired : Bool
  mut path : String
}

///|
pub async fn EventFileWriter::create(
  group : @async.TaskGroup,
  logdir : String,
  max_queue_size~ : Int32 = 10,
  flush_secs~ : Double = 120.0,
  filename_suffix~ : String = "",
) -> EventFileWriter {
  ignore(compat_interval(flush_secs))
  let w : EventFileWriter = {
    group,
    logdir,
    max_queue: max_queue_size,
    flush_secs,
    suffix: filename_suffix,
    lock: @async.Mutex(),
    worker: None,
    expired: false,
    path: "",
  }
  group.add_defer(() => {
    w.expired = true
    w.worker = None
  })
  w.reopen()
  w
}

///|
pub fn EventFileWriter::get_logdir(self : EventFileWriter) -> String {
  self.logdir
}

///|
pub fn EventFileWriter::is_open(self : EventFileWriter) -> Bool {
  self.worker is Some(worker) && !worker.writer.stream.closed
}

///|
pub async fn EventFileWriter::reopen(self : EventFileWriter) -> Unit {
  self.lock.acquire()
  defer self.lock.release()
  guard !self.expired else { raise LogError::Closed }
  if self.worker is Some(_) {
    return
  }
  let worker = start_worker(
    group=self.group,
    log_dir=self.logdir,
    max_queue=self.max_queue,
    flush_secs=self.flush_secs,
    filename_suffix=self.suffix,
  )
  let writer = worker.writer
  self.path = if self.logdir.contains("://") {
    series_path(
      self.logdir,
      writer.path[writer.local_root.length() + 1:].to_owned(),
      true,
    )
  } else {
    writer.path
  }
  self.worker = Some(worker)
}

///|
pub async fn EventFileWriter::add_event(
  self : EventFileWriter,
  event : Event,
) -> Unit {
  self.add_serialized_event(event.raw)
}

///|
/// The low-level queue ignores submissions after close until explicit reopen.
pub async fn EventFileWriter::add_serialized_event(
  self : EventFileWriter,
  bytes : Bytes,
) -> Unit {
  self.lock.acquire()
  defer self.lock.release()
  if self.worker is Some(active) && !active.writer.stream.closed {
    active.writer.write_event(bytes)
  }
}

///|
pub async fn EventFileWriter::flush(self : EventFileWriter) -> Unit {
  self.lock.acquire()
  defer self.lock.release()
  if self.worker is Some(active) {
    active.writer.flush()
  }
}

///|
pub async fn EventFileWriter::close(self : EventFileWriter) -> Unit nocancel {
  @async.protect_from_cancel() <| () => {
    self.lock.acquire()
    defer self.lock.release()
    if self.worker is Some(active) {
      self.worker = None
      active.finish.put(())
      // A cancelled group has already asked this worker to leave its
      // scope. Its protected drain finishes before wait reports cancellation.
      active.task.wait() catch {
        @async.WaitedTaskAlreadyCancelled => ()
        err => raise err
      }
    }
  }
}

///|
pub async fn with_event_file_writer(
  logdir : String,
  body : async (EventFileWriter) -> Unit,
  max_queue_size~ : Int32 = 10,
  flush_secs~ : Double = 120.0,
  filename_suffix~ : String = "",
) -> Unit {
  @async.with_task_group() <| group => {
    let writer = EventFileWriter::create(
      group,
      logdir,
      max_queue_size~,
      flush_secs~,
      filename_suffix~,
    )
    defer writer.close()
    body(writer)
  }
}

///|
/// A task-group owned writer. Leaving the group drains the queue, including
/// grouped scalars and uploads. Explicit close permits reuse within the group.
pub async fn SummaryWriter::start(
  group : @async.TaskGroup,
  log_dir? : String,
  comment~ : String = "",
  max_queue~ : Int32 = 10,
  flush_secs~ : Double = 120.0,
  filename_suffix~ : String = "",
  purge_step? : Int64,
  write_to_disk~ : Bool = true,
) -> SummaryWriter {
  start_worker(
    group~,
    log_dir?,
    comment~,
    max_queue~,
    flush_secs~,
    filename_suffix~,
    purge_step?,
    write_to_disk~,
  ).writer
}

///|
async fn start_worker(
  group~ : @async.TaskGroup,
  log_dir? : String,
  comment~ : String = "",
  max_queue~ : Int32,
  flush_secs~ : Double,
  filename_suffix~ : String,
  purge_step? : Int64,
  write_to_disk~ : Bool = true,
) -> EventWorker {
  let ready : @aqueue.Queue[SummaryWriter] = @aqueue.Queue(kind=Blocking(1))
  let finish : @aqueue.Queue[Unit] = @aqueue.Queue(kind=Blocking(1))
  let task = group.spawn(no_wait=true) <| () => {
    let mut started = false
    let mut failure : Error? = None
    defer ready.close(error?=failure)
    try
      with_open(
        log_dir?,
        comment~,
        write_to_disk~,
        purge_step?,
        max_queue~,
        flush_interval=flush_secs,
        filename_suffix~,
      ) <| writer => {
        ready.put(writer)
        started = true
        ignore(@async.handle_cancellation(() => finish.get()))
      }
    catch {
      err => {
        if started {
          raise err
        }
        failure = Some(err)
      }
    }
  }
  errdefer task.cancel()
  let writer = ready.get()
  { writer, finish, task, }
}
