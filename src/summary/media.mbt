///|
/// Embed pre-encoded PNG/JPEG/GIF bytes, including externally rendered figures.
pub fn Summary::encoded_image(
  compat~ : Bool = true,
  tag : String,
  encoded : Bytes,
  width~ : Int32,
  height~ : Int32,
  channels~ : Int32,
) -> Summary raise LogError {
  Summary::emit_image(tag, encoded, width, height, channels, true, compat~)
}

///|
fn Summary::emit_image(
  compat~ : Bool = true,
  tag : String,
  encoded : Bytes,
  width : Int32,
  height : Int32,
  channels : Int32,
  with_plugin : Bool,
  raw_tag~ : Bool = false,
  video~ : Bool = false,
) -> Summary raise LogError {
  if video {
    check_video_frame(width, height, channels)
  } else {
    check_image(width, height, channels, allow_la=true)
  }
  guard !encoded.is_empty() else { raise LogError::Invalid("empty image") }
  let v = value(
    if raw_tag {
      tag
    } else {
      clean_tag(tag, compat~)
    },
    allow_empty=compat,
  )
  v.blob(4, encode_image_message(width, height, channels, encoded))
  if with_plugin {
    plugin(v, "images", b"")
  }
  single_summary(v)
}

///|
pub fn Summary::image(
  compat~ : Bool = true,
  tag : String,
  rescale~ : Double = 1.0,
  pixels : Bytes,
  width~ : Int32,
  height~ : Int32,
  channels~ : Int32 = 3,
  dataformats~ : String = if compat { "CHW" } else { "HWC" },
) -> Summary raise LogError {
  let packed = interleave(
    pixels,
    width,
    height,
    channels,
    dataformats,
    allow_la=true,
  )
  let (packed, channels) = if compat && channels == 1 {
    guard packed.length() <= 357913941 else {
      raise LogError::Invalid("image too large")
    }
    (Bytes::makei(packed.length() * 3, i => packed[i / 3]), 3)
  } else {
    (packed, channels)
  }
  let png = scaled_png(packed, width, height, channels, rescale)
  Summary::encoded_image(tag, png, width~, height~, channels~, compat~)
}

///|
/// Tile same-size HWC images in row-major order, with black padding.
pub fn Summary::images(
  compat~ : Bool = true,
  tag : String,
  rescale~ : Double = 1.0,
  images : Array[Bytes],
  width~ : Int32,
  height~ : Int32,
  channels~ : Int32 = 3,
  columns~ : Int32 = 8,
  dataformats~ : String = if compat { "NCHW" } else { "NHWC" },
) -> Summary raise LogError {
  check_image(width, height, channels)
  guard columns > 0 && !images.is_empty() else {
    raise LogError::Invalid("invalid image grid")
  }
  let cols = columns.min(images.length())
  let rows = (images.length() - 1) / cols + 1
  let dataformats = dataformats.to_upper()
  let format = if dataformats.has_prefix("N") {
    dataformats[1:].to_owned()
  } else {
    dataformats
  }
  let tiles = images.map(img => interleave(img, width, height, channels, format))
  Summary::image(
    tag,
    grid(tiles, width, height, channels, cols, rows),
    width=cols * width,
    height=rows * height,
    dataformats="HWC",
    channels~,
    compat~,
    rescale~,
  )
}

///|
/// Interleaved PCM, normalized to [-1,1]. Clamp out-of-range samples.
pub fn Summary::audio(
  compat~ : Bool = true,
  tag : String,
  samples : Array[Double],
  sample_rate~ : Int32 = 44100,
  input_warn~ : (String) -> Unit = message => println(message),
  warn~ : (String) -> Unit = message => println(message),
  channels~ : Int32 = 1,
) -> Summary raise LogError {
  if compat {
    check_double_input(samples, input_warn)
    if audio_needs_clip(samples, 2) {
      warn(audio_clip_warning)
    }
  }
  pcm_summary(tag, samples, sample_rate, channels, compat)
}

///|
fn pcm_summary(
  tag : String,
  samples : Array[Double],
  sample_rate : Int32,
  channels : Int32,
  compat : Bool,
) -> Summary raise LogError {
  guard channels > 0 &&
    channels <= (if compat { 2 } else { 32767 }) &&
    sample_rate > 0 &&
    (compat || sample_rate <= 2147483647 / channels / 2) &&
    !samples.is_empty() &&
    samples.length() % channels == 0 &&
    samples.length() <= 1073741805 else {
    raise LogError::Invalid("invalid PCM dimensions")
  }
  let n = samples.length() * 2
  let wav = Buffer()
  wav.write_bytesview(b"RIFF")
  wav.write_int_le(36 + n)
  wav.write_bytesview(b"WAVEfmt ")
  wav.write_int_le(16)
  wav.write_uint16_le(1)
  wav.write_uint16_le(channels.to_uint16())
  wav.write_int_le(sample_rate)
  wav.write_uint_le(
    sample_rate.reinterpret_as_uint() * channels.reinterpret_as_uint() * 2U,
  )
  wav.write_uint16_le((channels * 2).to_uint16())
  wav.write_uint16_le(16)
  wav.write_bytesview(b"data")
  wav.write_int_le(n)
  for x in samples {
    wav.write_uint16_le(pcm16_sample(x, compat))
  }
  let a = msg()
  a.f32(1, sample_rate.to_double())
  a.num(2, channels.to_int64())
  a.num(3, (samples.length() / channels).to_int64())
  a.blob(4, wav.to_bytes())
  a.str(5, "audio/wav")
  let v = value(tag, allow_empty=compat)
  v.sub(6, a)
  plugin(v, "audio", b"")
  single_summary(v)
}

///|
/// Draw RGB outlines with optional bitmap labels.
pub fn Summary::image_boxes(
  compat~ : Bool = true,
  tag : String,
  rescale~ : Double = 1.0,
  rgb : Bytes,
  boxes : Array[Box],
  width~ : Int32,
  height~ : Int32,
  dataformats~ : String = if compat { "CHW" } else { "HWC" },
  thickness~ : Int32 = if compat { 2 } else { 1 },
  labels? : Array[String],
  text_color~ : Bytes = if compat { b"\x00\x00\x00" } else { b"\xff\xff\xff" },
  color~ : Bytes = b"\xff\x00\x00",
) -> Summary raise LogError {
  Summary::draw_boxes(
    tag,
    rgb,
    boxes,
    width~,
    height~,
    dataformats~,
    thickness~,
    labels?,
    text_color~,
    color~,
    compat~,
    rescale~,
  )
}

///|
fn Summary::draw_boxes(
  compat~ : Bool = true,
  tag : String,
  rescale~ : Double = 1.0,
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
) -> Summary raise LogError {
  let pixels = paint_boxes(
    rgb,
    boxes,
    width~,
    height~,
    compat~,
    channels~,
    dataformats~,
    thickness~,
    labels?,
    coords?,
    text_color~,
    color~,
  )
  let png = scaled_png(pixels, width, height, channels, rescale)
  Summary::emit_image(
    tag,
    png,
    width,
    height,
    channels,
    !compat,
    raw_tag=compat,
    compat~,
  )
}

///|
/// A PNG rendered by a plotting library. Read dimensions from IHDR.
pub impl FigureSource for Bytes with fn figure_summary(png, tag, _close, compat) {
  guard png.length() >= 33 &&
    png[:16] == b"\x89PNG\r\n\x1a\n\x00\x00\x00\x0dIHDR"[:] else {
    raise LogError::Invalid("expected PNG figure")
  }
  fn be(i : Int32) -> Int32 {
    (png[i].to_int() << 24) |
    (png[i + 1].to_int() << 16) |
    (png[i + 2].to_int() << 8) |
    png[i + 3].to_int()
  }
  let channels = match png[25] {
    0 => 1
    2 | 3 => 3
    4 | 6 => 4
    _ => raise LogError::Invalid("invalid PNG color type")
  }
  Summary::encoded_image(
    tag,
    png,
    width=be(16),
    height=be(20),
    channels~,
    compat~,
  )
}

///|
/// Encode a sequence of packed HWC RGB frames as a looping GIF89a.
/// Uses exact colors or adaptive median cut and centisecond timing.
pub fn Summary::video(
  compat~ : Bool = true,
  tag : String,
  frames : Array[Bytes],
  width~ : Int32,
  height~ : Int32,
  fps~ : Int32 = 4,
  frame_rate? : Double,
  source_channels~ : Int32 = 3,
) -> Summary raise LogError {
  let rate = frame_rate.unwrap_or(fps.to_double())
  let gif = gif_bytes(frames, width, height, source_channels, rate, compat)
  Summary::emit_image(
    tag,
    gif,
    width,
    height,
    source_channels,
    true,
    compat~,
    video=true,
  )
}
