///|
priv struct BrokenProfile {
  id : Int32
}

///|
impl @protobuf.Write for BrokenProfile with fn write(self, writer) {
  @protobuf.write_varint(writer, 26UL)
  fail("incomplete profile " + self.id.to_string())
}

///|
async test "failed profile serialization leaves no graph in the stream" {
  let dir = @fs.tmpdir(prefix="profile")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::open(log_dir=dir)
  defer w.close()
  let graph : @proto.GraphDef = Default::default()
  try w.add_graph_proto(graph, run_metadata=BrokenProfile::{ id: 1, }) catch {
    LogError::Invalid(_) => ()
    other => raise other
  } noraise {
    _ => fail("accepted incomplete profile")
  }
  w.add_graph_proto(graph, walltime=1.0)
  let records = read_events(w.path)
  assert_eq(records.length(), 2)
  assert_eq(records[1].graph_def, Some(b""))
}

///|
async test "typed Event headers follow writer metadata and snapshot nested values" {
  let dir = @fs.tmpdir(prefix="header")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::open(log_dir=dir)
  defer w.close()
  let v : @proto.Summary_Value = Default::default()
  v.tag = "x"
  v.value = SimpleValue(0.0F)
  let e : @proto.Event = {
    step: 8L,
    wall_time: 12.0,
    what: Summary({ value: [v], }),
  }
  let view = w.use_metadata(step=9L, walltime=5.0)
  view.add_event_proto(e)
  assert_eq(e.step, 9L)
  assert_eq(e.wall_time, 5.0)
  v.tag = "y"
  view.add_event_proto(e, step=0L, walltime=0.0)
  let records = read_events(w.path)
  assert_eq(records[1].values[0].tag, "x")
  assert_eq(records[2].values[0].tag, "y")
  assert_eq(records[2].step, 0L)
  assert_eq(records[2].wall_time, 0.0)
}

///|
async test "low level writers retain generated Event headers" {
  let dir = @fs.tmpdir(prefix="generated")
  defer @fs.remove(dir, recursive=true)
  let e : @proto.Event = {
    step: -1L,
    wall_time: 2.5,
    what: MetaGraphDef(b"payload"),
  }
  let w = EventsWriter::create(dir + "/events")
  w.write_event_proto(e)
  ignore(w.close())
  let raw = read_events(w.path)[1].raw
  assert_true(@proto.Event::read(@protobuf.BytesReader::from_bytes(raw)) == e)
  with_event_file_writer(dir) <| q => {
    q.add_event_proto(e)
    q.flush()
    assert_eq(read_events(q.path)[1].raw, raw)
  }
}
