// Generated from tensorboardX/proto/summary.proto by protoc-gen-mbt 0.3.0.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct SummaryDescription {
  mut type_hint : String
}

///|
pub impl @lib.Sized for SummaryDescription with fn size_of(self) {
  let mut size = 0U
  if self.type_hint != Default::default() {
    size += @lib.size_of_length_delimited_field(
      1U,
      @lib.size_of(self.type_hint),
    )
  }
  size
}

///|
pub impl Default for SummaryDescription with fn default() -> SummaryDescription {
  SummaryDescription::{ type_hint: Default::default(), }
}

///|
#alias(new, deprecated)
pub fn SummaryDescription::SummaryDescription(
  type_hint : String,
) -> SummaryDescription {
  SummaryDescription::{ type_hint, }
}

///|
pub impl @lib.Read for SummaryDescription with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> SummaryDescription raise {
  let msg : SummaryDescription = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.type_hint = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for SummaryDescription with fn write(
  self : SummaryDescription,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.type_hint != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.type_hint)
  }
}

///|
pub impl ToJson for SummaryDescription with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.type_hint != Default::default() {
    json["typeHint"] = ToJson::to_json(self.type_hint)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for SummaryDescription with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> SummaryDescription raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for SummaryDescription"),
    )
  }
  let message : SummaryDescription = Default::default()
  for key, value in obj {
    match (key, value) {
      ("typeHint", value) => message.type_hint = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for SummaryDescription with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> SummaryDescription raise {
  let msg : SummaryDescription = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.type_hint = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for SummaryDescription with fn write(
  self : SummaryDescription,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.type_hint != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.type_hint)
  }
}

///|
#deprecated("Use `==` instead")
pub extend SummaryDescription with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend SummaryDescription with Eq::{not_equal}

///|
pub extend SummaryDescription with Debug::{to_repr}

///|
pub extend SummaryDescription with Default::{default}

///|
pub extend SummaryDescription with @lib.Sized::{size_of}

///|
pub extend SummaryDescription with @lib.Read::{read, read_with_limit}

///|
pub extend SummaryDescription with @lib.Write::{write}

///|
pub extend SummaryDescription with ToJson::{to_json}

///|
pub extend SummaryDescription with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct HistogramProto {
  mut min : Double
  mut max : Double
  mut num : Double
  mut sum : Double
  mut sum_squares : Double
  mut bucket_limit : Array[Double]
  mut bucket : Array[Double]
}

///|
pub impl @lib.Sized for HistogramProto with fn size_of(self) {
  let mut size = 0U
  if self.min != Default::default() {
    size += @lib.size_of_field(1U, 8U)
  }
  if self.max != Default::default() {
    size += @lib.size_of_field(2U, 8U)
  }
  if self.num != Default::default() {
    size += @lib.size_of_field(3U, 8U)
  }
  if self.sum != Default::default() {
    size += @lib.size_of_field(4U, 8U)
  }
  if self.sum_squares != Default::default() {
    size += @lib.size_of_field(5U, 8U)
  }
  if !self.bucket_limit.is_empty() {
    size += @lib.size_of_length_delimited_field(
      6U,
      self.bucket_limit.length().reinterpret_as_uint() * 8,
    )
  }
  if !self.bucket.is_empty() {
    size += @lib.size_of_length_delimited_field(
      7U,
      self.bucket.length().reinterpret_as_uint() * 8,
    )
  }
  size
}

///|
pub impl Default for HistogramProto with fn default() -> HistogramProto {
  HistogramProto::{
    min: Default::default(),
    max: Default::default(),
    num: Default::default(),
    sum: Default::default(),
    sum_squares: Default::default(),
    bucket_limit: [],
    bucket: [],
  }
}

///|
#alias(new, deprecated)
pub fn HistogramProto::HistogramProto(
  min : Double,
  max : Double,
  num : Double,
  sum : Double,
  sum_squares : Double,
  bucket_limit : Array[Double],
  bucket : Array[Double],
) -> HistogramProto {
  HistogramProto::{ min, max, num, sum, sum_squares, bucket_limit, bucket, }
}

///|
pub impl @lib.Read for HistogramProto with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> HistogramProto raise {
  let msg : HistogramProto = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.min = reader |> @lib.read_double()
      (2, _) => msg.max = reader |> @lib.read_double()
      (3, _) => msg.num = reader |> @lib.read_double()
      (4, _) => msg.sum = reader |> @lib.read_double()
      (5, _) => msg.sum_squares = reader |> @lib.read_double()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.bucket_limit.push_iter(
          (reader |> @lib.read_packed(@lib.read_double, Some(8))).iter(),
        )
      (6, @lib.WIRE_TYPE_FIXED64) =>
        msg.bucket_limit.push(reader |> @lib.read_double())
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.bucket.push_iter(
          (reader |> @lib.read_packed(@lib.read_double, Some(8))).iter(),
        )
      (7, @lib.WIRE_TYPE_FIXED64) =>
        msg.bucket.push(reader |> @lib.read_double())
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for HistogramProto with fn write(
  self : HistogramProto,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.min != Default::default() {
    writer |> @lib.write_varint(9UL)
    writer |> @lib.write_double(self.min)
  }
  if self.max != Default::default() {
    writer |> @lib.write_varint(17UL)
    writer |> @lib.write_double(self.max)
  }
  if self.num != Default::default() {
    writer |> @lib.write_varint(25UL)
    writer |> @lib.write_double(self.num)
  }
  if self.sum != Default::default() {
    writer |> @lib.write_varint(33UL)
    writer |> @lib.write_double(self.sum)
  }
  if self.sum_squares != Default::default() {
    writer |> @lib.write_varint(41UL)
    writer |> @lib.write_double(self.sum_squares)
  }
  if !self.bucket_limit.is_empty() {
    writer |> @lib.write_varint(50UL)
    let size = self.bucket_limit.length().reinterpret_as_uint() * 8
    writer |> @lib.write_uint32(size)
    for item in self.bucket_limit {
      writer |> @lib.write_double(item)
    }
  }
  if !self.bucket.is_empty() {
    writer |> @lib.write_varint(58UL)
    let size = self.bucket.length().reinterpret_as_uint() * 8
    writer |> @lib.write_uint32(size)
    for item in self.bucket {
      writer |> @lib.write_double(item)
    }
  }
}

///|
pub impl ToJson for HistogramProto with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.min != Default::default() {
    json["min"] = ToJson::to_json(self.min)
  }
  if self.max != Default::default() {
    json["max"] = ToJson::to_json(self.max)
  }
  if self.num != Default::default() {
    json["num"] = ToJson::to_json(self.num)
  }
  if self.sum != Default::default() {
    json["sum"] = ToJson::to_json(self.sum)
  }
  if self.sum_squares != Default::default() {
    json["sumSquares"] = ToJson::to_json(self.sum_squares)
  }
  if self.bucket_limit != Default::default() {
    json["bucketLimit"] = ToJson::to_json(self.bucket_limit)
  }
  if self.bucket != Default::default() {
    json["bucket"] = ToJson::to_json(self.bucket)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for HistogramProto with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> HistogramProto raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for HistogramProto"))
  }
  let message : HistogramProto = Default::default()
  for key, value in obj {
    match (key, value) {
      ("min", value) => message.min = @json.from_json(value, path~)
      ("max", value) => message.max = @json.from_json(value, path~)
      ("num", value) => message.num = @json.from_json(value, path~)
      ("sum", value) => message.sum = @json.from_json(value, path~)
      ("sumSquares", value) =>
        message.sum_squares = @json.from_json(value, path~)
      ("bucketLimit", Array(value)) =>
        message.bucket_limit = value.map(v => @json.from_json(v, path~))
      ("bucket", Array(value)) =>
        message.bucket = value.map(v => @json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for HistogramProto with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> HistogramProto raise {
  let msg : HistogramProto = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.min = reader |> @lib.async_read_double()
      (2, _) => msg.max = reader |> @lib.async_read_double()
      (3, _) => msg.num = reader |> @lib.async_read_double()
      (4, _) => msg.sum = reader |> @lib.async_read_double()
      (5, _) => msg.sum_squares = reader |> @lib.async_read_double()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.bucket_limit.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_double, Some(8))).iter(),
        )
      (6, @lib.WIRE_TYPE_FIXED64) =>
        msg.bucket_limit.push(reader |> @lib.async_read_double())
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.bucket.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_double, Some(8))).iter(),
        )
      (7, @lib.WIRE_TYPE_FIXED64) =>
        msg.bucket.push(reader |> @lib.async_read_double())
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for HistogramProto with fn write(
  self : HistogramProto,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.min != Default::default() {
    writer |> @lib.async_write_varint(9UL)
    writer |> @lib.async_write_double(self.min)
  }
  if self.max != Default::default() {
    writer |> @lib.async_write_varint(17UL)
    writer |> @lib.async_write_double(self.max)
  }
  if self.num != Default::default() {
    writer |> @lib.async_write_varint(25UL)
    writer |> @lib.async_write_double(self.num)
  }
  if self.sum != Default::default() {
    writer |> @lib.async_write_varint(33UL)
    writer |> @lib.async_write_double(self.sum)
  }
  if self.sum_squares != Default::default() {
    writer |> @lib.async_write_varint(41UL)
    writer |> @lib.async_write_double(self.sum_squares)
  }
  if !self.bucket_limit.is_empty() {
    writer |> @lib.async_write_varint(50UL)
    let size = self.bucket_limit.length().reinterpret_as_uint() * 8
    writer |> @lib.async_write_uint32(size)
    for item in self.bucket_limit {
      writer |> @lib.async_write_double(item)
    }
  }
  if !self.bucket.is_empty() {
    writer |> @lib.async_write_varint(58UL)
    let size = self.bucket.length().reinterpret_as_uint() * 8
    writer |> @lib.async_write_uint32(size)
    for item in self.bucket {
      writer |> @lib.async_write_double(item)
    }
  }
}

///|
#deprecated("Use `==` instead")
pub extend HistogramProto with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend HistogramProto with Eq::{not_equal}

///|
pub extend HistogramProto with Debug::{to_repr}

///|
pub extend HistogramProto with Default::{default}

///|
pub extend HistogramProto with @lib.Sized::{size_of}

///|
pub extend HistogramProto with @lib.Read::{read, read_with_limit}

///|
pub extend HistogramProto with @lib.Write::{write}

///|
pub extend HistogramProto with ToJson::{to_json}

///|
pub extend HistogramProto with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct SummaryMetadata_PluginData {
  mut plugin_name : String
  mut content : Bytes
}

///|
pub impl @lib.Sized for SummaryMetadata_PluginData with fn size_of(self) {
  let mut size = 0U
  if self.plugin_name != Default::default() {
    size += @lib.size_of_length_delimited_field(
      1U,
      @lib.size_of(self.plugin_name),
    )
  }
  if self.content != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.content))
  }
  size
}

///|
pub impl Default for SummaryMetadata_PluginData with fn default() -> SummaryMetadata_PluginData {
  SummaryMetadata_PluginData::{
    plugin_name: Default::default(),
    content: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn SummaryMetadata_PluginData::SummaryMetadata_PluginData(
  plugin_name : String,
  content : Bytes,
) -> SummaryMetadata_PluginData {
  SummaryMetadata_PluginData::{ plugin_name, content, }
}

///|
pub impl @lib.Read for SummaryMetadata_PluginData with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> SummaryMetadata_PluginData raise {
  let msg : SummaryMetadata_PluginData = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.plugin_name = reader |> @lib.read_string()
      (2, _) => msg.content = reader |> @lib.read_bytes()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for SummaryMetadata_PluginData with fn write(
  self : SummaryMetadata_PluginData,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.plugin_name != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.plugin_name)
  }
  if self.content != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_bytes(self.content)
  }
}

///|
pub impl ToJson for SummaryMetadata_PluginData with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.plugin_name != Default::default() {
    json["pluginName"] = ToJson::to_json(self.plugin_name)
  }
  if self.content != Default::default() {
    json["content"] = Json(@lib.base64_encode(self.content))
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for SummaryMetadata_PluginData with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> SummaryMetadata_PluginData raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for SummaryMetadata_PluginData"),
    )
  }
  let message : SummaryMetadata_PluginData = Default::default()
  for key, value in obj {
    match (key, value) {
      ("pluginName", value) =>
        message.plugin_name = @json.from_json(value, path~)
      ("content", String(value)) =>
        message.content = @lib.base64_decode(value) catch {
          _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding"))
        }
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for SummaryMetadata_PluginData with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> SummaryMetadata_PluginData raise {
  let msg : SummaryMetadata_PluginData = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.plugin_name = reader |> @lib.async_read_string()
      (2, _) => msg.content = reader |> @lib.async_read_bytes()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for SummaryMetadata_PluginData with fn write(
  self : SummaryMetadata_PluginData,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.plugin_name != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.plugin_name)
  }
  if self.content != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_bytes(self.content)
  }
}

///|
#deprecated("Use `==` instead")
pub extend SummaryMetadata_PluginData with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend SummaryMetadata_PluginData with Eq::{not_equal}

///|
pub extend SummaryMetadata_PluginData with Debug::{to_repr}

///|
pub extend SummaryMetadata_PluginData with Default::{default}

///|
pub extend SummaryMetadata_PluginData with @lib.Sized::{size_of}

///|
pub extend SummaryMetadata_PluginData with @lib.Read::{read, read_with_limit}

///|
pub extend SummaryMetadata_PluginData with @lib.Write::{write}

///|
pub extend SummaryMetadata_PluginData with ToJson::{to_json}

///|
pub extend SummaryMetadata_PluginData with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct SummaryMetadata {
  mut plugin_data : SummaryMetadata_PluginData?
  mut display_name : String
  mut summary_description : String
}

///|
pub impl @lib.Sized for SummaryMetadata with fn size_of(self) {
  let mut size = 0U
  if self.plugin_data is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.display_name != Default::default() {
    size += @lib.size_of_length_delimited_field(
      2U,
      @lib.size_of(self.display_name),
    )
  }
  if self.summary_description != Default::default() {
    size += @lib.size_of_length_delimited_field(
      3U,
      @lib.size_of(self.summary_description),
    )
  }
  size
}

///|
pub impl Default for SummaryMetadata with fn default() -> SummaryMetadata {
  SummaryMetadata::{
    plugin_data: None,
    display_name: Default::default(),
    summary_description: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn SummaryMetadata::SummaryMetadata(
  plugin_data? : SummaryMetadata_PluginData,
  display_name : String,
  summary_description : String,
) -> SummaryMetadata {
  SummaryMetadata::{ plugin_data, display_name, summary_description, }
}

///|
pub impl @lib.Read for SummaryMetadata with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> SummaryMetadata raise {
  let msg : SummaryMetadata = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.plugin_data = (
            reader |> @lib.read_message() : SummaryMetadata_PluginData)
          |> Some
      (2, _) => msg.display_name = reader |> @lib.read_string()
      (3, _) => msg.summary_description = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for SummaryMetadata with fn write(
  self : SummaryMetadata,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.plugin_data is Some(v) {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(v)
  }
  if self.display_name != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.display_name)
  }
  if self.summary_description != Default::default() {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_string(self.summary_description)
  }
}

///|
pub impl ToJson for SummaryMetadata with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  match self.plugin_data {
    Some(v) => json["pluginData"] = ToJson::to_json(v)
    _ => ()
  }
  if self.display_name != Default::default() {
    json["displayName"] = ToJson::to_json(self.display_name)
  }
  if self.summary_description != Default::default() {
    json["summaryDescription"] = ToJson::to_json(self.summary_description)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for SummaryMetadata with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> SummaryMetadata raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for SummaryMetadata"),
    )
  }
  let message : SummaryMetadata = Default::default()
  for key, value in obj {
    match (key, value) {
      ("pluginData", value) =>
        message.plugin_data = Some(@json.from_json(value, path~))
      ("displayName", value) =>
        message.display_name = @json.from_json(value, path~)
      ("summaryDescription", value) =>
        message.summary_description = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for SummaryMetadata with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> SummaryMetadata raise {
  let msg : SummaryMetadata = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.plugin_data = (
            reader |> @lib.async_read_message() : SummaryMetadata_PluginData)
          |> Some
      (2, _) => msg.display_name = reader |> @lib.async_read_string()
      (3, _) => msg.summary_description = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for SummaryMetadata with fn write(
  self : SummaryMetadata,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.plugin_data is Some(v) {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(v)
  }
  if self.display_name != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.display_name)
  }
  if self.summary_description != Default::default() {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_string(self.summary_description)
  }
}

///|
#deprecated("Use `==` instead")
pub extend SummaryMetadata with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend SummaryMetadata with Eq::{not_equal}

///|
pub extend SummaryMetadata with Debug::{to_repr}

///|
pub extend SummaryMetadata with Default::{default}

///|
pub extend SummaryMetadata with @lib.Sized::{size_of}

///|
pub extend SummaryMetadata with @lib.Read::{read, read_with_limit}

///|
pub extend SummaryMetadata with @lib.Write::{write}

///|
pub extend SummaryMetadata with ToJson::{to_json}

///|
pub extend SummaryMetadata with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct Summary_Image {
  mut height : Int32
  mut width : Int32
  mut colorspace : Int32
  mut encoded_image_string : Bytes
}

///|
pub impl @lib.Sized for Summary_Image with fn size_of(self) {
  let mut size = 0U
  if self.height != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.height))
  }
  if self.width != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.width))
  }
  if self.colorspace != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.colorspace))
  }
  if self.encoded_image_string != Default::default() {
    size += @lib.size_of_length_delimited_field(
      4U,
      @lib.size_of(self.encoded_image_string),
    )
  }
  size
}

///|
pub impl Default for Summary_Image with fn default() -> Summary_Image {
  Summary_Image::{
    height: Default::default(),
    width: Default::default(),
    colorspace: Default::default(),
    encoded_image_string: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn Summary_Image::Summary_Image(
  height : Int32,
  width : Int32,
  colorspace : Int32,
  encoded_image_string : Bytes,
) -> Summary_Image {
  Summary_Image::{ height, width, colorspace, encoded_image_string, }
}

///|
pub impl @lib.Read for Summary_Image with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> Summary_Image raise {
  let msg : Summary_Image = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.height = reader |> @lib.read_int32()
      (2, _) => msg.width = reader |> @lib.read_int32()
      (3, _) => msg.colorspace = reader |> @lib.read_int32()
      (4, _) => msg.encoded_image_string = reader |> @lib.read_bytes()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for Summary_Image with fn write(
  self : Summary_Image,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.height != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_int32(self.height)
  }
  if self.width != Default::default() {
    writer |> @lib.write_varint(16UL)
    writer |> @lib.write_int32(self.width)
  }
  if self.colorspace != Default::default() {
    writer |> @lib.write_varint(24UL)
    writer |> @lib.write_int32(self.colorspace)
  }
  if self.encoded_image_string != Default::default() {
    writer |> @lib.write_varint(34UL)
    writer |> @lib.write_bytes(self.encoded_image_string)
  }
}

///|
pub impl ToJson for Summary_Image with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.height != Default::default() {
    json["height"] = ToJson::to_json(self.height)
  }
  if self.width != Default::default() {
    json["width"] = ToJson::to_json(self.width)
  }
  if self.colorspace != Default::default() {
    json["colorspace"] = ToJson::to_json(self.colorspace)
  }
  if self.encoded_image_string != Default::default() {
    json["encodedImageString"] = Json(
      @lib.base64_encode(self.encoded_image_string),
    )
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for Summary_Image with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Summary_Image raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Summary_Image"))
  }
  let message : Summary_Image = Default::default()
  for key, value in obj {
    match (key, value) {
      ("height", value) => message.height = @json.from_json(value, path~)
      ("width", value) => message.width = @json.from_json(value, path~)
      ("colorspace", value) =>
        message.colorspace = @json.from_json(value, path~)
      ("encodedImageString", String(value)) =>
        message.encoded_image_string = @lib.base64_decode(value) catch {
          _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding"))
        }
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for Summary_Image with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> Summary_Image raise {
  let msg : Summary_Image = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.height = reader |> @lib.async_read_int32()
      (2, _) => msg.width = reader |> @lib.async_read_int32()
      (3, _) => msg.colorspace = reader |> @lib.async_read_int32()
      (4, _) => msg.encoded_image_string = reader |> @lib.async_read_bytes()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for Summary_Image with fn write(
  self : Summary_Image,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.height != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_int32(self.height)
  }
  if self.width != Default::default() {
    writer |> @lib.async_write_varint(16UL)
    writer |> @lib.async_write_int32(self.width)
  }
  if self.colorspace != Default::default() {
    writer |> @lib.async_write_varint(24UL)
    writer |> @lib.async_write_int32(self.colorspace)
  }
  if self.encoded_image_string != Default::default() {
    writer |> @lib.async_write_varint(34UL)
    writer |> @lib.async_write_bytes(self.encoded_image_string)
  }
}

///|
#deprecated("Use `==` instead")
pub extend Summary_Image with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Summary_Image with Eq::{not_equal}

///|
pub extend Summary_Image with Debug::{to_repr}

///|
pub extend Summary_Image with Default::{default}

///|
pub extend Summary_Image with @lib.Sized::{size_of}

///|
pub extend Summary_Image with @lib.Read::{read, read_with_limit}

///|
pub extend Summary_Image with @lib.Write::{write}

///|
pub extend Summary_Image with ToJson::{to_json}

///|
pub extend Summary_Image with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct Summary_Audio {
  mut sample_rate : Float
  mut num_channels : Int64
  mut length_frames : Int64
  mut encoded_audio_string : Bytes
  mut content_type : String
}

///|
pub impl @lib.Sized for Summary_Audio with fn size_of(self) {
  let mut size = 0U
  if self.sample_rate != Default::default() {
    size += @lib.size_of_field(1U, 4U)
  }
  if self.num_channels != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.num_channels))
  }
  if self.length_frames != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.length_frames))
  }
  if self.encoded_audio_string != Default::default() {
    size += @lib.size_of_length_delimited_field(
      4U,
      @lib.size_of(self.encoded_audio_string),
    )
  }
  if self.content_type != Default::default() {
    size += @lib.size_of_length_delimited_field(
      5U,
      @lib.size_of(self.content_type),
    )
  }
  size
}

///|
pub impl Default for Summary_Audio with fn default() -> Summary_Audio {
  Summary_Audio::{
    sample_rate: Default::default(),
    num_channels: Default::default(),
    length_frames: Default::default(),
    encoded_audio_string: Default::default(),
    content_type: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn Summary_Audio::Summary_Audio(
  sample_rate : Float,
  num_channels : Int64,
  length_frames : Int64,
  encoded_audio_string : Bytes,
  content_type : String,
) -> Summary_Audio {
  Summary_Audio::{
    sample_rate,
    num_channels,
    length_frames,
    encoded_audio_string,
    content_type,
  }
}

///|
pub impl @lib.Read for Summary_Audio with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> Summary_Audio raise {
  let msg : Summary_Audio = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.sample_rate = reader |> @lib.read_float()
      (2, _) => msg.num_channels = reader |> @lib.read_int64()
      (3, _) => msg.length_frames = reader |> @lib.read_int64()
      (4, _) => msg.encoded_audio_string = reader |> @lib.read_bytes()
      (5, _) => msg.content_type = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for Summary_Audio with fn write(
  self : Summary_Audio,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.sample_rate != Default::default() {
    writer |> @lib.write_varint(13UL)
    writer |> @lib.write_float(self.sample_rate)
  }
  if self.num_channels != Default::default() {
    writer |> @lib.write_varint(16UL)
    writer |> @lib.write_int64(self.num_channels)
  }
  if self.length_frames != Default::default() {
    writer |> @lib.write_varint(24UL)
    writer |> @lib.write_int64(self.length_frames)
  }
  if self.encoded_audio_string != Default::default() {
    writer |> @lib.write_varint(34UL)
    writer |> @lib.write_bytes(self.encoded_audio_string)
  }
  if self.content_type != Default::default() {
    writer |> @lib.write_varint(42UL)
    writer |> @lib.write_string(self.content_type)
  }
}

///|
pub impl ToJson for Summary_Audio with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.sample_rate != Default::default() {
    json["sampleRate"] = ToJson::to_json(self.sample_rate)
  }
  if self.num_channels != Default::default() {
    json["numChannels"] = ToJson::to_json(self.num_channels)
  }
  if self.length_frames != Default::default() {
    json["lengthFrames"] = ToJson::to_json(self.length_frames)
  }
  if self.encoded_audio_string != Default::default() {
    json["encodedAudioString"] = Json(
      @lib.base64_encode(self.encoded_audio_string),
    )
  }
  if self.content_type != Default::default() {
    json["contentType"] = ToJson::to_json(self.content_type)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for Summary_Audio with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Summary_Audio raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Summary_Audio"))
  }
  let message : Summary_Audio = Default::default()
  for key, value in obj {
    match (key, value) {
      ("sampleRate", Number(value, ..)) =>
        message.sample_rate = Float::from_double(value)
      ("numChannels", value) =>
        message.num_channels = @json.from_json(value, path~)
      ("lengthFrames", value) =>
        message.length_frames = @json.from_json(value, path~)
      ("encodedAudioString", String(value)) =>
        message.encoded_audio_string = @lib.base64_decode(value) catch {
          _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding"))
        }
      ("contentType", value) =>
        message.content_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for Summary_Audio with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> Summary_Audio raise {
  let msg : Summary_Audio = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.sample_rate = reader |> @lib.async_read_float()
      (2, _) => msg.num_channels = reader |> @lib.async_read_int64()
      (3, _) => msg.length_frames = reader |> @lib.async_read_int64()
      (4, _) => msg.encoded_audio_string = reader |> @lib.async_read_bytes()
      (5, _) => msg.content_type = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for Summary_Audio with fn write(
  self : Summary_Audio,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.sample_rate != Default::default() {
    writer |> @lib.async_write_varint(13UL)
    writer |> @lib.async_write_float(self.sample_rate)
  }
  if self.num_channels != Default::default() {
    writer |> @lib.async_write_varint(16UL)
    writer |> @lib.async_write_int64(self.num_channels)
  }
  if self.length_frames != Default::default() {
    writer |> @lib.async_write_varint(24UL)
    writer |> @lib.async_write_int64(self.length_frames)
  }
  if self.encoded_audio_string != Default::default() {
    writer |> @lib.async_write_varint(34UL)
    writer |> @lib.async_write_bytes(self.encoded_audio_string)
  }
  if self.content_type != Default::default() {
    writer |> @lib.async_write_varint(42UL)
    writer |> @lib.async_write_string(self.content_type)
  }
}

///|
#deprecated("Use `==` instead")
pub extend Summary_Audio with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Summary_Audio with Eq::{not_equal}

///|
pub extend Summary_Audio with Debug::{to_repr}

///|
pub extend Summary_Audio with Default::{default}

///|
pub extend Summary_Audio with @lib.Sized::{size_of}

///|
pub extend Summary_Audio with @lib.Read::{read, read_with_limit}

///|
pub extend Summary_Audio with @lib.Write::{write}

///|
pub extend Summary_Audio with ToJson::{to_json}

///|
pub extend Summary_Audio with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct Summary_Value {
  mut node_name : String
  mut tag : String
  mut metadata : SummaryMetadata?
  mut value : Summary_Value_Value
}

///|
#derive(Eq, Debug)
pub(all) enum Summary_Value_Value {
  SimpleValue(Float)
  ObsoleteOldStyleHistogram(Bytes)
  Image(Summary_Image)
  Histo(HistogramProto)
  Audio(Summary_Audio)
  Tensor(TensorProto)
  NotSet
}

///|
pub impl Default for Summary_Value_Value with fn default() -> Summary_Value_Value {
  NotSet
}

///|
pub impl @json.FromJson for Summary_Value_Value with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Summary_Value_Value raise {
  try Summary_Value_Value::SimpleValue(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try
    Summary_Value_Value::ObsoleteOldStyleHistogram(
      json |> @json.from_json(path~),
    )
  catch {
    _ => ()
  } noraise {
    v => return v
  }
  try Summary_Value_Value::Image(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try Summary_Value_Value::Histo(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try Summary_Value_Value::Audio(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try Summary_Value_Value::Tensor(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  Summary_Value_Value::NotSet
}

///|
pub impl ToJson for Summary_Value_Value with fn to_json(
  self : Summary_Value_Value,
) -> Json {
  match self {
    Summary_Value_Value::SimpleValue(v) => ToJson::to_json(v)
    Summary_Value_Value::ObsoleteOldStyleHistogram(v) => ToJson::to_json(v)
    Summary_Value_Value::Image(v) => ToJson::to_json(v)
    Summary_Value_Value::Histo(v) => ToJson::to_json(v)
    Summary_Value_Value::Audio(v) => ToJson::to_json(v)
    Summary_Value_Value::Tensor(v) => ToJson::to_json(v)
    Summary_Value_Value::NotSet => Json::null()
  }
}

///|
#deprecated("Use `==` instead")
pub extend Summary_Value_Value with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Summary_Value_Value with Eq::{not_equal}

///|
pub extend Summary_Value_Value with Debug::{to_repr}

///|
pub extend Summary_Value_Value with Default::{default}

///|
pub extend Summary_Value_Value with ToJson::{to_json}

///|
pub extend Summary_Value_Value with @json.FromJson::{from_json}

///|
pub impl @lib.Sized for Summary_Value with fn size_of(self) {
  let mut size = 0U
  if self.node_name != Default::default() {
    size += @lib.size_of_length_delimited_field(
      7U,
      @lib.size_of(self.node_name),
    )
  }
  if self.tag != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.tag))
  }
  if self.metadata is Some(v) {
    size += @lib.size_of_length_delimited_field(9U, @lib.size_of(v))
  }
  match self.value {
    SimpleValue(_) => size += @lib.size_of_field(2U, 4U)
    ObsoleteOldStyleHistogram(v) =>
      size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
    Image(v) => size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
    Histo(v) => size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v))
    Audio(v) => size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v))
    Tensor(v) =>
      size += @lib.size_of_length_delimited_field(8U, @lib.size_of(v))
    NotSet => ()
  }
  size
}

///|
pub impl Default for Summary_Value with fn default() -> Summary_Value {
  Summary_Value::{
    node_name: Default::default(),
    tag: Default::default(),
    metadata: None,
    value: Summary_Value_Value::NotSet,
  }
}

///|
#alias(new, deprecated)
pub fn Summary_Value::Summary_Value(
  node_name : String,
  tag : String,
  metadata? : SummaryMetadata,
  value~ : Summary_Value_Value = Summary_Value_Value::NotSet,
) -> Summary_Value {
  Summary_Value::{ node_name, tag, metadata, value, }
}

///|
pub impl @lib.Read for Summary_Value with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> Summary_Value raise {
  let msg : Summary_Value = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (7, _) => msg.node_name = reader |> @lib.read_string()
      (1, _) => msg.tag = reader |> @lib.read_string()
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.metadata = (reader |> @lib.read_message() : SummaryMetadata) |> Some
      (2, _) =>
        msg.value = reader
          |> @lib.read_float()
          |> Summary_Value_Value::SimpleValue
      (3, _) =>
        msg.value = reader
          |> @lib.read_bytes()
          |> Summary_Value_Value::ObsoleteOldStyleHistogram
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.read_message() : Summary_Image)
          |> Summary_Value_Value::Image
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.read_message() : HistogramProto)
          |> Summary_Value_Value::Histo
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.read_message() : Summary_Audio)
          |> Summary_Value_Value::Audio
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.read_message() : TensorProto)
          |> Summary_Value_Value::Tensor
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for Summary_Value with fn write(
  self : Summary_Value,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.node_name != Default::default() {
    writer |> @lib.write_varint(58UL)
    writer |> @lib.write_string(self.node_name)
  }
  if self.tag != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.tag)
  }
  if self.metadata is Some(v) {
    writer |> @lib.write_varint(74UL)
    writer |> @lib.write_message(v)
  }
  match self.value {
    Summary_Value_Value::SimpleValue(v) => {
      writer |> @lib.write_varint(21UL)
      writer |> @lib.write_float(v)
    }
    Summary_Value_Value::ObsoleteOldStyleHistogram(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_bytes(v)
    }
    Summary_Value_Value::Image(v) => {
      writer |> @lib.write_varint(34UL)
      writer |> @lib.write_message(v)
    }
    Summary_Value_Value::Histo(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_message(v)
    }
    Summary_Value_Value::Audio(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
    }
    Summary_Value_Value::Tensor(v) => {
      writer |> @lib.write_varint(66UL)
      writer |> @lib.write_message(v)
    }
    Summary_Value_Value::NotSet => ()
  }
}

///|
pub impl ToJson for Summary_Value with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.node_name != Default::default() {
    json["nodeName"] = ToJson::to_json(self.node_name)
  }
  if self.tag != Default::default() {
    json["tag"] = ToJson::to_json(self.tag)
  }
  match self.metadata {
    Some(v) => json["metadata"] = ToJson::to_json(v)
    _ => ()
  }
  match self.value {
    NotSet => ()
    SimpleValue(v) => json["simpleValue"] = ToJson::to_json(v)
    ObsoleteOldStyleHistogram(v) =>
      json["obsoleteOldStyleHistogram"] = ToJson::to_json(v)
    Image(v) => json["image"] = ToJson::to_json(v)
    Histo(v) => json["histo"] = ToJson::to_json(v)
    Audio(v) => json["audio"] = ToJson::to_json(v)
    Tensor(v) => json["tensor"] = ToJson::to_json(v)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for Summary_Value with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Summary_Value raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Summary_Value"))
  }
  let message : Summary_Value = Default::default()
  for key, value in obj {
    match (key, value) {
      ("nodeName", value) => message.node_name = @json.from_json(value, path~)
      ("tag", value) => message.tag = @json.from_json(value, path~)
      ("metadata", value) =>
        message.metadata = Some(@json.from_json(value, path~))
      ("simpleValue", value) => message.value = @json.from_json(value, path~)
      ("obsoleteOldStyleHistogram", value) =>
        message.value = @json.from_json(value, path~)
      ("image", value) => message.value = @json.from_json(value, path~)
      ("histo", value) => message.value = @json.from_json(value, path~)
      ("audio", value) => message.value = @json.from_json(value, path~)
      ("tensor", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for Summary_Value with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> Summary_Value raise {
  let msg : Summary_Value = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (7, _) => msg.node_name = reader |> @lib.async_read_string()
      (1, _) => msg.tag = reader |> @lib.async_read_string()
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.metadata = (reader |> @lib.async_read_message() : SummaryMetadata)
          |> Some
      (2, _) =>
        msg.value = reader
          |> @lib.async_read_float()
          |> Summary_Value_Value::SimpleValue
      (3, _) =>
        msg.value = reader
          |> @lib.async_read_bytes()
          |> Summary_Value_Value::ObsoleteOldStyleHistogram
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.async_read_message() : Summary_Image)
          |> Summary_Value_Value::Image
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.async_read_message() : HistogramProto)
          |> Summary_Value_Value::Histo
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.async_read_message() : Summary_Audio)
          |> Summary_Value_Value::Audio
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.async_read_message() : TensorProto)
          |> Summary_Value_Value::Tensor
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for Summary_Value with fn write(
  self : Summary_Value,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.node_name != Default::default() {
    writer |> @lib.async_write_varint(58UL)
    writer |> @lib.async_write_string(self.node_name)
  }
  if self.tag != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.tag)
  }
  if self.metadata is Some(v) {
    writer |> @lib.async_write_varint(74UL)
    writer |> @lib.async_write_message(v)
  }
  match self.value {
    Summary_Value_Value::SimpleValue(v) => {
      writer |> @lib.async_write_varint(21UL)
      writer |> @lib.async_write_float(v)
    }
    Summary_Value_Value::ObsoleteOldStyleHistogram(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_bytes(v)
    }
    Summary_Value_Value::Image(v) => {
      writer |> @lib.async_write_varint(34UL)
      writer |> @lib.async_write_message(v)
    }
    Summary_Value_Value::Histo(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_message(v)
    }
    Summary_Value_Value::Audio(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
    }
    Summary_Value_Value::Tensor(v) => {
      writer |> @lib.async_write_varint(66UL)
      writer |> @lib.async_write_message(v)
    }
    Summary_Value_Value::NotSet => ()
  }
}

///|
#deprecated("Use `==` instead")
pub extend Summary_Value with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Summary_Value with Eq::{not_equal}

///|
pub extend Summary_Value with Debug::{to_repr}

///|
pub extend Summary_Value with Default::{default}

///|
pub extend Summary_Value with @lib.Sized::{size_of}

///|
pub extend Summary_Value with @lib.Read::{read, read_with_limit}

///|
pub extend Summary_Value with @lib.Write::{write}

///|
pub extend Summary_Value with ToJson::{to_json}

///|
pub extend Summary_Value with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct Summary {
  mut value : Array[Summary_Value]
}

///|
pub impl @lib.Sized for Summary with fn size_of(self) {
  let mut size = 0U
  for s in self.value {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  size
}

///|
pub impl Default for Summary with fn default() -> Summary {
  Summary::{ value: [], }
}

///|
#alias(new, deprecated)
pub fn Summary::Summary(value : Array[Summary_Value]) -> Summary {
  Summary::{ value, }
}

///|
pub impl @lib.Read for Summary with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> Summary raise {
  let msg : Summary = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value.push((reader |> @lib.read_message() : Summary_Value))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for Summary with fn write(
  self : Summary,
  writer : &@lib.Writer,
) -> Unit raise {
  for item in self.value {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
}

///|
pub impl ToJson for Summary with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.value != Default::default() {
    json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for Summary with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Summary raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Summary"))
  }
  let message : Summary = Default::default()
  for key, value in obj {
    match (key, value) {
      ("value", Array(value)) =>
        message.value = value.map(v => @json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for Summary with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> Summary raise {
  let msg : Summary = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value.push((reader |> @lib.async_read_message() : Summary_Value))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for Summary with fn write(
  self : Summary,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  for item in self.value {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
}

///|
#deprecated("Use `==` instead")
pub extend Summary with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Summary with Eq::{not_equal}

///|
pub extend Summary with Debug::{to_repr}

///|
pub extend Summary with Default::{default}

///|
pub extend Summary with @lib.Sized::{size_of}

///|
pub extend Summary with @lib.Read::{read, read_with_limit}

///|
pub extend Summary with @lib.Write::{write}

///|
pub extend Summary with ToJson::{to_json}

///|
pub extend Summary with @json.FromJson::{from_json}
