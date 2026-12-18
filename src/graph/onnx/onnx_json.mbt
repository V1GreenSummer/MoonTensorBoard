///|
/// Preserve the original numeric token for int64 and uint64 fields. JSON
/// numbers may have already lost low bits in their Double representation.
fn onnx_integer(v : Json, t : String) -> Int64 raise LogError {
  let bad = LogError::Invalid("invalid ONNX JSON integer")
  let token = match v {
    String(s) => s
    Number(n, repr=Some(s)) =>
      if s.contains(".") || s.contains("e") || s.contains("E") {
        guard n.is_finite() && n.floor() == n else { raise bad }
        if t == "uint64" {
          guard n >= 0.0 && n < 18446744073709551616.0 else { raise bad }
          return n.to_uint64().reinterpret_as_int64()
        }
        guard n >= -9223372036854775808.0 && n < 9223372036854775808.0 else {
          raise bad
        }
        n.to_int64().to_string()
      } else {
        s
      }
    _ => raise bad
  }
  if t == "AttributeType" || t == "DataLocation" {
    if onnx_enum_id(t, token) is Some(id) {
      return id.to_int64()
    }
    let n = @string.parse_int(token, base=10) catch { _ => raise bad }
    guard onnx_enum(t, n) != n.to_string() else { raise bad }
    return n.to_int64()
  }
  try {
    match t {
      "uint64" => @string.parse_uint64(token, base=10).reinterpret_as_int64()
      "int32" => @string.parse_int(token, base=10).to_int64()
      _ => @string.parse_int64(token, base=10)
    }
  } catch {
    _ => raise bad
  }
}

///|
fn onnx_json_message(
  kind : String,
  data : Json,
  depth : Int32,
) -> Proto raise LogError {
  let invalid = LogError::Invalid("invalid ONNX JSON " + kind)
  guard depth <= 100 && data is Object(fields) else { raise invalid }
  let p = msg()
  let mut choice = false
  for key, value in fields {
    let id = onnx_id(kind, key)
    guard id > 0 else {
      raise LogError::Invalid("unknown ONNX field " + kind + "." + key)
    }
    if value is Null {
      continue
    }
    let (_, t, mode) = onnx_field(kind, id)
    if mode == Choice {
      guard !choice else {
        raise LogError::Invalid("multiple ONNX oneof values")
      }
      choice = true
    }
    let items = if mode == Repeated {
      guard value is Array(values) else { raise invalid }
      values
    } else {
      [value]
    }
    for item in items {
      match t {
        "string" => {
          guard item is String(text) else { raise invalid }
          p.str(id, text)
        }
        "bytes" => {
          guard item is String(text) else { raise invalid }
          let base = text
            .replace_all(old="-", new="+")
            .replace_all(old="_", new="/")
          let bytes = @base64.decode(base) catch { _ => raise invalid }
          p.blob(id, bytes)
        }
        "float" | "double" => {
          let n = match item {
            Number(x, ..) if x.is_finite() => x
            String("NaN") => 0.0 / 0.0
            String("Infinity") => 1.0 / 0.0
            String("-Infinity") => -1.0 / 0.0
            String(s) => @string.parse_double(s) catch { _ => raise invalid }
            _ => raise invalid
          }
          if t == "float" {
            guard !n.is_finite() || n.abs() <= 3.4028234663852886e38 else {
              raise invalid
            }
            p.f32(id, n)
          } else {
            p.f64(id, n)
          }
        }
        "int32" | "int64" | "uint64" | "AttributeType" | "DataLocation" =>
          p.num(id, onnx_integer(item, t))
        _ => p.sub(id, onnx_json_message(t, item, depth + 1))
      }
    }
  }
  p
}

///|
fn onnx_json(model : Bytes) -> Bytes raise LogError {
  let data = @json.parse(
    @utf8.decode(model),
    reject_duplicate_keys=true,
    preserve_number_repr=true,
    max_nesting_depth=205,
  ) catch {
    _ => raise LogError::Invalid("invalid ONNX JSON")
  }
  onnx_json_message("ModelProto", data, 1).bytes()
}
