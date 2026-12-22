///|
/// Permute whole scalar elements. The final axis keeps little-endian bytes together.
pub fn NumericArray::layout(
  self : NumericArray,
  format : String,
  target : String,
) -> NumericArray raise LogError {
  self.check_shape()
  let axes = format.to_upper()
  let shape = self.shape.copy()
  shape.push(scalar_width(self.dtype))
  let data = reorder_pixels(
    self.data,
    shape~,
    dataformats=axes + "B",
    target=target + "B",
  )
  let dims = Array::makei(target.length(), i => {
    self.shape[axes.find(target[i:i + 1]).unwrap()]
  })
  { dtype: self.dtype, shape: dims, data, }
}

///|
/// Map an arbitrary five-axis video layout to contiguous NTCHW.
pub fn convert_to_ntchw(
  input : NumericArray,
  dataformats : String,
) -> NumericArray raise LogError {
  input.layout(dataformats, "NTCHW")
}

///|
/// Tile NCHW images into a CHW canvas without quantizing numeric samples.
pub fn make_grid(
  input : NumericArray,
  ncols~ : Int32 = 8,
) -> NumericArray raise LogError {
  input.check_shape()
  guard input.shape is [n, c, h, w] &&
    n > 0 &&
    h > 0 &&
    w > 0 &&
    (c == 1 || c == 3 || c == 4) &&
    ncols > 0 else {
    raise LogError::Invalid("expected NCHW images and positive columns")
  }
  let cols = n.min(ncols)
  let rows = (n - 1) / cols + 1
  let channels = if c == 1 { 3 } else { c }
  let stride = w * scalar_width(input.dtype)
  guard cols <= 2147483647 / rows / channels / h / stride else {
    raise LogError::Invalid("image grid too large")
  }
  let out = Buffer()
  let zero = Bytes::make(stride, 0)
  for channel in 0..<channels {
    for row in 0..<rows {
      for y in 0..<h {
        for col in 0..<cols {
          let index = row * cols + col
          if index < n {
            let start = ((index * c + channel % c) * h + y) * stride
            out.write_bytesview(input.data[start:start + stride])
          } else {
            out.write_bytesview(zero)
          }
        }
      }
    }
  }
  {
    dtype: input.dtype,
    shape: [channels, h * rows, w * cols],
    data: out.to_bytes(),
  }
}

///|
/// TensorBoardX image conversion, including grayscale expansion and NCHW batch tiling.
pub fn convert_to_hwc(
  input : NumericArray,
  dataformats : String,
) -> NumericArray raise LogError {
  let image = match input.shape.length() {
    4 =>
      return make_grid(input.layout(dataformats, "NCHW")).layout("CHW", "HWC")
    3 => input.layout(dataformats, "HWC")
    2 => input.layout(dataformats, "HW")
    _ => raise LogError::Invalid("expected image rank 2, 3 or 4")
  }
  if image.shape.length() == 3 && image.shape[2] != 1 {
    return image
  }
  guard image.data.length() <= 2147483647 / 3 else {
    raise LogError::Invalid("image too large")
  }
  let size = scalar_width(image.dtype)
  let data = Bytes::makei(image.data.length() * 3, i => {
    image.data[i / (3 * size) * size + i % size]
  })
  { dtype: image.dtype, shape: [image.shape[0], image.shape[1], 3], data, }
}

///|
/// Arrange an NTCHW batch into tiled THWC frames. NumPy pads with float64 zeros
/// after normalizing uint8 data in float32.
pub fn prepare_video(input : NumericArray) -> NumericArray raise LogError {
  input.check_shape()
  guard input.shape is [n, t, c, h, w] &&
    n > 0 &&
    n <= 1073741824 &&
    t > 0 &&
    c > 0 &&
    h > 0 &&
    w > 0 else {
    raise LogError::Invalid("expected nonempty NTCHW video")
  }
  let padded = n.next_power_of_two()
  let mut rows = 1
  while rows <= n / 4 / rows {
    rows *= 2
  }
  let cols = padded / rows
  let dtype = if n != padded {
    2
  } else if input.dtype == 4 {
    1
  } else {
    input.dtype
  }
  let size = scalar_width(dtype)
  guard padded <= 2147483647 / size / t / c / h / w else {
    raise LogError::Invalid("video grid too large")
  }
  let data = if input.dtype == 4 {
    let out = Buffer()
    for x in input.data {
      let v = Float::from_double(x.to_double() / 255.0)
      if dtype == 1 {
        out.write_float_le(v)
      } else {
        out.write_double_le(v.to_double())
      }
    }
    out.to_bytes()
  } else if input.dtype != dtype {
    let out = Buffer()
    for x in input.values() {
      out.write_double_le(x)
    }
    out.to_bytes()
  } else {
    input.data
  }
  let clip : NumericArray = { dtype, shape: input.shape, data, }
  let packed = clip.layout("NTCHW", "NTHWC")
  let stride = w * c * size
  let blank = Bytes::make(stride, 0)
  let out = Buffer()
  for frame in 0..<t {
    for row in 0..<rows {
      for y in 0..<h {
        for col in 0..<cols {
          let i = row * cols + col
          if i < n {
            let start = ((i * t + frame) * h + y) * stride
            out.write_bytesview(packed.data[start:start + stride])
          } else {
            out.write_bytesview(blank)
          }
        }
      }
    }
  }
  { dtype, shape: [t, h * rows, w * cols, c], data: out.to_bytes(), }
}
