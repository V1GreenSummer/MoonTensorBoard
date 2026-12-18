///|
/// Reproduce Python AttributeProto.ListFields() in field-number order.
fn legacy_attr(a : BytesView, weights? : OnnxWeights) -> String raise LogError {
  let fields : Map[Int32, Array[String]] = Map([])
  for f in onnx_fields(a, "AttributeProto") {
    let (_, t, _) = onnx_field("AttributeProto", f.id)
    let values = match t {
      "float" | "int64" | "AttributeType" => onnx_scalars(f, t, true)
      "string" => [@utf8.decode_lossy(f.data)]
      "bytes" => [onnx_quote(f.data, python=true)]
      "GraphProto" if f.id == 11 => [graph_list_entry(f.data)]
      _ => [onnx_text(f.data, t, "", weights?)]
    }
    if !fields.contains(f.id) {
      fields[f.id] = []
    }
    fields[f.id].append(values)
  }
  let ids = fields.keys().collect()
  ids.sort()
  ids
  .map(id => {
    let items = fields[id]
    let (_, _, mode) = onnx_field("AttributeProto", id)
    if mode == Repeated {
      "[" + items.join(", ") + "]"
    } else {
      items.join("")
    }
  })
  .join(" = ")
}

///|
fn legacy_onnx(g : BytesView, weights? : OnnxWeights) -> Bytes raise LogError {
  let graph = msg()
  for id in [11, 12] {
    for v in repeated_bytes(g, id) {
      let n = msg()
      n.str(1, string_field(v, 1))
      n.str(2, "Variable")
      onnx_type(n, v, compat=true)
      graph.sub(1, n)
    }
  }
  for n in repeated_bytes(g, 1) {
    let outputs = repeated_bytes(n, 2)
    guard !outputs.is_empty() else {
      raise LogError::Invalid("missing ONNX output")
    }
    let inputs = repeated_bytes(n, 1).map(item => @utf8.decode_lossy(item))
    let attrs = repeated_bytes(n, 5).map(item => legacy_attr(item, weights?))
    legacy_node(
      graph,
      @utf8.decode_lossy(outputs[0]),
      string_field(n, 4),
      inputs,
      attrs.join(", "),
    )
  }
  finish_graph(graph)
}
