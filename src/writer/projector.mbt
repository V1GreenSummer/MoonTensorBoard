///|
/// Projector reads TSV files relative to the run's projector_config.pbtxt.
/// Supply either labels or a header and metadata rows. Compatibility paths escape tags.
pub async fn SummaryWriter::add_embedding(
  self : SummaryWriter,
  tag : String,
  vectors : Array[Array[Double]],
  labels? : Array[String],
  metadata_header? : Array[String],
  metadata? : Array[Array[String]],
  metadata_values? : ProjectorMetadata,
  sprite? : Sprite,
  input_warn~ : (String) -> Unit = message => println(message),
  notice~ : (String) -> Unit = message => println(message),
  step? : Int64,
  coordinate? : ScalarCoordinate,
) -> Unit {
  guard self.tensorboardx ||
    (!tag.is_empty() && !vectors.is_empty() && !vectors[0].is_empty()) else {
    raise LogError::Invalid("empty embedding")
  }
  let disabled = self.tensorboardx && self.stream.file is None
  let rows = StringBuilder()
  for row in vectors {
    guard row.length() == vectors[0].length() else {
      raise LogError::Invalid("ragged embedding")
    }
    if disabled {
      continue
    }
    for x in row {
      guard self.tensorboardx || x.is_finite() else {
        raise LogError::Invalid("non-finite embedding")
      }
    }
    rows.write_string(
      row
      .map(x => {
        if self.tensorboardx {
          onnx_float(x, python=true)
        } else {
          x.to_string()
        }
      })
      .join("\t"),
    )
    rows.write_string("\n")
  }
  if self.tensorboardx && !vectors.is_empty() && !vectors[0].is_empty() {
    let width = vectors[0].length()
    guard vectors.length() <= 2147483647 / width else {
      raise LogError::Invalid("embedding too large")
    }
    let sum = pairwise_sum(vectors.length() * width, false, i => {
      vectors[i / width][i % width]
    })
    if !sum.is_finite() {
      input_warn("NaN or Inf found in input tensor.")
    }
  }
  self.write_embedding(
    tag,
    vectors.length(),
    rows.to_string(),
    projector_step(
      step,
      coordinate,
      if self.tensorboardx {
        0L
      } else {
        self.default_step
      },
    ),
    labels?,
    metadata_header?,
    metadata?,
    metadata_values?,
    sprite?,
    notice~,
    input_warn~,
  )
}

///|
/// Keep the original integer width and floating point spelling when creating TSV.
pub async fn[T : NumericSource] SummaryWriter::add_array_embedding(
  self : SummaryWriter,
  tag : String,
  vectors : T,
  labels? : Array[String],
  metadata_header? : Array[String],
  metadata? : Array[Array[String]],
  metadata_values? : ProjectorMetadata,
  label_img? : NumericArray,
  input_warn~ : (String) -> Unit = message => println(message),
  notice~ : (String) -> Unit = message => println(message),
  step? : Int64,
  coordinate? : ScalarCoordinate,
) -> Unit {
  let vectors = if self.tensorboardx {
    make_np(vectors, warn=input_warn)
  } else {
    vectors.to_numeric_array()
  }
  vectors.check_shape()
  guard vectors.shape is [count, width] &&
    (self.tensorboardx || (!tag.is_empty() && count > 0 && width > 0)) else {
    raise LogError::Invalid("expected a nonempty embedding matrix")
  }
  let disabled = self.tensorboardx && self.stream.file is None
  if self.tensorboardx && label_img is Some(images) {
    images.check_shape()
    guard images.shape is [n, _, h, w, ..] && n == count && h == w else {
      raise LogError::Invalid("expected one square label image per vector")
    }
  }
  self.write_embedding(
    tag,
    count,
    if disabled {
      ""
    } else {
      matrix_text(vectors, self.tensorboardx)
    },
    projector_step(
      step,
      coordinate,
      if self.tensorboardx {
        0L
      } else {
        self.default_step
      },
    ),
    labels?,
    metadata_header?,
    metadata?,
    metadata_values?,
    label_img?,
    notice~,
    input_warn~,
  )
}

///|
async fn SummaryWriter::write_embedding(
  self : SummaryWriter,
  tag : String,
  count : Int32,
  rows : String,
  step : String,
  labels? : Array[String],
  metadata_header? : Array[String],
  metadata? : Array[Array[String]],
  metadata_values? : ProjectorMetadata,
  sprite? : Sprite,
  label_img? : NumericArray,
  input_warn~ : (String) -> Unit,
  notice~ : (String) -> Unit,
) -> Unit {
  if metadata_values is Some(values) {
    guard labels is None && metadata_header is None && metadata is None else {
      raise LogError::Invalid("conflicting metadata")
    }
    if values.length() != count {
      raise LogError::Invalid("expected one label or image per vector")
    }
  }
  if self.tensorboardx {
    if (labels is Some(names) && names.length() != count) ||
      (metadata is Some(table) && table.length() != count) ||
      (sprite is Some(sheet) && sheet.images.length() != count) {
      raise LogError::Invalid("expected one label or image per vector")
    }
    if self.stream.file is None {
      return
    }
  }
  fn render_metadata() -> String raise LogError {
    if metadata_values is Some(values) {
      return values.render(count, self.tensorboardx)
    }
    metadata_text(count, labels, metadata_header, metadata, self.tensorboardx)
  }
  fn render_sprite() -> (Int32, Bytes)? raise LogError {
    let source = match label_img {
      Some(images) => {
        if self.tensorboardx {
          ignore(check_nan(images, warn=input_warn))
        }
        Some(images.sprite())
      }
      None => sprite
    }
    match source {
      None => None
      Some(sheet) =>
        Some((sheet.size, sprite_png(sheet, count, self.tensorboardx)))
    }
  }
  // Strict writers validate all assets before creating any files.
  let prepared = if self.tensorboardx {
    None
  } else {
    Some((render_metadata(), render_sprite()))
  }
  self.ensure_open()
  self.stream.enter()
  if self.stream.file is None {
    self.stream.busy = false
    return
  }
  defer {
    self.stream.busy = false
  }
  let config_path = self.local_root + "/projector_config.pbtxt"
  if !self.tensorboardx &&
    @fs.readdir(self.local_root).contains("projector_config.pbtxt") {
    guard @fs.kind(config_path, follow_symlink=false) is Regular else {
      raise LogError::Invalid("invalid projector configuration file")
    }
  }
  fn warn_existing() -> Unit {
    notice(
      "warning: Embedding dir exists, did you set global_step for add_embedding()?",
    )
  }
  async fn create_directory(path : String, reuse : Bool) -> Unit {
    @fs.mkdir(path, allow_existing=reuse) catch {
      @os_error.OsError(AlreadyExists | NotDirectory, ..) if reuse => {
        warn_existing()
        raise LogError::Invalid("projector path is not a directory")
      }
      e => raise e
    }
    guard @fs.kind(path, follow_symlink=false) is Directory else {
      raise LogError::Invalid("invalid projector directory")
    }
  }
  let mut reused = false
  let folder = if self.tensorboardx {
    let escaped = tag
      .replace_all(old="%", new="%25")
      .replace_all(old="/", new="%2f")
      .replace_all(old="\\", new="%5c")
    guard escaped != ".." && !escaped.contains("\u0000") else {
      raise LogError::Invalid("invalid projector tag")
    }
    let number = step
    let parent = self.local_root + "/" + number
    let at_parent = escaped.is_empty() || escaped == "."
    if at_parent {
      reused = @fs.exists(parent)
    }
    create_directory(parent, true)
    if !at_parent {
      reused = @fs.exists(parent + "/" + escaped)
    }
    if escaped.is_empty() {
      number
    } else {
      number + "/" + escaped
    }
  } else {
    let salt = match @env.rand(8) {
      Some(b) => read64(b, 0)
      None => @env.now()
    }
    "embedding-\{salt}"
  }
  let dir = self.local_root + "/" + folder
  create_directory(dir, self.tensorboardx)
  if reused {
    warn_existing()
  }
  // tensorboardX uploads each completed asset before generating the next.
  // The queue handles event snapshots independently of these files.
  async fn publish(relative : String) -> Unit {
    if !self.tensorboardx {
      return
    }
    let destination = if self.pending is Some(bg) {
      bg.destination
    } else {
      self.remote
    }
    if destination is Some(remote) {
      remote.put(self.local_root + "/" + relative, relative~) catch {
        e => {
          self.failed_assets[relative] = true
          if self.pending is Some(_) {
            raise e
          }
          raise RemoteError::StagedWriteFailed(self.local_root, e)
        }
      }
      self.failed_assets.remove(relative)
    }
  }
  // Replace a previous export atomically per file. Never follow a target symlink.
  async fn put(name : String, data : Bytes) -> Unit {
    let target = dir + "/" + name
    if !self.tensorboardx {
      @fs.write_binary(target, data, create_mode=CreateNew)
      return
    }
    write_projector_asset(dir, name, data)
    publish(folder + "/" + name)
  }
  let tsv = match prepared {
    Some((text, _)) => text
    None => render_metadata()
  }
  let has_metadata = metadata_values is Some(_) ||
    labels is Some(_) ||
    metadata is Some(_)
  if has_metadata {
    put("metadata.tsv", @utf8.encode(tsv))
  }
  // tensorboardX publishes metadata before it converts the sprite.
  let png = match prepared {
    Some((_, image)) => image
    None => render_sprite()
  }
  let dimensions = if png is Some((size, bytes)) {
    put("sprite.png", bytes)
    Some((size, size))
  } else {
    None
  }
  put("tensors.tsv", @utf8.encode(rows))
  let config = projector_entry(
    folder,
    tag,
    step,
    has_metadata,
    dimensions,
    self.tensorboardx,
  )
  write_projector_asset(
    self.local_root,
    "projector_config.pbtxt",
    @utf8.encode(config),
    append=true,
  )
  publish("projector_config.pbtxt")
}

///|
pub async fn SummaryWriter::add_graph_nodes(
  self : SummaryWriter,
  nodes : Array[GraphNode],
  step~ : Int64 = self.default_step,
  walltime~ : Double = self.timestamp(),
) -> Unit {
  self.add_graph(graph_nodes_bytes(nodes), step~, walltime~)
}
