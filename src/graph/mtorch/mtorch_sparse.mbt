///|
/// A dense block per occurrence in a sparse embedding gradient. Rows
/// are in input order, with duplicates preserved and padding omitted.
pub struct MTorchSparseGradient {
  shape : Array[Int32]
  rows : Array[Int32]
  data : Array[Double]
}

///|
/// COO row coordinates with shape [1, nnz].
pub fn MTorchSparseGradient::indices(
  self : MTorchSparseGradient,
) -> NumericArray raise LogError {
  NumericArray::from_integers(self.rows.map(id => id.to_int64()), shape=[
    1,
    self.rows.length(),
  ])
}

///|
/// Float32 vectors with shape [nnz, embedding_dim].
pub fn MTorchSparseGradient::values(
  self : MTorchSparseGradient,
) -> NumericArray raise LogError {
  trace_numbers(self.data, [self.rows.length(), self.shape[1]], true)
}

///|
/// MTorch has no sparse Tensor.grad storage. Attach a custom backward
/// to its gather so a table-sized scatter buffer is never allocated.
fn sparse_embedding(
  table : @mt.Tensor,
  indices : @mt.Tensor,
  width : Int32,
  padding : Int32,
  receive : (MTorchSparseGradient) -> Unit,
) -> @mt.Tensor raise {
  let gathered = @mtops.embedding_gather(table.detach(), indices)
  let ids = indices.data.map(v => v.to_int())
  let shape = table.shape.copy()
  @mt.tracked_output(
    gathered.data,
    gathered.shape,
    table.dtype,
    table.device,
    [table],
    grad => {
      let rows = []
      let data = []
      for i, id in ids {
        if id != padding {
          rows.push(id)
          for j in 0..<width {
            data.push(grad[i * width + j])
          }
        }
      }
      receive({ shape: shape.copy(), rows, data, })
    },
  )
}
