///|
// Trailing dimensions were validated against the product shape above.
pub fn NumericArray::broadcast_values(
  self : NumericArray,
  shape : Array[Int32],
  count : Int32,
) -> Array[Double] raise LogError {
  let values = self.values()
  if self.shape == shape {
    return values
  }
  Array::makei(count, flat => {
    let mut offset = 0
    let mut stride = 1
    let mut remaining = flat
    for j = self.shape.length() - 1; j >= 0; j = j - 1 {
      let dim = shape[j + shape.length() - self.shape.length()]
      if self.shape[j] != 1 {
        offset += remaining % dim * stride
      }
      stride *= self.shape[j]
      remaining /= dim
    }
    values[offset]
  })
}

///|
// NumPy multiplies in the prediction dtype, then casts the index to
// int32. For wide integers the low 32 bits suffice even beyond 2^53.
pub fn NumericArray::pr_bucket(
  self : NumericArray,
  i : Int32,
  p : Double,
  scale : Int32,
) -> Double {
  match self.dtype {
    6 => ((p.to_int() * scale) << 24 >> 24).to_double()
    4 => ((p.to_int() * scale) & 255).to_double()
    5 => ((p.to_int() * scale) << 16 >> 16).to_double()
    17 => ((p.to_int() * scale) & 65535).to_double()
    3 | 9 | 22 | 23 => {
      let width = if self.dtype == 9 || self.dtype == 23 { 8 } else { 4 }
      (read32(self.data, i * width) * scale.reinterpret_as_uint())
      .reinterpret_as_int()
      .to_double()
    }
    _ => scaled_sample(p, scale, self.dtype).floor()
  }
}
