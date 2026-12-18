///|
/// Numeric tensor in C order with TensorFlow dtype and little-endian storage.
/// The original bytes preserve large integers and floating-point bit patterns.
pub struct NumericArray {
  dtype : Int32
  shape : Array[Int32]
  data : Bytes
}

///|
pub fn scalar_width(dtype : Int32) -> Int32 raise LogError {
  match dtype {
    4 | 6 | 10 => 1
    5 | 17 | 19 => 2
    1 | 3 | 22 => 4
    2 | 9 | 23 => 8
    _ => raise LogError::Invalid("unsupported numeric dtype")
  }
}

///|
/// NumPy uses the same f16 descriptor for multiple incompatible ABIs.
pub(all) enum LongDoubleFormat {
  X87
  Binary128
}

///|
/// Parse numeric .npy versions 1 to 3. Reject pickle/object and structured
/// data. The header is treated as data and never evaluated as code.
pub fn decode_npy(
  raw : Bytes,
  long_double? : LongDoubleFormat,
) -> NumericArray raise LogError {
  guard raw.length() >= 12 && raw[:6] == b"\x93NUMPY"[:] && raw[7] == 0 else {
    raise LogError::Invalid("bad NPY signature")
  }
  let (start, len) = match raw[6] {
    1 => (10, raw[8].to_int() + 256 * raw[9].to_int())
    2 | 3 => (12, read32(raw, 8).reinterpret_as_int())
    _ => raise LogError::Invalid("unsupported NPY version")
  }
  guard len > 0 && len <= raw.length() - start && len <= 1048576 else {
    raise LogError::Invalid("invalid NPY header size")
  }
  let header = @utf8.decode_lossy(raw[start:start + len]).replace_all(
    old="\"",
    new="'",
  )
  fn field(key : String) -> StringView raise LogError {
    guard header.split_once("'" + key + "'") is Some((_, tail)) &&
      tail.trim().has_prefix(":") else {
      raise LogError::Invalid("missing NPY field " + key)
    }
    tail.trim()[1:].trim()
  }
  let spec = field("descr")
  guard spec.has_prefix("'") &&
    spec[1:].split_once("'") is Some((desc, _)) &&
    desc.length() >= 2 else {
    raise LogError::Invalid("expected a numeric array")
  }
  let dtype = match desc[1:] {
    "b1" => 10
    "u1" => 4
    "i1" => 6
    "u2" => 17
    "i2" => 5
    "i4" => 3
    "u4" => 22
    "i8" => 9
    "u8" => 23
    "f2" => 19
    "f4" => 1
    "f8" => 2
    "f16" => {
      guard long_double is Some(_) else {
        raise LogError::Invalid("specify X87 or Binary128 for NPY f16")
      }
      2
    }
    _ => raise LogError::Invalid("unsupported or non-numeric NPY dtype")
  }
  let width = if desc[1:] == "f16" { 16 } else { scalar_width(dtype) }
  guard desc[0] == '<' || desc[0] == '>' || (desc[0] == '|' && width == 1) else {
    raise LogError::Invalid("unsupported NPY endianness")
  }
  let layout = field("fortran_order")
  let order = if layout.has_prefix("True") {
    4
  } else if layout.has_prefix("False") {
    5
  } else {
    0
  }
  guard order > 0 &&
    (
      layout[order:].trim().has_prefix(",") ||
      layout[order:].trim().has_prefix("}")
    ) else {
    raise LogError::Invalid("missing NPY layout")
  }
  let dims = field("shape")
  guard dims.has_prefix("(") && dims[1:].split_once(")") is Some((tuple, _)) else {
    raise LogError::Invalid("invalid NPY shape")
  }
  let shape = []
  let mut size = 1
  let parts = tuple.split(",").collect()
  for i, part in parts {
    let item = part.trim()
    if item.is_empty() {
      guard i == parts.length() - 1 else {
        raise LogError::Invalid("missing NPY dimension")
      }
      continue
    }
    let dim = @string.parse_int(item) catch {
      _ => raise LogError::Invalid("invalid NPY dimension")
    }
    guard dim >= 0 &&
      (dim == 0 || size <= 2147483647 / dim) &&
      shape.length() < 64 else {
      raise LogError::Invalid("invalid NPY shape")
    }
    shape.push(dim)
    size *= dim
  }
  let src = raw[start + len:]
  guard src.length() % width == 0 && src.length() / width == size else {
    raise LogError::Invalid("NPY payload length mismatch")
  }
  let flip = desc[0] == '>' && width > 1
  let column_major = layout.has_prefix("True") && shape.length() > 1
  if !flip && !column_major && width != 16 {
    return { dtype, shape, data: src.to_owned(), }
  }
  let out = Buffer()
  for i = 0; i < size; i = i + 1 {
    let mut offset = i
    if column_major {
      offset = 0
      let mut index = i
      for j = shape.length() - 1; j >= 0; j = j - 1 {
        offset = offset * shape[j] + index % shape[j]
        index = index / shape[j]
      }
    }
    if width == 16 && long_double is Some(format) {
      let pos = offset * width
      let bytes = if flip {
        Bytes::makei(16, i => src[pos + 15 - i])
      } else {
        src[pos:pos + 16].to_owned()
      }
      out.write_uint64_le(narrow_float(bytes, format))
      continue
    }
    for k = 0; k < width; k = k + 1 {
      out.write_byte(
        src[offset * width + (if flip { width - 1 - k } else { k })],
      )
    }
  }
  { dtype, shape, data: out.to_bytes(), }
}

///|
pub fn half_float(bits : Int32) -> Double {
  let sign = if bits >= 32768 { -1.0 } else { 1.0 }
  let exp = (bits >> 10) & 31
  let mantissa = bits & 1023
  if exp == 0 {
    return sign * mantissa.to_double() / 16777216.0
  }
  let exponent = if exp == 31 { 255 } else { exp + 112 }
  sign *
  Float::reinterpret_from_uint(
    ((exponent << 23) | (mantissa << 13)).reinterpret_as_uint(),
  ).to_double()
}

///|
/// Convert values for scalar, histogram, audio and other summaries.
/// Large 64-bit integers may round here. add_numeric_tensor preserves bytes.
pub fn NumericArray::values(
  self : NumericArray,
) -> Array[Double] raise LogError {
  let width = scalar_width(self.dtype)
  let b = self.data
  guard b.length() % width == 0 else {
    raise LogError::Invalid("invalid numeric content")
  }
  Array::makei(b.length() / width, i => self.sample_at(i * width))
}

///|
/// Byte offset into previously validated numeric storage.
pub fn NumericArray::sample_at(self : NumericArray, pos : Int32) -> Double {
  let b = self.data
  match self.dtype {
    1 => Float::reinterpret_from_uint(read32(b, pos)).to_double()
    2 => read64(b, pos).reinterpret_as_double()
    3 => read32(b, pos).reinterpret_as_int().to_double()
    4 => b[pos].to_double()
    6 =>
      if b[pos] >= 128 {
        b[pos].to_double() - 256.0
      } else {
        b[pos].to_double()
      }
    9 => read64(b, pos).reinterpret_as_int64().to_double()
    10 => if b[pos] == 0 { 0.0 } else { 1.0 }
    22 => read32(b, pos).to_double()
    23 => read64(b, pos).to_double()
    _ => {
      let x = b[pos].to_int() + 256 * b[pos + 1].to_int()
      if self.dtype == 19 {
        half_float(x)
      } else if self.dtype == 5 && x >= 32768 {
        (x - 65536).to_double()
      } else {
        x.to_double()
      }
    }
  }
}

///|
/// Convert extended precision to TensorFlow DT_DOUBLE, rounding once, ties to even.
/// Keep the top 64 significand bits and a sticky bit for binary128's low tail.
pub fn narrow_float(
  bytes : Bytes,
  format : LongDoubleFormat,
) -> UInt64 raise LogError {
  let low = read64(bytes, 0)
  let (se, sig, sticky) = match format {
    X87 => (bytes[8].to_int() + 256 * bytes[9].to_int(), low, false)
    Binary128 => {
      let high = read64(bytes, 8)
      (
        (high >> 48).to_int(),
        0x8000000000000000UL | (high << 15) | (low >> 49),
        low << 15 != 0UL,
      )
    }
  }
  let sign = if se >= 32768 { 0x8000000000000000UL } else { 0UL }
  let exp = (se & 32767) - 16383
  if exp == 16384 && (sig != 0x8000000000000000UL || sticky) {
    return sign | 0x7ff8000000000000UL
  }
  guard exp == -16383 || sig >> 63 == 1UL else {
    raise LogError::Invalid("invalid extended significand")
  }
  if exp > 1023 {
    return sign | 0x7ff0000000000000UL
  }
  if exp < -1075 {
    return sign
  }
  if exp == -1075 {
    return sign | (if sig > 0x8000000000000000UL || sticky { 1UL } else { 0UL })
  }
  let shift = 11 + (-1022 - exp).max(0)
  let half = 1UL << (shift - 1)
  let tail = sig & ((1UL << shift) - 1UL)
  let retained = sig >> shift
  let inc = tail > half || (tail == half && (sticky || (retained & 1UL) == 1UL))
  let base = (exp + 1022).max(0).to_uint64() << 52
  sign | (base + retained + (if inc { 1UL } else { 0UL }))
}

///|
/// Read a flat TensorProto payload without assuming a shape.
pub fn decode_numbers(
  dtype : Int32,
  data : Bytes,
) -> Array[Double] raise LogError {
  let a : NumericArray = { dtype, shape: [], data, }
  a.values()
}
