// Generated from tensorboardX/proto/graph.proto by protoc-gen-mbt 0.3.0.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct GraphDef {
  mut node : Array[NodeDef]
  mut versions : VersionDef?
  mut version : Int32
}

///|
pub impl @lib.Sized for GraphDef with fn size_of(self) {
  let mut size = 0U
  for s in self.node {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  if self.versions is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  if self.version != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.version))
  }
  size
}

///|
pub impl Default for GraphDef with fn default() -> GraphDef {
  GraphDef::{ node: [], versions: None, version: Default::default(), }
}

///|
#alias(new, deprecated)
pub fn GraphDef::GraphDef(
  node : Array[NodeDef],
  versions? : VersionDef,
  version : Int32,
) -> GraphDef {
  GraphDef::{ node, versions, version, }
}

///|
pub impl @lib.Read for GraphDef with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> GraphDef raise {
  let msg : GraphDef = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.node.push((reader |> @lib.read_message() : NodeDef))
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.versions = (reader |> @lib.read_message() : VersionDef) |> Some
      (3, _) => msg.version = reader |> @lib.read_int32()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for GraphDef with fn write(
  self : GraphDef,
  writer : &@lib.Writer,
) -> Unit raise {
  for item in self.node {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
  if self.versions is Some(v) {
    writer |> @lib.write_varint(34UL)
    writer |> @lib.write_message(v)
  }
  if self.version != Default::default() {
    writer |> @lib.write_varint(24UL)
    writer |> @lib.write_int32(self.version)
  }
}

///|
pub impl ToJson for GraphDef with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.node != Default::default() {
    json["node"] = ToJson::to_json(self.node)
  }
  match self.versions {
    Some(v) => json["versions"] = ToJson::to_json(v)
    _ => ()
  }
  if self.version != Default::default() {
    json["version"] = ToJson::to_json(self.version)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for GraphDef with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> GraphDef raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for GraphDef"))
  }
  let message : GraphDef = Default::default()
  for key, value in obj {
    match (key, value) {
      ("node", Array(value)) =>
        message.node = value.map(v => @json.from_json(v, path~))
      ("versions", value) =>
        message.versions = Some(@json.from_json(value, path~))
      ("version", value) => message.version = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for GraphDef with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> GraphDef raise {
  let msg : GraphDef = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.node.push((reader |> @lib.async_read_message() : NodeDef))
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.versions = (reader |> @lib.async_read_message() : VersionDef)
          |> Some
      (3, _) => msg.version = reader |> @lib.async_read_int32()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for GraphDef with fn write(
  self : GraphDef,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  for item in self.node {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
  if self.versions is Some(v) {
    writer |> @lib.async_write_varint(34UL)
    writer |> @lib.async_write_message(v)
  }
  if self.version != Default::default() {
    writer |> @lib.async_write_varint(24UL)
    writer |> @lib.async_write_int32(self.version)
  }
}

///|
#deprecated("Use `==` instead")
pub extend GraphDef with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend GraphDef with Eq::{not_equal}

///|
pub extend GraphDef with Debug::{to_repr}

///|
pub extend GraphDef with Default::{default}

///|
pub extend GraphDef with @lib.Sized::{size_of}

///|
pub extend GraphDef with @lib.Read::{read, read_with_limit}

///|
pub extend GraphDef with @lib.Write::{write}

///|
pub extend GraphDef with ToJson::{to_json}

///|
pub extend GraphDef with @json.FromJson::{from_json}
