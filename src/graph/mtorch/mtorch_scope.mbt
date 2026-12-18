///|
/// A named child invocation or a top-level operator joining branches.
priv struct ScopedCall {
  literals : Array[String]
  block_nodes : Array[JitNode]
  attention_nodes : Array[JitNode]
  cell_nodes : Array[JitNode]
  renorm_shape : Array[Int32]?
  node : JitNode
  path : String
  operation : String
  lookup : String
  group : String
  containers : Array[String]
}

///|
/// PyTorch uses odd numbered suffixes for earlier occurrences of a name.
/// Names are assigned globally before TensorBoard adds the module path.
fn scope_name(key : String, i : Int32, count : Int32) -> String {
  if i + 1 == count {
    key
  } else {
    key + "." + (2 * i + 1).to_string()
  }
}

///|
/// Recognize module paths with live data dependencies. Hand-authored
/// operators and graphs with separate output placeholders keep their IDs.
fn scoped_model(nodes : Array[JitNode]) -> Array[JitNode]? {
  guard nodes.length() >= 3 &&
    nodes[0].op == "IO Node" &&
    nodes[0].id.has_prefix("input/") &&
    !nodes.any(n => n.scope == "custom") else {
    return None
  }
  let inputs = []
  for n in nodes {
    if n.op != "IO Node" || !n.id.has_prefix("input/") {
      break
    }
    inputs.push(n)
  }
  let output = nodes[nodes.length() - 1]
  guard output.id == "output/output.1" && output.op == "IO Node" else {
    return None
  }
  let calls : Array[ScopedCall] = []
  let children : Map[String, Array[String]] = Map([])
  let attributes : Map[String, String] = Map([])
  let constants : Map[String, Map[String, String]] = Map([])
  let handle_chains : Map[String, Array[String]] = Map([])
  let nested_handles : Map[String, Int32] = Map([])
  let mut root = ""
  let used : Map[String, Bool] = Map([])
  let dimensions : Map[String, Array[Int32]] = Map([])
  let feeds : Map[String, Bool] = Map([])
  let aliases : Map[String, String] = Map([])
  let passthrough : Map[String, Bool] = Map([])
  for n in nodes {
    if n.dims is Some(shape) {
      dimensions[n.id] = shape
    }
    for arg in n.inputs {
      used[arg] = true
    }
  }
  let mut raw = 3 + inputs.length()
  let mut weights = 0
  let mut biases = 0
  let mut next = raw
  let mut cursor = inputs.length()
  while cursor < nodes.length() - 1 {
    let start = cursor
    while cursor < nodes.length() - 1 &&
          (
            nodes[cursor].op == "prim::GetAttr" ||
            nodes[cursor].op == "prim::Constant"
          ) {
      cursor += 1
    }
    guard cursor < nodes.length() - 1 else { return None }
    // Treat the contiguous/detach/renorm prefix as part of Embedding.
    let renorm = cursor == start + 2 &&
      cursor + 8 < nodes.length() &&
      nodes[cursor].op == "aten::contiguous" &&
      nodes[start + 3].op == "aten::detach" &&
      nodes[start + 6].op == "aten::embedding_renorm_" &&
      nodes[start + 10].op == "aten::embedding"
    let mut renorm_shape = None
    let node = if renorm {
      let input = nodes[cursor]
      cursor = start + 10
      let lookup = nodes[cursor]
      guard input.inputs.length() == 2 &&
        lookup.inputs.length() == 5 &&
        lookup.inputs[1] == input.id &&
        nodes[start].dims is Some(shape) else {
        return None
      }
      renorm_shape = Some(shape)
      let args = lookup.inputs.copy()
      args[1] = input.inputs[0]
      { ..lookup, inputs: args, }
    } else {
      nodes[cursor]
    }
    guard used.contains(node.id) else { return None }
    if node.op == "aten::add" ||
      node.op == "aten::sub" ||
      node.op == "aten::mul" ||
      node.op == "aten::div" ||
      node.op == "prim::TupleConstruct" {
      let cost = if node.op == "aten::add" || node.op == "aten::sub" {
        2
      } else {
        1
      }
      next += cost
      calls.push({
        node,
        literals: [],
        renorm_shape: None,
        block_nodes: [],
        attention_nodes: [],
        cell_nodes: [],
        path: "",
        operation: "",
        lookup: "",
        group: "",
        containers: [],
      })
      cursor += 1
      continue
    }
    let cls = match node.op {
      "aten::batch_norm" =>
        if node.id.contains("BatchNorm2d") {
          "BatchNorm2d"
        } else {
          "BatchNorm1d"
        }
      "aten::layer_norm" => "LayerNorm"
      "aten::group_norm" => "GroupNorm"
      "aten::max_pool2d" => "MaxPool2d"
      "aten::avg_pool2d" => "AvgPool2d"
      "aten::embedding" => "Embedding"
      "aten::_convolution" => "Conv2d"
      "mtorch::TransformerBlock" => "TransformerBlock"
      "mtorch::MultiheadAttention" => "MultiheadAttention"
      "mtorch::GRUCell" => "GRUCell"
      "mtorch::LSTMCell" => "LSTMCell"
      "mtorch::Identity" => "Identity"
      "mtorch::Sequential" => "Sequential"
      "mtorch::ModuleList" => "ModuleList"
      "aten::linear" => "Linear"
      "aten::relu" => "ReLU"
      "aten::flatten" => "Flatten"
      "aten::dropout" => "Dropout"
      "aten::softmax" => "Softmax"
      "aten::silu" => "SiLU"
      "aten::gelu" => "GELU"
      "aten::leaky_relu" => "LeakyReLU"
      "aten::tanh" => "Tanh"
      "aten::sigmoid" => "Sigmoid"
      _ => return None
    }
    guard node.inputs.length() ==
      cursor - start + 1 - (if renorm { 6 } else { 0 }) &&
      (
        node.description == "{}" ||
        cls == "MultiheadAttention" ||
        cls == "TransformerBlock"
      ) else {
      return None
    }
    let data_index = if cls == "Embedding" { 1 } else { 0 }
    guard node.inputs.length() > data_index else { return None }
    let identity = cls == "Identity" ||
      cls == "Sequential" ||
      cls == "ModuleList"
    let source = node.inputs[data_index]
    let origin = aliases.get(source).unwrap_or(source)
    if identity {
      aliases[node.id] = origin
    } else {
      feeds[origin] = true
    }
    let reused = !node.scope.is_empty()
    let module_path = if reused { node.scope } else { node.id }
    let names = module_path.split("/").map(x => x.to_owned()).collect()
    if root.is_empty() {
      root = names[0]
    }
    guard root != "" && root == names[0] && names.length() <= 96 else {
      return None
    }
    // Distinguish the inlined attribute lookups of each call while keeping
    // the original public module path in the exported graph.
    let target = module_path
    let depth = if reused { target.split("/").count() - 1 } else { 1 }
    // A direct call into an inner module resolves the full attribute
    // chain once at the root. Only the callee and its descendants are
    // inlined. Parameter nodes keep their original registration paths.
    let nested = depth > 1
    let fresh_handle = nested && !nested_handles.contains(target)
    if fresh_handle {
      nested_handles[target] = cursor
      next += depth
    }
    let invocation = if nested { nested_handles[target] } else { 0 }
    let operation = if nested {
      root + "/" + names[depth:].to_owned().join("/")
    } else {
      module_path
    }
    let mut parent = root
    let mut group = root
    let containers = []
    if names.length() == 1 {
      guard root == cls && calls.is_empty() && cursor == nodes.length() - 2 else {
        return None
      }
    }
    for i in 1..<names.length() {
      guard names[i].split_once("[") is Some((kind, rest)) &&
        rest.has_suffix("]") &&
        rest.length() > 1 &&
        !kind.is_empty() else {
        return None
      }
      let key = rest[:rest.length() - 1].to_owned()
      let path = if i == 1 {
        root + "/" + invocation.to_string() + "/" + names[i]
      } else {
        parent + "/" + names[i]
      }
      if i == 1 {
        group = path
      }
      if i == names.length() - 1 {
        guard kind == cls[:] else { return None }
      } else if i >= depth {
        containers.push(path)
      }
      if !attributes.contains(path) {
        if !children.contains(parent) {
          children[parent] = []
        }
        children[parent].push(path)
        if fresh_handle && i <= depth {
          if i == 1 {
            handle_chains[group] = []
          }
          handle_chains[group].push(path)
        }
        attributes[path] = if invocation > 0 && i <= depth && !fresh_handle {
          // The outer module handle is fetched only once.
          ""
        } else if key.iter().all(c => c.is_ascii_digit()) {
          "_" + key
        } else {
          key
        }
        // Inline nested child lookups later. Each enclosing module also
        // contributes a pre-inline call and its tracing bookkeeping.
        if invocation > 0 {
          if i >= depth && i < names.length() - 1 {
            next += 3
          }
        } else {
          if i > 1 {
            next -= 1
          }
          if i < names.length() - 1 {
            next += 7
            raw += 3
          }
        }
      } else if !reused && children[parent].last() != Some(path) {
        return None
      }
      parent = path
    }
    // A nested Sequential returning its argument traces an extra
    // unused return value. Count it once per all-identity container.
    for path in containers {
      if !identity || !passthrough.contains(path) {
        passthrough[path] = identity
      }
    }
    let literals = []
    if identity && names.length() > 1 {
      literals.push("{}")
    }
    // The JIT records four extra values per spatial dimension while
    // checking GroupNorm input sizes, even after those checks are folded.
    let spatial_ids = if cls == "GroupNorm" {
      guard node.dims is Some(dims) && dims.length() >= 2 else { return None }
      4 * (dims.length() - 2)
    } else {
      0
    }
    let affine = cls == "LayerNorm" || cls == "GroupNorm"
    let pool = cls == "MaxPool2d" || cls == "AvgPool2d"
    let conv = cls == "Conv2d"
    let unbatched = conv && node.dims is Some([_, _, _])
    let recurrent = cls == "GRUCell" || cls == "LSTMCell"
    let lstm = cls == "LSTMCell"
    let terminal = cursor == nodes.length() - 2
    let block_nodes = if cls == "TransformerBlock" {
      guard cursor - start == 16 &&
        names.length() > 1 &&
        node.dims is Some(shape) &&
        shape is [1, _, width] &&
        nodes[start + 12].dims is Some([inner, in_dim]) &&
        in_dim == width &&
        node.description.split(",").collect() is [count, first_eps, second_eps] else {
        return None
      }
      let heads = @string.parse_int(count) catch { _ => return None }
      guard heads > 0 && width > 0 && width % heads == 0 else { return None }
      let eps1 = @string.parse_double(first_eps) catch { _ => return None }
      let eps2 = @string.parse_double(second_eps) catch { _ => return None }
      let body = mtorch_block_nodes(shape, heads, inner, eps1, eps2)
      if !constants.contains(group) {
        constants[group] = Map([])
      }
      let pool = constants[group]
      let block_constants : Map[String, String] = Map([])
      for n in body {
        if n.op == "prim::Constant" {
          let key = block_literal(n, body)
          if !block_constants.contains(key) {
            block_constants[key] = operation +
              n.scope.strip_prefix("TransformerBlock").unwrap().to_owned()
          }
        }
      }
      for key in block_constants.keys().to_array().rev() {
        if !pool.contains(key) {
          pool[key] = block_constants[key]
        }
      }
      weights += 10
      biases += 10
      body
    } else {
      []
    }
    let attention_nodes = if cls == "MultiheadAttention" {
      guard cursor - start == 8 &&
        names.length() > 1 &&
        node.dims is Some(shape) &&
        shape is [1, _, width] else {
        return None
      }
      let heads = @string.parse_int(node.description) catch { _ => return None }
      guard heads > 0 && width > 0 && width % heads == 0 else { return None }
      let body = mtorch_attention_nodes(shape, heads)
      for n in body {
        if n.op == "prim::Constant" {
          literals.push(n.description)
        }
      }
      weights += 4
      biases += 4
      body
    } else {
      []
    }
    let cell_nodes = if recurrent {
      guard cursor - start == 4 &&
        dimensions.get(source) is Some(shape) &&
        node.dims is Some(out) &&
        out.last() is Some(width) &&
        (shape.length() == 1 || shape.length() == 2) else {
        return None
      }
      let body = mtorch_cell_nodes(lstm, shape, width, false)
      if lstm && !terminal {
        // MTorch Module.forward propagates only h. Drop the tuple and
        // the unused squeeze of c, keeping its path to h intact.
        let tuple = body.pop().unwrap()
        body[1] = { ..body[1], inputs: [tuple.inputs[0]], }
        if shape.length() == 1 {
          ignore(body.pop())
          ignore(body.pop())
        }
      }
      for n in body {
        if n.op == "prim::Constant" {
          literals.push(cell_literal(n, body))
        }
      }
      body
    } else {
      []
    }
    if cls == "Embedding" {
      guard cursor - start == (if renorm { 10 } else { 4 }) &&
        nodes[start].op == "prim::GetAttr" &&
        nodes[start].id == node.inputs[0] else {
        return None
      }
      weights += 1
      // A positive padding index traces a table-size check. Its five
      // intermediate values disappear after the JIT folds the check.
      if renorm {
        for j in [1, 4, 5] {
          literals.push(nodes[start + j].description)
        }
      }
      let pad = nodes[cursor - 3].description
      if pad != "{ value : -1}" && pad != "{ value : 0}" {
        next += 5
      }
      for i in 1..<4 {
        let n = nodes[cursor - 4 + i]
        guard n.op == "prim::Constant" && n.id == node.inputs[i + 1] else {
          return None
        }
        literals.push(
          if i == 1 {
            n.description
          } else {
            "bool:" + n.description
          },
        )
      }
    } else if conv {
      let params = cursor - start - 10
      guard params == 1 || params == 2 else { return None }
      weights += 1
      if params == 2 {
        biases += 1
      }
      for i in 0..<(cursor - start) {
        let n = nodes[start + i]
        guard n.id == node.inputs[i + 1] else { return None }
        if i >= params {
          let j = i - params
          literals.push(
            if j == 3 || j >= 6 {
              "bool:" + n.description
            } else {
              n.description
            },
          )
        }
      }
    } else if pool {
      let count = if cls == "MaxPool2d" { 5 } else { 6 }
      guard cursor - start == count else { return None }
      for i in 0..<count {
        let n = nodes[start + i]
        guard n.op == "prim::Constant" && n.id == node.inputs[i + 1] else {
          return None
        }
        let flag = i == 4 || (cls == "AvgPool2d" && i == 3)
        literals.push(
          if flag {
            "bool:" + n.description
          } else {
            n.description
          },
        )
      }
    } else if node.op == "aten::batch_norm" || affine {
      let params = if affine { 2 } else { 4 }
      let count = if affine { 5 } else { 8 }
      guard cursor - start == count else { return None }
      weights += 1
      biases += 1
      for i in 0..<count {
        let n = nodes[start + i]
        guard n.id == node.inputs[i + 1] else { return None }
        if i >= params {
          literals.push(
            if (!affine && i == 4) || i == count - 1 {
              "bool:" + n.description
            } else {
              n.description
            },
          )
        }
      }
      if names.length() == 1 {
        // GroupNorm traces spatial size checks before constant folding.
        next += match cls {
          "GroupNorm" => 17 + spatial_ids
          "LayerNorm" => 0
          _ => 1
        }
      }
    } else if cls == "Linear" {
      guard (cursor - start == 1 || cursor - start == 2) &&
        node.inputs[1] == node.id + "/weight" &&
        nodes[start].id == node.inputs[1] else {
        return None
      }
      weights += 1
      if cursor - start == 2 {
        guard node.inputs[2] == node.id + "/bias" &&
          nodes[start + 1].id == node.inputs[2] else {
          return None
        }
        biases += 1
      } else {
        literals.push("{}")
      }
    } else if cls == "GELU" ||
      cls == "LeakyReLU" ||
      cls == "Softmax" ||
      cls == "Flatten" ||
      cls == "Dropout" {
      let count = if cls == "Softmax" || cls == "Flatten" || cls == "Dropout" {
        2
      } else {
        1
      }
      guard cursor - start == count else { return None }
      for i in 0..<count {
        let n = nodes[start + i]
        guard n.op == "prim::Constant" && n.id == node.inputs[1 + i] else {
          return None
        }
        // JIT keeps Bool and Int constants distinct despite identical text.
        literals.push(
          if cls == "Dropout" && i == 1 {
            "bool:" + n.description
          } else {
            n.description
          },
        )
      }
    } else if block_nodes.is_empty() &&
      attention_nodes.is_empty() &&
      !recurrent &&
      start != cursor {
      return None
    }
    // A leaf method hoists constants in reverse operand order.
    // Repeated kernel, stride and dilation values share the first
    // constant in the traced leaf before inlining reverses the order.
    let unique = []
    if unbatched {
      unique.push("{ value : 0}")
    }
    if conv && node.inputs.length() == 12 {
      unique.push("{}")
    }
    for text in literals {
      if !unique.contains(text) {
        unique.push(text)
      }
    }
    for text in unique.rev() {
      if !constants.contains(group) {
        constants[group] = Map([])
      }
      if !constants[group].contains(text) {
        constants[group][text] = if identity { root } else { operation }
      }
    }
    if names.length() > 1 {
      // A call contributes eight value IDs. For Linear, two more IDs
      // describe the parameter lookup plus one per registered parameter.
      if reused {
        next += if cls == "Linear" { 6 } else { 4 }
      } else {
        next += if !block_nodes.is_empty() {
          164
        } else if !attention_nodes.is_empty() {
          // Four projection calls plus the surrounding SDPA and layout operations.
          92
        } else if recurrent {
          let vector = node.dims is Some([_])
          if lstm {
            (if terminal { 53 + 5 * containers.length() } else { 47 }) +
            (if vector { 6 } else { 0 })
          } else {
            55 + (if vector { 4 } else { 0 })
          }
        } else if cls == "Embedding" {
          if renorm {
            19
          } else {
            13
          }
        } else if conv {
          // Unbatched tracing adds unsqueeze and squeeze with axis constants.
          (if node.inputs.length() == 13 { 30 } else { 29 }) +
          (if unbatched { 4 } else { 0 })
        } else if cls == "MaxPool2d" {
          21 // 8 call IDs, 4 pairs of constants and lists, 1 flag
        } else if cls == "AvgPool2d" {
          20 // 8 call IDs, 3 pairs of constants and lists, 3 options
        } else if cls == "GroupNorm" {
          32 + spatial_ids
        } else if cls == "LayerNorm" {
          16
        } else if node.op == "aten::batch_norm" {
          // Traced BatchNorm includes the unused num_batches_tracked buffer.
          21
        } else if cls == "Linear" {
          10 + cursor - start
        } else {
          8 + cursor - start
        }
        // Parameters and module handles precede all root operations.
        raw += 3 + (if cls == "Linear" { cursor - start } else { 0 })
        if recurrent {
          raw += if !lstm { 43 } else if terminal { 36 } else { 35 }
          if node.dims is Some([_]) {
            raw += if lstm { 6 } else { 4 }
          }
        }
      }
    }
    calls.push({
      node,
      literals,
      renorm_shape,
      block_nodes,
      attention_nodes,
      cell_nodes,
      path: module_path,
      operation,
      lookup: parent,
      group,
      containers,
    })
    cursor += 1
  }
  guard !root.is_empty() && inputs.all(n => used.contains(n.id)) else {
    return None
  }
  scope_attributes(root, children, attributes, handle_chains)
  return Some(
    render_scopes(inputs, output, {
      feeds,
      raw,
      root,
      calls,
      children,
      attributes,
      constants,
      weights,
      biases,
      first: next + passthrough.values().filter(v => v).count(),
    }),
  )
}

///|
priv struct ScopedModel {
  root : String
  calls : Array[ScopedCall]
  children : Map[String, Array[String]]
  attributes : Map[String, String]
  constants : Map[String, Map[String, String]]
  weights : Int32
  biases : Int32
  first : Int32
  raw : Int32
  feeds : Map[String, Bool]
}

///|
fn scope_attributes(
  root : String,
  children : Map[String, Array[String]],
  attributes : Map[String, String],
  handle_chains : Map[String, Array[String]],
) -> Unit {
  let paths = []
  let counts : Map[String, Int32] = Map([])
  // Names are allocated as the tracer returns from each child. Visit
  // descendants first so a container and its own child can both be "0".
  fn allocate(path : String) -> Unit {
    let key = attributes[path]
    if !key.is_empty() {
      paths.push(path)
      counts[key] = counts.get(key).unwrap_or(0) + 1
    }
  }
  fn register(parent : String) -> Unit {
    if children.get(parent) is Some(list) {
      for child in list {
        if handle_chains.get(child) is Some(chain) {
          // Root lookups follow the parent-to-child access order after
          // the called module's internal attributes have been assigned.
          register(chain.last().unwrap())
          for path in chain {
            allocate(path)
          }
        } else {
          register(child)
          allocate(child)
        }
      }
    }
  }
  register(root)
  let seen : Map[String, Int32] = Map([])
  for path in paths {
    let key = attributes[path]
    let times = seen.get(key).unwrap_or(0)
    attributes[path] = scope_name(key, times, counts[key])
    seen[key] = times + 1
  }
}

///|
fn render_scopes(
  inputs : Array[JitNode],
  output : JitNode,
  model : ScopedModel,
) -> Array[JitNode] {
  let {
    root,
    calls,
    children,
    attributes,
    constants,
    weights,
    biases,
    first,
    raw,
    feeds,
  } = model
  // Root operators keep their pre-inline IDs. Child operators receive
  // fresh IDs when the JIT replaces each CallMethod with its body.
  let mut next = first
  let mut top = raw
  let shift = if inputs.any(n => n.id == "input/input") { 1 } else { 0 }
  let blocks = calls.filter(c => !c.block_nodes.is_empty()).length()
  let mut block_index = 0
  let attentions = blocks +
    calls.filter(c => !c.attention_nodes.is_empty()).length()
  let mut attention_index = 0
  let total = shift +
    4 * blocks +
    attentions +
    calls.filter(c => feeds.contains(c.node.id)).length() +
    calls.filter(c => c.renorm_shape is Some(_)).length() +
    calls
    .filter(c => !c.cell_nodes.is_empty() && c.node.dims is Some([_]))
    .length()
  let mut serial = shift
  let cells = calls.filter(c => !c.cell_nodes.is_empty())
  let gru_count = cells.filter(c => c.node.op == "mtorch::GRUCell").length()
  let ret_count = cells
    .filter(c => c.node.op == "mtorch::GRUCell" && c.node.dims is Some([_]))
    .length()
  let mut lstm_index = 0
  let mut cell_index = 0
  let mut ret_index = 0
  // The outer tuple keeps its pre-inlining ID. Account for the
  // operators and constants in each earlier leaf before JIT folding.
  let mut tuple_id = raw + calls.length() - 1
  if calls.last() is Some(last) && last.node.op == "mtorch::LSTMCell" {
    for call in calls {
      tuple_id += match call.node.op {
        "mtorch::GRUCell" | "mtorch::LSTMCell" => 0
        "mtorch::Identity" | "mtorch::Sequential" | "mtorch::ModuleList" => -1
        "aten::batch_norm" => 9
        "aten::layer_norm" => 6
        "aten::group_norm" => 22
        "aten::embedding" => 4
        "aten::_convolution" => 20
        "aten::max_pool2d" => 13
        "aten::avg_pool2d" => 12
        _ => call.literals.length()
      }
    }
  }
  let mut tuple_output = false
  let edges : Map[String, String] = Map([])
  let shapes : Map[String, Array[Int32]] = Map([])
  let result = []
  for input in inputs {
    if input.dims is Some(dims) {
      shapes[input.id] = dims
    }
    let id = if input.id == "input/input" && total > 1 {
      "input/input.1"
    } else {
      input.id
    }
    edges[input.id] = id
    result.push({ ..input, id, })
  }
  result.push(output)
  fn emit(
    call : ScopedCall,
    path : String,
    number : Int32,
    args : Array[String],
  ) -> Unit {
    let label = if feeds.contains(call.node.id) {
      let key = scope_name("input", serial, total)
      serial += 1
      key
    } else {
      number.to_string()
    }
    let id = path + "/" + label
    if call.node.dims is Some(dims) {
      shapes[call.node.id] = dims
    }
    edges[call.node.id] = id
    result.push({ ..call.node, id, scope: path, inputs: args, })
  }
  let norms = calls.filter(c => c.node.op == "aten::batch_norm").length()
  let affine_count = norms +
    calls
    .filter(c => {
      c.node.op == "aten::layer_norm" || c.node.op == "aten::group_norm"
    })
    .length()
  let tables = calls.filter(c => c.node.op == "aten::embedding").length()
  let conv_weights = calls
    .filter(c => c.node.op == "aten::_convolution")
    .length()
  let conv_biases = calls
    .filter(c => {
      c.node.op == "aten::_convolution" && c.node.inputs.length() == 13
    })
    .length()
  let mut norm_index = 0
  // Each block registers two LayerNorm parameter pairs before inlining.
  let mut weight = 2 * blocks
  let mut bias = 2 * blocks
  let mut group = ""
  let shared : Map[String, String] = Map([])
  let visited : Map[String, Bool] = Map([])
  for call in calls {
    let layer = call.node
    if call.path.is_empty() {
      let args = layer.inputs.map(k => edges[k])
      if layer.op == "aten::add" || layer.op == "aten::sub" {
        let id = root + "/" + top.to_string()
        result.push({
          id,
          scope: root,
          op: "prim::Constant",
          inputs: [],
          dims: None,
          description: "{ value : 1}",
        })
        args.push(id)
        top += 1
      }
      emit(call, root, top, args)
      top += 1
      continue
    }
    let direct = call.path == root
    top += if layer.op == "aten::linear" && layer.inputs.length() == 2 {
      2
    } else {
      1
    }
    fn constant(path : String, description : String) -> String {
      let id = path + "/" + next.to_string()
      next += 1
      result.push({
        id,
        scope: path,
        op: "prim::Constant",
        inputs: [],
        dims: None,
        description: if description.strip_prefix("bool:") is Some(s) {
          s.to_owned()
        } else {
          description
        },
      })
      id
    }
    // Each enclosing Sequential hoists constants in reverse order.
    if group != call.group || call.containers.is_empty() {
      group = call.group
      if !direct && constants.get(group) is Some(items) {
        let keys = items.keys().to_array()
        for
          text in (if call.containers.length() % 2 == 1 {
            keys.rev()
          } else {
            keys
          }) {
          shared[text] = constant(items[text], text)
        }
      }
    }
    for path in call.containers {
      if !visited.contains(path) {
        next += children[path].length()
        visited[path] = true
      }
    }
    if layer.op == "mtorch::Identity" ||
      layer.op == "mtorch::Sequential" ||
      layer.op == "mtorch::ModuleList" {
      // The traced call returns None. Its tensor edge bypasses the call.
      edges[layer.id] = edges[layer.inputs[0]]
      if layer.dims is Some(dims) {
        shapes[layer.id] = dims
      }
      continue
    }
    let args = [
      edges[layer.inputs[if layer.op == "aten::embedding" { 1 } else { 0 }]],
    ]
    if !call.block_nodes.is_empty() {
      let ids = Map([("input/x", args[0])])
      let last = call.block_nodes.last().unwrap().id
      next += 5 // norm1, attention, norm2 and the two feed-forward projections
      let mut projections = false
      for n in call.block_nodes {
        if n.op == "prim::Constant" {
          ids[n.id] = shared[block_literal(n, call.block_nodes)]
          continue
        }
        if !projections && n.scope.contains("MultiheadAttention[attn]") {
          next += 4
          projections = true
        }
        let path = call.operation +
          n.scope.strip_prefix("TransformerBlock").unwrap().to_owned()
        let name = n.id.split("/").last().unwrap().to_owned()
        let mut sources = n.inputs.map(k => ids.get(k).unwrap_or(k))
        let mut label = next.to_string()
        if n.op == "prim::GetAttr" {
          let source = n.inputs[0]
          let key = source.split("/").last().unwrap().to_owned()
          let proj = key.has_suffix("_proj")
          let handle = if proj {
            scope_name(key, attention_index, attentions)
          } else {
            scope_name(key, block_index, blocks)
          }
          sources = [
            call.operation +
            source.strip_prefix("TransformerBlock").unwrap().to_owned() +
            handle.strip_prefix(key[:]).unwrap().to_owned(),
          ]
          if name.has_prefix("bias") {
            label = scope_name("bias", bias, biases)
            bias += 1
          } else {
            label = scope_name("weight", weight, weights)
            weight += 1
          }
        } else if name.has_prefix("input") ||
          (n.id == last && feeds.contains(layer.id)) {
          label = scope_name("input", serial, total)
          serial += 1
        } else if name == "a" {
          label = scope_name("a", attention_index, attentions)
        } else if name == "projected" {
          label = scope_name("projected", block_index, blocks)
        }
        let id = path + "/" + label
        result.push({ ..n, id, scope: path, inputs: sources, })
        ids[n.id] = id
        next += 1
      }
      edges[layer.id] = ids[last]
      shapes[layer.id] = layer.dims.unwrap()
      block_index += 1
      attention_index += 1
      continue
    }
    if !call.attention_nodes.is_empty() {
      // Inlined modules share the caller's literal pool and name counters.
      let ids = Map([("input/x", args[0])])
      next += 4 // projection handles
      let mut projection = ""
      for n in call.attention_nodes {
        if n.op == "prim::Constant" {
          ids[n.id] = shared[n.description]
          continue
        }
        let mut path = call.operation
        let mut sources = n.inputs.map(k => ids.get(k).unwrap_or(k))
        let mut label = next.to_string()
        match n.op {
          "prim::GetAttr" => {
            projection = n.inputs[0].split("/").last().unwrap().to_owned()
            let key = if n.description == "{ name :  bias }" {
              "bias"
            } else {
              "weight"
            }
            let scope = path + "/Linear[" + projection + "]"
            path = scope + "/" + key
            sources = [
              scope +
              "/weight/" +
              scope_name(projection, attention_index, attentions),
            ]
            label = if key == "weight" {
              weight += 1
              scope_name(key, weight - 1, weights)
            } else {
              bias += 1
              scope_name(key, bias - 1, biases)
            }
          }
          "aten::linear" => {
            path = path + "/Linear[" + projection + "]"
            if projection == "out_proj" && feeds.contains(layer.id) {
              label = scope_name("input", serial, total)
              serial += 1
            }
          }
          "aten::scaled_dot_product_attention" =>
            label = scope_name("a", attention_index, attentions)
          "aten::reshape" if n.id.has_suffix("/input") => {
            label = scope_name("input", serial, total)
            serial += 1
          }
          _ => ()
        }
        let id = path + "/" + label
        ids[n.id] = id
        result.push({ ..n, id, scope: path, inputs: sources, })
        next += 1
      }
      edges[layer.id] = result.last().unwrap().id
      shapes[layer.id] = layer.dims.unwrap()
      attention_index += 1
      continue
    }
    if !call.cell_nodes.is_empty() {
      let lstm = layer.op == "mtorch::LSTMCell"
      let vector = layer.dims is Some([_])
      let input_name = scope_name("input", serial, total)
      if vector {
        serial += 1
      }
      let label = if feeds.contains(layer.id) {
        let text = scope_name("input", serial, total)
        serial += 1
        Some(text)
      } else {
        None
      }
      let (id, after) = inline_mtorch_cell(
        call,
        args[0],
        attributes[call.lookup],
        shared,
        result,
        next,
        input_name,
        label,
        if lstm {
          scope_name("zeros", lstm_index, cells.length() - gru_count)
        } else {
          scope_name("hx", cell_index - lstm_index, gru_count)
        },
        scope_name("ret", ret_index, ret_count),
        cell_index,
        cells.length(),
        root,
        first - 2 - children[root].length(),
        tuple_id,
      )
      next = after
      cell_index += 1
      if vector && !lstm {
        ret_index += 1
      }
      if lstm {
        lstm_index += 1
      }
      tuple_output = lstm &&
        call.cell_nodes.last().unwrap().op == "prim::TupleConstruct"
      edges[layer.id] = id
      if layer.dims is Some(dims) {
        shapes[layer.id] = dims
      }
      continue
    }
    let affine = layer.op == "aten::layer_norm" ||
      layer.op == "aten::group_norm"
    let conv = layer.op == "aten::_convolution"
    let unbatched = conv && layer.dims is Some([_, _, _])
    let has_bias = if conv {
      layer.inputs.length() == 13
    } else {
      layer.op == "aten::batch_norm" || affine || layer.inputs.length() == 3
    }
    let embedding = layer.op == "aten::embedding"
    if embedding ||
      conv ||
      layer.op == "aten::linear" ||
      layer.op == "aten::batch_norm" ||
      affine {
      let attr = attributes.get(call.lookup).unwrap_or("self")
      let module_ref = call.path + "/weight/" + attr
      fn parameter(key : String, index : Int32, total : Int32) -> String {
        let path = call.path + "/" + key
        let offset = if key == "weight" {
          affine_count + conv_weights + tables
        } else if key == "bias" {
          affine_count + conv_biases
        } else {
          norms
        }
        let id = path + "/" + scope_name(key, index + offset, total + offset)
        next += 1
        result.push({
          id,
          scope: path,
          op: "prim::GetAttr",
          inputs: [module_ref],
          dims: None,
          description: "{ name :  " + key + " }",
        })
        id
      }
      let bn = layer.op == "aten::batch_norm"
      let buffers = []
      if bn {
        buffers.push(parameter("running_var", norm_index, norms))
        buffers.push(parameter("running_mean", norm_index, norms))
        norm_index += 1
      }
      let b = if has_bias {
        bias += 1
        parameter("bias", bias - 1, biases)
      } else if direct || embedding {
        ""
      } else {
        shared["{}"]
      }
      args.push(parameter("weight", weight, weights))
      weight += 1
      if unbatched {
        let axis = if direct {
          constant(root, "{ value : 0}")
        } else {
          shared["{ value : 0}"]
        }
        let id = call.operation + "/" + next.to_string()
        next += 1
        result.push({
          id,
          scope: call.operation,
          op: "aten::unsqueeze",
          inputs: [args[0], axis],
          dims: shapes.get(layer.inputs[0]).map(shape => [1, ..shape]),
          description: "{}",
        })
        args[0] = id
      }
      if embedding {
        // aten::embedding takes the table before its index tensor.
        args.swap(0, 1)
      } else {
        args.push(if direct && !has_bias { constant(root, "{}") } else { b })
      }
      for value in buffers.rev() {
        args.push(value)
      }
    }
    if layer.op != "aten::linear" {
      if call.renorm_shape is Some(shape) {
        fn operand(i : Int32) -> String {
          let text = call.literals[i]
          if direct {
            constant(root, text)
          } else {
            shared[text]
          }
        }
        let format = operand(0)
        let path = call.operation
        let input_id = path + "/" + scope_name("input", serial, total)
        serial += 1
        next += 1
        result.push({
          id: input_id,
          scope: path,
          op: "aten::contiguous",
          inputs: [args[1], format],
          dims: shapes.get(layer.inputs[1]),
          description: "{}",
        })
        args[1] = input_id
        let detached = path + "/" + next.to_string()
        next += 1
        result.push({
          id: detached,
          scope: path,
          op: "aten::detach",
          inputs: [args[0]],
          dims: Some(shape),
          description: "{}",
        })
        let limit = operand(1)
        let p = operand(2)
        result.push({
          id: path + "/" + next.to_string(),
          scope: path,
          op: "aten::embedding_renorm_",
          inputs: [detached, input_id, limit, p],
          dims: Some(shape),
          description: "{}",
        })
        next += 1
      }
      for i, text in call.literals {
        if call.renorm_shape is Some(_) && i < 3 {
          continue
        }
        let value = if direct { constant(root, text) } else { shared[text] }
        let pair = (conv && (i < 3 || i == 4)) ||
          (layer.op == "aten::max_pool2d" && i < 4) ||
          (layer.op == "aten::avg_pool2d" && i < 3)
        let operand = if pair || (layer.op == "aten::layer_norm" && i == 0) {
          let items = [value]
          if pair {
            items.push(if direct { constant(root, text) } else { value })
          }
          let id = call.operation + "/" + next.to_string()
          next += 1
          result.push({
            id,
            scope: call.operation,
            op: "prim::ListConstruct",
            inputs: items,
            dims: None,
            description: "{}",
          })
          id
        } else {
          value
        }
        if affine && i == 0 {
          args.insert(1, operand)
        } else {
          args.push(operand)
        }
      }
    }
    if unbatched {
      let id = call.operation + "/" + next.to_string()
      next += 1
      result.push({
        ..layer,
        id,
        scope: call.operation,
        inputs: args,
        dims: Some([1, ..layer.dims.unwrap()]),
      })
      let axis = if direct {
        constant(root, "{ value : 0}")
      } else {
        shared["{ value : 0}"]
      }
      emit(
        { ..call, node: { ..layer, op: "aten::squeeze", }, },
        call.operation,
        next,
        [id, axis],
      )
    } else {
      emit(call, call.operation, next, args)
    }
    next += 1
  }
  result[inputs.length()] = {
    ..output,
    dims: if tuple_output {
      Some([1])
    } else {
      output.dims
    },
    inputs: output.inputs.map(k => edges[k]),
  }
  result
}

///|
fn block_literal(n : JitNode, body : Array[JitNode]) -> String {
  if body.any(op => {
      op.op == "aten::layer_norm" && op.inputs.last() == Some(n.id)
    }) {
    "bool:" + n.description
  } else {
    n.description
  }
}
