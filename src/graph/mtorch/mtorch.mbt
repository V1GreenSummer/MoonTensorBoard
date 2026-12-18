///|
/// Concrete normalization layers expose epsilon and grouping metadata.
pub(all) enum MTorchNorm {
  Layer(@mtnn.LayerNorm)
  Group(@mtnn.GroupNorm)
}

///|
fn MTorchNorm::module_ref(self : MTorchNorm) -> &@mtnn.Module {
  match self {
    Layer(b) => (b : &@mtnn.Module)
    Group(b) => (b : &@mtnn.Module)
  }
}

///|
fn MTorchNorm::evaluate(
  self : MTorchNorm,
  x : @mt.Tensor,
  literals : Array[String],
) -> @mt.Tensor raise {
  let (size, eps, weight, bias) = match self {
    Layer(b) => {
      guard x.shape.last() == Some(b.gamma.shape[0]) && b.gamma.shape[0] > 0 else {
        raise LogError::Invalid("incompatible LayerNorm input")
      }
      (b.gamma.shape[0], b.eps, b.gamma, b.beta)
    }
    Group(b) => {
      guard x.shape.length() >= 2 &&
        x.shape[1] == b.channels &&
        x.numel() / b.groups != 1 else {
        raise LogError::Invalid("incompatible GroupNorm input")
      }
      (b.groups, b.eps, b.gamma, b.beta)
    }
  }
  literals.push("{ value : " + size.to_string() + "}")
  literals.push("{ value : " + onnx_float(eps, python=true) + "}")
  literals.push("{ value : 1}")
  if x.data.is_empty() {
    guard x.dtype == weight.dtype && x.device == weight.device else {
      raise LogError::Invalid("incompatible empty normalization input")
    }
    return empty_mtorch_output(x, x.shape.copy(), [x, weight, bias])
  }
  if self is Group(b) && x.shape.length() != 4 {
    // MTorch accepts NCHW. GroupNorm reduces over all trailing axes,
    // so collapsing them to one spatial axis preserves the grouping.
    let view = x.reshape([x.shape[0], b.channels, 1, -1])
    let y = b.apply(view).reshape(x.shape)
    // With no spatial axes, closely spaced channel values amplify
    // float32 cancellation. Use PyTorch's Welford and affine rounding
    // order for the forward values, retaining the MTorch backward.
    if x.shape.length() == 2 && x.dtype is F32 {
      let width = b.channels / b.groups
      fn f32(v : Double) -> Double {
        Float::from_double(v).to_double()
      }
      let values = y.data.copy()
      for group in 0..<(x.shape[0] * b.groups) {
        let start = group * width
        let (mean, variance) = group_moments(x.data, start, width, f32)
        let scale = f32(1.0 / f32(f32(variance + f32(b.eps)).sqrt()))
        for i in start..<(start + width) {
          let c = i % b.channels
          let gain = f32(b.gamma.data[c] * scale)
          values[i] = x.data[i] * gain + f32(b.beta.data[c] - f32(mean * gain))
        }
      }
      return @mt.tracked_output(
        values,
        y.shape.copy(),
        y.dtype,
        y.device,
        [y],
        grad => @mt.acc_grad(y, grad),
      )
    }
    return y
  }
  self.module_ref().forward(x)
}

///|
/// Concrete layers exposing the buffers erased by MTorch's Module trait.
pub(all) enum MTorchBatchNorm {
  Batch1d(@mtnn.BatchNorm1d)
  Batch2d(@mtnn.BatchNorm2d)
}

///|
fn MTorchBatchNorm::module_ref(self : MTorchBatchNorm) -> &@mtnn.Module {
  match self {
    Batch1d(b) => (b : &@mtnn.Module)
    Batch2d(b) => (b : &@mtnn.Module)
  }
}

///|
fn MTorchBatchNorm::stats(self : MTorchBatchNorm) -> @mtnn.BatchNorm2d {
  match self {
    Batch1d(b) => b.inner
    Batch2d(b) => b
  }
}

///|
fn MTorchBatchNorm::evaluate(
  self : MTorchBatchNorm,
  x : @mt.Tensor,
) -> @mt.Tensor raise {
  let b = self.stats()
  guard x.shape.length() >= 2 &&
    x.shape[1] == b.gamma.shape[0] &&
    (match self {
      Batch1d(_) => x.shape.length() <= 3
      Batch2d(_) => x.shape.length() == 4
    }) else {
    raise LogError::Invalid("invalid BatchNorm input shape")
  }
  if x.data.is_empty() {
    guard x.dtype == b.gamma.dtype && x.device == b.gamma.device else {
      raise LogError::Invalid("incompatible empty MTorch BatchNorm input")
    }
    return empty_mtorch_output(x, x.shape.copy(), [x, b.gamma, b.beta])
  }
  let training = b.training
  defer b.train(training)
  b.train(false)
  self.module_ref().forward(x)
}

///|
/// Ordered MTorch containers whose forward pass applies every member.
pub trait MTorchContainer {
  fn ordered_modules(Self) -> (&@mtnn.Module, Array[&@mtnn.Module])
}

///|
pub impl MTorchContainer for @mtnn.Sequential with fn ordered_modules(self) {
  (self, self.modules)
}

///|
pub impl MTorchContainer for @mtnn.ModuleList with fn ordered_modules(self) {
  (self, self.modules)
}

///|
/// Execute the actual MTorch layers in sequence, recording each result.
/// The returned tensor retains its MTorch autograd graph. Visible Dropout layers
/// run in evaluation mode by default. Supply concrete BatchNorm layers via
/// batch_norms to evaluate with their running statistics. Other layers retain
/// their current mode.
/// Supply concrete blocks in transformers to expand their attention and residual paths.
/// Supply nested Sequential and ModuleList objects in submodules and module_lists.
/// MTorch erases their concrete type when adding them to a parent.
pub async fn[T : MTorchContainer] GraphSink::add_mtorch_graph(
  self : GraphSink,
  model : T,
  input : @mt.Tensor,
  submodules~ : Array[@mtnn.Sequential] = [],
  transformers~ : Array[@mtnn.TransformerBlock] = [],
  module_lists~ : Array[@mtnn.ModuleList] = [],
  eval_dropout~ : Bool = true,
  padding_idx? : Int32,
  max_norm? : Double,
  norm_type~ : Double = 2.0,
  scale_grad_by_freq~ : Bool = false,
  sparse_grad? : (MTorchSparseGradient) -> Unit,
  flattens~ : Array[(@mtnn.Flatten, Int32)] = [],
  norms~ : Array[MTorchNorm] = [],
  batch_norms~ : Array[MTorchBatchNorm] = [],
  step~ : Int64,
  walltime~ : Double,
) -> @mt.Tensor {
  self.prepare_summary()
  let leaves = []
  let nested = submodules.map(s => MTorchContainer::ordered_modules(s))
  for list in module_lists {
    nested.push(MTorchContainer::ordered_modules(list))
  }
  let seen = Array::make(nested.length(), false)
  let parents : Array[&@mtnn.Module] = []
  fn visit(
    current : &@mtnn.Module,
    modules : Array[&@mtnn.Module],
    path : String,
  ) -> Unit raise LogError {
    guard parents.length() < 95 && !parents.any(p => physical_equal(p, current)) else {
      raise LogError::Invalid("cyclic or deeply nested MTorch sequence")
    }
    parents.push(current)
    for i, layer in modules {
      let name = mtorch_class(layer)
      let child = path + "/" + name + "[\{i}]"
      if name == "Sequential" || name == "ModuleList" {
        let mut matched = false
        for j, pair in nested {
          let (candidate, members) = pair
          if physical_equal(candidate, layer) {
            seen[j] = true
            if !matched {
              if members.is_empty() {
                // Keep the call for JIT numbering even without any children.
                leaves.push((child, layer, true))
              } else {
                visit(candidate, members, child)
              }
            }
            matched = true
          }
        }
        if matched {
          continue
        }
        guard !parents.any(p => physical_equal(p, layer)) else {
          raise LogError::Invalid("cyclic MTorch sequence")
        }
      }
      leaves.push((child, layer, false))
    }
    ignore(parents.pop())
  }
  let (root, members) = model.ordered_modules()
  visit(root, members, mtorch_class(root))
  guard seen.all(found => found) else {
    raise LogError::Invalid(
      "MTorch submodule is not reachable from this sequence",
    )
  }
  self.run_mtorch(
    leaves, input, transformers, flattens, norms, batch_norms, eval_dropout, padding_idx,
    max_norm, norm_type, scale_grad_by_freq, sparse_grad, step, walltime,
  )
}

///|
/// Execute one MTorch module as a root node. Set eval_dropout=false
/// to use the original Dropout layer in its current mode.
pub async fn GraphSink::add_mtorch_module(
  self : GraphSink,
  model : &@mtnn.Module,
  input : @mt.Tensor,
  eval_dropout~ : Bool = true,
  padding_idx? : Int32,
  max_norm? : Double,
  norm_type~ : Double = 2.0,
  scale_grad_by_freq~ : Bool = false,
  sparse_grad? : (MTorchSparseGradient) -> Unit,
  flattens~ : Array[(@mtnn.Flatten, Int32)] = [],
  norms~ : Array[MTorchNorm] = [],
  batch_norms~ : Array[MTorchBatchNorm] = [],
  step~ : Int64,
  walltime~ : Double,
) -> @mt.Tensor {
  self.prepare_summary()
  let cls = mtorch_class(model)
  if (cls == "GRUCell" || cls == "LSTMCell" || cls == "MultiheadAttention") &&
    flattens.is_empty() &&
    norms.is_empty() &&
    batch_norms.is_empty() &&
    padding_idx is None &&
    max_norm is None &&
    sparse_grad is None &&
    !scale_grad_by_freq {
    if cls == "MultiheadAttention" {
      return self.run_mtorch_attention(model, input, step, walltime)
    }
    let outputs = self.run_mtorch_cell(
      model,
      input,
      [],
      cls == "LSTMCell",
      step,
      walltime,
      (x, _) => [model.forward(x)],
    )
    return outputs[0]
  }
  self.run_mtorch(
    [(cls, model, false)],
    input,
    [],
    flattens,
    norms,
    batch_norms,
    eval_dropout,
    padding_idx,
    max_norm,
    norm_type,
    scale_grad_by_freq,
    sparse_grad,
    step,
    walltime,
  )
}

///|
fn mtorch_class(layer : &@mtnn.Module) -> String {
  let label = layer.name()
  match label.split_once("(") {
    Some((name, _)) => name.to_owned()
    None => label
  }
}

///|
async fn GraphSink::run_mtorch(
  self : GraphSink,
  layers : Array[(String, &@mtnn.Module, Bool)],
  input : @mt.Tensor,
  transformers : Array[@mtnn.TransformerBlock],
  flattens : Array[(@mtnn.Flatten, Int32)],
  norms : Array[MTorchNorm],
  batch_norms : Array[MTorchBatchNorm],
  eval_dropout : Bool,
  padding_idx : Int32?,
  max_norm : Double?,
  norm_type : Double,
  scale_grad_by_freq : Bool,
  sparse_grad : ((MTorchSparseGradient) -> Unit)?,
  step : Int64,
  walltime : Double,
) -> @mt.Tensor {
  guard !(scale_grad_by_freq && sparse_grad is Some(_)) else {
    raise LogError::Invalid(
      "sparse Embedding gradients do not support scale_grad_by_freq",
    )
  }
  if padding_idx is Some(_) ||
    scale_grad_by_freq ||
    max_norm is Some(_) ||
    sparse_grad is Some(_) {
    guard layers.any(pair => mtorch_class(pair.1) == "Embedding") else {
      raise LogError::Invalid(
        "Embedding options require a visible Embedding layer",
      )
    }
  }
  for block in transformers {
    guard layers.any(pair => physical_equal(pair.1, (block : &@mtnn.Module))) else {
      raise LogError::Invalid(
        "MTorch transformer is not reachable from this sequence",
      )
    }
  }
  for i, (flat, _) in flattens {
    guard layers.any(pair => physical_equal(pair.1, (flat : &@mtnn.Module))) else {
      raise LogError::Invalid("MTorch Flatten is not a visible layer")
    }
    for j in 0..<i {
      guard !physical_equal(flat, flattens[j].0) else {
        raise LogError::Invalid("duplicate MTorch Flatten binding")
      }
    }
  }
  for norm in norms {
    guard layers.any(pair => physical_equal(pair.1, norm.module_ref())) else {
      raise LogError::Invalid("MTorch normalization layer is not visible")
    }
  }
  for norm in batch_norms {
    guard layers.any(pair => physical_equal(pair.1, norm.module_ref())) else {
      raise LogError::Invalid("MTorch BatchNorm is not a visible layer")
    }
  }
  let mut x = input
  ignore(
    self.add_model(
      trace => {
        let mut node = trace.input("input", x)
        for (path, layer, empty_sequence) in layers {
          let label = layer.name()
          let cls = mtorch_class(layer)
          let mut norm = None
          for b in batch_norms {
            if physical_equal(b.module_ref(), layer) {
              norm = Some(b)
              break
            }
          }
          let mut affine = None
          for b in norms {
            if physical_equal(b.module_ref(), layer) {
              affine = Some(b)
              break
            }
          }
          let op = match cls {
            "MaxPool2d" => "aten::max_pool2d"
            "AvgPool2d" => "aten::avg_pool2d"
            "LayerNorm" if affine is Some(_) => "aten::layer_norm"
            "GroupNorm" if affine is Some(_) => "aten::group_norm"
            "BatchNorm1d" | "BatchNorm2d" if norm is Some(_) =>
              "aten::batch_norm"
            "Embedding" => "aten::embedding"
            "Conv2d" => "aten::_convolution"
            "Linear" => "aten::linear"
            "ReLU" => "aten::relu"
            "Flatten" => "aten::flatten"
            "Dropout" => "aten::dropout"
            "Softmax" => "aten::softmax"
            "SiLU" => "aten::silu"
            "GELU" => "aten::gelu"
            "LeakyReLU" => "aten::leaky_relu"
            "Sigmoid" => "aten::sigmoid"
            "Tanh" => "aten::tanh"
            _ => "mtorch::" + cls
          }
          let args = [node]
          let params = layer.parameters()
          if norm is Some(b) {
            params.push(b.stats().running_mean)
            params.push(b.stats().running_var)
          }
          let block = for t in transformers {
            if physical_equal(layer, (t : &@mtnn.Module)) {
              break Some(t)
            }
          } nobreak {
            None
          }
          let attention = cls == "MultiheadAttention" || block is Some(_)
          let heads = if block is Some(t) {
            mtorch_attention_heads(t.attn, x)
          } else if attention {
            mtorch_attention_heads(layer, x)
          } else {
            0
          }
          let shape_only = attention || (cls == "Embedding" && max_norm is None)
          for n, param in params {
            let key = if cls == "Embedding" {
              "weight"
            } else if norm is Some(_) {
              ["weight", "bias", "running_mean", "running_var"][n]
            } else if (cls == "Linear" || cls == "Conv2d" || affine is Some(_)) &&
              n < 2 {
              if n == 0 {
                "weight"
              } else {
                "bias"
              }
            } else {
              "parameter_" + n.to_string()
            }
            // A lookup needs only the table shape for GraphDef. Avoid
            // serializing the entire vocabulary just to record its edge.
            if shape_only {
              let id = path + "/" + key
              guard !trace.names.contains(id) else {
                raise LogError::Invalid("duplicate MTorch parameter")
              }
              trace.names[id] = true
              trace.recorded.push({
                id,
                op: "prim::GetAttr",
                scope: "",
                inputs: [],
                dims: Some(param.shape.copy()),
                description: "{ name :  " + key + " }",
              })
              continue
            }
            args.push(
              trace.record(
                path + "/" + key,
                "prim::GetAttr",
                [],
                NumericSource::to_numeric_array(param),
                "{ name :  " + key + " }",
              ),
            )
          }
          // MTorch exposes layer arguments through the Module name.
          let literals = match cls {
            "GELU" => ["{ value :  tanh }"]
            "LeakyReLU" => {
              let slope = @string.parse_double(
                mtorch_argument(label, "LeakyReLU(slope="),
              )
              ["{ value : " + onnx_float(slope, python=true) + "}"]
            }
            "Softmax" => {
              let dim = @string.parse_int(
                mtorch_argument(label, "Softmax(dim="),
              )
              let rank = x.shape.length().max(1)
              guard dim >= -rank && dim < rank && x.dtype.is_float() else {
                raise LogError::Invalid("invalid Softmax dimension or dtype")
              }
              ["{ value : " + dim.to_string() + "}", "{}"]
            }
            _ => []
          }
          let mut axes = None
          if cls == "Flatten" {
            for (flat, end_dim) in flattens {
              if physical_equal(layer, (flat : &@mtnn.Module)) {
                axes = Some((flat.start_dim, end_dim))
                break
              }
            }
          }
          let source_tensor = x
          x = if cls == "Embedding" {
            guard params is [table] &&
              table.shape is [rows, width] &&
              (x.dtype is I32 || x.dtype is I64) &&
              x.device == table.device &&
              x.data.all(v => {
                v >= 0.0 && v < rows.to_double() && v == v.to_int().to_double()
              }) else {
              raise LogError::Invalid(
                "Embedding expects in-range Int32 or Int64 indices",
              )
            }
            ignore(trace_size([..x.shape, width]))
            let padding = match padding_idx {
              None => -1
              Some(p) if p >= -rows && p < rows =>
                if p < 0 {
                  rows + p
                } else {
                  p
                }
              _ =>
                raise LogError::Invalid("Embedding padding index out of range")
            }
            if max_norm is Some(limit) {
              let ids = x.data.map(v => v.to_int())
              let updated = args[1].data.renorm_rows(ids, limit, norm_type)
              if !physical_equal(updated, args[1].data) {
                let values = updated.values()
                for row in ids {
                  for col in 0..<width {
                    let i = row * width + col
                    table.data[i] = values[i]
                  }
                }
              }
              args[0] = trace.mtorch_renorm(
                path,
                args[0],
                args[1],
                limit,
                norm_type,
              )
            }
            literals.push("{ value : " + padding.to_string() + "}")
            literals.push(
              if scale_grad_by_freq {
                "{ value : 1}"
              } else {
                "{ value : 0}"
              },
            )
            literals.push(
              if sparse_grad is Some(_) {
                "{ value : 1}"
              } else {
                "{ value : 0}"
              },
            )
            let gathered = if sparse_grad is Some(receive) {
              sparse_embedding(table, x, width, padding, receive)
            } else if x.data.is_empty() {
              @mtops.embedding_gather(table, x)
            } else {
              layer.forward(x)
            }
            if sparse_grad is None &&
              (padding >= 0 || scale_grad_by_freq) &&
              gathered.requires_grad &&
              !x.data.is_empty() {
              embedding_gradient(
                gathered, x, width, padding, scale_grad_by_freq,
              )
            } else {
              gathered
            }
          } else if cls == "GRUCell" || cls == "LSTMCell" {
            let (outputs, _) = mtorch_cell_forward(
              layer,
              x,
              [],
              cls == "LSTMCell",
              (input, _) => [layer.forward(input)],
            )
            outputs[0]
          } else if cls == "Conv2d" {
            mtorch_conv(layer, label, x, params, literals)
          } else if cls == "MaxPool2d" || cls == "AvgPool2d" {
            mtorch_pool(layer, cls, label, x, literals)
          } else if affine is Some(b) {
            b.evaluate(x, literals)
          } else if norm is Some(b) {
            literals.push("{ value : 0}")
            literals.push(
              "{ value : " + onnx_float(b.stats().momentum, python=true) + "}",
            )
            literals.push(
              "{ value : " + onnx_float(b.stats().eps, python=true) + "}",
            )
            literals.push("{ value : 1}")
            b.evaluate(x)
          } else if cls == "Dropout" {
            let p = @string.parse_double(mtorch_argument(label, "Dropout(p="))
            literals.push("{ value : " + onnx_float(p, python=true) + "}")
            if eval_dropout {
              // Module has no mode getter. Use an isolated MTorch layer to
              // leave the original mode and random stream intact on all exits.
              let eval_layer = @mtnn.Dropout::new(p)
              eval_layer.train(false)
              eval_layer.apply(x)
            } else {
              layer.forward(x)
            }
          } else if axes is Some((start_dim, end_dim)) {
            x.reshape(flatten_shape(x.shape, start_dim, end_dim))
          } else if cls == "Linear" && x.data.is_empty() {
            empty_mtorch_linear(x, params)
          } else if cls == "Softmax" &&
            (x.data.is_empty() || x.shape.is_empty()) {
            // Avoid MTorch's division by zero for a zero-width axis.
            let source = x
            @mt.tracked_output(
              if x.data.is_empty() {
                []
              } else {
                [1.0]
              },
              x.shape.copy(),
              x.dtype,
              x.device,
              [source],
              _ => @mt.acc_grad(source, Array::make(source.data.length(), 0.0)),
            )
          } else {
            layer.forward(x)
          }
          if cls == "Flatten" {
            let (start_dim, end_dim) = axes.unwrap_or(
              (x.shape.length() - 1, -1),
            )
            literals.push("{ value : " + start_dim.to_string() + "}")
            literals.push("{ value : " + end_dim.to_string() + "}")
          } else if cls == "Dropout" {
            // In MTorch evaluation and zero probability both return the input.
            literals.push(
              if physical_equal(source_tensor, x) {
                "{ value : 0}"
              } else {
                "{ value : 1}"
              },
            )
          }
          for i, description in literals {
            trace.recorded.push({
              id: path + "/constant" + i.to_string(),
              op: "prim::Constant",
              scope: "",
              inputs: [],
              dims: None,
              description,
            })
          }
          if cls == "Embedding" && !shape_only {
            // Keep the raw trace valid even when another layer prevents
            // PyTorch scope reconstruction.
            args.swap(0, 1)
          }
          node = trace.record(
            path,
            op,
            args,
            NumericSource::to_numeric_array(x),
            if block is Some(t) {
              heads.to_string() +
              "," +
              t.norm1.eps.to_string() +
              "," +
              t.norm2.eps.to_string()
            } else if attention {
              heads.to_string()
            } else if cls == "GRUCell" ||
              cls == "LSTMCell" ||
              op.has_prefix("aten::") ||
              (
                (cls == "Identity" || empty_sequence) &&
                physical_equal(x, source_tensor)
              ) {
              "{}"
            } else {
              label
            },
          )
          if attention {
            for j in 0..<params.length() {
              trace.recorded.last().unwrap().inputs.push(
                path + "/parameter_" + j.to_string(),
              )
            }
          } else if shape_only {
            trace.recorded.last().unwrap().inputs.insert(0, path + "/weight")
          }
          for i in 0..<literals.length() {
            trace.recorded.last().unwrap().inputs.push(
              path + "/constant" + i.to_string(),
            )
          }
        }
        [node]
      },
      step~,
      walltime~,
    ),
  )
  x
}

///|
/// MTorch 0.1.159 broadcasts [0, n] + [n] to [1, n] and reads an empty
/// buffer. An empty batch has an empty output and zero parameter gradients.
fn empty_mtorch_linear(
  x : @mt.Tensor,
  params : Array[@mt.Tensor],
) -> @mt.Tensor raise {
  guard params.length() >= 1 &&
    params[0].shape is [width, features] &&
    x.shape is [.., last] &&
    last == features &&
    features > 0 &&
    params.all(p => p.dtype == x.dtype && p.device == x.device) else {
    raise LogError::Invalid("incompatible empty MTorch linear input")
  }
  let shape = x.shape.copy()
  shape[shape.length() - 1] = width
  let parents = [x]
  parents.append(params)
  empty_mtorch_output(x, shape, parents)
}

///|
fn empty_mtorch_output(
  x : @mt.Tensor,
  shape : Array[Int32],
  parents : Array[@mt.Tensor],
) -> @mt.Tensor raise {
  @mt.tracked_output([], shape, x.dtype, x.device, parents, _ => {
    for p in parents {
      @mt.acc_grad(p, Array::make(p.data.length(), 0.0))
    }
  })
}

///|
fn mtorch_argument(
  label : String,
  prefix : String,
) -> StringView raise LogError {
  guard label.strip_prefix(prefix[:]) is Some(rest) &&
    rest.strip_suffix(")") is Some(text) else {
    raise LogError::Invalid("invalid MTorch module argument")
  }
  text
}

///|
/// MTorch names expose the effective square kernel and stride, including
/// the default stride. Its kernels expect an explicit batch dimension.
fn mtorch_pool(
  layer : &@mtnn.Module,
  cls : String,
  label : String,
  x : @mt.Tensor,
  literals : Array[String],
) -> @mt.Tensor raise {
  let args = mtorch_argument(label, cls + "(k=")
  guard args.split_once(", s=") is Some((k, s)) else {
    raise LogError::Invalid("invalid MTorch pool arguments")
  }
  let kernel = @string.parse_int(k)
  let stride = @string.parse_int(s)
  let rank = x.shape.length()
  guard (rank == 3 || rank == 4) &&
    kernel > 0 &&
    stride > 0 &&
    x.shape[rank - 3] > 0 &&
    x.shape[rank - 2] >= kernel &&
    x.shape[rank - 1] >= kernel else {
    raise LogError::Invalid("incompatible MTorch pooling input")
  }
  literals.push("{ value : " + kernel.to_string() + "}")
  literals.push("{ value : " + stride.to_string() + "}")
  literals.push("{ value : 0}") // padding
  if cls == "MaxPool2d" {
    literals.push("{ value : 1}") // dilation
  }
  literals.push("{ value : 0}") // ceil_mode
  if cls == "AvgPool2d" {
    literals.push("{ value : 1}") // count_include_pad
    literals.push("{}") // divisor_override
  }
  // MTorch 0.1.159 starts with a finite sentinel and skips NaNs.
  // Reuse the native indexed reduction only for affected inputs.
  if cls == "MaxPool2d" && x.data.any(v => v.is_nan() || v == -1.0 / 0.0) {
    return mtorch_indexed_pool(x, kernel, stride)
  }
  if rank == 4 {
    return layer.forward(x)
  }
  let y = layer.forward(x.reshape([1, x.shape[0], x.shape[1], x.shape[2]]))
  y.reshape(y.shape[1:].to_owned())
}

///|
fn mtorch_indexed_pool(
  x : @mt.Tensor,
  kernel : Int32,
  stride : Int32,
) -> @mt.Tensor raise {
  let dims = x.shape.copy()
  let h = dims.length() - 2
  let w = h + 1
  let width = dims[w]
  let source = dims[h] * width
  dims[h] = (dims[h] - kernel) / stride + 1
  dims[w] = (width - kernel) / stride + 1
  let plane = dims[h] * dims[w]
  let offsets = Array::makei(trace_size(dims), i => {
    let start = i / plane * source +
      (i % plane / dims[w] * width + i % dims[w]) * stride
    let mut best = start
    for row in 0..<kernel {
      for col in 0..<kernel {
        let j = start + row * width + col
        if x.data[j].is_nan() || x.data[j] > x.data[best] {
          best = j
        }
      }
    }
    best
  })
  @mt.tracked_output(
    offsets.map(i => x.data[i]),
    dims,
    x.dtype,
    x.device,
    [x],
    grad => {
      let dx = Array::make(x.numel(), 0.0)
      for i, v in grad {
        dx[offsets[i]] += v
      }
      @mt.acc_grad(x, dx)
    },
  )
}

///|
/// Run MTorch's NCHW convolution and capture PyTorch's _convolution
/// arguments, including the default dilation, groups and backend flags.
fn mtorch_conv(
  layer : &@mtnn.Module,
  label : String,
  x : @mt.Tensor,
  params : Array[@mt.Tensor],
  literals : Array[String],
) -> @mt.Tensor raise {
  let args = mtorch_argument(label, "Conv2d(k=")
  guard args.split_once(", s=") is Some((k, tail)) &&
    tail.split_once(", p=") is Some((s, p)) else {
    raise LogError::Invalid("invalid MTorch convolution arguments")
  }
  let kernel = @string.parse_int(k)
  let stride = @string.parse_int(s)
  let padding = @string.parse_int(p)
  let rank = x.shape.length()
  guard (rank == 3 || rank == 4) &&
    params.length() >= 1 &&
    params[0].shape is [out, channels, kh, kw] &&
    kernel == kh &&
    kernel == kw &&
    channels > 0 &&
    out > 0 &&
    x.shape[rank - 3] == channels &&
    stride > 0 &&
    padding >= 0 &&
    kernel > 0 &&
    x.shape[rank - 2] > 0 &&
    x.shape[rank - 1] > 0 else {
    raise LogError::Invalid("incompatible MTorch convolution input")
  }
  let spatial = []
  for i in (rank - 2)..<rank {
    let size = x.shape[i].to_int64() + 2L * padding.to_int64()
    guard size >= kernel.to_int64() && size <= 2147483647L else {
      raise LogError::Invalid("invalid padded convolution size")
    }
    spatial.push((size.to_int() - kernel) / stride + 1)
  }
  let batch = if rank == 4 { x.shape[0] } else { 1 }
  ignore(trace_size([batch, out, ..spatial]))
  guard params.all(p => p.device == x.device && p.dtype == x.dtype) else {
    raise LogError::Invalid("incompatible MTorch convolution dtype or device")
  }
  for v in [stride, padding, 1, 0, 0, 1, 0, 0, 1, 1] {
    literals.push("{ value : " + v.to_string() + "}")
  }
  if rank == 3 {
    let y = layer.forward(x.reshape([1, ..x.shape]))
    return y.reshape(y.shape[1:].to_owned())
  }
  if x.shape[0] == 0 {
    return empty_mtorch_output(x, [0, out, ..spatial], [x, ..params])
  }
  layer.forward(x)
}

///|
/// Filter the gradient flowing into MTorch's gather. The community kernel
/// still scatters the contributions into the original trainable table.
fn embedding_gradient(
  gathered : @mt.Tensor,
  indices : @mt.Tensor,
  width : Int32,
  padding : Int32,
  scale : Bool,
) -> @mt.Tensor raise {
  let ids = indices.data.map(v => v.to_int())
  let counts : Map[Int32, Int32] = Map([])
  if scale {
    for id in ids {
      counts[id] = counts.get(id).unwrap_or(0) + 1
    }
  }
  @mt.tracked_output(
    gathered.data.copy(),
    gathered.shape.copy(),
    gathered.dtype,
    gathered.device,
    [gathered],
    grad => {
      let adjusted = grad.copy()
      for i, id in ids {
        if id == padding {
          for j in 0..<width {
            adjusted[i * width + j] = 0.0
          }
        } else if scale {
          let frequency = counts[id].to_double()
          for j in 0..<width {
            adjusted[i * width + j] /= frequency
          }
        }
      }
      @mt.acc_grad(gathered, adjusted)
    },
  )
}

///|
/// Keep the in-place update in the raw graph even when another module
/// prevents reconstruction of the PyTorch scope names.
fn Trace::mtorch_renorm(
  self : Trace,
  path : String,
  indices : TraceValue,
  weight : TraceValue,
  limit : Double,
  p : Double,
) -> TraceValue raise {
  fn literal(key : String, value : String) -> Unit {
    self.recorded.push({
      id: path + "/" + key,
      scope: "",
      op: "prim::Constant",
      inputs: [],
      dims: None,
      description: "{ value : " + value + "}",
    })
  }
  literal("format", "0")
  let contiguous = self.record(
    path + "/indices",
    "aten::contiguous",
    [indices],
    indices.data,
    "{}",
  )
  self.recorded.last().unwrap().inputs.push(path + "/format")
  let detached = self.record(
    path + "/detached",
    "aten::detach",
    [weight],
    weight.data,
    "{}",
  )
  literal("max_norm", onnx_float(limit, python=true))
  literal("norm_type", onnx_float(p, python=true))
  ignore(
    self.record(
      path + "/renorm",
      "aten::embedding_renorm_",
      [detached, contiguous],
      weight.data,
      "{}",
    ),
  )
  let args = self.recorded.last().unwrap().inputs
  args.push(path + "/max_norm")
  args.push(path + "/norm_type")
  contiguous
}
