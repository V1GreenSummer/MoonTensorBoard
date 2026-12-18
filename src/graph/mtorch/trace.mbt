///|
/// A single execution of a MoonBit model. Values from different executions
/// cannot be mixed. An operator is recorded only after it succeeds.
pub struct Trace {
  priv recorded : Array[JitNode]
  priv names : Map[String, Bool]
  priv mut finished : Bool
}

///|
pub struct TraceValue {
  name : String
  data : NumericArray
  priv owner : Trace
}

///|
fn Trace::record(
  self : Trace,
  name : String,
  op : String,
  inputs : Array[TraceValue],
  data : NumericArray,
  description : String,
  custom~ : Bool = false,
) -> TraceValue raise LogError {
  guard !self.finished &&
    !name.is_empty() &&
    !op.is_empty() &&
    !self.names.contains(name) else {
    raise LogError::Invalid("duplicate, empty or expired trace node")
  }
  data.check_shape()
  for source in inputs {
    guard physical_equal(source.owner, self) else {
      raise LogError::Invalid("foreign trace input")
    }
  }
  self.recorded.push({
    id: name,
    op,
    inputs: inputs.map(x => x.name),
    scope: if custom {
      "custom"
    } else {
      ""
    },
    dims: Some(data.shape.copy()),
    description,
  })
  self.names[name] = true
  { owner: self, name, data, }
}

///|
pub fn[T : NumericSource] Trace::input(
  self : Trace,
  name : String,
  data : T,
) -> TraceValue raise LogError {
  let data = data.to_numeric_array()
  self.record("input/" + name, "IO Node", [], data, "")
}

///|
/// Wrap an arbitrary computation and capture its actual inputs and result.
pub fn Trace::apply(
  self : Trace,
  name : String,
  op : String,
  inputs : Array[TraceValue],
  forward : (Array[NumericArray]) -> NumericArray raise,
  description~ : String = "{}",
) -> TraceValue raise {
  guard !self.finished &&
    !self.names.contains(name) &&
    !name.is_empty() &&
    !op.is_empty() else {
    raise LogError::Invalid("invalid trace node")
  }
  for input in inputs {
    guard physical_equal(input.owner, self) else {
      raise LogError::Invalid("foreign trace input")
    }
  }
  let result = forward(inputs.map(x => x.data))
  self.record(name, op, inputs, result, description, custom=true)
}

///|
/// Trace one forward pass. Return the results for normal training code.
/// Failed forwards emit neither a graph nor profiler data.
pub async fn GraphSink::add_model(
  self : GraphSink,
  forward : (Trace) -> Array[TraceValue] raise,
  tuple_output~ : Bool = false,
  step~ : Int64,
  walltime~ : Double,
) -> Array[NumericArray] {
  self.prepare_summary()
  let trace : Trace = { recorded: [], names: Map([]), finished: false, }
  defer {
    trace.finished = true
  }
  let outputs = forward(trace)
  guard !outputs.is_empty() else {
    raise LogError::Invalid("model has no outputs")
  }
  if tuple_output {
    guard outputs.all(v => physical_equal(v.owner, trace)) &&
      !trace.names.contains("output/output.1") else {
      raise LogError::Invalid("invalid tuple output")
    }
    let id = trace.fresh_id("tuple")
    trace.recorded.push({
      id,
      op: "prim::TupleConstruct",
      inputs: outputs.map(v => v.name),
      scope: "",
      dims: None,
      description: "{}",
    })
    trace.recorded.push({
      id: "output/output.1",
      op: "IO Node",
      inputs: [id],
      scope: "",
      dims: Some([1]),
      description: "",
    })
  } else {
    for i, result in outputs {
      ignore(
        trace.record(
          "output/output." + (i + 1).to_string(),
          "IO Node",
          [result],
          result.data,
          "",
        ),
      )
    }
  }
  let graph = if self.tensorboardx {
    scoped_model(trace.recorded)
  } else {
    None
  }
  let raw = msg()
  for node in graph.unwrap_or(trace.recorded) {
    trace_node(raw, node.id, node.op, node.inputs, node.dims, node.description)
  }
  self.add_graph(
    finish_graph(raw),
    run_metadata=cpu_profile(),
    step~,
    walltime~,
  )
  outputs.map(y => y.data)
}

///|
fn trace_node(
  graph : Proto,
  name : String,
  op : String,
  inputs : Array[String],
  dims : Array[Int32]?,
  description : String,
) -> Unit {
  let node = msg()
  node.str(1, name)
  node.str(2, op)
  for source in inputs {
    node.str(3, source)
  }
  let attr = msg()
  attr.str(2, description)
  graph_attr(node, "attr", attr)
  if dims is Some(sizes) {
    let shape = msg()
    for n in sizes {
      let d = msg()
      d.num(1, n.to_int64())
      shape.sub(2, d)
    }
    let list = msg()
    list.sub(7, shape)
    let shapes = msg()
    shapes.sub(1, list)
    graph_attr(node, "_output_shapes", shapes)
  }
  graph.sub(1, node)
}

///|
fn cpu_profile() -> Bytes {
  let device = msg()
  device.str(1, "/device:CPU:0")
  let stats = msg()
  stats.sub(1, device)
  let profile = msg()
  profile.sub(1, stats)
  profile.bytes()
}

///|
fn Trace::fresh_id(self : Trace, label : String) -> String {
  let mut serial = self.recorded.length()
  let mut name = label + "#" + serial.to_string()
  while self.names.contains(name) ||
        self.names.contains(name + "/weight") ||
        self.names.contains(name + "/bias") {
    serial += 1
    name = label + "#" + serial.to_string()
  }
  name
}

///|
/// TensorBoard's PyTorch graph contains one node per operator output.
/// Keep identifiers unqualified until all module_name scopes have been resolved.
priv struct JitNode {
  id : String
  scope : String
  op : String
  inputs : Array[String]
  dims : Array[Int32]?
  description : String
}

///|
/// Build GraphDef nodes for the MTorch cell and attention adapters.
priv struct ModuleGraph {
  mut next : Int32
  scope : String
  nodes : Array[JitNode]
}

///|
fn ModuleGraph::new(scope : String) -> ModuleGraph {
  { next: 3, scope, nodes: [], }
}

///|
fn ModuleGraph::push(
  self : ModuleGraph,
  op : String,
  inputs : Array[String],
  dims? : Array[Int32],
  description~ : String = "{}",
) -> String {
  let id = self.scope + "/" + self.next.to_string()
  self.next += 1
  self.nodes.push({ id, scope: self.scope, op, inputs, dims, description, })
  id
}

///|
fn ModuleGraph::constant(self : ModuleGraph, n? : Int32) -> String {
  let description = match n {
    None => "{}"
    Some(value) => "{ value : " + value.to_string() + "}"
  }
  self.push("prim::Constant", [], description~)
}

///|
fn ModuleGraph::real_constant(self : ModuleGraph, value : Double) -> String {
  self.push(
    "prim::Constant",
    [],
    description="{ value : " + onnx_float(value, python=true) + "}",
  )
}

///|
fn ModuleGraph::cpu_device(self : ModuleGraph) -> String {
  self.push("prim::Constant", [], description="{ value :  cpu }")
}

///|
fn ModuleGraph::ints(self : ModuleGraph, values : Array[Int32]) -> String {
  self.push("prim::ListConstruct", values.map(n => self.constant(n~)))
}

///|
fn ModuleGraph::gate_ids(
  plan : ModuleGraph,
  input : String,
  gates : Int32,
  batch : Int32,
  width : Int32,
) -> Array[String] {
  let list = plan.push("aten::unsafe_chunk", [
    input,
    plan.constant(n=gates),
    plan.constant(n=1),
  ])
  Array::makei(gates, _ => {
    plan.push("prim::ListUnpack", [list], dims=[batch, width])
  })
}
