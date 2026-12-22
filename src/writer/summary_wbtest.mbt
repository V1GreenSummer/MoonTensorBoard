///|
test "standalone summary constructors share a multi-value event" {
  let s = Summary::merge([
    Summary::scalar("train loss", 1.25, display_name="Loss"),
    Summary::text("note", "训练"),
    Summary::histogram("bins", [0.0, 1.0, 2.0], bins=2),
    Summary::tensor("vec", [3.0, 4.0], shape=[2]),
  ])
  let values = Summary::parse(s.raw).values()
  assert_eq(values.length(), 4)
  assert_eq(values[0].tag, "train_loss")
  assert_eq(values[0].display_name, "Loss")
  assert_true(values[0].payload is Scalar(1.25))
  assert_eq(values[1].tag, "note/text_summary")
  assert_true(values[2].payload is Distribution(_))
  let event = s.event(step=42L, walltime=1.25)
  assert_eq(event.step, 42L)
  assert_eq(event.values.length(), 4)
  assert_eq(event.wall_time, 1.25)
}

///|
test "standalone summary preserves extensions and validates nested lengths" {
  let p = msg()
  p.blob(100, b"extra")
  let first = Summary::parse(p.bytes())
  let s = Summary::merge([first, Summary::scalar("x", 2.0)])
  assert_eq(s.raw[:first.raw.length()].to_owned(), first.raw)
  assert_eq(s.values().length(), 1)
  let bad = Ok(Summary::parse(b"\x0a\x04x")) catch { e => Err(e) }
  assert_true(bad is Err(LogError::Corrupt(_)))
  assert_eq(Summary::merge([]).values().length(), 0)
}

///|
async test "only writer histogram expands the tensorflow preset" {
  let low = Ok(Summary::histogram("x", [1.0, 2.0], estimator="tensorflow")) catch {
    e => Err(e)
  }
  assert_true(low is Err(LogError::Invalid(_)))
  let dir = @fs.tmpdir(prefix="summary-check")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::open(log_dir=dir)
  w.add_histogram("x", [1.0, 2.0], estimator="tensorflow")
  w.add_summary(Summary::text("note", "ok").raw)
  w.close()
  let records = read_events(w.path)
  assert_eq(records.length(), 3)
  assert_true(records[1].values[0].payload is Distribution(_))
  assert_eq(records[2].values[0].tag, "note/text_summary")
}
