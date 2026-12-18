///|
pub async fn SummaryWriter::add_encoded_image(
  self : SummaryWriter,
  tag : String,
  encoded : Bytes,
  width~ : Int32,
  height~ : Int32,
  channels~ : Int32,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::encoded_image(
    tag,
    encoded,
    width~,
    height~,
    channels~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_image(
  self : SummaryWriter,
  tag : String,
  pixels : Bytes,
  width~ : Int32,
  height~ : Int32,
  channels~ : Int32 = 3,
  dataformats~ : String = if self.tensorboardx { "CHW" } else { "HWC" },
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::image(
    tag,
    pixels,
    width~,
    height~,
    channels~,
    dataformats~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_images(
  self : SummaryWriter,
  tag : String,
  images : Array[Bytes],
  width~ : Int32,
  height~ : Int32,
  channels~ : Int32 = 3,
  columns~ : Int32 = 8,
  dataformats~ : String = if self.tensorboardx { "NCHW" } else { "NHWC" },
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::images(
    tag,
    images,
    width~,
    height~,
    channels~,
    columns~,
    dataformats~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_audio(
  self : SummaryWriter,
  tag : String,
  samples : Array[Double],
  sample_rate~ : Int32 = 44100,
  input_warn~ : (String) -> Unit = message => println(message),
  warn~ : (String) -> Unit = message => println(message),
  channels~ : Int32 = 1,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.prepare_summary()
  let summary = Summary::audio(
    tag,
    samples,
    sample_rate~,
    warn~,
    input_warn~,
    channels~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_image_with_boxes(
  self : SummaryWriter,
  tag : String,
  rgb : Bytes,
  boxes : Array[Box],
  width~ : Int32,
  height~ : Int32,
  dataformats~ : String = if self.tensorboardx { "CHW" } else { "HWC" },
  thickness~ : Int32 = if self.tensorboardx { 2 } else { 1 },
  labels? : Array[String],
  rescale~ : Double = 1.0,
  warn~ : (String) -> Unit = message => println(message),
  text_color~ : Bytes = if self.tensorboardx {
    b"\x00\x00\x00"
  } else {
    b"\xff\xff\xff"
  },
  color~ : Bytes = b"\xff\x00\x00",
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::image_boxes(
    tag,
    rgb,
    boxes,
    width~,
    height~,
    dataformats~,
    thickness~,
    rescale~,
    labels?=writer_box_labels(labels, boxes.length(), self.tensorboardx, warn),
    text_color~,
    color~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_video(
  self : SummaryWriter,
  tag : String,
  frames : Array[Bytes],
  width~ : Int32,
  height~ : Int32,
  fps~ : Int32 = 4,
  frame_rate? : Double,
  source_channels~ : Int32 = 3,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::video(
    tag,
    frames,
    width~,
    height~,
    fps~,
    frame_rate?,
    source_channels~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn[T : FigureSource] SummaryWriter::add_figure(
  self : SummaryWriter,
  tag : String,
  figure : T,
  close~ : Bool = true,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = figure.figure_summary(tag, close, self.tensorboardx)
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_figures(
  self : SummaryWriter,
  tag : String,
  figures : Array[Figure],
  close~ : Bool = true,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.add_figure(tag, figures, close~, step~, walltime~)
}

///|
/// Render a line chart of uniformly sampled values without a plotting runtime.
pub async fn SummaryWriter::add_line_plot(
  self : SummaryWriter,
  tag : String,
  values : Array[Double],
  width~ : Int32 = 480,
  height~ : Int32 = 240,
  title~ : String = tag,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  guard width >= 64 &&
    height >= 64 &&
    width <= 16777216 / height &&
    values.length() >= 2 else {
    raise LogError::Invalid("invalid plot dimensions or samples")
  }
  let mut lo = values[0]
  let mut hi = lo
  for v in values {
    guard v.is_finite() else {
      raise LogError::Invalid("non-finite plot value")
    }
    lo = lo.min(v)
    hi = hi.max(v)
  }
  guard (hi - lo).is_finite() else {
    raise LogError::Invalid("plot range overflow")
  }
  let bg : Bytes = [255, 255, 255]
  let ink : Bytes = [37, 54, 74]
  let blue : Bytes = [0, 105, 190]
  let dst : FixedArray[Byte] = FixedArray::make(3 * width * height, 255)
  draw_label(dst, width, height, 8, 4, title, bg, ink)
  let bottom = height - 16
  let right = width - 9
  for i = 0; i <= 4; i = i + 1 {
    let y = bottom - (bottom - 18) * i / 4
    for x = 8; x <= right; x = x + 1 {
      color_pixel(dst, width, x, y, if i == 0 { ink } else { [224, 231, 240] })
    }
  }
  draw_label(dst, width, height, 8, height - 12, "0", bg, ink)
  let last = (values.length() - 1).to_string()
  draw_label(
    dst,
    width,
    height,
    (width - 8 - 6 * last.length()).max(24),
    height - 12,
    last,
    bg,
    ink,
  )
  fn point(i : Int32) -> (Int32, Int32) {
    let frac = if lo == hi { 0.5 } else { (values[i] - lo) / (hi - lo) }
    (
      8 +
      (i.to_double() /
      (values.length() - 1).to_double() *
      (right - 8).to_double()).to_int(),
      bottom - (frac * (bottom - 18).to_double()).to_int(),
    )
  }
  for i = 1; i < values.length(); i = i + 1 {
    let (x, y) = point(i - 1)
    let (u, v) = point(i)
    let steps = (u - x).max((v - y).abs()).max(1)
    for j = 0; j <= steps; j = j + 1 {
      let t = j.to_double() / steps.to_double()
      color_pixel(
        dst,
        width,
        x + ((u - x).to_double() * t).to_int(),
        y + ((v - y).to_double() * t).to_int(),
        blue,
      )
    }
  }
  self.add_image(
    tag,
    Bytes::from_array(dst[:]),
    dataformats="HWC",
    width~,
    height~,
    step~,
    walltime~,
  )
}
