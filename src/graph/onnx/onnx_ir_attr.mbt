///|
fn TextCursor::ir_pairs(
  self : TextCursor,
  p : Proto,
  field : Int32,
  opsets : Bool,
) -> Unit raise LogError {
  self.ir_expect(b'[')
  if self.pb_accept(b']') {
    return
  }
  while true {
    let entry = msg()
    entry.str(1, self.ir_string())
    self.ir_expect(b':')
    if opsets {
      entry.num(2, self.ir_int())
    } else {
      entry.str(2, self.ir_string())
    }
    p.sub(field, entry)
    if !self.pb_accept(b',') {
      break
    }
  }
  self.ir_expect(b']')
}

///|
fn TextCursor::ir_tensor(
  self : TextCursor,
  typ : IrType,
  name : String,
) -> Proto raise LogError {
  guard typ.dims is Some(dims) else {
    raise LogError::Invalid("expected concrete ONNX tensor dimensions")
  }
  let tensor = msg()
  for size in dims {
    tensor.num(1, size)
  }
  tensor.num(2, typ.dtype.to_int64())
  tensor.str(8, name)
  if self.ir_peek() == b'[' {
    tensor.num(14, 1L)
    self.ir_pairs(tensor, 13, false)
  } else if self.pb_accept(b'{') && !self.pb_accept(b'}') {
    while true {
      match typ.dtype {
        1 | 14 => tensor.f32(4, ir_float(self.ir_number(), true))
        11 | 15 => tensor.f64(10, ir_float(self.ir_number(), false))
        8 => tensor.str(6, self.ir_string())
        7 => tensor.num(7, self.ir_int())
        12 | 13 => {
          let token = self.ir_number()
          let negative = token.has_prefix("-")
          let digits = if negative { token[1:] } else { token[:] }
          let n = @string.parse_uint64(digits, radix=10) catch {
            _ => raise LogError::Invalid("invalid ONNX unsigned value")
          }
          tensor.num(
            11,
            (if negative { 0UL - n } else { n }).reinterpret_as_int64(),
          )
        }
        _ => {
          let n = self.ir_int()
          guard n == n.to_int().to_int64() else {
            raise LogError::Invalid("invalid ONNX int32")
          }
          tensor.num(5, n)
        }
      }
      if !self.pb_accept(b',') {
        break
      }
    }
    self.ir_expect(b'}')
  }
  tensor
}

///|
/// ONNX 1.23's textual parser appends only float, int and string elements
/// to list attributes. Other elements are parsed but not retained.
fn TextCursor::ir_element(
  self : TextCursor,
  attr : Proto,
  expected : Int32,
  list : Bool,
  depth : Int32,
) -> Int32 raise LogError {
  let word = self.ir_word()
  if ir_is_type(word) {
    let typ = self.ir_type(depth)
    let c = self.ir_peek()
    if c == b'{' || c == b'=' || ir_alpha(c) {
      let name = if ir_alpha(c) { self.ir_id() } else { "" }
      ignore(self.pb_accept(b'='))
      let tensor = self.ir_tensor(typ, name)
      if !list {
        attr.sub(5, tensor)
      }
      return 4
    }
    if !list {
      attr.sub(14, typ.proto)
    }
    return 13
  }
  if !word.is_empty() && !(word.to_lower() is ("inf" | "infinity" | "nan")) {
    let graph = self.ir_graph(depth + 1)
    if !list {
      attr.sub(6, graph)
    }
    return 5
  }
  if self.pb_accept(b'@') {
    let name = self.ir_name()
    if !list {
      attr.str(21, name)
    }
    return if list { 0 } else { expected }
  }
  let offset = if list { 5 } else { 0 }
  if self.ir_peek() == b'"' {
    attr.str(4 + offset, self.ir_string())
    return 3
  }
  let token = self.ir_number()
  if expected != 1 && token.iter().all(c => c == '-' || c.is_ascii_digit()) {
    let n = @string.parse_int64(token, radix=10) catch {
      _ => raise LogError::Invalid("invalid ONNX integer attribute")
    }
    attr.num(3 + offset, n)
    return 2
  }
  attr.f32(2 + offset, ir_float(token, true))
  1
}

///|
fn TextCursor::ir_attr(
  self : TextCursor,
  name : String,
  depth : Int32,
) -> Proto raise LogError {
  let attr = msg()
  attr.str(1, name)
  let mut kind = 0
  if self.pb_accept(b':') {
    let key = self.ir_id()
    guard onnx_enum_id("AttributeType", key.to_upper()) is Some(id) &&
      id > 0 &&
      key == key.to_lower() else {
      raise LogError::Invalid("unknown ONNX attribute type")
    }
    kind = id
  }
  self.ir_expect(b'=')
  let list = self.pb_accept(b'[')
  if list && self.pb_accept(b']') {
    guard (kind >= 6 && kind <= 10) || kind == 12 || kind == 14 else {
      raise LogError::Invalid("untyped empty ONNX list")
    }
  } else {
    while true {
      let expected = if !list {
        kind
      } else {
        match kind {
          6..<=10 => kind - 5
          12 | 14 => kind - 1
          _ => kind
        }
      }
      let actual = self.ir_element(attr, expected, list, depth)
      guard expected == 0 || expected == actual else {
        raise LogError::Invalid("ONNX attribute type mismatch")
      }
      if !list {
        kind = actual
        break
      }
      if actual >= 1 && actual <= 3 {
        kind = actual + 5
      }
      if !self.pb_accept(b',') {
        break
      }
    }
    if list {
      self.ir_expect(b']')
    }
  }
  if kind > 0 {
    attr.num(20, kind.to_int64())
  }
  attr
}
