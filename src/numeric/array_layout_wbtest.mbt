///|
test "HWC conversion preserves int64 bytes and expands grayscale" {
  let a = NumericArray::from_integers([9007199254740993L, -1L], shape=[2, 1])
  let rgb = convert_to_hwc(a, "wh")
  assert_eq(rgb.shape, [1, 2, 3])
  assert_eq(rgb.dtype, 9)
  for i in 0..<6 {
    assert_eq(read64(rgb.data, i * 8), read64(a.data, i / 3 * 8))
  }
}

///|
test "prepare_video normalizes before padding and preserves temporal order" {
  let a = NumericArray::from_bytes(
    4,
    [2, 3, 1, 1, 1],
    b"\x00\xff\x00\xff\x00\xff",
  )
  let b = convert_to_ntchw(a, "tnhwc")
  let grid = prepare_video(b)
  assert_eq(grid.dtype, 2)
  assert_eq(grid.shape, [2, 1, 4, 1])
  assert_eq(grid.values(), [0.0, 1.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0])
  let single = NumericArray::from_bytes(4, [1, 1, 1, 1, 1], b"\xff")
  assert_eq(prepare_video(single).dtype, 1)
}

///|
test "layout conversion rejects repeated axes and unsupported rank" {
  let a = NumericArray::from_values([1.0], shape=[1, 1, 1])
  let repeated = Some(convert_to_hwc(a, "HhW")) catch { _ => None }
  assert_true(repeated is None)
  let rank = Some(prepare_video(a)) catch { _ => None }
  assert_true(rank is None)
}
