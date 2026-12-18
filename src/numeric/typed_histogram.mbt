///|
/// The standalone tensorboardX make_histogram retains the input dtype.
/// Summary.histogram and add_histogram cast to float64 before calling it.
pub fn NumericArray::make_histogram(
  self : NumericArray,
  bins? : Int32,
  edges? : Array[Double],
  edge_tensor? : NumericArray,
  estimator? : String,
  max_bins? : Int32,
) -> Histogram raise LogError {
  self.check_shape()
  let values = self.values()
  let (edges, integer_edges) = match edge_tensor {
    None => (edges, None)
    Some(t) => {
      guard edges is None else {
        raise LogError::Invalid("duplicate histogram edges")
      }
      let exact = t.dtype == self.dtype && (t.dtype == 9 || t.dtype == 23)
      (Some(t.histogram_edges()), if exact { Some(t.data) } else { None })
    }
  }
  let hist = histogram_impl(
    integer_edges?,
    values,
    bins?,
    edges?,
    estimator?,
    max_bins?,
    compat=true,
    dtype=self.dtype,
    raw=self.data,
  )
  match self.dtype {
    2 => hist
    1 | 19 => {
      let sum = pairwise_sum(values.length(), true, i => values[i])
      if self.dtype == 1 {
        return {
          ..hist,
          sum,
          sum_squares: hist_dot_block(values, 0, values.length(), true),
        }
      }
      let mut dot = 0.0F
      for x in values {
        let f = Float::from_double(x)
        dot += f * f
      }
      {
        ..hist,
        sum: hist_round(sum, self.dtype),
        sum_squares: hist_round(dot.to_double(), self.dtype),
      }
    }
    10 => { ..hist, sum_squares: if hist.sum > 0.0 { 1.0 } else { 0.0 }, }
    dtype => {
      // NumPy promotes sum to a machine word. Dot remains in the original
      // width, so preserve low bits even for integers not representable in f64.
      let width = scalar_width(dtype)
      let signed = dtype == 3 || dtype == 5 || dtype == 6 || dtype == 9
      let mut total = 0UL
      let mut dot = 0UL
      for i, x in values {
        let bits = if width == 8 {
          read64(self.data, i * 8)
        } else {
          x.to_int64().reinterpret_as_uint64()
        }
        total += bits
        dot += bits * bits
      }
      let shift = 64 - width * 8
      let sum = if signed {
        total.reinterpret_as_int64().to_double()
      } else {
        total.to_double()
      }
      let squares = if signed {
        ((dot << shift).reinterpret_as_int64() >> shift).to_double()
      } else {
        (dot << shift >> shift).to_double()
      }
      { ..hist, sum, sum_squares: squares, }
    }
  }
}

///|
fn hist_round(x : Double, dtype : Int32) -> Double {
  match dtype {
    1 => Float::from_double(x).to_double()
    19 =>
      if x.abs() < 0.00006103515625 {
        let v = x.abs() * 16777216.0
        let n = v.to_int()
        let f = v - n.to_double()
        let rounded = if f > 0.5 || (f == 0.5 && n % 2 == 1) {
          n + 1
        } else {
          n
        }
        rounded.to_double() / (if x < 0.0 { -16777216.0 } else { 16777216.0 })
      } else {
        round_half_product(x)
      }
    _ => x
  }
}

///|
/// NumPy checks monotonicity in the edge vector's original dtype.
pub fn NumericArray::histogram_edges(
  self : NumericArray,
) -> Array[Double] raise LogError {
  self.check_shape()
  guard self.shape is [n] && n >= 2 else {
    raise LogError::Invalid("expected histogram edge vector")
  }
  if self.dtype == 9 || self.dtype == 23 {
    for i in 1..<n {
      guard hist_integer_key(self.data, i - 1, self.dtype) <=
        hist_integer_key(self.data, i, self.dtype) else {
        raise LogError::Invalid("edges must be nondecreasing")
      }
    }
  }
  self.values()
}
