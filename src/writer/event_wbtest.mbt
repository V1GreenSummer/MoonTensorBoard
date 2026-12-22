///|
test "Castagnoli check vectors" {
  assert_eq(crc32c(b"abcd"), 0x92c80a31U)
  assert_eq(crc32c(b"123456789"), 0xe3069283U)
}

///|
test "invalid wire values" {
  for
    bytes in [
      b"\x00", b"\x10\xff", b"\x2a\x05\x01", b"\x10\xff\xff\xff\xff\xff\xff\xff\xff\xff\x02",
    ] {
    assert_true(
      (Ok(decode_event(bytes)) catch { e => Err(e) })
      is Err(LogError::Corrupt(_)),
    )
  }
}

///|
test "histogram includes maximum and retains left edge" {
  let h = histogram([-2.0, -1.0, 0.0, 1.0, 2.0], bins=4)
  assert_eq(h.sum_squares, 10.0)
  assert_eq(h.sum, 0.0)
  assert_true(h.counts == [0.0, 1.0, 1.0, 1.0, 2.0])
  assert_true(
    (Ok(histogram([])) catch { e => Err(e) }) is Err(LogError::Invalid(_)),
  )
  assert_true(
    (Ok(histogram([1.0], bins=0)) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
}

///|
async test "round trip int64 steps, tensor, Unicode and close" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::create(dir)
  defer w.close()
  w.add_scalar("损失", 0.0, step=-1L, walltime=1.25)
  w.add_text("note", "中文 🌙", step=9223372036854775807L)
  w.add_tensor("mat", [0.25, -1.5], shape=[1, 2])
  w.flush()
  w.close()
  assert_true(
    (Ok(w.add_scalar("x", 1.0)) catch { e => Err(e) }) is Err(LogError::Closed),
  )
  let other = SummaryWriter::create(dir)
  defer other.close()
  assert_not_eq(w.path, other.path)
  let es = read_events(w.path)
  assert_eq(es.length(), 4)
  assert_true(es[0].file_version == Some("brain.Event:2"))
  assert_eq(es[1].wall_time, 1.25)
  assert_eq(es[1].step, -1L)
  assert_eq(es[1].values[0].tag, "损失")
  guard es[1].values[0].payload is Scalar(x) else { fail("scalar") }
  assert_eq(x, 0.0)
  assert_eq(es[2].step, 9223372036854775807L)
  guard es[2].values[0].payload is Tensor(t) else { fail("text") }
  assert_eq(@utf8.decode(t.strings[0]), "中文 🌙")
  guard es[3].values[0].payload is Tensor(m) else { fail("tensor") }
  assert_true(m.shape == [1L, 2L] && m.floats() == [0.25, -1.5])
}

///|
async test "tolerate unfinished tail and retry at same position" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let path = dir + "/partial"
  let bytes = frame(event_header(42L, 1.0).bytes())
  @fs.write_binary(path, bytes[:8], create_mode=CreateNew)
  let r = EventReader::open(path)
  defer r.close()
  assert_true(r.next(tail=true) is None)
  assert_true((Ok(r.next()) catch { e => Err(e) }) is Err(LogError::Corrupt(_)))
  @fs.write_binary(path, bytes[8:15], create_mode=OpenOrCreate, append=true)
  assert_true(r.next(tail=true) is None)
  assert_true((Ok(r.next()) catch { e => Err(e) }) is Err(LogError::Corrupt(_)))
  @fs.write_binary(path, bytes[15:], create_mode=OpenOrCreate, append=true)
  guard r.next() is Some(e) else { fail("lost event") }
  assert_eq(e.step, 42L)
  assert_true(r.next() is None)
  let small = EventReader::open(path, max_bytes=1)
  defer small.close()
  assert_true(
    (Ok(small.next()) catch { e => Err(e) }) is Err(LogError::Corrupt(_)),
  )
}

///|
async test "both CRCs must match even when tailing" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let bytes = frame(b"\x10\x01")
  for offset in [8, 13, 14] {
    let path = dir + "/bad\{offset}"
    let buf = Buffer()
    buf.write_bytesview(bytes[:offset])
    buf.write_byte(bytes[offset] ^ 1)
    buf.write_bytesview(bytes[offset + 1:])
    @fs.write_binary(path, buf.to_bytes(), create_mode=CreateNew)
    let r = EventReader::open(path)
    defer r.close()
    assert_true(
      (Ok(r.next(tail=true)) catch { e => Err(e) }) is Err(LogError::Corrupt(_)),
    )
  }
}

///|
async test "reject inconsistent inputs without emitting records" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::create(dir)
  defer w.close()
  assert_true(
    (Ok(w.add_image("i", b"", width=1, height=1)) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
  assert_true(
    (Ok(w.add_audio("a", [1.0], channels=2)) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
  assert_true(
    (Ok(w.add_tensor("t", [1.0], shape=[2])) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
  assert_true(
    (Ok(w.add_pr_curve("p", [true], [1.1])) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
  assert_true(
    (Ok(w.add_embedding("e", [[1.0]], labels=["a\tb"])) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
  assert_eq(read_events(w.path).length(), 1)
}

///|
test "explicit edges include final maximum and exclude outliers only from counts" {
  let edges = [0.0, 1.0, 1.0, 2.0, 3.0]
  let h = histogram([-1.0, 0.0, 1.0, 2.0, 3.0, 4.0], edges~)
  assert_eq(h.count, 6.0)
  assert_eq(h.sum, 9.0)
  assert_eq(h.sum_squares, 31.0)
  assert_true(h.counts == [0.0, 1.0, 0.0, 1.0, 2.0])
  assert_true(h.limits == edges)
  for invalid in [[], [1.0], [2.0, 1.0], [4.0, 5.0, 6.0]] {
    assert_true(
      (Ok(histogram([1.0], edges=invalid)) catch { e => Err(e) })
      is Err(LogError::Invalid(_)),
    )
  }
  assert_true(
    (Ok(histogram([1.0], edges~, bins=3)) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
}

///|
async test "empty and repeated TFRecord payloads and exact frame lengths" {
  let dir = @fs.tmpdir(prefix="tb")
  defer @fs.remove(dir, recursive=true)
  let path = dir + "/records"
  let w = RecordWriter::create(path)
  defer w.close()
  w.write(Bytes::make(64, 120))
  w.write(b"")
  for i = 0; i < 50; i = i + 1 {
    w.write(b"hello world")
  }
  w.close()
  assert_eq(@fs.file_size(path), 80L + 16L + 50L * 27L)
  let reader = EventReader::open(path)
  defer reader.close()
  assert_true(reader.next_record() == Some(Bytes::make(64, 120)))
  assert_true(reader.next_record() == Some(b""))
  for i = 0; i < 50; i = i + 1 {
    assert_true(reader.next_record() == Some(b"hello world"))
  }
  assert_true(reader.next_record() is None)
}

///|
async test "shared scalar step persists after reopening the counter file" {
  let dir = @fs.tmpdir(prefix="steps")
  defer @fs.remove(dir, recursive=true)
  for step in [0L, 1L, 2L] {
    let writer = GlobalSummaryWriter::create(dir)
    let path = writer.file_writer.path
    writer.add_scalar("loss", 1.0)
    writer.close()
    let events = read_events(path)
    assert_eq(events[1].step, step)
  }
}
