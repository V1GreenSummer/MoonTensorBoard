///|
async test "image and stereo audio survive event file round trip" {
  let dir = @fs.tmpdir(prefix="media")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::create(dir)
  defer w.close()
  w.add_image("sample", b"\xff\x00\x00\x00\xff\x00", width=2, height=1)
  w.add_audio("stereo", [0.0, 0.5, -0.5, 0.0], sample_rate=16000, channels=2)
  w.flush()
  let events = read_events(w.path)
  guard events[1].values[0].payload
    is Image(width=2, height=1, channels=3, encoded=png) else {
    fail("missing RGB image")
  }
  assert_eq(png[:8].to_owned(), b"\x89PNG\r\n\x1a\n")
  guard events[2].values[0].payload
    is Audio(rate=16000.0, channels=2, frames=2L, encoded=wav) else {
    fail("missing stereo audio")
  }
  assert_eq(wav[:4].to_owned(), b"RIFF")
  assert_eq(wav[8:12].to_owned(), b"WAVE")
}
