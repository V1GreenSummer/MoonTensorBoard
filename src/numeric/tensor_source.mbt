///|
/// Materialize a community tensor in logical row-major order. Keep the
/// storage dtype, including int32 (MoonBit lists of Int32 default to int64).
pub impl NumericSource for @tensor.Tensor with fn to_numeric_array(self) {
  let dense = self.contiguous() catch {
    e => raise LogError::Invalid(Show::to_string(e))
  }
  let out = Buffer()
  let dtype = match dense.data {
    F32(values) => {
      for v in values {
        out.write_float_le(v)
      }
      1
    }
    F64(values) => {
      for v in values {
        out.write_double_le(v)
      }
      2
    }
    I32(values) => {
      for v in values {
        out.write_int_le(v)
      }
      3
    }
    I64(values) => {
      for v in values {
        out.write_int64_le(v)
      }
      9
    }
    U8(values) => {
      for v in values {
        out.write_byte(v)
      }
      4
    }
    I8(values) => {
      for v in values {
        out.write_byte(v)
      }
      6
    }
    Bool(values) => {
      for v in values {
        out.write_byte(if v { 1 } else { 0 })
      }
      10
    }
  }
  NumericArray::from_bytes(dtype, dense.shape, out.to_bytes())
}
