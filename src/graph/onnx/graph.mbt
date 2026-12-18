///|
fn onnx_type(
  node : Proto,
  value : BytesView,
  compat~ : Bool = false,
) -> Unit raise LogError {
  let mut has_type = false
  let mut has_shape = false
  for typ in onnx_fields(value, "ValueInfoProto") {
    if typ.id != 2 {
      continue
    }
    for tensor in onnx_fields(typ.data, "TypeProto") {
      if tensor.id != 1 {
        continue
      }
      for f in onnx_fields(tensor.data, "Tensor") {
        if f.id == 1 {
          has_type = true
          let dtype = msg()
          // ONNX elem_type -> TensorFlow DataType.
          let types = [0, 1, 4, 6, 17, 5, 3, 9, 7, 10, 19, 2, 22, 23, 8, 18, 14]
          if compat {
            dtype.num(6, f.n.reinterpret_as_int64())
            graph_attr(node, "dtype", dtype)
          } else if f.n < types.length().to_uint64() {
            dtype.num(6, types[f.n.to_int()].to_int64())
            graph_attr(node, "dtype", dtype)
          }
        }
        if f.id == 2 {
          has_shape = true
          let shape = msg()
          for dim in repeated_bytes(f.data, 1) {
            let d = msg()
            let mut size = if compat { 0L } else { -1L }
            for v in onnx_fields(dim, "Dimension") {
              if v.id == 1 {
                size = v.n.reinterpret_as_int64()
              }
              if v.id == 2 && !compat {
                d.str(2, @utf8.decode_lossy(v.data))
              }
            }
            d.num(1, size)
            shape.sub(2, d)
          }
          let attr = msg()
          attr.sub(7, shape)
          graph_attr(node, "shape", attr)
        }
      }
    }
  }
  if compat && !has_type {
    let attr = msg()
    attr.num(6, 0L)
    graph_attr(node, "dtype", attr)
  }
  if compat && !has_shape {
    let attr = msg()
    attr.sub(7, msg())
    graph_attr(node, "shape", attr)
  }
}

///|
fn onnx_binary(model : Bytes, format : String) -> Bytes raise LogError {
  match format {
    "protobuf" => model
    "json" => onnx_json(model)
    "textproto" => onnx_pbtxt(model)
    "onnxtxt" => onnx_ir(model)
    _ => raise LogError::Invalid("unsupported ONNX format")
  }
}

///|
/// Convert an ONNX model to a GraphDef without filesystem access.
/// Supply sidecar file contents by normalized relative location.
pub fn onnx_graph(
  model : Bytes,
  tensorboardx~ : Bool = false,
  format~ : String = "protobuf",
  external_data~ : Map[String, Bytes] = Map([]),
  max_external_bytes~ : Int64 = 67108864L,
) -> Bytes raise LogError {
  let binary = onnx_binary(model, format)
  let weights = onnx_memory_weights(
    binary, tensorboardx, external_data, max_external_bytes,
  )
  onnx_graph_def(binary, tensorboardx, weights)
}

///|
/// Read an ONNX model and resolve relative external tensors within its directory.
pub async fn load_onnx_graph(
  path : String,
  tensorboardx~ : Bool = true,
  max_external_bytes~ : Int64 = 67108864L,
) -> Bytes {
  let format = if path.has_suffix(".json") || path.has_suffix(".onnxjson") {
    "json"
  } else if path.has_suffix(".onnxtxt") || path.has_suffix(".onnxtext") {
    "onnxtxt"
  } else if [".pbtxt", ".textproto", ".txtpb", ".prototxt"].any(s => {
      path.has_suffix(s[:])
    }) {
    "textproto"
  } else {
    "protobuf"
  }
  let dir = match path.rev_split_once("/") {
    Some(("", _)) => "/"
    Some((parent, _)) => parent.to_owned()
    None => "."
  }
  let binary = onnx_binary(@fs.read_binary(path), format)
  let weights = onnx_file_weights(binary, tensorboardx, dir, max_external_bytes)
  onnx_graph_def(binary, tensorboardx, weights)
}

///|
fn onnx_graph_def(
  binary : Bytes,
  tensorboardx : Bool,
  weights : OnnxWeights,
) -> Bytes raise LogError {
  let graphs = repeated_bytes(binary, 7)
  if tensorboardx {
    return legacy_onnx(onnx_merge(graphs), weights~)
  }
  guard !graphs.is_empty() else {
    raise LogError::Invalid("expected an ONNX graph")
  }
  let g = onnx_merge(graphs)
  let graph = msg()
  let known : Map[String, Bool] = Map([])
  let values : Map[String, BytesView] = Map([])
  for id in [11, 12, 13] {
    for value in repeated_bytes(g, id) {
      values[string_field(value, 1)] = value
    }
  }
  fn add(
    name : String,
    op : String,
    inputs : Array[String],
    params : String,
  ) -> Unit raise LogError {
    guard !name.is_empty() && !op.is_empty() && !known.contains(name) else {
      raise LogError::Invalid("invalid ONNX node " + name)
    }
    let node = msg()
    node.str(1, name)
    node.str(2, op)
    for input in inputs {
      if !input.is_empty() {
        node.str(3, input)
      }
    }
    if values.get(name) is Some(v) {
      onnx_type(node, v)
    }
    if !params.is_empty() {
      let attr = msg()
      attr.str(2, params)
      graph_attr(node, "parameters", attr)
    }
    known[name] = true
    graph.sub(1, node)
  }
  for init in repeated_bytes(g, 5) {
    add(string_field(init, 8), "Const", [], "")
  }
  for input in repeated_bytes(g, 11) {
    let name = string_field(input, 1)
    if !known.contains(name) {
      add(name, "Variable", [], "")
    }
  }
  for n in repeated_bytes(g, 1) {
    let outputs = repeated_bytes(n, 2).map(v => @utf8.decode_lossy(v))
    let inputs = repeated_bytes(n, 1).map(v => @utf8.decode_lossy(v))
    let params = []
    for a in repeated_bytes(n, 5) {
      let args = []
      for f in onnx_fields(a, "AttributeProto") {
        match (f.id, f.wire) {
          (2, 5) | (7, 5) => args.push(f.float().to_string())
          (3, 0) | (8, 0) => args.push(f.n.reinterpret_as_int64().to_string())
          (4, 2) | (9, 2) => args.push(@utf8.decode_lossy(f.data))
          (8, 2) => {
            let packed = cursor(f.data)
            while packed.pos < f.data.length() {
              args.push(packed.varint().reinterpret_as_int64().to_string())
            }
          }
          (7, 2) => {
            let packed = cursor(f.data)
            while packed.pos < f.data.length() {
              args.push(
                Float::reinterpret_from_uint(read32(packed.take(4), 0)).to_string(),
              )
            }
          }
          _ => ()
        }
      }
      params.push(string_field(a, 1) + "=" + args.join(","))
    }
    guard !outputs.is_empty() && !outputs[0].is_empty() else {
      raise LogError::Invalid("missing ONNX output")
    }
    add(outputs[0], string_field(n, 4), inputs, params.join(" "))
    for i, out in outputs {
      if i > 0 && !out.is_empty() {
        add(out, "Identity", [outputs[0] + ":" + i.to_string()], "")
      }
    }
  }
  guard !known.is_empty() else { raise LogError::Invalid("empty ONNX graph") }
  finish_graph(graph)
}
