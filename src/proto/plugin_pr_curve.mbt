// Generated from tensorboardX/proto/plugin_pr_curve.proto by protoc-gen-mbt 0.3.0.
// Copyright 2017 The TensorFlow Authors. All Rights Reserved.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct PrCurvePluginData {
  mut version : Int32
  mut num_thresholds : UInt32
}

///|
pub impl @lib.Sized for PrCurvePluginData with fn size_of(self) {
  let mut size = 0U
  if self.version != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.version))
  }
  if self.num_thresholds != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.num_thresholds))
  }
  size
}

///|
pub impl Default for PrCurvePluginData with fn default() -> PrCurvePluginData {
  PrCurvePluginData::{
    version: Default::default(),
    num_thresholds: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn PrCurvePluginData::PrCurvePluginData(
  version : Int32,
  num_thresholds : UInt32,
) -> PrCurvePluginData {
  PrCurvePluginData::{ version, num_thresholds, }
}

///|
pub impl @lib.Read for PrCurvePluginData with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> PrCurvePluginData raise {
  let msg : PrCurvePluginData = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.read_int32()
      (2, _) => msg.num_thresholds = reader |> @lib.read_uint32()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for PrCurvePluginData with fn write(
  self : PrCurvePluginData,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.version != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_int32(self.version)
  }
  if self.num_thresholds != Default::default() {
    writer |> @lib.write_varint(16UL)
    writer |> @lib.write_uint32(self.num_thresholds)
  }
}

///|
pub impl ToJson for PrCurvePluginData with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.version != Default::default() {
    json["version"] = ToJson::to_json(self.version)
  }
  if self.num_thresholds != Default::default() {
    json["numThresholds"] = ToJson::to_json(self.num_thresholds)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for PrCurvePluginData with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> PrCurvePluginData raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for PrCurvePluginData"),
    )
  }
  let message : PrCurvePluginData = Default::default()
  for key, value in obj {
    match (key, value) {
      ("version", value) => message.version = @json.from_json(value, path~)
      ("numThresholds", value) =>
        message.num_thresholds = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for PrCurvePluginData with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> PrCurvePluginData raise {
  let msg : PrCurvePluginData = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.async_read_int32()
      (2, _) => msg.num_thresholds = reader |> @lib.async_read_uint32()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for PrCurvePluginData with fn write(
  self : PrCurvePluginData,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.version != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_int32(self.version)
  }
  if self.num_thresholds != Default::default() {
    writer |> @lib.async_write_varint(16UL)
    writer |> @lib.async_write_uint32(self.num_thresholds)
  }
}

///|
#deprecated("Use `==` instead")
pub extend PrCurvePluginData with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend PrCurvePluginData with Eq::{not_equal}

///|
pub extend PrCurvePluginData with Debug::{to_repr}

///|
pub extend PrCurvePluginData with Default::{default}

///|
pub extend PrCurvePluginData with @lib.Sized::{size_of}

///|
pub extend PrCurvePluginData with @lib.Read::{read, read_with_limit}

///|
pub extend PrCurvePluginData with @lib.Write::{write}

///|
pub extend PrCurvePluginData with ToJson::{to_json}

///|
pub extend PrCurvePluginData with @json.FromJson::{from_json}
