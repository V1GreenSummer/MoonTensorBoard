///|
pub fn Summary::histogram_raw(
  compat~ : Bool = true,
  tag : String,
  hist : Histogram,
) -> Summary raise LogError {
  guard compat ||
    (hist.limits.length() == hist.counts.length() && !hist.limits.is_empty()) else {
    raise LogError::Invalid("bad histogram dimensions")
  }
  let limits = Buffer()
  let counts = Buffer()
  let mut total = 0.0
  for i, x in hist.limits {
    guard compat || (!x.is_nan() && (i == 0 || x >= hist.limits[i - 1])) else {
      raise LogError::Invalid("invalid histogram limit")
    }
    limits.write_double_le(x)
  }
  for count in hist.counts {
    guard compat || (count.is_finite() && count >= 0.0) else {
      raise LogError::Invalid("invalid histogram count")
    }
    total += count
    counts.write_double_le(count)
  }
  guard compat ||
    (
      total <= hist.count &&
      hist.count.is_finite() &&
      hist.min <= hist.max &&
      hist.sum.is_finite() &&
      hist.sum_squares.is_finite()
    ) else {
    raise LogError::Invalid("bad histogram statistics")
  }
  let v = value(if compat { tag } else { clean_tag(tag) }, allow_empty=compat)
  let h = msg()
  // Proto3 omits +0 for ordinary doubles but preserves the sign of -0.
  for i, x in [hist.min, hist.max, hist.count, hist.sum, hist.sum_squares] {
    if !compat || x.reinterpret_as_uint64() != 0UL {
      h.f64(i + 1, x)
    }
  }
  if !hist.limits.is_empty() {
    h.blob(6, limits.to_bytes())
  }
  if !hist.counts.is_empty() {
    h.blob(7, counts.to_bytes())
  }
  v.sub(5, h)
  single_summary(v)
}

///|
pub fn Summary::histogram(
  compat~ : Bool = true,
  tag : String,
  samples : Array[Double],
  bins? : Int32,
  edges? : Array[Double],
  estimator? : String,
  max_bins? : Int32,
) -> Summary raise LogError {
  Summary::histogram_raw(
    clean_tag(tag, compat~),
    histogram(samples, bins?, edges?, estimator?, max_bins?, compat~),
    compat~,
  )
}
