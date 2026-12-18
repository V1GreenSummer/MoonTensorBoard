///|
pub fn[T : NumericSource] Summary::array_image(
  compat~ : Bool = true,
  tag : String,
  rescale~ : Double = 1.0,
  a : T,
  input_warn~ : (String) -> Unit = message => println(message),
  dataformats? : String,
) -> Summary raise LogError {
  let a = if compat {
    make_np(a, warn=input_warn)
  } else {
    a.to_numeric_array()
  }
  let axes = dataformats.unwrap_or(
    match a.shape.length() {
      2 => "HW"
      4 => "NCHW"
      _ => "CHW"
    },
  )
  Summary::image_tensor(
    tag,
    a.pixels(),
    shape=a.shape,
    dataformats=axes,
    compat~,
    rescale~,
  )
}

///|
pub fn[T : NumericSource] Summary::array_video(
  compat~ : Bool = true,
  tag : String,
  a : T,
  input_warn~ : (String) -> Unit = message => println(message),
  dataformats~ : String = "NTCHW",
  frame_rate~ : Double = 4.0,
) -> Summary raise LogError {
  let a = if compat {
    make_np(a, warn=input_warn)
  } else {
    a.to_numeric_array()
  }
  // _prepare_video concatenates float64 zeros for non-power-of-two batches.
  let axes = dataformats.to_upper()
  let n = match axes.find("N") {
    Some(i) if i < a.shape.length() => a.shape[i]
    _ => 1
  }
  let promoted = n > 0 && (n & (n - 1)) != 0
  Summary::video_tensor(
    tag,
    a.scaled_pixels(if promoted && a.dtype != 4 { 2 } else { a.dtype }),
    shape=a.shape,
    dataformats~,
    frame_rate~,
    compat~,
  )
}

///|
pub fn[T : NumericSource] Summary::array_audio(
  compat~ : Bool = true,
  tag : String,
  a : T,
  sample_rate~ : Int32 = 44100,
  input_warn~ : (String) -> Unit = message => println(message),
  warn~ : (String) -> Unit = message => println(message),
) -> Summary raise LogError {
  let a = a.to_numeric_array()
  if compat {
    ignore(check_nan(a, warn=input_warn))
  } else {
    a.check_shape()
  }
  let samples = a.values()
  // Int64 is rejected by soundfile after the amplitude check. Its
  // minimum and adjacent values round to the same Double.
  let clip = if compat && a.dtype == 9 {
    let mut exceeded = false
    for i in 0..<samples.length() {
      let x = read64(a.data, i * 8).reinterpret_as_int64()
      if x != -9223372036854775808L && (x < -1L || x > 1L) {
        exceeded = true
        break
      }
    }
    exceeded
  } else {
    compat && audio_needs_clip(samples, a.dtype)
  }
  if clip {
    warn(audio_clip_warning)
  }
  let channels = match a.shape {
    [_] => 1
    [_, c] if c == 1 || c == 2 => c
    _ =>
      raise LogError::Invalid("expected audio frames with one or two channels")
  }
  if compat {
    match a.dtype {
      1 | 2 => ()
      3 | 5 => {
        let divisor = if a.dtype == 5 { 32768.0 } else { 2147483648.0 }
        for i, x in samples {
          samples[i] = (if clip { x.max(-1.0).min(1.0) } else { x }) / divisor
        }
      }
      _ =>
        raise LogError::Invalid(
          "audio expects float32, float64, int16 or int32",
        )
    }
  }
  pcm_summary(tag, samples, sample_rate, channels, compat)
}

///|
pub fn[T : NumericSource, U : NumericSource] Summary::array_image_with_boxes(
  compat~ : Bool = true,
  tag : String,
  rescale~ : Double = 1.0,
  image : T,
  boxes : U,
  labels? : Array[String],
  input_warn~ : (String) -> Unit = message => println(message),
  dataformats~ : String = "CHW",
) -> Summary raise LogError {
  let image = if compat {
    make_np(image, warn=input_warn)
  } else {
    image.to_numeric_array()
  }
  let (tiles, width, height, channels) = image_tiles(
    image.pixels(),
    image.shape,
    dataformats,
  )
  let boxes = if compat {
    make_np(boxes, warn=input_warn)
  } else {
    boxes.to_numeric_array()
  }
  let (rects, coords) = box_coordinates(boxes, compat~)
  let cols = tiles.length().min(8)
  let rows = (tiles.length() - 1) / cols + 1
  let rgb = grid(tiles, width, height, channels, cols, rows)
  Summary::draw_boxes(
    tag,
    rgb,
    rects,
    labels?,
    dataformats="HWC",
    width=width * cols,
    height=height * rows,
    channels~,
    coords~,
    compat~,
    rescale~,
  )
}
