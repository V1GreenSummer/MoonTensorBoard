///|
/// GIF LZW uses 9 to 12 bits per code. The decoder inserts the previous
/// phrase after reading the next code, one step behind the encoder.
fn gif_indices(indices : Bytes) -> Bytes {
  let out = Buffer()
  let mut bits = 0
  let mut used = 0
  let mut width = 9
  fn put(code : Int32) -> Unit {
    bits = bits | (code << used)
    used += width
    while used >= 8 {
      out.write_byte((bits & 255).to_byte())
      bits = bits >> 8
      used -= 8
    }
  }
  let dictionary : Map[Int32, Int32] = Map([])
  let mut next = 258
  let mut prefix = -1
  put(256)
  for index in indices {
    let color = index.to_int()
    if prefix < 0 {
      prefix = color
      continue
    }
    let pair = (prefix << 8) | color
    if dictionary.get(pair) is Some(code) {
      prefix = code
      continue
    }
    put(prefix)
    if next == 1 << width && width < 12 {
      width += 1
    }
    if next < 4096 {
      dictionary[pair] = next
      next += 1
    } else {
      put(256)
      width = 9
      dictionary.clear()
      next = 258
    }
    prefix = color
  }
  if prefix >= 0 {
    put(prefix)
  }
  if next == 1 << width && width < 12 {
    width += 1
  }
  put(257)
  if used > 0 {
    out.write_byte(bits.to_byte())
  }
  out.to_bytes()
}

///|
fn rgb_key(rgb : Bytes, i : Int32) -> Int32 {
  (rgb[i].to_int() << 16) | (rgb[i + 1].to_int() << 8) | rgb[i + 2].to_int()
}

///|
/// Preserve exact colors up to 256 distinct values, including full grayscale.
fn exact_palette(frames : Array[Bytes]) -> Map[Int32, Int32]? {
  let colors : Map[Int32, Int32] = Map([])
  for rgb in frames {
    for i = 0; i < rgb.length(); i = i + 3 {
      let key = rgb_key(rgb, i)
      if !colors.contains(key) {
        if colors.length() == 256 {
          return None
        }
        colors[key] = colors.length()
      }
    }
  }
  Some(colors)
}

///|
fn write_palette(out : Buffer, colors : Array[Int32]) -> Unit {
  for color in colors {
    out.write_byte((color >> 16).to_byte())
    out.write_byte((color >> 8).to_byte())
    out.write_byte(color.to_byte())
  }
  out.write_bytesview(
    Bytes::make(((1 << palette_bits(colors)) - colors.length()) * 3, 0),
  )
}

///|
fn GifFrame::same_pixels(self : GifFrame, other : GifFrame) -> Bool {
  if self.colors == other.colors {
    return self.indices == other.indices
  }
  for i, x in self.indices {
    if self.colors[x.to_int()] != other.colors[other.indices[i].to_int()] {
      return false
    }
  }
  true
}

///|
// MoviePy 2.2.1 uses int(duration * fps) and selects the last image
// starting at or before t. Python 3.13 sums equal intervals with a
// compensation term. NumPy 2 computes the epsilon shift in binary32.
fn moviepy_samples(
  frames : Array[Bytes],
  rate : Double,
) -> Array[Bytes] raise LogError {
  let count = (1.0 / rate * frames.length().to_double() * rate).to_int()
  guard count > 0 else { raise LogError::Invalid("empty sampled video") }
  let mut source = 0
  Array::makei(count, i => {
    let t = i.to_double() / rate
    while source + 1 < frames.length() {
      let start = Float::from_double((source + 1).to_double() / rate) -
        1.1920928955078125e-7F
      if start.to_double() > t {
        break
      }
      source += 1
    }
    frames[source]
  })
}

///|
fn palette_bits(colors : Array[Int32]) -> Int32 {
  let mut bits = 2
  while 1 << bits < colors.length() {
    bits += 1
  }
  bits
}

///|
priv struct GifRegion {
  x : Int32
  y : Int32
  width : Int32
  height : Int32
  data : Bytes
}

///|
// With no disposal the decoder retains unchanged
// pixels. Compare decoded RGB even when the two palettes differ.
fn GifFrame::region(
  self : GifFrame,
  prev : GifFrame?,
  width : Int32,
  height : Int32,
) -> GifRegion {
  let full : GifRegion = { x: 0, y: 0, width, height, data: self.indices, }
  guard prev is Some(old) else { return full }
  let mut left = width
  let mut right = -1
  let mut top = height
  let mut bottom = -1
  for i, idx in self.indices {
    if self.colors[idx.to_int()] != old.colors[old.indices[i].to_int()] {
      let x = i % width
      let y = i / width
      left = left.min(x)
      right = right.max(x)
      top = top.min(y)
      bottom = y
    }
  }
  if right < left ||
    (left == 0 && top == 0 && right == width - 1 && bottom == height - 1) {
    return full
  }
  let data = Buffer()
  for row = top; row <= bottom; row = row + 1 {
    let start = row * width
    data.write_bytesview(self.indices[start + left:start + right + 1])
  }
  {
    x: left,
    y: top,
    width: right - left + 1,
    height: bottom - top + 1,
    data: data.to_bytes(),
  }
}

///|
/// MoviePy slices the first three planes. Pillow converts two-plane
/// luminance/alpha frames to luminance before creating the GIF palette.
pub fn video_rgb(data : Bytes, channels : Int32) -> Bytes {
  if channels == 3 {
    return data
  }
  Bytes::makei(data.length() / channels * 3, i => {
    data[i / 3 * channels + (if channels <= 2 { 0 } else { i % 3 })]
  })
}

///|
pub fn gif_bytes(
  frames : Array[Bytes],
  width : Int32,
  height : Int32,
  source_channels : Int32,
  rate : Double,
  compat : Bool,
) -> Bytes raise LogError {
  if compat {
    check_video_frame(width, height, source_channels)
  } else {
    check_image(width, height, source_channels)
  }
  guard width > 0 &&
    width <= 65535 &&
    height > 0 &&
    height <= 65535 &&
    rate > 0.0 &&
    (if compat {
      1000.0 / rate / 10.0 < 65536.0
    } else {
      rate >= 100.0 / 65535.0
    }) &&
    rate.is_finite() &&
    (compat || rate <= 100.0) &&
    !frames.is_empty() &&
    width <= 536870911 / height / frames.length() else {
    raise LogError::Invalid("invalid GIF dimensions or fps")
  }
  let out = Buffer()
  out.write_bytesview(b"GIF89a")
  fn size() -> Unit {
    out.write_uint16_le(width.to_uint16())
    out.write_uint16_le(height.to_uint16())
  }
  size()
  for frame in frames {
    guard frame.length() == width * height * 3 else {
      raise LogError::Invalid("expected RGB frame")
    }
  }
  let frames = if compat { moviepy_samples(frames, rate) } else { frames }
  let palette = if compat { None } else { exact_palette(frames) }
  fn prepare(rgb : Bytes) -> GifFrame {
    if compat && source_channels == 2 {
      let luminance = Bytes::makei(rgb.length() / 3, i => rgb[3 * i])
      let gray : GifFrame = {
        colors: Array::makei(256, i => i * 0x010101),
        indices: luminance,
      }
      return gray.compact(force=true)
    }
    if compat {
      return adaptive_frame(rgb).compact()
    }
    let table = if palette is Some(_) { palette } else { exact_palette([rgb]) }
    guard table is Some(keys) else { return adaptive_frame(rgb) }
    let colors = Array::make(keys.length(), 0)
    for key, index in keys {
      colors[index] = key
    }
    let indices = Bytes::makei(rgb.length() / 3, i => {
      keys[rgb_key(rgb, i * 3)].to_byte()
    })
    { colors, indices, }
  }
  let mut current = prepare(frames[0])
  out.write_byte(
    ((if compat { 0x80 } else { 0xf0 }) | (palette_bits(current.colors) - 1)).to_byte(),
  )
  out.write_bytesview(b"\x00\x00")
  let mut previous = None
  write_palette(out, current.colors)
  out.write_bytesview(b"\x21\xff\x0bNETSCAPE2.0\x03\x01\x00\x00\x00")
  let mut index = 0
  let duration = 1000.0 / rate
  while index < frames.length() {
    let mut next = index + 1
    let mut elapsed = duration
    let mut pending = None
    // Compare decoded colors as Pillow coalesces after quantization.
    while next < frames.length() {
      let same = frames[index] == frames[next]
      let candidate = if same { current } else { prepare(frames[next]) }
      if !compat || (!same && !current.same_pixels(candidate)) {
        pending = Some(candidate)
        break
      }
      elapsed += duration
      guard elapsed / 10.0 < 65536.0 else {
        raise LogError::Invalid("coalesced GIF duration exceeds 16 bits")
      }
      next += 1
    }
    let delay = if compat { elapsed / 10.0 } else { 100.0 / rate + 0.5 }
    let transparent = compat && index > 0 && current.colors.length() < 256
    if transparent || delay.to_int() > 0 || !compat {
      out.write_bytesview(b"\x21\xf9\x04")
      out.write_byte(if transparent { 1 } else { 0 })
      out.write_uint16_le(delay.to_int().to_uint16())
      out.write_byte(
        if transparent {
          current.colors.length().to_byte()
        } else {
          0
        },
      )
      out.write_byte(0)
    }
    out.write_byte(0x2c)
    let region = current.region(previous, width, height)
    out.write_uint16_le(region.x.to_uint16())
    out.write_uint16_le(region.y.to_uint16())
    out.write_uint16_le(region.width.to_uint16())
    out.write_uint16_le(region.height.to_uint16())
    // Pillow uses the single-image encoder after coalescing identical frames.
    let interlace = compat &&
      index == 0 &&
      next == frames.length() &&
      width >= 16 &&
      height >= 16
    if interlace {
      out.write_byte(0x40)
    } else if index > 0 && palette is None {
      out.write_byte((0x80 | (palette_bits(current.colors) - 1)).to_byte())
      write_palette(out, current.colors)
    } else {
      out.write_byte(0)
    }
    out.write_byte(8)
    let pixels = if transparent && previous is Some(old) {
      Bytes::makei(region.data.length(), i => {
        let j = (region.y + i / region.width) * width +
          region.x +
          i % region.width
        let idx = region.data[i]
        if current.colors[idx.to_int()] == old.colors[old.indices[j].to_int()] {
          current.colors.length().to_byte()
        } else {
          idx
        }
      })
    } else {
      region.data
    }
    let data = if interlace {
      let rows = Buffer()
      for (first, step) in [(0, 8), (4, 8), (2, 4), (1, 2)] {
        for y = first; y < height; y = y + step {
          rows.write_bytesview(pixels[y * width:(y + 1) * width])
        }
      }
      gif_indices(rows.to_bytes())
    } else {
      gif_indices(pixels)
    }
    previous = Some(current)
    if pending is Some(frame) {
      current = frame
    }
    index = next
    for i = 0; i < data.length(); i = i + 255 {
      let n = (data.length() - i).min(255)
      out.write_byte(n.to_byte())
      out.write_bytesview(data[i:i + n])
    }
    out.write_byte(0)
  }
  out.write_byte(0x3b)
  out.to_bytes()
}
