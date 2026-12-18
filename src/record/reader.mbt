///|
pub struct Cursor {
  data : BytesView
  mut pos : Int32
}

///|
pub fn Cursor::take(self : Cursor, n : Int32) -> BytesView raise LogError {
  let p = self.pos
  guard n >= 0 && n <= self.data.length() - p else {
    raise Corrupt("truncated protobuf")
  }
  self.pos += n
  self.data[p:p + n]
}

///|
pub fn Cursor::varint(self : Cursor) -> UInt64 raise LogError {
  let mut x = 0UL
  for i = 0; i < 10; i = i + 1 {
    let b = self.take(1)[0]
    guard i != 9 || b <= 1 else { raise Corrupt("varint overflow") }
    x = x | ((b.to_uint64() & 127UL) << (7 * i))
    if b < 128 {
      return x
    }
  }
  raise Corrupt("bad varint")
}

///|
pub(all) struct Field {
  id : Int32
  wire : Int32
  n : UInt64
  data : BytesView
}

///|
pub fn cursor(data : BytesView) -> Cursor {
  { data, pos: 0, }
}

///|
pub fn Cursor::next(self : Cursor) -> Field? raise LogError {
  if self.pos == self.data.length() {
    return None
  }
  let key = self.varint()
  guard key >= 8UL && key <= 0xffffffffUL else {
    raise Corrupt("invalid field key")
  }
  let id = (key >> 3).to_int()
  let wire = (key & 7UL).to_int()
  let mut n = 0UL
  let mut data : BytesView = b""[:]
  match wire {
    0 => n = self.varint()
    1 => n = read64(self.take(8), 0)
    2 => {
      let length = self.varint()
      guard length <= 2147483647UL else { raise Corrupt("field too large") }
      data = self.take(length.to_int())
    }
    5 => n = read32(self.take(4), 0).to_uint64()
    _ => raise Corrupt("unsupported protobuf wire type")
  }
  Some({ id, wire, n, data, })
}

///|
pub fn Field::float(self : Field) -> Double {
  Float::reinterpret_from_uint(self.n.to_int().reinterpret_as_uint()).to_double()
}
