///|
async test "standalone OpenVINO loading shares the writer's two graph layouts" {
  let dir = @fs.tmpdir(prefix="ir-loader")
  defer @fs.remove(dir, recursive=true)
  let path = dir + "/model.xml"
  @fs.write_binary(
    path, b"<net><layers><layer name='x' id='0' type='Parameter'/><layer name='y' id='1' type='Result'/></layers><edges><edge from-layer='0' to-layer='1'/></edges></net>",
  )
  let legacy = load_openvino_graph(path)
  let native = load_openvino_graph(path, tensorboardx=false)
  assert_true(legacy != native)
  for compat in [true, false] {
    let w = if compat {
      SummaryWriter::open(log_dir=dir)
    } else {
      SummaryWriter::create(dir)
    }
    w.add_openvino_graph(path)
    w.close()
    let events = read_events(w.path)
    assert_eq(
      events[1].graph_def.unwrap(),
      if compat {
        legacy
      } else {
        native
      },
    )
  }
}

///|
test "standalone ONNX GraphProto keeps the upstream output and rejects incomplete nodes" {
  let node = msg()
  node.str(1, "in")
  node.str(2, "out")
  node.str(2, "aux")
  node.str(4, "Identity")
  let g = msg()
  g.sub(1, node)
  let model = msg()
  model.sub(7, g)
  let expected = onnx_graph(model.bytes(), tensorboardx=true)
  assert_eq(parse_onnx_graph_bytes(g.bytes()), expected)
  assert_true(expected[:].find(b"out") is Some(_))
  assert_true(expected[:].find(b"aux") is None)
  for bytes in [b"\x0a\x00", b"\x0a\x07\x00"] {
    let rejected = try {
      ignore(parse_onnx_graph_bytes(bytes))
      false
    } catch {
      _ => true
    }
    assert_true(rejected)
  }
}
