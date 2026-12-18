///|
async fn main {
  let args = @env.args()
  guard args.length() >= 4 else {
    fail(
      "usage: importer LOGDIR onnx|onnx-graph|openvino|graph|figure|figures|animation|canvases|npy|scalar|histogram|histogram_raw|image|audio|video|embedding FILE [PROFILE|TAG|--tensorboardx]\nfigures FILE [FILE ...]\nanimation FILE [FPS]",
    )
  }
  let long_double : @tb.LongDoubleFormat? = if args.length() == 6 &&
    args[2] != "figures" &&
    args[2] != "animation" &&
    args[2] != "canvases" {
    match args[5] {
      "--x87" => Some(X87)
      "--binary128" => Some(Binary128)
      _ => None
    }
  } else {
    None
  }
  let array_summary = match args[2] {
    "figures"
    | "animation"
    | "histogram_raw"
    | "scalar"
    | "histogram"
    | "image"
    | "audio"
    | "video"
    | "embedding" => true
    _ => false
  }
  let w = if array_summary ||
    (
      args.length() == 5 &&
      args[4] == "--tensorboardx" &&
      (args[2] == "onnx" || args[2] == "openvino")
    ) {
    @tb.SummaryWriter::open(log_dir=args[1])
  } else {
    @tb.SummaryWriter::create(args[1])
  }
  defer w.close()
  match args[2] {
    "scalar" | "histogram" | "image" | "audio" | "video" | "embedding" => {
      let data = @tb.decode_npy(@fs.read_binary(args[3]), long_double?)
      let tag = if args.length() > 4 { args[4] } else { "default" }
      match args[2] {
        "scalar" => w.add_array_scalar(tag, data)
        "histogram" => w.add_histogram(tag, data.values())
        "image" => w.add_array_image(tag, data)
        "audio" => w.add_array_audio(tag, data)
        "video" => w.add_array_video(tag, data)
        _ => {
          let label_img = if args.length() == 6 && long_double is None {
            Some(@tb.decode_npy(@fs.read_binary(args[5])))
          } else {
            None
          }
          w.add_array_embedding(tag, data, label_img?)
        }
      }
    }
    "histogram_raw" => {
      let h : RawHistogram = @json.from_json(
        @json.parse(@fs.read_text(args[3])),
      )
      let tag = if args.length() > 4 { args[4] } else { "default" }
      w.add_histogram_raw(tag, {
        min: h.min,
        max: h.max,
        count: h.num,
        sum: h.sum,
        sum_squares: h.sum_squares,
        limits: h.bucket_limits,
        counts: h.bucket_counts,
      })
    }
    "figures" => {
      let figures = []
      for i in 3..<args.length() {
        figures.push(@codec.read_figure(args[i]))
      }
      if figures.length() == 1 {
        w.add_figure("figure", figures[0])
      } else {
        w.add_figures("figure", figures)
      }
    }
    "animation" => {
      let clip = @codec.decode_animation(@fs.read_binary(args[3]))
      let fps = if args.length() == 5 {
        @string.parse_double(args[4])
      } else {
        let delay = clip.delays_ms[0]
        guard args.length() == 4 &&
          delay > 0 &&
          clip.delays_ms.all(t => t == delay) else {
          fail("supply an explicit FPS for variable or missing frame delays")
        }
        1000.0 / delay.to_double()
      }
      w.add_array_video(
        "video",
        clip.video,
        dataformats="NTHWC",
        frame_rate=fps,
      )
    }
    "canvases" => {
      let figures = []
      for i = 3; i < args.length(); i = i + 1 {
        let canvas = @tb.decode_npy(@fs.read_binary(args[i]))
        figures.push(@tb.Figure::create(() => canvas))
      }
      w.add_figures("figure", figures)
    }
    "npy" => {
      let data = @tb.decode_npy(@fs.read_binary(args[3]), long_double?)
      w.add_numeric_tensor(
        if args.length() > 4 {
          args[4]
        } else {
          "array"
        },
        data,
      )
    }
    "onnx-graph" =>
      w.add_graph(@tb.parse_onnx_graph_bytes(@fs.read_binary(args[3])))
    "onnx" => w.add_onnx_graph(args[3])
    "openvino" => w.add_openvino_graph(args[3])
    "graph" => {
      let run_metadata = if args.length() > 4 {
        Some(@fs.read_binary(args[4]))
      } else {
        None
      }
      w.add_graph(@fs.read_binary(args[3]), run_metadata?)
    }
    "figure" => {
      let step = if args.length() > 5 {
        @string.parse_int64(args[5])
      } else {
        0L
      }
      let walltime = if args.length() > 6 {
        @string.parse_double(args[6])
      } else {
        @env.now().to_double() / 1000.0
      }
      w.add_figure(
        if args.length() > 4 {
          args[4]
        } else {
          "figure"
        },
        @fs.read_binary(args[3]),
        step~,
        walltime~,
      )
    }
    _ => fail("unknown import format")
  }
  w.flush()
  println(w.path)
}

///|
#derive(FromJson)
priv struct RawHistogram {
  min : Double
  max : Double
  num : Double
  sum : Double
  sum_squares : Double
  bucket_limits : Array[Double]
  bucket_counts : Array[Double]
}
