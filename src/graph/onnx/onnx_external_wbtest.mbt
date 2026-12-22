///|
fn external_model(path : String, offset : String, length : String) -> Bytes {
  let tensor = msg()
  tensor.num(2, 2L)
  tensor.num(1, 3L)
  tensor.blob(9, b"stale bytes")
  for
    (key, value) in [("location", path), ("offset", offset), ("length", length)] {
    let pair = msg()
    pair.str(1, key)
    pair.str(2, value)
    tensor.sub(13, pair)
  }
  tensor.num(14, 1L)
  let attr = msg()
  attr.str(1, "value")
  attr.sub(5, tensor)
  attr.num(20, 4L)
  let node = msg()
  node.str(2, "y")
  node.str(4, "Constant")
  node.sub(5, attr)
  let graph = msg()
  graph.sub(1, node)
  let model = msg()
  model.sub(7, graph)
  model.bytes()
}

///|
test "ONNX external data replaces raw data and clears location entries" {
  let model = external_model("./weights/data.bin", "1", "3")
  let files : Map[String, Bytes] = { "weights/data.bin": b"abcde" }
  let actual = onnx_graph(model, tensorboardx=true, external_data=files)
  let expected =
    #|graph {node {output:"y" op_type:"Constant" attribute {
    #|  name:"value" type:TENSOR t {dims:3 data_type:2 raw_data:"bcd" data_location:DEFAULT}
    #|}}}
  assert_eq(
    actual,
    onnx_graph(@utf8.encode(expected), format="textproto", tensorboardx=true),
  )
}

///|
test "ONNX external bounds reject negative, overflowing or absent ranges" {
  let files : Map[String, Bytes] = { "f": b"12345" }
  for
    (path, start, count) in [
      ("f", "-1", "2"),
      ("f", "0", "-1"),
      ("f", "6", "0"),
      ("f", "2", "4"),
      ("f", "1", "9223372036854775807"),
      ("f", "9223372036854775808", "0"),
      ("other", "0", "0"),
      ("f", "bad", "1"),
    ] {
    assert_true(
      (Ok(
        onnx_graph(
          external_model(path, start, count),
          tensorboardx=true,
          external_data=files,
        ),
      ) catch {
        e => Err(e)
      })
      is Err(LogError::Invalid(_)),
    )
  }
  ignore(
    onnx_graph(
      external_model("f", "5", "0"),
      tensorboardx=true,
      external_data=files,
      max_external_bytes=0L,
    ),
  )
}

///|
test "ONNX external location normalization stays inside the model directory" {
  assert_eq(onnx_location("./weights/../dir//./data.bin"), "dir/data.bin")
  for
    name in [
      "", "/absolute", "..", "./../outside", "dir/../../outside", "x\\y", "C:/file",
      "u\u0000v", "dir/", "dir/.", "a..b",
    ] {
    assert_true(
      (Ok(onnx_location(name)) catch { e => Err(e) })
      is Err(LogError::Invalid(_)),
    )
  }
}

///|
async test "read external tensor from a nonzero file offset" {
  let dir = @fs.tmpdir(prefix="onnx")
  defer @fs.remove(dir, recursive=true)
  let model = external_model("data.bin", "1", "3")
  let path = dir + "/tiny.onnx"
  @fs.write_binary(path, model)
  @fs.write_binary(dir + "/data.bin", b"abcde")
  let graph = load_onnx_graph(path)
  assert_eq(
    graph,
    onnx_graph(model, tensorboardx=true, external_data={ "data.bin": b"abcde" }),
  )
  @fs.write_binary(dir + "/data.bin", b"ab")
  assert_true((Ok(load_onnx_graph(path)) catch { e => Err(e) }) is Err(_))
}
