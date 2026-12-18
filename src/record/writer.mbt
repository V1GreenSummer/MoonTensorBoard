///|
pub fn value(tag : String, allow_empty~ : Bool = false) -> Proto raise LogError {
  guard allow_empty || !tag.is_empty() else {
    raise Invalid("empty summary tag")
  }
  let v = msg()
  if !tag.is_empty() {
    v.str(1, tag)
  }
  v
}

///|
pub fn plugin(v : Proto, name : String, content : Bytes) -> Unit {
  let data = msg()
  data.str(1, name)
  if !content.is_empty() {
    data.blob(2, content)
  }
  let meta = msg()
  meta.sub(1, data)
  v.sub(9, meta)
}

///|
pub fn tensor_header(
  dtype : Int32,
  shape : Array[Int32],
  size : Int32,
) -> Proto raise LogError {
  let t = msg()
  t.num(1, dtype.to_int64())
  let dims = msg()
  let mut n = 1
  for d in shape {
    guard d >= 0 && (d == 0 || n <= 2147483647 / d) else {
      raise Invalid("invalid tensor dimension")
    }
    n *= d
    let dim = msg()
    dim.num(1, d.to_int64())
    dims.sub(2, dim)
  }
  guard n == size else { raise Invalid("tensor shape does not match data") }
  t.sub(2, dims)
  t
}

///|
pub fn float_tensor(
  data : Array[Double],
  packed~ : Bool = false,
  shape : Array[Int32],
) -> Proto raise LogError {
  let t = tensor_header(1, shape, data.length())
  let buf = Buffer()
  for x in data {
    buf.write_float_le(Float::from_double(x))
  }
  t.blob(if packed { 5 } else { 4 }, buf.to_bytes())
  t
}

///|
pub fn clean_tag(tag : String, compat~ : Bool = false) -> String {
  let out = StringBuilder()
  for c in tag.trim_start(chars="/") {
    if c.is_ascii_alphabetic() ||
      c.is_ascii_digit() ||
      c == '/' ||
      c == '_' ||
      c == '.' ||
      c == '-' ||
      (
        !c.is_ascii() &&
        (if compat { @textdata.unicode_alnum(c) } else { !c.is_whitespace() })
      ) {
      out.write_char(c)
    } else {
      out.write_char('_')
    }
  }
  out.to_string()
}
