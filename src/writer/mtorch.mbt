///|
/// Execute the actual MTorch layers in sequence, recording each result.
/// The returned tensor retains its MTorch autograd graph. Visible Dropout layers
/// run in evaluation mode by default. Supply concrete BatchNorm layers via
/// batch_norms to evaluate with their running statistics. Other layers retain
/// their current mode.
/// Supply concrete blocks in transformers to expand their attention and residual paths.
/// Supply nested Sequential and ModuleList objects in submodules and module_lists.
/// MTorch erases their concrete type when adding them to a parent.
pub async fn[T : MTorchContainer] SummaryWriter::add_mtorch_graph(
  self : SummaryWriter,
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
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> @mt.Tensor {
  self
  .graph_sink()
  .add_mtorch_graph(
    model,
    input,
    submodules~,
    transformers~,
    module_lists~,
    eval_dropout~,
    padding_idx?,
    max_norm?,
    norm_type~,
    scale_grad_by_freq~,
    sparse_grad?,
    flattens~,
    norms~,
    batch_norms~,
    step~,
    walltime~,
  )
}

///|
/// Execute one MTorch module as a root node. Set eval_dropout=false
/// to use the original Dropout layer in its current mode.
pub async fn SummaryWriter::add_mtorch_module(
  self : SummaryWriter,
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
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> @mt.Tensor {
  self
  .graph_sink()
  .add_mtorch_module(
    model,
    input,
    eval_dropout~,
    padding_idx?,
    max_norm?,
    norm_type~,
    scale_grad_by_freq~,
    sparse_grad?,
    flattens~,
    norms~,
    batch_norms~,
    step~,
    walltime~,
  )
}

///|
/// Project independent query, key and value tensors with the MTorch weights.
/// Masks broadcast to [B,H,T,S]. Boolean true keeps a position, floats add logits.
pub async fn SummaryWriter::add_mtorch_attention(
  self : SummaryWriter,
  model : @mtnn.MultiheadAttention,
  query : @mt.Tensor,
  key : @mt.Tensor,
  value : @mt.Tensor,
  attn_mask? : @mt.Tensor,
  is_causal~ : Bool = false,
  on_weights? : (@mt.Tensor) -> Unit,
  average_attn_weights~ : Bool = true,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> @mt.Tensor {
  self
  .graph_sink()
  .add_mtorch_attention(
    model,
    query,
    key,
    value,
    attn_mask?,
    is_causal~,
    on_weights?,
    average_attn_weights~,
    step~,
    walltime~,
  )
}

///|
/// Packed PyTorch projections in Q, K, V row order. Biases are optional
/// as a pair. The returned tensor remains connected to the supplied weights.
pub async fn SummaryWriter::add_mtorch_packed_attention(
  self : SummaryWriter,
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
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> @mt.Tensor {
  self
  .graph_sink()
  .add_mtorch_packed_attention(
    query,
    key,
    value,
    heads~,
    in_proj_weight~,
    out_proj_weight~,
    in_proj_bias?,
    out_proj_bias?,
    attn_mask?,
    is_causal~,
    on_weights?,
    average_attn_weights~,
    step~,
    walltime~,
  )
}

///|
/// Separate PyTorch Q/K/V weights support distinct key and value input widths.
/// Biases retain PyTorch's concatenated Q, K, V row order.
pub async fn SummaryWriter::add_mtorch_separate_attention(
  self : SummaryWriter,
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
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> @mt.Tensor {
  self
  .graph_sink()
  .add_mtorch_separate_attention(
    query,
    key,
    value,
    heads~,
    q_proj_weight~,
    k_proj_weight~,
    v_proj_weight~,
    out_proj_weight~,
    in_proj_bias?,
    out_proj_bias?,
    attn_mask?,
    is_causal~,
    on_weights?,
    average_attn_weights~,
    step~,
    walltime~,
  )
}

///|
/// Trace a single MTorch GRUCell, optionally continuing a previous step.
pub async fn SummaryWriter::add_mtorch_gru_cell(
  self : SummaryWriter,
  model : @mtnn.GRUCell,
  input : @mt.Tensor,
  state? : @mt.Tensor,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> @mt.Tensor {
  self.graph_sink().add_mtorch_gru_cell(model, input, state?, step~, walltime~)
}

///|
/// Trace a single MTorch LSTMCell and return both hidden and cell state.
pub async fn SummaryWriter::add_mtorch_lstm_cell(
  self : SummaryWriter,
  model : @mtnn.LSTMCell,
  input : @mt.Tensor,
  state? : (@mt.Tensor, @mt.Tensor),
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> (@mt.Tensor, @mt.Tensor) {
  self.graph_sink().add_mtorch_lstm_cell(model, input, state?, step~, walltime~)
}

///|
/// Export PyTorch's batch-first SelfAttention.m fast-path graph. Mask true
/// blocks a position, matching nn.MultiheadAttention rather than SDPA.
pub async fn SummaryWriter::add_mtorch_fused_self_attention(
  self : SummaryWriter,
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
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> (@mt.Tensor, @mt.Tensor?) {
  self
  .graph_sink()
  .add_mtorch_fused_self_attention(
    x,
    heads~,
    in_proj_weight~,
    in_proj_bias~,
    out_proj_weight~,
    out_proj_bias~,
    attn_mask?,
    key_padding_mask?,
    need_weights~,
    average_attn_weights~,
    step~,
    walltime~,
  )
}

///|
/// Export the pre-norm walkzzz/torch block. Keep the concrete type because
/// Module.name() omits the head count, which cannot be inferred from weights.
pub async fn SummaryWriter::add_mtorch_transformer(
  self : SummaryWriter,
  model : @mtnn.TransformerBlock,
  input : @mt.Tensor,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> @mt.Tensor {
  self.graph_sink().add_mtorch_transformer(model, input, step~, walltime~)
}

///|
/// Trace one forward pass. Return the results for normal training code.
/// Failed forwards emit neither a graph nor profiler data.
pub async fn SummaryWriter::add_model(
  self : SummaryWriter,
  forward : (Trace) -> Array[TraceValue] raise,
  tuple_output~ : Bool = false,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Array[NumericArray] {
  self.graph_sink().add_model(forward, tuple_output~, step~, walltime~)
}

///|
fn SummaryWriter::graph_sink(self : SummaryWriter) -> @mtorch.GraphSink {
  {
    tensorboardx: self.tensorboardx,
    prepare: () => self.prepare_summary(),
    publish: (data, meta, step, time) => {
      self.add_graph(data, run_metadata=meta, step~, walltime=time)
    },
  }
}
