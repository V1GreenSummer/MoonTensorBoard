///|
priv struct TextCursor {
  data : BytesView
  mut pos : Int32
}

///|
fn TextCursor::take(self : TextCursor, n : Int32) -> BytesView raise LogError {
  let p = self.pos
  guard n >= 0 && n <= self.data.length() - p else {
    raise LogError::Corrupt("truncated protobuf")
  }
  self.pos += n
  self.data[p:p + n]
}

///|
fn text_cursor(data : BytesView) -> TextCursor {
  { data, pos: 0, }
}
