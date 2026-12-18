///|
fn onnx_scalars(
  f : Field,
  t : String,
  python : Bool,
) -> Array[String] raise LogError {
  let out = []
  fn push(n : UInt64) -> Unit {
    let value = match t {
      "float" =>
        onnx_float(
          Float::reinterpret_from_uint(n.to_uint()).to_double(),
          single=true,
          python~,
        )
      "double" => onnx_float(n.reinterpret_as_double(), python~)
      "uint64" => n.to_string()
      "int32" => n.to_int().to_string()
      "int64" => n.reinterpret_as_int64().to_string()
      _ => if python { n.to_string() } else { onnx_enum(t, n.to_int()) }
    }
    out.push(value)
  }
  if f.wire == 2 {
    let c = cursor(f.data)
    while c.pos < f.data.length() {
      match t {
        "float" => push(read32(c.take(4), 0).to_uint64())
        "double" => push(read64(c.take(8), 0))
        _ => push(c.varint())
      }
    }
  } else {
    push(f.n)
  }
  out
}

///|
fn onnx_text(
  data : BytesView,
  kind : String,
  indent : String,
  weights? : OnnxWeights,
) -> String raise LogError {
  let out = StringBuilder()
  write_onnx_text(out, data, kind, indent, 0, weights)
  out.to_string()
}

///|
/// A nested If adds GraphProto, NodeProto and AttributeProto levels.
/// Share the output buffer so each descendant is written only once.
fn write_onnx_text(
  out : StringBuilder,
  data : BytesView,
  kind : String,
  indent : String,
  depth : Int32,
  weights : OnnxWeights?,
) -> Unit raise LogError {
  guard depth <= 100 else { raise LogError::Invalid("ONNX message too deep") }
  for f in onnx_render_fields(data, kind, weights) {
    let (label, t, _) = onnx_field(kind, f.id)
    let prefix = indent + label
    match t {
      "string" | "bytes" =>
        out.write_string(
          prefix + ": " + onnx_quote(f.data, utf8=t == "string") + "\n",
        )
      "float"
      | "double"
      | "uint64"
      | "int64"
      | "int32"
      | "AttributeType"
      | "DataLocation" =>
        for v in onnx_scalars(f, t, false) {
          out.write_string(prefix + ": " + v + "\n")
        }
      _ => {
        out.write_string(prefix + " {\n")
        write_onnx_text(
          out,
          f.data,
          t,
          indent + "  ",
          depth + 1,
          if t == "SparseTensorProto" {
            None
          } else {
            weights
          },
        )
        out.write_string(indent + "}\n")
      }
    }
  }
}

///|
/// Lists of GraphProto use ONNX's short repr, unlike a single graph.
fn graph_list_entry(data : BytesView) -> String raise LogError {
  let out = StringBuilder()
  out.write_string("GraphProto('" + string_field(data, 2) + "'")
  for
    (id, key, unit) in [
      (11, "input", "inputs"),
      (12, "output", "outputs"),
      (5, "initializer", "initializers"),
      (1, "node", "nodes"),
      (13, "value_info", "value_info"),
    ] {
    let n = repeated_bytes(data, id).length()
    if n > 0 {
      out.write_string(", \{key}=<\{n} \{unit}>")
    }
  }
  out.write_char(')')
  out.to_string()
}
