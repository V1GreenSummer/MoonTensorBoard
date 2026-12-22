///|
/// Quantize normalized pixels, clipping values outside the unit interval.
pub fn pixels_u8(values : Array[Double]) -> Bytes raise LogError {
  Bytes::makei(values.length(), i => {
    let x = values[i]
    guard x.is_finite() else { raise LogError::Invalid("non-finite pixel") }
    (x.max(0.0).min(1.0) * 255.0).to_int().to_byte()
  })
}

///|
/// Convert any permutation of HWC (or HW for grayscale) to interleaved pixels.
pub fn interleave(
  data : Bytes,
  width : Int32,
  height : Int32,
  channels : Int32,
  format : String,
  allow_la~ : Bool = false,
  video~ : Bool = false,
) -> Bytes raise LogError {
  let format = format.to_upper()
  if video {
    check_video_frame(width, height, channels)
  } else {
    check_image(width, height, channels, allow_la~)
  }
  guard width <= 1073741823 / height / channels &&
    data.length() == width * height * channels else {
    raise LogError::Invalid("invalid pixel count")
  }
  if format == "HWC" || (format == "HW" && channels == 1) {
    return data
  }
  let mut sx = 0
  let mut sy = 0
  let mut sc = 0
  let mut stride = 1
  for i = format.length() - 1; i >= 0; i = i - 1 {
    match format[i] {
      'W' if sx == 0 => {
        sx = stride
        stride *= width
      }
      'H' if sy == 0 => {
        sy = stride
        stride *= height
      }
      'C' if sc == 0 => {
        sc = stride
        stride *= channels
      }
      _ => raise LogError::Invalid("invalid pixel layout")
    }
  }
  guard sx > 0 && sy > 0 && (sc > 0 || channels == 1) else {
    raise LogError::Invalid("missing pixel axis")
  }
  Bytes::makei(data.length(), i => {
    data[i / channels / width * sy +
    i / channels % width * sx +
    i % channels * sc]
  })
}

///|
pub fn grid(
  images : Array[Bytes],
  width : Int32,
  height : Int32,
  channels : Int32,
  cols : Int32,
  rows : Int32,
) -> Bytes raise LogError {
  check_image(width, height, channels, allow_la=true)
  guard cols > 0 &&
    rows > 0 &&
    width <= 1073741823 / height / channels / cols / rows &&
    images.length() <= cols * rows else {
    raise LogError::Invalid("invalid grid dimensions")
  }
  let stride = width * channels
  for img in images {
    guard img.length() == height * stride else {
      raise LogError::Invalid("inconsistent image sizes")
    }
  }
  let result = Buffer()
  let padding = Bytes::make(stride, 0)
  for row = 0; row < rows; row = row + 1 {
    for y = 0; y < height; y = y + 1 {
      for col = 0; col < cols; col = col + 1 {
        let i = row * cols + col
        if i < images.length() {
          result.write_bytesview(images[i][y * stride:(y + 1) * stride])
        } else {
          result.write_bytesview(padding)
        }
      }
    }
  }
  result.to_bytes()
}

///|
/// Transpose flat byte tensors between permutations of the same named axes.
/// Shape is in the input axis order, e.g. [2,3,4,5] with NCHW.
pub fn reorder_pixels(
  pixels : Bytes,
  shape~ : Array[Int32],
  dataformats~ : String,
  target~ : String,
) -> Bytes raise LogError {
  let axes = dataformats.to_upper()
  let output = target.to_upper()
  guard shape.length() == axes.length() &&
    axes.length() == output.length() &&
    !shape.is_empty() else {
    raise LogError::Invalid("layout rank mismatch")
  }
  let mut size = 1
  let strides = Array::make(shape.length(), 0)
  let dims = Array::make(shape.length(), 0)
  for i = shape.length() - 1; i >= 0; i = i - 1 {
    let dim = shape[i]
    guard dim > 0 && size <= 2147483647 / dim else {
      raise LogError::Invalid("invalid tensor size")
    }
    let j = output.find(axes[i:i + 1]).unwrap_or(-1)
    guard j >= 0 && strides[j] == 0 else {
      raise LogError::Invalid("missing or repeated axis")
    }
    strides[j] = size
    dims[j] = dim
    size *= dim
  }
  guard pixels.length() == size else {
    raise LogError::Invalid("incorrect pixel buffer size")
  }
  if axes == output {
    return pixels
  }
  Bytes::makei(size, i => {
    let mut idx = 0
    let mut rest = i
    for j = dims.length() - 1; j >= 0; j = j - 1 {
      idx += rest % dims[j] * strides[j]
      rest = rest / dims[j]
    }
    pixels[idx]
  })
}

///|
/// Match NumPy's multiply, truncate and cast to uint8 for floating tensors.
/// Use pixels_u8 instead when out-of-range values should be clipped.
pub fn tensor_pixels(values : Array[Double]) -> Bytes raise LogError {
  Bytes::makei(values.length(), i => {
    let scaled = values[i] * 255.0
    guard scaled.is_finite() else {
      raise LogError::Invalid("non-finite pixel")
    }
    (scaled.trunc() % 256.0).to_int().to_byte()
  })
}

///|
pub fn image_tiles(
  data : Bytes,
  shape : Array[Int32],
  dataformats : String,
) -> (Array[Bytes], Int32, Int32, Int32) raise LogError {
  let axes = dataformats.to_upper()
  let target = match shape.length() {
    2 => "HW"
    3 => "HWC"
    4 => "NHWC"
    _ => raise LogError::Invalid("expected image rank 2, 3 or 4")
  }
  let packed = reorder_pixels(data, shape~, dataformats=axes, target~)
  let width = shape[axes.find("W").unwrap()]
  let height = shape[axes.find("H").unwrap()]
  let channels = if axes.find("C") is Some(i) { shape[i] } else { 1 }
  let n = if axes.find("N") is Some(i) { shape[i] } else { 1 }
  check_image(width, height, channels, allow_la=shape.length() == 3)
  let size = packed.length() / n
  guard channels != 1 || packed.length() <= 357913941 else {
    raise LogError::Invalid("image too large")
  }
  let batch = Array::makei(n, i => {
    if channels == 1 {
      Bytes::makei(size * 3, j => packed[i * size + j / 3])
    } else {
      packed[i * size:(i + 1) * size].to_owned()
    }
  })
  (batch, width, height, if channels == 1 { 3 } else { channels })
}
