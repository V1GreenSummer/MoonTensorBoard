///|
/// Convert a standalone ONNX GraphProto, not the enclosing ModelProto.
/// Accept generated bindings implementing moonbitlang/protobuf.Write.
pub fn[T : @protobuf.Write] parse_onnx_graph(graph : T) -> Bytes raise LogError {
  parse_onnx_graph_bytes(proto_bytes(graph, "ONNX graph"))
}

///|
/// Read the serialized GraphProto used by tensorboardX.onnx_graph.parse.
/// External data must already be resolved by the caller.
pub fn parse_onnx_graph_bytes(graph : Bytes) -> Bytes raise LogError {
  legacy_onnx(graph[:])
}
