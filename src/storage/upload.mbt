///|
pub(all) suberror UploadError {
  InvalidTimestamp
  InvalidDirectory
  InvalidDestination
}

///|
async fn collect(
  dir : String,
  prefix : String,
  files : Array[String],
  configs : Array[String],
) -> Unit {
  for name in @fs.readdir(dir, sort=true) {
    if name.has_prefix(".") {
      continue
    }
    let path = dir + "/" + name
    let key = prefix + name
    match @fs.kind(path, follow_symlink=false) {
      Directory => collect(path, key + "/", files, configs)
      Regular =>
        if name == "projector_config.pbtxt" {
          configs.push(key)
        } else if name.has_prefix("events.out.tfevents.") ||
          name == "metadata.tsv" ||
          name == "tensors.tsv" ||
          name == "sprite.png" {
          files.push(key)
        }
      _ => ()
    }
  }
}

///|
/// Enumerate a completed, trusted run. Skip hidden paths and symlinks.
/// Configurations follow the data files they reference.
pub async fn run_files(dir : String) -> Array[String] {
  guard @fs.kind(dir, follow_symlink=false) is Directory else {
    raise InvalidDirectory
  }
  let files = []
  let configs = []
  collect(dir, "", files, configs)
  files.append(configs)
  files
}
