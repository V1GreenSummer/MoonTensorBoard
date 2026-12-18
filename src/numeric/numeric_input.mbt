///|
/// Construct a C-order numeric tensor from little-endian TensorFlow data.
/// The shape array is copied so the caller can reuse its input buffer.
pub fn NumericArray::from_bytes(
  dtype : Int32,
  shape : Array[Int32],
  data : Bytes,
) -> NumericArray raise LogError {
  let width = scalar_width(dtype)
  guard data.length() % width == 0 else {
    raise LogError::Invalid("unaligned numeric data")
  }
  let a : NumericArray = { dtype, shape: shape.copy(), data, }
  a.check_shape()
  a
}

///|
pub fn NumericArray::check_shape(self : NumericArray) -> Unit raise LogError {
  let width = scalar_width(self.dtype)
  let mut size = 1
  for dim in self.shape {
    guard dim >= 0 && (dim == 0 || size <= 2147483647 / dim) else {
      raise LogError::Invalid("invalid array shape")
    }
    size *= dim
  }
  guard self.data.length() % width == 0 && self.data.length() / width == size else {
    raise LogError::Invalid("array shape does not match content")
  }
}

///|
pub fn NumericArray::from_values(
  values : Array[Double],
  shape? : Array[Int32],
) -> NumericArray raise LogError {
  let b = Buffer()
  for x in values {
    b.write_double_le(x)
  }
  NumericArray::from_bytes(2, shape.unwrap_or([values.length()]), b.to_bytes())
}

///|
pub fn NumericArray::from_integers(
  values : Array[Int64],
  shape? : Array[Int32],
) -> NumericArray raise LogError {
  let b = Buffer()
  for x in values {
    b.write_int64_le(x)
  }
  NumericArray::from_bytes(9, shape.unwrap_or([values.length()]), b.to_bytes())
}

///|
/// NumPy squeeze accepts a zero-dimensional tensor or any all-singleton shape.
pub fn NumericArray::scalar(self : NumericArray) -> Double raise LogError {
  self.check_shape()
  guard self.shape.all(d => d == 1) else {
    raise LogError::Invalid("scalar requires exactly one value")
  }
  self.values()[0]
}

///|
// NumPy converts the integer operand to the array dtype before the
// multiplication. Both operands and the result can round independently.
pub fn scaled_sample(value : Double, scale : Int32, dtype : Int32) -> Double {
  let factor = scale.to_double()
  match dtype {
    1 => (Float::from_double(value) * Float::from_double(factor)).to_double()
    19 => {
      let multiplier = if scale <= 2048 {
        factor
      } else {
        round_half_product(factor)
      }
      round_half_product(value * multiplier)
    }
    _ => value * factor
  }
}

///|
// A product of two finite binary16 operands fits exactly in binary32.
// The multiplier is integral, so subnormal products are multiples of 2^-24.
fn round_half_product(x : Double) -> Double {
  if !x.is_finite() {
    return x
  }
  let bits = Float::from_double(x.abs())
    .reinterpret_as_uint()
    .reinterpret_as_int()
  if bits < 0x38800000 {
    return x
  }
  let rounded = (bits + 4095 + ((bits >> 13) & 1)) & -8192
  let magnitude = if rounded >= 0x47800000 {
    1.0 / 0.0
  } else {
    Float::reinterpret_from_uint(rounded.reinterpret_as_uint()).to_double()
  }
  if x < 0.0 {
    -magnitude
  } else {
    magnitude
  }
}

///|
pub fn NumericArray::pixels(self : NumericArray) -> Bytes raise LogError {
  self.scaled_pixels(self.dtype)
}

///|
pub fn NumericArray::scaled_pixels(
  self : NumericArray,
  dtype : Int32,
) -> Bytes raise LogError {
  self.check_shape()
  if dtype == 4 {
    return if self.dtype == 4 {
      self.data
    } else {
      Bytes::makei(self.data.length(), i => {
        if self.data[i] == 0 {
          0
        } else {
          1
        }
      })
    }
  }
  let xs = self.values()
  Bytes::makei(xs.length(), i => {
    let scaled = scaled_sample(xs[i], 255, dtype)
    if scaled.is_finite() {
      (scaled.trunc() % 256.0).to_int().to_byte()
    } else {
      0
    }
  })
}

///|
pub fn NumericArray::matrix(
  self : NumericArray,
) -> Array[Array[Double]] raise LogError {
  self.check_shape()
  guard self.shape is [n, d] else {
    raise LogError::Invalid("expected two-dimensional array")
  }
  guard d > 0 else { raise LogError::Invalid("empty matrix row") }
  let xs = self.values()
  Array::makei(n, i => xs[i * d:(i + 1) * d].to_owned())
}

///|
/// Convert NCHW numeric label images to interleaved square sprite tiles.
pub fn NumericArray::sprite(self : NumericArray) -> Sprite raise LogError {
  self.check_shape()
  guard self.shape is [n, c, h, w] &&
    h == w &&
    n > 0 &&
    w > 0 &&
    (c == 1 || c == 3) else {
    raise LogError::Invalid("expected square NCHW label images")
  }
  // Projector promotes every label image to double before scaling and clipping.
  let samples = self.values()
  let pixels = reorder_pixels(
    Bytes::makei(samples.length(), i => {
      let x = samples[i]
      if x.is_nan() || x <= 0.0 {
        0
      } else if x >= 1.0 {
        255
      } else {
        (x * 255.0).to_int().to_byte()
      }
    }),
    shape=self.shape,
    dataformats="NCHW",
    target="NHWC",
  )
  let tile = c * w * h
  {
    images: Array::makei(n, i => pixels[i * tile:(i + 1) * tile].to_owned()),
    size: w,
    channels: c,
  }
}

///|
// np.stack promotes the whole list before multiplying by 255.0.
// Integer-only batches other than uint8 use float64 for multiplication.
pub fn image_scale_dtype(images : Array[NumericArray]) -> Int32 {
  let mut has_byte = false
  let mut has_signed_byte = false
  let mut has_short = false
  let mut has_half = false
  let mut has_float = false
  for image in images {
    match image.dtype {
      4 => has_byte = true
      6 => has_signed_byte = true
      5 | 17 => has_short = true
      19 => has_half = true
      1 => has_float = true
      10 => ()
      _ => return 2
    }
  }
  if has_float || (has_half && has_short) {
    1
  } else if has_half {
    19
  } else if has_byte && !has_signed_byte && !has_short {
    4
  } else {
    2
  }
}

///|
pub fn box_coordinates(
  boxes : NumericArray,
  compat~ : Bool = true,
) -> (Array[Box], Array[Double]) raise LogError {
  boxes.check_shape()
  if compat && boxes.shape.get(0) == Some(0) {
    return ([], [])
  }
  guard boxes.shape is [count, columns] &&
    (columns == 4 || (compat && columns > 4)) else {
    raise LogError::Invalid("expected four box coordinates per row")
  }
  let data = boxes.values()
  let coords = if columns == 4 {
    data
  } else {
    // Like draw_boxes, ignore scores and class IDs following the coordinates.
    Array::makei(count * 4, i => data[i / 4 * columns + i % 4])
  }
  guard coords.all(v => v.is_finite() && v >= -2147483648.0 && v <= 2147483647.0) else {
    raise LogError::Invalid("invalid box coordinate")
  }
  let rects : Array[Box] = Array::makei(count, i => {
    left: coords[i * 4].to_int(),
    top: coords[i * 4 + 1].to_int(),
    right: coords[i * 4 + 2].to_int(),
    bottom: coords[i * 4 + 3].to_int(),
  })
  (rects, coords)
}
