///|
/// Export the pre-norm walkzzz/torch block. Keep the concrete type because
/// Module.name() omits the head count, which cannot be inferred from weights.
pub async fn GraphSink::add_mtorch_transformer(
  self : GraphSink,
  model : @mtnn.TransformerBlock,
  input : @mt.Tensor,
  step~ : Int64,
  walltime~ : Double,
) -> @mt.Tensor {
  self.prepare_summary()
  let heads = mtorch_attention_heads(model.attn, input)
  let y = model.apply(input)
  let shape = input.shape
  let body = mtorch_block_nodes(
    shape,
    heads,
    model.ffn_dim,
    model.norm1.eps,
    model.norm2.eps,
  )
  let output = body.last().unwrap().id
  let raw = msg()
  trace_node(raw, "input/x", "IO Node", [], Some(shape), "")
  trace_node(raw, "output/output.1", "IO Node", [output], Some(shape), "")
  for n in body {
    trace_node(raw, n.id, n.op, n.inputs, n.dims, n.description)
  }
  self.add_graph(
    finish_graph(raw),
    run_metadata=cpu_profile(),
    step~,
    walltime~,
  )
  y
}

///|
fn mtorch_block_nodes(
  shape : Array[Int32],
  heads : Int32,
  inner_width : Int32,
  eps1 : Double,
  eps2 : Double,
) -> Array[JitNode] {
  let root = "TransformerBlock"
  let width = shape[2]
  let flat = [shape[1], width]
  // PyTorch JIT numbers the outer forward before inlining the five children.
  // The first two child calls precede the first residual's alpha constant.
  let mut outer = 97
  let mut inner = 166
  let body : Array[JitNode] = []
  fn emit(
    path : String,
    op : String,
    args : Array[String],
    dims : Array[Int32]?,
    label : String,
    desc : String,
  ) -> String {
    let index = if path == root {
      outer += 1
      outer - 1
    } else {
      inner += 1
      inner - 1
    }
    let id = path + "/" + (if label == "" { index.to_string() } else { label })
    body.push({ id, op, inputs: args, dims, description: desc, scope: path, })
    id
  }
  fn literal(path : String, value : String) -> String {
    emit(path, "prim::Constant", [], None, "", "{ value : " + value + "}")
  }
  fn params(path : String, key : String, i : Int32) -> (String, String) {
    fn attr(name : String) -> String {
      emit(
        path + "/" + name,
        "prim::GetAttr",
        [path + "/weight/" + key],
        None,
        scope_name(name, i, 10),
        "{ name :  " + name + " }",
      )
    }
    let bias = attr("bias")
    (attr("weight"), bias)
  }
  fn norm(
    x : String,
    key : String,
    eps : Double,
    i : Int32,
    label : String,
  ) -> String {
    let path = root + "/LayerNorm[" + key + "]"
    let enabled = literal(path, "1")
    let epsilon = literal(path, onnx_float(eps, python=true))
    let dim = literal(path, width.to_string())
    let (w, b) = params(path, key, i)
    let dims = emit(path, "prim::ListConstruct", [dim], None, "", "{}")
    emit(
      path,
      "aten::layer_norm",
      [x, dims, w, b, epsilon, enabled],
      Some(shape),
      label,
      "{}",
    )
  }
  let normalized = norm("input/x", "norm1", eps1, 2, "input.1")
  let path = root + "/MultiheadAttention[attn]"
  let nodes = mtorch_attention_nodes(shape, heads)
  let constants : Map[String, String] = Map([])
  for n in nodes {
    if n.op == "prim::Constant" {
      constants[n.description] = ""
    }
  }
  for desc in constants.keys().to_array().rev() {
    constants[desc] = emit(path, "prim::Constant", [], None, "", desc)
  }
  inner += 4 // projection handles
  let ids = Map([("input/x", normalized)])
  let mut projection = ""
  let mut index = 3
  for n in nodes {
    let args = n.inputs.map(k => ids.get(k).unwrap_or(k))
    ids[n.id] = match n.op {
      "prim::Constant" => constants[n.description]
      "prim::GetAttr" => {
        projection = n.inputs[0].split("/").last().unwrap().to_owned()
        let scope = path + "/Linear[" + projection + "]"
        let key = if n.description == "{ name :  bias }" {
          "bias"
        } else {
          "weight"
        }
        let label = scope_name(key, index, 10)
        if key == "weight" {
          index += 1
        }
        emit(
          scope + "/" + key,
          n.op,
          [scope + "/weight/" + projection],
          None,
          label,
          n.description,
        )
      }
      "aten::linear" =>
        emit(path + "/Linear[" + projection + "]", n.op, args, n.dims, "", "{}")
      "aten::scaled_dot_product_attention" =>
        emit(path, n.op, args, n.dims, "a", "{}")
      "aten::reshape" if n.id.has_suffix("/input") =>
        emit(path, n.op, args, n.dims, "input.3", "{}")
      _ => emit(path, n.op, args, n.dims, "", "{}")
    }
  }
  let attended = ids[nodes.last().unwrap().id]
  fn residual(x : String, y : String, label : String) -> String {
    emit(
      root,
      "aten::add",
      [x, y, literal(root, "1")],
      Some(shape),
      label,
      "{}",
    )
  }
  let after = residual("input/x", attended, "input.5")
  let normalized2 = norm(after, "norm2", eps2, 7, "")
  outer += 5 // norm2 call and traced shape conversion
  fn reshape(
    x : String,
    target : Array[Int32],
    actual : Array[Int32],
    label : String,
  ) -> String {
    let dims = emit(
      root,
      "prim::ListConstruct",
      target.map(d => literal(root, d.to_string())),
      None,
      "",
      "{}",
    )
    emit(root, "aten::reshape", [x, dims], Some(actual), label, "{}")
  }
  let data = reshape(normalized2, [-1, width], flat, "input.7")
  fn linear(
    x : String,
    key : String,
    i : Int32,
    dims : Array[Int32],
    label : String,
  ) -> String {
    let scope = root + "/Linear[" + key + "]"
    let (w, b) = params(scope, key, i)
    outer += 1
    emit(scope, "aten::linear", [x, w, b], Some(dims), label, "{}")
  }
  let hidden = [shape[1], inner_width]
  let fc1 = linear(data, "fc1", 8, hidden, "")
  let relu = emit(root, "aten::relu", [fc1], Some(hidden), "input", "{}")
  let fc2 = linear(relu, "fc2", 9, flat, "projected")
  ignore(residual(after, reshape(fc2, [1, -1, width], shape, ""), ""))
  body
}
