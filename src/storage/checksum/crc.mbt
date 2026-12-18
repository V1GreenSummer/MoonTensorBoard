///|
/// Reflected CRC tables. TFRecord uses Castagnoli; PNG uses IEEE.
pub fn crc_table(poly : UInt32) -> FixedArray[UInt32] {
  FixedArray::makei(256, i => {
    let mut x = i.reinterpret_as_uint()
    for j = 0; j < 8; j = j + 1 {
      x = if (x & 1U) == 1U { (x >> 1) ^ poly } else { x >> 1 }
    }
    x
  })
}

///|
let castagnoli : FixedArray[UInt32] = crc_table(0x82f63b78U)

///|
pub fn crc(
  data : BytesView,
  table : FixedArray[UInt32],
  initial~ : UInt32 = 0U,
) -> UInt32 {
  let mut x = initial ^ 0xffffffffU
  for b in data {
    x = table[((x ^ b.to_uint()) & 255U).reinterpret_as_int()] ^ (x >> 8)
  }
  x ^ 0xffffffffU
}

///|
pub fn update(previous : UInt32, data : BytesView) -> UInt32 {
  crc(data, castagnoli, initial=previous)
}
