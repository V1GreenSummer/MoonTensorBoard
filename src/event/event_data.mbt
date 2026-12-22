///|
/// The seven alternatives of tensorboardX.Event.what. Preserve unknown enum numbers.
pub(all) enum EventData {
  FileVersion(String)
  GraphDef(Bytes)
  Summary(Bytes)
  LogMessage(level~ : Int32, message~ : String)
  SessionLog(status~ : Int32, checkpoint_path~ : String, msg~ : String)
  TaggedRunMetadata(tag~ : String, run_metadata~ : Bytes)
  MetaGraphDef(Bytes)
}

///|
pub fn event_header(step : Int64, walltime : Double) -> Proto {
  let p = msg()
  if walltime.reinterpret_as_uint64() != 0UL {
    p.f64(1, walltime)
  }
  if step != 0L {
    p.num(2, step)
  }
  p
}

///|
/// Construct a proto3 event, retaining presence even for an empty oneof payload.
pub fn Event::new(
  what? : EventData,
  step~ : Int64 = 0L,
  walltime~ : Double = 0.0,
) -> Event raise LogError {
  let p = event_header(step, walltime)
  match what {
    Some(FileVersion(v)) => p.str(3, v)
    Some(GraphDef(b)) => p.blob(4, b)
    Some(Summary(b)) => p.blob(5, b)
    Some(LogMessage(level~, message~)) => {
      let q = msg()
      if level != 0 {
        q.num(1, level.to_int64())
      }
      if message != "" {
        q.str(2, message)
      }
      p.sub(6, q)
    }
    Some(SessionLog(status~, checkpoint_path~, msg=text)) => {
      let q = msg()
      if status != 0 {
        q.num(1, status.to_int64())
      }
      if checkpoint_path != "" {
        q.str(2, checkpoint_path)
      }
      if text != "" {
        q.str(3, text)
      }
      p.sub(7, q)
    }
    Some(TaggedRunMetadata(tag~, run_metadata~)) => {
      let q = msg()
      if tag != "" {
        q.str(1, tag)
      }
      if !run_metadata.is_empty() {
        q.blob(2, run_metadata)
      }
      p.sub(8, q)
    }
    Some(MetaGraphDef(b)) => p.blob(9, b)
    None => ()
  }
  decode_event(p.bytes())
}

///|
fn event_nested(
  id : Int32,
  data : BytesView,
  previous : EventData?,
) -> EventData raise LogError {
  let mut code = 0
  let mut text = ""
  let mut detail = ""
  let mut binary = b""
  // Repeated occurrences of the same oneof message merge field by field.
  match (id, previous) {
    (6, Some(LogMessage(level~, message~))) => {
      code = level
      text = message
    }
    (7, Some(SessionLog(status~, checkpoint_path~, msg~))) => {
      code = status
      text = checkpoint_path
      detail = msg
    }
    (8, Some(TaggedRunMetadata(tag~, run_metadata~))) => {
      text = tag
      binary = run_metadata
    }
    _ => ()
  }
  let r = cursor(data)
  while r.next() is Some(f) {
    match (id, f.id, f.wire) {
      (6, 1, 0) | (7, 1, 0) => code = f.n.to_int()
      (6, 2, 2) | (7, 2, 2) | (8, 1, 2) => text = @utf8.decode_lossy(f.data)
      (7, 3, 2) => detail = @utf8.decode_lossy(f.data)
      (8, 2, 2) => binary = f.data.to_owned()
      _ => ()
    }
  }
  match id {
    6 => LogMessage(level=code, message=text)
    7 => SessionLog(status=code, checkpoint_path=text, msg=detail)
    _ => TaggedRunMetadata(tag=text, run_metadata=binary)
  }
}

///|
/// Preserve opaque payloads and extensions when FileWriter updates the envelope.
pub fn replace_header(
  event : Bytes,
  step : Int64?,
  time : Double?,
) -> Bytes raise LogError {
  let body = Buffer()
  let r = cursor(event)
  let mut n = 0L
  let mut t = 0.0
  while r.pos < event.length() {
    let start = r.pos
    guard r.next() is Some(f) else { break }
    match (f.id, f.wire) {
      (1, 1) => t = f.n.reinterpret_as_double()
      (2, 0) => n = f.n.reinterpret_as_int64()
      _ => body.write_bytesview(event[start:r.pos])
    }
  }
  let p = event_header(step.unwrap_or(n), time.unwrap_or(t))
  p.buf.write_bytesview(body.to_bytes())
  p.bytes()
}
