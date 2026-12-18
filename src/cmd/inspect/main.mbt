///|
async fn main {
  let args = @env.args()
  let query = parse_query(args)
  let reader = @tb.EventReader::open(args[1])
  defer reader.close()
  if query.csv {
    println("step,tag,value,wall_time")
  }
  while reader.next() is Some(e) {
    if !query.includes(e.step) {
      continue
    }
    if !query.csv {
      print_header(e, query.tag)
    }
    for v in e.values {
      if query.tag is Some(tag) && tag != v.tag {
        continue
      }
      if query.csv {
        if v.payload is Scalar(value) {
          println("\{e.step},\{csv_tag(v.tag)},\{value},\{e.wall_time}")
        }
        continue
      }
      let desc = match v.payload {
        Scalar(s) => "scalar \{s}"
        Distribution(h) =>
          "histogram count=\{h.count} min=\{h.min} max=\{h.max}"
        Image(width~, height~, channels~, ..) =>
          "image \{width}x\{height}x\{channels}"
        Audio(rate~, channels~, frames~, ..) =>
          "audio \{rate}Hz \{channels}ch \{frames} frames"
        Tensor(t) =>
          "tensor dtype=\{t.dtype} shape=\{t.shape.map(n => n.to_string()).join(",")} \{v.plugin_name}"
        Metadata => "metadata \{v.plugin_name}"
      }
      println("\{e.step}\t\{v.tag}\t\{desc}")
    }
  }
}

///|
fn print_header(e : @tb.Event, filter : String?) -> Unit {
  if e.what is Some(TaggedRunMetadata(tag~, run_metadata~)) {
    if filter is None || filter == Some(tag) {
      println("\{e.step}\t\{tag} metadata \{run_metadata.length()} bytes")
    }
  }
  if filter is Some(_) {
    return
  }
  if e.file_version is Some(version) {
    println(version)
  }
  if e.graph_def is Some(graph) {
    println("graph \{graph.length()} bytes")
  }
  match e.what {
    Some(LogMessage(level~, message~)) =>
      println("\{e.step}\tlog \{level} \{message}")
    Some(SessionLog(status~, checkpoint_path~, msg~)) =>
      println("\{e.step}\tsession \{status} \{checkpoint_path} \{msg}")
    Some(MetaGraphDef(b)) =>
      println("\{e.step}\tmeta graph \{b.length()} bytes")
    _ => ()
  }
}
