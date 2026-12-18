///|
/// FileWriter updates the caller's Event header before enqueueing a snapshot.
pub async fn SummaryWriter::add_event_proto(
  self : SummaryWriter,
  event : @proto.Event,
  step? : Int64,
  walltime? : Double,
) -> Unit {
  let (n, time) = self.event_overrides(step, walltime)
  if n is Some(v) {
    event.step = v
  }
  if time is Some(v) {
    event.wall_time = v
  }
  self.write_event(proto_bytes(event, "Event"))
}

///|
pub async fn SummaryWriter::add_summary_proto(
  self : SummaryWriter,
  summary : @proto.Summary,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.add_summary(proto_bytes(summary, "Summary"), step~, walltime~)
}

///|
/// Pass an already converted GraphDef. RunMetadata is defined outside
/// tensorboardX and may come from any moonbitlang/protobuf binding.
pub async fn SummaryWriter::add_graph_proto(
  self : SummaryWriter,
  graph : @proto.GraphDef,
  run_metadata? : &@protobuf.Write,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let raw = proto_bytes(graph, "GraphDef")
  let metadata = match run_metadata {
    Some(m) => Some(proto_bytes(m, "RunMetadata"))
    None => None
  }
  self.add_graph(raw, run_metadata?=metadata, step~, walltime~)
}

///|
pub async fn EventFileWriter::add_event_proto(
  self : EventFileWriter,
  event : @proto.Event,
) -> Unit {
  self.add_serialized_event(proto_bytes(event, "Event"))
}

///|
pub async fn EventsWriter::write_event_proto(
  self : EventsWriter,
  event : @proto.Event,
) -> Unit {
  self.write_serialized_event(proto_bytes(event, "Event"))
}
