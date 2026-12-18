///|
/// Separable Lanczos-3 on byte channels. Round at the end of each pass to
/// match Pillow's 22-bit fixed point kernels for RGB and premultiplied RGBA.
priv struct LanczosRow {
  start : Int32
  taps : Array[Int32]
}

///|
fn sinc_pi(x : Double) -> Double {
  if x == 0.0 {
    return 1.0
  }
  let t = x * 3.141592653589793
  @math.sin(t) / t
}

///|
fn lanczos_table(src : Int32, dst : Int32) -> Array[LanczosRow] {
  let scale = src.to_double() / dst.to_double()
  let filter = scale.max(1.0)
  let radius = 3.0 * filter
  Array::makei(dst, i => {
    let center = (i.to_double() + 0.5) * scale
    let start = (center - radius + 0.5).to_int().max(0)
    let end = (center + radius + 0.5).min(src.to_double()).to_int()
    let mut sum = 0.0
    let weights = Array::makei(end - start, j => {
      let x = ((j + start).to_double() + 0.5 - center) * (1.0 / filter)
      let w = if x >= -3.0 && x < 3.0 {
        sinc_pi(x) * sinc_pi(x / 3.0)
      } else {
        0.0
      }
      sum += w
      w
    })
    let taps = weights.map(w => {
      let v = w / sum * 4194304.0
      (v + (if v < 0.0 { -0.5 } else { 0.5 })).to_int()
    })
    { start, taps, }
  })
}

///|
fn filtered_pixel(
  data : Bytes,
  offset : Int32,
  stride : Int32,
  row : LanczosRow,
) -> Byte {
  let mut total = 2097152
  for k, weight in row.taps {
    total += weight * data[offset + (row.start + k) * stride].to_int()
  }
  (total >> 22).max(0).min(255).to_byte()
}

///|
pub fn scaled_png(
  pixels : Bytes,
  width : Int32,
  height : Int32,
  channels : Int32,
  rescale : Double,
) -> Bytes raise LogError {
  let w = width.to_double() * rescale
  let h = height.to_double() * rescale
  guard w >= 1.0 && h >= 1.0 && w <= 1073741823.0 && h <= 1073741823.0 else {
    raise LogError::Invalid("invalid rescale dimensions")
  }
  let dst_w = w.to_int()
  let dst_h = h.to_int()
  guard dst_w <= 1073741823 / channels / dst_h.max(height) else {
    raise LogError::Invalid("rescaled image too large")
  }
  if dst_w == width && dst_h == height {
    return encode_png(pixels, width~, height~, channels~)
  }
  let src = if channels == 2 || channels == 4 {
    Bytes::makei(pixels.length(), i => {
      if i % channels == channels - 1 {
        pixels[i]
      } else {
        ((
          pixels[i].to_int() *
          pixels[i / channels * channels + channels - 1].to_int() +
          127
        ) /
        255).to_byte()
      }
    })
  } else {
    pixels
  }
  fn horizontal(input : Bytes, lines : Int32) -> Bytes {
    if dst_w == width {
      return input
    }
    let stride = dst_w * channels
    let rows = lanczos_table(width, dst_w)
    Bytes::makei(stride * lines, i => {
      filtered_pixel(
        input,
        i / stride * width * channels + i % channels,
        channels,
        rows[i % stride / channels],
      )
    })
  }
  fn by_column(input : Bytes, cols : Int32) -> Bytes {
    if dst_h == height {
      return input
    }
    let stride = cols * channels
    let rows = lanczos_table(height, dst_h)
    Bytes::makei(stride * dst_h, i => {
      filtered_pixel(input, i % stride, stride, rows[i / stride])
    })
  }
  // The intermediate pass rounds to bytes. Tall downscales filter columns first.
  let resized = if height > dst_h && height - dst_h > 2 * (width - dst_w) {
    horizontal(by_column(src, width), dst_h)
  } else {
    by_column(horizontal(src, height), dst_w)
  }
  let data = if channels == 2 || channels == 4 {
    Bytes::makei(resized.length(), i => {
      let a = resized[i / channels * channels + channels - 1].to_int()
      if i % channels == channels - 1 || a == 0 || a == 255 {
        resized[i]
      } else {
        (resized[i].to_int() * 255 / a).min(255).to_byte()
      }
    })
  } else {
    resized
  }
  encode_png(data, width=dst_w, height=dst_h, channels~)
}
