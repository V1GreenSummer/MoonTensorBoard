///|
/// Supported TensorBoard HParams scalar types.
pub(all) enum HParam {
  Unset
  Unknown
  Callable(String)
  Number(Double)
  Text(String)
  Flag(Bool)
}

///|
pub fn hparam_value(
  tag : String,
  payload : @hparam.HParamsPluginData_Data,
) -> Proto raise LogError {
  let data : @hparam.HParamsPluginData = { version: 0, data: payload, }
  let v = value("_hparams_/" + tag)
  plugin(v, "hparams", proto_bytes(data, "HParamsPluginData"))
  v
}

///|
/// Six float64 rows in TP, FP, TN, FN, precision, recall order. Unlike
/// pr_curve, the standalone computation does not cap thresholds at 127.
pub fn[T : NumericSource, U : NumericSource] compute_curve(
  labels : T,
  predictions : U,
  num_thresholds~ : Int32 = 127,
  weights? : NumericArray,
) -> NumericArray raise LogError {
  let labels = labels.to_numeric_array()
  let predictions = predictions.to_numeric_array()
  let rows = curve_data(labels, predictions, num_thresholds, weights, true)
  let buf = Buffer()
  for row in rows {
    for x in row {
      buf.write_double_le(x)
    }
  }
  NumericArray::from_bytes(2, [6, num_thresholds], buf.to_bytes())
}

///|
pub fn curve_data(
  labels : NumericArray,
  predictions : NumericArray,
  thresholds : Int32,
  weights : NumericArray?,
  compat : Bool,
) -> Array[Array[Double]] raise LogError {
  labels.check_shape()
  predictions.check_shape()
  // NumPy converts the Python multiplier to the prediction dtype before
  // multiplying. Overflow of that scalar is an error even for empty inputs.
  let max_scale = match predictions.dtype {
    6 => 127
    4 => 255
    5 => 32767
    17 => 65535
    _ => 2147483647
  }
  guard thresholds > 0 && thresholds - 1 <= max_scale else {
    raise LogError::Invalid(
      "invalid PR threshold multiplier for prediction dtype",
    )
  }
  let (ys, ws) = match weights {
    None => {
      guard labels.shape == predictions.shape else {
        raise LogError::Invalid("PR shape mismatch")
      }
      (labels.values(), None)
    }
    Some(a) => {
      a.check_shape()
      let rank = predictions.shape.length()
      guard rank == labels.shape.length().max(a.shape.length()) else {
        raise LogError::Invalid("PR weight rank mismatch")
      }
      for i, n in predictions.shape {
        let l = i + labels.shape.length() - rank
        let w = i + a.shape.length() - rank
        let left = if l < 0 { 1 } else { labels.shape[l] }
        let right = if w < 0 { 1 } else { a.shape[w] }
        guard (left == n && (right == 1 || right == n)) ||
          (right == n && left == 1) else {
          raise LogError::Invalid("PR weight shape mismatch")
        }
      }
      let count = predictions.data.length() / scalar_width(predictions.dtype)
      (
        labels.broadcast_values(predictions.shape, count),
        Some(a.broadcast_values(predictions.shape, count)),
      )
    }
  }
  match predictions.dtype {
    6 if thresholds > 128 =>
      raise LogError::Invalid("threshold multiplier exceeds int8 range")
    4 if thresholds > 256 =>
      raise LogError::Invalid("threshold multiplier exceeds uint8 range")
    5 if thresholds > 32768 =>
      raise LogError::Invalid("threshold multiplier exceeds int16 range")
    17 if thresholds > 65536 =>
      raise LogError::Invalid("threshold multiplier exceeds uint16 range")
    _ => ()
  }
  curve_rows(
    ys,
    predictions.values(),
    thresholds,
    ws,
    compat,
    Some(predictions),
  )
}

///|
/// NumPy maximum propagates NaN, including inf - inf in cumulative counts.
pub fn curve_denominator(count : Double) -> Double {
  if count < 1.0e-7 {
    1.0e-7
  } else {
    count
  }
}

///|
pub fn curve_rows(
  labels : Array[Double],
  predictions : Array[Double],
  thresholds : Int32,
  weights : Array[Double]?,
  compat : Bool,
  source : NumericArray?,
) -> Array[Array[Double]] raise LogError {
  guard thresholds >= 1 &&
    thresholds <= 2147483647 / 48 &&
    (compat || !labels.is_empty()) &&
    labels.length() == predictions.length() else {
    raise LogError::Invalid("invalid PR input")
  }
  if weights is Some(ws) && ws.length() != labels.length() {
    raise LogError::Invalid("invalid PR weights")
  }
  let rows = Array::makei(6, _ => Array::make(thresholds, 0.0))
  // NumPy's weighted histogram sums each block independently before
  // combining bins. Borrow the TN and FN rows until the reverse sums.
  let mut start = 0
  while start < predictions.length() {
    let end = start + (predictions.length() - start).min(65536)
    let tp = if start == 0 { rows[0] } else { rows[2] }
    let fp = if start == 0 { rows[1] } else { rows[3] }
    for i in start..<end {
      let p = predictions[i]
      let w = match weights {
        None => 1.0
        Some(ws) => ws[i]
      }
      guard compat || (p >= 0.0 && p <= 1.0 && w.is_finite() && w >= 0.0) else {
        raise LogError::Invalid("invalid probability or weight")
      }
      // Upstream bins floor(p * (N - 1)) then drops out-of-range indices.
      let scale = thresholds - 1
      let bucket = match source {
        None => (p * scale.to_double()).floor()
        Some(a) => a.pr_bucket(i, p, scale)
      }
      if !bucket.is_finite() || bucket < 0.0 || bucket >= thresholds.to_double() {
        continue
      }
      let index = bucket.to_int()
      tp[index] += labels[i] * w
      fp[index] += (1.0 - labels[i]) * w
    }
    if start != 0 {
      for k in 0..<thresholds {
        rows[0][k] += tp[k]
        rows[1][k] += fp[k]
        tp[k] = 0.0
        fp[k] = 0.0
      }
    }
    start = end
  }
  for i = thresholds - 2; i >= 0; i = i - 1 {
    rows[0][i] += rows[0][i + 1]
    rows[1][i] += rows[1][i + 1]
  }
  for i = 0; i < thresholds; i = i + 1 {
    let tp = rows[0][i]
    let fp = rows[1][i]
    rows[2][i] = rows[1][0] - fp
    rows[3][i] = rows[0][0] - tp
    rows[4][i] = tp / curve_denominator(tp + fp)
    rows[5][i] = tp / curve_denominator(tp + rows[3][i])
  }
  rows
}

///|
pub(all) enum Chart {
  Multiline(Array[String])
  Margin(String, String, String)
}

///|
/// Mesh and PR summaries use the first three and two axes respectively
/// in TensorProto while flattening every value. Omit proto3 defaults.
pub fn plugin_float_tensor(data : Array[Double], shape : Array[Int32]) -> Proto {
  let t = msg()
  t.num(1, 1L)
  let dims = msg()
  for dim in shape {
    let d = msg()
    if dim != 0 {
      d.num(1, dim.to_int64())
    }
    dims.sub(2, d)
  }
  t.sub(2, dims)
  if !data.is_empty() {
    let buf = Buffer()
    for x in data {
      buf.write_float_le(Float::from_double(x))
    }
    t.blob(5, buf.to_bytes())
  }
  t
}

///|
/// Match json.dumps(sort_keys=True) in the mesh plugin, including ASCII
/// escapes for each UTF-16 code unit of a supplementary character.
pub fn mesh_json(j : Json) -> String {
  match j {
    Object(entries) => {
      let keys = entries.keys().map(k => (k, @utf8.encode(k))).collect()
      // UTF-8 byte order follows Unicode code point order, including
      // supplementary characters which would sort differently as UTF-16.
      keys.sort_by((a, b) => a.1[:].lexical_compare(b.1[:]))
      "{" +
      keys
      .map(pair => {
        mesh_json(Json::string(pair.0)) + ": " + mesh_json(entries[pair.0])
      })
      .join(", ") +
      "}"
    }
    Array(items) => "[" + items.map(mesh_json).join(", ") + "]"
    String(s) => {
      let out = StringBuilder()
      scalar_key(out, s)
      out.to_string()
    }
    Number(n, repr=Some(raw)) =>
      if raw.contains(".") || raw.contains("e") || raw.contains("E") {
        scalar_number(n)
      } else if raw == "-0" {
        "0"
      } else {
        raw
      }
    Number(n, repr=None) if !n.is_finite() ||
      n.trunc() != n ||
      (n == 0.0 && 1.0 / n < 0.0) => scalar_number(n)
    _ => j.stringify()
  }
}
