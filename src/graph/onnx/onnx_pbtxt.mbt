///|
fn TextCursor::pb_space(self : TextCursor) -> Unit {
  while self.pos < self.data.length() {
    match self.data[self.pos] {
      b' ' | b'\t' | b'\r' | b'\n' | 11 | 12 => self.pos += 1
      b'#' =>
        while self.pos < self.data.length() && self.data[self.pos] != b'\n' {
          self.pos += 1
        }
      _ => break
    }
  }
}

///|
fn TextCursor::pb_accept(self : TextCursor, c : Byte) -> Bool {
  self.pb_space()
  if self.pos < self.data.length() && self.data[self.pos] == c {
    self.pos += 1
    return true
  }
  false
}

///|
fn TextCursor::pb_token(self : TextCursor) -> String raise LogError {
  self.pb_space()
  let start = self.pos
  while self.pos < self.data.length() {
    match self.data[self.pos] {
      b'A'..<=b'Z' | b'a'..<=b'z' | b'0'..<=b'9' | b'_' | b'.' | b'+' | b'-' =>
        self.pos += 1
      _ => break
    }
  }
  guard self.pos > start else { raise LogError::Invalid("expected ONNX token") }
  @utf8.decode_lossy(self.data[start:self.pos])
}

///|
fn TextCursor::pb_escape(
  self : TextCursor,
  code : Byte,
  out : Buffer,
) -> Unit raise LogError {
  match code {
    b'"' | b'\'' | b'\\' => out.write_byte(code)
    b'a' => out.write_byte(7)
    b'b' => out.write_byte(8)
    b't' => out.write_byte(9)
    b'n' => out.write_byte(10)
    b'v' => out.write_byte(11)
    b'f' => out.write_byte(12)
    b'r' => out.write_byte(13)
    b'x' | b'X' | b'u' | b'U' | b'0'..<=b'7' => {
      let (base, limit) = match code {
        b'x' | b'X' => (16, 2)
        b'u' => (16, 4)
        b'U' => (16, 8)
        _ => (8, 3)
      }
      if base == 8 {
        self.pos -= 1
      }
      let start = self.pos
      let mut n = 0
      while self.pos < self.data.length() && self.pos - start < limit {
        let c = self.data[self.pos].to_int()
        let digit = match c {
          48..<=57 => c - 48
          65..<=70 => c - 55
          97..<=102 => c - 87
          _ => 16
        }
        if digit >= base {
          break
        }
        n = n * base + digit
        guard n <= 0x10ffff else {
          raise LogError::Invalid("invalid Unicode escape")
        }
        self.pos += 1
      }
      if limit >= 4 {
        guard self.pos - start == limit && (n < 0xd800 || n > 0xdfff) else {
          raise LogError::Invalid("invalid Unicode escape")
        }
        out.write_char_utf8(n.unsafe_to_char())
      } else {
        guard self.pos > start else {
          raise LogError::Invalid("empty ONNX escape")
        }
        out.write_byte((n & 255).to_byte())
      }
    }
    _ => {
      out.write_byte(b'\\')
      out.write_byte(code)
    }
  }
}

///|
fn TextCursor::pb_string(self : TextCursor) -> Bytes raise LogError {
  let out = Buffer()
  self.pb_space()
  let start = self.pos
  while self.pos < self.data.length() {
    let quote = self.data[self.pos]
    if quote != b'\'' && quote != b'"' {
      break
    }
    self.pos += 1
    while true {
      let c = self.take(1)[0]
      if c == quote {
        break
      }
      guard c != b'\n' else {
        raise LogError::Invalid("unterminated ONNX string")
      }
      if c == b'\\' {
        let code = self.take(1)[0]
        self.pb_escape(code, out)
      } else {
        out.write_byte(c)
      }
    }
    self.pb_space()
  }
  guard self.pos != start else {
    raise LogError::Invalid("expected ONNX string")
  }
  out.to_bytes()
}

///|
fn pb_float(token : String) -> Double raise LogError {
  let lower = token.to_lower()
  match lower {
    "-inf" | "-infinity" => -1.0 / 0.0
    "inf" | "+inf" | "infinity" | "+infinity" => 1.0 / 0.0
    "nan" | "+nan" | "-nan" => 0.0 / 0.0
    _ => {
      let n = if lower.has_suffix("f") {
        lower.length() - 1
      } else {
        lower.length()
      }
      @string.parse_double(lower[:n]) catch {
        _ => raise LogError::Invalid("invalid ONNX float")
      }
    }
  }
}

///|
fn TextCursor::pb_message(
  self : TextCursor,
  kind : String,
  end : Byte,
  depth : Int32,
) -> Proto raise LogError {
  let invalid = LogError::Invalid("invalid ONNX textproto " + kind)
  guard depth <= 100 else { raise invalid }
  let seen : Map[Int32, Bool] = Map([])
  let p = msg()
  while true {
    self.pb_space()
    if end == 0 {
      if self.pos == self.data.length() {
        break
      }
    } else if self.pb_accept(end) {
      break
    }
    let key = self.pb_token()
    let id = onnx_id(kind, key)
    let (name, t, mode) = onnx_field(kind, id)
    guard name == key else { raise invalid }
    if mode != Repeated {
      let slot = if mode == Choice { 0 } else { id }
      guard !seen.contains(slot) else { raise invalid }
      seen[slot] = true
    }
    let colon = self.pb_accept(b':')
    let list = mode == Repeated && self.pb_accept(b'[')
    if !list || !self.pb_accept(b']') {
      while true {
        match t {
          "string" | "bytes" => {
            guard colon else { raise invalid }
            let data = self.pb_string()
            if t == "string" {
              ignore(@utf8.decode(data)) catch {
                _ => raise invalid
              }
            }
            p.blob(id, data)
          }
          "double" | "float" => {
            guard colon else { raise invalid }
            let x = pb_float(self.pb_token())
            if t == "float" {
              p.f32(id, x)
            } else {
              p.f64(id, x)
            }
          }
          "int32" | "int64" | "uint64" | "AttributeType" | "DataLocation" => {
            guard colon else { raise invalid }
            let token = self.pb_token()
            let digits = if token.has_prefix("-") || token.has_prefix("+") {
              token[1:]
            } else {
              token[:]
            }
            let base = if digits is ['0', '0'..<='9', ..] { 8 } else { 0 }
            let n = try {
              match t {
                "int32" => @string.parse_int(token, radix=base).to_int64()
                "int64" => @string.parse_int64(token, radix=base)
                "uint64" =>
                  @string.parse_uint64(token, radix=base).reinterpret_as_int64()
                _ => onnx_integer(Json::string(token), t)
              }
            } catch {
              _ => raise invalid
            }
            p.num(id, n)
          }
          _ => {
            let close = if self.pb_accept(b'{') {
              b'}'
            } else if self.pb_accept(b'<') {
              b'>'
            } else {
              raise invalid
            }
            p.sub(id, self.pb_message(t, close, depth + 1))
          }
        }
        if !list || self.pb_accept(b']') {
          break
        }
        guard self.pb_accept(b',') else { raise invalid }
      }
    }
    ignore(self.pb_accept(b';') || self.pb_accept(b','))
  }
  p
}

///|
fn onnx_pbtxt(data : Bytes) -> Bytes raise LogError {
  ignore(@utf8.decode(data)) catch {
    _ => raise LogError::Invalid("invalid ONNX text encoding")
  }
  text_cursor(data).pb_message("ModelProto", 0, 1).bytes()
}
