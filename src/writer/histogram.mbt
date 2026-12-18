///|
pub async fn SummaryWriter::add_histogram_raw(
  self : SummaryWriter,
  tag : String,
  hist : Histogram,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  guard hist.limits.length() == hist.counts.length() else {
    raise LogError::Invalid("unequal histogram bucket lengths")
  }
  let summary = Summary::histogram_raw(tag, hist, compat=self.tensorboardx)
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_histogram(
  self : SummaryWriter,
  tag : String,
  samples : Array[Double],
  bins? : Int32,
  edges? : Array[Double],
  estimator? : String,
  max_bins? : Int32,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.prepare_summary()
  // The writer expands this preset before calling NumPy's estimator API.
  let estimator = if estimator is Some("tensorflow") {
    guard bins is None && edges is None else {
      raise LogError::Invalid("choose only one bin specification")
    }
    None
  } else {
    estimator
  }
  let summary = Summary::histogram(
    tag,
    samples,
    bins?,
    edges?,
    estimator?,
    max_bins?,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
/// tensorboardX converts writer histogram samples to float64 before binning.
pub async fn[T : NumericSource] SummaryWriter::add_array_histogram(
  self : SummaryWriter,
  tag : String,
  samples : T,
  bins? : Int32,
  edges? : Array[Double],
  estimator? : String,
  max_bins? : Int32,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.prepare_summary()
  self.add_histogram(
    tag,
    make_np(samples).values(),
    bins?,
    edges?,
    estimator?,
    max_bins?,
    step~,
    walltime~,
  )
}
