///|
/// A factory binds a bucket once per writer. Its upload callback receives
/// the object key and a local path valid for the duration of the call.
pub type WriterFactory = (String) -> (async (String, String) -> Unit) raise UploadError

///|
pub type DirectoryCheck = async (String) -> Unit

///|
priv struct Registration {
  factory : WriterFactory
  directory_check : DirectoryCheck?
}

///|
let factories : Map[String, Registration] = Map([])

///|
/// Optional directory checks receive the complete URI before a new run
/// or child event stream is created. Raw object writes skip this hook.
pub fn register_writer_factory(
  scheme : String,
  factory : WriterFactory,
  directory_check? : DirectoryCheck,
) -> Unit raise UploadError {
  guard !scheme.is_empty() else { raise InvalidDestination }
  for i, c in scheme {
    guard c.is_ascii_alphabetic() ||
      (i > 0 && (c.is_ascii_digit() || c == '+' || c == '-' || c == '.')) else {
      raise InvalidDestination
    }
  }
  factories[scheme.to_lower()] = { factory, directory_check, }
}

///|
pub fn unregister_writer_factory(scheme : String) -> Unit {
  factories.remove(scheme.to_lower())
}

///|
pub struct Destination {
  bucket : String
  prefix : String
  priv directory_prefix : String
  priv directory_check : DirectoryCheck?
  priv send : async (String, String) -> Unit
}

///|
fn destination_parts(
  uri : String,
) -> (String, String, String) raise UploadError {
  guard uri.split_once("://") is Some((scheme, rest)) &&
    !rest.contains("?") &&
    !rest.contains("#") &&
    !rest.contains("\\") &&
    !rest.contains("\u0000") else {
    raise InvalidDestination
  }
  let (bucket, prefix) = match rest.split_once("/") {
    Some((b, p)) => (b.to_owned(), p.to_owned())
    None => (rest.to_owned(), "")
  }
  guard !bucket.is_empty() && bucket != "." && bucket != ".." else {
    raise InvalidDestination
  }
  for c in bucket {
    guard c.is_ascii_alphabetic() ||
      c.is_ascii_digit() ||
      c == '.' ||
      c == '-' ||
      c == '_' else {
      raise InvalidDestination
    }
  }
  if !prefix.is_empty() {
    for part in prefix.split("/") {
      guard part != "." && part != ".." else { raise InvalidDestination }
    }
  }
  (scheme.to_owned().to_lower(), bucket, prefix)
}

///|
fn bind_destination(
  bucket : String,
  key : String,
  registration : Registration?,
  object_key~ : Bool = false,
) -> Destination raise UploadError {
  // A directory needs one separator unless one is already present.
  // Object names, including trailing separators, are opaque.
  let prefix = if object_key { key } else { key.trim_end(chars="/").to_owned() }
  let directory_prefix = if key.is_empty() || key.has_suffix("/") {
    key
  } else {
    key + "/"
  }
  match registration {
    Some(r) =>
      {
        bucket,
        prefix,
        directory_prefix,
        send: (r.factory)(bucket),
        directory_check: r.directory_check,
      }
    None => raise InvalidDestination
  }
}

///|
pub fn Destination::parse(uri : String) -> Destination raise UploadError {
  let (protocol, bucket, prefix) = destination_parts(uri)
  bind_destination(bucket, prefix, factories.get(protocol))
}

///|
/// Resolve a single object without stripping trailing slashes.
pub fn Destination::for_object(uri : String) -> Destination raise UploadError {
  let (protocol, bucket, key) = destination_parts(uri)
  bind_destination(bucket, key, factories.get(protocol), object_key=true)
}

///|
/// Preserve one registration across the asynchronous check and subsequent
/// writes, even if another task replaces the factory during initialization.
pub async fn Destination::for_run(uri : String) -> Destination {
  let (protocol, bucket, prefix) = destination_parts(uri)
  let registration = factories.get(protocol)
  if registration is Some(r) && r.directory_check is Some(check) {
    check(uri)
  }
  bind_destination(bucket, prefix, registration)
}

///|
pub async fn Destination::check_directory(
  self : Destination,
  uri : String,
) -> Unit {
  if self.directory_check is Some(check) {
    check(uri)
  }
}

///|
/// Dispatch an explicit directory check without opening an upload session.
pub async fn prepare_directory(uri : String) -> Unit {
  if uri.split_once("://") is Some((scheme, _)) &&
    factories.get(scheme.to_owned().to_lower()) is Some(r) &&
    r.directory_check is Some(check) {
    check(uri)
  }
}

///|
pub async fn Destination::put(
  self : Destination,
  local_path : String,
  relative~ : String = "",
) -> Unit {
  let key = if relative.is_empty() {
    self.prefix
  } else {
    self.directory_prefix + relative
  }
  guard !key.is_empty() && @fs.kind(local_path, follow_symlink=false) is Regular else {
    raise InvalidDestination
  }
  (self.send)(key, local_path)
}

///|
pub async fn Destination::publish(
  self : Destination,
  dir : String,
  events_only~ : Bool = false,
) -> Unit {
  for relative in run_files(dir) {
    if events_only {
      let name = match relative.rev_split_once("/") {
        Some((_, leaf)) => leaf
        None => relative[:]
      }
      if !name.has_prefix("events.out.tfevents.") {
        continue
      }
    }
    self.put(dir + "/" + relative, relative~)
  }
}
