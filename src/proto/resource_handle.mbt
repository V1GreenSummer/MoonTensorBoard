// Generated from tensorboardX/proto/resource_handle.proto by protoc-gen-mbt 0.3.0.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct ResourceHandleProto {
  mut device : String
  mut container : String
  mut name : String
  mut hash_code : UInt64
  mut maybe_type_name : String
}

///|
pub impl @lib.Sized for ResourceHandleProto with fn size_of(self) {
  let mut size = 0U
  if self.device != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.device))
  }
  if self.container != Default::default() {
    size += @lib.size_of_length_delimited_field(
      2U,
      @lib.size_of(self.container),
    )
  }
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(self.name))
  }
  if self.hash_code != Default::default() {
    size += @lib.size_of_field(4U, @lib.size_of(self.hash_code))
  }
  if self.maybe_type_name != Default::default() {
    size += @lib.size_of_length_delimited_field(
      5U,
      @lib.size_of(self.maybe_type_name),
    )
  }
  size
}

///|
pub impl Default for ResourceHandleProto with fn default() -> ResourceHandleProto {
  ResourceHandleProto::{
    device: Default::default(),
    container: Default::default(),
    name: Default::default(),
    hash_code: Default::default(),
    maybe_type_name: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn ResourceHandleProto::ResourceHandleProto(
  device : String,
  container : String,
  name : String,
  hash_code : UInt64,
  maybe_type_name : String,
) -> ResourceHandleProto {
  ResourceHandleProto::{ device, container, name, hash_code, maybe_type_name, }
}

///|
pub impl @lib.Read for ResourceHandleProto with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> ResourceHandleProto raise {
  let msg : ResourceHandleProto = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.device = reader |> @lib.read_string()
      (2, _) => msg.container = reader |> @lib.read_string()
      (3, _) => msg.name = reader |> @lib.read_string()
      (4, _) => msg.hash_code = reader |> @lib.read_uint64()
      (5, _) => msg.maybe_type_name = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for ResourceHandleProto with fn write(
  self : ResourceHandleProto,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.device != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.device)
  }
  if self.container != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.container)
  }
  if self.name != Default::default() {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_string(self.name)
  }
  if self.hash_code != Default::default() {
    writer |> @lib.write_varint(32UL)
    writer |> @lib.write_uint64(self.hash_code)
  }
  if self.maybe_type_name != Default::default() {
    writer |> @lib.write_varint(42UL)
    writer |> @lib.write_string(self.maybe_type_name)
  }
}

///|
pub impl ToJson for ResourceHandleProto with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.device != Default::default() {
    json["device"] = ToJson::to_json(self.device)
  }
  if self.container != Default::default() {
    json["container"] = ToJson::to_json(self.container)
  }
  if self.name != Default::default() {
    json["name"] = ToJson::to_json(self.name)
  }
  if self.hash_code != Default::default() {
    json["hashCode"] = ToJson::to_json(self.hash_code)
  }
  if self.maybe_type_name != Default::default() {
    json["maybeTypeName"] = ToJson::to_json(self.maybe_type_name)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for ResourceHandleProto with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> ResourceHandleProto raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for ResourceHandleProto"),
    )
  }
  let message : ResourceHandleProto = Default::default()
  for key, value in obj {
    match (key, value) {
      ("device", value) => message.device = @json.from_json(value, path~)
      ("container", value) => message.container = @json.from_json(value, path~)
      ("name", value) => message.name = @json.from_json(value, path~)
      ("hashCode", value) => message.hash_code = @json.from_json(value, path~)
      ("maybeTypeName", value) =>
        message.maybe_type_name = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for ResourceHandleProto with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> ResourceHandleProto raise {
  let msg : ResourceHandleProto = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.device = reader |> @lib.async_read_string()
      (2, _) => msg.container = reader |> @lib.async_read_string()
      (3, _) => msg.name = reader |> @lib.async_read_string()
      (4, _) => msg.hash_code = reader |> @lib.async_read_uint64()
      (5, _) => msg.maybe_type_name = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for ResourceHandleProto with fn write(
  self : ResourceHandleProto,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.device != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.device)
  }
  if self.container != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.container)
  }
  if self.name != Default::default() {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_string(self.name)
  }
  if self.hash_code != Default::default() {
    writer |> @lib.async_write_varint(32UL)
    writer |> @lib.async_write_uint64(self.hash_code)
  }
  if self.maybe_type_name != Default::default() {
    writer |> @lib.async_write_varint(42UL)
    writer |> @lib.async_write_string(self.maybe_type_name)
  }
}

///|
#deprecated("Use `==` instead")
pub extend ResourceHandleProto with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend ResourceHandleProto with Eq::{not_equal}

///|
pub extend ResourceHandleProto with Debug::{to_repr}

///|
pub extend ResourceHandleProto with Default::{default}

///|
pub extend ResourceHandleProto with @lib.Sized::{size_of}

///|
pub extend ResourceHandleProto with @lib.Read::{read, read_with_limit}

///|
pub extend ResourceHandleProto with @lib.Write::{write}

///|
pub extend ResourceHandleProto with ToJson::{to_json}

///|
pub extend ResourceHandleProto with @json.FromJson::{from_json}
