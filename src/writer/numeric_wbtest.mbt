///|
async test "scalar squeeze, integer lists and shape validation" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::open(log_dir=dir)
  defer w.close()
  for shape in [[], [1], [1, 1]] {
    let array = NumericArray::from_values([0.25], shape~)
    w.add_array_scalar("x", array)
  }
  let es = read_events(w.path)
  assert_eq(es.length(), 4)
  assert_true(es[1].values[0].payload is Scalar(0.25))
  let a = NumericArray::from_integers([1L, 2L, 3L])
  assert_eq(a.values()[2], 3.0)
  assert_true(
    (Ok(a.scalar()) catch { e => Err(e) }) is Err(LogError::Invalid(_)),
  )
  assert_true(
    (Ok(NumericArray::from_bytes(1, [2], b"\x01")) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
}

///|
async test "in-memory numeric video creates no temporary GIF files" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::open(log_dir=dir)
  defer w.close()
  let a = NumericArray::from_values(Array::makei(768, i => i.to_double()), shape=[
    4, 3, 1, 8, 8,
  ])
  w.add_array_video("vid", a)
  assert_eq(@fs.readdir(dir).length(), 1)
  let e = read_events(w.path)[1]
  assert_eq(e.values[0].plugin_name, "images")
  assert_true(e.values[0].payload is Image(width=16, height=16, ..))
}
