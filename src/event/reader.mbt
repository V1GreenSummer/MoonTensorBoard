///|
/// Raw event bytes are kept for lossless forwarding of unfamiliar plugins.
pub struct Event {
  what : EventData?
  wall_time : Double
  step : Int64
  file_version : String?
  graph_def : Bytes?
  values : Array[SummaryValue]
  raw : Bytes
}

///|
pub struct SummaryValue {
  tag : String
  plugin_name : String
  display_name : String
  summary_description : String
  plugin_data : Bytes
  payload : Payload
}

///|
pub(all) enum Payload {
  Scalar(Double)
  Distribution(Histogram)
  Image(width~ : Int32, height~ : Int32, channels~ : Int32, encoded~ : Bytes)
  Audio(rate~ : Double, channels~ : Int32, frames~ : Int64, encoded~ : Bytes)
  Tensor(Tensor)
  Metadata
}

///|
/// Numeric tensor_content and packed float_val bytes use little endian.
pub struct Tensor {
  dtype : Int32
  shape : Array[Int64]
  content : Bytes
  strings : Array[Bytes]
  raw : Bytes
}

///|
/// Return stored float32 values (without TensorProto broadcast expansion).
pub fn Tensor::floats(self : Tensor) -> Array[Double] raise LogError {
  guard self.dtype == 1 && self.content.length() % 4 == 0 else {
    raise LogError::Invalid("not float32 data")
  }
  Array::makei(self.content.length() / 4, i => {
    Float::reinterpret_from_uint(read32(self.content, 4 * i)).to_double()
  })
}

///|
fn decode_histogram(data : BytesView) -> Histogram raise LogError {
  let stats = Array::make(5, 0.0)
  let limits = []
  let counts = []
  let r = cursor(data)
  while r.next() is Some(f) {
    if f.id <= 5 && f.wire == 1 {
      stats[f.id - 1] = f.n.reinterpret_as_double()
    } else if f.id == 6 || f.id == 7 {
      let dest = if f.id == 6 { limits } else { counts }
      if f.wire == 1 {
        dest.push(f.n.reinterpret_as_double())
      }
      if f.wire == 2 {
        guard f.data.length() % 8 == 0 else {
          raise LogError::Corrupt("bad packed double")
        }
        for i = 0; i < f.data.length(); i = i + 8 {
          dest.push(read64(f.data, i).reinterpret_as_double())
        }
      }
    }
  }
  // HistogramProto has two independent repeated fields. Only the
  // high-level writer requires matching counts and limits.
  {
    min: stats[0],
    max: stats[1],
    count: stats[2],
    sum: stats[3],
    sum_squares: stats[4],
    limits,
    counts,
  }
}

///|
fn decode_tensor(data : BytesView) -> Tensor raise LogError {
  let mut dtype = 0
  let shape = []
  let strings = []
  let content = Buffer()
  let r = cursor(data)
  while r.next() is Some(f) {
    match (f.id, f.wire) {
      (1, 0) => dtype = f.n.to_int()
      (2, 2) => {
        let dims = cursor(f.data)
        while dims.next() is Some(d) {
          if d.id == 2 {
            let sub = cursor(d.data)
            let mut size = 0L
            while sub.next() is Some(s) {
              if s.id == 1 {
                size = s.n.reinterpret_as_int64()
              }
            }
            shape.push(size)
          }
        }
      }
      (4, 2) | (5, 2) => content.write_bytes(f.data)
      (5, 5) => content.write_float_le(Float::from_double(f.float()))
      (8, 2) => strings.push(f.data.to_owned())
      _ => ()
    }
  }
  { dtype, shape, strings, content: content.to_bytes(), raw: data.to_owned(), }
}

///|
fn decode_media(data : BytesView, audio : Bool) -> Payload raise LogError {
  let mut rate = 0.0
  let mut height = 0
  let mut second = 0
  let mut third = 0L
  let mut encoded = b""
  let r = cursor(data)
  while r.next() is Some(f) {
    match f.id {
      1 => if audio { rate = f.float() } else { height = f.n.to_int() }
      2 => second = f.n.to_int()
      3 => third = f.n.reinterpret_as_int64()
      4 => encoded = f.data.to_owned()
      _ => ()
    }
  }
  if audio {
    Audio(rate~, channels=second, frames=third, encoded~)
  } else {
    Image(width=second, height~, channels=third.to_int(), encoded~)
  }
}

///|
pub fn decode_value(data : BytesView) -> SummaryValue raise LogError {
  let mut tag = ""
  let mut plugin_name = ""
  let mut display_name = ""
  let mut summary_description = ""
  let mut plugin_data = b""
  let mut payload : Payload = Metadata
  let r = cursor(data)
  while r.next() is Some(f) {
    match (f.id, f.wire) {
      (1, 2) => tag = @utf8.decode_lossy(f.data)
      (2, 5) => payload = Scalar(f.float())
      (4, 2) | (6, 2) => payload = decode_media(f.data, f.id == 6)
      (5, 2) => payload = Distribution(decode_histogram(f.data))
      (8, 2) => payload = Tensor(decode_tensor(f.data))
      (9, 2) => {
        let m = cursor(f.data)
        while m.next() is Some(sub) {
          if sub.id == 2 {
            display_name = @utf8.decode_lossy(sub.data)
          }
          if sub.id == 3 {
            summary_description = @utf8.decode_lossy(sub.data)
          }
          if sub.id == 1 {
            let p = cursor(sub.data)
            while p.next() is Some(item) {
              if item.id == 1 {
                plugin_name = @utf8.decode_lossy(item.data)
              }
              if item.id == 2 {
                plugin_data = item.data.to_owned()
              }
            }
          }
        }
      }
      _ => ()
    }
  }
  { tag, plugin_name, display_name, summary_description, plugin_data, payload, }
}

///|
pub fn decode_event(raw : Bytes) -> Event raise LogError {
  let mut wall_time = 0.0
  let mut step = 0L
  let mut what : EventData? = None
  let values = []
  let mut summaries : Buffer? = None
  let r = cursor(raw)
  while r.next() is Some(f) {
    if f.wire == 2 && f.id >= 3 && f.id <= 9 && f.id != 5 {
      if summaries is Some(_) {
        summaries = None
        values.clear()
      }
    }
    match (f.id, f.wire) {
      (1, 1) => wall_time = f.n.reinterpret_as_double()
      (2, 0) => step = f.n.reinterpret_as_int64()
      (3, 2) => what = Some(FileVersion(@utf8.decode_lossy(f.data)))
      (4, 2) => what = Some(GraphDef(f.data.to_owned()))
      (5, 2) => {
        what = None
        let buf = summaries.unwrap_or(Buffer())
        buf.write_bytes(f.data)
        summaries = Some(buf)
        let s = cursor(f.data)
        while s.next() is Some(v) {
          if v.id == 1 && v.wire == 2 {
            values.push(decode_value(v.data))
          }
        }
      }
      (6, 2) | (7, 2) | (8, 2) => what = Some(event_nested(f.id, f.data, what))
      (9, 2) => what = Some(MetaGraphDef(f.data.to_owned()))
      _ => ()
    }
  }
  if summaries is Some(buf) {
    what = Some(Summary(buf.to_bytes()))
  }
  let file_version = if what is Some(FileVersion(v)) { Some(v) } else { None }
  let graph_def = if what is Some(GraphDef(b)) { Some(b) } else { None }
  { wall_time, step, what, file_version, graph_def, values, raw, }
}

///|
/// Read one checked record at a time. The offset only advances on success.
pub struct EventReader {
  priv file : @fs.File
  priv mut pos : Int64
  priv limit : Int32
  priv mut closed : Bool
}

///|
pub async fn EventReader::open(
  path : String,
  max_bytes~ : Int32 = 67108864,
) -> EventReader {
  guard max_bytes > 0 else {
    raise LogError::Invalid("invalid record size limit")
  }
  {
    file: @fs.open(path, mode=ReadOnly),
    pos: 0L,
    limit: max_bytes,
    closed: false,
  }
}

///|
pub fn EventReader::close(self : EventReader) -> Unit {
  if !self.closed {
    self.closed = true
    self.file.close()
  }
}

///|
/// With tail=true an incomplete final record can be retried later.
/// CRC failures always raise, even in tail mode.
pub async fn EventReader::next(
  self : EventReader,
  tail~ : Bool = false,
) -> Event? {
  let start = self.pos
  guard self.next_record(tail~) is Some(raw) else { return None }
  errdefer {
    self.pos = start
  }
  let e = decode_event(raw)
  Some(e)
}

///|
/// Read arbitrary TFRecord payloads without assuming an Event schema.
pub async fn EventReader::next_record(
  self : EventReader,
  tail~ : Bool = false,
) -> Bytes? {
  guard !self.closed else { raise LogError::Closed }
  let p = self.pos
  let available = self.file.size() - p
  if available == 0L {
    return None
  }
  if available < 12L {
    if tail && available > 0L {
      return None
    }
    raise LogError::Corrupt("truncated header at \{p}")
  }
  let h = self.file.read_exactly_at(12, position=p)
  guard read32(h, 8) == masked_crc(h[:8]) else {
    raise LogError::Corrupt("length CRC at \{p}")
  }
  let len = read64(h, 0)
  guard len <= self.limit.to_uint64() else {
    raise LogError::Corrupt("record exceeds limit at \{p}")
  }
  let n = len.to_int()
  if available < n.to_int64() + 16L {
    if tail {
      return None
    }
    raise LogError::Corrupt("truncated payload at \{p}")
  }
  let raw = if n == 0 {
    b""
  } else {
    self.file.read_exactly_at(n, position=p + 12L)
  }
  let check = self.file.read_exactly_at(4, position=p + 12L + n.to_int64())
  guard read32(check, 0) == masked_crc(raw) else {
    raise LogError::Corrupt("data CRC at \{p}")
  }
  self.pos += n.to_int64() + 16L
  Some(raw)
}

///|
pub async fn read_events(path : String) -> Array[Event] {
  let reader = EventReader::open(path)
  defer reader.close()
  let out = []
  while reader.next() is Some(e) {
    out.push(e)
  }
  out
}

///|
pub fn Tensor::numbers(self : Tensor) -> Array[Double] raise LogError {
  decode_numbers(self.dtype, self.content)
}
