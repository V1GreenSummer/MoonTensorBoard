///|
#derive(Eq)
priv enum OnnxMode {
  Single
  Repeated
  Choice
}

///|
/// Concatenating singular message fragments implements protobuf MergeFrom.
/// Keep a view in the usual case, including large initializer payloads.
fn onnx_merge(parts : Array[BytesView]) -> BytesView {
  if parts.length() == 1 {
    return parts[0]
  }
  let out = Buffer()
  for part in parts {
    out.write_bytesview(part)
  }
  out.to_bytes()[:]
}

///|
/// Materialize the fields a proto2 reader exposes through ListFields.
/// The schema generator checks that each message has at most one oneof.
fn onnx_fields(data : BytesView, kind : String) -> Array[Field] raise LogError {
  let groups : Map[Int32, Array[Field]] = Map([])
  let mut choice = 0
  let c = cursor(data)
  while c.next() is Some(f) {
    let (label, t, mode) = onnx_field(kind, f.id)
    if label.is_empty() {
      continue
    }
    let wire = match t {
      "double" => 1
      "float" => 5
      "int32" | "int64" | "uint64" | "AttributeType" | "DataLocation" => 0
      _ => 2
    }
    if f.wire != wire && !(mode == Repeated && f.wire == 2) {
      continue
    }
    if wire != 2 && f.wire == 2 && f.data.is_empty() {
      continue
    }
    if (t == "AttributeType" || t == "DataLocation") &&
      onnx_enum(t, f.n.to_int()) == f.n.to_int().to_string() {
      continue
    }
    if mode == Choice && choice != f.id {
      if choice != 0 {
        groups[choice].clear()
      }
      choice = f.id
    }
    let message = wire == 2 && t != "bytes" && t != "string"
    if !groups.contains(f.id) || (mode != Repeated && !message) {
      groups[f.id] = []
    }
    groups[f.id].push(f)
  }
  let ids = groups.keys().collect()
  ids.sort()
  let fields = []
  for id in ids {
    let items = groups[id]
    let (_, _, mode) = onnx_field(kind, id)
    if mode != Repeated && items.length() > 1 {
      fields.push({ ..items[0], data: onnx_merge(items.map(x => x.data)), })
    } else {
      fields.append(items)
    }
  }
  fields
}
