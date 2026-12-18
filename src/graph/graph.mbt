///|
/// Use views so large initializer tensors are skipped without copying.
pub fn repeated_bytes(
  data : BytesView,
  field : Int32,
) -> Array[BytesView] raise LogError {
  let c = cursor(data)
  let out = []
  while c.next() is Some(f) {
    if f.id == field && f.wire == 2 {
      out.push(f.data)
    }
  }
  out
}

///|
pub fn string_field(data : BytesView, field : Int32) -> String raise LogError {
  let c = cursor(data)
  let mut last = b""[:]
  while c.next() is Some(f) {
    if f.id == field && f.wire == 2 {
      last = f.data
    }
  }
  @utf8.decode_lossy(last)
}

///|
pub fn graph_attr(node : Proto, key : String, data : Proto) -> Unit {
  let entry = msg()
  entry.str(1, key)
  entry.sub(2, data)
  node.sub(5, entry)
}

///|
pub fn finish_graph(graph : Proto) -> Bytes {
  let version = msg()
  version.num(1, 22L)
  graph.sub(4, version)
  graph.bytes()
}

///|
/// tensorboardX emits one NodeDef per OpenVINO edge and one per ONNX operator.
pub fn legacy_node(
  graph : Proto,
  name : String,
  op : String,
  inputs : Array[String],
  parameters : String,
) -> Unit {
  let n = msg()
  n.str(1, name)
  n.str(2, op)
  for input in inputs {
    n.str(3, input)
  }
  let attr = msg()
  attr.str(2, parameters)
  graph_attr(n, "parameters", attr)
  graph.sub(1, n)
}

///|
/// Minimal TensorFlow NodeDef for visualization. For complete attributes use add_graph.
pub(all) struct GraphNode {
  name : String
  op : String
  inputs : Array[String]
}

///|
pub fn graph_nodes_bytes(nodes : Array[GraphNode]) -> Bytes raise LogError {
  let graph = msg()
  let seen : Map[String, Bool] = Map([])
  for node in nodes {
    guard !node.name.is_empty() &&
      !node.op.is_empty() &&
      !seen.contains(node.name) else {
      raise LogError::Invalid("empty or duplicate graph node")
    }
    seen[node.name] = true
    let n = msg()
    n.str(1, node.name)
    n.str(2, node.op)
    for input in node.inputs {
      n.str(3, input)
    }
    graph.sub(1, n)
  }
  graph.bytes()
}
