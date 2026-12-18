///|
fn make_summary(r : Request, response : Map[String, Json]) -> Bytes raise {
  let f = r.fields
  let kind : String = required(f, "kind")
  let tag : String = optional(f, "tag").unwrap_or("default")
  let parts : Array[@tb.Summary] = match kind {
    "scalar" =>
      [
        @tb.Summary::scalar(
          input_warn=_ => (),
          tag,
          if r.arrays.contains("value") {
            r.array("value").scalar()
          } else {
            required(f, "value")
          },
          display_name?=optional(f, "display_name"),
          summary_description?=optional(f, "summary_description"),
        ),
      ]
    "text" => [@tb.Summary::text(tag, required(f, "text"))]
    "tensor" => [@tb.Summary::numeric_tensor(tag, r.array("value"))]
    "image" =>
      [
        @tb.Summary::array_image(
          input_warn=_ => r.warning_count += 1,
          tag,
          r.array("image"),
          rescale?=optional(f, "rescale"),
          dataformats=optional(f, "dataformats").unwrap_or("CHW"),
        ),
      ]
    "audio" =>
      [
        @tb.Summary::array_audio(
          tag,
          r.array("audio"),
          input_warn=_ => r.warning_count += 1,
          warn=msg => r.audio_warning = Some(msg),
          sample_rate?=optional(f, "sample_rate"),
        ),
      ]
    "video" =>
      [
        @tb.Summary::array_video(
          input_warn=_ => r.warning_count += 1,
          tag,
          r.array("video"),
          dataformats?=optional(f, "dataformats"),
          frame_rate?=optional(f, "fps"),
        ),
      ]
    "histogram_raw" => [@tb.Summary::histogram_raw(tag, raw_histogram(f))]
    "custom_scalars" => [@tb.Summary::custom_scalars(chart_layout(f))]
    "image_boxes" =>
      [
        @tb.Summary::array_image_with_boxes(
          input_warn=_ => r.warning_count += 1,
          tag,
          r.array("image"),
          rescale?=optional(f, "rescale"),
          r.array("boxes"),
          labels?=r.box_labels(),
          dataformats?=optional(f, "dataformats"),
        ),
      ]
    "make_histogram" => {
      let (bins, edge_tensor, estimator) = bin_options(r)
      let hist = r
        .array("values")
        .make_histogram(
          edge_tensor?,
          bins?,
          estimator?,
          max_bins?=optional(f, "max_bins"),
        )
      [@tb.Summary::histogram_raw(tag, hist)]
    }
    "histogram" => {
      let (bins, edges, estimator) = float_bin_options(r)
      [
        @tb.Summary::histogram(
          tag,
          r.array("values").values(),
          bins?,
          edges?,
          estimator?,
          max_bins?=optional(f, "max_bins"),
        ),
      ]
    }
    "pr_curve" =>
      [
        @tb.Summary::array_pr_curve(
          tag,
          r.array("labels"),
          r.array("predictions"),
          weights?=r.arrays.get("weights"),
          thresholds?=optional(f, "num_thresholds"),
        ),
      ]
    "pr_curve_raw" => [r.raw_pr(tag)]
    "mesh" =>
      [
        @tb.Summary::mesh_components(
          tag,
          input_warn=_ => r.warning_count += 1,
          vertices?=r.arrays.get("vertices"),
          colors?=r.arrays.get("colors"),
          faces?=r.arrays.get("faces"),
          config?=f.get("config_dict"),
        ),
      ]
    "hparams" => {
      let labels = if metric_refs(f) is Some(refs) {
        refs.keys().to_array()
      } else {
        let dict : Map[String, Json] = required(f, "metric_dict")
        dict.keys().to_array()
      }
      let (a, b, c) = @tb.Summary::hparams_labels(parameters(r), labels, input_warn=_ => {
        r.warning_count += 1
      })
      [a, b, c]
    }
    _ => raise BadRequest("unknown summary kind")
  }
  response["summary_lengths"] = Json::array(
    parts.map(s => Json::number(s.raw.length().to_double())),
  )
  if parts.length() == 1 {
    parts[0].raw
  } else {
    @tb.Summary::merge(parts).raw
  }
}

///|
fn Request::raw_pr(self : Request, tag : String) -> @tb.Summary raise {
  let thresholds : Int32? = optional(self.fields, "num_thresholds")
  let weights : &@tb.NumericSource? = self.arrays.get("weights").map(a => a)
  if self.arrays.get("rows") is Some(rows) {
    for
      key in [
        "true_positive_counts", "false_positive_counts", "true_negative_counts",
        "false_negative_counts", "precision", "recall",
      ] {
      guard !self.arrays.contains(key) else {
        raise BadRequest("pass rows or six PR components")
      }
    }
    return @tb.Summary::array_pr_curve_raw(tag, rows, thresholds?, weights?)
  }
  @tb.Summary::pr_curve_raw_components(
    tag,
    self.array("true_positive_counts"),
    self.array("false_positive_counts"),
    self.array("true_negative_counts"),
    self.array("false_negative_counts"),
    self.array("precision"),
    self.array("recall"),
    thresholds?,
    weights?,
  )
}
