///|
priv enum FusedMask {
  Unmasked
  Padding
  Attention
}

///|
/// Export PyTorch's batch-first SelfAttention.m fast-path graph. Mask true
/// blocks a position, matching nn.MultiheadAttention rather than SDPA.
pub async fn GraphSink::add_mtorch_fused_self_attention(
  self : GraphSink,
  x : @mt.Tensor,
  heads~ : Int32,
  in_proj_weight~ : @mt.Tensor,
  in_proj_bias~ : @mt.Tensor,
  out_proj_weight~ : @mt.Tensor,
  out_proj_bias~ : @mt.Tensor,
  attn_mask? : @mt.Tensor,
  key_padding_mask? : @mt.Tensor,
  need_weights~ : Bool = true,
  average_attn_weights~ : Bool = true,
  step~ : Int64,
  walltime~ : Double,
) -> (@mt.Tensor, @mt.Tensor?) {
  guard x.shape is [batch, t, width] &&
    batch > 0 &&
    t > 0 &&
    width > 0 &&
    heads > 0 &&
    heads % 2 == 0 &&
    width % heads == 0 else {
    raise LogError::Invalid(
      "fused self-attention expects [B,T,D] and an even head count dividing D",
    )
  }
  let (kind, mask) = match (attn_mask, key_padding_mask) {
    (None, None) => (Unmasked, None)
    (Some(m), None) if m.shape == [t, t] => (Attention, Some(m))
    (None, Some(m)) if m.shape == [batch, t] => (Padding, Some(m))
    _ =>
      raise LogError::Invalid(
        "expected either [T,T] attention or [B,T] padding mask",
      )
  }
  let keep = if mask is Some(m) {
    guard m.dtype is BOOL && m.device == x.device else {
      raise LogError::Invalid("expected a Boolean mask on the input device")
    }
    let shape = if kind is Padding { [batch, 1, 1, t] } else { [t, t] }
    Some(
      @mt.Tensor::from_data(
        m.data.map(v => if v == 0.0 { 1.0 } else { 0.0 }),
        shape,
        dtype=BOOL,
        device=x.device,
      ),
    )
  } else {
    None
  }
  let mut weights = None
  let report = if need_weights {
    Some(fn(w : @mt.Tensor) { weights = Some(w) })
  } else {
    None
  }
  let y = self.weighted_attention(
    x,
    x,
    x,
    heads,
    [in_proj_weight],
    out_proj_weight,
    Some(in_proj_bias),
    Some(out_proj_bias),
    keep,
    false,
    report,
    average_attn_weights,
    step,
    walltime,
    fused=kind,
  )
  (y, weights)
}

///|
/// JIT numbers the wrapper before inlining m.forward. The mask conversion
/// and optional tuple unpack reserve slots in the wrapper's value table.
fn fused_graph(
  shape : Array[Int32],
  heads : Int32,
  kind : FusedMask,
  need : Bool,
  average : Bool,
) -> Bytes {
  let batch = shape[0]
  let t = shape[1]
  let width = shape[2]
  let root = "SelfAttention/"
  let path = root + "MultiheadAttention[m]/"
  let mask_dims = match kind {
    Unmasked => None
    Padding => Some([batch, t])
    Attention => Some([t, t])
  }
  let extra = match kind {
    Unmasked => 0
    Padding => 8
    Attention => 30
  }
  let mut next = 32 + extra + (if need { 6 } else { 0 })
  let body = msg()
  fn named(
    op : String,
    inputs : Array[String],
    dims : Array[Int32]?,
    name : String?,
    description : String,
  ) -> String {
    let id = path + name.unwrap_or(next.to_string())
    next += 1
    trace_node(body, id, op, inputs, dims, description)
    id
  }
  fn emit(op : String, inputs : Array[String], dims : Array[Int32]?) -> String {
    named(op, inputs, dims, None, "{}")
  }
  // Typed literals are pooled by first use, then hoisted in reverse order.
  let literals = []
  fn literal(key : String) -> String {
    if !literals.contains(key) {
      literals.push(key)
    }
    key
  }
  if mask_dims is Some(_) {
    for k in ["6", "None", "False", "-inf"] {
      ignore(literal(k))
    }
  }
  if kind is Attention {
    for k in ["0", "1", heads.to_string(), "-1"] {
      ignore(literal(k))
    }
  }
  let d = literal(width.to_string())
  let h = literal(heads.to_string())
  if kind is Unmasked {
    ignore(literal("None"))
  }
  let request = literal(if need { "True" } else { "False" })
  let mean = literal(if average { "True" } else { "False" })
  let mask_type = literal(
    match kind {
      Unmasked => "None"
      Padding => "1"
      Attention => "2"
    },
  )
  let ids : Map[String, String] = Map([])
  for k in literals.rev() {
    let text = match k {
      "True" => "1"
      "False" => "0"
      _ => k
    }
    ids[k] = named(
      "prim::Constant",
      [],
      None,
      None,
      if k == "None" {
        "{}"
      } else {
        "{ value : " + text + "}"
      },
    )
  }
  fn attr(prefix : String, key : String, owner : String) -> String {
    named(
      "prim::GetAttr",
      [path + owner],
      None,
      Some(prefix + key + "/" + key),
      "{ name :  " + key + " }",
    )
  }
  let linear = "NonDynamicallyQuantizableLinear[out_proj]/"
  next += 1
  let ob = attr(linear, "bias", linear + "bias/out_proj")
  next += 1
  let ow = attr(linear, "weight", linear + "weight/out_proj.1")
  let ib = attr("", "in_proj_bias", "in_proj_weight/m")
  let iw = attr("", "in_proj_weight", "in_proj_weight/m")
  let none = ids["None"]
  let x = "input/x"
  let mask = if mask_dims is Some(_) {
    let zeros = emit(
      "aten::zeros_like",
      ["input/mask", ids["6"], none, none, ids["False"], none],
      mask_dims,
    )
    let filled = named(
      "aten::masked_fill_",
      [zeros, "input/mask", ids["-inf"]],
      mask_dims,
      Some(if kind is Padding { "key_padding_mask" } else { "attn_mask" }),
      "{}",
    )
    if kind is Attention {
      let b = emit("aten::size", [x, ids["0"]], None)
      let n = emit("aten::size", [x, ids["1"]], None)
      let view = emit("prim::ListConstruct", [ids["1"], ids["1"], n, n], None)
      let m = emit("aten::view", [filled, view], Some([1, 1, t, t]))
      let expand = emit(
        "prim::ListConstruct",
        [b, ids[h], ids["-1"], ids["-1"]],
        None,
      )
      named(
        "aten::expand",
        [m, expand, ids["False"]],
        Some([batch, heads, t, t]),
        Some("merged_mask"),
        "{}",
      )
    } else {
      filled
    }
  } else {
    none
  }
  let args = [
    x,
    x,
    x,
    ids[d],
    ids[h],
    iw,
    ib,
    ow,
    ob,
    mask,
    ids[request],
    ids[mean],
    ids[mask_type],
  ]
  let op = "aten::_native_multi_head_attention"
  let y = emit(op, args, Some(shape))
  let dims = if !need {
    None
  } else if average {
    Some([batch, t, t])
  } else {
    Some([batch, heads, t, t])
  }
  let w = emit(op, args, dims)
  let result = if need {
    let pair = root + next.to_string()
    let a = root + (35 + extra).to_string()
    let b = root + (36 + extra).to_string()
    let id = root + (22 + extra).to_string()
    trace_node(body, pair, "prim::TupleConstruct", [y, w], None, "{}")
    trace_node(body, a, "prim::TupleUnpack", [pair], Some(shape), "{}")
    trace_node(body, b, "prim::TupleUnpack", [pair], dims, "{}")
    trace_node(body, id, "prim::TupleConstruct", [a, b], None, "{}")
    id
  } else {
    y
  }
  let raw = msg()
  trace_node(raw, x, "IO Node", [], Some(shape), "")
  if mask_dims is Some(_) {
    trace_node(raw, "input/mask", "IO Node", [], mask_dims, "")
  }
  trace_node(
    raw,
    "output/output.1",
    "IO Node",
    [result],
    Some(if need { [1] } else { shape }),
    "",
  )
  raw.buf.write_bytesview(body.bytes())
  finish_graph(raw)
}
