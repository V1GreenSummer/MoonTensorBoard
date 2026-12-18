///|
/// A graph producer needs only the writer's mode and two lifecycle callbacks.
pub(all) struct GraphSink {
  tensorboardx : Bool
  prepare : async () -> Unit
  publish : async (Bytes, Bytes, Int64, Double) -> Unit
}

///|
async fn GraphSink::prepare_summary(self : GraphSink) -> Unit {
  (self.prepare)()
}

///|
async fn GraphSink::add_graph(
  self : GraphSink,
  data : Bytes,
  run_metadata~ : Bytes,
  step~ : Int64,
  walltime~ : Double,
) -> Unit {
  (self.publish)(data, run_metadata, step, walltime)
}
