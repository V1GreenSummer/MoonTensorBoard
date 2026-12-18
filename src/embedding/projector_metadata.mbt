///|
/// Typed rows for tensorboardX.embedding.make_tsv. Without a header each
/// element is converted with str(). With a header each cell uses str().
pub struct ProjectorMetadata {
  priv deferred : (Array[Json], Array[Json]?)?
  priv labels : Array[String]?
  priv header : Array[String]?
  priv rows : Array[Array[String]]?
}

///|
fn metadata_quote(s : String) -> String {
  let quote = if s.contains("'") && !s.contains("\"") { '"' } else { '\'' }
  let out = StringBuilder()
  out.write_char(quote)
  for c in s {
    match c {
      '\t' => out.write_string("\\t")
      '\r' => out.write_string("\\r")
      '\n' => out.write_string("\\n")
      _ if c == quote || c == '\\' => {
        out.write_char('\\')
        out.write_char(c)
      }
      _ if @textdata.printable(c) => out.write_char(c)
      _ => {
        let n = c.to_int()
        let size = if n <= 255 { 2 } else if n <= 65535 { 4 } else { 8 }
        out.write_string(
          if size == 2 {
            "\\x"
          } else if size == 4 {
            "\\u"
          } else {
            "\\U"
          },
        )
        for i = size - 1; i >= 0; i = i - 1 {
          out.write_char(
            "0123456789abcdef"[(n >> (4 * i)) & 15].to_int().unsafe_to_char(),
          )
        }
      }
    }
  }
  out.write_char(quote)
  out.to_string()
}

///|
fn metadata_field(value : Json, depth : Int32) -> String raise LogError {
  guard depth < 128 else {
    raise LogError::Invalid("metadata nested too deeply")
  }
  match value {
    Null => "None"
    True => "True"
    False => "False"
    Number(_, repr=Some(raw)) if !raw.contains(".") &&
      !raw.contains("e") &&
      !raw.contains("E") => if raw == "-0" { "0" } else { raw }
    Number(n, repr=Some(_)) => onnx_float(n, python=true)
    Number(n, repr=None) if !n.is_finite() ||
      n != n.trunc() ||
      (n == 0.0 && 1.0 / n < 0.0) => onnx_float(n, python=true)
    Number(_, ..) => value.stringify()
    String(text) => if depth == 0 { text } else { metadata_quote(text) }
    Array(xs) =>
      "[" + xs.map(x => metadata_field(x, depth + 1)).join(", ") + "]"
    Object(fields) => {
      let entries = []
      for key, field in fields {
        entries.push(
          metadata_quote(key) + ": " + metadata_field(field, depth + 1),
        )
      }
      "{" + entries.join(", ") + "}"
    }
  }
}

///|
/// Keep rows unformatted until add_embedding reaches the TSV write.
/// This preserves matrix validation, warnings and directory creation order.
pub fn ProjectorMetadata::for_embedding(
  values : Array[Json],
  header? : Array[Json],
) -> ProjectorMetadata {
  { deferred: Some((values, header)), labels: None, header: None, rows: None, }
}

///|
pub fn ProjectorMetadata::length(self : ProjectorMetadata) -> Int32 {
  match (self.deferred, self.labels, self.rows) {
    (Some((values, _)), _, _) => values.length()
    (_, Some(names), _) => names.length()
    (_, _, Some(rows)) => rows.length()
    _ => 0
  }
}

///|
pub fn ProjectorMetadata::resolve(
  self : ProjectorMetadata,
) -> ProjectorMetadata raise LogError {
  match self.deferred {
    Some((values, header)) => ProjectorMetadata::from_json(values, header?)
    None => self
  }
}

///|
pub fn ProjectorMetadata::from_json(
  values : Array[Json],
  header? : Array[Json],
) -> ProjectorMetadata raise LogError {
  if header is Some(cols) && !cols.is_empty() {
    let rows = []
    for value in values {
      let cells = match value {
        Array(cells) => cells.map(x => metadata_field(x, 0))
        String(text) => text.iter().map(c => c.to_string()).to_array()
        Object(fields) => fields.keys().to_array()
        _ => raise LogError::Invalid("expected iterable metadata row")
      }
      rows.push(cells)
    }
    return {
      deferred: None,
      labels: None,
      header: Some(cols.map(x => metadata_field(x, 0))),
      rows: Some(rows),
    }
  }
  {
    deferred: None,
    labels: Some(values.map(x => metadata_field(x, 0))),
    header: None,
    rows: None,
  }
}

///|
pub async fn Projector::make_metadata_tsv(
  self : Projector,
  data : ProjectorMetadata,
) -> Unit {
  let data = data.resolve()
  if data.labels is Some(labels) {
    self.make_tsv(labels)
  } else if data.header is Some(header) && data.rows is Some(rows) {
    self.make_table_tsv(rows, metadata_header=header)
  } else {
    raise LogError::Invalid("missing metadata")
  }
}

///|
pub fn ProjectorMetadata::render(
  self : ProjectorMetadata,
  count : Int32,
  compat : Bool,
) -> String raise LogError {
  let data = self.resolve()
  metadata_text(count, data.labels, data.header, data.rows, compat)
}
