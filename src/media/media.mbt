///|
pub let ieee : FixedArray[UInt32] = @checksum.crc_table(0xedb88320U)

///|
fn png_chunk(out : Buffer, kind : Bytes, data : Bytes) -> Unit {
  out.write_int_be(data.length())
  let chunk = Buffer()
  chunk.write_bytesview(kind)
  chunk.write_bytesview(data)
  let body = chunk.to_bytes()
  out.write_bytesview(body)
  out.write_uint_be(@checksum.crc(body, ieee))
}

///|
fn zlib_encode(data : Bytes) -> Bytes {
  let z = Buffer()
  z.write_bytesview(b"\x78\x9c")
  z.write_bytesview(@deflate.encode(data))
  let mut a = 1U
  let mut b = 0U
  for x in data {
    a = (a + x.to_uint()) % 65521U
    b = (a + b) % 65521U
  }
  z.write_uint_be((b << 16) | a)
  z.to_bytes()
}

///|
/// Convert packed HWC 8-bit gray/gray-alpha/RGB/RGBA pixels to a PNG.
pub fn encode_png(
  pixels : Bytes,
  width~ : Int32,
  height~ : Int32,
  channels~ : Int32,
) -> Bytes raise LogError {
  check_image(width, height, channels, allow_la=true)
  guard width <= 1073741823 / channels / height &&
    pixels.length() == width * height * channels else {
    raise LogError::Invalid("invalid image size")
  }
  let out = Buffer()
  out.write_bytesview(b"\x89PNG\r\n\x1a\n")
  let header = Buffer()
  header.write_int_be(width)
  header.write_int_be(height)
  header.write_byte(8)
  header.write_byte(
    if channels == 1 {
      0
    } else if channels == 2 {
      4
    } else if channels == 3 {
      2
    } else {
      6
    },
  )
  header.write_bytesview(b"\x00\x00\x00")
  png_chunk(out, b"IHDR", header.to_bytes())
  let compressed = zlib_encode(png_rows(pixels, width * channels, channels))
  let size = (width * 4).max(65536)
  for i = 0; i < compressed.length(); {
    let end = i + size.min(compressed.length() - i)
    png_chunk(out, b"IDAT", compressed[i:end].to_owned())
    continue end
  }
  png_chunk(out, b"IEND", b"")
  out.to_bytes()
}

///|
pub let audio_clip_warning = "warning: audio amplitude out of range, auto clipped."

///|
/// libsndfile rounds to signed 32-bit PCM, then keeps the high 16 bits.
/// At a transition the upper 32-bit value is a multiple of 65536 (even),
/// so an exact halfway sample rounds up. Compare to the exact boundary
/// instead of adding a bias which could round the preceding float up too.
pub fn pcm16_sample(sample : Double, compat : Bool) -> UInt16 raise LogError {
  guard compat || sample.is_finite() else {
    raise LogError::Invalid("non-finite audio sample")
  }
  if sample.is_nan() || sample <= -1.0 {
    return 32768
  }
  if sample >= 1.0 {
    return 32767
  }
  let scaled = sample * 32768.0
  let lower = scaled.floor()
  let result = if compat && scaled >= lower + 1.0 - 1.0 / 131072.0 {
    (lower + 1.0).min(32767.0)
  } else {
    lower
  }
  result.to_int().to_uint16()
}

///|
/// NumPy abs preserves the signed minimum and max propagates NaNs.
pub fn audio_needs_clip(samples : Array[Double], dtype : Int32) -> Bool {
  let minimum = match dtype {
    3 => -2147483648.0
    5 => -32768.0
    6 => -128.0
    _ => 0.0
  }
  samples.any(x => x != minimum && x.abs() > 1.0) &&
  !samples.any(x => x.is_nan())
}

///|
// The writer drops mismatched label lists. Standalone summaries instead
// index the list once for each box, as in tensorboardX.summary.draw_boxes.
pub fn writer_box_labels(
  labels : Array[String]?,
  count : Int32,
  compat : Bool,
  warn : (String) -> Unit,
) -> Array[String]? {
  match labels {
    Some(names) if compat && names.length() != count => {
      warn("Number of labels do not equal to number of box, skip the labels.")
      None
    }
    _ => labels
  }
}

///|
pub fn paint_boxes(
  compat~ : Bool = true,
  rgb : Bytes,
  boxes : Array[Box],
  width~ : Int32,
  height~ : Int32,
  dataformats~ : String = if compat { "CHW" } else { "HWC" },
  thickness~ : Int32 = if compat { 2 } else { 1 },
  labels? : Array[String],
  channels~ : Int32 = 3,
  coords? : Array[Double],
  text_color~ : Bytes = if compat { b"\x00\x00\x00" } else { b"\xff\xff\xff" },
  color~ : Bytes = b"\xff\x00\x00",
) -> Bytes raise LogError {
  guard (compat || channels == 3) && color.length() == 3 else {
    raise LogError::Invalid("expected compatible pixels and an RGB color")
  }
  guard thickness > 0 else { raise LogError::Invalid("invalid line width") }
  let labels = match labels {
    Some(names) if compat && names.length() > boxes.length() =>
      Some(names[:boxes.length()].to_owned())
    _ => labels
  }
  if labels is Some(names) {
    guard names.length() == boxes.length() && text_color.length() == 3 else {
      raise LogError::Invalid("expected one label per box and RGB text color")
    }
  }
  let dst = interleave(rgb, width, height, channels, dataformats, allow_la=true).to_fixedarray()
  // Pillow converts the named Red to luminance 76 for L and LA masks.
  let color = if channels <= 2 { b"\x4c\x00\x00" } else { color }
  fn paint(x : Int32, y : Int32) -> Unit {
    box_pixel(dst, width, channels, x, y, color)
  }
  for i, b in boxes {
    if compat {
      guard thickness <= width.max(height).max(2) else {
        raise LogError::Invalid("invalid line width")
      }
      let x0 = b.left.min(b.right).max(0)
      let x1 = b.left.max(b.right).min(width - 1)
      let y0 = b.top.min(b.bottom).max(0)
      let y1 = b.top.max(b.bottom).min(height - 1)
      let dx = if b.bottom >= b.top { 1 } else { -1 }
      let dy = if b.right >= b.left { 1 } else { -1 }
      if b.left == b.right && b.top == b.bottom && x0 <= x1 && y0 <= y1 {
        paint(x0, y0)
      }
      for d in 0..<thickness {
        if b.left != b.right {
          let upper = b.top - d * dy
          let lower = b.bottom + d * dy
          for x = x0; x <= x1; x = x + 1 {
            if upper >= 0 && upper < height {
              paint(x, upper)
            }
            if lower >= 0 && lower < height {
              paint(x, lower)
            }
          }
        }
        if b.top != b.bottom {
          let left = b.left + d * dx
          let right = b.right - d * dx
          for y = y0; y <= y1; y = y + 1 {
            if left >= 0 && left < width {
              paint(left, y)
            }
            if right >= 0 && right < width {
              paint(right, y)
            }
          }
        }
      }
      if labels is Some(names) {
        let (x, y) = match coords {
          Some(raw) => (raw[i * 4], raw[i * 4 + 3])
          None => (b.left.to_double(), b.bottom.to_double())
        }
        draw_box_label(
          dst,
          width,
          height,
          channels,
          x,
          y,
          names[i],
          color,
          text_color,
        )
      }
      continue
    }
    guard b.left >= 0 &&
      b.top >= 0 &&
      b.right >= b.left &&
      b.right < width &&
      b.bottom >= b.top &&
      b.bottom < height else {
      raise LogError::Invalid("box outside image")
    }
    for inset = 0
        inset < thickness &&
       inset <= (b.right - b.left) / 2 &&
       inset <= (b.bottom - b.top) / 2
        inset = inset + 1 {
      let b : Box = {
        left: b.left + inset,
        top: b.top + inset,
        right: b.right - inset,
        bottom: b.bottom - inset,
      }
      for x = b.left; x <= b.right; x = x + 1 {
        paint(x, b.top)
        paint(x, b.bottom)
      }
      for y = b.top; y <= b.bottom; y = y + 1 {
        paint(b.left, y)
        paint(b.right, y)
      }
    }
  }
  if !compat && labels is Some(names) {
    for i, b in boxes {
      if b.left < 0 || b.top < 0 || b.left >= width || b.top >= height {
        continue
      }
      let y = if b.top >= 9 { b.top - 9 } else { b.top }
      draw_label(dst, width, height, b.left, y, names[i], color, text_color)
    }
  }
  Bytes::from_array(dst[:])
}

///|
fn png_residual(
  kind : Int32,
  pixels : Bytes,
  i : Int32,
  x : Int32,
  stride : Int32,
  channels : Int32,
) -> Byte {
  let value = pixels[i].to_int()
  if kind == 0 {
    return pixels[i]
  }
  let left = if x >= channels { pixels[i - channels].to_int() } else { 0 }
  if kind == 1 {
    return (value - left).to_byte()
  }
  let up = if i >= stride { pixels[i - stride].to_int() } else { 0 }
  if kind == 2 {
    return (value - up).to_byte()
  }
  let diag = if i >= stride && x >= channels {
    pixels[i - stride - channels].to_int()
  } else {
    0
  }
  let a = (up - diag).abs()
  let b = (left - diag).abs()
  let c = (up + left - 2 * diag).abs()
  let pred = if a <= b && a <= c { left } else if b <= c { up } else { diag }
  (value - pred).to_byte()
}

///|
/// Pillow's default encoder breaks score ties in None, Up, Sub, Paeth order.
fn png_rows(pixels : Bytes, stride : Int32, channels : Int32) -> Bytes {
  let out = Buffer()
  for start = 0; start < pixels.length(); start = start + stride {
    let mut best = stride.to_int64() * 128L + 1L
    let mut kind = 0
    for filter in [0, 2, 1, 4] {
      let mut score = 0L
      for x = 0; x < stride && score < best; x = x + 1 {
        let d = png_residual(filter, pixels, start + x, x, stride, channels).to_int()
        score += d.min(256 - d).to_int64()
      }
      if score < best {
        best = score
        kind = filter
      }
      if best == 0L {
        break
      }
    }
    out.write_byte(kind.to_byte())
    for x = 0; x < stride; x = x + 1 {
      out.write_byte(png_residual(kind, pixels, start + x, x, stride, channels))
    }
  }
  out.to_bytes()
}
