///|
test "PNG dimensions change but Summary.Image describes original input" {
  let x = NumericArray::from_bytes(
    4,
    [4, 6, 4],
    Bytes::makei(96, i => i.to_byte()),
  )
  let image = make_image(x, rescale=0.5)
  assert_eq(image.width, 6)
  assert_eq(image.height, 4)
  assert_eq(image.colorspace, 4)
  assert_eq(
    image.encoded_image_string[16:24].to_owned(),
    b"\x00\x00\x00\x03\x00\x00\x00\x02",
  )
  let summary = Summary::array_image("photo", x, dataformats="HWC", rescale=0.5)
  guard summary.values()[0].payload
    is Image(width=6, height=4, channels=4, encoded~) else {
    fail("expected RGBA image")
  }
  assert_eq(image.encoded_image_string, encoded)
  assert_eq(image.to_bytes()[0], 8)
}

///|
test "nonpositive or truncated zero image dimensions reject resize" {
  let x = NumericArray::from_bytes(4, [1, 1, 3], b"rgb")
  for scale in [0.0, -1.0, 0.99, 1.0 / 0.0, 0.0 / 0.0] {
    let result = Some(make_image(x, rescale=scale)) catch { _ => None }
    assert_true(result is None)
  }
}

///|
test "standalone video keeps grayscale metadata and produces a GIF in memory" {
  let x = NumericArray::from_bytes(4, [2, 1, 2, 1], b"\xff\x00\x00\xff")
  let v = make_video(x, fps=2.5)
  assert_eq(v.width, 2)
  assert_eq(v.height, 1)
  assert_eq(v.colorspace, 1)
  assert_eq(v.encoded_image_string[:6].to_owned(), b"GIF89a")
}

///|
test "CRC32C update accepts arbitrary chunks including empty segments" {
  let data = b"123456789"
  let mut state = 0U
  for block in [b"12", b"345", b"", b"6789"] {
    state = crc_update(state, block)
  }
  assert_eq(crc_finalize(state), crc32c(data))
  assert_eq(crc_finalize(state), 0xe3069283U)
  assert_eq(u32(-1L), 0xffffffffU)
  assert_eq(u32(4294967297L), 1U)
}
