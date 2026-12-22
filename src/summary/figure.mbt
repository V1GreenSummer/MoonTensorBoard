///|
/// A host drawing surface. Rendering returns packed HWC RGB or RGBA pixels.
/// The release callback runs at most once, after successful capture.
pub struct Figure {
  priv render : () -> NumericArray raise
  priv release : () -> Unit
  priv mut closed : Bool
  priv mut last_draw : Int32
}

///|
pub fn Figure::create(
  render : () -> NumericArray raise,
  release~ : () -> Unit = () => (),
) -> Figure {
  { render, release, closed: false, last_draw: 0, }
}

///|
pub fn Figure::close(self : Figure) -> Unit {
  if !self.closed {
    self.closed = true
    (self.release)()
  }
}

///|
/// Match tensorboardX's canvas conversion by dropping alpha and returning CHW.
pub(open) trait FigureCanvas {
  fn render_rgb(Self, Bool) -> NumericArray raise
}

///|
pub fn[T : FigureCanvas] figure_to_image(
  figure : T,
  close~ : Bool = true,
) -> NumericArray raise {
  figure.render_rgb(close)
}

///|
pub impl FigureCanvas for Figure with fn render_rgb(figure, close) {
  guard !figure.closed else { raise LogError::Closed }
  let src = (figure.render)()
  src.check_shape()
  guard src.dtype == 4 &&
    src.shape is [h, w, c] &&
    (c == 3 || c == 4) &&
    h > 0 &&
    w > 0 else {
    raise LogError::Invalid("expected HWC RGB/RGBA canvas")
  }
  let plane = h * w
  let data = Bytes::makei(plane * 3, i => src.data[i % plane * c + i / plane])
  if close {
    figure.close()
  }
  NumericArray::from_bytes(4, [3, h, w], data)
}

///|
/// stack() equivalent for a batch of same-sized drawing surfaces.
pub fn figures_to_images(
  figures : Array[Figure],
  close~ : Bool = true,
) -> NumericArray raise {
  figure_to_image(figures, close~)
}

///|
pub impl FigureCanvas for Array[Figure] with fn render_rgb(figures, close) {
  guard !figures.is_empty() else { raise LogError::Invalid("empty figures") }
  // Snapshot before invoking callbacks. A repeated surface must be drawn
  // on each occurrence and released once, after its last draw.
  let batch = figures.copy()
  for i, figure in batch {
    figure.last_draw = i
  }
  let release = Array::makei(batch.length(), i => {
    close && batch[i].last_draw == i
  })
  let mut captured = 0
  defer (if close && captured < batch.length() {
    for i in 0..<captured {
      batch[i].close()
    }
  })
  let data = Buffer()
  let mut dims = []
  let mut mismatch = false
  for i, figure in batch {
    let image = figure_to_image(figure, close=release[i])
    captured += 1
    if i == 0 {
      dims = image.shape
      guard batch.length() <= 1073741823 / image.data.length() else {
        raise LogError::Invalid("figure batch too large")
      }
    }
    // numpy.stack checks sizes only after every figure has rendered.
    if image.shape != dims {
      mismatch = true
    }
    if !mismatch {
      data.write_bytesview(image.data)
    }
  }
  guard !mismatch else { raise LogError::Invalid("unequal figure sizes") }
  NumericArray::from_bytes(
    4,
    [batch.length(), 3, dims[1], dims[2]],
    data.to_bytes(),
  )
}

///|
pub extend Figure with FigureCanvas::{render_rgb}

///|
pub extend Figure with FigureSource::{figure_summary}

///|
pub fn Figure::is_closed(self : Figure) -> Bool {
  self.closed
}

///|
/// Accept a PNG or a renderable canvas at the same writer entry point.
pub(open) trait FigureSource {
  fn figure_summary(Self, String, Bool, Bool) -> Summary raise
}

///|
pub impl FigureSource for Figure with fn figure_summary(
  self,
  tag,
  close,
  compat,
) {
  Summary::array_image(
    tag,
    figure_to_image(self, close~),
    dataformats="CHW",
    compat~,
  )
}

///|
pub impl FigureSource for Array[Figure] with fn figure_summary(
  self,
  tag,
  close,
  compat,
) {
  Summary::array_image(
    tag,
    figure_to_image(self, close~),
    dataformats="NCHW",
    compat~,
  )
}
