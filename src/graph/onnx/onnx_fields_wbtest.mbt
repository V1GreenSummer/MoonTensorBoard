///|
test "ONNX merges model and tensor fragments in wire order" {
  let a = msg()
  a.str(8, "old")
  a.num(1, 2L)
  let b = msg()
  b.str(8, "new")
  b.num(1, 3L)
  let attr = msg()
  attr.sub(5, a)
  attr.sub(5, b)
  attr.num(20, 4L)
  attr.num(20, 45L)
  assert_eq(legacy_attr(attr.bytes()), "dims: 2\ndims: 3\nname: \"new\"\n = 4")
  let graph = msg()
  graph.str(2, "demo")
  let input = msg()
  input.str(1, "x")
  let second = msg()
  second.sub(11, input)
  let model = msg()
  model.sub(7, graph)
  model.sub(7, second)
  assert_eq(
    onnx_graph(model.bytes(), tensorboardx=true),
    legacy_onnx(second.bytes()),
  )
}

///|
test "ONNX JSON, textproto and binary agree on constants and integer limits" {
  let json =
    #|{"graph":{"node":[{"opType":"Example","output":["y"],"attribute":[
    #|{"name":"raw","s":"AP8=","type":"STRING"},
    #|{"name":"values","ints":[-9223372036854775808,"9223372036854775807",63],"type":7}]}]}}
  let pbtxt =
    #|graph {node <op_type: "Ex" "ample"; output: "y"
    #|  attribute: [
    #|    {name:"raw" s:"\000\xff" type:STRING},
    #|    {name:"values" ints:[-9223372036854775808,9223372036854775807,077] type:INTS}
    #|  ] # end attributes
    #|>}
  let a = msg()
  a.str(1, "raw")
  a.blob(4, b"\x00\xff")
  a.num(20, 3L)
  let b = msg()
  b.str(1, "values")
  b.num(8, -9223372036854775808L)
  b.num(8, 9223372036854775807L)
  b.num(8, 63L)
  b.num(20, 7L)
  let node = msg()
  node.str(2, "y")
  node.str(4, "Example")
  node.sub(5, a)
  node.sub(5, b)
  let graph = msg()
  graph.sub(1, node)
  let model = msg()
  model.sub(7, graph)
  for tensorboardx in [true, false] {
    let expected = onnx_graph(model.bytes(), tensorboardx~)
    assert_eq(
      onnx_graph(@utf8.encode(json), format="json", tensorboardx~),
      expected,
    )
    assert_eq(
      onnx_graph(@utf8.encode(pbtxt), format="textproto", tensorboardx~),
      expected,
    )
  }
}

///|
test "ONNX rejects invalid JSON fields, textproto and formats" {
  for
    (format, source) in [
      ("json", "{\"graph\":{},\"graph\":{}}"),
      ("json", "{\"graph\":{\"unknown\":0}}"),
      ("textproto", "graph { node {op_type: 'A' op_type: 'B'} }"),
      ("textproto", "graph {name: '\\U00110000'}"),
      ("textproto", "graph {node {attribute {ints: [1,2}}}"),
      ("unknown", ""),
    ] {
    assert_true(
      (Ok(onnx_graph(@utf8.encode(source), format~, tensorboardx=true)) catch {
        e => Err(e)
      })
      is Err(_),
    )
  }
}
