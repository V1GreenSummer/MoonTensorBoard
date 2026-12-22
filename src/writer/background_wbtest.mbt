///|
async test "scoped close drains and compatibility reuse starts a fresh stream" {
  let dir = @fs.tmpdir(prefix="reopen")
  defer @fs.remove(dir, recursive=true)
  with_open(log_dir=dir, max_queue=1, purge_step=2L, filename_suffix=".test") <| w => {
    let old = w.use_metadata(step=4L)
    let path = w.path
    for i in 0..<30 {
      w.add_scalar("x", i.to_double())
    }
    w.add_scalars({ "one": 1.0 }, main_tag="g")
    w.close()
    assert_true(w.stream.closed)
    assert_true(w.children.is_empty())
    assert_eq(read_events(path).length(), 33)
    w.close()
    w.flush()
    w.add_scalar("x", 31.0)
    assert_true(w.path != path && w.path.has_suffix(".test"))
    assert_true(
      (Ok(old.reopen()) catch { e => Err(e) }) is Err(LogError::Closed),
    )
    w.close()
    assert_eq(read_events(w.path).length(), 4)
  }
}

///|
async test "async cancellation drains all accepted events" {
  let dir = @fs.tmpdir(prefix="cancel")
  defer @fs.remove(dir, recursive=true)
  let result = @async.with_timeout_opt(200, () => {
    with_open(log_dir=dir, max_queue=1) <| w => {
      for i in 0..<5 {
        w.add_scalar("x", i.to_double(), step=i.to_int64())
      }
      @async.sleep(2000)
    }
  })
  assert_true(result is None)
  assert_eq(read_events(dir + "/" + @fs.readdir(dir)[0]).length(), 6)
}

///|
async test "one-slot queue empty and saturated" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  for n in [0, 1, 100] {
    let mut path = ""
    with_writer(dir, max_queue=1) <| w => {
      path = w.path
      for i = 0; i < n; i = i + 1 {
        w.add_scalar("a", i.to_double(), step=i.to_int64())
      }
    }
    let events = read_events(path)
    assert_eq(events.length(), n + 1)
    assert_eq(events[0].file_version, Some("brain.Event:2"))
    for i = 0; i < n; i = i + 1 {
      assert_eq(events[i + 1].step, i.to_int64())
    }
  }
}
