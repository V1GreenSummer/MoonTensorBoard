///|
/// MTorch uses separate projections, unlike torch.nn.MultiheadAttention's
/// packed input weight. Represent its heads with a batched SDPA operation.
fn mtorch_attention_nodes(
  shape : Array[Int32],
  heads : Int32,
  memory? : Array[Int32],
  masked~ : Bool = false,
  causal~ : Bool = false,
  projection_bias? : Bool,
  separate~ : Bool = false,
) -> Array[JitNode] {
  let root = "MultiheadAttention"
  let plan = ModuleGraph::new(root)
  let width = shape[2]
  let dim = width / heads
  let batch = shape[0]
  let kv = if memory is Some(k) { [batch, k[1], width] } else { shape }
  let split = [batch, shape[1], heads, dim]
  let batched = [batch, heads, shape[1], dim]
  // JIT assigns top-level values before inlining the four Linear calls.
  // The input, module lookups and parameter handles precede the first call.
  plan.next = 24 +
    (if memory is Some(_) { 2 } else { 0 }) +
    (if masked { 1 } else { 0 })
  let out_scope = root + "/NonDynamicallyQuantizableLinear[out_proj]/"
  let weights = []
  let biases = []
  if projection_bias is Some(bias) {
    // Packed weights contribute a single attribute and three unpacked views.
    plan.next = (if bias { 13 } else { 11 }) + (if masked { 1 } else { 0 })
    // Separate Q/K/V parameters replace one lookup with three.
    let owner = if separate {
      plan.next += 2
      if bias {
        "in_proj_bias"
      } else {
        "q_proj_weight"
      }
    } else {
      "in_proj_weight"
    }
    fn attr(key : String) -> String {
      let id = root + "/" + key + "/" + key
      plan.nodes.push({
        id,
        op: "prim::GetAttr",
        scope: root,
        inputs: [root + "/" + owner + "/self.1"],
        dims: None,
        description: "{ name :  " + key + " }",
      })
      id
    }
    fn unpack(
      id : String,
      shape : Array[Int32],
      parts : Array[String],
    ) -> Unit {
      let chunks = plan.push("aten::chunk", [
        id,
        plan.constant(n=3),
        plan.constant(n=0),
      ])
      for _ in 0..<3 {
        parts.push(plan.push("prim::ListUnpack", [chunks], dims=shape))
      }
    }
    if separate {
      for key in ["v_proj_weight", "k_proj_weight", "q_proj_weight"] {
        weights.insert(0, attr(key))
      }
    }
    let b = if bias { attr("in_proj_bias") } else { "" }
    if !separate {
      unpack(attr("in_proj_weight"), [width, width], weights)
    }
    if bias {
      unpack(b, [width], biases)
    }
  }
  let projections = ["q_proj", "k_proj", "v_proj", "out_proj"]
  let linears = []
  fn linear(i : Int32, source : String) -> String {
    if projection_bias is Some(bias) && i < 3 {
      let offset = if bias { biases[i] } else { plan.constant() }
      return plan.push(
        "aten::linear",
        [source, weights[i], offset],
        dims=if i == 0 { shape } else { kv },
      )
    }
    let key = projections[i]
    let scope = if projection_bias is Some(_) {
      out_scope
    } else {
      root + "/Linear[" + key + "]/"
    }
    let handle = scope + "weight/" + key
    fn parameter(name : String) -> String {
      let id = scope + name + "/" + scope_name(name, i, projections.length())
      plan.nodes.push({
        id,
        scope,
        op: "prim::GetAttr",
        inputs: [handle],
        dims: None,
        description: "{ name :  " + name + " }",
      })
      id
    }
    let bias = if projection_bias == Some(false) {
      let id = scope + (plan.next + (if separate { 10 } else { 8 })).to_string()
      plan.nodes.push({
        id,
        scope,
        op: "prim::Constant",
        inputs: [],
        dims: None,
        description: "{}",
      })
      id
    } else {
      parameter("bias")
    }
    let weight = parameter("weight")
    linears.push(plan.nodes.length())
    plan.push(
      "aten::linear",
      [source, weight, bias],
      dims=if i == 1 || i == 2 { kv } else { shape },
    )
  }
  fn transpose(source : String, dims : Array[Int32]) -> String {
    plan.push(
      "aten::transpose",
      [source, plan.constant(n=1), plan.constant(n=2)],
      dims~,
    )
  }
  let args = []
  for i in 0..<3 {
    let source = if memory is Some(_) {
      ["input/query", "input/key", "input/value"][i]
    } else {
      "input/x"
    }
    let rows = if i == 0 { shape[1] } else { kv[1] }
    let projected = linear(i, source)
    let view = plan.push(
      "aten::reshape",
      [projected, plan.ints([batch, -1, heads, dim])],
      dims=[batch, rows, heads, dim],
    )
    args.push(transpose(view, [batch, heads, rows, dim]))
  }
  args.append([
    if masked {
      "input/mask"
    } else {
      plan.constant()
    },
    plan.real_constant(0.0),
    plan.constant(n=if causal { 1 } else { 0 }),
    plan.constant(),
    plan.constant(n=0),
  ])
  let attention = plan.push(
    "aten::scaled_dot_product_attention",
    args,
    dims=batched,
  )
  let merged = transpose(attention, split)
  let joined = plan.push(
    "aten::reshape",
    [merged, plan.ints([batch, -1, width])],
    dims=shape,
  )
  ignore(linear(3, joined))
  let names = Map([(attention, root + "/a"), (joined, root + "/input")])
  // Each inlined projection contributes its bias, weight and result.
  if projection_bias is Some(bias) {
    names[plan.nodes[linears[0]].id] = out_scope +
      (plan.next + (if bias { 10 } else { 9 }) + (if separate { 2 } else { 0 })).to_string()
  } else {
    let first = plan.next + 6 * projections.length() + 2
    for i, index in linears {
      names[plan.nodes[index].id] = root +
        "/Linear[" +
        projections[i] +
        "]/" +
        (first + 3 * i).to_string()
    }
  }
  return plan.nodes.map(node => {
    ..node,
    id: names.get(node.id).unwrap_or(node.id),
    inputs: node.inputs.map(k => names.get(k).unwrap_or(k)),
  })
}

///|
fn mtorch_attention_graph(
  shape : Array[Int32],
  heads : Int32,
  memory? : Array[Int32],
  value_shape? : Array[Int32],
  mask? : Array[Int32],
  causal~ : Bool = false,
  projection_bias? : Bool,
) -> Bytes {
  let nodes = mtorch_attention_nodes(
    shape,
    heads,
    memory?,
    separate=value_shape is Some(_),
    masked=mask is Some(_),
    causal~,
    projection_bias?,
  )
  let raw = msg()
  if memory is Some(kv) {
    trace_node(raw, "input/query", "IO Node", [], Some(shape), "")
    trace_node(raw, "input/key", "IO Node", [], Some(kv), "")
    trace_node(
      raw,
      "input/value",
      "IO Node",
      [],
      Some(value_shape.unwrap_or(kv)),
      "",
    )
    if mask is Some(dims) {
      trace_node(raw, "input/mask", "IO Node", [], Some(dims), "")
    }
  } else {
    trace_node(raw, "input/x", "IO Node", [], Some(shape), "")
  }
  trace_node(
    raw,
    "output/output.1",
    "IO Node",
    [nodes.last().unwrap().id],
    Some(shape),
    "",
  )
  for node in nodes {
    trace_node(raw, node.id, node.op, node.inputs, node.dims, node.description)
  }
  finish_graph(raw)
}

///|
async fn GraphSink::run_mtorch_attention(
  self : GraphSink,
  model : &@mtnn.Module,
  input : @mt.Tensor,
  step : Int64,
  walltime : Double,
) -> @mt.Tensor {
  let heads = mtorch_attention_heads(model, input)
  let y = model.forward(input)
  self.add_graph(
    mtorch_attention_graph(input.shape, heads),
    run_metadata=cpu_profile(),
    step~,
    walltime~,
  )
  y
}

///|
fn mtorch_attention_heads(
  model : &@mtnn.Module,
  input : @mt.Tensor,
) -> Int32 raise {
  let label = mtorch_argument(model.name(), "MultiheadAttention(h=")
  guard label.split_once(", d_head=") is Some((count, size)) else {
    raise LogError::Invalid("invalid MTorch attention metadata")
  }
  let heads = @string.parse_int(count)
  let dim = @string.parse_int(size)
  let params = model.parameters()
  guard input.shape is [1, t, width] &&
    t > 0 &&
    width > 0 &&
    heads > 0 &&
    width % heads == 0 &&
    width / heads == dim &&
    input.dtype is F32 &&
    params.length() == 8 else {
    raise LogError::Invalid(
      "expected Float32 attention input [1,T,embed_dim] with T > 0",
    )
  }
  for i, p in params {
    let expected = if i % 2 == 0 { [width, width] } else { [width] }
    guard p.shape == expected &&
      p.dtype == input.dtype &&
      p.device == input.device else {
      raise LogError::Invalid("invalid MTorch attention projection")
    }
  }
  heads
}

///|
/// Project independent query, key and value tensors with the MTorch weights.
/// Masks broadcast to [B,H,T,S]. Boolean true keeps a position, floats add logits.
pub async fn GraphSink::add_mtorch_attention(
  self : GraphSink,
  model : @mtnn.MultiheadAttention,
  query : @mt.Tensor,
  key : @mt.Tensor,
  value : @mt.Tensor,
  attn_mask? : @mt.Tensor,
  is_causal~ : Bool = false,
  on_weights? : (@mt.Tensor) -> Unit,
  average_attn_weights~ : Bool = true,
  step~ : Int64,
  walltime~ : Double,
) -> @mt.Tensor {
  self.project_attention(
    query,
    key,
    value,
    model.heads,
    model.head_dim,
    attn_mask,
    is_causal,
    on_weights,
    average_attn_weights,
    step,
    walltime,
    None,
    false,
    (i, x) => {
      [model.q_proj, model.k_proj, model.v_proj, model.out_proj][i].apply(x)
    },
  )
}

///|
/// Packed PyTorch projections in Q, K, V row order. Biases are optional
/// as a pair. The returned tensor remains connected to the supplied weights.
pub async fn GraphSink::add_mtorch_packed_attention(
  self : GraphSink,
  query : @mt.Tensor,
  key : @mt.Tensor,
  value : @mt.Tensor,
  heads~ : Int32,
  in_proj_weight~ : @mt.Tensor,
  out_proj_weight~ : @mt.Tensor,
  in_proj_bias? : @mt.Tensor,
  out_proj_bias? : @mt.Tensor,
  attn_mask? : @mt.Tensor,
  is_causal~ : Bool = false,
  on_weights? : (@mt.Tensor) -> Unit,
  average_attn_weights~ : Bool = true,
  step~ : Int64,
  walltime~ : Double,
) -> @mt.Tensor {
  self.weighted_attention(
    query,
    key,
    value,
    heads,
    [in_proj_weight],
    out_proj_weight,
    in_proj_bias,
    out_proj_bias,
    attn_mask,
    is_causal,
    on_weights,
    average_attn_weights,
    step,
    walltime,
  )
}

///|
/// Separate PyTorch Q/K/V weights support distinct key and value input widths.
/// Biases retain PyTorch's concatenated Q, K, V row order.
pub async fn GraphSink::add_mtorch_separate_attention(
  self : GraphSink,
  query : @mt.Tensor,
  key : @mt.Tensor,
  value : @mt.Tensor,
  heads~ : Int32,
  q_proj_weight~ : @mt.Tensor,
  k_proj_weight~ : @mt.Tensor,
  v_proj_weight~ : @mt.Tensor,
  out_proj_weight~ : @mt.Tensor,
  in_proj_bias? : @mt.Tensor,
  out_proj_bias? : @mt.Tensor,
  attn_mask? : @mt.Tensor,
  is_causal~ : Bool = false,
  on_weights? : (@mt.Tensor) -> Unit,
  average_attn_weights~ : Bool = true,
  step~ : Int64,
  walltime~ : Double,
) -> @mt.Tensor {
  self.weighted_attention(
    query,
    key,
    value,
    heads,
    [q_proj_weight, k_proj_weight, v_proj_weight],
    out_proj_weight,
    in_proj_bias,
    out_proj_bias,
    attn_mask,
    is_causal,
    on_weights,
    average_attn_weights,
    step,
    walltime,
  )
}

///|
async fn GraphSink::weighted_attention(
  self : GraphSink,
  query : @mt.Tensor,
  key : @mt.Tensor,
  value : @mt.Tensor,
  heads : Int32,
  weights : Array[@mt.Tensor],
  out_proj_weight : @mt.Tensor,
  in_proj_bias : @mt.Tensor?,
  out_proj_bias : @mt.Tensor?,
  attn_mask : @mt.Tensor?,
  is_causal : Bool,
  on_weights : ((@mt.Tensor) -> Unit)?,
  average_attn_weights : Bool,
  step : Int64,
  walltime : Double,
  fused? : FusedMask,
) -> @mt.Tensor {
  guard out_proj_weight.shape is [width, d] &&
    width == d &&
    width > 0 &&
    heads > 0 &&
    width % heads == 0 else {
    raise LogError::Invalid(
      "expected square output projection divisible by head count",
    )
  }
  let separate = weights.length() == 3
  if separate {
    for i, x in [query, key, value] {
      guard x.shape is [_, _, features] &&
        features > 0 &&
        weights[i].shape == [width, features] else {
        raise LogError::Invalid(
          "attention projection does not match input width",
        )
      }
    }
  } else {
    guard weights[0].shape == [3 * width, width] else {
      raise LogError::Invalid("expected [3D,D] packed attention weight")
    }
  }
  let params = weights + [out_proj_weight]
  match (in_proj_bias, out_proj_bias) {
    (None, None) => ()
    (Some(b), Some(o)) if b.shape == [3 * width] && o.shape == [width] => {
      params.push(b)
      params.push(o)
    }
    _ =>
      raise LogError::Invalid("expected paired [3D] and [D] attention biases")
  }
  guard params.all(p => p.dtype is F32 && p.device == query.device) else {
    raise LogError::Invalid(
      "attention parameters must match input dtype and device",
    )
  }
  self.project_attention(
    query,
    key,
    value,
    heads,
    width / heads,
    attn_mask,
    is_causal,
    on_weights,
    average_attn_weights,
    step,
    walltime,
    fused?,
    Some(in_proj_bias is Some(_)),
    separate,
    (i, x) => {
      let w = if i == 3 {
        out_proj_weight
      } else if separate {
        weights[i]
      } else {
        @mtops.narrow(weights[0], 0, i * width, width)
      }
      let b = if i == 3 {
        out_proj_bias
      } else if in_proj_bias is Some(p) {
        Some(@mtops.narrow(p, 0, i * width, width))
      } else {
        None
      }
      @mtops.linear(x.reshape([-1, w.shape[1]]), w.t(), b).reshape([
        x.shape[0],
        x.shape[1],
        width,
      ])
    },
  )
}

///|
async fn GraphSink::project_attention(
  self : GraphSink,
  query : @mt.Tensor,
  key : @mt.Tensor,
  value : @mt.Tensor,
  heads : Int32,
  dim : Int32,
  attn_mask : @mt.Tensor?,
  is_causal : Bool,
  on_weights : ((@mt.Tensor) -> Unit)?,
  average_attn_weights : Bool,
  step : Int64,
  walltime : Double,
  fused? : FusedMask,
  projection_bias : Bool?,
  separate : Bool,
  linear : (Int32, @mt.Tensor) -> @mt.Tensor raise,
) -> @mt.Tensor {
  guard query.shape is [batch, t, width] &&
    key.shape is [b, s, d] &&
    b == batch &&
    batch > 0 &&
    t > 0 &&
    s > 0 &&
    width > 0 &&
    value.shape is [vb, vs, vd] &&
    vb == batch &&
    vs == s &&
    (separate || (width == d && width == vd)) &&
    width == heads * dim &&
    [query, key, value].all(x => x.dtype is F32 && x.device == query.device) else {
    raise LogError::Invalid(
      "expected Float32 query [B,T,D] and matching key/value batch and sequence lengths",
    )
  }
  if attn_mask is Some(mask) {
    guard !is_causal &&
      mask.shape.length() >= 2 &&
      trace_shape([batch, heads, t, s], mask.shape) == [batch, heads, t, s] &&
      mask.device == query.device &&
      (mask.dtype is BOOL || mask.dtype is F32) else {
      raise LogError::Invalid(
        "expected a broadcastable rank 2-4 Boolean or Float32 mask without causal mode",
      )
    }
  }
  let count = trace_size([batch, heads])
  fn project(layer : Int32, x : @mt.Tensor) -> @mt.Tensor raise {
    let n = x.shape[1]
    let split = linear(layer, x).reshape([batch, n, heads, dim])
    @mtops.permute(split, [0, 2, 1, 3]).reshape([count, n, dim])
  }
  let q = project(0, query)
  let k = project(1, key)
  let v = project(2, value)
  let probabilities = []
  let attended = if attn_mask is None && !is_causal && on_weights is None {
    @mtops.scaled_dot_product_attention(q, k, v)
  } else {
    masked_mtorch_attention(
      q,
      k,
      v,
      heads,
      attn_mask,
      is_causal,
      fused is None,
      if on_weights is Some(_) {
        Some(probabilities)
      } else {
        None
      },
    )
  }
  let joined = @mtops.permute(attended.reshape([batch, heads, t, dim]), [
    0, 2, 1, 3,
  ]).reshape(query.shape)
  let y = linear(3, joined)
  let report = if on_weights is Some(callback) {
    let all = @mtops.stack(probabilities, dim=0).reshape([batch, heads, t, s])
    let weights = if average_attn_weights {
      @mtops.mean_dim(all, 1)
    } else {
      all
    }
    Some((callback, weights))
  } else {
    None
  }
  self.add_graph(
    if fused is Some(kind) {
      fused_graph(
        query.shape,
        heads,
        kind,
        on_weights is Some(_),
        average_attn_weights,
      )
    } else {
      mtorch_attention_graph(
        query.shape,
        heads,
        memory=key.shape,
        value_shape?=if separate { Some(value.shape) } else { None },
        mask?=attn_mask.map(m => m.shape),
        causal=is_causal,
        projection_bias?,
      )
    },
    run_metadata=cpu_profile(),
    step~,
    walltime~,
  )
  if report is Some((callback, weights)) {
    callback(weights)
  }
  y
}

///|
fn masked_mtorch_attention(
  q : @mt.Tensor,
  k : @mt.Tensor,
  v : @mt.Tensor,
  heads : Int32,
  mask : @mt.Tensor?,
  causal : Bool,
  zero_blocked : Bool,
  probabilities : Array[@mt.Tensor]?,
) -> @mt.Tensor raise {
  let rows = q.shape[1]
  let cols = k.shape[1]
  let dim = q.shape[2]
  // Keep singleton axes intact. MTorch's add/mul backward reduces their
  // gradients. Reuse one slice for all heads sharing a mask plane.
  let (planes, offset, active) = attention_masks(
    mask, q, heads, rows, cols, causal, zero_blocked,
  )
  let cache : Map[Int32, (@mt.Tensor, @mt.Tensor)] = Map([])
  fn one(i : Int32) -> @mt.Tensor raise {
    fn slice(x : @mt.Tensor) -> @mt.Tensor raise {
      @mtops.narrow(x, 0, i, 1).reshape([x.shape[1], dim])
    }
    let scores = @mtops.mul_scalar(
      @mtops.matmul(slice(q), slice(k).transpose(0, 1)),
      1.0 / dim.to_double().sqrt(),
    )
    let plane = planes[i]
    let (bias, keep) = match cache.get(plane) {
      Some(pair) => pair
      None => {
        fn part(x : @mt.Tensor) -> @mt.Tensor raise {
          let shape = [x.shape[1], x.shape[2]]
          if x.shape[0] == 1 {
            x.reshape(shape)
          } else {
            @mtops.narrow(x, 0, plane, 1).reshape(shape)
          }
        }
        let pair = (part(offset), part(active))
        cache[plane] = pair
        pair
      }
    }
    let probs = @mtops.mul(
      @mtops.softmax(@mtops.add(scores, bias), dim=-1),
      keep,
    )
    if probabilities is Some(saved) {
      saved.push(probs)
    }
    @mtops.matmul(probs, slice(v))
  }
  let outputs = []
  for i in 0..<q.shape[0] {
    outputs.push(one(i))
  }
  @mtops.stack(outputs, dim=0)
}

///|
fn attention_masks(
  mask : @mt.Tensor?,
  q : @mt.Tensor,
  heads : Int32,
  t : Int32,
  s : Int32,
  causal : Bool,
  zero_blocked : Bool,
) -> (Array[Int32], @mt.Tensor, @mt.Tensor) raise {
  let shape = if mask is Some(m) { m.shape } else { [t, s] }
  let prefix = shape[:shape.length() - 2].to_owned()
  let rows = shape[shape.length() - 2]
  let cols = shape[shape.length() - 1]
  let count = trace_size(prefix)
  let planes = @mtops.broadcast_index_map([q.shape[0] / heads, heads], prefix)
  let plane_shape = [count, rows, cols]
  let neg = -1.0 / 0.0
  let size = trace_size(plane_shape)
  let bias = Array::make(size, 0.0)
  let keep = Array::make(size, 1.0)
  for r in 0..<(count * rows) {
    let mut blocked = true
    for c in 0..<cols {
      let i = r * cols + c
      bias[i] = match mask {
        None => if causal && c > r { neg } else { 0.0 }
        Some(m) if m.dtype is BOOL => if m.data[i] == 0.0 { neg } else { 0.0 }
        Some(m) => m.data[i]
      }
      if bias[i] != neg {
        blocked = false
      }
    }
    // Avoid softmax(-inf,...,-inf). Zeroing the probabilities also
    // suppresses the gradient into every member of this row.
    if blocked && zero_blocked {
      for i in (r * cols)..<((r + 1) * cols) {
        bias[i] = 0.0
        keep[i] = 0.0
      }
    }
  }
  let offset = if mask is Some(m) && m.dtype is F32 {
    @mt.tracked_output(bias, plane_shape, F32, q.device, [m], grad => {
      @mt.acc_grad(m, grad)
    })
  } else {
    @mt.Tensor::from_data(bias, plane_shape, device=q.device)
  }
  let active = @mt.Tensor::from_data(keep, plane_shape, device=q.device)
  (planes, offset, active)
}
