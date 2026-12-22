///|
/// Decode one image to packed HWC uint8 pixels. Drop alpha by default,
/// matching tensorboardX's handling of a rendered RGBA canvas.
pub fn decode_image(
  encoded : Bytes,
  keep_alpha~ : Bool = false,
) -> @tb.NumericArray raise {
  let image = @image.decode_image(encoded)
  let pixels = @tb.NumericArray::from_bytes(
    4,
    [image.height, image.width, 4],
    image.data,
  )
  if keep_alpha {
    return pixels
  }
  @tb.NumericArray::from_bytes(
    4,
    [image.height, image.width, 3],
    rgb(image.data),
  )
}

///|
fn rgb(data : Bytes) -> Bytes {
  Bytes::makei(data.length() / 4 * 3, i => data[i + i / 3])
}

///|
/// Decode eagerly so malformed input fails before the writer sees a figure.
pub fn decode_figure(encoded : Bytes) -> @tb.Figure raise {
  let pixels = decode_image(encoded, keep_alpha=true)
  @tb.Figure::create(() => pixels)
}

///|
pub async fn read_figure(path : String) -> @tb.Figure {
  decode_figure(@fs.read_binary(path))
}

///|
/// Composited RGB frames in NTHWC order and their source durations.
pub struct Animation {
  video : @tb.NumericArray
  delays_ms : Array[Int32]
}

///|
pub fn decode_animation(encoded : Bytes) -> Animation raise {
  let animation = match @image.detect_image_format(encoded) {
    Some(Gif) => @image.decode_gif_frames(encoded)
    Some(Png) => @image.decode_png_frames(encoded)
    Some(WebP) => @image.decode_webp_frames(encoded)
    _ => raise @tb.LogError::Invalid("expected GIF, APNG or animated WebP")
  }
  let { width, height, frames, .. } = animation
  guard width > 0 &&
    height > 0 &&
    !frames.is_empty() &&
    width <= 0x7fffffff / 4 / height &&
    frames.length() <= 0x7fffffff / 3 / width / height else {
    raise @tb.LogError::Invalid("invalid animation dimensions")
  }
  let data = Buffer()
  let delays = []
  for frame in frames {
    let image = frame.image
    guard image.width == width &&
      image.height == height &&
      image.data.length() == width * height * 4 else {
      raise @tb.LogError::Invalid("expected full RGBA animation frames")
    }
    data.write_bytesview(rgb(image.data))
    delays.push(frame.delay_ms)
  }
  {
    video: @tb.NumericArray::from_bytes(
      4,
      [1, frames.length(), height, width, 3],
      data.to_bytes(),
    ),
    delays_ms: delays,
  }
}
