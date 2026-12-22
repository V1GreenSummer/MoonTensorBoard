///|
/// Fixed Huffman codes per RFC 1951 section 3.2.6. DEFLATE packs extra
/// bits low bit first and the Huffman code itself high bit first.
fn reverse_code(code : Int32, n : Int32) -> Int32 {
  let mut value = 0
  for i = 0; i < n; i = i + 1 {
    value = (value << 1) | ((code >> i) & 1)
  }
  value
}

///|
let literals : FixedArray[(Int32, Int32)] = FixedArray::makei(288, i => {
  if i < 144 {
    (reverse_code(48 + i, 8), 8)
  } else if i < 256 {
    (reverse_code(400 + i - 144, 9), 9)
  } else if i < 280 {
    (reverse_code(i - 256, 7), 7)
  } else {
    (reverse_code(192 + i - 280, 8), 8)
  }
})

///|
let length_base : FixedArray[Int32] = [
  3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83,
  99, 115, 131, 163, 195, 227, 258,
]

///|
/// Build length-limited canonical codes. Heap order includes depth to
/// reproduce the choice between equally frequent subtrees.
fn png_tree(
  freq : FixedArray[Int32],
  limit : Int32,
) -> FixedArray[(Int32, Int32)] {
  let n = freq.length()
  let weight = FixedArray::make(n * 2, 0)
  let depth = FixedArray::make(n * 2, 0)
  let parent = FixedArray::make(n * 2, 0)
  let heap = [0]
  let mut last = -1
  for i = 0; i < n; i = i + 1 {
    if freq[i] != 0 {
      heap.push(i)
      weight[i] = freq[i]
      last = i
    }
  }
  while heap.length() < 3 {
    let i = if last < 2 {
      last += 1
      last
    } else {
      0
    }
    heap.push(i)
    weight[i] = 1
  }
  fn before(a : Int32, b : Int32) -> Bool {
    weight[a] < weight[b] || (weight[a] == weight[b] && depth[a] <= depth[b])
  }
  fn sink(start : Int32) -> Unit {
    let node = heap[start]
    let mut i = start
    while 2 * i < heap.length() {
      let j = if 2 * i + 1 < heap.length() &&
        before(heap[2 * i + 1], heap[2 * i]) {
        2 * i + 1
      } else {
        2 * i
      }
      if before(node, heap[j]) {
        break
      }
      heap[i] = heap[j]
      i = j
    }
    heap[i] = node
  }
  for i = (heap.length() - 1) / 2; i > 0; i = i - 1 {
    sink(i)
  }
  let order = []
  let mut next = n
  while heap.length() > 2 {
    let a = heap[1]
    heap[1] = heap.pop().unwrap()
    sink(1)
    let b = heap[1]
    order.push(a)
    order.push(b)
    weight[next] = weight[a] + weight[b]
    depth[next] = depth[a].max(depth[b]) + 1
    parent[a] = next
    parent[b] = next
    heap[1] = next
    next += 1
    sink(1)
  }
  let lengths = FixedArray::make(2 * n, 0)
  let counts = FixedArray::make(limit + 1, 0)
  let mut overflow = 0
  for i = order.length() - 1; i >= 0; i = i - 1 {
    let node = order[i]
    let size = lengths[parent[node]] + 1
    if size > limit {
      overflow += 1
    }
    lengths[node] = size.min(limit)
    if node < n {
      counts[lengths[node]] += 1
    }
  }
  if overflow > 0 {
    while overflow > 0 {
      let mut k = limit - 1
      while counts[k] == 0 {
        k -= 1
      }
      counts[k] -= 1
      counts[k + 1] += 2
      counts[limit] -= 1
      overflow -= 2
    }
    let mut i = 0
    for k = limit; k > 0; k = k - 1 {
      for j = 0; j < counts[k]; j = j + 1 {
        while order[i] >= n {
          i += 1
        }
        lengths[order[i]] = k
        i += 1
      }
    }
  }
  let codes = FixedArray::make(limit + 1, 0)
  for i = 1; i <= limit; i = i + 1 {
    codes[i] = (codes[i - 1] + counts[i - 1]) << 1
  }
  FixedArray::makei(last + 1, i => {
    let k = lengths[i]
    let c = reverse_code(codes[k], k)
    codes[k] += 1
    (c, k)
  })
}

///|
fn png_runs(
  tree : FixedArray[(Int32, Int32)],
  runs : Array[(Int32, Int32, Int32)],
) -> Unit {
  for i = 0; i < tree.length(); {
    let (_, k) = tree[i]
    let mut j = i + 1
    while j < tree.length() && tree[j].1 == k {
      j += 1
    }
    let mut count = j - i
    if k != 0 {
      runs.push((k, 0, 0))
      count -= 1
    }
    while count >= 3 {
      if k != 0 {
        let m = count.min(6)
        runs.push((16, m - 3, 2))
        count -= m
      } else if count <= 10 {
        runs.push((17, count - 3, 3))
        count = 0
      } else {
        let m = count.min(138)
        runs.push((18, m - 11, 7))
        count -= m
      }
    }
    while count > 0 {
      runs.push((k, 0, 0))
      count -= 1
    }
    continue j
  }
}

///|
priv struct PngBits {
  out : Buffer
  mut bits : Int32
  mut used : Int32
}

///|
fn PngBits::put(self : PngBits, x : Int32, n : Int32) -> Unit {
  self.bits = self.bits | (x << self.used)
  self.used += n
  while self.used >= 8 {
    self.out.write_byte(self.bits.to_byte())
    self.bits = self.bits >> 8
    self.used -= 8
  }
}

///|
fn PngBits::align(self : PngBits) -> Unit {
  if self.used > 0 {
    self.put(0, 8 - self.used)
  }
}

///|
fn PngBits::code(self : PngBits, pair : (Int32, Int32)) -> Unit {
  self.put(pair.0, pair.1)
}

///|
let png_distances : FixedArray[(Int32, Int32)] = FixedArray::makei(30, i => {
  (reverse_code(i, 5), 5)
})

///|
fn PngBits::block(
  self : PngBits,
  data : Bytes,
  start : Int32,
  end : Int32,
  final_block : Bool,
  tokens : Array[(Int32, Int32, Int32, Int32)],
) -> Unit {
  let lf = FixedArray::make(286, 0)
  let df = FixedArray::make(30, 0)
  lf[256] = 1
  let mut extra = 0
  for (l, _, d, _) in tokens {
    lf[l] += 1
    if l > 256 {
      df[d] += 1
      if l < 285 {
        extra += ((l - 257) / 4 - 1).max(0)
      }
      extra += (d / 2 - 1).max(0)
    }
  }
  let lt = png_tree(lf, 15)
  let dt = png_tree(df, 15)
  let runs = []
  png_runs(lt, runs)
  png_runs(dt, runs)
  let cf = FixedArray::make(19, 0)
  for (k, _, _) in runs {
    cf[k] += 1
  }
  let ct = png_tree(cf, 7)
  let order = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]
  fn size(i : Int32) -> Int32 {
    if i < ct.length() {
      ct[i].1
    } else {
      0
    }
  }
  let mut count = 19
  while count > 4 && size(order[count - 1]) == 0 {
    count -= 1
  }
  let mut fixed = 3 + extra
  let mut dynamic = fixed + 14 + 3 * count
  for (k, _, bits) in runs {
    dynamic += ct[k].1 + bits
  }
  for i = 0; i < lt.length(); i = i + 1 {
    fixed += lf[i] * literals[i].1
    dynamic += lf[i] * lt[i].1
  }
  for i = 0; i < dt.length(); i = i + 1 {
    fixed += df[i] * 5
    dynamic += df[i] * dt[i].1
  }
  let f = (fixed + 7) / 8
  let g = (dynamic + 7) / 8
  self.put(if final_block { 1 } else { 0 }, 1)
  let n = end - start
  // Stored blocks require the original bytes to remain in the sliding window.
  let window_start = (end - 32506).max(0) / 32768 * 32768
  if start >= window_start && n <= 65535 && n + 4 <= f.min(g) {
    self.put(0, 2)
    self.align()
    self.out.write_uint16_le(n.to_uint16())
    self.out.write_uint16_le((65535 - n).to_uint16())
    self.out.write_bytesview(data[start:end])
    return
  }
  let (lc, dc) = if f <= g {
    self.put(1, 2)
    (literals, png_distances)
  } else {
    self.put(2, 2)
    self.put(lt.length() - 257, 5)
    self.put(dt.length() - 1, 5)
    self.put(count - 4, 4)
    for i = 0; i < count; i = i + 1 {
      self.put(size(order[i]), 3)
    }
    for (k, value, bits) in runs {
      self.code(ct[k])
      self.put(value, bits)
    }
    (lt, dt)
  }
  for (l, x, d, y) in tokens {
    self.code(lc[l])
    if l > 256 {
      if l >= 265 && l < 285 {
        self.put(x, (l - 257) / 4 - 1)
      }
      self.code(dc[d])
      if d >= 4 {
        self.put(y, d / 2 - 1)
      }
    }
  }
  self.code(lc[256])
}

///|
/// Filtered zlib level 6, memory level 9. Keep a pending match until
/// the following position has had a chance to produce a longer match.
pub fn encode(data : Bytes) -> Bytes {
  let out : PngBits = { out: Buffer(), bits: 0, used: 0, }
  let head = FixedArray::make(65536, 0)
  let prev = FixedArray::make(data.length().min(32768), 0)
  let tokens = []
  let n = data.length()
  fn insert(i : Int32) -> Int32 {
    if n - i < 3 {
      return 0
    }
    let key = (
        (data[i].to_int() << 12) ^
        (data[i + 1].to_int() << 6) ^
        data[i + 2].to_int()
      ) &
      65535
    let candidate = head[key]
    prev[i & 32767] = candidate
    head[key] = i
    candidate
  }
  let mut start = 0
  let mut pos = 0
  let mut pending = false
  let mut length = 2
  let mut distance = 0
  while pos < n {
    let mut candidate = insert(pos)
    let mut best = length
    let mut dist = 0
    let cap = (n - pos).min(258)
    if length < 16 && candidate > 0 && pos - candidate <= 32506 {
      let mut budget = if length >= 8 { 32 } else { 128 }
      while budget > 0 && best < cap {
        if data[pos + best] == data[candidate + best] {
          let mut k = 0
          while k < cap && data[pos + k] == data[candidate + k] {
            k += 1
          }
          if k > best {
            best = k
            dist = pos - candidate
            if best >= 128 {
              break
            }
          }
        }
        candidate = prev[candidate & 32767]
        if candidate <= 0 || pos - candidate >= 32506 {
          break
        }
        budget -= 1
      }
    }
    if best <= 5 || dist == 0 {
      best = 2
    }
    if length >= 3 && best <= length {
      let mut index = 0
      while index < 28 && length_base[index + 1] <= length {
        index += 1
      }
      let d = distance - 1
      let bits = (30 - d.clz()).max(0)
      tokens.push(
        (
          257 + index,
          length - length_base[index],
          2 * bits + (d >> bits),
          d & ((1 << bits) - 1),
        ),
      )
      let end = pos + length - 1
      pos += 1
      while pos < end {
        ignore(insert(pos))
        pos += 1
      }
      pending = false
      length = 2
    } else {
      if pending {
        tokens.push((data[pos - 1].to_int(), 0, 0, 0))
      }
      pending = true
      length = best
      distance = dist
      pos += 1
    }
    if tokens.length() == 32767 {
      let end = if pending { pos - 1 } else { pos }
      out.block(data, start, end, false, tokens)
      start = end
      tokens.clear()
    }
  }
  if pending {
    tokens.push((data[n - 1].to_int(), 0, 0, 0))
  }
  out.block(data, start, n, true, tokens)
  out.align()
  out.out.to_bytes()
}
