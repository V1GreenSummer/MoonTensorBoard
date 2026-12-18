///|
/// Experiment, session start and successful session end, in tensorboardX order.
pub fn Summary::hparams(
  params : Map[String, HParam],
  metrics : Map[String, Double],
  compat~ : Bool = true,
  input_warn~ : (String) -> Unit = message => println(message),
) -> (Summary, Summary, Summary) raise LogError {
  Summary::hparams_labels(
    params,
    metrics.keys().to_array(),
    compat~,
    input_warn~,
  )
}

///|
/// Construct just the three plugin summaries. Metric values are only needed
/// when a writer also logs the final scalar events.
pub fn Summary::hparams_labels(
  params : Map[String, HParam],
  metric_labels : Array[String],
  compat~ : Bool = true,
  input_warn~ : (String) -> Unit = message => println(message),
) -> (Summary, Summary, Summary) raise LogError {
  let experiment : @hparam.Experiment = Default::default()
  let start : @hparam.SessionStartInfo = Default::default()
  for key, hp in params {
    guard compat || !key.is_empty() else {
      raise LogError::Invalid("empty hparam name")
    }
    let info : @hparam.HParamInfo = Default::default()
    info.name = key
    match hp {
      Unset => continue
      Unknown => ()
      Number(n) => {
        if compat && !n.is_finite() {
          input_warn("NaN or Inf found in input tensor.")
        }
        info.type_ = DATA_TYPE_FLOAT64
        start.hparams[key] = { kind: NumberValue(n), }
      }
      Text(s) | Callable(s) => {
        info.type_ = DATA_TYPE_STRING
        start.hparams[key] = { kind: StringValue(s), }
      }
      Flag(b) => {
        info.type_ = DATA_TYPE_BOOL
        start.hparams[key] = { kind: BoolValue(b), }
      }
    }
    experiment.hparam_infos.push(info)
  }
  let labels : Map[String, String] = Map([])
  for label in metric_labels {
    let tag = clean_tag(label, compat~)
    labels[tag] = if labels.contains(tag) || label == tag { "" } else { label }
  }
  for tag, label in labels {
    guard compat || !tag.is_empty() else {
      raise LogError::Invalid("empty metric tag")
    }
    let info : @hparam.MetricInfo = Default::default()
    info.name = Some({ group: "", tag, })
    info.display_name = label
    experiment.metric_infos.push(info)
  }
  let end : @hparam.SessionEndInfo = {
    status: STATUS_SUCCESS,
    end_time_secs: 0.0,
  }
  (
    single_summary(hparam_value("experiment", Experiment(experiment))),
    single_summary(hparam_value("session_start_info", SessionStartInfo(start))),
    single_summary(hparam_value("session_end_info", SessionEndInfo(end))),
  )
}

///|
/// Rows are TP, FP, TN, FN, precision and recall in threshold order.
pub fn Summary::pr_curve_raw(
  compat~ : Bool = true,
  tag : String,
  rows : Array[Array[Double]],
  thresholds? : Int32,
  weights? : &NumericSource,
) -> Summary raise LogError {
  // Raw statistics are already computed. Upstream accepts weights without reading them.
  ignore(weights)
  guard rows.length() == 6 && (compat || rows[0].length() >= 1) else {
    raise LogError::Invalid("expected six PR rows")
  }
  let n = rows[0].length()
  let data = []
  for row in rows {
    guard row.length() == n else { raise LogError::Invalid("unequal PR rows") }
    data.append(row)
  }
  raw_curve(tag, data, n, thresholds, compat)
}

///|
/// Accept the stacked input of numpy.stack((tp, fp, tn, fn, precision, recall)).
/// The plugin records only the first two axes, even for multidimensional rows.
pub fn[T : NumericSource] Summary::array_pr_curve_raw(
  compat~ : Bool = true,
  tag : String,
  rows : T,
  thresholds? : Int32,
  weights? : &NumericSource,
) -> Summary raise LogError {
  // Raw statistics are already computed. Upstream accepts weights without reading them.
  ignore(weights)
  let rows = rows.to_numeric_array()
  rows.check_shape()
  guard rows.shape.length() >= 2 &&
    rows.shape[0] == 6 &&
    (compat || (rows.shape.length() == 2 && rows.shape[1] > 0)) else {
    raise LogError::Invalid("expected six PR rows")
  }
  raw_curve(tag, rows.values(), rows.shape[1], thresholds, compat)
}

///|
fn raw_curve(
  tag : String,
  data : Array[Double],
  n : Int32,
  thresholds : Int32?,
  compat : Bool,
) -> Summary raise LogError {
  let ticks = thresholds.unwrap_or(if compat { 127 } else { n }).min(127)
  guard ticks > 0 || (compat && ticks == 0) else {
    raise LogError::Invalid("invalid PR thresholds")
  }
  let metadata : @proto.PrCurvePluginData = {
    version: 0,
    num_thresholds: ticks.reinterpret_as_uint(),
  }
  let extra = proto_bytes(metadata, "PrCurvePluginData")
  let v = value(tag, allow_empty=compat)
  if compat {
    v.sub(8, plugin_float_tensor(data, [6, n]))
    plugin(v, "pr_curves", extra)
  } else {
    plugin(v, "pr_curves", extra)
    v.sub(8, float_tensor(data, [6, n], packed=true))
  }
  single_summary(v)
}

///|
/// The six arguments follow tensorboardX order and may use different
/// numeric providers. Like numpy.stack, require identical shapes.
pub fn Summary::pr_curve_raw_components(
  compat~ : Bool = true,
  tag : String,
  true_positive_counts : &NumericSource,
  false_positive_counts : &NumericSource,
  true_negative_counts : &NumericSource,
  false_negative_counts : &NumericSource,
  precision : &NumericSource,
  recall : &NumericSource,
  thresholds? : Int32,
  weights? : &NumericSource,
) -> Summary raise LogError {
  ignore(weights)
  let first = true_positive_counts.to_numeric_array()
  first.check_shape()
  let shape = first.shape
  guard !shape.is_empty() && (compat || (shape.length() == 1 && shape[0] > 0)) else {
    raise LogError::Invalid("expected non-scalar PR rows")
  }
  let data = first.values()
  for
    src in [
      false_positive_counts, true_negative_counts, false_negative_counts, precision,
      recall,
    ] {
    let row = src.to_numeric_array()
    row.check_shape()
    guard row.shape == shape else {
      raise LogError::Invalid("unequal PR row shapes")
    }
    data.append(row.values())
  }
  raw_curve(tag, data, shape[0], thresholds, compat)
}

///|
pub fn Summary::pr_curve(
  compat~ : Bool = true,
  tag : String,
  labels : Array[Bool],
  predictions : Array[Double],
  thresholds~ : Int32 = 127,
  weights? : Array[Double],
) -> Summary raise LogError {
  let thresholds = thresholds.min(127)
  let rows = curve_rows(
    labels.map(b => if b { 1.0 } else { 0.0 }),
    predictions,
    thresholds,
    weights,
    compat,
    None,
  )
  Summary::pr_curve_raw(tag, rows, thresholds~, compat~)
}

///|
/// Preserve numeric labels and the source precision of threshold multiplication.
pub fn[T : NumericSource, U : NumericSource] Summary::array_pr_curve(
  compat~ : Bool = true,
  tag : String,
  labels : T,
  predictions : U,
  thresholds~ : Int32 = 127,
  weights? : NumericArray,
) -> Summary raise LogError {
  let labels = labels.to_numeric_array()
  let predictions = predictions.to_numeric_array()
  let thresholds = thresholds.min(127)
  let rows = curve_data(labels, predictions, thresholds, weights, compat)
  Summary::pr_curve_raw(tag, rows, thresholds~, compat~)
}

///|
/// Category -> chart title -> chart. Emit once per run.
pub fn Summary::custom_scalars(
  layout : Map[String, Map[String, Chart]],
) -> Summary raise LogError {
  let config : @proto.Layout = Default::default()
  for category, charts in layout {
    let c : @proto.Category = { title: category, chart: [], closed: false, }
    for title, chart in charts {
      let content : @proto.Chart_Content = match chart {
        Multiline(tags) => Multiline({ tag: tags, })
        Margin(center, lower, upper) =>
          Margin({ series: [{ value: center, lower, upper, }], })
      }
      c.chart.push({ title, content, })
    }
    config.category.push(c)
  }
  let v = value("custom_scalars__config__")
  let t = tensor_header(7, [], 1)
  t.blob(8, proto_bytes(config, "Layout"))
  v.sub(8, t)
  plugin(v, "custom_scalars", b"")
  single_summary(v)
}

///|
/// A batch of meshes or point clouds with flat xyz, triangle-index and RGB triples.
pub fn Summary::mesh(
  compat~ : Bool = true,
  tag : String,
  vertices : Array[Double],
  batch_size~ : Int32 = 1,
  faces? : Array[Int32],
  colors? : Bytes,
  input_warn~ : (String) -> Unit = message => println(message),
  config~ : Json = if compat { Json::null() } else { Json::empty_object() },
) -> Summary raise LogError {
  if compat {
    check_double_input(vertices, input_warn)
  }
  guard batch_size > 0 &&
    vertices.length() / 3 % batch_size == 0 &&
    (compat || !vertices.is_empty()) &&
    vertices.length() % 3 == 0 &&
    (compat || !tag.is_empty()) else {
    raise LogError::Invalid("invalid vertices")
  }
  let parts = [(1, vertices)]
  if faces is Some(indices) {
    guard (compat || !indices.is_empty()) &&
      indices.length() % 3 == 0 &&
      indices.length() / 3 % batch_size == 0 else {
      raise LogError::Invalid("invalid triangles")
    }
    for idx in indices {
      guard compat || (idx >= 0 && idx < vertices.length() / 3 / batch_size) else {
        raise LogError::Invalid("face index out of bounds")
      }
    }
    parts.push((2, indices.map(i => i.to_double())))
  }
  if colors is Some(rgb) {
    guard rgb.length() % 3 == 0 &&
      rgb.length() / 3 % batch_size == 0 &&
      (compat || rgb.length() == vertices.length()) else {
      raise LogError::Invalid("expected RGB per vertex")
    }
    parts.push((3, Array::makei(rgb.length(), i => rgb[i].to_double())))
  }
  let tensors = parts.map(part => {
    (part.0, part.1, [batch_size, part.1.length() / 3 / batch_size, 3])
  })
  Summary::mesh_values(tag, tensors, config, compat~)
}

///|
/// Keep float vertex colors and the shape of each mesh component.
pub fn[T : NumericSource] Summary::array_mesh(
  compat~ : Bool = true,
  tag : String,
  vertices : T,
  faces? : NumericArray,
  colors? : NumericArray,
  input_warn~ : (String) -> Unit = message => println(message),
  config~ : Json = if compat { Json::null() } else { Json::empty_object() },
) -> Summary raise LogError {
  let vertices = vertices.to_numeric_array()
  Summary::mesh_components(
    tag,
    vertices~,
    faces?,
    colors?,
    config~,
    input_warn~,
    compat~,
  )
}

///|
/// Preserve independent mesh components as in tensorboardX.summary.mesh.
/// In strict mode vertices are required and all components share a batch.
pub fn Summary::mesh_components(
  compat~ : Bool = true,
  tag : String,
  vertices? : NumericArray,
  faces? : NumericArray,
  colors? : NumericArray,
  input_warn~ : (String) -> Unit = message => println(message),
  config~ : Json = if compat { Json::null() } else { Json::empty_object() },
) -> Summary raise LogError {
  let (batch, n) = if compat {
    (0, 0)
  } else {
    guard vertices is Some(v) && v.shape is [b, m, 3] && b > 0 && m > 0 else {
      raise LogError::Invalid("expected batched vertices")
    }
    (b, m)
  }
  let parts = []
  for (kind, component) in [(1, vertices), (2, faces), (3, colors)] {
    if component is Some(t) {
      if compat {
        ignore(check_nan(t, warn=input_warn))
      } else {
        t.check_shape()
      }
      guard t.shape.length() >= 3 else {
        raise LogError::Invalid("expected at least three mesh dimensions")
      }
      if !compat {
        guard t.shape is [b, m, 3] && b == batch && (kind != 3 || m == n) else {
          raise LogError::Invalid("invalid mesh component shape")
        }
      }
      let data = t.values()
      if kind == 2 && !compat {
        guard data.all(i => i >= 0.0 && i < n.to_double() && i.trunc() == i) else {
          raise LogError::Invalid("face index out of bounds")
        }
      }
      parts.push((kind, data, t.shape))
    }
  }
  Summary::mesh_values(tag, parts, config, compat~)
}

///|
fn Summary::mesh_values(
  compat~ : Bool = true,
  tag : String,
  parts : Array[(Int32, Array[Double], Array[Int32])],
  config : Json,
) -> Summary raise LogError {
  let summary = msg()
  let mut components = 0
  for part in parts {
    components = components | (1 << part.0)
  }
  let config_text = if compat { mesh_json(config) } else { config.stringify() }
  for part in parts {
    let (kind, data, shape) = part
    let metadata : @meshpb.MeshPluginData = {
      version: 0,
      name: tag,
      content_type: @meshpb.MeshPluginData_ContentType::from_enum(
        @protobuf.Enum(kind.reinterpret_as_uint()),
      ),
      json_config: config_text,
      shape,
    }
    let raw = proto_bytes(metadata, "MeshPluginData")
    // TensorBoard also defines field 7, absent in the tensorboardX schema.
    let extra = if compat {
      raw
    } else {
      let extension = msg()
      extension.num(7, components.to_int64())
      raw + extension.bytes()
    }
    let v = value("\{tag}_\{kind}")
    if compat {
      v.sub(8, plugin_float_tensor(data, shape[:3].to_owned()))
      plugin(v, "mesh", extra)
    } else {
      plugin(v, "mesh", extra)
      v.sub(8, float_tensor(data, shape, packed=true))
    }
    summary.sub(1, v)
  }
  { raw: summary.bytes(), }
}
