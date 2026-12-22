///|
pub fn matrix_text(
  vectors : NumericArray,
  compat : Bool,
) -> String raise LogError {
  vectors.check_shape()
  guard vectors.shape is [count, width] else {
    raise LogError::Invalid("expected a matrix")
  }
  if width == 0 {
    return "\n".repeat(count)
  }
  let data = vectors.data
  let dtype = vectors.dtype
  let values = match dtype {
    9 | 23 | 10 => []
    _ => vectors.values()
  }
  let rows = StringBuilder()
  for i in 0..<(count * width) {
    let text = match dtype {
      9 => read64(data, i * 8).reinterpret_as_int64().to_string()
      23 => read64(data, i * 8).to_string()
      10 => if data[i] == 0 { "False" } else { "True" }
      1 | 2 | 19 => {
        guard compat || values[i].is_finite() else {
          raise LogError::Invalid("non-finite embedding")
        }
        onnx_float(values[i], python=true)
      }
      _ => values[i].to_int64().to_string()
    }
    rows.write_string(text)
    rows.write_char(if (i + 1) % width == 0 { '\n' } else { '\t' })
  }
  rows.to_string()
}

///|
pub fn metadata_text(
  count : Int32,
  labels : Array[String]?,
  metadata_header : Array[String]?,
  metadata : Array[Array[String]]?,
  compat : Bool,
) -> String raise LogError {
  fn line(cols : Array[String]) -> String raise LogError {
    for name in cols {
      guard compat ||
        (
          !name.is_empty() &&
          !name.contains("\t") &&
          !name.contains("\n") &&
          !name.contains("\r")
        ) else {
        raise LogError::Invalid("invalid TSV field")
      }
    }
    cols.join("\t") + "\n"
  }
  let tsv = StringBuilder()
  let header = if compat && metadata_header is Some(h) && h.is_empty() {
    None
  } else {
    metadata_header
  }
  match (labels, header, metadata) {
    (None, Some(_), None) if compat => ()
    (Some(names), Some(cols), None) if compat => {
      // With a header, tensorboardX iterates string rows by code point.
      let rows = names.map(name => {
        name.iter().map(c => c.to_string()).to_array()
      })
      return metadata_text(count, None, Some(cols), Some(rows), true)
    }
    (Some(names), None, None) => {
      guard names.length() == count else {
        raise LogError::Invalid("expected one label per vector")
      }
      for name in names {
        tsv.write_string(line([name]))
      }
    }
    (None, None, Some(table)) if compat => {
      guard table.length() == count else {
        raise LogError::Invalid("invalid metadata dimensions")
      }
      for row in table {
        tsv.write_string("[" + row.map(metadata_quote).join(", ") + "]\n")
      }
    }
    (None, Some(header), Some(table)) => {
      guard !header.is_empty() &&
        table.length() == count &&
        (!compat || count > 0) else {
        raise LogError::Invalid("invalid metadata dimensions")
      }
      tsv.write_string(line(header))
      for i, row in table {
        guard (compat && i > 0) || row.length() == header.length() else {
          raise LogError::Invalid("ragged metadata")
        }
        tsv.write_string(line(row))
      }
    }
    (None, None, None) => ()
    _ => raise LogError::Invalid("choose labels or metadata with header")
  }
  tsv.to_string()
}

///|
pub fn sprite_png(
  sheet : Sprite,
  count : Int32,
  compat : Bool,
) -> Bytes raise LogError {
  guard count > 0 else { raise LogError::Invalid("empty sprite") }
  let cols = count.to_double().sqrt().ceil().to_int()
  guard sheet.images.length() == count &&
    sheet.size > 0 &&
    sheet.size <= 8192 / cols else {
    raise LogError::Invalid("invalid sprite size")
  }
  let side = sheet.size * cols
  let pixels = grid(
    sheet.images,
    sheet.size,
    sheet.size,
    sheet.channels,
    cols,
    cols,
  )
  if compat && sheet.channels == 1 {
    encode_png(
      Bytes::makei(pixels.length() * 3, i => pixels[i / 3]),
      width=side,
      height=side,
      channels=3,
    )
  } else {
    encode_png(pixels, width=side, height=side, channels=sheet.channels)
  }
}

///|
pub fn projector_step(
  step : Int64?,
  coordinate : ScalarCoordinate?,
  fallback : Int64,
) -> String raise LogError {
  guard step is None || coordinate is None else {
    raise LogError::Invalid("conflicting projector steps")
  }
  let mut number = match coordinate {
    None => step.unwrap_or(fallback).to_string()
    Some(Integer(n)) => n.to_string()
    Some(Floating(n)) => onnx_float(n, python=true)
    Some(Boolean(b)) => if b { "True" } else { "False" }
  }
  while number.length() < 5 {
    number = if !number.has_prefix("-") {
      "0" + number
    } else {
      "-0" + number[1:].to_owned()
    }
  }
  number
}

///|
pub fn projector_entry(
  folder : String,
  tag : String,
  step : String,
  metadata : Bool,
  dimensions : (Int32, Int32)?,
  compat : Bool,
) -> String {
  fn quote(s : String) -> String {
    if compat {
      onnx_quote(@utf8.encode(s)[:], utf8=true)
    } else {
      Json::string(s).stringify()
    }
  }
  let prefix = if folder.is_empty() || folder.has_suffix("/") {
    folder
  } else {
    folder + "/"
  }
  let path = quote(prefix + "tensors.tsv")
  let meta_path = quote(prefix + "metadata.tsv")
  let image_path = quote(prefix + "sprite.png")
  let name = quote(tag + ":" + step)
  let config = StringBuilder()
  let indent = if compat { "" } else { "  " }
  config.write_string(
    "embeddings {\n\{indent}tensor_name: \{name}\n\{indent}tensor_path: \{path}\n",
  )
  if metadata {
    config.write_string("\{indent}metadata_path: \{meta_path}\n")
  }
  if dimensions is Some((width, height)) {
    config.write_string(
      "\{indent}sprite {\n\{indent}\{indent}image_path: \{image_path}\n\{indent}\{indent}single_image_dim: \{width}\n\{indent}\{indent}single_image_dim: \{height}\n\{indent}}\n",
    )
  }
  config.write_string("}\n")
  config.to_string()
}

///|
/// Export individual projector assets without creating an event file.
pub struct Projector {
  path : String
  priv destination : @storage.Destination?
}

///|
/// Use an existing local directory. A remote URI optionally receives each file
/// as soon as it has been written. Local files remain available for retries.
pub fn Projector::open(path : String, remote? : String) -> Projector raise {
  guard !path.is_empty() && !path.contains("://") else {
    raise LogError::Invalid("expected local projector directory")
  }
  let destination = match remote {
    Some(uri) => Some(@storage.Destination::parse(uri))
    None => None
  }
  { path, destination, }
}

///|
/// For remote directories, retain the staged files on failure.
pub async fn with_projector(
  path : String,
  body : async (Projector) -> Unit,
) -> Unit {
  if !path.contains("://") {
    body(Projector::open(path))
    return
  }
  let destination = @storage.Destination::parse(path)
  let dir = @fs.tmpdir(prefix="moonprojector")
  body({ path: dir, destination: Some(destination), }) catch {
    e => raise RemoteError::StagedWriteFailed(dir, e)
  }
  @fs.remove(dir, recursive=true)
}

///|
/// Retry a single projector file. Local-only exports require no upload.
pub async fn Projector::maybe_upload_file(
  self : Projector,
  name : String,
) -> Unit {
  guard name == "metadata.tsv" ||
    name == "tensors.tsv" ||
    name == "sprite.png" ||
    name == "projector_config.pbtxt" else {
    raise LogError::Invalid("unknown projector filename")
  }
  if self.destination is Some(d) {
    d.put(self.path + "/" + name, relative=name)
  }
}

///|
async fn Projector::put(
  self : Projector,
  name : String,
  bytes : Bytes,
  append~ : Bool = false,
) -> Unit {
  write_projector_asset(self.path, name, bytes, append~)
  self.maybe_upload_file(name)
}

///|
/// Use the same local publication rules for standalone and writer exports.
pub async fn write_projector_asset(
  dir : String,
  name : String,
  bytes : Bytes,
  append~ : Bool = false,
) -> Unit {
  let file = dir + "/" + name
  let existing = Some(@fs.kind(file, follow_symlink=false)) catch {
    @os_error.OsError(NotFound, ..) => None
    e => raise e
  }
  if existing is Some(Directory) {
    raise LogError::Invalid("projector output is a directory: " + name)
  }
  if append {
    guard existing is None || existing is Some(Regular) else {
      raise LogError::Invalid("invalid projector configuration file")
    }
    @fs.write_binary(file, bytes, create_mode=OpenOrCreate, append=true)
  } else {
    let nonce = match @env.rand(8) {
      Some(b) => read64(b, 0)
      None => @env.now()
    }
    let stage = dir + "/.pending-" + nonce.to_string()
    @fs.write_binary(stage, bytes, create_mode=CreateNew)
    errdefer @fs.remove(stage, allow_missing=true)
    @fs.rename(stage, file, replace=true)
  }
}

///|
/// Write one value per line. Values use the same literal tabs and newlines as tensorboardX.
pub async fn Projector::make_tsv(
  self : Projector,
  metadata : Array[String],
) -> Unit {
  self.put(
    "metadata.tsv",
    @utf8.encode(
      metadata_text(metadata.length(), Some(metadata), None, None, true),
    ),
  )
}

///|
/// Write metadata with a column header.
pub async fn Projector::make_table_tsv(
  self : Projector,
  metadata : Array[Array[String]],
  metadata_header~ : Array[String],
) -> Unit {
  self.put(
    "metadata.tsv",
    @utf8.encode(
      metadata_text(
        metadata.length(),
        None,
        Some(metadata_header),
        Some(metadata),
        true,
      ),
    ),
  )
}

///|
/// Write a rank-two numeric matrix without converting 64-bit integers to floats.
pub async fn Projector::make_mat(
  self : Projector,
  vectors : NumericArray,
) -> Unit {
  self.put("tensors.tsv", @utf8.encode(matrix_text(vectors, true)))
}

///|
/// Create a square PNG from square NCHW label images.
pub async fn Projector::make_sprite(
  self : Projector,
  label_img : NumericArray,
) -> Unit {
  let sprite = label_img.sprite()
  self.put("sprite.png", sprite_png(sprite, sprite.images.length(), true))
}

///|
/// Append one embedding descriptor. The subdirectory is only serialized,
/// never used as a local filesystem path. Dimensions are (width, height).
pub async fn Projector::append_pbtxt(
  self : Projector,
  subdir : String,
  tag : String,
  step? : Int64,
  coordinate? : ScalarCoordinate,
  metadata~ : Bool = false,
  dimensions? : (Int32, Int32),
) -> Unit {
  if dimensions is Some((w, h)) {
    guard w > 0 && h > 0 else {
      raise LogError::Invalid("invalid sprite dimensions")
    }
  }
  let config = projector_entry(
    subdir,
    tag,
    projector_step(step, coordinate, 0L),
    metadata,
    dimensions,
    true,
  )
  self.put("projector_config.pbtxt", @utf8.encode(config), append=true)
}
