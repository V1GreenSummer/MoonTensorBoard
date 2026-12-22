///|
/// A serialized tensorboardX.Summary. Constructors are synchronous and perform no I/O.
pub struct Summary {
  raw : Bytes
}

///|
fn single_summary(v : Proto) -> Summary {
  let s = msg()
  s.sub(1, v)
  { raw: s.bytes(), }
}

///|
/// Preserve unknown plugin metadata when combining summaries.
pub fn Summary::merge(parts : Array[Summary]) -> Summary {
  let out = Buffer()
  for part in parts {
    out.write_bytesview(part.raw)
  }
  { raw: out.to_bytes(), }
}

///|
pub fn Summary::values(self : Summary) -> Array[SummaryValue] raise LogError {
  let values = []
  let s = cursor(self.raw)
  while s.next() is Some(v) {
    if v.id == 1 && v.wire == 2 {
      values.push(decode_value(v.data))
    }
  }
  values
}

///|
pub fn Summary::event(
  self : Summary,
  step~ : Int64 = 0L,
  walltime~ : Double = 0.0,
) -> Event raise LogError {
  Event::new(what=Summary(self.raw), step~, walltime~)
}

///|
pub fn Summary::parse(raw : Bytes) -> Summary raise LogError {
  let s : Summary = { raw, }
  ignore(s.values())
  s
}

///|
pub fn Summary::scalar(
  compat~ : Bool = true,
  tag : String,
  x : Double,
  display_name~ : String = "",
  summary_description~ : String = "",
  input_warn~ : (String) -> Unit = message => println(message),
) -> Summary raise LogError {
  if compat && !x.is_finite() {
    input_warn("NaN or Inf found in input tensor.")
  }
  let v = value(clean_tag(tag, compat~), allow_empty=compat)
  v.f32(2, x)
  if !display_name.is_empty() || !summary_description.is_empty() {
    let meta = msg()
    if !display_name.is_empty() {
      meta.str(2, display_name)
    }
    if !summary_description.is_empty() {
      meta.str(3, summary_description)
    }
    v.sub(9, meta)
  }
  single_summary(v)
}

///|
/// Row-major float32 values. Use an empty shape for a scalar.
pub fn Summary::tensor(
  tag : String,
  data : Array[Double],
  shape~ : Array[Int32],
) -> Summary raise LogError {
  let v = value(tag)
  v.sub(8, float_tensor(data, shape))
  plugin(v, "tensors", b"")
  single_summary(v)
}

///|
/// Match TensorBoardX's text tag suffix and rank-one DT_STRING tensor.
pub fn Summary::text(
  compat~ : Bool = true,
  tag : String,
  text : String,
) -> Summary raise LogError {
  guard compat || !tag.is_empty() else {
    raise LogError::Invalid("empty text tag")
  }
  let v = value(tag + "/text_summary")
  let t = tensor_header(7, [1], 1)
  t.str(8, text)
  v.sub(8, t)
  plugin(v, "text", b"")
  single_summary(v)
}

///|
pub fn[T : NumericSource] Summary::numeric_tensor(
  tag : String,
  array : T,
) -> Summary raise LogError {
  let array = array.to_numeric_array()
  let width = scalar_width(array.dtype)
  let tensor = tensor_header(
    array.dtype,
    array.shape,
    array.data.length() / width,
  )
  tensor.blob(4, array.data)
  let v = value(tag)
  v.sub(8, tensor)
  plugin(v, "tensors", b"")
  single_summary(v)
}
