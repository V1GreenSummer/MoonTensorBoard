///|
/// Implement this for a tensor provider that can export CPU storage.
/// No Python interpreter or framework-specific runtime is required.
pub(open) trait NumericSource {
  fn to_numeric_array(Self) -> NumericArray raise LogError
}

///|
pub impl NumericSource for NumericArray with fn to_numeric_array(self) {
  self
}

///|
pub extend NumericArray with NumericSource::{to_numeric_array}

///|
/// Convert a scalar, nested rectangular array or tensor provider without
/// modifying its storage. Non-finite reductions warn and preserve the values.
pub fn[T : NumericSource] make_np(
  value : T,
  warn~ : (String) -> Unit = message => println(message),
) -> NumericArray raise LogError {
  check_nan(value.to_numeric_array(), warn~)
}

///|
/// Check the reduction without changing the original shape, dtype or payload.
pub fn check_nan(
  a : NumericArray,
  warn~ : (String) -> Unit = message => println(message),
) -> NumericArray raise LogError {
  a.check_shape()
  if a.dtype == 1 || a.dtype == 2 || a.dtype == 19 {
    let width = scalar_width(a.dtype)
    let b = a.data
    let total = pairwise_sum(b.length() / width, a.dtype != 2, i => {
      let offset = i * width
      match a.dtype {
        1 => Float::reinterpret_from_uint(read32(b, offset)).to_double()
        2 => read64(b, offset).reinterpret_as_double()
        _ => half_float(b[offset].to_int() + 256 * b[offset + 1].to_int())
      }
    })
    if !total.is_finite() || (a.dtype == 19 && total.abs() >= 65520.0) {
      warn("NaN or Inf found in input tensor.")
    }
  }
  a
}

///|
/// Match check_nan for flat Double arrays without encoding a temporary tensor.
pub fn check_double_input(
  values : Array[Double],
  warn : (String) -> Unit,
) -> Unit {
  if !pairwise_sum(values.length(), false, i => values[i]).is_finite() {
    warn("NaN or Inf found in input tensor.")
  }
}

///|
/// Elements provide a storage type even for empty lists.
pub(open) trait NumericElement {
  fn numeric_dtype() -> Int32
  fn append_numeric(Self, Buffer) -> Unit
  fn element_shape(Self) -> Array[Int32]? raise LogError = _
}

///|
impl NumericElement with fn element_shape(_self) {
  None
}

///|
pub impl[T : NumericElement] NumericElement for Array[T] with fn numeric_dtype() {
  T::numeric_dtype()
}

///|
pub impl[T : NumericElement] NumericElement for Array[T] with fn append_numeric(
  self,
  out,
) {
  for item in self {
    item.append_numeric(out)
  }
}

///|
pub impl[T : NumericElement] NumericElement for Array[T] with fn element_shape(
  self,
) {
  let shape = [self.length()]
  if !self.is_empty() {
    let inner = self[0].element_shape()
    for i in 1..<self.length() {
      guard self[i].element_shape() == inner else {
        raise LogError::Invalid("ragged numeric input")
      }
    }
    if inner is Some(dims) {
      shape.append(dims)
    }
  }
  Some(shape)
}

///|
pub impl[T : NumericElement] NumericSource for Array[T] with fn to_numeric_array(
  self,
) {
  guard NumericElement::element_shape(self) is Some(shape) else {
    raise LogError::Invalid("missing array shape")
  }
  let out = Buffer()
  NumericElement::append_numeric(self, out)
  NumericArray::from_bytes(T::numeric_dtype(), shape, out.to_bytes())
}

///|
pub impl NumericElement for Int32 with fn numeric_dtype() {
  9
}

///|
pub impl NumericElement for Int32 with fn append_numeric(self, out) {
  out.write_int64_le(self.to_int64())
}

///|
pub impl NumericSource for Int32 with fn to_numeric_array(self) {
  numeric_scalar(self)
}

///|
pub impl NumericElement for Int64 with fn numeric_dtype() {
  9
}

///|
pub impl NumericElement for Int64 with fn append_numeric(self, out) {
  out.write_int64_le(self)
}

///|
pub impl NumericSource for Int64 with fn to_numeric_array(self) {
  numeric_scalar(self)
}

///|
pub impl NumericElement for UInt64 with fn numeric_dtype() {
  23
}

///|
pub impl NumericElement for UInt64 with fn append_numeric(self, out) {
  out.write_uint64_le(self)
}

///|
pub impl NumericSource for UInt64 with fn to_numeric_array(self) {
  numeric_scalar(self)
}

///|
pub impl NumericElement for Double with fn numeric_dtype() {
  2
}

///|
pub impl NumericElement for Double with fn append_numeric(self, out) {
  out.write_double_le(self)
}

///|
pub impl NumericSource for Double with fn to_numeric_array(self) {
  numeric_scalar(self)
}

///|
pub impl NumericElement for Float with fn numeric_dtype() {
  1
}

///|
pub impl NumericElement for Float with fn append_numeric(self, out) {
  out.write_float_le(self)
}

///|
pub impl NumericSource for Float with fn to_numeric_array(self) {
  numeric_scalar(self)
}

///|
pub impl NumericElement for Byte with fn numeric_dtype() {
  4
}

///|
pub impl NumericElement for Byte with fn append_numeric(self, out) {
  out.write_byte(self)
}

///|
pub impl NumericSource for Byte with fn to_numeric_array(self) {
  numeric_scalar(self)
}

///|
pub impl NumericElement for Bool with fn numeric_dtype() {
  10
}

///|
pub impl NumericElement for Bool with fn append_numeric(self, out) {
  out.write_byte(if self { 1 } else { 0 })
}

///|
pub impl NumericSource for Bool with fn to_numeric_array(self) {
  numeric_scalar(self)
}

///|
fn[T : NumericElement] numeric_scalar(x : T) -> NumericArray raise LogError {
  let buf = Buffer()
  x.append_numeric(buf)
  NumericArray::from_bytes(T::numeric_dtype(), [], buf.to_bytes())
}

///|
/// Pairwise reduction for dense C-order NumPy data. Intermediate additions
/// in half and single precision arrays use a float32 accumulator.
pub fn pairwise_sum(
  length : Int32,
  narrow : Bool,
  get : (Int32) -> Double,
) -> Double {
  fn add(a : Double, b : Double) -> Double {
    if narrow {
      Float::from_double(a + b).to_double()
    } else {
      a + b
    }
  }
  let lanes = FixedArray::make(8, 0.0)
  fn block(start : Int32, n : Int32) -> Double {
    if n > 128 {
      let left = n / 16 * 8
      let first = block(start, left)
      let second = block(start + left, n - left)
      return add(first, second)
    }
    let mut total = -0.0
    let mut i = 0
    if n >= 8 {
      for j in 0..<8 {
        lanes[j] = get(start + j)
      }
      i = 8
      while i <= n - 8 {
        for j in 0..<8 {
          lanes[j] = add(lanes[j], get(start + i + j))
        }
        i += 8
      }
      total = add(
        add(add(lanes[0], lanes[1]), add(lanes[2], lanes[3])),
        add(add(lanes[4], lanes[5]), add(lanes[6], lanes[7])),
      )
    }
    while i < n {
      total = add(total, get(start + i))
      i += 1
    }
    total
  }
  // A contiguous reduction uses one recursive tree over the full array.
  // Add the reduction identity to normalize a negative zero result.
  add(0.0, block(0, length))
}
