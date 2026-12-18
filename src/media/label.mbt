///|
// Pillow's default font uses integer advances. Bearings can extend one
// pixel left of the origin or beyond the final advance.
pub fn label_size(text : String) -> (Int32, Int32) {
  let mut left = 0
  let mut right = 0
  let mut top = 10
  let mut bottom = 10
  let mut pen = 0
  for c in text {
    let glyph = @textdata.glyph(c)
    let x = pen + glyph[1].to_int() - 128
    let y = glyph[2].to_int()
    left = left.min(x)
    top = top.min(y)
    bottom = bottom.max(y + glyph[4].to_int())
    pen += glyph[0].to_int()
    right = right.max(x + glyph[3].to_int()).max(pen)
  }
  (right - left, bottom - top)
}

///|
pub fn draw_box_label(
  dst : FixedArray[Byte],
  width : Int32,
  height : Int32,
  channels : Int32,
  left : Double,
  bottom : Double,
  text : String,
  bg : Bytes,
  ink : Bytes,
) -> Unit raise LogError {
  if text.is_empty() ||
    left >= width.to_double() ||
    bottom < -14.0 * text.length().to_double() ||
    bottom > height.to_double() + 16.0 {
    return
  }
  guard text.length() <= 100000000 else {
    raise LogError::Invalid("label too long")
  }
  let (w, h) = label_size(text)
  let margin = (h + 19) / 20
  let x0 = left.to_int().max(0)
  let x1 = (left + w.to_double()).to_int().min(width - 1)
  let y0 = (bottom - (h + margin * 2).to_double()).to_int().max(0)
  let y1 = bottom.to_int().min(height - 1)
  for y = y0; y <= y1; y = y + 1 {
    for x = x0; x <= x1; x = x + 1 {
      box_pixel(dst, width, channels, x, y, bg)
    }
  }
  // FreeType uses 26.6 fixed point with the vertical axis pointing up.
  let mut baseline = bottom - (h + margin).to_double()
  let origin = label_origin(left + margin.to_double(), false)
  let start = (origin - 1).max(0)
  let end = (origin + w + 1).min(width)
  if end <= start {
    return
  }
  let stride = end - start
  for line in text.split("\n") {
    let base = label_origin(baseline, true)
    let mask_y = baseline.to_int()
    baseline += 14.0
    if base + 14 <= 0 {
      continue
    }
    if base >= height {
      break
    }
    let mut clip_y = 0
    if mask_y > base {
      let mut top = 10
      for c in line {
        top = top.min(@textdata.glyph(c)[2].to_int())
      }
      clip_y = top + mask_y - base
    }
    // Merge overlapping glyphs in the mask before compositing the ink.
    let rows = (height - base).min(14)
    guard stride <= 2147483647 / rows else {
      raise LogError::Invalid("label too wide")
    }
    let mask = FixedArray::make(stride * rows, b'\x00')
    let mut pen = origin
    for c in line {
      if pen > end {
        break
      }
      let glyph = @textdata.glyph(c)
      let left = pen + glyph[1].to_int() - 128
      let top = glyph[2].to_int()
      let gw = glyph[3].to_int()
      let gh = glyph[4].to_int()
      pen += glyph[0].to_int()
      for dy in 0..<gh {
        let row = top + dy
        if row < clip_y || row >= rows || row + base < 0 {
          continue
        }
        for dx in 0..<gw {
          let x = left + dx
          if x < start || x >= end {
            continue
          }
          let index = row * stride + x - start
          let a = glyph[5 + dy * gw + dx].to_int()
          mask[index] = (a + (mask[index].to_int() * (255 - a) + 127) / 255).to_byte()
        }
      }
    }
    for i, alpha in mask {
      if alpha == 0 {
        continue
      }
      let a = alpha.to_int()
      let offset = ((base + i / stride) * width + start + i % stride) * channels
      // Pillow replaces hidden RGB on a fully transparent destination.
      if (channels == 4 || channels == 2) && dst[offset + channels - 1] == 0 {
        for k in 0..<(channels - 1) {
          dst[offset + k] = ink[k]
        }
        dst[offset + channels - 1] = alpha
        continue
      }
      for channel in 0..<channels {
        let p = offset + channel
        let value = if channel == 3 || (channels == 2 && channel == 1) {
          255
        } else {
          ink[channel].to_int()
        }
        dst[p] = ((dst[p].to_int() * (255 - a) + value * a + 127) / 255).to_byte()
      }
    }
  }
}

///|
pub fn label_origin(position : Double, vertical : Bool) -> Int32 {
  let frac = Float::from_double(position - position.trunc()).to_double()
  let units = (frac * 64.0 + 0.5).floor().to_int()
  position.to_int() + ((units + (if vertical { 31 } else { 32 })) >> 6)
}

///|
fn box_pixel(
  dst : FixedArray[Byte],
  width : Int32,
  channels : Int32,
  x : Int32,
  y : Int32,
  color : Bytes,
) -> Unit {
  let offset = (y * width + x) * channels
  for k in 0..<(if channels <= 2 { 1 } else { 3 }) {
    dst[offset + k] = color[k]
  }
  if channels == 4 || channels == 2 {
    dst[offset + channels - 1] = 255
  }
}
