///|
fn trace_shape(
  a : Array[Int32],
  b : Array[Int32],
) -> Array[Int32] raise LogError {
  let rank = a.length().max(b.length())
  let shape = []
  for i in 0..<rank {
    let j = i + a.length() - rank
    let k = i + b.length() - rank
    let x = if j < 0 { 1 } else { a[j] }
    let y = if k < 0 { 1 } else { b[k] }
    guard x == y || x == 1 || y == 1 else {
      raise LogError::Invalid("model shapes do not broadcast")
    }
    shape.push(if x == 1 { y } else { x })
  }
  shape
}

///|
pub fn trace_size(shape : Array[Int32]) -> Int32 raise LogError {
  let mut n = 1
  for d in shape {
    guard d >= 0 && (d == 0 || n <= 134217727 / d) else {
      raise LogError::Invalid("model tensor too large")
    }
    n *= d
  }
  n
}

///|
fn group_moments(
  xs : Array[Double],
  start : Int32,
  width : Int32,
  rounded : (Double) -> Double,
) -> (Double, Double) {
  // Welford's recurrence preserves the input precision in small groups.
  let mut avg = 0.0
  let mut sum = 0.0
  for i in 0..<width {
    let x = xs[start + i]
    let delta = rounded(x - avg)
    avg = rounded(avg + delta * rounded(1.0 / (i + 1).to_double()))
    sum = rounded(sum + delta * rounded(x - avg))
  }
  (avg, rounded(sum / width.to_double()))
}

///|
fn flatten_shape(
  shape : Array[Int32],
  start_dim : Int32,
  end_dim : Int32,
) -> Array[Int32] raise LogError {
  let first = trace_axis(start_dim, shape.length())
  let last = trace_axis(end_dim, shape.length())
  guard first <= last else { raise LogError::Invalid("reversed flatten axes") }
  if shape.is_empty() {
    [1]
  } else {
    let out = shape[:first].to_owned()
    out.push(trace_size(shape[first:last + 1].to_owned()))
    out.append(shape[last + 1:].to_owned())
    out
  }
}

///|
fn trace_axis(axis : Int32, rank : Int32) -> Int32 raise LogError {
  let size = rank.max(1)
  guard axis >= -size && axis < size else {
    raise LogError::Invalid("model axis out of range")
  }
  if axis < 0 {
    axis + size
  } else {
    axis
  }
}
