///|
/// OpenVINO IR layer and edge topology. No external weights are read.
pub fn openvino_graph(xml : String) -> Array[GraphNode] raise LogError {
  let (nodes, _) = ir_topology(xml)
  nodes
}

///|
fn ir_topology(
  xml : String,
  compat~ : Bool = false,
) -> (Array[GraphNode], Array[(String, String)]) raise LogError {
  let nodes : Array[GraphNode] = []
  let ids : Map[String, Int32] = Map([])
  let edges = []
  ir_entries(xml, compat, (section, attrs) => {
    if section == "layers" {
      guard attrs.get("id") is Some(id) &&
        attrs.get("name") is Some(name) &&
        (compat || !ids.contains(id)) else {
        raise LogError::Invalid("invalid OpenVINO layer")
      }
      ids[id] = nodes.length()
      nodes.push({ name, op: attrs.get("type").unwrap_or("op"), inputs: [], })
    }
    if section == "edges" {
      guard attrs.get("from-layer") is Some(src) &&
        attrs.get("to-layer") is Some(dst) else {
        raise LogError::Invalid("invalid OpenVINO edge")
      }
      edges.push((src, dst))
    }
  })
  guard compat || !nodes.is_empty() else {
    raise LogError::Invalid("missing OpenVINO layers")
  }
  let links = []
  for edge in edges {
    let (src, dst) = edge
    guard ids.get(src) is Some(i) && ids.get(dst) is Some(j) else {
      raise LogError::Invalid("unknown layer")
    }
    nodes[j].inputs.push(nodes[i].name)
    links.push((nodes[i].name, nodes[j].name))
  }
  (nodes, links)
}

///|
/// Load an OpenVINO XML file without creating an event writer. Like
/// load_onnx_graph, the default layout follows tensorboardX.
pub async fn load_openvino_graph(
  path : String,
  tensorboardx~ : Bool = true,
) -> Bytes {
  openvino_graph_def(ir_decode(@fs.read_binary(path)), tensorboardx)
}

///|
pub fn openvino_graph_def(xml : String, compat : Bool) -> Bytes raise LogError {
  let (nodes, links) = ir_topology(xml, compat~)
  if compat {
    let graph = msg()
    for (src, dst) in links {
      legacy_node(graph, dst, "op", [src], "")
    }
    finish_graph(graph)
  } else {
    graph_nodes_bytes(nodes)
  }
}
