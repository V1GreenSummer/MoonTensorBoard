///|
test "proto3 retains selected scalar zero but omits an empty tag" {
  assert_eq(Summary::scalar("", 0.0).raw, b"\x0a\x05\x15\x00\x00\x00\x00")
  assert_eq(Summary::scalar("", -0.0).raw, b"\x0a\x05\x15\x00\x00\x00\x80")
}

///|
test "empty histogram omits defaults but retains negative zero" {
  let h : Histogram = {
    min: 0.0,
    max: 0.0,
    count: 0.0,
    sum: 0.0,
    sum_squares: 0.0,
    limits: [],
    counts: [],
  }
  assert_eq(Summary::histogram_raw("", h).raw, b"\x0a\x02\x2a\x00")
  let s = Summary::histogram_raw("", { ..h, sum: -0.0, })
  guard s.values()[0].payload is Distribution(d) else {
    fail("missing histogram")
  }
  assert_eq(d.sum.reinterpret_as_uint64(), 0x8000000000000000UL)
}

///|
async test "standalone histogram fields are independent but writer validates lengths" {
  let h : Histogram = {
    min: 0.0,
    max: 0.0,
    count: 0.0,
    sum: 0.0,
    sum_squares: 0.0,
    limits: [1.0],
    counts: [],
  }
  let s = Summary::histogram_raw("raw", h)
  guard s.values()[0].payload is Distribution(d) else {
    fail("missing histogram")
  }
  assert_eq(d.limits, [1.0])
  assert_eq(d.counts, [])
  assert_true(
    (Ok(Summary::histogram_raw("raw", h, compat=false)) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
  let dir = @fs.tmpdir(prefix="hist")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::open(log_dir=dir)
  defer w.close()
  assert_true(
    (Ok(w.add_histogram_raw("raw", h)) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
  assert_eq(read_events(w.path).length(), 1)
}
