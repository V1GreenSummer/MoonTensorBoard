///|
/// Offsets are 64-bit even though a materialized protobuf field is smaller.
#derive(Eq, Hash)
priv struct OnnxRange {
  location : String
  offset : Int64
  length : Int64?
}

///|
priv struct OnnxWeights {
  data : Map[OnnxRange, BytesView]
  mut remaining : Int64
}

///|
fn onnx_location(name : String) -> String raise LogError {
  let bad = LogError::Invalid("invalid ONNX external data location")
  guard !name.has_prefix("/") &&
    !name.has_suffix("/") &&
    !name.has_suffix("/.") &&
    !name.has_suffix("/..") &&
    !name.contains("\\") &&
    !name.contains(":") &&
    !name.contains("\u0000") else {
    raise bad
  }
  let parts = []
  for part in name.split("/") {
    if part == ".." {
      guard parts.pop() is Some(_) else { raise bad }
    } else if part != "." && !part.is_empty() {
      parts.push(part.to_owned())
    }
  }
  guard !parts.is_empty() else { raise bad }
  let location = parts.join("/")
  guard !location.contains("..") else { raise bad }
  location
}

///|
fn onnx_bound(text : String) -> Int64 raise LogError {
  let n = @string.parse_int64(text.trim(), radix=10) catch {
    _ => raise LogError::Invalid("invalid ONNX external data offset or length")
  }
  guard n >= 0L else {
    raise LogError::Invalid("negative ONNX external data offset or length")
  }
  n
}

///|
/// Do not expand packed tensor elements or copy inline payloads while
/// discovering references. The last known proto2 enum value wins.
fn onnx_range(data : BytesView) -> OnnxRange? raise LogError {
  let c = cursor(data)
  let mut external = false
  let entries = []
  while c.next() is Some(f) {
    if f.id == 14 && f.wire == 0 && f.n <= 1UL {
      external = f.n == 1UL
    }
    if f.id == 13 && f.wire == 2 {
      entries.push(f.data)
    }
  }
  if !external {
    return None
  }
  let info : Map[String, String] = Map([])
  for entry in entries {
    let key = string_field(entry, 1)
    if key is ("location" | "offset" | "length") {
      info[key] = string_field(entry, 2)
    }
  }
  let location = onnx_location(info.get("location").unwrap_or(""))
  let offset = onnx_bound(info.get("offset").unwrap_or("0"))
  let length = match info.get("length") {
    Some(text) => Some(onnx_bound(text))
    None => None
  }
  Some({ location, offset, length, })
}

///|
/// GraphDef only prints tensors from attributes and nested graph text.
/// Top-level initializers, function bodies and abbreviated graph lists
/// still need their locations and ranges validated.
fn onnx_requests(
  binary : Bytes,
  compat : Bool,
) -> Map[String, Array[(OnnxRange, Bool)]] raise LogError {
  let requests : Map[String, Array[(OnnxRange, Bool)]] = Map([])
  fn tensor(data : BytesView, visible : Bool) -> Unit raise LogError {
    if onnx_range(data) is Some(r) {
      if !requests.contains(r.location) {
        requests[r.location] = []
      }
      requests[r.location].push((r, visible))
    }
  }
  fn visit(
    graph : BytesView,
    depth : Int32,
    local_fn : Bool,
    visible : Bool,
  ) -> Unit raise LogError {
    guard depth < 64 else {
      raise LogError::Invalid("ONNX graph nesting limit")
    }
    if !local_fn {
      for init in repeated_bytes(graph, 5) {
        tensor(init, depth > 0 && visible)
      }
    }
    for
      node in repeated_bytes(graph, if local_fn && depth == 0 { 7 } else { 1 }) {
      for attr in repeated_bytes(node, 5) {
        let fields = onnx_fields(attr, "AttributeProto")
        let mut kind = 0
        for f in fields {
          if f.id == 20 {
            kind = f.n.to_int()
          }
        }
        for f in fields {
          match f.id {
            5 | 10 => tensor(f.data, visible)
            6 if kind == 5 => visit(f.data, depth + 1, local_fn, visible)
            11 if kind == 10 =>
              visit(f.data, depth + 1, local_fn, visible && depth > 0)
            _ => ()
          }
        }
      }
    }
  }
  visit(onnx_merge(repeated_bytes(binary, 7)), 0, false, compat)
  for func in repeated_bytes(binary, 25) {
    visit(func, 0, true, false)
  }
  requests
}

///|
fn OnnxWeights::reserve(
  self : OnnxWeights,
  r : OnnxRange,
  size : Int64,
  visible : Bool,
) -> Int32? raise LogError {
  guard r.offset <= size else {
    raise LogError::Invalid("ONNX external offset exceeds file size")
  }
  let available = size - r.offset
  let count = r.length.unwrap_or(available)
  guard count <= available else {
    raise LogError::Invalid("ONNX external length exceeds available data")
  }
  if !visible {
    return None
  }
  guard count <= self.remaining && count <= 2147483647L else {
    raise LogError::Invalid("ONNX external tensor text exceeds byte budget")
  }
  self.remaining -= count
  if self.data.contains(r) {
    return None
  }
  Some(count.to_int())
}

///|
fn onnx_memory_weights(
  binary : Bytes,
  compat : Bool,
  files : Map[String, Bytes],
  limit : Int64,
) -> OnnxWeights raise LogError {
  guard limit >= 0L else {
    raise LogError::Invalid("negative ONNX external byte limit")
  }
  let weights = OnnxWeights::{ data: Map([]), remaining: limit, }
  for location, requests in onnx_requests(binary, compat) {
    guard files.get(location) is Some(data) else {
      raise LogError::Invalid("missing ONNX external data: " + location)
    }
    for request in requests {
      let (r, visible) = request
      if weights.reserve(r, data.length().to_int64(), visible) is Some(n) {
        let start = r.offset.to_int()
        weights.data[r] = data[start:start + n]
      }
    }
  }
  weights
}

///|
async fn onnx_file_weights(
  binary : Bytes,
  compat : Bool,
  dir : String,
  limit : Int64,
) -> OnnxWeights {
  guard limit >= 0L else {
    raise LogError::Invalid("negative ONNX external byte limit")
  }
  let weights = OnnxWeights::{ data: Map([]), remaining: limit, }
  let groups = onnx_requests(binary, compat)
  if groups.is_empty() {
    return weights
  }
  let root = @fs.realpath(dir)
  for location, requests in groups {
    let mut path = root.trim_end(chars="/").to_owned()
    let parts = location.split("/").collect()
    for i, part in parts {
      path = path + "/" + part.to_owned()
      let kind = @fs.kind(path, follow_symlink=false)
      guard (if i + 1 == parts.length() {
        kind is Regular
      } else {
        kind is Directory
      }) else {
        raise LogError::Invalid(
          "expected regular ONNX data file without symbolic links",
        )
      }
    }
    guard @fs.realpath(path) == path else {
      raise LogError::Invalid("invalid ONNX external data path")
    }
    let file = @fs.open(path, mode=ReadOnly)
    defer file.close()
    guard file.kind() is Regular else {
      raise LogError::Invalid("invalid ONNX data file")
    }
    // Where procfs is mounted, verify the opened descriptor as well as
    // the path, before reading any part of the file.
    verify_open_path(file, path)
    let size = file.size()
    for request in requests {
      let (r, visible) = request
      if weights.reserve(r, size, visible) is Some(n) {
        let raw = if n == 0 { b"" } else { file.at(r.offset).read_exactly(n) }
        weights.data[r] = raw[:]
      }
    }
  }
  weights
}

///|
/// Match load_external_data_for_tensor: replace stale raw_data, clear
/// external_data and explicitly set data_location to DEFAULT.
fn onnx_render_fields(
  data : BytesView,
  kind : String,
  weights : OnnxWeights?,
) -> Array[Field] raise LogError {
  let fields = onnx_fields(data, kind)
  if kind == "TensorProto" &&
    weights is Some(store) &&
    !store.data.is_empty() &&
    onnx_range(data) is Some(key) &&
    store.data.get(key) is Some(raw) {
    let result = fields.filter(f => f.id != 9 && f.id != 13 && f.id != 14)
    result.push({ id: 9, wire: 2, n: 0UL, data: raw, })
    result.push({ id: 14, wire: 0, n: 0UL, data: b""[:], })
    result.sort_by((a, b) => a.id.compare(b.id))
    return result
  }
  fields
}

///|
/// Native Unix Fd has the OS Int32 ABI. Use it only for the procfs
/// post-open path check, never as a Windows HANDLE.
#cfg(not(platform="windows"))
fn unix_fd(fd : @types.Fd) -> Int32 = "%identity"

///|
#cfg(not(platform="windows"))
async fn verify_open_path(file : @fs.File, path : String) -> Unit {
  if @fs.exists("/proc/self/fd") {
    let actual = @fs.realpath("/proc/self/fd/" + unix_fd(file.fd()).to_string())
    guard actual == path else {
      raise LogError::Invalid("ONNX external data file changed")
    }
  }
}

///|
#cfg(platform="windows")
async fn verify_open_path(_file : @fs.File, _path : String) -> Unit {
  // Windows has no procfs. The component and canonical path checks still apply.
  ()
}
