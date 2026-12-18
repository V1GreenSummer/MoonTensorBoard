///|
test "OpenVINO nested bodies cannot overwrite top-level ids" {
  let nodes = openvino_graph(
    (
      #|<?xml version="1.0"?>
      #|<net><layers>
      #|<layer id="1" name="a > b &amp; &amp;gt; &#x1F525;&#33;" type="Loop">
      #|  <body><layers><layer id="1" name="private"/></layers><edges/></body>
      #|</layer>
      #|<layer id="2" name="out"/>
      #|</layers><edges><edge from-layer="1" to-layer="2"/></edges>
      #|<rt_info><![CDATA[<layer id="2"/>]]></rt_info></net>
    ),
  )
  assert_eq(nodes.length(), 2)
  assert_eq(nodes[0].name, "a > b & &gt; 🔥!")
  assert_eq(nodes[1].inputs[0], nodes[0].name)
}

///|
test "OpenVINO rejects malformed input and does not resolve external entities" {
  for
    xml in [
      "<net><layers/><edges></net>", "<net><layers/><edges/>", "<net><layers><layer id='0' name='&#xD800;'/></layers><edges/></net>",
      "<net><layers><layer id='0' name='&unknown;'/></layers><edges/></net>", "<net><layers><layer id='0' name='&#1114112;'/></layers><edges/></net>",
      "<net><layers><layer id='0' id='1' name='same'/></layers><edges/></net>", "<!DOCTYPE net SYSTEM 'external'><net><layers/><edges/></net>",
    ] {
    assert_true(
      (Ok(ir_topology(xml, compat=true)) catch { e => Err(e) })
      is Err(LogError::Invalid(_)),
    )
  }
}

///|
test "OpenVINO byte encodings preserve non-ASCII layer names" {
  let xml = ir_decode(
    b"<?xml version='1.0' encoding='Windows-1252'?><net><layers><layer id='1' name='Caf\xe9 \x80 &#x1f525;'/></layers><edges/></net>",
  )
  assert_eq(openvino_graph(xml)[0].name, "Café € 🔥")
  assert_true(
    ir_decode(b"<?xml version='1.0' encoding='KOI8-R'?>\xf4\xc5\xd3\xd4").has_suffix(
      "Тест",
    ),
  )
  assert_eq(ir_encodings.length(), 26)
  for _, table in ir_encodings {
    assert_eq(table.length(), 128)
  }
}
