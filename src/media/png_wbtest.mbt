///|
test "PNG DEFLATE round trips stored, fixed and dynamic blocks" {
  let mut seed = 403U
  let noise = Bytes::makei(131072, _ => {
    seed = seed * 1664525U + 1013904223U
    (seed >> 24).to_byte()
  })
  for
    (data, kind) in [
      (b"", 1),
      (b"abc", 1),
      (Bytes::make(65536, 0), 2),
      (noise, 0),
    ] {
    let encoded = @deflate.encode(data)
    assert_eq((encoded[0].to_int() >> 1) & 3, kind)
    assert_eq(@deflate.decode(encoded[:], data.length()), data)
  }
}
