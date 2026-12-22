///|
pub async fn[T : NumericSource] SummaryWriter::add_numeric_tensor(
  self : SummaryWriter,
  tag : String,
  array : T,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::numeric_tensor(tag, array)
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn[T : NumericSource] SummaryWriter::add_array_scalar(
  self : SummaryWriter,
  tag : String,
  a : T,
  display_name~ : String = "",
  summary_description~ : String = "",
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
  input_warn~ : (String) -> Unit = message => println(message),
) -> Unit {
  self.prepare_summary()
  let a = if self.tensorboardx {
    make_np(a, warn=input_warn)
  } else {
    a.to_numeric_array()
  }
  self.add_scalar(
    input_warn=_ => (),
    tag,
    a.scalar(),
    display_name~,
    summary_description~,
    step~,
    walltime~,
  )
}

///|
pub async fn[T : NumericSource] SummaryWriter::add_array_image(
  self : SummaryWriter,
  tag : String,
  a : T,
  input_warn~ : (String) -> Unit = message => println(message),
  dataformats? : String,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::array_image(
    tag,
    a,
    dataformats?,
    input_warn~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn[T : NumericSource] SummaryWriter::add_array_video(
  self : SummaryWriter,
  tag : String,
  a : T,
  input_warn~ : (String) -> Unit = message => println(message),
  dataformats~ : String = "NTCHW",
  frame_rate~ : Double = 4.0,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::array_video(
    tag,
    a,
    dataformats~,
    frame_rate~,
    input_warn~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn[T : NumericSource] SummaryWriter::add_array_audio(
  self : SummaryWriter,
  tag : String,
  a : T,
  sample_rate~ : Int32 = 44100,
  input_warn~ : (String) -> Unit = message => println(message),
  warn~ : (String) -> Unit = message => println(message),
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.prepare_summary()
  let summary = Summary::array_audio(
    tag,
    a,
    sample_rate~,
    warn~,
    input_warn~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn[T : NumericSource, U : NumericSource] SummaryWriter::add_array_image_with_boxes(
  self : SummaryWriter,
  tag : String,
  image : T,
  boxes : U,
  labels? : Array[String],
  rescale~ : Double = 1.0,
  warn~ : (String) -> Unit = message => println(message),
  input_warn~ : (String) -> Unit = message => println(message),
  dataformats~ : String = "CHW",
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let image = image.to_numeric_array()
  let boxes = boxes.to_numeric_array()
  let summary = Summary::array_image_with_boxes(
    tag,
    image,
    boxes,
    rescale~,
    labels?=writer_box_labels(
      labels,
      boxes.shape.get(0).unwrap_or(0),
      self.tensorboardx,
      warn,
    ),
    dataformats~,
    input_warn~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
/// Stack image tensors along the batch axis. Upstream skips a list if
/// the caller supplied a batch layout instead of a per-image layout.
pub async fn[T : NumericSource] SummaryWriter::add_array_images(
  self : SummaryWriter,
  tag : String,
  images : Array[T],
  dataformats~ : String = "CHW",
  input_warn~ : (String) -> Unit = message => println(message),
  notice~ : (String) -> Unit = message => println(message),
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let layout = dataformats.to_upper()
  if layout != "CHW" && layout != "HWC" {
    if self.tensorboardx {
      notice(
        "A list of image is passed, but the dataformat is neither CHW nor HWC.",
      )
      notice("Nothing is written.")
      return
    }
    raise LogError::Invalid("expected CHW or HWC per image")
  }
  let images = images.map(img => img.to_numeric_array())
  guard !images.is_empty() &&
    images[0].shape is [x, y, z] &&
    x > 0 &&
    y > 0 &&
    z > 0 else {
    raise LogError::Invalid("expected nonempty image list")
  }
  let widths = images.map(image => {
    image.check_shape()
    guard image.shape == images[0].shape else {
      raise LogError::Invalid("inconsistent image list")
    }
    scalar_width(image.dtype)
  })
  let size = x * y * z
  guard size <= 1073741823 / images.length() else {
    raise LogError::Invalid("image batch too large")
  }
  let dtype = image_scale_dtype(images)
  // np.stack promotes first. Check the complete array just once without
  // materializing a second buffer of unscaled samples.
  if self.tensorboardx && images.any(image => image.dtype is (1 | 2 | 19)) {
    let sum = pairwise_sum(images.length() * size, dtype != 2, i => {
      let index = i / size
      images[index].sample_at(i % size * widths[index])
    })
    if !sum.is_finite() || (dtype == 19 && sum.abs() >= 65520.0) {
      input_warn("NaN or Inf found in input tensor.")
    }
  }
  let out = Buffer()
  for image in images {
    let bytes = image.scaled_pixels(dtype)
    out.write_bytesview(bytes)
  }
  self.add_image_tensor(
    tag,
    out.to_bytes(),
    shape=[images.length(), x, y, z],
    dataformats="N" + layout,
    step~,
    walltime~,
  )
}

///|
pub async fn SummaryWriter::add_videos(
  self : SummaryWriter,
  tag : String,
  videos : Array[Array[Bytes]],
  width~ : Int32,
  height~ : Int32,
  channels~ : Int32 = 3,
  dataformats~ : String = "NTCHW",
  fps~ : Int32 = 4,
  frame_rate? : Double,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::videos(
    tag,
    videos,
    width~,
    height~,
    channels~,
    dataformats~,
    fps~,
    frame_rate?,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_image_tensor(
  self : SummaryWriter,
  tag : String,
  data : Bytes,
  shape~ : Array[Int32],
  dataformats~ : String = "CHW",
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::image_tensor(
    tag,
    data,
    shape~,
    dataformats~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_video_tensor(
  self : SummaryWriter,
  tag : String,
  data : Bytes,
  shape~ : Array[Int32],
  dataformats~ : String = "NTCHW",
  frame_rate~ : Double = 4.0,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::video_tensor(
    tag,
    data,
    shape~,
    dataformats~,
    frame_rate~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}
