///|
async test "event file close discards later writes until explicit reopen" {
  let dir = @fs.tmpdir(prefix="event-life")
  defer @fs.remove(dir, recursive=true)
  with_event_file_writer(dir, max_queue_size=1, filename_suffix=".suffix") <| w => {
    assert_true(w.is_open())
    assert_eq(w.get_logdir(), dir)
    let first = w.path
    w.reopen()
    assert_eq(first, w.path)
    let event = decode_event(event_header(9007199254740993L, 0.25).bytes())
    w.add_event(event)
    w.flush()
    assert_eq(read_events(first)[1].raw, event.raw)
    w.add_serialized_event(event.raw)
    w.close()
    assert_false(w.is_open())
    w.add_event(event)
    w.flush()
    w.close()
    assert_eq(read_events(first).length(), 3)
    w.reopen()
    assert_true(w.is_open() && w.path != first && w.path.has_suffix(".suffix"))
    w.add_event(event)
    w.flush()
    assert_eq(read_events(w.path).length(), 2)
  }
}

///|
async test "multiple producers share one bounded event queue" {
  let dir = @fs.tmpdir(prefix="event-producers")
  defer @fs.remove(dir, recursive=true)
  with_event_file_writer(dir, max_queue_size=1, flush_secs=0) <| w => {
    @async.with_task_group() <| group => {
      for i in 0..<4 {
        group.spawn_bg() <| () => {
          for j in 0..<10 {
            w.add_serialized_event(
              event_header((i * 10 + j).to_int64(), 1.0).bytes(),
            )
          }
        }
      }
    }
    w.close()
    let events = read_events(w.path)
    let steps = Array::makei(events.length() - 1, i => events[i + 1].step)
    steps.sort()
    assert_eq(steps, Array::makei(40, i => i.to_int64()))
  }
}

///|
async test "queued oversized payload retains the final checksum until flush" {
  let dir = @fs.tmpdir(prefix="spill")
  defer @fs.remove(dir, recursive=true)
  with_event_file_writer(dir, max_queue_size=1, flush_secs=120) <| w => {
    let event = event_header(7L, 1.5)
    event.blob(4, Bytes::make(65536, 42))
    let payload = event.bytes()
    w.add_serialized_event(payload)
    for _ in 0..<100 {
      if @fs.file_size(w.path) >= payload.length().to_int64() {
        break
      }
      @async.sleep(10)
    }
    let before = @fs.read_binary(w.path)
    let header_size = frame(version_event()).length()
    let expected = frame(payload)
    assert_eq(
      before[header_size:].to_owned(),
      expected[:expected.length() - 4].to_owned(),
    )
    w.flush()
    assert_eq(@fs.read_binary(w.path)[header_size:].to_owned(), expected)
  }
}
