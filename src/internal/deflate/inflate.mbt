///|
pub(all) suberror DecodeError {
  Corrupt(String)
}

///|
/// Bit reader for verifying raw DEFLATE streams from the PNG encoder.
priv struct DeflateReader {
  data : BytesView
  mut bit : Int32
}

///|
fn DeflateReader::take(
  self : DeflateReader,
  n : Int32,
) -> Int32 raise DecodeError {
  guard self.bit + n <= self.data.length() * 8 else {
    raise Corrupt("short DEFLATE stream")
  }
  let mut value = 0
  for i in 0..<n {
    value = value |
      (((self.data[self.bit >> 3].to_int() >> (self.bit & 7)) & 1) << i)
    self.bit += 1
  }
  value
}

///|
priv struct PrefixTree {
  counts : Array[Int32]
  symbols : Array[Int32]
}

///|
fn prefix_tree(lengths : Array[Int32]) -> PrefixTree raise DecodeError {
  let counts = Array::make(16, 0)
  let symbols = []
  let mut available = 1
  for depth in 1..<=15 {
    for i, n in lengths {
      if n == depth {
        symbols.push(i)
        counts[depth] += 1
      }
    }
    available = available * 2 - counts[depth]
    guard available >= 0 else { raise Corrupt("invalid Huffman tree") }
  }
  { counts, symbols, }
}

///|
fn DeflateReader::symbol(
  self : DeflateReader,
  tree : PrefixTree,
) -> Int32 raise DecodeError {
  let mut offset = 0
  let mut code = 0
  for depth in 1..<=15 {
    code = code * 2 + self.take(1)
    if code < tree.counts[depth] {
      return tree.symbols[offset + code]
    }
    code -= tree.counts[depth]
    offset += tree.counts[depth]
  }
  raise Corrupt("invalid Huffman symbol")
}

///|
fn DeflateReader::trees(
  self : DeflateReader,
) -> (PrefixTree, PrefixTree) raise DecodeError {
  let nl = self.take(5) + 257
  let nd = self.take(5) + 1
  let nc = self.take(4) + 4
  let order = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]
  let clen = Array::make(19, 0)
  for i in 0..<nc {
    clen[order[i]] = self.take(3)
  }
  let alphabet = prefix_tree(clen)
  let lengths = []
  while lengths.length() < nl + nd {
    let (value, count) = match self.symbol(alphabet) {
      16 => {
        guard !lengths.is_empty() else {
          raise Corrupt("missing previous code length")
        }
        (lengths[lengths.length() - 1], self.take(2) + 3)
      }
      17 => (0, self.take(3) + 3)
      18 => (0, self.take(7) + 11)
      n => (n, 1)
    }
    for _ in 0..<count {
      lengths.push(value)
    }
  }
  guard nl <= 286 && lengths.length() == nl + nd && lengths[256] > 0 else {
    raise Corrupt("invalid DEFLATE code lengths")
  }
  (prefix_tree(lengths[:nl].to_owned()), prefix_tree(lengths[nl:].to_owned()))
}

///|
pub fn decode(data : BytesView, size : Int32) -> Bytes raise DecodeError {
  guard size >= 0 && size <= 16777216 && data.length() <= 33554432 else {
    raise Corrupt("archive entry too large")
  }
  let r : DeflateReader = { data, bit: 0, }
  let out = FixedArray::make(size, b'\x00')
  let mut pos = 0
  let mut last = false
  while !last {
    last = r.take(1) == 1
    let mode = r.take(2)
    if mode == 0 {
      r.bit = (r.bit + 7) & -8
      let n = r.take(16)
      guard r.take(16) + n == 65535 && pos + n <= size else {
        raise Corrupt("invalid uncompressed block")
      }
      for _ in 0..<n {
        out[pos] = r.take(8).to_byte()
        pos += 1
      }
      continue
    }
    let (lit, dist) = match mode {
      1 =>
        (
          prefix_tree(Array::makei(288, i => literals[i].1)),
          prefix_tree(Array::make(32, 5)),
        )
      2 => r.trees()
      _ => raise Corrupt("reserved DEFLATE block")
    }
    for ;; {
      let code = r.symbol(lit)
      if code == 256 {
        break
      }
      if code < 256 {
        guard pos < size else { raise Corrupt("unexpected extra bytes") }
        out[pos] = code.to_byte()
        pos += 1
        continue
      }
      guard code <= 285 else { raise Corrupt("invalid length code") }
      let i = code - 257
      let length = length_base[i] +
        r.take(if i == 28 { 0 } else { (i / 4 - 1).max(0) })
      let d = r.symbol(dist)
      guard d < 30 else { raise Corrupt("invalid distance code") }
      let bits = d / 2 - 1
      let back = if d < 4 {
        d + 1
      } else {
        ((2 + (d & 1)) << bits) + 1 + r.take(bits)
      }
      guard back <= pos && pos + length <= size else {
        raise Corrupt("invalid DEFLATE reference")
      }
      for _ in 0..<length {
        out[pos] = out[pos - back]
        pos += 1
      }
    }
  }
  guard pos == size && (r.bit + 7) / 8 == data.length() else {
    raise Corrupt("DEFLATE size mismatch")
  }
  Bytes::from_array(out[:])
}
