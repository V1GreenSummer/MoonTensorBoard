///|
fn SummaryWriter::timestamp(self : SummaryWriter) -> Double {
  if self.tensorboardx && self.override_step && self.default_time is None {
    return 0.0
  }
  self.default_time.unwrap_or_else(clock)
}

///|
/// Metadata view sharing the same output stream. Explicit values take priority.
pub fn SummaryWriter::use_metadata(
  self : SummaryWriter,
  step? : Int64,
  walltime? : Double,
) -> SummaryWriter raise LogError {
  if self.tensorboardx && self.stream.file is None {
    return self
  }
  if self.tensorboardx {
    guard !self.override_step && self.default_time is None else {
      raise LogError::Invalid("metadata already set")
    }
    guard step is Some(_) || walltime is Some(_) else {
      raise LogError::Invalid("expected step or walltime")
    }
  }
  {
    ..self,
    default_step: step.unwrap_or(self.default_step),
    override_step: self.override_step || step is Some(_),
    default_time: if walltime is Some(_) {
      walltime
    } else {
      self.default_time
    },
  }
}

///|
pub async fn SummaryWriter::reopen(self : SummaryWriter) -> Unit {
  if !self.stream.closed {
    return
  }
  if self.pending is Some(bg) {
    guard bg.active && physical_equal(self.stream, bg.front) else {
      raise LogError::Closed
    }
    if bg.destination is Some(target) {
      target.check_directory(self.get_logdir())
    }
    bg.owner.restart(
      buffer?=if self.tensorboardx { Some(bg.buffer) } else { None },
    )
    bg.front = { ..bg.owner.stream, busy: false, }
    self.stream = bg.front
    self.path = bg.owner.path
    bg.queue.put(Reset)
    return
  }
  if self.remote is Some(target) {
    target.check_directory(self.logdir)
  }
  self.restart()
}

///|
async fn SummaryWriter::restart(self : SummaryWriter, buffer? : Buffer) -> Unit {
  let dir = if self.remote is Some(_) {
    @fs.tmpdir(prefix="moontensorboard")
  } else {
    self.local_root
  }
  errdefer (if self.remote is Some(_) { @fs.remove(dir, recursive=true) })
  let stream = EventWriter::start(
    dir,
    buffer?,
    purge_step?=if self.tensorboardx { self.purge_step } else { None },
    filename_suffix=self.stream.suffix,
    write_to_disk=self.stream.file is Some(_),
  )
  if self.remote is Some(_) {
    self.failed_assets.clear()
    self.pending_trials.clear()
  }
  self.local_root = dir
  self.stream = stream
  self.path = stream.path
}

///|
pub fn SummaryWriter::get_logdir(self : SummaryWriter) -> String {
  if self.pending is Some(bg) && bg.uri is Some(uri) {
    return uri
  }
  self.logdir
}

///|
fn check_relative(s : String) -> Unit raise LogError {
  guard !s.contains("\\") && !s.contains("\u0000") && !s.contains(":") else {
    raise LogError::Invalid("invalid run path")
  }
  for part in s.split("/") {
    guard !part.is_empty() && part != ".." && part != "." else {
      raise LogError::Invalid("invalid run path")
    }
  }
}

///|
fn check_series_part(part : String, compat : Bool) -> Unit raise LogError {
  if !compat {
    return check_relative(part)
  }
  guard !part.has_prefix("/") &&
    !part.contains("\\") &&
    !part.contains("\u0000") &&
    !part.contains("://") &&
    !part.split("/").any(p => p == "..") else {
    raise LogError::Invalid("invalid series path")
  }
}

///|
/// Preserve internal and trailing separators in posixpath.join history keys.
fn series_path(base : String, part : String, compat : Bool) -> String {
  if compat && (base.is_empty() || base.has_suffix("/")) {
    base + part
  } else {
    base + "/" + part
  }
}

///|
async fn[T] SummaryWriter::group_scalars(
  self : SummaryWriter,
  parent : String,
  values : Map[String, T],
  original_step : ScalarCoordinate?,
  original_time : ScalarCoordinate,
  input_warn : (String) -> Unit,
  convert : (T) -> Double raise LogError,
) -> Unit {
  let step = match original_step {
    None => None
    Some(value) => Some(value.event_step())
  }
  let walltime = original_time.event_time()
  let event_step = step.unwrap_or(
    if self.tensorboardx {
      0L
    } else {
      self.default_step
    },
  )
  let compat = self.tensorboardx
  check_series_part(parent, compat)
  for tag, _ in values {
    check_series_part(tag, compat)
  }
  self.ensure_open()
  let local_dir = series_path(self.local_root, parent, compat)
  let root = series_path(self.get_logdir(), parent, compat)
  self.stream.enter()
  defer {
    self.stream.busy = false
  }
  for tag, item in values {
    let dir = series_path(local_dir, tag, compat)
    let history_key = series_path(root, tag, compat)
    let same_run = compat && history_key == self.get_logdir()
    if !same_run && !self.children.contains(dir) {
      self.check_run_directory(history_key)
      if compat && self.stream.file is Some(_) && self.pending is Some(bg) {
        bg.request(OpenSeries(dir))
      }
    }
    // The child and its header survive even a rejected first value.
    let x = if same_run || (compat && self.pending is Some(_)) {
      let x = convert(item)
      if self.stream.file is Some(_) {
        let scalar = value(clean_tag(parent, compat=true), allow_empty=true)
        scalar.f32(2, x)
        let summary = msg()
        summary.sub(1, scalar)
        // An empty group and tag can resolve to the main writer itself.
        // Only that writer inherits its scoped step. History keeps the
        // argument supplied by the caller, even when it was omitted.
        let event = event_header(
          if same_run {
            step.unwrap_or(self.default_step)
          } else {
            event_step
          },
          walltime,
        )
        event.sub(5, summary)
        if self.pending is Some(bg) {
          bg.queue.put(
            if same_run {
              Write(event.bytes())
            } else {
              Series(dir, event.bytes())
            },
          )
        } else {
          self.stream.write_frames_locked(frame(event.bytes()))
        }
      }
      x
    } else {
      let child = match self.children.get(dir) {
        Some(w) => w
        None => {
          let w = SummaryWriter::create(
            dir,
            filename_suffix=self.stream.suffix,
            write_to_disk=self.stream.file is Some(_),
          )
          let child = { ..w, tensorboardx: self.tensorboardx, }
          self.children[dir] = child
          child
        }
      }
      let x = convert(item)
      child.add_scalar(parent, x, step=event_step, walltime~, input_warn=_ => ())
      x
    }
    if !self.history.rows.contains(history_key) {
      self.history.rows[history_key] = []
    }
    // Upstream checks again when appending a successfully written value
    // to scalar_dict. Reuse the converted singleton, not the provider.
    if compat && !x.is_finite() {
      input_warn("NaN or Inf found in input tensor.")
    }
    let recorded = if self.tensorboardx {
      original_step
    } else {
      Some(ScalarCoordinate::Integer(event_step))
    }
    self.history.pending = None
    self.history.rows[history_key].push((original_time, recorded, x))
  }
}

///|
/// Export grouped scalar histories. Clear only after a successful write.
pub async fn SummaryWriter::export_scalars_to_json(
  self : SummaryWriter,
  path : String,
) -> Unit {
  guard !self.stream.busy else { raise LogError::Busy }
  self.stream.busy = true
  defer {
    self.stream.busy = false
  }
  @fs.write_text(path, self.scalar_history_text())
  self.history.clear()
}

///|
fn SummaryWriter::scalar_history_text(self : SummaryWriter) -> String {
  if self.tensorboardx {
    self.python_history()
  } else {
    self.grouped_history().stringify()
  }
}

///|
/// Read grouped history without removing it. A host can persist the text
/// before committing the receipt. Only the latest unchanged export is valid.
pub fn SummaryWriter::prepare_scalars_export(
  self : SummaryWriter,
) -> (Int64, String) raise LogError {
  guard !self.stream.busy else { raise LogError::Busy }
  let text = self.scalar_history_text()
  self.history.serial += 1L
  self.history.pending = Some(self.history.serial)
  (self.history.serial, text)
}

///|
/// Reject stale receipts, including those invalidated by a metadata view.
pub fn SummaryWriter::commit_scalars_export(
  self : SummaryWriter,
  receipt : Int64,
) -> Unit raise LogError {
  guard !self.stream.busy else { raise LogError::Busy }
  guard self.history.pending == Some(receipt) else {
    raise LogError::Invalid("stale scalar export receipt")
  }
  self.history.clear()
}

///|
/// Return the exact text of export_scalars_to_json and clear the history.
/// In compatibility mode this includes Python's NaN and Infinity spellings.
pub fn SummaryWriter::take_scalars_text(
  self : SummaryWriter,
) -> String raise LogError {
  guard !self.stream.busy else { raise LogError::Busy }
  let output = self.scalar_history_text()
  self.history.clear()
  output
}

///|
/// Return and clear grouped scalar data for an in-memory consumer.
pub fn SummaryWriter::take_scalars_json(
  self : SummaryWriter,
) -> Json raise LogError {
  guard !self.stream.busy else { raise LogError::Busy }
  let result = self.grouped_history()
  self.history.clear()
  result
}

///|
fn SummaryWriter::grouped_history(self : SummaryWriter) -> Json {
  let json : Map[String, Json] = Map([])
  for key, values in self.history.rows {
    json[key] = Json::array(
      values.map(row => {
        let (time, step, x) = row
        let index = match step {
          None => Json::null()
          Some(n) => n.as_json()
        }
        Json::array([time.as_json(), index, Json::number(x)])
      }),
    )
  }
  Json::object(json)
}

///|
/// Bare TFRecord stream without TensorBoard file header.
pub struct RecordWriter {
  priv buffer : Buffer
  priv destination : @storage.Destination?
  priv staging : String?
  priv stream : EventWriter
}

///|
pub async fn RecordWriter::create(
  path : String,
  overwrite~ : Bool = false,
) -> RecordWriter {
  if path.contains("://") {
    let destination = @storage.Destination::for_object(path)
    guard !destination.prefix.is_empty() else {
      raise LogError::Invalid("missing record object key")
    }
    let dir = @fs.tmpdir(prefix="moonrecords")
    errdefer @fs.remove(dir, recursive=true)
    let staged = RecordWriter::create(dir + "/records")
    return { ..staged, staging: Some(dir), destination: Some(destination), }
  }
  let file = @fs.create(path, allow_existing=overwrite)
  {
    buffer: Buffer(),
    destination: None,
    staging: None,
    stream: { path, file: Some(file), suffix: "", busy: false, closed: false, },
  }
}

///|
pub async fn RecordWriter::write(self : RecordWriter, data : Bytes) -> Unit {
  if self.destination is Some(_) {
    self.stream.add_event(data)
  } else {
    self.stream.buffer_record(self.buffer, data)
  }
}

///|
pub async fn RecordWriter::flush(self : RecordWriter) -> Unit {
  if self.stream.closed {
    return
  }
  if self.destination is None {
    self.stream.enter()
    defer {
      self.stream.busy = false
    }
    self.stream.drain_buffer_locked(self.buffer)
    if self.stream.file is Some(f) {
      f.sync()
    }
    return
  }
  self.stream.flush()
  if self.destination is Some(target) && self.staging is Some(dir) {
    target.put(self.stream.path) catch {
      e => raise RemoteError::StagedWriteFailed(dir, e)
    }
  }
}

///|
/// Publish the final raw TFRecord before closing its local file. A failed
/// publish leaves the directory in StagedWriteFailed for manual recovery.
pub async fn RecordWriter::close(self : RecordWriter) -> Unit nocancel {
  if self.stream.closed {
    return
  }
  if self.staging is Some(dir) {
    @async.protect_from_cancel() <| () => {
      errdefer self.stream.close()
      self.flush()
      self.stream.close()
      @fs.remove(dir, recursive=true)
    }
  } else {
    @async.protect_from_cancel() <| () => {
      self.stream.enter()
      defer {
        self.stream.busy = false
      }
      defer self.stream.close()
      self.stream.drain_buffer_locked(self.buffer)
    }
  }
}

///|
/// The low-level summary and graph APIs are shared with SummaryWriter.
pub type FileWriter = SummaryWriter

///|
/// TensorBoardX-style default run names and automatic reuse after close.
/// Use create for strict lifecycle handling and in-place HParams.
pub async fn SummaryWriter::open(
  log_dir? : String,
  comment~ : String = "",
  filename_suffix~ : String = "",
  write_to_disk~ : Bool = true,
  purge_step? : Int64,
) -> SummaryWriter {
  let dir = resolve_logdir(log_dir, comment)
  let writer = SummaryWriter::create(
    dir,
    filename_suffix~,
    write_to_disk~,
    purge_step?,
  )
  { ..writer, tensorboardx: true, }
}

///|
async fn resolve_logdir(log_dir : String?, comment : String) -> String {
  match log_dir {
    Some(path) if !path.is_empty() => path
    _ => {
      let suffix = run_name() + comment
      check_relative(suffix)
      "runs/" + suffix
    }
  }
}

///|
/// Some upstream methods resolve the file writer before constructing a
/// summary. Even a rejected input then leaves a new file with a version header.
/// Image, video, raw histogram and PR methods construct their summaries first.
async fn SummaryWriter::prepare_summary(self : SummaryWriter) -> Unit {
  if self.tensorboardx && self.stream.closed {
    self.reopen()
  }
}

///|
async fn SummaryWriter::ensure_open(self : SummaryWriter) -> Unit {
  if self.stream.closed && !self.tensorboardx {
    raise LogError::Closed
  }
  if self.stream.closed && self.tensorboardx {
    self.reopen()
  }
}

///|
/// Write raw TFRecords to a local file or a registered URI. An explicit
/// flush publishes a snapshot. Scope exit publishes the final contents.
pub async fn with_record_writer(
  path : String,
  overwrite~ : Bool = false,
  body : async (RecordWriter) -> Unit,
) -> Unit {
  let writer = RecordWriter::create(path, overwrite~)
  defer writer.close()
  body(writer) catch {
    RemoteError::StagedWriteFailed(dir, err) => {
      writer.stream.close()
      raise RemoteError::StagedWriteFailed(dir, err)
    }
    e => {
      if writer.staging is Some(dir) && !writer.stream.closed {
        writer.stream.close()
        raise RemoteError::StagedWriteFailed(dir, e)
      }
      raise e
    }
  }
  if writer.destination is None {
    writer.flush()
  }
}

///|
/// Raw object writer for locally registered destinations.
/// Unlike RecordWriter, this layer writes unframed bytes.
pub struct ObjectWriter {
  priv file : RecordWriter
  priv bucket : String
  priv key : String
}

///|
pub async fn ObjectWriter::create(uri : String) -> ObjectWriter {
  guard uri.contains("://") else {
    raise LogError::Invalid("expected a remote object URI")
  }
  open_file(uri)
}

///|
pub fn ObjectWriter::bucket_and_path(self : ObjectWriter) -> (String, String) {
  (self.bucket, self.key)
}

///|
pub async fn ObjectWriter::write(self : ObjectWriter, data : Bytes) -> Unit {
  let stream = self.file.stream
  if self.file.destination is Some(_) {
    stream.write_frames(data)
  } else {
    stream.enter()
    defer {
      stream.busy = false
    }
    stream.buffer_bytes_locked(self.file.buffer, data)
  }
}

///|
pub async fn ObjectWriter::flush(self : ObjectWriter) -> Unit {
  self.file.flush()
}

///|
pub async fn ObjectWriter::close(self : ObjectWriter) -> Unit nocancel {
  self.file.close()
}

///|
/// Resolve the target as a local file or registered object backend.
/// Matches tensorboardX.open_file's wb mode, including truncation.
pub async fn open_file(path : String, overwrite~ : Bool = true) -> ObjectWriter {
  raw_stream(RecordWriter::create(path, overwrite~), path)
}

///|
fn raw_stream(file : RecordWriter, path : String) -> ObjectWriter {
  match file.destination {
    Some(dest) => { file, bucket: dest.bucket, key: dest.prefix, }
    None => { file, bucket: "", key: path, }
  }
}

///|
/// Create local directories recursively. Object storage uses key prefixes.
pub async fn directory_check(path : String) -> Unit {
  if path.contains("://") {
    @storage.prepare_directory(path)
  } else {
    @fs.mkdir(path, recursive=true, allow_existing=true)
  }
}

///|
/// Write unframed bytes. Publish staged objects on successful scope exit.
pub async fn with_object_writer(
  path : String,
  overwrite~ : Bool = false,
  body : async (ObjectWriter) -> Unit,
) -> Unit {
  with_record_writer(path, overwrite~) <| file => {
    body(raw_stream(file, path))
  }
}

///|
/// Apply metadata to this writer for the duration of the callback, including
/// calls made through the original handle. Use a view for concurrent producers.
/// As in tensorboardX, an exception leaves defaults on the current file
/// unless restore_on_error is set. Closing the file discards its defaults.
pub async fn SummaryWriter::with_metadata(
  self : SummaryWriter,
  step? : Int64,
  walltime? : Double,
  restore_on_error~ : Bool = !self.tensorboardx,
  body : async (SummaryWriter) -> Unit,
) -> Unit {
  self.ensure_open()
  let view = self.use_metadata(step?, walltime?)
  let (original_step, original_override, original_time) = (
    self.default_step,
    self.override_step,
    self.default_time,
  )
  let original_stream = self.stream
  let mut restore = restore_on_error
  defer (if restore &&
    (
      !self.tensorboardx ||
      (physical_equal(original_stream, self.stream) && !original_stream.closed)
    ) {
    self.default_step = original_step
    self.override_step = original_override
    self.default_time = original_time
  })
  self.default_step = view.default_step
  self.override_step = view.override_step
  self.default_time = view.default_time
  body(self)
  restore = true
}

///|
async fn SummaryWriter::check_run_directory(
  self : SummaryWriter,
  uri : String,
) -> Unit {
  let destination = if self.pending is Some(bg) {
    bg.destination
  } else {
    self.remote
  }
  if destination is Some(target) {
    target.check_directory(uri)
  }
}
