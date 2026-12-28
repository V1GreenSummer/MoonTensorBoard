// RGB median cut for the adaptive GIF palette. References: Pillow 13.0.0
// src/libImaging/Quant.c and QuantHeap.c. See src/media/NOTICE for attribution.

///|
priv struct GifFrame {
  colors : Array[Int32]
  indices : Bytes
}

///|
priv struct ColorBox {
  keys : Array[Int32]
  count : Int32
  mut children : (ColorBox, ColorBox)?
}

///|
// Equal populations stay below their parent when inserted. On removal,
// prefer the left child and move it up on ties. This affects which boxes
// are split when the palette reaches its 256-entry limit.
fn push_box(heap : Array[ColorBox], box : ColorBox) -> Unit {
  let mut k = heap.length()
  heap.push(box)
  while k > 0 {
    let parent = (k - 1) / 2
    if heap[parent].count >= box.count {
      break
    }
    heap[k] = heap[parent]
    k = parent
  }
  heap[k] = box
}

///|
fn pop_box(heap : Array[ColorBox]) -> ColorBox {
  let box = heap[0]
  let tail = heap.pop().unwrap()
  if !heap.is_empty() {
    let mut k = 0
    while k * 2 + 1 < heap.length() {
      let mut child = k * 2 + 1
      if child + 1 < heap.length() && heap[child + 1].count > heap[child].count {
        child += 1
      }
      if tail.count > heap[child].count {
        break
      }
      heap[k] = heap[child]
      k = child
    }
    heap[k] = tail
  }
  box
}

///|
// A histogram along the chosen axis gives the weighted median without
// repeatedly sorting pixels. Keep equal channel values on the same side.
fn ColorBox::split(
  self : ColorBox,
  counts : Map[Int32, Int32],
) -> (ColorBox, ColorBox) {
  let mut best = -1
  let mut axis = 0
  let mut lowest = 0
  for (shift, weight) in [(16, 77), (8, 150), (0, 29)] {
    let mut lo = 255
    let mut hi = 0
    for key in self.keys {
      let x = (key >> shift) & 255
      lo = lo.min(x)
      hi = hi.max(x)
    }
    let score = (hi - lo) * weight
    if score > best {
      best = score
      axis = shift
      lowest = lo
    }
  }
  let histogram = Array::make(256, 0)
  for key in self.keys {
    histogram[(key >> axis) & 255] += counts[key]
  }
  let mut threshold = 255
  let mut total = 0
  while threshold > lowest {
    total += histogram[threshold]
    if total > self.count / 2 {
      break
    }
    threshold -= 1
  }
  // When the lowest value alone holds the median, isolate that value.
  threshold = threshold.max(lowest + 1)
  let left : ColorBox = { keys: [], count: total, children: None, }
  let right : ColorBox = {
    keys: [],
    count: self.count - total,
    children: None,
  }
  for key in self.keys {
    if ((key >> axis) & 255) >= threshold {
      left.keys.push(key)
    } else {
      right.keys.push(key)
    }
  }
  self.keys.clear()
  self.children = Some((left, right))
  (left, right)
}

///|
fn ColorBox::number(
  self : ColorBox,
  boxes : Map[Int32, Int32],
  next : Int32,
) -> Int32 {
  match self.children {
    Some((left, right)) => right.number(boxes, left.number(boxes, next))
    None => {
      for key in self.keys {
        boxes[key] = next
      }
      next + 1
    }
  }
}

///|
fn color_distance(a : Int32, b : Int32) -> Int32 {
  let r = (a >> 16) - (b >> 16)
  let g = ((a >> 8) & 255) - ((b >> 8) & 255)
  let blue = (a & 255) - (b & 255)
  r * r + g * g + blue * blue
}

///|
fn adaptive_frame(rgb : Bytes) -> GifFrame {
  let boxes : Map[Int32, Int32] = Map([])
  let mut mask = 0xffffff
  // Cap the histogram, retaining the original RGB samples for averaging.
  // Rebuild with one fewer bit per channel if the histogram overflows.
  while true {
    for i = 0; i < rgb.length(); i = i + 3 {
      let key = rgb_key(rgb, i) & mask
      boxes[key] = boxes.get(key).unwrap_or(0) + 1
      if boxes.length() > 65536 {
        break
      }
    }
    if boxes.length() <= 65536 {
      break
    }
    mask = (mask << 1) & 0xfefefe
    boxes.clear()
  }
  let root : ColorBox = {
    keys: boxes.keys().to_array(),
    count: rgb.length() / 3,
    children: None,
  }
  let heap = [root]
  let mut leaves = 1
  while leaves < 256 && !heap.is_empty() {
    let box = pop_box(heap)
    if box.keys.length() < 2 {
      continue
    }
    let (left, right) = box.split(boxes)
    push_box(heap, left)
    push_box(heap, right)
    leaves += 1
  }
  let n = root.number(boxes, 0)
  if n == boxes.length() && mask == 0xffffff {
    let colors = Array::make(n, 0)
    for key, index in boxes {
      colors[index] = key
    }
    let indices = Bytes::makei(rgb.length() / 3, i => {
      boxes[rgb_key(rgb, i * 3)].to_byte()
    })
    return { colors, indices, }
  }
  let totals = Array::make(n, 0)
  let sums = Array::makei(n, _ => Array::make(3, 0UL))
  for i = 0; i < rgb.length(); i = i + 3 {
    let index = boxes[rgb_key(rgb, i) & mask]
    totals[index] += 1
    for c in 0..<3 {
      sums[index][c] += rgb[i + c].to_uint64()
    }
  }
  let colors = Array::makei(n, i => {
    let count = totals[i].to_uint64()
    let mut color = 0
    for sum in sums[i] {
      color = (color << 8) | ((sum + count / 2UL) / count).to_int()
    }
    color
  })
  // Pack distance and palette index into one sort key. By the triangle
  // inequality, centers farther than twice the initial error cannot win.
  let neighbors = Array::makei(n, i => {
    let row = Array::makei(n, j => {
      (color_distance(colors[i], colors[j]) << 8) | j
    })
    row.sort()
    row
  })
  let indices = Bytes::makei(rgb.length() / 3, i => {
    let color = rgb_key(rgb, i * 3)
    let box = boxes[color & mask]
    let mut winner = box
    let mut distance = color_distance(color, colors[box])
    let limit = distance * 4
    for pair in neighbors[box] {
      if pair >> 8 > limit {
        break
      }
      let candidate = pair & 255
      let error = color_distance(color, colors[candidate])
      if error < distance {
        distance = error
        winner = candidate
      }
    }
    winner.to_byte()
  })
  { colors, indices, }
}

///|
/// Preserve the relative order of used palette entries after nearest-color
/// lookup. Some median-cut centers are never actually selected.
fn GifFrame::compact(self : GifFrame, force~ : Bool = false) -> GifFrame {
  if !force && self.indices.length() >= 512 * 512 {
    return self
  }
  let remap = FixedArray::make(self.colors.length(), -1)
  for x in self.indices {
    remap[x.to_int()] = 0
  }
  let colors = []
  for i, color in self.colors {
    if remap[i] == 0 {
      remap[i] = colors.length()
      colors.push(color)
    }
  }
  if colors.length() == self.colors.length() {
    return self
  }
  let indices = Bytes::makei(self.indices.length(), i => {
    remap[self.indices[i].to_int()].to_byte()
  })
  { colors, indices, }
}
