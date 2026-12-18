///|
test "event oneof empty and absent are distinct even with default headers" {
  assert_eq(Event::new().raw, b"")
  assert_eq(Event::new(what=FileVersion("")).raw, b"\x1a\x00")
  assert_eq(Event::new(what=GraphDef(b"")).raw, b"\x22\x00")
  assert_eq(Event::new(what=Summary(b"")).raw, b"\x2a\x00")
  assert_eq(Event::new(what=MetaGraphDef(b"")).raw, b"\x4a\x00")
  assert_true(Event::new(walltime=-0.0).raw.length() == 9)
}

///|
test "oneof merge and switching alternatives reset prior data" {
  let p = msg()
  p.blob(5, b"\x0a\x00")
  p.blob(5, b"\x0a\x00")
  let e = decode_event(p.bytes())
  assert_eq(e.values.length(), 2)
  guard e.what is Some(Summary(data)) else { fail("missing summary") }
  assert_eq(data, b"\x0a\x00\x0a\x00")
  p.blob(6, b"\x08\x14")
  p.blob(6, b"\x12\x01x")
  let log = decode_event(p.bytes())
  assert_true(log.values.is_empty())
  assert_true(log.what is Some(LogMessage(level=20, message="x")))
  p.blob(4, b"g")
  p.blob(6, b"\x12\x01y")
  let changed = decode_event(p.bytes())
  assert_eq(changed.graph_def, None)
  assert_true(changed.what is Some(LogMessage(level=0, message="y")))
}

///|
test "header updates replace duplicates and retain unknown fields" {
  let p = event_header(4L, 5.0)
  p.num(2, 7L)
  p.blob(200, b"ext")
  let expected = event_header(7L, 0.0)
  expected.blob(200, b"ext")
  assert_eq(replace_header(p.bytes(), None, Some(0.0)), expected.bytes())
}
