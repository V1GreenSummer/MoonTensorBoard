// Generated from tensorboardX/proto/tensor_shape.proto by protoc-gen-mbt 0.3.0.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct TensorShapeProto_Dim {
  mut size : Int64
  mut name : String
}

///|
pub impl @lib.Sized for TensorShapeProto_Dim with fn size_of(self) {
  let mut size = 0U
  if self.size != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.size))
  }
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.name))
  }
  size
}

///|
pub impl Default for TensorShapeProto_Dim with fn default() -> TensorShapeProto_Dim {
  TensorShapeProto_Dim::{ size: Default::default(), name: Default::default(), }
}

///|
#alias(new, deprecated)
pub fn TensorShapeProto_Dim::TensorShapeProto_Dim(
  size : Int64,
  name : String,
) -> TensorShapeProto_Dim {
  TensorShapeProto_Dim::{ size, name, }
}

///|
pub impl @lib.Read for TensorShapeProto_Dim with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> TensorShapeProto_Dim raise {
  let msg : TensorShapeProto_Dim = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.size = reader |> @lib.read_int64()
      (2, _) => msg.name = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for TensorShapeProto_Dim with fn write(
  self : TensorShapeProto_Dim,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.size != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_int64(self.size)
  }
  if self.name != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.name)
  }
}

///|
pub impl ToJson for TensorShapeProto_Dim with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.size != Default::default() {
    json["size"] = ToJson::to_json(self.size)
  }
  if self.name != Default::default() {
    json["name"] = ToJson::to_json(self.name)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for TensorShapeProto_Dim with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> TensorShapeProto_Dim raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for TensorShapeProto_Dim"),
    )
  }
  let message : TensorShapeProto_Dim = Default::default()
  for key, value in obj {
    match (key, value) {
      ("size", value) => message.size = @json.from_json(value, path~)
      ("name", value) => message.name = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for TensorShapeProto_Dim with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> TensorShapeProto_Dim raise {
  let msg : TensorShapeProto_Dim = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.size = reader |> @lib.async_read_int64()
      (2, _) => msg.name = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for TensorShapeProto_Dim with fn write(
  self : TensorShapeProto_Dim,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.size != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_int64(self.size)
  }
  if self.name != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.name)
  }
}

///|
#deprecated("Use `==` instead")
pub extend TensorShapeProto_Dim with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend TensorShapeProto_Dim with Eq::{not_equal}

///|
pub extend TensorShapeProto_Dim with Debug::{to_repr}

///|
pub extend TensorShapeProto_Dim with Default::{default}

///|
pub extend TensorShapeProto_Dim with @lib.Sized::{size_of}

///|
pub extend TensorShapeProto_Dim with @lib.Read::{read, read_with_limit}

///|
pub extend TensorShapeProto_Dim with @lib.Write::{write}

///|
pub extend TensorShapeProto_Dim with ToJson::{to_json}

///|
pub extend TensorShapeProto_Dim with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct TensorShapeProto {
  mut dim : Array[TensorShapeProto_Dim]
  mut unknown_rank : Bool
}

///|
pub impl @lib.Sized for TensorShapeProto with fn size_of(self) {
  let mut size = 0U
  for s in self.dim {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  if self.unknown_rank != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.unknown_rank))
  }
  size
}

///|
pub impl Default for TensorShapeProto with fn default() -> TensorShapeProto {
  TensorShapeProto::{ dim: [], unknown_rank: Default::default(), }
}

///|
#alias(new, deprecated)
pub fn TensorShapeProto::TensorShapeProto(
  dim : Array[TensorShapeProto_Dim],
  unknown_rank : Bool,
) -> TensorShapeProto {
  TensorShapeProto::{ dim, unknown_rank, }
}

///|
pub impl @lib.Read for TensorShapeProto with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> TensorShapeProto raise {
  let msg : TensorShapeProto = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.dim.push((reader |> @lib.read_message() : TensorShapeProto_Dim))
      (3, _) => msg.unknown_rank = reader |> @lib.read_bool()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for TensorShapeProto with fn write(
  self : TensorShapeProto,
  writer : &@lib.Writer,
) -> Unit raise {
  for item in self.dim {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
  if self.unknown_rank != Default::default() {
    writer |> @lib.write_varint(24UL)
    writer |> @lib.write_bool(self.unknown_rank)
  }
}

///|
pub impl ToJson for TensorShapeProto with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.dim != Default::default() {
    json["dim"] = ToJson::to_json(self.dim)
  }
  if self.unknown_rank != Default::default() {
    json["unknownRank"] = ToJson::to_json(self.unknown_rank)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for TensorShapeProto with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> TensorShapeProto raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for TensorShapeProto"),
    )
  }
  let message : TensorShapeProto = Default::default()
  for key, value in obj {
    match (key, value) {
      ("dim", Array(value)) =>
        message.dim = value.map(v => @json.from_json(v, path~))
      ("unknownRank", value) =>
        message.unknown_rank = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for TensorShapeProto with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> TensorShapeProto raise {
  let msg : TensorShapeProto = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.dim.push(
          (reader |> @lib.async_read_message() : TensorShapeProto_Dim),
        )
      (3, _) => msg.unknown_rank = reader |> @lib.async_read_bool()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for TensorShapeProto with fn write(
  self : TensorShapeProto,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  for item in self.dim {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
  if self.unknown_rank != Default::default() {
    writer |> @lib.async_write_varint(24UL)
    writer |> @lib.async_write_bool(self.unknown_rank)
  }
}

///|
#deprecated("Use `==` instead")
pub extend TensorShapeProto with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend TensorShapeProto with Eq::{not_equal}

///|
pub extend TensorShapeProto with Debug::{to_repr}

///|
pub extend TensorShapeProto with Default::{default}

///|
pub extend TensorShapeProto with @lib.Sized::{size_of}

///|
pub extend TensorShapeProto with @lib.Read::{read, read_with_limit}

///|
pub extend TensorShapeProto with @lib.Write::{write}

///|
pub extend TensorShapeProto with ToJson::{to_json}

///|
pub extend TensorShapeProto with @json.FromJson::{from_json}
