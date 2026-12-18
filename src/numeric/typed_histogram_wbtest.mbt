///|
test "standalone histogram preserves dot width while writer promotes samples" {
  let a = NumericArray::from_bytes(6, [5], b"\x00\x01\x0c\x16\x64")
  let hist = a.make_histogram(bins=3)
  assert_eq(hist.sum, 135.0)
  assert_eq(hist.sum_squares, -123.0)
  assert_eq(histogram(a.values(), bins=3).sum_squares, 10629.0)
  let b = NumericArray::from_bytes(4, [5], a.data)
  assert_eq(b.make_histogram(bins=3).sum_squares, 133.0)
}

///|
test "int64 histogram moments use the original bits" {
  let a = NumericArray::from_integers([
    9223372036854775807L, -9223372036854775807L, 1L,
  ])
  let hist = a.make_histogram(bins=2)
  assert_eq(hist.sum, 1.0)
  assert_eq(hist.sum_squares, 3.0)
}
