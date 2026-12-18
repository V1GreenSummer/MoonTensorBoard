///|
/// Protobuf text uses three-digit octal escapes for nonprintable bytes.
/// Python repr instead uses hexadecimal escapes and chooses its quote.
pub fn onnx_quote(
  data : BytesView,
  python~ : Bool = false,
  utf8~ : Bool = false,
) -> String {
  let out = StringBuilder()
  let quote = if python &&
    !(data.find(b"'") is Some(_) && data.find(b"\"") is None) {
    39
  } else {
    34
  }
  if python && !utf8 {
    out.write_char('b')
  }
  out.write_char(quote.unsafe_to_char())
  fn escape(ch : Char) -> Unit {
    let n = ch.to_int()
    match n {
      9 => out.write_string("\\t")
      10 => out.write_string("\\n")
      13 => out.write_string("\\r")
      _ if n == 92 || n == quote || (!python && n == 39) => {
        out.write_char('\\')
        out.write_char(ch)
      }
      _ if n >= 32 && (n < 127 || (utf8 && n > 127)) => out.write_char(ch)
      _ if python => out.write_string("\\x" + n.to_byte().to_hex().to_lower())
      _ => {
        out.write_char('\\')
        for shift in [6, 3, 0] {
          out.write_char((48 + ((n >> shift) & 7)).unsafe_to_char())
        }
      }
    }
  }
  if utf8 {
    for c in @utf8.decode_lossy(data) {
      escape(c)
    }
  } else {
    for b in data {
      escape(b.to_char())
    }
  }
  out.write_char(quote.unsafe_to_char())
  out.to_string()
}

///|
pub fn onnx_float(
  x : Double,
  python~ : Bool = false,
  single~ : Bool = false,
) -> String {
  if x.is_nan() {
    return "nan"
  }
  if !x.is_finite() {
    return if x < 0.0 { "-inf" } else { "inf" }
  }
  if x == 0.0 {
    let sign = if 1.0 / x < 0.0 { "-" } else { "" }
    return sign + (if python { "0.0" } else { "0" })
  }
  if !python {
    return @decimal.onnx_decimal(x, single)
  }
  let s = x.to_string()
  let sign = if x < 0.0 { "-" } else { "" }
  let value = s.trim_start(chars="-").to_owned()
  let (mant, exponent) = match value.split_once("e") {
    Some((v, e)) => (v.to_owned(), @string.parse_int(e) catch { _ => 0 })
    None => (value, 0)
  }
  let dot = mant.find(".").unwrap_or(mant.length())
  let digits = mant.replace_all(old=".", new="")
  let stripped = digits.trim_start(chars="0")
  let exp = dot - 1 - (digits.length() - stripped.length()) + exponent
  if exp < -4 || exp >= 16 {
    let body = stripped.trim_end(chars="0")
    let suffix = if body.length() > 1 { "." + body[1:].to_owned() } else { "" }
    let mag = exp.abs()
    return sign +
      body[:1].to_owned() +
      suffix +
      "e" +
      (if exp < 0 { "-" } else { "+" }) +
      (if mag < 10 { "0" } else { "" }) +
      mag.to_string()
  }
  if !s.contains(".") && !s.contains("e") {
    return s + ".0"
  }
  s
}
