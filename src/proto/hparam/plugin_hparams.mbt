// Generated from tensorboardX/proto/plugin_hparams.proto by protoc-gen-mbt 0.3.0.
// Copyright 2019 The TensorFlow Authors. All Rights Reserved.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct HParamsPluginData {
  mut version : Int32
  mut data : HParamsPluginData_Data
}

///|
#derive(Eq, Debug)
pub(all) enum HParamsPluginData_Data {
  Experiment(Experiment)
  SessionStartInfo(SessionStartInfo)
  SessionEndInfo(SessionEndInfo)
  NotSet
}

///|
pub impl Default for HParamsPluginData_Data with fn default() -> HParamsPluginData_Data {
  NotSet
}

///|
pub impl @json.FromJson for HParamsPluginData_Data with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> HParamsPluginData_Data raise {
  try HParamsPluginData_Data::Experiment(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try
    HParamsPluginData_Data::SessionStartInfo(json |> @json.from_json(path~))
  catch {
    _ => ()
  } noraise {
    v => return v
  }
  try
    HParamsPluginData_Data::SessionEndInfo(json |> @json.from_json(path~))
  catch {
    _ => ()
  } noraise {
    v => return v
  }
  HParamsPluginData_Data::NotSet
}

///|
pub impl ToJson for HParamsPluginData_Data with fn to_json(
  self : HParamsPluginData_Data,
) -> Json {
  match self {
    HParamsPluginData_Data::Experiment(v) => ToJson::to_json(v)
    HParamsPluginData_Data::SessionStartInfo(v) => ToJson::to_json(v)
    HParamsPluginData_Data::SessionEndInfo(v) => ToJson::to_json(v)
    HParamsPluginData_Data::NotSet => Json::null()
  }
}

///|
#deprecated("Use `==` instead")
pub extend HParamsPluginData_Data with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend HParamsPluginData_Data with Eq::{not_equal}

///|
pub extend HParamsPluginData_Data with Debug::{to_repr}

///|
pub extend HParamsPluginData_Data with Default::{default}

///|
pub extend HParamsPluginData_Data with ToJson::{to_json}

///|
pub extend HParamsPluginData_Data with @json.FromJson::{from_json}

///|
pub impl @lib.Sized for HParamsPluginData with fn size_of(self) {
  let mut size = 0U
  if self.version != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.version))
  }
  match self.data {
    Experiment(v) =>
      size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    SessionStartInfo(v) =>
      size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
    SessionEndInfo(v) =>
      size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
    NotSet => ()
  }
  size
}

///|
pub impl Default for HParamsPluginData with fn default() -> HParamsPluginData {
  HParamsPluginData::{
    version: Default::default(),
    data: HParamsPluginData_Data::NotSet,
  }
}

///|
#alias(new, deprecated)
pub fn HParamsPluginData::HParamsPluginData(
  version : Int32,
  data~ : HParamsPluginData_Data = HParamsPluginData_Data::NotSet,
) -> HParamsPluginData {
  HParamsPluginData::{ version, data, }
}

///|
pub impl @lib.Read for HParamsPluginData with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> HParamsPluginData raise {
  let msg : HParamsPluginData = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.read_int32()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.data = (reader |> @lib.read_message() : Experiment)
          |> HParamsPluginData_Data::Experiment
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.data = (reader |> @lib.read_message() : SessionStartInfo)
          |> HParamsPluginData_Data::SessionStartInfo
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.data = (reader |> @lib.read_message() : SessionEndInfo)
          |> HParamsPluginData_Data::SessionEndInfo
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for HParamsPluginData with fn write(
  self : HParamsPluginData,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.version != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_int32(self.version)
  }
  match self.data {
    HParamsPluginData_Data::Experiment(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
    }
    HParamsPluginData_Data::SessionStartInfo(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_message(v)
    }
    HParamsPluginData_Data::SessionEndInfo(v) => {
      writer |> @lib.write_varint(34UL)
      writer |> @lib.write_message(v)
    }
    HParamsPluginData_Data::NotSet => ()
  }
}

///|
pub impl ToJson for HParamsPluginData with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.version != Default::default() {
    json["version"] = ToJson::to_json(self.version)
  }
  match self.data {
    NotSet => ()
    Experiment(v) => json["experiment"] = ToJson::to_json(v)
    SessionStartInfo(v) => json["sessionStartInfo"] = ToJson::to_json(v)
    SessionEndInfo(v) => json["sessionEndInfo"] = ToJson::to_json(v)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for HParamsPluginData with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> HParamsPluginData raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for HParamsPluginData"),
    )
  }
  let message : HParamsPluginData = Default::default()
  for key, value in obj {
    match (key, value) {
      ("version", value) => message.version = @json.from_json(value, path~)
      ("experiment", value) => message.data = @json.from_json(value, path~)
      ("sessionStartInfo", value) =>
        message.data = @json.from_json(value, path~)
      ("sessionEndInfo", value) => message.data = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for HParamsPluginData with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> HParamsPluginData raise {
  let msg : HParamsPluginData = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.async_read_int32()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.data = (reader |> @lib.async_read_message() : Experiment)
          |> HParamsPluginData_Data::Experiment
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.data = (reader |> @lib.async_read_message() : SessionStartInfo)
          |> HParamsPluginData_Data::SessionStartInfo
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.data = (reader |> @lib.async_read_message() : SessionEndInfo)
          |> HParamsPluginData_Data::SessionEndInfo
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for HParamsPluginData with fn write(
  self : HParamsPluginData,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.version != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_int32(self.version)
  }
  match self.data {
    HParamsPluginData_Data::Experiment(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
    }
    HParamsPluginData_Data::SessionStartInfo(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_message(v)
    }
    HParamsPluginData_Data::SessionEndInfo(v) => {
      writer |> @lib.async_write_varint(34UL)
      writer |> @lib.async_write_message(v)
    }
    HParamsPluginData_Data::NotSet => ()
  }
}

///|
#deprecated("Use `==` instead")
pub extend HParamsPluginData with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend HParamsPluginData with Eq::{not_equal}

///|
pub extend HParamsPluginData with Debug::{to_repr}

///|
pub extend HParamsPluginData with Default::{default}

///|
pub extend HParamsPluginData with @lib.Sized::{size_of}

///|
pub extend HParamsPluginData with @lib.Read::{read, read_with_limit}

///|
pub extend HParamsPluginData with @lib.Write::{write}

///|
pub extend HParamsPluginData with ToJson::{to_json}

///|
pub extend HParamsPluginData with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct SessionStartInfo_HparamsEntry {
  mut key : String
  mut value : @protobuf.Value
}

///|
pub impl @lib.Sized for SessionStartInfo_HparamsEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  size
}

///|
pub impl Default for SessionStartInfo_HparamsEntry with fn default() -> SessionStartInfo_HparamsEntry {
  SessionStartInfo_HparamsEntry::{
    key: Default::default(),
    value: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn SessionStartInfo_HparamsEntry::SessionStartInfo_HparamsEntry(
  key : String,
  value : @protobuf.Value,
) -> SessionStartInfo_HparamsEntry {
  SessionStartInfo_HparamsEntry::{ key, value, }
}

///|
pub impl @lib.Read for SessionStartInfo_HparamsEntry with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> SessionStartInfo_HparamsEntry raise {
  let msg : SessionStartInfo_HparamsEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.read_message() : @protobuf.Value)
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for SessionStartInfo_HparamsEntry with fn write(
  self : SessionStartInfo_HparamsEntry,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.key != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.key)
  }
  writer |> @lib.write_varint(18UL)
  writer |> @lib.write_message(self.value)
}

///|
pub impl ToJson for SessionStartInfo_HparamsEntry with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.key != Default::default() {
    json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
    json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for SessionStartInfo_HparamsEntry with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> SessionStartInfo_HparamsEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for SessionStartInfo_HparamsEntry"),
    )
  }
  let message : SessionStartInfo_HparamsEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for SessionStartInfo_HparamsEntry with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> SessionStartInfo_HparamsEntry raise {
  let msg : SessionStartInfo_HparamsEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.async_read_message() : @protobuf.Value)
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for SessionStartInfo_HparamsEntry with fn write(
  self : SessionStartInfo_HparamsEntry,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.key != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.key)
  }
  writer |> @lib.async_write_varint(18UL)
  writer |> @lib.async_write_message(self.value)
}

///|
#deprecated("Use `==` instead")
pub extend SessionStartInfo_HparamsEntry with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend SessionStartInfo_HparamsEntry with Eq::{not_equal}

///|
pub extend SessionStartInfo_HparamsEntry with Debug::{to_repr}

///|
pub extend SessionStartInfo_HparamsEntry with Default::{default}

///|
pub extend SessionStartInfo_HparamsEntry with @lib.Sized::{size_of}

///|
pub extend SessionStartInfo_HparamsEntry with @lib.Read::{read, read_with_limit}

///|
pub extend SessionStartInfo_HparamsEntry with @lib.Write::{write}

///|
pub extend SessionStartInfo_HparamsEntry with ToJson::{to_json}

///|
pub extend SessionStartInfo_HparamsEntry with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct SessionStartInfo {
  mut hparams : Map[String, @protobuf.Value]
  mut model_uri : String
  mut monitor_url : String
  mut group_name : String
  mut start_time_secs : Double
}

///|
pub impl @lib.Sized for SessionStartInfo with fn size_of(self) {
  let mut size = 0U
  for k, v in self.hparams {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(1U, key_size + value_size)
  }
  if self.model_uri != Default::default() {
    size += @lib.size_of_length_delimited_field(
      2U,
      @lib.size_of(self.model_uri),
    )
  }
  if self.monitor_url != Default::default() {
    size += @lib.size_of_length_delimited_field(
      3U,
      @lib.size_of(self.monitor_url),
    )
  }
  if self.group_name != Default::default() {
    size += @lib.size_of_length_delimited_field(
      4U,
      @lib.size_of(self.group_name),
    )
  }
  if self.start_time_secs != Default::default() {
    size += @lib.size_of_field(5U, 8U)
  }
  size
}

///|
pub impl Default for SessionStartInfo with fn default() -> SessionStartInfo {
  SessionStartInfo::{
    hparams: {},
    model_uri: Default::default(),
    monitor_url: Default::default(),
    group_name: Default::default(),
    start_time_secs: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn SessionStartInfo::SessionStartInfo(
  hparams : Map[String, @protobuf.Value],
  model_uri : String,
  monitor_url : String,
  group_name : String,
  start_time_secs : Double,
) -> SessionStartInfo {
  SessionStartInfo::{
    hparams,
    model_uri,
    monitor_url,
    group_name,
    start_time_secs,
  }
}

///|
pub impl @lib.Read for SessionStartInfo with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> SessionStartInfo raise {
  let msg : SessionStartInfo = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let { key, value, } = (
          reader |> @lib.read_message() : SessionStartInfo_HparamsEntry)
        msg.hparams[key] = value
      }
      (2, _) => msg.model_uri = reader |> @lib.read_string()
      (3, _) => msg.monitor_url = reader |> @lib.read_string()
      (4, _) => msg.group_name = reader |> @lib.read_string()
      (5, _) => msg.start_time_secs = reader |> @lib.read_double()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for SessionStartInfo with fn write(
  self : SessionStartInfo,
  writer : &@lib.Writer,
) -> Unit raise {
  let keys = self.hparams.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.hparams.get(k).unwrap()
    writer |> @lib.write_varint(10UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(v)
  }
  if self.model_uri != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.model_uri)
  }
  if self.monitor_url != Default::default() {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_string(self.monitor_url)
  }
  if self.group_name != Default::default() {
    writer |> @lib.write_varint(34UL)
    writer |> @lib.write_string(self.group_name)
  }
  if self.start_time_secs != Default::default() {
    writer |> @lib.write_varint(41UL)
    writer |> @lib.write_double(self.start_time_secs)
  }
}

///|
pub impl ToJson for SessionStartInfo with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.hparams != Default::default() {
    json["hparams"] = ToJson::to_json(self.hparams)
  }
  if self.model_uri != Default::default() {
    json["modelUri"] = ToJson::to_json(self.model_uri)
  }
  if self.monitor_url != Default::default() {
    json["monitorUrl"] = ToJson::to_json(self.monitor_url)
  }
  if self.group_name != Default::default() {
    json["groupName"] = ToJson::to_json(self.group_name)
  }
  if self.start_time_secs != Default::default() {
    json["startTimeSecs"] = ToJson::to_json(self.start_time_secs)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for SessionStartInfo with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> SessionStartInfo raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for SessionStartInfo"),
    )
  }
  let message : SessionStartInfo = Default::default()
  for key, value in obj {
    match (key, value) {
      ("hparams", _) => message.hparams = @json.from_json(value, path~)
      ("modelUri", value) => message.model_uri = @json.from_json(value, path~)
      ("monitorUrl", value) =>
        message.monitor_url = @json.from_json(value, path~)
      ("groupName", value) => message.group_name = @json.from_json(value, path~)
      ("startTimeSecs", value) =>
        message.start_time_secs = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for SessionStartInfo with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> SessionStartInfo raise {
  let msg : SessionStartInfo = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let { key, value, } = (
          reader |> @lib.async_read_message() : SessionStartInfo_HparamsEntry)
        msg.hparams[key] = value
      }
      (2, _) => msg.model_uri = reader |> @lib.async_read_string()
      (3, _) => msg.monitor_url = reader |> @lib.async_read_string()
      (4, _) => msg.group_name = reader |> @lib.async_read_string()
      (5, _) => msg.start_time_secs = reader |> @lib.async_read_double()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for SessionStartInfo with fn write(
  self : SessionStartInfo,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  let keys = self.hparams.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.hparams.get(k).unwrap()
    writer |> @lib.async_write_varint(10UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(v)
  }
  if self.model_uri != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.model_uri)
  }
  if self.monitor_url != Default::default() {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_string(self.monitor_url)
  }
  if self.group_name != Default::default() {
    writer |> @lib.async_write_varint(34UL)
    writer |> @lib.async_write_string(self.group_name)
  }
  if self.start_time_secs != Default::default() {
    writer |> @lib.async_write_varint(41UL)
    writer |> @lib.async_write_double(self.start_time_secs)
  }
}

///|
#deprecated("Use `==` instead")
pub extend SessionStartInfo with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend SessionStartInfo with Eq::{not_equal}

///|
pub extend SessionStartInfo with Debug::{to_repr}

///|
pub extend SessionStartInfo with Default::{default}

///|
pub extend SessionStartInfo with @lib.Sized::{size_of}

///|
pub extend SessionStartInfo with @lib.Read::{read, read_with_limit}

///|
pub extend SessionStartInfo with @lib.Write::{write}

///|
pub extend SessionStartInfo with ToJson::{to_json}

///|
pub extend SessionStartInfo with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct SessionEndInfo {
  mut status : Status
  mut end_time_secs : Double
}

///|
pub impl @lib.Sized for SessionEndInfo with fn size_of(self) {
  let mut size = 0U
  if self.status != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.status))
  }
  if self.end_time_secs != Default::default() {
    size += @lib.size_of_field(2U, 8U)
  }
  size
}

///|
pub impl Default for SessionEndInfo with fn default() -> SessionEndInfo {
  SessionEndInfo::{
    status: Default::default(),
    end_time_secs: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn SessionEndInfo::SessionEndInfo(
  status : Status,
  end_time_secs : Double,
) -> SessionEndInfo {
  SessionEndInfo::{ status, end_time_secs, }
}

///|
pub impl @lib.Read for SessionEndInfo with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> SessionEndInfo raise {
  let msg : SessionEndInfo = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.status = reader |> @lib.read_enum() |> Status::from_enum
      (2, _) => msg.end_time_secs = reader |> @lib.read_double()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for SessionEndInfo with fn write(
  self : SessionEndInfo,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.status != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_enum(self.status.to_enum())
  }
  if self.end_time_secs != Default::default() {
    writer |> @lib.write_varint(17UL)
    writer |> @lib.write_double(self.end_time_secs)
  }
}

///|
pub impl ToJson for SessionEndInfo with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.status != Default::default() {
    json["status"] = ToJson::to_json(self.status)
  }
  if self.end_time_secs != Default::default() {
    json["endTimeSecs"] = ToJson::to_json(self.end_time_secs)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for SessionEndInfo with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> SessionEndInfo raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for SessionEndInfo"))
  }
  let message : SessionEndInfo = Default::default()
  for key, value in obj {
    match (key, value) {
      ("status", value) => message.status = @json.from_json(value, path~)
      ("endTimeSecs", value) =>
        message.end_time_secs = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for SessionEndInfo with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> SessionEndInfo raise {
  let msg : SessionEndInfo = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) =>
        msg.status = reader |> @lib.async_read_enum() |> Status::from_enum
      (2, _) => msg.end_time_secs = reader |> @lib.async_read_double()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for SessionEndInfo with fn write(
  self : SessionEndInfo,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.status != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_enum(self.status.to_enum())
  }
  if self.end_time_secs != Default::default() {
    writer |> @lib.async_write_varint(17UL)
    writer |> @lib.async_write_double(self.end_time_secs)
  }
}

///|
#deprecated("Use `==` instead")
pub extend SessionEndInfo with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend SessionEndInfo with Eq::{not_equal}

///|
pub extend SessionEndInfo with Debug::{to_repr}

///|
pub extend SessionEndInfo with Default::{default}

///|
pub extend SessionEndInfo with @lib.Sized::{size_of}

///|
pub extend SessionEndInfo with @lib.Read::{read, read_with_limit}

///|
pub extend SessionEndInfo with @lib.Write::{write}

///|
pub extend SessionEndInfo with ToJson::{to_json}

///|
pub extend SessionEndInfo with @json.FromJson::{from_json}
