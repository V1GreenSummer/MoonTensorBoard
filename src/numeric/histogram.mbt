///|
/// The first bucket is normally empty, to retain the left edge.
pub(all) struct Histogram {
  min : Double
  max : Double
  count : Double
  sum : Double
  sum_squares : Double
  limits : Array[Double]
  counts : Array[Double]
}

///|
fn default_edges() -> Array[Double] {
  let positive = []
  let mut edge = 1.0e-12
  while edge < 1.0e20 {
    positive.push(edge)
    edge *= 1.1
  }
  let edges = []
  for i = positive.length() - 1; i >= 0; i = i - 1 {
    edges.push(-positive[i])
  }
  edges.push(0.0)
  edges.append(positive)
  edges
}

///|
/// Custom nondecreasing edges, TensorBoard log-spaced edges or equal
/// intervals. Include max in the final bin, as in numpy.histogram.
#alias(make_histogram)
pub fn histogram(
  samples : Array[Double],
  bins? : Int32,
  edges? : Array[Double],
  estimator? : String,
  max_bins? : Int32,
  compat~ : Bool = true,
) -> Histogram raise LogError {
  histogram_impl(
    samples,
    bins?,
    edges?,
    estimator?,
    max_bins?,
    compat~,
    dtype=2,
  )
}

///|
fn histogram_impl(
  samples : Array[Double],
  bins? : Int32,
  edges? : Array[Double],
  estimator? : String,
  max_bins? : Int32,
  compat~ : Bool,
  dtype~ : Int32,
  raw~ : Bytes = b"",
  integer_edges? : Bytes,
) -> Histogram raise LogError {
  guard !samples.is_empty() else { raise LogError::Invalid("empty histogram") }
  let mut lo = samples[0]
  let mut hi = lo
  let mut squares = 0.0
  for x in samples {
    // NumPy can count against fixed edges even if no finite range can
    // be inferred. Min, max and both moments still see every sample.
    guard x.is_finite() || (compat && bins is None && estimator is None) else {
      raise LogError::Invalid("non-finite sample")
    }
    if x.is_nan() {
      lo = x
      hi = x
    } else if dtype == 19 {
      // NumPy's float16 reduction keeps the first equal extremum.
      // This determines the sign bit of zero in the serialized proto.
      if x < lo {
        lo = x
      }
      if x > hi {
        hi = x
      }
    } else if !lo.is_nan() {
      lo = lo.min(x)
      hi = hi.max(x)
    }
    if !compat {
      squares += x * x
    }
  }
  if compat && dtype == 2 {
    squares = hist_dot(samples)
  }
  let sum = pairwise_sum(samples.length(), false, i => samples[i])
  let count = match estimator {
    Some(m) => {
      guard bins is None else {
        raise LogError::Invalid("choose estimator or bins")
      }
      Some(
        estimate_bins(samples, m, hist_round(hi - lo, dtype), sum, dtype, raw),
      )
    }
    None => bins
  }
  let boundaries = match (edges, count) {
    (Some(custom), _) => {
      guard bins is None && estimator is None && custom.length() >= 2 else {
        raise LogError::Invalid(
          "provide at least two edges without bins or estimator",
        )
      }
      for i, edge in custom {
        guard (compat || !edge.is_nan()) && (i == 0 || !(edge < custom[i - 1])) else {
          raise LogError::Invalid("edges must be nondecreasing")
        }
      }
      custom
    }
    (None, None) => default_edges()
    (None, Some(n)) => {
      guard n > 0 && n <= 1000000 else {
        raise LogError::Invalid("invalid bin count")
      }
      fn cast(x : Double) -> Double {
        hist_round(x, dtype)
      }
      let a = if lo == hi { cast(lo - 0.5) } else { lo }
      let b = if lo == hi { cast(hi + 0.5) } else { hi }
      hist_limits(a, b, n, dtype)
    }
  }
  // numpy.histogram counts only in-range samples. TensorBoardX still
  // computes min/max, num and both moments over the full sample array.
  let stride = match max_bins {
    None => 1
    Some(limit) => {
      guard limit > 0 else { raise LogError::Invalid("invalid max_bins") }
      ((boundaries.length() - 1) / limit).max(1)
    }
  }
  let edges = if stride == 1 {
    boundaries
  } else {
    let selected = []
    for i = 0; i < boundaries.length() - 1; i = i + stride {
      selected.push(boundaries[i])
    }
    selected.push(boundaries[boundaries.length() - 1])
    selected
  }
  let counts = Array::make(edges.length(), 0.0)
  let mut first = edges.length()
  let mut last = 0
  if boundaries.any(x => x.is_nan()) {
    // NumPy uses adjacent differences of cumulative ranks for custom bins.
    // NaNs sort after positive infinity. An interior NaN can reverse ranks.
    let sorted = samples.filter(x => !x.is_nan())
    sorted.sort()
    let mut previous = 0
    for i, edge in edges {
      let inclusive = i == edges.length() - 1
      let rank = if edge.is_nan() {
        if inclusive {
          samples.length()
        } else {
          sorted.length()
        }
      } else {
        let mut lo = 0
        let mut hi = sorted.length()
        while lo < hi {
          let mid = lo + (hi - lo) / 2
          if sorted[mid] < edge || (inclusive && sorted[mid] == edge) {
            lo = mid + 1
          } else {
            hi = mid
          }
        }
        lo
      }
      if i > 0 {
        counts[i] = (rank - previous).to_double()
        if rank > previous {
          first = first.min(i - 1)
          last = i
        }
      }
      previous = rank
    }
  } else if integer_edges is Some(data) {
    // Subsample by original edge index. Adjacent integers can have the
    // same protobuf double representation but different cumulative ranks.
    let keys = Array::makei(edges.length(), i => {
      let index = if i == edges.length() - 1 {
        boundaries.length() - 1
      } else {
        i * stride
      }
      hist_integer_key(data, index, dtype)
    })
    let range = hist_count_bins(counts, keys, samples.length(), i => {
      hist_integer_key(raw, i, dtype)
    })
    first = range.0
    last = range.1
  } else {
    let range = hist_count_bins(counts, edges, samples.length(), i => samples[i])
    first = range.0
    last = range.1
  }
  // With one empty bucket the upstream support slice retains its
  // right endpoint and one zero count (searchsorted([0], [0,-1])).
  if compat && last == 0 && edges.length() == 2 {
    first = 1
    last = 1
  }
  guard last > 0 else {
    raise LogError::Invalid("no samples inside histogram range")
  }
  {
    min: lo,
    max: hi,
    sum,
    sum_squares: squares,
    count: samples.length().to_double(),
    limits: edges[first:last + 1].to_owned(),
    counts: counts[first:last + 1].to_owned(),
  }
}

///|
/// np.linspace computes edges in the input precision. Stone evaluates
/// candidate histograms against the very same rounded grid.
fn hist_limits(
  a : Double,
  b : Double,
  n : Int32,
  dtype : Int32,
) -> Array[Double] raise LogError {
  fn cast(x : Double) -> Double {
    hist_round(x, dtype)
  }
  let span = cast(b - a)
  let width = cast(span / n.to_double())
  guard span > 0.0 && span.is_finite() else {
    raise LogError::Invalid("invalid histogram range")
  }
  let limits = Array::makei(n + 1, i => {
    if i == n {
      b
    } else {
      let k = cast(i.to_double())
      let offset = if width == 0.0 {
        cast(cast(k / n.to_double()) * span)
      } else {
        cast(k * width)
      }
      cast(a + offset)
    }
  })
  for i in 0..<n {
    guard limits[i] < limits[i + 1] else {
      raise LogError::Invalid("too many bins for sample precision")
    }
  }
  limits
}

///|
/// Estimate numpy-style histogram bin widths for real-valued samples.
fn estimate_bins(
  xs : Array[Double],
  estimator : String,
  span : Double,
  sum : Double,
  dtype : Int32,
  raw : Bytes,
) -> Int32 raise LogError {
  let n = xs.length().to_double()
  let sturges = span / (@math.log2(n) + 1.0)
  let root = @math.pow(n, 1.0 / 3.0)
  let width = match estimator {
    "sqrt" => span / n.sqrt()
    "sturges" => sturges
    "rice" => span / (2.0 * root)
    "fd" | "auto" => {
      // Preserve the high and low bits of adjacent 64-bit integers.
      // Flip the signed key's top bit for unsigned sorting.
      let mask = if dtype == 9 { 0x8000000000000000UL } else { 0UL }
      let keys : Array[UInt64] = []
      let sorted = if dtype == 9 || dtype == 23 {
        for i in 0..<xs.length() {
          keys.push(read64(raw, i * 8) ^ mask)
        }
        keys.sort()
        keys.map(key => {
          if dtype == 9 {
            (key ^ mask).reinterpret_as_int64().to_double()
          } else {
            key.to_double()
          }
        })
      } else {
        let values = xs.copy()
        values.sort()
        values
      }
      // NumPy subtracts adjacent order statistics in the original dtype
      // before promoting the result for linear interpolation.
      let sign_bit = match dtype {
        6 => 128.0
        5 => 32768.0
        3 => 2147483648.0
        _ => 0.0
      }
      fn percentile(q : Double) -> Double {
        let x = q * (n - 1.0)
        let i = x.to_int()
        let a = sorted[i]
        let b = sorted[(i + 1).min(sorted.length() - 1)]
        let t = x - i.to_double()
        let diff = if !keys.is_empty() {
          let delta = keys[(i + 1).min(keys.length() - 1)] - keys[i]
          if dtype == 9 {
            delta.reinterpret_as_int64().to_double()
          } else {
            delta.to_double()
          }
        } else if sign_bit > 0.0 && b - a >= sign_bit {
          b - sign_bit - (a + sign_bit)
        } else {
          hist_round(b - a, dtype)
        }
        if t >= 0.5 {
          b - diff * (1.0 - t)
        } else {
          a + diff * t
        }
      }
      let fd = 2.0 *
        (percentile(0.75) - percentile(0.25)) *
        @math.pow(n, -1.0 / 3.0)
      if estimator == "auto" {
        fd.max(span / n.sqrt() / 2.0).min(sturges)
      } else {
        fd
      }
    }
    "scott" | "doane" => {
      let narrow = dtype == 1 || dtype == 19
      fn cast(x : Double) -> Double {
        hist_round(x, dtype)
      }
      let mean = if narrow {
        cast(cast(pairwise_sum(xs.length(), true, i => xs[i])) / n)
      } else {
        sum / n
      }
      let second = pairwise_sum(xs.length(), narrow, i => {
        let delta = cast(xs[i] - mean)
        cast(delta * delta)
      })
      let sigma = cast(cast(cast(second) / n).sqrt())
      if estimator == "scott" {
        @math.pow(24.0 * 3.141592653589793.sqrt() / n, 1.0 / 3.0) * sigma
      } else if n > 2.0 && sigma > 0.0 {
        let skew = cast(
          pairwise_sum(xs.length(), narrow, i => {
            let z = cast(cast(xs[i] - mean) / sigma)
            cast(z * z * z)
          }) /
          n,
        )
        let se = (6.0 * (n - 2.0) / (n + 1.0) / (n + 3.0)).sqrt()
        span / (1.0 + @math.log2(n) + @math.log2(1.0 + skew.abs() / se))
      } else {
        0.0
      }
    }
    "stone" => {
      let mut best = 1
      let mut cost = 0.0
      if span > 0.0 {
        let lo = xs.fold(init=xs[0], fn(a, x) { a.min(x) })
        let hi = xs.fold(init=xs[0], fn(a, x) { a.max(x) })
        for b = 1; b <= n.sqrt().to_int().max(100); b = b + 1 {
          let bins = Array::make(b, 0.0)
          let limits = hist_limits(lo, hi, b, dtype)
          for x in xs {
            let ratio = hist_round(hist_round(x - lo, dtype) / span, dtype)
            let mut i = hist_round(ratio * b.to_double(), dtype)
              .to_int()
              .min(b - 1)
              .max(0)
            if i > 0 && x < limits[i] {
              i -= 1
            }
            if i < b - 1 && x >= limits[i + 1] {
              i += 1
            }
            bins[i] += 1.0
          }
          for i in 0..<b {
            bins[i] /= n
          }
          let score = (2.0 - (n + 1.0) * hist_dot(bins)) /
            hist_round(span / b.to_double(), dtype)
          if b == 1 || score < cost {
            cost = score
            best = b
          }
        }
      }
      span / best.to_double()
    }
    _ => raise LogError::Invalid("unknown histogram estimator")
  }
  if width == 0.0 {
    return 1
  }
  let step = if dtype == 1 || dtype == 2 || dtype == 19 {
    width
  } else {
    width.max(1.0)
  }
  // Stone divides by a Python integer and Rice by a Python float.
  // NumPy keeps narrow precision for these scalar operations.
  let count = if estimator == "stone" || estimator == "rice" {
    hist_round(span / hist_round(step, dtype), dtype).ceil()
  } else {
    (span / step).ceil()
  }
  guard count >= 1.0 && count <= 1000000.0 else {
    raise LogError::Invalid("excessive histogram size")
  }
  count.to_int()
}

///|
/// Unsigned ordering of the bit patterns, with the sign bit flipped for Int64.
fn hist_integer_key(data : Bytes, i : Int32, dtype : Int32) -> UInt64 {
  let bits = read64(data, i * 8)
  if dtype == 9 {
    bits ^ 0x8000000000000000UL
  } else {
    bits
  }
}

///|
fn[T : Compare] hist_count_bins(
  counts : Array[Double],
  edges : Array[T],
  length : Int32,
  sample : (Int32) -> T,
) -> (Int32, Int32) {
  let mut first = edges.length()
  let mut last = 0
  for i in 0..<length {
    let x = sample(i)
    if x != x || x < edges[0] || x > edges[edges.length() - 1] {
      continue
    }
    let mut left = 1
    let mut right = edges.length() - 1
    while left < right {
      let mid = left + (right - left) / 2
      if x < edges[mid] {
        right = mid
      } else {
        left = mid + 1
      }
    }
    counts[left] += 1.0
    first = first.min(left - 1)
    last = last.max(left)
  }
  (first, last)
}
