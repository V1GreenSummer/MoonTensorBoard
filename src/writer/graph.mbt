///|
pub async fn SummaryWriter::add_onnx_graph(
  self : SummaryWriter,
  path : String,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
  max_external_bytes~ : Int64 = 67108864L,
) -> Unit {
  self.prepare_summary()
  self.add_graph(
    load_onnx_graph(path, tensorboardx=self.tensorboardx, max_external_bytes~),
    step~,
    walltime~,
  )
}

///|
pub async fn SummaryWriter::add_openvino_graph(
  self : SummaryWriter,
  path : String,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.prepare_summary()
  let graph = load_openvino_graph(path, tensorboardx=self.tensorboardx)
  self.add_graph(graph, step~, walltime~)
}

///|
/// Decode an encoded OpenVINO IR document using its XML declaration.
pub async fn SummaryWriter::add_openvino_bytes(
  self : SummaryWriter,
  data : Bytes,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.prepare_summary()
  self.add_openvino_xml(ir_decode(data), step~, walltime~)
}

///|
/// Import an OpenVINO IR graph from memory.
pub async fn SummaryWriter::add_openvino_xml(
  self : SummaryWriter,
  xml : String,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.prepare_summary()
  self.add_graph(openvino_graph_def(xml, self.tensorboardx), step~, walltime~)
}
