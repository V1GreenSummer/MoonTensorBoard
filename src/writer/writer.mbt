///|
/// Seconds since the Unix epoch.
fn clock() -> Double {
  @env.now().to_double() / 1000.0
}

///|
fn version_event() -> Bytes {
  let e = event_header(0L, clock())
  e.str(3, "brain.Event:2")
  e.bytes()
}

///|
/// One append-only stream, written by a single async producer.
pub struct EventWriter {
  path : String
  priv file : @fs.File?
  priv suffix : String
  priv mut closed : Bool
  priv mut busy : Bool
}

///|
/// Create a new event file without truncating previous runs.
pub async fn EventWriter::create(
  logdir : String,
  filename_suffix~ : String = "",
  write_to_disk~ : Bool = true,
  purge_step? : Int64,
) -> EventWriter {
  EventWriter::start(logdir, filename_suffix~, write_to_disk~, purge_step?)
}

///|
async fn EventWriter::start(
  logdir : String,
  filename_suffix~ : String,
  write_to_disk~ : Bool,
  purge_step? : Int64,
  buffer? : Buffer,
) -> EventWriter {
  guard !filename_suffix.contains("/") &&
    !filename_suffix.contains("\\") &&
    !filename_suffix.contains("\u0000") else {
    raise LogError::Invalid("invalid filename suffix")
  }
  if !write_to_disk {
    return {
      path: "",
      file: None,
      suffix: filename_suffix,
      closed: false,
      busy: false,
    }
  }
  guard !logdir.contains("://") else {
    raise LogError::Invalid(
      "expected a local directory, use the storage package for uploads",
    )
  }
  guard !logdir.is_empty() else {
    raise LogError::Invalid("empty log directory")
  }
  @fs.mkdir(logdir, recursive=true, allow_existing=true)
  let path = event_path(series_path(logdir, "events", true), filename_suffix)
  let file = @fs.create(path, allow_existing=false)
  let w : EventWriter = {
    path,
    file: Some(file),
    suffix: filename_suffix,
    closed: false,
    busy: false,
  }
  errdefer w.close()
  let header = buffer.unwrap_or_else(() => Buffer())
  header.write_bytesview(frame(version_event()))
  if purge_step is Some(step) {
    let version = event_header(step, clock())
    version.str(3, "brain.Event:2")
    header.write_bytesview(frame(version.bytes()))
    let start = event_header(step, clock())
    let session = msg()
    session.num(1, 1L)
    start.sub(7, session)
    header.write_bytesview(frame(start.bytes()))
  }
  if buffer is None {
    w.write_frames(header.to_bytes())
  }
  w
}

///|
fn EventWriter::enter(self : EventWriter) -> Unit raise LogError {
  guard !self.closed else { raise LogError::Closed }
  guard !self.busy else { raise LogError::Busy }
  self.busy = true
}

///|
/// Supply an unframed serialized tensorflow.Event. A failed write poisons
/// the stream: never append another event after a potentially partial write.
pub async fn EventWriter::add_event(self : EventWriter, event : Bytes) -> Unit {
  self.write_frames(frame(event))
}

///|
async fn EventWriter::write_frames(self : EventWriter, frames : Bytes) -> Unit {
  self.enter()
  defer {
    self.busy = false
  }
  self.write_frames_locked(frames)
}

///|
async fn EventWriter::write_frames_locked(
  self : EventWriter,
  frames : Bytes,
) -> Unit {
  errdefer self.close()
  if self.file is Some(f) {
    f.write(frames)
  }
}

///|
pub async fn EventWriter::flush(self : EventWriter) -> Unit {
  if self.closed {
    return
  }
  self.enter()
  defer {
    self.busy = false
  }
  if self.file is Some(f) {
    f.sync()
  }
}

///|
pub fn EventWriter::close(self : EventWriter) -> Unit {
  if !self.closed {
    self.closed = true
    if self.file is Some(f) {
      f.close()
    }
  }
}

///|
/// Shared by metadata views, including the current export receipt.
priv struct ScalarHistory {
  rows : Map[String, Array[(ScalarCoordinate, ScalarCoordinate?, Double)]]
  mut serial : Int64
  mut pending : Int64?
}

///|
fn ScalarHistory::clear(self : ScalarHistory) -> Unit {
  self.rows.clear()
  self.pending = None
}

///|
/// High-level TensorBoardX-style writer. Each add call waits for its file
/// write. Use flush for a durable checkpoint and defer close on scope exit.
pub struct SummaryWriter {
  logdir : String
  mut path : String
  priv mut stream : EventWriter
  priv children : Map[String, SummaryWriter]
  priv history : ScalarHistory
  priv purge_step : Int64?
  priv tensorboardx : Bool
  priv mut override_step : Bool
  priv mut default_step : Int64
  priv mut default_time : Double?
  priv pending : Background?
  priv remote : @storage.Destination?
  priv pending_trials : Map[String, Bool]
  priv failed_assets : Map[String, Bool]
  priv mut local_root : String
}

///|
pub async fn SummaryWriter::create(
  logdir : String,
  filename_suffix~ : String = "",
  write_to_disk~ : Bool = true,
  purge_step? : Int64,
) -> SummaryWriter {
  if write_to_disk && logdir.contains("://") {
    let remote = @storage.Destination::for_run(logdir)
    let dir = @fs.tmpdir(prefix="moontensorboard")
    errdefer @fs.remove(dir, recursive=true)
    let stream = EventWriter::create(dir, filename_suffix~, purge_step?)
    return {
      ..writer_from_stream(dir, stream),
      logdir,
      remote: Some(remote),
      purge_step,
    }
  }
  let stream = EventWriter::create(
    logdir,
    filename_suffix~,
    write_to_disk~,
    purge_step?,
  )
  { ..writer_from_stream(logdir, stream), purge_step, }
}

///|
fn writer_from_stream(logdir : String, stream : EventWriter) -> SummaryWriter {
  {
    logdir,
    path: stream.path,
    stream,
    children: Map([]),
    history: { rows: Map([]), serial: 0L, pending: None, },
    purge_step: None,
    tensorboardx: false,
    override_step: false,
    default_step: 0L,
    default_time: None,
    pending: None,
    remote: None,
    failed_assets: Map([]),
    pending_trials: Map([]),
    local_root: logdir,
  }
}

///|
pub async fn SummaryWriter::close(self : SummaryWriter) -> Unit nocancel {
  defer (if self.tensorboardx && self.stream.closed {
    self.default_step = 0L
    self.default_time = None
    self.override_step = false
  })
  if self.pending is Some(bg) {
    if self.stream.closed {
      return
    }
    self.barrier(bg)
    bg.owner.close_direct()
    self.stream.closed = true
  } else if self.remote is Some(_) && !self.stream.closed {
    @async.protect_from_cancel() <| () => {
      errdefer self.close_direct()
      self.flush()
      self.close_direct()
      if self.failed_assets.is_empty() {
        @fs.remove(self.local_root, recursive=true)
      }
    }
  } else if !self.stream.closed {
    self.close_direct()
  }
}

///|
fn SummaryWriter::close_direct(self : SummaryWriter) -> Unit {
  for _, w in self.children {
    w.close_direct()
  }
  self.children.clear()
  self.stream.close()
}

///|
pub async fn SummaryWriter::flush(self : SummaryWriter) -> Unit {
  if self.stream.closed {
    return
  }
  if self.pending is Some(q) {
    self.barrier(q)
  } else {
    self.stream.flush()
  }
  for _, w in self.children {
    w.flush()
  }
  if self.remote is Some(target) {
    self.publish_run(target) catch {
      e => raise RemoteError::StagedWriteFailed(self.local_root, e)
    }
  }
}

///|
pub async fn SummaryWriter::add_event(
  self : SummaryWriter,
  event : Bytes,
  step? : Int64,
  walltime? : Double,
) -> Unit {
  let (n, time) = self.event_overrides(step, walltime)
  if time is None && n is None {
    self.write_event(event)
    return
  }
  self.write_event(replace_header(event, n, time))
}

///|
fn SummaryWriter::event_overrides(
  self : SummaryWriter,
  step : Int64?,
  walltime : Double?,
) -> (Int64?, Double?) {
  let time = match (walltime, self.default_time) {
    (Some(t), _) | (None, Some(t)) => Some(t)
    _ if self.tensorboardx && !self.override_step => Some(clock())
    _ => None
  }
  let n = if step is None && self.override_step {
    Some(self.default_step)
  } else {
    step
  }
  (n, time)
}

///|
async fn SummaryWriter::write_event(
  self : SummaryWriter,
  event : Bytes,
) -> Unit {
  self.ensure_open()
  if self.pending is Some(q) {
    self.stream.enter()
    defer {
      self.stream.busy = false
    }
    q.queue.put(Write(event))
  } else {
    self.stream.add_event(event)
  }
}

///|
/// Accept a serialized tensorflow.Summary (not a Summary.Value).
pub async fn SummaryWriter::add_summary(
  self : SummaryWriter,
  summary : Bytes,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let e = event_header(step, walltime)
  e.blob(5, summary)
  self.write_event(e.bytes())
}

///|
/// Log a serialized TensorFlow GraphDef.
pub async fn SummaryWriter::add_graph(
  self : SummaryWriter,
  graph_def : Bytes,
  run_metadata? : Bytes,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let e = event_header(step, walltime)
  e.blob(4, graph_def)
  self.write_event(e.bytes())
  if run_metadata is Some(raw) {
    let profile = msg()
    profile.str(1, "profiler")
    profile.blob(2, raw)
    let event = event_header(step, walltime)
    event.sub(8, profile)
    self.write_event(event.bytes())
  }
}

///|
pub async fn SummaryWriter::add_scalar(
  self : SummaryWriter,
  tag : String,
  x : Double,
  display_name~ : String = "",
  summary_description~ : String = "",
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
  input_warn~ : (String) -> Unit = message => println(message),
) -> Unit {
  let summary = Summary::scalar(
    tag,
    x,
    input_warn~,
    display_name~,
    summary_description~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
fn[T : NumericSource] scalar_values(
  scalars : Map[String, T],
) -> Map[String, Double] raise LogError {
  let values = Map([])
  for tag, tensor in scalars {
    values[tag] = tensor.to_numeric_array().scalar()
  }
  values
}

///|
/// Accept scalar tensors of different types and ranks in one group.
pub async fn[T : NumericSource] SummaryWriter::add_array_scalars(
  self : SummaryWriter,
  scalars : Map[String, T],
  main_tag? : String,
  step? : Int64,
  walltime? : Double,
  input_warn~ : (String) -> Unit = message => println(message),
) -> Unit {
  if self.tensorboardx && main_tag is Some(parent) {
    return self.add_grouped_scalars(
      parent,
      scalars,
      step?=step.map(n => ScalarCoordinate::Integer(n)),
      walltime?=walltime.map(n => ScalarCoordinate::Floating(n)),
      input_warn~,
    )
  }
  let values = scalar_values(scalars)
  self.add_scalars(values, main_tag?, step?, walltime?, input_warn~)
}

///|
/// One Summary with a tag per series, or a child run per series with main_tag.
pub async fn SummaryWriter::add_scalars(
  self : SummaryWriter,
  scalars : Map[String, Double],
  main_tag? : String,
  step? : Int64,
  walltime? : Double,
  input_warn~ : (String) -> Unit = message => println(message),
) -> Unit {
  if scalars.is_empty() {
    guard self.tensorboardx && main_tag is Some(_) else {
      raise LogError::Invalid("empty scalars")
    }
    self.ensure_open()
    return
  }
  if main_tag is Some(parent) {
    self.group_scalars(
      parent,
      scalars,
      step.map(n => ScalarCoordinate::Integer(n)),
      Floating(
        walltime.unwrap_or_else(() => {
          if self.tensorboardx {
            clock()
          } else {
            self.timestamp()
          }
        }),
      ),
      input_warn,
      x => {
        if self.tensorboardx && !x.is_finite() {
          input_warn("NaN or Inf found in input tensor.")
        }
        x
      },
    )
    return
  }
  let s = msg()
  for tag, x in scalars {
    if self.tensorboardx && !x.is_finite() {
      input_warn("NaN or Inf found in input tensor.")
    }
    let v = value(
      clean_tag(tag, compat=self.tensorboardx),
      allow_empty=self.tensorboardx,
    )
    v.f32(2, x)
    s.sub(1, v)
  }
  self.add_summary(
    s.bytes(),
    step=step.unwrap_or(self.default_step),
    walltime=walltime.unwrap_or_else(() => self.timestamp()),
  )
}

///|
pub async fn SummaryWriter::add_tensor(
  self : SummaryWriter,
  tag : String,
  data : Array[Double],
  shape~ : Array[Int32],
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::tensor(tag, data, shape~)
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_text(
  self : SummaryWriter,
  tag : String,
  text : String,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::text(tag, text, compat=self.tensorboardx)
  self.add_summary(summary.raw, step~, walltime~)
}

///|
async fn SummaryWriter::barrier(
  self : SummaryWriter,
  bg : Background,
) -> Unit nocancel {
  self.stream.enter()
  defer {
    self.stream.busy = false
  }
  bg.request(Sync)
}

///|
/// A closed trial is immutable. Remove it from staging only after the
/// destination accepts it, so future snapshots cannot upload it twice.
async fn SummaryWriter::publish_trial(
  self : SummaryWriter,
  destination : @storage.Destination,
  relative : String,
) -> Unit {
  let path = self.local_root + "/" + relative
  destination.put(path, relative~)
  @fs.remove(path)
  self.pending_trials.remove(relative)
}

///|
async fn SummaryWriter::publish_run(
  self : SummaryWriter,
  destination : @storage.Destination,
) -> Unit {
  // Use original keys even for nested or dot-prefixed trial directories
  // which a general directory scan would normalize or skip.
  for relative in self.pending_trials.keys().to_array() {
    self.publish_trial(destination, relative)
  }
  if self.tensorboardx {
    self.publish_stream(destination, self.stream)
    for _, child in self.children {
      self.publish_stream(destination, child.stream)
    }
  } else {
    destination.publish(self.local_root)
  }
}

///|
async fn SummaryWriter::publish_stream(
  self : SummaryWriter,
  destination : @storage.Destination,
  stream : EventWriter,
) -> Unit {
  if stream.file is Some(_) {
    destination.put(
      stream.path,
      relative=stream.path[self.local_root.length() + 1:].to_owned(),
    )
  }
}
