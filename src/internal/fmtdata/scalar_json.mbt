///|
/// Python json.dump defaults to ensure_ascii=True. Encode each UTF-16
/// unit, including both halves of a supplementary code point.
pub fn scalar_key(out : StringBuilder, key : String) -> Unit {
  let hex = "0123456789abcdef"
  out.write_char('"')
  for i in 0..<key.length() {
    let c = key[i].to_int()
    match c {
      8 => out.write_string("\\b")
      9 => out.write_string("\\t")
      10 => out.write_string("\\n")
      12 => out.write_string("\\f")
      13 => out.write_string("\\r")
      34 => out.write_string("\\\"")
      92 => out.write_string("\\\\")
      _ if c >= 32 && c < 127 => out.write_char(c.unsafe_to_char())
      _ => {
        out.write_string("\\u")
        for shift in [12, 8, 4, 0] {
          out.write_char(hex[(c >> shift) & 15].to_int().unsafe_to_char())
        }
      }
    }
  }
  out.write_char('"')
}

///|
pub fn scalar_number(x : Double) -> String {
  if x.is_nan() {
    return "NaN"
  }
  if !x.is_finite() {
    return if x < 0.0 { "-Infinity" } else { "Infinity" }
  }
  onnx_float(x, python=true)
}
