///|
/// The ONNX printer syntax shares whitespace and # comments with textproto,
/// but quotes, identifiers, shapes and typed attributes have distinct rules.
fn TextCursor::ir_peek(self : TextCursor) -> Byte {
  self.pb_space()
  if self.pos < self.data.length() {
    self.data[self.pos]
  } else {
    0
  }
}

///|
fn TextCursor::ir_expect(self : TextCursor, ch : Byte) -> Unit raise LogError {
  guard self.pb_accept(ch) else {
    raise LogError::Invalid(
      "expected '\{ch.to_char()}' at ONNX byte \{self.pos}",
    )
  }
}

///|
fn TextCursor::ir_arrow(self : TextCursor) -> Unit raise LogError {
  self.ir_expect(b'=')
  guard self.take(1)[0] == b'>' else {
    raise LogError::Invalid("expected ONNX =>")
  }
}

///|
fn ir_alpha(c : Byte) -> Bool {
  c == b'_' || (c >= b'A' && c <= b'Z') || (c >= b'a' && c <= b'z')
}

///|
fn TextCursor::ir_id(self : TextCursor) -> String raise LogError {
  guard ir_alpha(self.ir_peek()) else {
    raise LogError::Invalid("expected ONNX identifier at \{self.pos}")
  }
  let start = self.pos
  while self.pos < self.data.length() {
    let c = self.data[self.pos]
    if !ir_alpha(c) && (c < b'0' || c > b'9') {
      break
    }
    self.pos += 1
  }
  @utf8.decode_lossy(self.data[start:self.pos])
}

///|
fn TextCursor::ir_word(self : TextCursor) -> String raise LogError {
  if !ir_alpha(self.ir_peek()) {
    return ""
  }
  let mark = self.pos
  let id = self.ir_id()
  self.pos = mark
  id
}

///|
fn TextCursor::ir_string(self : TextCursor) -> String raise LogError {
  self.ir_expect(b'"')
  let out = Buffer()
  while true {
    let c = self.take(1)[0]
    if c == b'"' {
      break
    }
    out.write_byte(if c == b'\\' { self.take(1)[0] } else { c })
  }
  @utf8.decode(out.to_bytes(), ignore_bom=false) catch {
    _ => raise LogError::Invalid("bad ONNX string")
  }
}

///|
fn TextCursor::ir_name(self : TextCursor) -> String raise LogError {
  if self.ir_peek() == b'"' {
    self.ir_string()
  } else {
    self.ir_id()
  }
}

///|
fn TextCursor::ir_int(self : TextCursor) -> Int64 raise LogError {
  let token = self.ir_number()
  @string.parse_int64(token, radix=10) catch {
    _ => raise LogError::Invalid("expected ONNX integer")
  }
}

///|
fn ir_is_type(name : String) -> Bool {
  match name {
    "seq" | "optional" | "map" | "sparse_tensor" | "opaque" => true
    _ => onnx_primitive(name) != 0
  }
}

///|
priv struct IrType {
  proto : Proto
  dtype : Int32
  dims : Array[Int64]?
}

///|
fn TextCursor::ir_type(
  self : TextCursor,
  depth : Int32,
) -> IrType raise LogError {
  guard depth < 64 else { raise LogError::Invalid("ONNX type nesting limit") }
  let name = self.ir_id()
  let proto = msg()
  let body = msg()
  let sparse = name == "sparse_tensor"
  if sparse || onnx_primitive(name) > 0 {
    let dtype = if sparse {
      self.ir_expect(b'(')
      onnx_primitive(self.ir_id())
    } else {
      onnx_primitive(name)
    }
    guard dtype > 0 else { raise LogError::Invalid("invalid ONNX tensor type") }
    body.num(1, dtype.to_int64())
    let shape = msg()
    let sizes = []
    let mut concrete = !sparse
    if self.pb_accept(b'[') {
      if self.pb_accept(b']') {
        concrete = false
      } else {
        while true {
          let d = msg()
          if self.pb_accept(b'?') {
            concrete = false
          } else if ir_alpha(self.ir_peek()) || self.ir_peek() == b'"' {
            d.str(2, self.ir_name())
            concrete = false
          } else {
            let n = self.ir_int()
            d.num(1, n)
            sizes.push(n)
          }
          shape.sub(1, d)
          if !self.pb_accept(b',') {
            break
          }
        }
        self.ir_expect(b']')
        body.sub(2, shape)
      }
    } else {
      body.sub(2, shape)
    }
    if sparse {
      self.ir_expect(b')')
    }
    proto.sub(if sparse { 8 } else { 1 }, body)
    return { proto, dtype, dims: if concrete { Some(sizes) } else { None }, }
  }
  self.ir_expect(b'(')
  match name {
    "map" => {
      let key = onnx_primitive(self.ir_id())
      guard key > 0 else { raise LogError::Invalid("invalid ONNX map key") }
      self.ir_expect(b',')
      body.num(1, key.to_int64())
      body.sub(2, self.ir_type(depth + 1).proto)
      proto.sub(5, body)
    }
    "seq" | "optional" => {
      body.sub(1, self.ir_type(depth + 1).proto)
      proto.sub(if name == "seq" { 4 } else { 9 }, body)
    }
    "opaque" => {
      if self.ir_peek() != b')' {
        let parts = [self.ir_id()]
        while self.pb_accept(b'.') {
          parts.push(self.ir_id())
        }
        if self.pb_accept(b',') {
          body.str(1, parts.join("."))
          body.str(2, self.ir_id())
        } else {
          body.str(2, parts.join("."))
        }
      }
      proto.sub(7, body)
    }
    _ => raise LogError::Invalid("unknown ONNX type")
  }
  self.ir_expect(b')')
  { proto, dtype: 0, dims: None, }
}

///|
fn TextCursor::ir_number(self : TextCursor) -> String raise LogError {
  let token = self.pb_token()
  let body = if token.has_prefix("-") { token[1:] } else { token[:] }
  if body.to_lower() is ("inf" | "infinity" | "nan") {
    return token
  }
  guard body is ['0'..<='9', ..] &&
    body
    .iter()
    .all(c => {
      c.is_ascii_digit() ||
      c == '.' ||
      c == 'E' ||
      c == 'e' ||
      c == '-' ||
      c == '+'
    }) else {
    raise LogError::Invalid("invalid ONNX number")
  }
  token
}

///|
/// ONNX parses decimal input directly as binary32. When binary64 is
/// exactly halfway between adjacent floats, compare the decimal source
/// to that midpoint to avoid a second rounding in the wrong direction.
fn ir_float(token : String, single : Bool) -> Double raise LogError {
  let x = pb_float(token)
  if !x.is_finite() {
    guard token.to_lower()
      is ("inf" | "infinity" | "nan" | "-inf" | "-infinity" | "-nan") else {
      raise LogError::Invalid("ONNX double overflow")
    }
    return x
  }
  if !single || x == 0.0 {
    return x
  }
  let mag = x.abs()
  let rounded = Float::from_double(mag)
  let approx = rounded.to_double()
  if approx == mag {
    return x
  }
  let bits = rounded.reinterpret_as_uint()
  let neighbor = if approx < mag { bits + 1U } else { bits - 1U }
  let other = Float::reinterpret_from_uint(neighbor).to_double()
  let lo = approx.min(other)
  let hi = approx.max(other)
  let midpoint = (lo + (if hi.is_finite() { hi } else { 3.402823669209385e38 })) *
    0.5
  let mut result = approx
  if midpoint == mag {
    let raw = token.trim_start(chars="-").to_lower()
    let (mantissa, scale) = if raw.split_once("e") is Some((a, b)) {
      (
        a,
        @string.parse_int(b, radix=10) catch {
          _ => raise LogError::Invalid("invalid ONNX exponent")
        },
      )
    } else {
      (raw, 0)
    }
    let point = mantissa.find(".").unwrap_or(mantissa.length())
    let digits = mantissa.to_owned().replace_all(old=".", new="")
    let significant = digits.trim_start(chars="0")
    let exponent = scale + point - (digits.length() - significant.length()) - 1
    let (exact, power) = @decimal.onnx_exact_digits(mag)
    let order = if exponent == power {
      significant.trim_end(chars="0").lexical_compare(exact.trim_end(chars="0"))
    } else {
      exponent.compare(power)
    }
    if order < 0 {
      result = lo
    }
    if order > 0 {
      result = hi
    }
  }
  guard result.is_finite() else {
    raise LogError::Invalid("ONNX float overflow")
  }
  if x < 0.0 {
    -result
  } else {
    result
  }
}
