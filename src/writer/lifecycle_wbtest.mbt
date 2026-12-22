///|
async test "metadata views, reopen and purge" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::create(dir, filename_suffix=".test", purge_step=5L)
  defer w.close()
  let a = w.use_metadata(step=7L, walltime=10.5)
  a.add_scalar(
    "/loss value",
    1.0,
    display_name="Loss",
    summary_description="training",
  )
  a.add_scalar("loss", 0.75, step=10L)
  a.add_scalars({ "A": 1.0 }, main_tag="metric")
  w.add_scalar("z", 0.0)
  w.flush()
  let path = w.path
  assert_true(path.has_suffix(".test"))
  let es = read_events(path)
  assert_eq(es.length(), 6)
  assert_eq(es[1].step, 5L)
  assert_eq(es[2].step, 5L)
  assert_eq(es[3].step, 7L)
  assert_eq(es[3].wall_time, 10.5)
  assert_eq(es[3].values[0].tag, "loss_value")
  assert_eq(es[3].values[0].display_name, "Loss")
  assert_eq(es[3].values[0].summary_description, "training")
  assert_eq(es[4].step, 10L)
  assert_eq(es[5].step, 0L)
  w.close()
  w.flush()
  w.reopen()
  assert_not_eq(path, w.path)
  w.add_scalar("again", 1.0)
  assert_eq(read_events(w.path).length(), 2)
}

///|
async test "background bounded queue flush barrier and drain" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let mut path = ""
  with_writer(dir, max_queue=2, flush_secs=1) <| w => {
    path = w.path
    for i = 0; i < 100; i = i + 1 {
      w.add_scalar("q", i.to_double(), step=i.to_int64())
    }
    w.flush()
    assert_eq(read_events(path).length(), 101)
    w.add_text("last", "ok")
  }
  assert_eq(read_events(path).length(), 102)
}

///|
async test "raw record contains no implicit header" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let path = dir + "/raw"
  let r = RecordWriter::create(path)
  defer r.close()
  r.write(b"123")
  r.flush()
  assert_eq(@fs.read_binary(path), frame(b"123"))
}

///|
async test "FileWriter accepts raw events with explicit overrides" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let w = FileWriter::open(log_dir=dir)
  defer w.close()
  let first = w.path
  w.close()
  w.add_event(event_header(1L, 1.0).bytes(), step=9L, walltime=10.0)
  assert_not_eq(first, w.path)
  let event = read_events(w.path)[1]
  assert_eq(event.step, 9L)
  assert_eq(event.wall_time, 10.0)
  w.add_hparams({ "x": Number(0.5) }, { "loss": 1.0 })
  assert_eq(@fs.readdir(dir).length(), 3)
}

///|
test "invalid graph inputs" {
  assert_true(
    (Ok(onnx_graph(b"")) catch { e => Err(e) }) is Err(LogError::Invalid(_)),
  )
  assert_true(
    (Ok(openvino_graph("<layers><layer id='42'></layers>")) catch {
      e => Err(e)
    })
    is Err(LogError::Invalid(_)),
  )
}

///|
async test "open mode distinguishes absent step and explicit zero" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::open(log_dir=dir)
  defer w.close()
  w.add_scalars({ "x": 1.0 }, main_tag="group", walltime=2.0)
  w.add_scalars({ "x": 2.0 }, main_tag="group", walltime=3.0, step=0L)
  let path = dir + "/history.json"
  w.export_scalars_to_json(path)
  assert_true(@fs.read_text(path).contains("[[2.0, null, 1.0], [3.0, 0, 2.0]]"))
  assert_true(
    (Ok(w.add_audio("bad", [0.0, 0.0, 0.0], channels=3)) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
  w.add_audio("stereo", [0.0, 0.0], channels=2)
  assert_eq(read_events(w.path).length(), 2)
}
