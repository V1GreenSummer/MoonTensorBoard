///|
/// A missing operand before a comma contributes an empty name, while a
/// trailing comma alone does not add an operand.
fn TextCursor::ir_operands(
  self : TextCursor,
  node : Proto,
  id : Int32,
) -> Unit raise LogError {
  while true {
    let c = self.ir_peek()
    if c == b',' {
      node.str(id, "")
    } else if c == b'"' || ir_alpha(c) {
      node.str(id, self.ir_name())
    } else {
      break
    }
    if !self.pb_accept(b',') {
      break
    }
  }
}

///|
fn TextCursor::ir_attributes(
  self : TextCursor,
  node : Proto,
  depth : Int32,
) -> Bool raise LogError {
  if !self.pb_accept(b'<') {
    return false
  }
  while true {
    let key = self.ir_id()
    node.sub(5, self.ir_attr(key, depth))
    if !self.pb_accept(b',') {
      break
    }
  }
  self.ir_expect(b'>')
  true
}

///|
fn TextCursor::ir_body(
  self : TextCursor,
  graph : Proto,
  field : Int32,
  depth : Int32,
) -> Unit raise LogError {
  self.ir_expect(b'{')
  while !self.pb_accept(b'}') {
    let node = msg()
    if self.pb_accept(b'[') {
      node.str(3, if self.ir_peek() == b']' { "" } else { self.ir_name() })
      self.ir_expect(b']')
    }
    self.ir_operands(node, 2)
    self.ir_expect(b'=')
    let mut op = if ir_alpha(self.ir_peek()) { self.ir_id() } else { "" }
    let domain = []
    while self.pb_accept(b'.') {
      if !op.is_empty() {
        domain.push(op)
      }
      op = self.ir_id()
    }
    node.str(7, domain.join("."))
    node.str(4, op)
    if self.pb_accept(b':') {
      node.str(8, self.ir_id())
    }
    let before = self.ir_attributes(node, depth)
    self.ir_expect(b'(')
    self.ir_operands(node, 1)
    self.ir_expect(b')')
    if !before {
      ignore(self.ir_attributes(node, depth))
    }
    graph.sub(field, node)
  }
}

///|
/// Function signatures store names separately from their optional types.
/// Initializers in graph inputs also appear in the graph's input list.
fn TextCursor::ir_values(
  self : TextCursor,
  p : Proto,
  field : Int32,
  close : Byte,
  depth : Int32,
  local_fn~ : Bool = false,
) -> Unit raise LogError {
  if self.pb_accept(close) {
    return
  }
  while true {
    let value = msg()
    let typ = if ir_is_type(self.ir_word()) {
      let typ = self.ir_type(depth)
      value.sub(2, typ.proto)
      Some(typ)
    } else {
      None
    }
    let name = self.ir_name()
    value.str(1, name)
    if local_fn {
      if field != 12 {
        p.str(field, name)
      }
      if field == 12 || typ is Some(_) {
        p.sub(12, value)
      }
    } else if field != 12 && self.pb_accept(b'=') {
      guard typ is Some(t) else {
        raise LogError::Invalid("missing ONNX initializer type")
      }
      p.sub(5, self.ir_tensor(t, name))
      if field == 11 {
        p.sub(11, value)
      }
    } else {
      p.sub(field, value)
    }
    if !self.pb_accept(b',') {
      break
    }
  }
  self.ir_expect(close)
}

///|
fn TextCursor::ir_graph(
  self : TextCursor,
  depth : Int32,
) -> Proto raise LogError {
  guard depth < 64 else { raise LogError::Invalid("ONNX graph nesting limit") }
  let graph = msg()
  graph.str(2, self.ir_name())
  if self.pb_accept(b'(') {
    self.ir_values(graph, 11, b')', depth)
  }
  self.ir_arrow()
  self.ir_expect(b'(')
  self.ir_values(graph, 12, b')', depth)
  if self.pb_accept(b'<') {
    self.ir_values(graph, 13, b'>', depth)
  }
  self.ir_body(graph, 1, depth)
  graph
}

///|
fn TextCursor::ir_header(
  self : TextCursor,
  p : Proto,
  local_fn : Bool,
) -> Unit raise LogError {
  if !self.pb_accept(b'<') {
    return
  }
  let kind = if local_fn { "FunctionProto" } else { "ModelProto" }
  while true {
    let key = self.ir_id()
    let id = onnx_id(kind, key)
    self.ir_expect(b':')
    match key {
      "ir_version" | "model_version" if !local_fn => p.num(id, self.ir_int())
      "opset_import" => self.ir_pairs(p, id, true)
      "metadata_props" if !local_fn => self.ir_pairs(p, id, false)
      "domain" | "doc_string" => p.str(id, self.ir_string())
      "producer_name" | "producer_version" if !local_fn =>
        p.str(id, self.ir_string())
      "overload" if local_fn => p.str(id, self.ir_string())
      _ => raise LogError::Invalid("unknown ONNX header field " + key)
    }
    if !self.pb_accept(b',') {
      break
    }
  }
  self.ir_expect(b'>')
}

///|
fn TextCursor::ir_function(self : TextCursor) -> Proto raise LogError {
  let p = msg()
  self.ir_header(p, true)
  p.str(1, self.ir_name())
  if self.pb_accept(b'<') {
    while true {
      let key = self.ir_name()
      if self.ir_peek() is (b':' | b'=') {
        p.sub(11, self.ir_attr(key, 0))
      } else {
        p.str(6, key)
      }
      if !self.pb_accept(b',') {
        break
      }
    }
    self.ir_expect(b'>')
  }
  self.ir_expect(b'(')
  self.ir_values(p, 4, b')', 0, local_fn=true)
  self.ir_arrow()
  self.ir_expect(b'(')
  self.ir_values(p, 5, b')', 0, local_fn=true)
  if self.pb_accept(b'<') {
    self.ir_values(p, 12, b'>', 0, local_fn=true)
  }
  self.ir_body(p, 7, 0)
  p
}

///|
fn onnx_ir(data : Bytes) -> Bytes raise LogError {
  ignore(@utf8.decode(data)) catch {
    _ => raise LogError::Invalid("invalid ONNX text encoding")
  }
  let c = text_cursor(data)
  let model = msg()
  c.ir_header(model, false)
  model.sub(7, c.ir_graph(0))
  c.pb_space()
  while c.pos < data.length() {
    model.sub(25, c.ir_function())
    c.pb_space()
  }
  model.bytes()
}
