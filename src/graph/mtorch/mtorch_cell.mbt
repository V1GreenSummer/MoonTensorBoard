///|
/// Build operator metadata only. MTorch computes the actual cell and
/// retains the autograd tape. PyTorch traces a cell as individual gates.
fn mtorch_cell_graph(
  lstm : Bool,
  shape : Array[Int32],
  width : Int32,
  supplied : Bool,
) -> Bytes {
  let raw = msg()
  for node in mtorch_cell_nodes(lstm, shape, width, supplied) {
    trace_node(raw, node.id, node.op, node.inputs, node.dims, node.description)
  }
  finish_graph(raw)
}

///|
fn mtorch_cell_nodes(
  lstm : Bool,
  shape : Array[Int32],
  width : Int32,
  supplied : Bool,
) -> Array[JitNode] {
  let root = if lstm { "LSTMCell" } else { "GRUCell" }
  let plan = ModuleGraph::new(root)
  let nodes = []
  fn record(
    id : String,
    op : String,
    inputs : Array[String],
    dims : Array[Int32]?,
    description : String,
  ) -> Unit {
    nodes.push({ id, op, inputs, dims, description, scope: root, })
  }
  let vector = shape.length() == 1
  let batch = if vector { 1 } else { shape[0] }
  let hidden = [batch, width]
  let state_shape = if vector { [width] } else { hidden }
  let gates = if lstm { 4 } else { 3 }
  let projected = [batch, width * gates]
  let aliases : Map[String, String] = Map([])
  fn named(id : String, name : String) -> String {
    aliases[id] = root + "/" + name
    id
  }
  fn resolve(id : String) -> String {
    aliases.get(id).unwrap_or(id)
  }
  let input = if vector { "input/input.1" } else { "input/input" }
  let hx = if vector && !lstm { "input/hx.1" } else { "input/hx" }
  record(input, "IO Node", [], Some(shape), "")
  if supplied {
    record(hx, "IO Node", [], Some(if lstm { [1] } else { state_shape }), "")
  }
  let keys = if lstm {
    ["bias_ih", "weight_ih", "bias_hh", "weight_hh"]
  } else {
    ["bias_hh", "weight_hh", "bias_ih", "weight_ih"]
  }
  fn parameter(key : String) -> String {
    root + "/" + key + "/" + key
  }
  plan.next = 3 + (if supplied { 2 } else { 1 }) + keys.length()
  fn expand(id : String, dims : Array[Int32]) -> String {
    plan.push("aten::unsqueeze", [id, plan.constant(n=0)], dims~)
  }
  fn squeeze(id : String) -> String {
    plan.push("aten::squeeze", [id, plan.constant(n=0)], dims=state_shape)
  }
  let mut h = hx
  let mut c = hx
  if supplied && lstm {
    h = plan.push("prim::TupleUnpack", [hx], dims=state_shape)
    c = named(plan.push("prim::TupleUnpack", [hx], dims=state_shape), "value")
  }
  let x = if vector {
    named(expand(input, [1, shape[0]]), "input")
  } else {
    input
  }
  if !supplied {
    let size = plan.push("aten::size", [x, plan.constant(n=0)])
    let scalar = plan.push("prim::NumToTensor", [size], dims=[])
    let n = plan.push("aten::Int", [scalar])
    let dims = plan.push("prim::ListConstruct", [n, plan.constant(n=width)])
    h = named(
      plan.push(
        "aten::zeros",
        [
          dims,
          plan.constant(n=6),
          plan.constant(),
          plan.cpu_device(),
          plan.constant(n=0),
        ],
        dims=hidden,
      ),
      if lstm {
        "zeros"
      } else {
        "hx"
      },
    )
    c = h
  } else if vector {
    if lstm {
      h = expand(h, hidden)
      c = expand(c, hidden)
    } else {
      h = named(expand(h, hidden), "hx")
    }
  }
  fn linear(src : String, suffix : String) -> String {
    plan.push(
      "aten::linear",
      [src, parameter("weight_" + suffix), parameter("bias_" + suffix)],
      dims=projected,
    )
  }
  fn op(kind : String, args : Array[String]) -> String {
    plan.push("aten::" + kind, args, dims=hidden)
  }
  fn add(a : String, b : String) -> String {
    op("add_", [a, b, plan.constant(n=1)])
  }
  let result = if lstm {
    let sum = plan.push(
      "aten::add_",
      [linear(h, "hh"), linear(x, "ih"), plan.constant(n=1)],
      dims=projected,
    )
    let g = plan.gate_ids(sum, gates, batch, width)
    let i = op("sigmoid_", [g[0]])
    let f = op("sigmoid_", [g[1]])
    let candidate = op("tanh_", [g[2]])
    let o = op("sigmoid_", [g[3]])
    let memory = add(op("mul", [f, c]), op("mul", [i, candidate]))
    let y = op("mul", [o, op("tanh", [memory])])
    plan.push(
      "prim::TupleConstruct",
      if vector {
        [squeeze(y), squeeze(memory)]
      } else {
        [y, memory]
      },
    )
  } else {
    let a = plan.gate_ids(linear(x, "ih"), gates, batch, width)
    let b = plan.gate_ids(linear(h, "hh"), gates, batch, width)
    let reset = op("sigmoid_", [add(b[0], a[0])])
    let update = op("sigmoid_", [add(b[1], a[1])])
    let n = op("tanh_", [
      op("add", [a[2], op("mul_", [b[2], reset]), plan.constant(n=1)]),
    ])
    let delta = op("sub", [h, n, plan.constant(n=1)])
    let y = add(op("mul_", [delta, update]), n)
    if vector {
      squeeze(named(y, "ret"))
    } else {
      y
    }
  }
  record(
    "output/output.1",
    "IO Node",
    [result],
    Some(if lstm { [1] } else { state_shape }),
    "",
  )
  for key in keys {
    record(
      parameter(key),
      "prim::GetAttr",
      [root + "/" + keys[3] + "/self"],
      None,
      "{ name :  " + key + " }",
    )
  }
  for n in plan.nodes {
    record(resolve(n.id), n.op, n.inputs.map(resolve), n.dims, n.description)
  }
  nodes
}

///|
/// Trace a single MTorch GRUCell, optionally continuing a previous step.
pub async fn GraphSink::add_mtorch_gru_cell(
  self : GraphSink,
  model : @mtnn.GRUCell,
  input : @mt.Tensor,
  state? : @mt.Tensor,
  step~ : Int64,
  walltime~ : Double,
) -> @mt.Tensor {
  let states = match state {
    Some(h) => [h]
    None => []
  }
  let outputs = self.run_mtorch_cell(
    model,
    input,
    states,
    false,
    step,
    walltime,
    (x, s) => [model.apply(x, state=s.get(0))],
  )
  outputs[0]
}

///|
/// Trace a single MTorch LSTMCell and return both hidden and cell state.
pub async fn GraphSink::add_mtorch_lstm_cell(
  self : GraphSink,
  model : @mtnn.LSTMCell,
  input : @mt.Tensor,
  state? : (@mt.Tensor, @mt.Tensor),
  step~ : Int64,
  walltime~ : Double,
) -> (@mt.Tensor, @mt.Tensor) {
  let states = match state {
    Some((h, c)) => [h, c]
    None => []
  }
  let outputs = self.run_mtorch_cell(
    model,
    input,
    states,
    true,
    step,
    walltime,
    (x, s) => {
      let (h, c) = model.apply(
        x,
        state=if s.is_empty() { None } else { Some((s[0], s[1])) },
      )
      [h, c]
    },
  )
  (outputs[0], outputs[1])
}

///|
async fn GraphSink::run_mtorch_cell(
  self : GraphSink,
  model : &@mtnn.Module,
  input : @mt.Tensor,
  states : Array[@mt.Tensor],
  lstm : Bool,
  step : Int64,
  walltime : Double,
  forward : (@mt.Tensor, Array[@mt.Tensor]) -> Array[@mt.Tensor] raise,
) -> Array[@mt.Tensor] {
  let (outputs, width) = mtorch_cell_forward(
    model, input, states, lstm, forward,
  )
  self.add_graph(
    mtorch_cell_graph(lstm, input.shape, width, !states.is_empty()),
    run_metadata=cpu_profile(),
    step~,
    walltime~,
  )
  outputs
}

///|
fn mtorch_cell_forward(
  model : &@mtnn.Module,
  input : @mt.Tensor,
  states : Array[@mt.Tensor],
  lstm : Bool,
  forward : (@mt.Tensor, Array[@mt.Tensor]) -> Array[@mt.Tensor] raise,
) -> (Array[@mt.Tensor], Int32) raise {
  let params = model.parameters()
  let gates = if lstm { 4 } else { 3 }
  guard params is [wx, bx, wh, bh] &&
    wx.shape is [rows, features] &&
    wh.shape is [r, width] &&
    rows == r &&
    width > 0 &&
    rows == gates * width &&
    bx.shape == [rows] &&
    bh.shape == [rows] &&
    input.dtype is F32 &&
    params.all(p => p.device == input.device && p.dtype == input.dtype) &&
    (input.shape.length() == 1 || input.shape.length() == 2) &&
    input.shape.last() == Some(features) else {
    raise LogError::Invalid("incompatible MTorch cell input or parameters")
  }
  let vector = input.shape.length() == 1
  let batch = if vector { 1 } else { input.shape[0] }
  let shape = if vector { [width] } else { [batch, width] }
  guard states.all(s => {
    s.shape == shape && s.dtype == input.dtype && s.device == input.device
  }) else {
    raise LogError::Invalid("incompatible MTorch cell state")
  }
  ignore(trace_size([batch, rows]))
  let outputs = if batch == 0 {
    // MTorch's bias broadcast requires a nonempty batch.
    let parents = [input, ..states, ..params]
    let h = empty_mtorch_output(input, shape, parents)
    if lstm {
      [h, empty_mtorch_output(input, shape.copy(), parents)]
    } else {
      [h]
    }
  } else if vector {
    let expanded = states.map(s => s.reshape([1, width]))
    forward(input.reshape([1, features]), expanded).map(t => t.reshape([width]))
  } else {
    forward(input, states)
  }
  (outputs, width)
}

///|
/// The pin_memory flag on zeros must not alias the integer size axis.
fn cell_literal(node : JitNode, body : Array[JitNode]) -> String {
  if body.any(n => n.op == "aten::zeros" && n.inputs[4] == node.id) {
    "bool:" + node.description
  } else {
    node.description
  }
}

///|
/// Inline a default-state cell using the same gates as a standalone model.
/// JIT inlining hoists constants, removes size conversions and hands each
/// enclosing Sequential its own pair of tuple unpack/pack operations.
fn inline_mtorch_cell(
  call : ScopedCall,
  input : String,
  attr : String,
  shared : Map[String, String],
  result : Array[JitNode],
  first : Int32,
  input_name : String,
  label : String?,
  zero_name : String,
  ret : String,
  index : Int32,
  count : Int32,
  root : String,
  unpack_id : Int32,
  tuple_id : Int32,
) -> (String, Int32) {
  let body = call.cell_nodes
  let path = call.operation
  let edges : Map[String, String] = Map([])
  edges[body[0].id] = input
  let last = body[1].inputs[0]
  let mut next = first
  for n in body[2:] {
    if n.op == "prim::Constant" {
      edges[n.id] = shared[cell_literal(n, body)]
      continue
    }
    if n.op == "prim::NumToTensor" || n.op == "aten::Int" {
      edges[n.id] = edges[n.inputs[0]]
      continue
    }
    let scope = if n.op == "prim::TupleConstruct" { root } else { path }
    let (id, sources) = if n.op == "prim::GetAttr" {
      let key = n.id.split("/").last().unwrap().to_owned()
      let owner = if call.node.op == "mtorch::LSTMCell" {
        "weight_hh"
      } else {
        "weight_ih"
      }
      (
        path + "/" + key + "/" + scope_name(key, index, count),
        [path + "/" + owner + "/" + attr],
      )
    } else {
      let key = if n.id == last && label is Some(name) {
        name
      } else if n.id.has_suffix("/input") {
        input_name
      } else if n.id.has_suffix("/hx") || n.id.has_suffix("/zeros") {
        zero_name
      } else if n.id.has_suffix("/ret") {
        ret
      } else {
        next.to_string()
      }
      (scope + "/" + key, n.inputs.map(k => edges[k]))
    }
    result.push({ ..n, id, scope, inputs: sources, })
    edges[n.id] = id
    next += 1
  }
  let mut out = edges[last]
  if body.last().unwrap().op == "prim::TupleConstruct" {
    for level in 0..<(call.containers.length() + 1) {
      let outer = level == call.containers.length()
      let start = if outer { unpack_id } else { next }
      let pair = []
      for j in 0..<2 {
        let id = root + "/" + (start + j).to_string()
        result.push({
          id,
          scope: root,
          op: "prim::TupleUnpack",
          inputs: [out],
          dims: call.node.dims,
          description: "{}",
        })
        pair.push(id)
      }
      out = root + "/" + (if outer { tuple_id } else { start + 2 }).to_string()
      result.push({
        id: out,
        scope: root,
        op: "prim::TupleConstruct",
        inputs: pair,
        dims: None,
        description: "{}",
      })
      if !outer {
        next += 3
      }
    }
  }
  (out, next)
}
