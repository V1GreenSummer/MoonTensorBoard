///|
/// Encode a dense little-endian tensor as a NumPy v1 file. The data starts at
/// a 64-byte boundary. No object serialization is used.
pub fn NumericArray::to_npy(self : NumericArray) -> Bytes raise LogError {
  self.check_shape()
  guard self.shape.length() <= 64 else {
    raise LogError::Invalid("too many dimensions")
  }
  let desc = match self.dtype {
    1 => "<f4"
    2 => "<f8"
    3 => "<i4"
    4 => "|u1"
    5 => "<i2"
    6 => "|i1"
    9 => "<i8"
    10 => "|b1"
    17 => "<u2"
    19 => "<f2"
    22 => "<u4"
    23 => "<u8"
    _ => raise LogError::Invalid("unsupported NPY type")
  }
  let dims = self.shape.map(x => x.to_string()).join(", ") +
    (if self.shape.length() == 1 { "," } else { "" })
  let text = @utf8.encode(
    "{'descr': '" +
    desc +
    "', 'fortran_order': False, 'shape': (" +
    dims +
    "), }",
  )
  let padding = (64 - (11 + text.length()) % 64) % 64
  let out = Buffer()
  out.write_bytesview(b"\x93NUMPY\x01\x00")
  out.write_uint16_le((text.length() + padding + 1).to_uint16())
  out.write_bytesview(text)
  out.write_bytesview(Bytes::make(padding, 32))
  out.write_byte(10)
  out.write_bytesview(self.data)
  out.to_bytes()
}

///|
/// Convert scalars or rectangular, nested JSON lists. Parse with
/// preserve_number_repr=true to distinguish integers from decimal values.
pub fn NumericArray::from_json_values(
  value : Json,
) -> NumericArray raise LogError {
  let dims = []
  let leaves = []
  let mut rank = -1
  let mut signed = false
  let mut unsigned = false
  let mut floating = false
  fn visit(v : Json, depth : Int32) -> Unit raise LogError {
    match v {
      Array(items) => {
        guard depth < 64 && (rank < 0 || depth < rank) else {
          raise LogError::Invalid("invalid array rank")
        }
        if dims.length() == depth {
          dims.push(items.length())
        }
        guard dims[depth] == items.length() else {
          raise LogError::Invalid("ragged numeric list")
        }
        for item in items {
          visit(item, depth + 1)
        }
      }
      _ => {
        guard dims.length() == depth && (rank < 0 || rank == depth) else {
          raise LogError::Invalid("ragged numeric list")
        }
        rank = depth
        match v {
          True | False => ()
          Number(_, repr=Some(literal)) if !literal.contains(".") &&
            !literal.contains("e") &&
            !literal.contains("E") =>
            if (Some(@string.parse_int64(literal)) catch { _ => None })
              is Some(_) {
              signed = true
            } else {
              ignore(
                @string.parse_uint64(literal) catch {
                  _ => raise LogError::Invalid("integer outside 64-bit range")
                },
              )
              unsigned = true
            }
          Number(_, ..) => floating = true
          _ => raise LogError::Invalid("expected numeric data")
        }
        leaves.push(v)
      }
    }
  }
  visit(value, 0)
  let dtype = if floating || leaves.is_empty() || (signed && unsigned) {
    2
  } else if unsigned {
    23
  } else if signed {
    9
  } else {
    10
  }
  let b = Buffer()
  for v in leaves {
    let (n, literal) = match v {
      Number(n, repr~) => (n, repr.unwrap_or(""))
      True => (1.0, "1")
      _ => (0.0, "0")
    }
    match dtype {
      10 => b.write_byte(n.to_int().to_byte())
      9 =>
        b.write_int64_le(
          @string.parse_int64(literal) catch {
            _ => raise LogError::Invalid("invalid signed integer")
          },
        )
      23 =>
        b.write_uint64_le(
          @string.parse_uint64(literal) catch {
            _ => raise LogError::Invalid("invalid unsigned integer")
          },
        )
      _ => b.write_double_le(n)
    }
  }
  NumericArray::from_bytes(dtype, dims, b.to_bytes())
}
