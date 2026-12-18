///|
/// ElementTree finds the first unqualified layers and edges directly
/// below the root. Children of these sections can have any tag name.
fn ir_entries(
  xml : String,
  compat : Bool,
  visit : (String, Map[String, String]) -> Unit raise LogError,
) -> Unit raise LogError {
  let reader = @xml.NamespaceReader::from_string(xml)
  let mut depth = 0
  let mut section = ""
  let mut layers = false
  let mut edges = false
  for ;; {
    let event = reader.read_event() catch {
      e => raise LogError::Invalid("invalid OpenVINO XML: " + e.to_string())
    }
    match event.kind {
      Start(elem) | Empty(elem) => {
        if depth == 1 {
          section = ""
          if elem.name.namespace_uri is None {
            match elem.name.local_name {
              "layers" if !layers => {
                layers = true
                section = "layers"
              }
              "edges" if !edges => {
                edges = true
                section = "edges"
              }
              _ => ()
            }
          }
        } else if depth == 2 && !section.is_empty() {
          let attrs = Map([])
          for a in elem.attributes {
            if a.name.namespace_uri is None {
              attrs[a.name.local_name] = a.value
            }
          }
          visit(section, attrs)
        }
        if event.kind is Start(_) {
          depth += 1
        }
      }
      End(_) => depth -= 1
      DocType(_) => raise LogError::Invalid("OpenVINO DTD is not supported")
      Eof => break
      _ => ()
    }
  }
  guard layers && (edges || !compat) else {
    raise LogError::Invalid("invalid OpenVINO XML")
  }
}

///|
/// Only the declaration is available before decoding a single-byte IR.
fn ir_encoding(xml : StringView) -> String? raise LogError {
  guard xml.has_prefix("<?xml") &&
    xml.length() > 5 &&
    (xml[5] == ' ' || xml[5] == '\r' || xml[5] == '\n' || xml[5] == '\t') else {
    return None
  }
  guard xml.split_once("?>") is Some((decl, _)) else {
    raise LogError::Invalid("invalid XML declaration")
  }
  // The parser only sees a decoded prefix here. The byte order is checked
  // by ir_decode against the original input, including BOM-less UTF-16.
  let reader = @xml.Reader::from_string("\uFEFF" + decl.to_owned() + "?>")
  let event = reader.read_event() catch {
    e => raise LogError::Invalid(e.to_string())
  }
  guard event.kind is Decl(encoding~, ..) else {
    raise LogError::Invalid("invalid XML declaration")
  }
  guard encoding is Some(raw) else { return None }
  let key = raw.to_lower().replace_all(old="_", new="-")
  Some(ir_aliases.get(key).unwrap_or(key))
}

///|
pub fn ir_decode(data : Bytes) -> String raise LogError {
  let invalid = LogError::Invalid("invalid OpenVINO XML encoding")
  let order = match data[:] {
    [.. b"\xff\xfe", ..] | [.. b"<\x00", ..] => "utf-16le"
    [.. b"\xfe\xff", ..] | [.. b"\x00<", ..] => "utf-16be"
    _ => ""
  }
  if !order.is_empty() {
    let xml = @utf16.decode(
      data[:],
      ignore_bom=true,
      endianness=if order == "utf-16le" { Little } else { Big },
    ) catch {
      _ => raise invalid
    }
    if ir_encoding(xml[:]) is Some(name) && name != "utf-16" && name != order {
      raise invalid
    }
    // Retain a Unicode signature for the parser after decoding UTF-16.
    return "\uFEFF" + xml
  }
  let payload = match data[:] {
    [.. b"\xef\xbb\xbf", ..] => data[3:]
    _ => data[:]
  }
  let encoding = if payload.has_prefix(b"<?xml") &&
    payload.find(b"?>") is Some(end) {
    let decl = @utf8.decode(payload[:end + 2]) catch { _ => raise invalid }
    ir_encoding(decl[:]).unwrap_or("utf-8")
  } else {
    "utf-8"
  }
  if encoding == "utf-8" || encoding == "ascii" {
    if encoding == "ascii" {
      for b in payload {
        guard b < 128 else { raise invalid }
      }
    }
    return @utf8.decode(payload) catch { _ => raise invalid }
  }
  guard ir_encodings.get(encoding) is Some(table) else { raise invalid }
  let out = StringBuilder()
  for b in payload {
    let n = b.to_int()
    let code = if n < 128 { n } else { table[n - 128].to_int() }
    guard code != 0xfffd else { raise invalid }
    out.write_char(code.unsafe_to_char())
  }
  out.to_string()
}
