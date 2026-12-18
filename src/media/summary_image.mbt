///|
/// The metadata dimensions describe the source image, even when the PNG is resized.
pub struct SummaryImage {
  width : Int32
  height : Int32
  colorspace : Int32
  encoded_image_string : Bytes
}

///|
pub fn SummaryImage::to_bytes(self : SummaryImage) -> Bytes {
  encode_image_message(
    self.width,
    self.height,
    self.colorspace,
    self.encoded_image_string,
  )
}

///|
/// Serialize already encoded image bytes, preserving their original dimensions.
pub fn encode_image_message(
  width : Int32,
  height : Int32,
  colorspace : Int32,
  encoded_image_string : Bytes,
) -> Bytes {
  let im = msg()
  im.num(1, height.to_int64())
  im.num(2, width.to_int64())
  im.num(3, colorspace.to_int64())
  im.blob(4, encoded_image_string)
  im.bytes()
}

///|
/// Draw detection boxes onto a uint8 HW or HWC image. The input is unchanged.
pub fn draw_boxes(
  image : NumericArray,
  boxes : NumericArray,
  labels? : Array[String],
) -> NumericArray raise LogError {
  image.check_shape()
  guard image.dtype == 4 else {
    raise LogError::Invalid("expected uint8 image")
  }
  let (height, width, channels) = match image.shape {
    [h, w] => (h, w, 1)
    [h, w, c] => (h, w, c)
    _ => raise LogError::Invalid("expected HW or HWC image")
  }
  let (rects, coords) = box_coordinates(boxes)
  let data = paint_boxes(
    image.data,
    rects,
    width~,
    height~,
    channels~,
    dataformats="HWC",
    coords~,
    labels?,
  )
  NumericArray::from_bytes(4, image.shape, data)
}

///|
/// Encode an HWC uint8 LA, RGB or RGBA image. Draw any supplied boxes before resizing.
pub fn make_image(
  tensor : NumericArray,
  rescale~ : Double = 1.0,
  rois? : NumericArray,
  labels? : Array[String],
) -> SummaryImage raise LogError {
  tensor.check_shape()
  guard tensor.dtype == 4 &&
    tensor.shape is [height, width, channels] &&
    channels >= 2 &&
    channels <= 4 else {
    raise LogError::Invalid("expected uint8 HWC LA, RGB or RGBA image")
  }
  check_image(width, height, channels, allow_la=true)
  let pixels = match rois {
    Some(boxes) => draw_boxes(tensor, boxes, labels?).data
    None => tensor.data
  }
  {
    width,
    height,
    colorspace: channels,
    encoded_image_string: scaled_png(pixels, width, height, channels, rescale),
  }
}

///|
/// Encode prepared THWC frames as a GIF. Values are cast directly to bytes.
pub fn make_video(
  tensor : NumericArray,
  fps~ : Double = 4.0,
) -> SummaryImage raise LogError {
  tensor.check_shape()
  guard tensor.shape is [t, height, width, channels] && t > 0 else {
    raise LogError::Invalid("expected THWC video")
  }
  check_video_frame(width, height, channels)
  guard width <= 536870911 / height / t else {
    raise LogError::Invalid("video too large")
  }
  let pixels = tensor.video_bytes()
  let plane = height * width
  let frames = Array::makei(t, frame => {
    let start = frame * plane * channels
    video_rgb(pixels[start:start + plane * channels].to_owned(), channels)
  })
  {
    width,
    height,
    colorspace: channels,
    encoded_image_string: gif_bytes(frames, width, height, channels, fps, true),
  }
}
