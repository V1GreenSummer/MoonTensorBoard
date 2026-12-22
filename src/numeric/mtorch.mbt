///|
/// MTorch stores even integer and half-precision values in a Double buffer.
/// Snapshot logical values without touching the original gradient history.
/// BF16 is widened to float32, as in the PyTorch host adapter.
pub impl NumericSource for @mt.Tensor with fn to_numeric_array(self) {
  let shape = self.shape.copy()
  match self.dtype {
    F32 | BF16 => trace_numbers(self.data, shape, true)
    F16 => trace_half_array(self.data, shape)
    I64 => NumericArray::from_integers(self.data.map(x => x.to_int64()), shape~)
    I32 => {
      let out = Buffer()
      for x in self.data {
        out.write_int_le(x.to_int())
      }
      NumericArray::from_bytes(3, shape, out.to_bytes())
    }
    BOOL => {
      let out = Buffer()
      for x in self.data {
        out.write_byte(if x == 0 { 0 } else { 1 })
      }
      NumericArray::from_bytes(10, shape, out.to_bytes())
    }
  }
}

///|
/// Round the Float accumulator to binary16, ties to even. Arithmetic
/// overflow produces infinity. NaNs are quieted on conversion.
fn half_bits(value : Double) -> Int32 {
  let raw = Float::from_double(value).reinterpret_as_uint().reinterpret_as_int()
  let sign = (raw >> 16) & 0x8000
  let bits = raw & 0x7fffffff
  if bits > 0x7f800000 {
    return sign | 0x7e00
  }
  if bits >= 0x47800000 {
    return sign | 0x7c00
  }
  if bits < 0x33000000 {
    return sign
  }
  if bits < 0x38800000 {
    // Subnormal half values all have spacing 2^-24.
    let shift = 126 - (bits >> 23)
    let sig = 0x800000 | (bits & 0x7fffff)
    let retained = sig >> shift
    let bias = (1 << (shift - 1)) - 1 + (retained & 1)
    return sign | ((sig + bias) >> shift)
  }
  let rounded = bits + 4095 + ((bits >> 13) & 1)
  sign | ((rounded >> 13) - 0x1c000)
}

///|
fn trace_half(x : Double) -> Double {
  half_float(half_bits(x))
}

///|
fn trace_half_array(
  values : Array[Double],
  shape : Array[Int32],
) -> NumericArray raise LogError {
  let out = Buffer()
  for v in values {
    out.write_uint16_le(half_bits(v).to_uint16())
  }
  NumericArray::from_bytes(19, shape, out.to_bytes())
}

///|
pub fn trace_numbers(
  values : Array[Double],
  shape : Array[Int32],
  single : Bool,
) -> NumericArray raise LogError {
  if !single {
    return NumericArray::from_values(values, shape~)
  }
  let out = Buffer()
  for x in values {
    out.write_float_le(Float::from_double(x))
  }
  NumericArray::from_bytes(1, shape, out.to_bytes())
}

///|
fn norm_accumulate(old : Double, v : Double, p : Double) -> Double {
  if p == 0.0 {
    if v == 0.0 {
      old
    } else {
      old + 1.0
    }
  } else if v.is_nan() || old.is_nan() || p.is_nan() {
    0.0 / 0.0
  } else if !p.is_finite() {
    if p > 0.0 {
      old.max(v)
    } else {
      old.min(v)
    }
  } else if p == 2.0 {
    old + v * v
  } else if p == 1.0 {
    old + v
  } else {
    old + @math.pow(v, p)
  }
}

///|
fn norm_finish(sum : Double, p : Double) -> Double {
  if p == 2.0 {
    sum.sqrt()
  } else if p == 0.0 || p == 1.0 || !p.is_finite() {
    sum
  } else {
    @math.pow(sum, 1.0 / p)
  }
}

///|
/// Validate indices at their original width before converting to array offsets.
pub fn NumericArray::renorm_rows(
  self : NumericArray,
  ids : Array[Int32],
  limit : Double,
  p : Double,
) -> NumericArray raise LogError {
  if ids.is_empty() {
    return self
  }
  guard [1, 2, 19].contains(self.dtype) else {
    raise LogError::Invalid(
      "embedding renormalization requires floating weights",
    )
  }
  let width = self.shape[1]
  guard width > 0 || (p >= 0.0 && p.is_finite()) else {
    raise LogError::Invalid("empty embedding has no norm identity")
  }
  let ordered = ids.copy()
  ordered.sort()
  let stride = scalar_width(self.dtype) * width
  let out = Buffer()
  let mut pos = 0
  for i, row in ordered {
    if i > 0 && ordered[i - 1] == row {
      continue
    }
    let start = row * stride
    let vector = NumericArray::from_bytes(
      self.dtype,
      [width],
      self.data[start:start + stride].to_owned(),
    )
    let values = vector.values()
    let mut sum = if p < 0.0 && !p.is_finite() { 1.0 / 0.0 } else { 0.0 }
    for x in values {
      sum = norm_accumulate(sum, x.abs(), p)
      if self.dtype != 2 {
        sum = Float::from_double(sum).to_double()
      }
    }
    let norm = norm_finish(sum, p)
    let length = match self.dtype {
      1 => Float::from_double(norm).to_double()
      19 => trace_half(norm)
      _ => norm
    }
    if length > limit {
      let ratio = limit / (length + 1.0e-7)
      let factor = if self.dtype == 2 {
        ratio
      } else {
        Float::from_double(ratio).to_double()
      }
      out.write_bytesview(self.data[pos:start])
      for x in values {
        let value = x * factor
        match self.dtype {
          19 =>
            out.write_uint16_le(
              half_bits(Float::from_double(value).to_double()).to_uint16(),
            )
          1 => out.write_float_le(Float::from_double(value))
          _ => out.write_double_le(value)
        }
      }
      pos = start + stride
    }
  }
  if pos == 0 {
    return self
  }
  out.write_bytesview(self.data[pos:])
  NumericArray::from_bytes(self.dtype, self.shape, out.to_bytes())
}
