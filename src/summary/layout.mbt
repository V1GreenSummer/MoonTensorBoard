///|
/// Array of videos, each containing equally sized frames.
pub fn Summary::videos(
  compat~ : Bool = true,
  tag : String,
  videos : Array[Array[Bytes]],
  width~ : Int32,
  height~ : Int32,
  channels~ : Int32 = 3,
  dataformats~ : String = "NTCHW",
  fps~ : Int32 = 4,
  frame_rate? : Double,
) -> Summary raise LogError {
  let dataformats = dataformats.to_upper()
  guard dataformats.has_prefix("NT") &&
    !videos.is_empty() &&
    !videos[0].is_empty() else {
    raise LogError::Invalid("expected NT video batch")
  }
  let format = dataformats[2:].to_owned()
  let n = videos.length()
  let mut rows = 1
  while rows <= n / 4 / rows {
    rows *= 2
  }
  let cols = n.next_power_of_two() / rows
  let frames = []
  for v in videos {
    guard v.length() == videos[0].length() else {
      raise LogError::Invalid("unequal video lengths")
    }
  }
  for t = 0; t < videos[0].length(); t = t + 1 {
    let tiles = []
    for v in videos {
      let img = interleave(v[t], width, height, channels, format, video=compat)
      tiles.push(video_rgb(img, channels))
    }
    frames.push(grid(tiles, width, height, 3, cols, rows))
  }
  Summary::video(
    tag,
    frames,
    width=width * cols,
    height=height * rows,
    fps~,
    frame_rate?,
    source_channels=channels,
    compat~,
  )
}

///|
/// Accept a flat HW, CHW or NCHW tensor in any permutation of those axes.
/// Single-channel inputs expand to RGB, as in tensorboardX.convert_to_HWC.
pub fn Summary::image_tensor(
  compat~ : Bool = true,
  tag : String,
  rescale~ : Double = 1.0,
  data : Bytes,
  shape~ : Array[Int32],
  dataformats~ : String = "CHW",
) -> Summary raise LogError {
  let (images, width, height, channels) = image_tiles(data, shape, dataformats)
  if shape.length() < 4 {
    return Summary::image(
      tag,
      images[0],
      width~,
      height~,
      channels~,
      dataformats="HWC",
      compat~,
      rescale~,
    )
  }
  Summary::images(
    tag,
    images,
    dataformats="NHWC",
    width~,
    height~,
    channels~,
    compat~,
    rescale~,
  )
}

///|
/// Convert a flat five-axis video tensor into a tiled GIF.
pub fn Summary::video_tensor(
  compat~ : Bool = true,
  tag : String,
  data : Bytes,
  shape~ : Array[Int32],
  dataformats~ : String = "NTCHW",
  frame_rate~ : Double = 4.0,
) -> Summary raise LogError {
  let axes = dataformats.to_upper()
  let packed = reorder_pixels(data, shape~, dataformats=axes, target="NTHWC")
  let width = shape[axes.find("W").unwrap()]
  let height = shape[axes.find("H").unwrap()]
  let channels = shape[axes.find("C").unwrap()]
  let n = shape[axes.find("N").unwrap()]
  let frames = shape[axes.find("T").unwrap()]
  let size = width * height * channels
  let batch = Array::makei(n, i => {
    Array::makei(frames, t => {
      let start = (i * frames + t) * size
      packed[start:start + size].to_owned()
    })
  })
  Summary::videos(
    tag,
    batch,
    width~,
    height~,
    channels~,
    dataformats="NTHWC",
    frame_rate~,
    compat~,
  )
}
