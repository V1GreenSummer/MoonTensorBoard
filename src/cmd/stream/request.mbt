///|
priv suberror BadRequest {
  BadRequest(String)
}

///|
priv struct Request {
  op : String
  fields : Map[String, Json]
  arrays : Map[String, @tb.NumericArray]
  notices : Array[String]
  mut audio_warning : String?
  mut label_warning : String?
  mut warning_count : Int32
  mut released : Int32
}

///|
fn[T : FromJson] optional(
  fields : Map[String, Json],
  key : String,
) -> T? raise BadRequest {
  match fields.get(key) {
    Some(Null) | None => None
    Some(value) =>
      Some(
        @json.from_json(value) catch {
          _ => raise BadRequest("invalid field " + key)
        },
      )
  }
}

///|
fn[T : FromJson] required(
  fields : Map[String, Json],
  key : String,
) -> T raise BadRequest {
  guard optional(fields, key) is Some(value) else {
    raise BadRequest("missing field " + key)
  }
  value
}

///|
fn Request::array(
  self : Request,
  key : String,
) -> @tb.NumericArray raise BadRequest {
  guard self.arrays.get(key) is Some(a) else {
    raise BadRequest("missing tensor " + key)
  }
  a
}

///|
fn parse_request(header : Bytes, body : Bytes) -> Request raise {
  let json = @json.parse(
    @utf8.decode(header),
    reject_duplicate_keys=true,
    preserve_number_repr=true,
  ) catch {
    _ => raise BadRequest("invalid JSON header")
  }
  guard json is Object(fields) else { raise BadRequest("expected JSON object") }
  let op : String = required(fields, "op")
  let request : Request = {
    op,
    fields,
    arrays: Map([]),
    warning_count: 0,
    notices: [],
    audio_warning: None,
    label_warning: None,
    released: 0,
  }
  let tensors : Array[Map[String, Json]] = optional(fields, "tensors").unwrap_or([],
  )
  let mut offset = 0
  for item in tensors {
    let name : String = required(item, "name")
    let length : Int32 = required(item, "length")
    guard (!name.is_empty() || op == "add_scalars") &&
      !request.arrays.contains(name) &&
      length >= 0 &&
      length <= body.length() - offset else {
      raise BadRequest("invalid tensor slice")
    }
    let raw = if length == body.length() {
      body
    } else {
      body[offset:offset + length].to_owned()
    }
    offset += length
    let dtype : Int32? = optional(item, "dtype")
    let data = match dtype {
      Some(dtype) =>
        @tb.NumericArray::from_bytes(dtype, required(item, "shape"), raw)
      None => {
        let abi : String? = optional(item, "long_double")
        let long_double : @tb.LongDoubleFormat? = match abi {
          None => None
          Some("x87") => Some(X87)
          Some("binary128") => Some(Binary128)
          _ => raise BadRequest("unknown long double format")
        }
        @tb.decode_npy(raw, long_double?)
      }
    }
    request.arrays[name] = match op {
      // The PR writer checks labels and predictions itself. Standalone
      // summaries, raw rows and compute_curve never call make_np.
      "add_scalars" | "add_hparams" | "add_pr_curve" | "compute_curve" => data
      "make_summary" if fields.get("kind") is Some(String("hparams")) => data
      "make_summary" if fields.get("kind") is Some(String("make_histogram")) =>
        data
      "make_summary" if fields.get("kind") is Some(String("pr_curve")) => data
      "add_image"
      | "add_images"
      | "add_video"
      | "add_image_with_boxes"
      | "make_image"
      | "make_video"
      | "draw_boxes" => data
      "make_summary" if fields.get("kind")
        is Some(String("image" | "image_boxes" | "video")) => data
      "add_embedding" => data
      "add_mesh" => data
      "make_summary" if fields.get("kind") is Some(String("mesh")) => data
      "add_audio" => data
      "make_summary" if fields.get("kind") is Some(String("audio")) => data
      "add_pr_curve_raw" => data
      "make_summary" if fields.get("kind") is Some(String("pr_curve_raw")) =>
        data
      "add_histogram" | "make_summary" if name == "edges" => data
      "convert_to_hwc"
      | "convert_to_ntchw"
      | "make_grid"
      | "prepare_video"
      | "figure_to_image" => data
      _ => @tb.make_np(data, warn=_ => request.warning_count += 1)
    }
  }
  guard offset == body.length() else {
    raise BadRequest("unused payload bytes")
  }
  request
}

///|
fn step_number(
  fields : Map[String, Json],
  key~ : String = "global_step",
) -> Int64? raise BadRequest {
  let s = match fields.get(key) {
    None | Some(Null) => return None
    Some(String(s)) | Some(Number(_, repr=Some(s))) => s
    _ => raise BadRequest("expected integer " + key)
  }
  Some(@string.parse_int64(s) catch { _ => raise BadRequest("invalid " + key) })
}

///|
fn Request::bytes(self : Request, key : String) -> Bytes raise BadRequest {
  let a = self.array(key)
  guard a.dtype == 4 && a.shape.length() == 1 else {
    raise BadRequest("expected uint8 byte vector")
  }
  a.data
}

///|
fn Request::event(self : Request, summary~ : Bool = false) -> @tb.Event raise {
  let f = self.fields
  if self.arrays.contains("event") {
    guard !f.contains("kind") else {
      raise BadRequest("event and kind are mutually exclusive")
    }
    return @tb.decode_event(self.bytes("event"))
  }
  let kind : String = required(f, "kind")
  let what : @tb.EventData? = match kind {
    "empty" => None
    "file_version" => Some(FileVersion(required(f, "file_version")))
    "graph_def" => Some(GraphDef(self.bytes("graph_def")))
    "summary" => Some(Summary(self.bytes("summary")))
    "log_message" =>
      Some(
        LogMessage(
          level=optional(f, "level").unwrap_or(0),
          message=optional(f, "message").unwrap_or(""),
        ),
      )
    "session_log" =>
      Some(
        SessionLog(
          status=optional(f, "status").unwrap_or(0),
          checkpoint_path=optional(f, "checkpoint_path").unwrap_or(""),
          msg=optional(f, "msg").unwrap_or(""),
        ),
      )
    "tagged_run_metadata" =>
      Some(
        TaggedRunMetadata(
          tag=optional(f, "tag").unwrap_or(""),
          run_metadata=if self.arrays.contains("run_metadata") {
            self.bytes("run_metadata")
          } else {
            b""
          },
        ),
      )
    "meta_graph_def" => Some(MetaGraphDef(self.bytes("meta_graph_def")))
    _ => raise BadRequest("unknown event kind")
  }
  @tb.Event::new(
    what?,
    step=(if summary { summary_step(f) } else { step_number(f) }).unwrap_or(0L),
    walltime=(if summary { summary_time(f) } else { optional(f, "walltime") }).unwrap_or(
      0.0,
    ),
  )
}

///|
/// Standalone helpers index a string like a Python sequence of characters.
/// Only the writer treats a single string as one complete label.
fn Request::box_labels(self : Request) -> Array[String]? raise BadRequest {
  match self.fields.get("labels") {
    Some(String(name)) => Some(name.iter().map(c => c.to_string()).collect())
    _ => optional(self.fields, "labels")
  }
}

///|
fn scalar_coordinate(
  f : Map[String, Json],
  key : String,
) -> @tb.ScalarCoordinate? raise BadRequest {
  match f.get(key) {
    None | Some(Null) => None
    Some(True) => Some(Boolean(true))
    Some(False) => Some(Boolean(false))
    Some(Number(_, repr=Some(raw))) if !raw.contains(".") &&
      !raw.contains("e") &&
      !raw.contains("E") =>
      Some(
        Integer(
          @string.parse_int64(raw[:]) catch {
            _ => raise BadRequest("invalid " + key)
          },
        ),
      )
    Some(Number(n, ..)) => Some(Floating(n))
    Some(String(_)) if key == "global_step" =>
      step_number(f).map(n => @tb.ScalarCoordinate::Integer(n))
    _ => raise BadRequest("invalid " + key)
  }
}

///|
/// FileWriter.add_event applies int(step) before writing the protobuf.
/// Keep raw event fields, sizes, and receipt identifiers integer-only.
fn summary_step(f : Map[String, Json]) -> Int64? raise {
  match scalar_coordinate(f, "global_step") {
    Some(value) => Some(value.event_step())
    None => None
  }
}

///|
fn summary_time(f : Map[String, Json]) -> Double? raise BadRequest {
  match f.get("walltime") {
    Some(True) => Some(1.0)
    Some(False) => Some(0.0)
    _ => optional(f, "walltime")
  }
}
