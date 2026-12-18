///|
pub fn unicode_alnum(c : Char) -> Bool {
  unicode_in_ranges(c, tag_ranges)
}

///|
fn unicode_in_ranges(c : Char, ranges : Array[(Int32, Int32)]) -> Bool {
  let n = c.to_int()
  let mut lo = 0
  let mut hi = ranges.length()
  while lo < hi {
    let mid = lo + (hi - lo) / 2
    let (first, last) = ranges[mid]
    if n < first {
      hi = mid
    } else if n > last {
      lo = mid + 1
    } else {
      return true
    }
  }
  false
}

///|
pub fn printable(c : Char) -> Bool {
  unicode_in_ranges(c, printable_ranges)
}

///|
pub fn glyph(c : Char) -> Bytes {
  label_glyph(c)
}
