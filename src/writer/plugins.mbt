///|
/// Record a trial whose metrics are singleton tensors of mixed numeric types.
pub async fn[T : NumericSource] SummaryWriter::add_array_hparams(
  self : SummaryWriter,
  params : Map[String, HParam],
  metrics : Map[String, T],
  name? : String,
  step? : Int64,
  walltime? : Double,
  input_warn~ : (String) -> Unit = message => println(message),
) -> Unit {
  if self.tensorboardx {
    self.write_trial(
      params,
      metrics,
      name,
      step.unwrap_or(0L),
      walltime,
      input_warn,
      t => make_np(t, warn=input_warn).scalar(),
    )
  } else {
    self.add_hparams(params, scalar_values(metrics), name?, step?, walltime?)
  }
}

///|
/// Emit one completed HParams session and its final scalar metrics.
/// Use a separate log directory per trial.
pub async fn SummaryWriter::add_hparams(
  self : SummaryWriter,
  params : Map[String, HParam],
  metrics : Map[String, Double],
  name? : String,
  step~ : Int64 = if self.tensorboardx { 0L } else { self.default_step },
  walltime? : Double,
  input_warn~ : (String) -> Unit = message => println(message),
) -> Unit {
  let stamp = if self.tensorboardx || walltime is Some(_) {
    walltime
  } else {
    Some(self.timestamp())
  }
  self.write_trial(params, metrics, name, step, stamp, input_warn, x => {
    if self.tensorboardx && !x.is_finite() {
      input_warn("NaN or Inf found in input tensor.")
    }
    x
  })
}

///|
async fn[T] SummaryWriter::write_trial(
  self : SummaryWriter,
  params : Map[String, HParam],
  metrics : Map[String, T],
  name : String?,
  step : Int64,
  walltime : Double?,
  input_warn : (String) -> Unit,
  convert : (T) -> Double raise LogError,
) -> Unit {
  // tensorboardX builds plugin summaries before opening the trial.
  // Metric tensors are converted only after their three headers are written.
  let summaries = Summary::hparams_labels(
    params,
    metrics.keys().to_array(),
    input_warn~,
    compat=self.tensorboardx,
  )
  let trial_name = match name {
    Some(n) if !n.is_empty() => Some(n)
    _ if self.tensorboardx => Some(trial_name())
    _ => None
  }
  if trial_name is Some(trial) {
    if !self.tensorboardx || self.stream.file is Some(_) {
      check_series_part(trial, self.tensorboardx)
    }
    self.ensure_open()
    self.stream.enter()
    defer {
      self.stream.busy = false
    }
    self.check_run_directory(
      series_path(self.get_logdir(), trial, self.tensorboardx),
    )
    let child = SummaryWriter::create(
      series_path(self.local_root, trial, self.tensorboardx),
      write_to_disk=self.stream.file is Some(_),
      filename_suffix=if self.tensorboardx { "" } else { self.stream.suffix },
    )
    defer child.close()
    let trial_writer = { ..child, tensorboardx: self.tensorboardx, }
    let destination = if !self.tensorboardx {
      None
    } else if self.pending is Some(bg) {
      bg.destination
    } else {
      self.remote
    }
    guard destination is Some(target) else {
      trial_writer.session(summaries, metrics, step, walltime, convert)
      return
    }
    // The upstream context manager closes its trial even if a later metric
    // is not scalar. Publish that prefix before returning the metric error.
    let result = try {
      trial_writer.session(summaries, metrics, step, walltime, convert)
      Ok(())
    } catch {
      e => Err(e)
    }
    child.close()
    let relative = child.path[self.local_root.length() + 1:].to_owned()
    self.pending_trials[relative] = true
    self.publish_trial(target, relative) catch {
      e => {
        if self.pending is Some(_) {
          raise e
        }
        raise RemoteError::StagedWriteFailed(self.local_root, e)
      }
    }
    if result is Err(e) {
      raise e
    }
    return
  }
  self.session(summaries, metrics, step, walltime, convert)
}

///|
async fn[T] SummaryWriter::session(
  self : SummaryWriter,
  summaries : (Summary, Summary, Summary),
  metrics : Map[String, T],
  step : Int64,
  walltime : Double?,
  convert : (T) -> Double raise LogError,
) -> Unit {
  let (experiment, start, end) = summaries
  if self.tensorboardx {
    // Each trial event gets its own timestamp after the child header.
    self.add_summary(experiment.raw, step=0L, walltime?)
    self.add_summary(start.raw, step=0L, walltime?)
    self.add_summary(end.raw, step=0L, walltime?)
    for tag, n in metrics {
      self.add_scalar(tag, convert(n), step~, walltime?, input_warn=_ => ())
    }
    return
  }
  self.add_summary(experiment.raw, step~, walltime?)
  self.add_summary(start.raw, step~, walltime?)
  if !metrics.is_empty() {
    let values = Map([])
    for tag, n in metrics {
      values[tag] = convert(n)
    }
    self.add_scalars(values, step~, walltime?)
  }
  self.add_summary(end.raw, step~, walltime?)
}

///|
pub async fn[T : NumericSource] SummaryWriter::add_array_pr_curve_raw(
  self : SummaryWriter,
  tag : String,
  rows : T,
  thresholds? : Int32,
  weights? : &NumericSource,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::array_pr_curve_raw(
    tag,
    rows,
    thresholds?,
    weights?,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_pr_curve_raw(
  self : SummaryWriter,
  tag : String,
  rows : Array[Array[Double]],
  thresholds? : Int32,
  weights? : &NumericSource,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::pr_curve_raw(
    tag,
    rows,
    thresholds?,
    weights?,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_pr_curve_raw_components(
  self : SummaryWriter,
  tag : String,
  true_positive_counts : &NumericSource,
  false_positive_counts : &NumericSource,
  true_negative_counts : &NumericSource,
  false_negative_counts : &NumericSource,
  precision : &NumericSource,
  recall : &NumericSource,
  thresholds? : Int32,
  weights? : &NumericSource,
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  let summary = Summary::pr_curve_raw_components(
    tag,
    true_positive_counts,
    false_positive_counts,
    true_negative_counts,
    false_negative_counts,
    precision,
    recall,
    thresholds?,
    weights?,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_pr_curve(
  self : SummaryWriter,
  tag : String,
  labels : Array[Bool],
  predictions : Array[Double],
  thresholds~ : Int32 = 127,
  weights? : Array[Double],
  input_warn~ : (String) -> Unit = message => println(message),
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  if self.tensorboardx {
    check_double_input(predictions, input_warn)
  }
  let summary = Summary::pr_curve(
    tag,
    labels,
    predictions,
    thresholds~,
    weights?,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn[T : NumericSource, U : NumericSource] SummaryWriter::add_array_pr_curve(
  self : SummaryWriter,
  tag : String,
  labels : T,
  predictions : U,
  thresholds~ : Int32 = 127,
  weights? : NumericArray,
  input_warn~ : (String) -> Unit = message => println(message),
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  // Only the writer calls make_np, in this order. Weights are used directly.
  let labels = if self.tensorboardx {
    make_np(labels, warn=input_warn)
  } else {
    labels.to_numeric_array()
  }
  let predictions = if self.tensorboardx {
    make_np(predictions, warn=input_warn)
  } else {
    predictions.to_numeric_array()
  }
  let summary = Summary::array_pr_curve(
    tag,
    labels,
    predictions,
    thresholds~,
    weights?,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_custom_scalars(
  self : SummaryWriter,
  layout : Map[String, Map[String, Chart]],
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.prepare_summary()
  let summary = Summary::custom_scalars(layout)
  self.add_summary(summary.raw, step=self.default_step, walltime~)
}

///|
pub async fn SummaryWriter::add_mesh(
  self : SummaryWriter,
  tag : String,
  vertices : Array[Double],
  batch_size~ : Int32 = 1,
  faces? : Array[Int32],
  colors? : Bytes,
  input_warn~ : (String) -> Unit = message => println(message),
  config~ : Json = if self.tensorboardx {
    Json::null()
  } else {
    Json::empty_object()
  },
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.prepare_summary()
  let summary = Summary::mesh(
    tag,
    vertices,
    batch_size~,
    faces?,
    colors?,
    input_warn~,
    config~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn[T : NumericSource] SummaryWriter::add_array_mesh(
  self : SummaryWriter,
  tag : String,
  vertices : T,
  faces? : NumericArray,
  colors? : NumericArray,
  input_warn~ : (String) -> Unit = message => println(message),
  config~ : Json = if self.tensorboardx {
    Json::null()
  } else {
    Json::empty_object()
  },
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.prepare_summary()
  let vertices = vertices.to_numeric_array()
  self.add_mesh_components(
    tag,
    vertices~,
    faces?,
    colors?,
    input_warn~,
    config~,
    step~,
    walltime~,
  )
}

///|
/// Write any combination of mesh vertices, faces and colors.
pub async fn SummaryWriter::add_mesh_components(
  self : SummaryWriter,
  tag : String,
  vertices? : NumericArray,
  faces? : NumericArray,
  colors? : NumericArray,
  input_warn~ : (String) -> Unit = message => println(message),
  config~ : Json = if self.tensorboardx {
    Json::null()
  } else {
    Json::empty_object()
  },
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.prepare_summary()
  let summary = Summary::mesh_components(
    tag,
    vertices?,
    faces?,
    colors?,
    input_warn~,
    config~,
    compat=self.tensorboardx,
  )
  self.add_summary(summary.raw, step~, walltime~)
}

///|
pub async fn SummaryWriter::add_custom_scalars_multilinechart(
  self : SummaryWriter,
  tags : Array[String],
  category~ : String = "default",
  title~ : String = "untitled",
) -> Unit {
  guard self.tensorboardx || !tags.is_empty() else {
    raise LogError::Invalid("empty chart")
  }
  let charts : Map[String, Chart] = Map([])
  charts[title] = Multiline(tags)
  let groups : Map[String, Map[String, Chart]] = Map([])
  groups[category] = charts
  self.add_custom_scalars(groups)
}

///|
pub async fn SummaryWriter::add_custom_scalars_marginchart(
  self : SummaryWriter,
  tags : Array[String],
  category~ : String = "default",
  title~ : String = "untitled",
) -> Unit {
  guard tags.length() == 3 else {
    raise LogError::Invalid("expected center, lower and upper tags")
  }
  let charts : Map[String, Chart] = Map([])
  charts[title] = Margin(tags[0], tags[1], tags[2])
  let groups : Map[String, Map[String, Chart]] = Map([])
  groups[category] = charts
  self.add_custom_scalars(groups)
}
