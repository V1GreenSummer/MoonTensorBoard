// Generated from tensorboardX/proto/plugin_text.proto by protoc-gen-mbt 0.3.0.
// Copyright 2017 The TensorFlow Authors. All Rights Reserved.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct TextPluginData {
  mut version : Int32
}

///|
pub impl @lib.Sized for TextPluginData with fn size_of(self) {
  let mut size = 0U
  if self.version != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.version))
  }
  size
}

///|
pub impl Default for TextPluginData with fn default() -> TextPluginData {
  TextPluginData::{ version: Default::default(), }
}

///|
#alias(new, deprecated)
pub fn TextPluginData::TextPluginData(version : Int32) -> TextPluginData {
  TextPluginData::{ version, }
}

///|
pub impl @lib.Read for TextPluginData with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> TextPluginData raise {
  let msg : TextPluginData = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.read_int32()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for TextPluginData with fn write(
  self : TextPluginData,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.version != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_int32(self.version)
  }
}

///|
pub impl ToJson for TextPluginData with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.version != Default::default() {
    json["version"] = ToJson::to_json(self.version)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for TextPluginData with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> TextPluginData raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for TextPluginData"))
  }
  let message : TextPluginData = Default::default()
  for key, value in obj {
    match (key, value) {
      ("version", value) => message.version = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for TextPluginData with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> TextPluginData raise {
  let msg : TextPluginData = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.async_read_int32()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for TextPluginData with fn write(
  self : TextPluginData,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.version != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_int32(self.version)
  }
}

///|
#deprecated("Use `==` instead")
pub extend TextPluginData with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend TextPluginData with Eq::{not_equal}

///|
pub extend TextPluginData with Debug::{to_repr}

///|
pub extend TextPluginData with Default::{default}

///|
pub extend TextPluginData with @lib.Sized::{size_of}

///|
pub extend TextPluginData with @lib.Read::{read, read_with_limit}

///|
pub extend TextPluginData with @lib.Write::{write}

///|
pub extend TextPluginData with ToJson::{to_json}

///|
pub extend TextPluginData with @json.FromJson::{from_json}
