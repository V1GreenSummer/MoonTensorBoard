///|
/// Return significant digits and the power of ten of the leading digit.
/// Input must be nonzero and finite.
pub fn onnx_exact_digits(x : Double) -> (String, Int32) {
  let bits = x.abs().reinterpret_as_uint64()
  let exponent = (bits >> 52).to_int()
  let fraction = (bits & 0xfffffffffffffUL) +
    (if exponent == 0 { 0UL } else { 0x10000000000000UL })
  let zeros = fraction.ctz()
  let shift = exponent.max(1) - 1075 + zeros
  let m = @bigint.BigInt::from_uint64(fraction >> zeros)
  let exact = if shift >= 0 {
    m.shl(shift)
  } else {
    m * @bigint.BigInt::from_int(5).pow(@bigint.BigInt::from_int(-shift))
  }
  let digits = exact.to_string()
  let exp = digits.length() - 1 + shift.min(0)
  (digits, exp)
}

///|
/// Protobuf tries %g at FLT_DIG / DBL_DIG and retries at 9 / 17 digits
/// if the short representation would change the value on a round trip.
/// Build an exact decimal significand from the IEEE binary fraction so
/// rounding is performed once, including halfway cases and subnormals.
pub fn onnx_decimal(x : Double, single : Bool) -> String {
  let (digits, exp) = onnx_exact_digits(x)
  let sign = if x < 0.0 { "-" } else { "" }
  let brief = onnx_g(digits, exp, if single { 6 } else { 15 })
  let trial = @string.parse_double(brief[:]) catch { _ => 0.0 }
  let parsed = if single {
    Float::from_double(trial).to_double()
  } else {
    trial
  }
  if parsed == x.abs() {
    return sign + brief
  }
  sign + onnx_g(digits, exp, if single { 9 } else { 17 })
}

///|
pub fn onnx_g(digits : String, exponent : Int32, precision : Int32) -> String {
  let mut exp = exponent
  let mut body = digits
  if body.length() > precision {
    let head = digits[:precision]
    let next = digits[precision]
    let odd = head[precision - 1].to_int() % 2 == 1
    let up = next > '5' ||
      (
        next == '5' &&
        (odd || !digits[precision + 1:].trim_start(chars="0").is_empty())
      )
    if up {
      // At most 17 digits, even after carrying into the next decade.
      let mut n = 0L
      for c in head {
        n = n * 10L + (c.to_int() - 48).to_int64()
      }
      body = (n + 1L).to_string()
      if body.length() > precision {
        exp += 1
      }
    } else {
      body = head.to_owned()
    }
  }
  let s = body.trim_end(chars="0")
  if exp < -4 || exp >= precision {
    let suffix = if s.length() > 1 { "." + s[1:].to_owned() } else { "" }
    return s[:1].to_owned() +
      suffix +
      "e" +
      (if exp < 0 { "-" } else { "+" }) +
      (if exp.abs() < 10 { "0" } else { "" }) +
      exp.abs().to_string()
  }
  if exp < 0 {
    return "0." + "0".repeat(-exp - 1) + s.to_owned()
  }
  if exp + 1 >= s.length() {
    return s.to_owned() + "0".repeat(exp + 1 - s.length())
  }
  s[:exp + 1].to_owned() + "." + s[exp + 1:].to_owned()
}
