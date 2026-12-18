///|
/// Shared counters are protected by a process-local mutex and an OS file
/// lock. Each producer uses its own event file, so records cannot interleave.
pub struct GlobalSummaryWriter {
  file_writer : SummaryWriter
  priv counters : Map[String, Int64]
  priv coalesce : Bool
  priv shared : Bool
}

///|
let shared_mutex : @async.Mutex = @async.Mutex()

///|
let shared_writers : Map[String, GlobalSummaryWriter] = Map([])

///|
pub async fn GlobalSummaryWriter::create(
  logdir : String,
  coalesce_process~ : Bool = true,
  write_to_disk~ : Bool = true,
  filename_suffix~ : String = "",
  purge_step? : Int64,
) -> GlobalSummaryWriter {
  let file_writer = SummaryWriter::create(
    logdir,
    write_to_disk~,
    filename_suffix~,
    purge_step?,
  )
  {
    file_writer,
    counters: Map([]),
    shared: false,
    coalesce: coalesce_process && write_to_disk,
  }
}

///|
pub async fn GlobalSummaryWriter::get_summary_writer(
  logdir : String,
) -> GlobalSummaryWriter {
  shared_mutex.acquire()
  defer shared_mutex.release()
  guard !logdir.is_empty() else {
    raise LogError::Invalid("empty log directory")
  }
  if shared_writers.get(logdir) is Some(w) && !w.file_writer.stream.closed {
    return w
  }
  let writer = GlobalSummaryWriter::create(logdir)
  shared_writers[logdir] = writer
  writer
}

///|
async fn GlobalSummaryWriter::next_step(
  self : GlobalSummaryWriter,
  key : String,
) -> Int64 {
  guard self.file_writer.tensorboardx || !self.file_writer.stream.closed else {
    raise LogError::Closed
  }
  if !self.coalesce {
    let n = self.counters.get(key).unwrap_or(0L)
    self.counters[key] = n + 1L
    return n
  }
  let mut dir = self.file_writer.local_root + "/.steps"
  let name = StringBuilder()
  for b in @utf8.encode(key) {
    name.write_string(b.to_hex())
  }
  let mut path = name.to_string()[:]
  while path.length() > 128 {
    dir = dir + "/" + path[:128].to_owned()
    path = path[128:]
  }
  @fs.mkdir(dir, recursive=true, allow_exist=true)
  let file = @fs.open(
    dir + "/" + path.to_owned() + ".bin",
    mode=ReadWrite,
    create_mode=OpenOrCreate,
  )
  defer file.close()
  file.lock(Exclusive)
  defer file.unlock()
  let n = if file.size() == 0L {
    0L
  } else {
    read64(file.read_exactly_at(8, position=0L), 0).reinterpret_as_int64()
  }
  let b = Buffer()
  b.write_int64_le(n + 1L)
  file.write_at(b.to_bytes(), position=0L)
  n
}

///|
pub async fn GlobalSummaryWriter::add_scalar(
  self : GlobalSummaryWriter,
  tag : String,
  x : Double,
  walltime~ : Double = clock(),
  input_warn~ : (String) -> Unit = message => println(message),
) -> Unit {
  shared_mutex.acquire()
  defer shared_mutex.release()
  let lock = self.lock_stream()
  defer (if lock is Some(file) { file.unlock() })
  self.file_writer.add_scalar(
    input_warn~,
    tag,
    x,
    step=self.next_step("s/" + tag),
    walltime~,
  )
}

///|
/// Allocate the step before validating a numeric source, as tensorboardX does.
/// A rejected array consumes its step without appending a scalar event.
pub async fn[T : NumericSource] GlobalSummaryWriter::add_array_scalar(
  self : GlobalSummaryWriter,
  tag : String,
  value : T,
  walltime~ : Double = clock(),
  input_warn~ : (String) -> Unit = message => println(message),
) -> Unit {
  shared_mutex.acquire()
  defer shared_mutex.release()
  let lock = self.lock_stream()
  defer (if lock is Some(file) { file.unlock() })
  let step = self.next_step("s/" + tag)
  self.file_writer.add_array_scalar(tag, value, step~, walltime~, input_warn~)
}

///|
pub async fn GlobalSummaryWriter::add_text(
  self : GlobalSummaryWriter,
  tag : String,
  text : String,
  walltime~ : Double = clock(),
) -> Unit {
  shared_mutex.acquire()
  defer shared_mutex.release()
  let lock = self.lock_stream()
  defer (if lock is Some(file) { file.unlock() })
  self.file_writer.add_text(
    tag,
    text,
    step=self.next_step("t/" + tag),
    walltime~,
  )
}

///|
pub async fn GlobalSummaryWriter::add_image(
  self : GlobalSummaryWriter,
  tag : String,
  pixels : Bytes,
  width~ : Int32,
  height~ : Int32,
  channels~ : Int32 = 3,
  dataformats~ : String = if self.file_writer.tensorboardx {
    "CHW"
  } else {
    "HWC"
  },
  walltime~ : Double = clock(),
) -> Unit {
  shared_mutex.acquire()
  defer shared_mutex.release()
  let lock = self.lock_stream(image=true)
  defer (if lock is Some(file) { file.unlock() })
  self.file_writer.add_image(
    tag,
    pixels,
    width~,
    height~,
    channels~,
    dataformats~,
    step=self.next_step("i/" + tag),
    walltime~,
  )
}

///|
pub async fn GlobalSummaryWriter::close(self : GlobalSummaryWriter) -> Unit {
  shared_mutex.acquire()
  defer shared_mutex.release()
  defer self.file_writer.close()
  if self.file_writer.pending is None && self.file_writer.remote is None {
    self.file_writer.flush()
  }
}

///|
/// Multiple processes append to a single stream in a dedicated run directory.
/// The stream lock covers step allocation and the full record write.
pub async fn GlobalSummaryWriter::shared(
  logdir : String,
) -> GlobalSummaryWriter {
  guard !logdir.is_empty() && !logdir.contains("://") else {
    raise LogError::Invalid("expected local logdir")
  }
  shared_mutex.acquire()
  defer shared_mutex.release()
  @fs.mkdir(logdir, recursive=true, allow_exist=true)
  let path = logdir + "/events.out.tfevents.shared"
  let file = @fs.open(
    path,
    mode=ReadWrite,
    append=true,
    create_mode=OpenOrCreate,
  )
  errdefer file.close()
  file.lock(Exclusive)
  defer file.unlock()
  if file.size() == 0L {
    let e = event_header(0L, clock())
    e.str(3, "brain.Event:2")
    file.write(frame(e.bytes()))
  } else {
    let r = EventReader::open(path)
    defer r.close()
    guard r.next() is Some(header) &&
      header.file_version == Some("brain.Event:2") else {
      raise LogError::Corrupt("invalid shared event header")
    }
  }
  let stream : EventWriter = {
    path,
    file: Some(file),
    suffix: "",
    busy: false,
    closed: false,
  }
  let file_writer = writer_from_stream(logdir, stream)
  { file_writer, counters: Map([]), shared: true, coalesce: true, }
}

///|
async fn GlobalSummaryWriter::lock_stream(
  self : GlobalSummaryWriter,
  image~ : Bool = false,
) -> @fs.File? {
  // The image step is consumed even on failure. Defer reopening until
  // add_summary has an encoded image. Shared streams use strict mode.
  if !image || !self.file_writer.tensorboardx || self.shared {
    self.file_writer.ensure_open()
  }
  if self.shared && self.file_writer.stream.file is Some(file) {
    file.lock(Exclusive)
    return Some(file)
  }
  None
}

///|
/// Scope a buffered writer with automatic per-tag counters. Each process
/// owns its event file, even when the step counters are shared.
pub async fn with_global_writer(
  body : async (GlobalSummaryWriter) -> Unit,
  log_dir? : String,
  comment~ : String = "",
  max_queue~ : Int32 = 10,
  flush_secs~ : Int32 = 120,
  flush_interval? : Double,
  coalesce_process~ : Bool = false,
  filename_suffix~ : String = "",
  purge_step? : Int64,
  write_to_disk~ : Bool = true,
) -> Unit {
  with_open(
    log_dir?,
    comment~,
    max_queue~,
    flush_secs~,
    flush_interval?,
    filename_suffix~,
    purge_step?,
    write_to_disk~,
  ) <| file_writer => {
    body({
      file_writer,
      counters: Map([]),
      shared: false,
      coalesce: coalesce_process && write_to_disk,
    })
  }
}

///|
/// Compatible global writer with automatic run naming and per-tag counters.
pub async fn GlobalSummaryWriter::open(
  log_dir? : String,
  comment~ : String = "",
  coalesce_process~ : Bool = false,
  write_to_disk~ : Bool = true,
  filename_suffix~ : String = "",
  purge_step? : Int64,
) -> GlobalSummaryWriter {
  let file_writer = SummaryWriter::open(
    log_dir?,
    comment~,
    write_to_disk~,
    filename_suffix~,
    purge_step?,
  )
  {
    file_writer,
    counters: Map([]),
    shared: false,
    coalesce: coalesce_process && write_to_disk,
  }
}

///|
/// Process-wide default corresponding to GlobalSummaryWriter.getSummaryWriter().
/// Reuse the counters even if a previous caller closed the output file.
pub async fn GlobalSummaryWriter::get_default() -> GlobalSummaryWriter {
  shared_mutex.acquire()
  defer shared_mutex.release()
  if shared_writers.get("") is Some(writer) {
    writer.file_writer.ensure_open()
    return writer
  }
  let writer = GlobalSummaryWriter::open()
  shared_writers[""] = writer
  writer
}

///|
pub async fn[T : NumericSource] GlobalSummaryWriter::add_array_image(
  self : GlobalSummaryWriter,
  tag : String,
  pixels : T,
  input_warn~ : (String) -> Unit = message => println(message),
  dataformats~ : String = "CHW",
  walltime~ : Double = clock(),
) -> Unit {
  shared_mutex.acquire()
  defer shared_mutex.release()
  let lock = self.lock_stream(image=true)
  defer (if lock is Some(file) { file.unlock() })
  self.file_writer.add_array_image(
    tag,
    pixels,
    input_warn~,
    dataformats~,
    step=self.next_step("i/" + tag),
    walltime~,
  )
}

///|
/// Per-instance counters match a single Python GlobalSummaryWriter, including
/// close and reuse. Opt in to file-backed counters for independent processes.
pub async fn GlobalSummaryWriter::start(
  group : @async.TaskGroup,
  log_dir? : String,
  comment~ : String = "",
  max_queue~ : Int32 = 10,
  flush_secs~ : Double = 120.0,
  coalesce_process~ : Bool = false,
  write_to_disk~ : Bool = true,
  filename_suffix~ : String = "",
  purge_step? : Int64,
) -> GlobalSummaryWriter {
  let file_writer = SummaryWriter::start(
    group,
    log_dir?,
    comment~,
    max_queue~,
    flush_secs~,
    write_to_disk~,
    filename_suffix~,
    purge_step?,
  )
  {
    file_writer,
    counters: Map([]),
    shared: false,
    coalesce: coalesce_process && write_to_disk,
  }
}
