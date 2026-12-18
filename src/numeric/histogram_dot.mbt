///|
/// Shift a nonnegative significand with a 52-bit low limb. Jam every
/// discarded nonzero bit into the low bit for round-to-nearest-even.
fn hist_shift(hi : UInt64, lo : UInt64, n : Int32) -> (UInt64, UInt64) {
  if n == 0 {
    return (hi, lo)
  }
  if n <= 52 {
    let lost = if lo << (64 - n) == 0UL { 0UL } else { 1UL }
    return (hi >> n, ((hi << (52 - n)) & 0xfffffffffffffUL) | (lo >> n) | lost)
  }
  let shift = n - 52
  if shift >= 64 {
    return (0UL, if hi == 0UL && lo == 0UL { 0UL } else { 1UL })
  }
  let lost = if lo == 0UL && hi << (64 - shift) == 0UL { 0UL } else { 1UL }
  (hi >> n.min(63), ((hi >> shift) & 0xfffffffffffffUL) | lost)
}

///|
/// Fused x*x + sum for nonnegative dot products. Split the 53-bit
/// significand into 27 and 26 bits so every partial product is exact.
/// Align before rounding to avoid rounding the product twice.
fn hist_square_add(x : Double, sum : Double, single : Bool) -> Double {
  if !x.is_finite() || !sum.is_finite() || sum == 0.0 {
    let y = x * x + sum
    return if single { Float::from_double(y).to_double() } else { y }
  }
  let bits = x.abs().reinterpret_as_uint64()
  let xe = (bits >> 52).to_int()
  if xe == 0 {
    return sum
  }
  let mask = 0xfffffffffffffUL
  let unit = 0x10000000000000UL
  let m = (bits & mask) | unit
  let a = m >> 26
  let b = m & 0x3ffffffUL
  let cross = a * b
  let tail = b * b + ((cross & 0x1ffffffUL) << 27)
  let head = a * a + (cross >> 25) + (tail >> 52)
  let y = sum.reinterpret_as_uint64()
  let ye = (y >> 52).to_int()
  let ym = (y & mask) | (if ye == 0 { 0UL } else { unit })
  let product_exp = 2 * xe - 1023
  let min_exp = if single { 897 } else { 1 }
  let exp = product_exp.max(ye).max(min_exp)
  let (ph, pl) = hist_shift(head, tail & mask, exp - product_exp)
  let (sh, sl) = hist_shift(ym, 0UL, exp - ye.max(1))
  let low = pl + sl
  let high = ph + sh + (low >> 52)
  let carry = if high >= unit * 4UL {
    2
  } else if high >= unit * 2UL {
    1
  } else {
    0
  }
  let power = exp + carry
  if power >= 2047 {
    return 1.0 / 0.0
  }
  let (sig, rem) = hist_shift(
    high,
    low & mask,
    carry + (if single { 29 } else { 0 }),
  )
  let halfway = unit >> 1
  let rounded = if rem > halfway || (rem == halfway && sig % 2UL == 1UL) {
    sig + 1UL
  } else {
    sig
  }
  if single {
    if power > 1150 || (power == 1150 && rounded >= 0x1000000UL) {
      return 1.0 / 0.0
    }
    if power == 897 {
      return rounded.to_double() * 1.401298464324817e-45
    }
  }
  let mantissa = if single { rounded << 29 } else { rounded }
  (((power - 1).to_uint64() << 52) + mantissa).reinterpret_as_double()
}

///|
/// Match the four vector accumulators and horizontal adds of the Haswell
/// NumPy/OpenBLAS dot kernel. The scalar remainder is not fused.
fn hist_dot_block(
  xs : Array[Double],
  start : Int32,
  end : Int32,
  single : Bool,
) -> Double {
  let half = if single { 4 } else { 2 }
  let width = half * 8
  let stop = end - (end - start) % width
  let mut dot = 0.0
  if stop > start {
    let lanes = FixedArray::make(width, 0.0)
    for i = start; i < stop; i = i + width {
      for j in 0..<width {
        lanes[j] = hist_square_add(xs[i + j], lanes[j], single)
      }
    }
    fn add(a : Double, b : Double) -> Double {
      if single {
        Float::from_double(a + b).to_double()
      } else {
        a + b
      }
    }
    for i in 0..<half {
      let mut s = 0.0
      for j in 0..<2 {
        let k = i + j * 4 * half
        s = add(
          s,
          add(
            add(lanes[k], lanes[k + half]),
            add(lanes[k + 2 * half], lanes[k + 3 * half]),
          ),
        )
      }
      lanes[i] = s
    }
    dot = add(lanes[0], lanes[1])
    if single {
      dot = add(dot, add(lanes[2], lanes[3]))
    }
  }
  let mut rest = 0.0
  for i in stop..<end {
    let square = xs[i] * xs[i]
    if single {
      rest += Float::from_double(square).to_double()
    } else {
      dot += square
    }
  }
  if single {
    Float::from_double(dot + rest).to_double()
  } else {
    dot
  }
}

///|
/// Large double-precision arrays are split into equal contiguous blocks
/// by OpenBLAS. Recreate that order serially when a thread count is set.
fn hist_dot(xs : Array[Double]) -> Double {
  let n = xs.length()
  if n <= 10000 {
    return hist_dot_block(xs, 0, n, false)
  }
  let mut blocks = 1
  for key in ["OPENBLAS_NUM_THREADS", "GOTO_NUM_THREADS", "OMP_NUM_THREADS"] {
    if @env.get_env_var(key) is Some(raw) {
      let count = @string.parse_int(raw[:]) catch { _ => 0 }
      if count > 0 {
        blocks = count.min(64)
        break
      }
    }
  }
  let mut dot = 0.0
  let mut start = 0
  for i in 0..<blocks {
    let end = start + n / blocks + (if i < n % blocks { 1 } else { 0 })
    dot += hist_dot_block(xs, start, end, false)
    start = end
  }
  dot
}
