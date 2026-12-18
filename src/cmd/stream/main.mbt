///|
/// Each frame has two little-endian u32 lengths, JSON, then the packed
/// tensor buffers. Consume the whole frame before reporting semantic errors.
fn frame_size(b : Bytes, offset : Int32, limit : Int32) -> Int32 raise {
  let n = b[offset].to_int() |
    (b[offset + 1].to_int() << 8) |
    (b[offset + 2].to_int() << 16) |
    (b[offset + 3].to_int() << 24)
  guard n >= 0 && n <= limit else { fail("invalid stream frame length") }
  n
}

///|
async fn reply(response : Json) -> Unit {
  @stdio.stdout.write(@utf8.encode(response.stringify() + "\n"))
}

///|
async fn main {
  run_stream() catch {
    @tb.RemoteError::StagedWriteFailed(dir, cause) => {
      let message : Json = { "staging_directory": Json::string(dir) }
      @stdio.stderr.write(@utf8.encode(message.stringify() + "\n"))
      raise @tb.RemoteError::StagedWriteFailed(dir, cause)
    }
    err => raise err
  }
}

///|
async fn run_stream() -> Unit {
  let args = @env.args()
  guard args.length() == 2 || args.length() == 3 else {
    fail("usage: stream LOGDIR [OPTIONS_JSON]")
  }
  let config : Map[String, Json] = if args.length() == 3 {
    @json.from_json(
      @json.parse(
        args[2],
        reject_duplicate_keys=true,
        preserve_number_repr=true,
      ),
    )
  } else {
    Map([])
  }
  let mode : String = optional(config, "writer").unwrap_or("summary")
  for key, _ in config {
    match key {
      "writer" => ()
      "overwrite" if mode == "record" || mode == "object" => ()
      "filename_suffix" if mode != "record" &&
        mode != "object" &&
        mode != "projector" => ()
      "max_queue" | "flush_secs" if mode == "summary" ||
        mode == "global" ||
        mode == "event_file" => ()
      "purge_step" | "write_to_disk" | "comment" if mode == "summary" ||
        mode == "global" => ()
      "coalesce_process" if mode == "global" => ()
      _ => fail("unknown writer option")
    }
  }
  match mode {
    "projector" => {
      @tb.with_projector(args[1]) <| p => {
        serve() <| ((request, _response) => {
          let f = request.fields
          match request.op {
            "make_mat" => p.make_mat(request.array("mat"))
            "make_sprite" => p.make_sprite(request.array("label_img"))
            "make_tsv" =>
              p.make_metadata_tsv(
                @tb.ProjectorMetadata::from_json(
                  required(f, "metadata"),
                  header?=optional(f, "metadata_header"),
                ),
              )
            "append_pbtxt" => {
              let dimensions = match request.arrays.get("label_img") {
                Some(a) => {
                  guard a.shape is [_, _, h, w] else {
                    raise BadRequest("expected NCHW label images")
                  }
                  Some((w, h))
                }
                None => optional(f, "dimensions")
              }
              p.append_pbtxt(
                required(f, "subdir"),
                required(f, "tag"),
                coordinate?=scalar_coordinate(f, "global_step"),
                metadata?=optional(f, "metadata"),
                dimensions?,
              )
            }
            "shutdown" | "close" | "flush" => ()
            _ => raise BadRequest("expected projector operation")
          }
          b""
        })
      }
      return
    }
    "global" => {
      @async.with_task_group() <| group => {
        let g = @tb.GlobalSummaryWriter::start(
          group,
          log_dir=args[1],
          max_queue?=optional(config, "max_queue"),
          flush_secs?=optional(config, "flush_secs"),
          coalesce_process?=optional(config, "coalesce_process"),
          comment?=optional(config, "comment"),
          filename_suffix?=optional(config, "filename_suffix"),
          write_to_disk?=optional(config, "write_to_disk"),
          purge_step?=step_number(config, key="purge_step"),
        )
        serve() <| ((request, response) => {
          let f = request.fields
          guard step_number(f) is None else {
            raise BadRequest("global writer assigns steps")
          }
          let tag : String = optional(f, "tag").unwrap_or("default")
          let walltime : Double? = optional(f, "walltime")
          match request.op {
            "add_scalar" =>
              if request.arrays.contains("value") {
                // parse_request already counted non-finite scalar inputs.
                g.add_array_scalar(tag, request.array("value"), walltime?, input_warn=_ => {
                  ()
                })
              } else {
                g.add_scalar(tag, required(f, "value"), walltime?, input_warn=_ => {
                  request.warning_count += 1
                })
              }
            "add_image" =>
              g.add_array_image(
                input_warn=_ => request.warning_count += 1,
                tag,
                request.array("image"),
                dataformats?=optional(f, "dataformats"),
                walltime?,
              )
            "add_text" => g.add_text(tag, required(f, "text"), walltime?)
            "get_logdir" => ()
            "flush" => g.file_writer.flush()
            "close" | "shutdown" => g.close()
            _ => raise BadRequest("unknown GlobalSummaryWriter operation")
          }
          response["logdir"] = Json::string(g.file_writer.get_logdir())
          b""
        })
      }
      return
    }
    "events" => {
      let w = @tb.EventsWriter::create(
        args[1],
        filename_suffix?=optional(config, "filename_suffix"),
      )
      defer ignore(w.close())
      let mut closed = false
      serve() <| ((request, response) => {
        match request.op {
          "write_event" if !closed => w.write_event(request.event())
          "flush" => ignore(w.flush())
          "close" | "shutdown" => {
            ignore(w.close())
            closed = true
          }
          "state" => ()
          _ => raise BadRequest("expected an open EventsWriter operation")
        }
        response["path"] = Json::string(w.path)
        response["open"] = Json::boolean(!closed)
        b""
      })
      return
    }
    "event_file" => {
      @tb.with_event_file_writer(
        args[1],
        max_queue_size?=optional(config, "max_queue"),
        flush_secs?=optional(config, "flush_secs"),
        filename_suffix?=optional(config, "filename_suffix"),
      ) <| w => {
        serve() <| ((request, response) => {
          match request.op {
            "add_event" => w.add_event(request.event())
            "flush" => w.flush()
            "close" | "shutdown" => w.close()
            "reopen" => w.reopen()
            "get_logdir" | "state" => ()
            _ => raise BadRequest("unknown EventFileWriter operation")
          }
          response["path"] = Json::string(w.path)
          response["logdir"] = Json::string(w.get_logdir())
          response["open"] = Json::boolean(w.is_open())
          b""
        })
      }
      return
    }
    "object" => {
      @tb.with_object_writer(args[1], overwrite?=optional(config, "overwrite")) <| w => {
        let mut closed = false
        let (bucket, key) = w.bucket_and_path()
        serve() <| ((request, response) => {
          match request.op {
            "write" if !closed => w.write(request.bytes("data"))
            "flush" => w.flush()
            "close" | "shutdown" => {
              w.close()
              closed = true
            }
            "state" | "bucket_and_path" => ()
            _ => raise BadRequest("expected an open raw writer")
          }
          response["bucket"] = Json::string(bucket)
          response["key"] = Json::string(key)
          response["open"] = Json::boolean(!closed)
          b""
        })
      }
      return
    }
    "record" => {
      @tb.with_record_writer(args[1], overwrite?=optional(config, "overwrite")) <| w => {
        let mut closed = false
        serve() <| ((request, response) => {
          match request.op {
            "write" if !closed => w.write(request.bytes("data"))
            "flush" => w.flush()
            "close" | "shutdown" => {
              w.close()
              closed = true
            }
            "state" => ()
            _ => raise BadRequest("expected an open RecordWriter operation")
          }
          response["path"] = Json::string(args[1])
          response["open"] = Json::boolean(!closed)
          b""
        })
      }
      return
    }
    "summary" => ()
    _ => fail("unknown writer")
  }
  @async.with_task_group() <| group => {
    let writer = @tb.SummaryWriter::start(
      group,
      log_dir=args[1],
      max_queue?=optional(config, "max_queue"),
      flush_secs?=optional(config, "flush_secs"),
      filename_suffix?=optional(config, "filename_suffix"),
      purge_step?=step_number(config, key="purge_step"),
      write_to_disk?=optional(config, "write_to_disk"),
      comment?=optional(config, "comment"),
    )
    let mut view = writer
    serve() <| ((request, response) => {
      match request.op {
        "make_summary" => make_summary(request, response)
        "convert_to_hwc" =>
          @tb.convert_to_hwc(
            request.array("value"),
            required(request.fields, "dataformats"),
          ).to_npy()
        "convert_to_ntchw" =>
          @tb.convert_to_ntchw(
            request.array("value"),
            required(request.fields, "dataformats"),
          ).to_npy()
        "prepare_video" => @tb.prepare_video(request.array("value")).to_npy()
        "make_grid" =>
          @tb.make_grid(
            request.array("value"),
            ncols?=optional(request.fields, "ncols"),
          ).to_npy()
        "figure_to_image" => {
          let figures = request.figures()
          let close : Bool = optional(request.fields, "close").unwrap_or(
            !request.fields.contains("close"),
          )
          let batch : Bool = optional(request.fields, "batch").unwrap_or(
            figures.length() != 1,
          )
          if batch {
            @tb.figures_to_images(figures, close~).to_npy()
          } else {
            guard figures.length() == 1 else {
              raise BadRequest("expected a single figure")
            }
            @tb.figure_to_image(figures[0], close~).to_npy()
          }
        }
        "crc32c" => {
          let raw = request.bytes("data")
          let initial : UInt32 = optional(request.fields, "initial").unwrap_or(
            0U,
          )
          response["crc32c"] = Json::number(
            @tb.crc_finalize(@tb.crc_update(initial, raw)).to_double(),
          )
          response["masked_crc32c"] = Json::number(
            @tb.masked_crc32c(raw).to_double(),
          )
          b""
        }
        "make_valid_tf_name" => {
          response["name"] = Json::string(
            @tb.make_valid_tf_name(required(request.fields, "name")),
          )
          b""
        }
        "compute_curve" =>
          @tb.compute_curve(
            request.array("labels"),
            request.array("predictions"),
            num_thresholds?=optional(request.fields, "num_thresholds"),
            weights?=request.arrays.get("weights"),
          ).to_npy()
        "make_image" =>
          @tb.make_image(
            request.array("image"),
            rescale?=optional(request.fields, "rescale"),
            rois?=request.arrays.get("boxes"),
            labels?=request.box_labels(),
          ).to_bytes()
        "make_video" =>
          @tb.make_video(
            request.array("video"),
            fps?=optional(request.fields, "fps"),
          ).to_bytes()
        "draw_boxes" =>
          @tb.draw_boxes(
            request.array("image"),
            request.array("boxes"),
            labels?=request.box_labels(),
          ).to_npy()
        "make_np" => {
          let a = if request.arrays.contains("value") {
            request.array("value")
          } else {
            @tb.make_np(
              @tb.NumericArray::from_json_values(
                required(request.fields, "value"),
              ),
              warn=_ => request.warning_count += 1,
            )
          }
          a.to_npy()
        }
        "get_logdir" => {
          response["logdir"] = Json::string(writer.get_logdir())
          b""
        }
        "prepare_scalars_export" => {
          let (receipt, text) = writer.prepare_scalars_export()
          response["receipt"] = Json::string(receipt.to_string())
          response["text"] = Json::string(text)
          b""
        }
        "commit_scalars_export" => {
          guard step_number(request.fields, key="receipt") is Some(receipt) else {
            raise BadRequest("missing scalar export receipt")
          }
          writer.commit_scalars_export(receipt)
          b""
        }
        "export_scalars_to_json" => {
          let text : Bool = optional(request.fields, "as_text").unwrap_or(false)
          if text {
            response["text"] = Json::string(writer.take_scalars_text())
          } else {
            response["scalars"] = writer.take_scalars_json()
          }
          b""
        }
        "use_metadata" => {
          let step = summary_step(request.fields)
          let walltime = summary_time(request.fields)
          writer.reopen()
          view = view.use_metadata(step?, walltime?)
          b""
        }
        "clear_metadata" => {
          view = writer
          b""
        }
        "close" | "shutdown" | "reopen" => {
          view = writer
          dispatch(writer, request)
          b""
        }
        _ => {
          dispatch(view, request)
          b""
        }
      }
    })
  }
}

///|
async fn serve(handler : async (Request, Map[String, Json]) -> Bytes) -> Unit {
  while @stdio.stdin.peek() is Some(_) {
    let prefix = @stdio.stdin.read_exactly(8)
    let h = frame_size(prefix, 0, 1048576)
    let n = frame_size(prefix, 4, 536870912)
    let header = @stdio.stdin.read_exactly(h)
    let body = if n == 0 { b"" } else { @stdio.stdin.read_exactly(n) }
    let mut active : Request? = None
    let outcome = try {
      let request = parse_request(header, body)
      active = Some(request)
      let response : Map[String, Json] = { "ok": Json::boolean(true) }
      let output = handler(request, response)
      if request.op == "make_image" || request.op == "make_video" {
        response["image_length"] = Json::number(output.length().to_double())
      } else if !output.is_empty() && request.op != "make_summary" {
        response["npy_length"] = Json::number(output.length().to_double())
      }
      request.attach_warnings(response)
      if request.op == "add_figure" || request.op == "figure_to_image" {
        response["close"] = Json::boolean(request.released > 0)
      }
      (request.op == "shutdown", Json::object(response), output)
    } catch {
      @os_error.OsError(AlreadyExists | NotDirectory, ..) if active is Some(r) &&
        r.op == "add_hparams" =>
        (false, error_reply("trial path is not a directory", active), b"")
      @os_error.OsError(AlreadyExists | NotDirectory, ..) if active is Some(r) &&
        r.op == "add_scalars" =>
        (false, error_reply("series path is not a directory", active), b"")
      @tb.LogError::Invalid(reason) | BadRequest(reason) =>
        (false, error_reply(reason, active), b"")
      @tb.LogError::Corrupt(reason) => (false, error_reply(reason, active), b"")
      e => raise e
    }
    reply(outcome.1)
    if !outcome.2.is_empty() {
      @stdio.stdout.write(outcome.2)
    }
    if outcome.0 {
      break
    }
  }
}

///|
fn error_reply(message : String, request : Request?) -> Json {
  let fields : Map[String, Json] = {
    "ok": Json::boolean(false),
    "error": Json::string(message),
  }
  if request is Some(r) && (r.op == "add_figure" || r.op == "figure_to_image") {
    fields["close_count"] = Json::number(r.released.to_double())
  }
  if request is Some(r) {
    r.attach_warnings(fields)
  }
  Json::object(fields)
}

///|
fn Request::attach_warnings(
  request : Request,
  response : Map[String, Json],
) -> Unit {
  if !request.notices.is_empty() {
    response["notices"] = Json::array(
      request.notices.map(msg => Json::string(msg)),
    )
  }
  if request.audio_warning is Some(msg) {
    response["audio_warning"] = Json::string(msg)
  }
  if request.label_warning is Some(msg) {
    response["label_warning"] = Json::string(msg)
  }
  if request.warning_count > 0 {
    if request.warning_count > 1 {
      response["warning_count"] = Json::number(
        request.warning_count.to_double(),
      )
    }
    response["warning"] = Json::string("NaN or Inf found in input tensor.")
  }
}
