///|
async fn dispatch(w : @tb.SummaryWriter, r : Request) -> Unit {
  let f = r.fields
  if r.op == "add_scalars" {
    let main_tag : String? = optional(f, "main_tag")
    guard r.arrays.is_empty() || !f.contains("values") else {
      raise BadRequest("ambiguous scalar values")
    }
    if main_tag is Some(parent) {
      let step = scalar_coordinate(f, "global_step")
      let walltime = scalar_coordinate(f, "walltime")
      if r.arrays.is_empty() {
        let values : Map[String, Double] = required(f, "values")
        return w.add_grouped_scalars(parent, values, step?, walltime?, input_warn=_ => {
          r.warning_count += 1
        })
      }
      return w.add_grouped_scalars(parent, r.arrays, step?, walltime?, input_warn=_ => {
        r.warning_count += 1
      })
    }
  }
  let step = if r.op == "add_embedding" { None } else { summary_step(f) }
  let walltime = summary_time(f)
  let tag : String = optional(f, "tag").unwrap_or("default")
  let dataformats : String? = optional(f, "dataformats")
  // These operations validate part of the summary inside the adapter.
  // Match the upstream lookup before extracting tensors or chart options.
  match r.op {
    "add_scalar"
    | "add_histogram"
    | "add_custom_scalars"
    | "add_onnx_graph"
    | "add_graph" => w.reopen()
    _ => ()
  }
  match r.op {
    "shutdown" | "close" => w.close()
    "flush" => w.flush()
    "reopen" => w.reopen()
    "add_scalar" => {
      let x = if r.arrays.contains("value") {
        r.array("value").scalar()
      } else {
        required(f, "value")
      }
      w.add_scalar(
        input_warn=_ => (),
        tag,
        x,
        display_name?=optional(f, "display_name"),
        summary_description?=optional(f, "summary_description"),
        step?,
        walltime?,
      )
    }
    "add_scalars" =>
      if r.arrays.is_empty() {
        w.add_scalars(required(f, "values"), step?, walltime?, input_warn=_ => {
          r.warning_count += 1
        })
      } else {
        w.add_array_scalars(r.arrays, step?, walltime?, input_warn=_ => {
          r.warning_count += 1
        })
      }
    "add_text" => w.add_text(tag, required(f, "text"), step?, walltime?)
    "add_tensor" =>
      w.add_numeric_tensor(tag, r.array("value"), step?, walltime?)
    "add_histogram" => {
      let (bins, edges, estimator) = float_bin_options(r)
      w.add_histogram(
        tag,
        r.array("values").values(),
        bins?,
        edges?,
        estimator?,
        max_bins?=optional(f, "max_bins"),
        step?,
        walltime?,
      )
    }
    "add_histogram_raw" =>
      w.add_histogram_raw(tag, raw_histogram(f), step?, walltime?)
    "add_images" if !r.arrays.contains("image") => {
      let images = []
      for i in 0..<r.arrays.length() {
        images.push(r.array(i.to_string()))
      }
      w.add_array_images(
        tag,
        images,
        dataformats=dataformats.unwrap_or("NCHW"),
        input_warn=_ => r.warning_count += 1,
        notice=msg => r.notices.push(msg),
        step?,
        walltime?,
      )
    }
    "add_image" | "add_images" =>
      w.add_array_image(
        tag,
        r.array("image"),
        input_warn=_ => r.warning_count += 1,
        dataformats=dataformats.unwrap_or(
          if r.op == "add_images" {
            "NCHW"
          } else {
            "CHW"
          },
        ),
        step?,
        walltime?,
      )
    "add_audio" =>
      w.add_array_audio(
        tag,
        r.array("audio"),
        input_warn=_ => r.warning_count += 1,
        warn=msg => r.audio_warning = Some(msg),
        sample_rate?=optional(f, "sample_rate"),
        step?,
        walltime?,
      )
    "add_video" =>
      w.add_array_video(
        input_warn=_ => r.warning_count += 1,
        tag,
        r.array("video"),
        dataformats?,
        frame_rate?=optional(f, "fps"),
        step?,
        walltime?,
      )
    "add_figure" => {
      let figures = r.figures()
      let close : Bool = optional(f, "close").unwrap_or(!f.contains("close"))
      let batch : Bool = optional(f, "batch").unwrap_or(figures.length() != 1)
      if batch {
        w.add_figure(tag, figures, close~, step?, walltime?)
      } else {
        guard figures.length() == 1 else {
          raise BadRequest("expected a single figure")
        }
        w.add_figure(tag, figures[0], close~, step?, walltime?)
      }
    }
    "add_embedding" => {
      let rows : Array[Json]? = optional(f, "metadata")
      let labels : Array[Json]? = optional(f, "labels")
      guard rows is None || labels is None else {
        raise BadRequest("conflicting metadata")
      }
      let values = match (rows, labels) {
        (Some(data), _) | (_, Some(data)) =>
          Some(
            @tb.ProjectorMetadata::for_embedding(
              data,
              header?=optional(f, "metadata_header"),
            ),
          )
        _ => None
      }
      w.add_array_embedding(
        input_warn=_ => r.warning_count += 1,
        notice=msg => r.notices.push(msg),
        tag,
        r.array("mat"),
        label_img?=r.arrays.get("label_img"),
        metadata_values?=values,
        coordinate?=scalar_coordinate(f, "global_step"),
      )
    }
    "add_image_with_boxes" =>
      w.add_array_image_with_boxes(
        input_warn=_ => r.warning_count += 1,
        tag,
        r.array("image"),
        r.array("boxes"),
        warn=msg => r.label_warning = Some(msg),
        rescale?=optional(f, "rescale"),
        dataformats?,
        labels?=match f.get("labels") {
          Some(String(name)) => Some([name])
          _ => optional(f, "labels")
        },
        step?,
        walltime?,
      )
    "add_mesh" =>
      w.add_mesh_components(
        tag,
        input_warn=_ => r.warning_count += 1,
        vertices?=r.arrays.get("vertices"),
        colors?=r.arrays.get("colors"),
        faces?=r.arrays.get("faces"),
        config?=f.get("config_dict"),
        step?,
        walltime?,
      )
    "add_pr_curve" =>
      w.add_array_pr_curve(
        input_warn=_ => r.warning_count += 1,
        tag,
        r.array("labels"),
        r.array("predictions"),
        weights?=r.arrays.get("weights"),
        thresholds?=optional(f, "num_thresholds"),
        step?,
        walltime?,
      )
    "add_pr_curve_raw" => w.add_summary(r.raw_pr(tag).raw, step?, walltime?)
    "add_hparams" => {
      let params = parameters(r)
      let name : String? = optional(f, "name")
      if metric_refs(f) is Some(refs) {
        let tensors = Map([])
        for label, key in refs {
          tensors[label] = r.array(key)
        }
        w.add_array_hparams(
          input_warn=_ => r.warning_count += 1,
          params,
          tensors,
          name?,
          step?,
          walltime?,
        )
      } else {
        w.add_hparams(
          input_warn=_ => r.warning_count += 1,
          params,
          required(f, "metric_dict"),
          name?,
          step?,
          walltime?,
        )
      }
    }
    "add_custom_scalars_multilinechart" =>
      w.add_custom_scalars_multilinechart(
        chart_tags(f.get("tags"), false),
        category?=optional(f, "category"),
        title?=optional(f, "title"),
      )
    "add_custom_scalars_marginchart" =>
      w.add_custom_scalars_marginchart(
        chart_tags(f.get("tags"), true),
        category?=optional(f, "category"),
        title?=optional(f, "title"),
      )
    "add_custom_scalars" => w.add_custom_scalars(chart_layout(f), walltime?)
    "add_event" => w.add_event(r.event(summary=true).raw, step?, walltime?)
    "add_summary" => w.add_summary(r.bytes("summary"), step?, walltime?)
    "add_onnx_graph" => {
      let external_data = Map([])
      for key, _ in r.arrays {
        if key.has_prefix("external:") {
          external_data[key[9:].to_owned()] = r.bytes(key)
        }
      }
      w.add_graph(
        @tb.onnx_graph(
          r.bytes("model"),
          tensorboardx=true,
          format?=optional(f, "format"),
          external_data~,
          max_external_bytes?=step_number(f, key="max_external_bytes"),
        ),
        step?,
        walltime?,
      )
    }
    "add_openvino_graph" =>
      if r.arrays.contains("xml") {
        guard !f.contains("xml") else {
          raise BadRequest("expected XML text or bytes")
        }
        w.add_openvino_bytes(r.bytes("xml"), step?, walltime?)
      } else {
        w.add_openvino_xml(required(f, "xml"), step?, walltime?)
      }
    "add_graph" | "add_graph_def" => {
      let run_metadata = if r.arrays.contains("profile") {
        Some(r.bytes("profile"))
      } else {
        None
      }
      w.add_graph(r.bytes("graph"), run_metadata?, step?, walltime?)
    }
    _ => raise BadRequest("unknown operation")
  }
}

///|
fn metric_refs(f : Map[String, Json]) -> Map[String, String]? raise BadRequest {
  guard !f.contains("metric_tensors") || !f.contains("metric_dict") else {
    raise BadRequest("ambiguous metrics")
  }
  optional(f, "metric_tensors")
}

///|
fn parameters(r : Request) -> Map[String, @tb.HParam] raise {
  let f = r.fields
  let params : Map[String, @tb.HParam] = Map([])
  let input : Map[String, Json] = required(f, "hparam_dict")
  for key, v in input {
    params[key] = match v {
      True => Flag(true)
      False => Flag(false)
      Null => Unset
      Number(n, ..) => Number(n)
      String(s) => Text(s)
      _ => Unknown
    }
  }

  let numbers : Map[String, String] = optional(f, "number_tensors").unwrap_or(
    Map([]),
  )
  for key, name in numbers {
    params[key] = Number(r.array(name).scalar())
  }
  let callables : Map[String, String] = optional(f, "callables").unwrap_or(
    Map([]),
  )
  for k, name in callables {
    params[k] = Callable(name)
  }
  params
}

///|
fn chart_tags(input : Json?, margin : Bool) -> Array[String] raise BadRequest {
  match input {
    Some(String(s)) => [ for ch in s => ch.to_string() ]
    Some(Null) if !margin => []
    Some(Object(fields)) if !margin => fields.keys().collect()
    Some(Array(items)) => {
      let tags = []
      for item in items {
        match item {
          String(tag) => tags.push(tag)
          Null if margin => tags.push("")
          _ => raise BadRequest("invalid chart tag")
        }
      }
      tags
    }
    _ => raise BadRequest("expected chart tags")
  }
}

///|
fn chart_layout(
  f : Map[String, Json],
) -> Map[String, Map[String, @tb.Chart]] raise BadRequest {
  let input : Map[String, Map[String, Json]] = required(f, "layout")
  let layout : Map[String, Map[String, @tb.Chart]] = Map([])
  for category, charts in input {
    let result : Map[String, @tb.Chart] = Map([])
    for title, spec in charts {
      guard spec is Array([kind, raw, ..]) else {
        raise BadRequest("expected chart type and tags")
      }
      if kind is String("Margin") {
        guard chart_tags(Some(raw), true) is [mid, lo, hi] else {
          raise BadRequest("expected three margin tags")
        }
        result[title] = Margin(mid, lo, hi)
      } else {
        result[title] = Multiline(chart_tags(Some(raw), false))
      }
    }
    layout[category] = result
  }
  layout
}

///|
fn raw_histogram(f : Map[String, Json]) -> @tb.Histogram raise BadRequest {
  {
    min: required(f, "min"),
    max: required(f, "max"),
    count: required(f, "num"),
    sum: required(f, "sum"),
    sum_squares: required(f, "sum_squares"),
    limits: required(f, "bucket_limits"),
    counts: required(f, "bucket_counts"),
  }
}

///|
fn bin_options(r : Request) -> (Int32?, @tb.NumericArray?, String?) raise {
  let f = r.fields
  if r.arrays.get("edges") is Some(edges) {
    guard !f.contains("bins") && edges.shape.length() == 1 else {
      raise BadRequest("expected an edge vector without bins")
    }
    return (None, Some(edges), None)
  }
  match f.get("bins") {
    None | Some(Null) => (None, None, None)
    Some(String(name)) => (None, None, Some(name))
    Some(Array(_) as values) =>
      (None, Some(@tb.NumericArray::from_json_values(values)), None)
    _ => (optional(f, "bins"), None, None)
  }
}

///|
fn float_bin_options(r : Request) -> (Int32?, Array[Double]?, String?) raise {
  let (bins, input, estimator) = bin_options(r)
  let edges = match input {
    Some(t) => Some(t.histogram_edges())
    None => None
  }
  (bins, edges, estimator)
}

///|
fn Request::figures(self : Request) -> Array[@tb.Figure] raise BadRequest {
  let figures = []
  for i in 0..<self.arrays.length() {
    let canvas = self.array(i.to_string())
    figures.push(
      @tb.Figure::create(() => canvas, release=() => self.released += 1),
    )
  }
  figures
}
