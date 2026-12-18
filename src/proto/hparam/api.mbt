// Generated from tensorboardX/proto/api.proto by protoc-gen-mbt 0.3.0.
// Copyright 2019 The TensorFlow Authors. All Rights Reserved.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) enum DataType {
  DATA_TYPE_UNSET
  DATA_TYPE_STRING
  DATA_TYPE_BOOL
  DATA_TYPE_FLOAT64
  Unknown(@lib.Enum)
}

///|
pub fn DataType::to_enum(self : DataType) -> @lib.Enum {
  match self {
    DataType::DATA_TYPE_UNSET => 0
    DataType::DATA_TYPE_STRING => 1
    DataType::DATA_TYPE_BOOL => 2
    DataType::DATA_TYPE_FLOAT64 => 3
    DataType::Unknown(value) => value
  }
}

///|
pub fn DataType::from_enum(i : @lib.Enum) -> DataType {
  match i.0 {
    0 => DataType::DATA_TYPE_UNSET
    1 => DataType::DATA_TYPE_STRING
    2 => DataType::DATA_TYPE_BOOL
    3 => DataType::DATA_TYPE_FLOAT64
    _ => DataType::Unknown(i)
  }
}

///|
pub impl Default for DataType with fn default() -> DataType {
  DataType::DATA_TYPE_UNSET
}

///|
pub impl @lib.Sized for DataType with fn size_of(self : DataType) {
  @lib.Sized::size_of(self.to_enum())
}

///|
pub impl @json.FromJson for DataType with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> DataType raise {
  match json {
    String("DATA_TYPE_UNSET") => DataType::DATA_TYPE_UNSET
    String("DATA_TYPE_STRING") => DataType::DATA_TYPE_STRING
    String("DATA_TYPE_BOOL") => DataType::DATA_TYPE_BOOL
    String("DATA_TYPE_FLOAT64") => DataType::DATA_TYPE_FLOAT64
    Number(0, ..) => DataType::DATA_TYPE_UNSET
    Number(1, ..) => DataType::DATA_TYPE_STRING
    Number(2, ..) => DataType::DATA_TYPE_BOOL
    Number(3, ..) => DataType::DATA_TYPE_FLOAT64
    Number(value, ..) =>
      if value.trunc() == value {
        DataType::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError(
          (path, "Expected an integer number or string for enum"),
        )
      }
    _ =>
      raise @json.JsonDecodeError(
        (path, "Expected a number or string for enum"),
      )
  }
}

///|
pub impl ToJson for DataType with fn to_json(self : DataType) -> Json {
  match self {
    DataType::DATA_TYPE_UNSET => "DATA_TYPE_UNSET"
    DataType::DATA_TYPE_STRING => "DATA_TYPE_STRING"
    DataType::DATA_TYPE_BOOL => "DATA_TYPE_BOOL"
    DataType::DATA_TYPE_FLOAT64 => "DATA_TYPE_FLOAT64"
    DataType::Unknown(value) => Json(value.0)
  }
}

///|
#deprecated("Use `==` instead")
pub extend DataType with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend DataType with Eq::{not_equal}

///|
pub extend DataType with Debug::{to_repr}

///|
pub extend DataType with Default::{default}

///|
pub extend DataType with @lib.Sized::{size_of}

///|
pub extend DataType with ToJson::{to_json}

///|
pub extend DataType with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) enum DatasetType {
  DATASET_UNKNOWN
  DATASET_TRAINING
  DATASET_VALIDATION
  Unknown(@lib.Enum)
}

///|
pub fn DatasetType::to_enum(self : DatasetType) -> @lib.Enum {
  match self {
    DatasetType::DATASET_UNKNOWN => 0
    DatasetType::DATASET_TRAINING => 1
    DatasetType::DATASET_VALIDATION => 2
    DatasetType::Unknown(value) => value
  }
}

///|
pub fn DatasetType::from_enum(i : @lib.Enum) -> DatasetType {
  match i.0 {
    0 => DatasetType::DATASET_UNKNOWN
    1 => DatasetType::DATASET_TRAINING
    2 => DatasetType::DATASET_VALIDATION
    _ => DatasetType::Unknown(i)
  }
}

///|
pub impl Default for DatasetType with fn default() -> DatasetType {
  DatasetType::DATASET_UNKNOWN
}

///|
pub impl @lib.Sized for DatasetType with fn size_of(self : DatasetType) {
  @lib.Sized::size_of(self.to_enum())
}

///|
pub impl @json.FromJson for DatasetType with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> DatasetType raise {
  match json {
    String("DATASET_UNKNOWN") => DatasetType::DATASET_UNKNOWN
    String("DATASET_TRAINING") => DatasetType::DATASET_TRAINING
    String("DATASET_VALIDATION") => DatasetType::DATASET_VALIDATION
    Number(0, ..) => DatasetType::DATASET_UNKNOWN
    Number(1, ..) => DatasetType::DATASET_TRAINING
    Number(2, ..) => DatasetType::DATASET_VALIDATION
    Number(value, ..) =>
      if value.trunc() == value {
        DatasetType::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError(
          (path, "Expected an integer number or string for enum"),
        )
      }
    _ =>
      raise @json.JsonDecodeError(
        (path, "Expected a number or string for enum"),
      )
  }
}

///|
pub impl ToJson for DatasetType with fn to_json(self : DatasetType) -> Json {
  match self {
    DatasetType::DATASET_UNKNOWN => "DATASET_UNKNOWN"
    DatasetType::DATASET_TRAINING => "DATASET_TRAINING"
    DatasetType::DATASET_VALIDATION => "DATASET_VALIDATION"
    DatasetType::Unknown(value) => Json(value.0)
  }
}

///|
#deprecated("Use `==` instead")
pub extend DatasetType with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend DatasetType with Eq::{not_equal}

///|
pub extend DatasetType with Debug::{to_repr}

///|
pub extend DatasetType with Default::{default}

///|
pub extend DatasetType with @lib.Sized::{size_of}

///|
pub extend DatasetType with ToJson::{to_json}

///|
pub extend DatasetType with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) enum Status {
  STATUS_UNKNOWN
  STATUS_SUCCESS
  STATUS_FAILURE
  STATUS_RUNNING
  Unknown(@lib.Enum)
}

///|
pub fn Status::to_enum(self : Status) -> @lib.Enum {
  match self {
    Status::STATUS_UNKNOWN => 0
    Status::STATUS_SUCCESS => 1
    Status::STATUS_FAILURE => 2
    Status::STATUS_RUNNING => 3
    Status::Unknown(value) => value
  }
}

///|
pub fn Status::from_enum(i : @lib.Enum) -> Status {
  match i.0 {
    0 => Status::STATUS_UNKNOWN
    1 => Status::STATUS_SUCCESS
    2 => Status::STATUS_FAILURE
    3 => Status::STATUS_RUNNING
    _ => Status::Unknown(i)
  }
}

///|
pub impl Default for Status with fn default() -> Status {
  Status::STATUS_UNKNOWN
}

///|
pub impl @lib.Sized for Status with fn size_of(self : Status) {
  @lib.Sized::size_of(self.to_enum())
}

///|
pub impl @json.FromJson for Status with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Status raise {
  match json {
    String("STATUS_UNKNOWN") => Status::STATUS_UNKNOWN
    String("STATUS_SUCCESS") => Status::STATUS_SUCCESS
    String("STATUS_FAILURE") => Status::STATUS_FAILURE
    String("STATUS_RUNNING") => Status::STATUS_RUNNING
    Number(0, ..) => Status::STATUS_UNKNOWN
    Number(1, ..) => Status::STATUS_SUCCESS
    Number(2, ..) => Status::STATUS_FAILURE
    Number(3, ..) => Status::STATUS_RUNNING
    Number(value, ..) =>
      if value.trunc() == value {
        Status::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError(
          (path, "Expected an integer number or string for enum"),
        )
      }
    _ =>
      raise @json.JsonDecodeError(
        (path, "Expected a number or string for enum"),
      )
  }
}

///|
pub impl ToJson for Status with fn to_json(self : Status) -> Json {
  match self {
    Status::STATUS_UNKNOWN => "STATUS_UNKNOWN"
    Status::STATUS_SUCCESS => "STATUS_SUCCESS"
    Status::STATUS_FAILURE => "STATUS_FAILURE"
    Status::STATUS_RUNNING => "STATUS_RUNNING"
    Status::Unknown(value) => Json(value.0)
  }
}

///|
#deprecated("Use `==` instead")
pub extend Status with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Status with Eq::{not_equal}

///|
pub extend Status with Debug::{to_repr}

///|
pub extend Status with Default::{default}

///|
pub extend Status with @lib.Sized::{size_of}

///|
pub extend Status with ToJson::{to_json}

///|
pub extend Status with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) enum SortOrder {
  ORDER_UNSPECIFIED
  ORDER_ASC
  ORDER_DESC
  Unknown(@lib.Enum)
}

///|
pub fn SortOrder::to_enum(self : SortOrder) -> @lib.Enum {
  match self {
    SortOrder::ORDER_UNSPECIFIED => 0
    SortOrder::ORDER_ASC => 1
    SortOrder::ORDER_DESC => 2
    SortOrder::Unknown(value) => value
  }
}

///|
pub fn SortOrder::from_enum(i : @lib.Enum) -> SortOrder {
  match i.0 {
    0 => SortOrder::ORDER_UNSPECIFIED
    1 => SortOrder::ORDER_ASC
    2 => SortOrder::ORDER_DESC
    _ => SortOrder::Unknown(i)
  }
}

///|
pub impl Default for SortOrder with fn default() -> SortOrder {
  SortOrder::ORDER_UNSPECIFIED
}

///|
pub impl @lib.Sized for SortOrder with fn size_of(self : SortOrder) {
  @lib.Sized::size_of(self.to_enum())
}

///|
pub impl @json.FromJson for SortOrder with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> SortOrder raise {
  match json {
    String("ORDER_UNSPECIFIED") => SortOrder::ORDER_UNSPECIFIED
    String("ORDER_ASC") => SortOrder::ORDER_ASC
    String("ORDER_DESC") => SortOrder::ORDER_DESC
    Number(0, ..) => SortOrder::ORDER_UNSPECIFIED
    Number(1, ..) => SortOrder::ORDER_ASC
    Number(2, ..) => SortOrder::ORDER_DESC
    Number(value, ..) =>
      if value.trunc() == value {
        SortOrder::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError(
          (path, "Expected an integer number or string for enum"),
        )
      }
    _ =>
      raise @json.JsonDecodeError(
        (path, "Expected a number or string for enum"),
      )
  }
}

///|
pub impl ToJson for SortOrder with fn to_json(self : SortOrder) -> Json {
  match self {
    SortOrder::ORDER_UNSPECIFIED => "ORDER_UNSPECIFIED"
    SortOrder::ORDER_ASC => "ORDER_ASC"
    SortOrder::ORDER_DESC => "ORDER_DESC"
    SortOrder::Unknown(value) => Json(value.0)
  }
}

///|
#deprecated("Use `==` instead")
pub extend SortOrder with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend SortOrder with Eq::{not_equal}

///|
pub extend SortOrder with Debug::{to_repr}

///|
pub extend SortOrder with Default::{default}

///|
pub extend SortOrder with @lib.Sized::{size_of}

///|
pub extend SortOrder with ToJson::{to_json}

///|
pub extend SortOrder with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) enum AggregationType {
  AGGREGATION_UNSET
  AGGREGATION_AVG
  AGGREGATION_MEDIAN
  AGGREGATION_MIN
  AGGREGATION_MAX
  Unknown(@lib.Enum)
}

///|
pub fn AggregationType::to_enum(self : AggregationType) -> @lib.Enum {
  match self {
    AggregationType::AGGREGATION_UNSET => 0
    AggregationType::AGGREGATION_AVG => 1
    AggregationType::AGGREGATION_MEDIAN => 2
    AggregationType::AGGREGATION_MIN => 3
    AggregationType::AGGREGATION_MAX => 4
    AggregationType::Unknown(value) => value
  }
}

///|
pub fn AggregationType::from_enum(i : @lib.Enum) -> AggregationType {
  match i.0 {
    0 => AggregationType::AGGREGATION_UNSET
    1 => AggregationType::AGGREGATION_AVG
    2 => AggregationType::AGGREGATION_MEDIAN
    3 => AggregationType::AGGREGATION_MIN
    4 => AggregationType::AGGREGATION_MAX
    _ => AggregationType::Unknown(i)
  }
}

///|
pub impl Default for AggregationType with fn default() -> AggregationType {
  AggregationType::AGGREGATION_UNSET
}

///|
pub impl @lib.Sized for AggregationType with fn size_of(self : AggregationType) {
  @lib.Sized::size_of(self.to_enum())
}

///|
pub impl @json.FromJson for AggregationType with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> AggregationType raise {
  match json {
    String("AGGREGATION_UNSET") => AggregationType::AGGREGATION_UNSET
    String("AGGREGATION_AVG") => AggregationType::AGGREGATION_AVG
    String("AGGREGATION_MEDIAN") => AggregationType::AGGREGATION_MEDIAN
    String("AGGREGATION_MIN") => AggregationType::AGGREGATION_MIN
    String("AGGREGATION_MAX") => AggregationType::AGGREGATION_MAX
    Number(0, ..) => AggregationType::AGGREGATION_UNSET
    Number(1, ..) => AggregationType::AGGREGATION_AVG
    Number(2, ..) => AggregationType::AGGREGATION_MEDIAN
    Number(3, ..) => AggregationType::AGGREGATION_MIN
    Number(4, ..) => AggregationType::AGGREGATION_MAX
    Number(value, ..) =>
      if value.trunc() == value {
        AggregationType::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError(
          (path, "Expected an integer number or string for enum"),
        )
      }
    _ =>
      raise @json.JsonDecodeError(
        (path, "Expected a number or string for enum"),
      )
  }
}

///|
pub impl ToJson for AggregationType with fn to_json(self : AggregationType) -> Json {
  match self {
    AggregationType::AGGREGATION_UNSET => "AGGREGATION_UNSET"
    AggregationType::AGGREGATION_AVG => "AGGREGATION_AVG"
    AggregationType::AGGREGATION_MEDIAN => "AGGREGATION_MEDIAN"
    AggregationType::AGGREGATION_MIN => "AGGREGATION_MIN"
    AggregationType::AGGREGATION_MAX => "AGGREGATION_MAX"
    AggregationType::Unknown(value) => Json(value.0)
  }
}

///|
#deprecated("Use `==` instead")
pub extend AggregationType with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend AggregationType with Eq::{not_equal}

///|
pub extend AggregationType with Debug::{to_repr}

///|
pub extend AggregationType with Default::{default}

///|
pub extend AggregationType with @lib.Sized::{size_of}

///|
pub extend AggregationType with ToJson::{to_json}

///|
pub extend AggregationType with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct Experiment {
  mut name : String
  mut description : String
  mut user : String
  mut time_created_secs : Double
  mut hparam_infos : Array[HParamInfo]
  mut metric_infos : Array[MetricInfo]
}

///|
pub impl @lib.Sized for Experiment with fn size_of(self) {
  let mut size = 0U
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(6U, @lib.size_of(self.name))
  }
  if self.description != Default::default() {
    size += @lib.size_of_length_delimited_field(
      1U,
      @lib.size_of(self.description),
    )
  }
  if self.user != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.user))
  }
  if self.time_created_secs != Default::default() {
    size += @lib.size_of_field(3U, 8U)
  }
  for s in self.hparam_infos {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(s))
  }
  for s in self.metric_infos {
    size += @lib.size_of_length_delimited_field(5U, @lib.size_of(s))
  }
  size
}

///|
pub impl Default for Experiment with fn default() -> Experiment {
  Experiment::{
    name: Default::default(),
    description: Default::default(),
    user: Default::default(),
    time_created_secs: Default::default(),
    hparam_infos: [],
    metric_infos: [],
  }
}

///|
#alias(new, deprecated)
pub fn Experiment::Experiment(
  name : String,
  description : String,
  user : String,
  time_created_secs : Double,
  hparam_infos : Array[HParamInfo],
  metric_infos : Array[MetricInfo],
) -> Experiment {
  Experiment::{
    name,
    description,
    user,
    time_created_secs,
    hparam_infos,
    metric_infos,
  }
}

///|
pub impl @lib.Read for Experiment with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> Experiment raise {
  let msg : Experiment = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (6, _) => msg.name = reader |> @lib.read_string()
      (1, _) => msg.description = reader |> @lib.read_string()
      (2, _) => msg.user = reader |> @lib.read_string()
      (3, _) => msg.time_created_secs = reader |> @lib.read_double()
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.hparam_infos.push((reader |> @lib.read_message() : HParamInfo))
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.metric_infos.push((reader |> @lib.read_message() : MetricInfo))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for Experiment with fn write(
  self : Experiment,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.write_varint(50UL)
    writer |> @lib.write_string(self.name)
  }
  if self.description != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.description)
  }
  if self.user != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.user)
  }
  if self.time_created_secs != Default::default() {
    writer |> @lib.write_varint(25UL)
    writer |> @lib.write_double(self.time_created_secs)
  }
  for item in self.hparam_infos {
    writer |> @lib.write_varint(34UL)
    writer |> @lib.write_message(item)
  }
  for item in self.metric_infos {
    writer |> @lib.write_varint(42UL)
    writer |> @lib.write_message(item)
  }
}

///|
pub impl ToJson for Experiment with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.name != Default::default() {
    json["name"] = ToJson::to_json(self.name)
  }
  if self.description != Default::default() {
    json["description"] = ToJson::to_json(self.description)
  }
  if self.user != Default::default() {
    json["user"] = ToJson::to_json(self.user)
  }
  if self.time_created_secs != Default::default() {
    json["timeCreatedSecs"] = ToJson::to_json(self.time_created_secs)
  }
  if self.hparam_infos != Default::default() {
    json["hparamInfos"] = ToJson::to_json(self.hparam_infos)
  }
  if self.metric_infos != Default::default() {
    json["metricInfos"] = ToJson::to_json(self.metric_infos)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for Experiment with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Experiment raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Experiment"))
  }
  let message : Experiment = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = @json.from_json(value, path~)
      ("description", value) =>
        message.description = @json.from_json(value, path~)
      ("user", value) => message.user = @json.from_json(value, path~)
      ("timeCreatedSecs", value) =>
        message.time_created_secs = @json.from_json(value, path~)
      ("hparamInfos", Array(value)) =>
        message.hparam_infos = value.map(v => @json.from_json(v, path~))
      ("metricInfos", Array(value)) =>
        message.metric_infos = value.map(v => @json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for Experiment with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> Experiment raise {
  let msg : Experiment = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (6, _) => msg.name = reader |> @lib.async_read_string()
      (1, _) => msg.description = reader |> @lib.async_read_string()
      (2, _) => msg.user = reader |> @lib.async_read_string()
      (3, _) => msg.time_created_secs = reader |> @lib.async_read_double()
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.hparam_infos.push(
          (reader |> @lib.async_read_message() : HParamInfo),
        )
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.metric_infos.push(
          (reader |> @lib.async_read_message() : MetricInfo),
        )
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for Experiment with fn write(
  self : Experiment,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.async_write_varint(50UL)
    writer |> @lib.async_write_string(self.name)
  }
  if self.description != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.description)
  }
  if self.user != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.user)
  }
  if self.time_created_secs != Default::default() {
    writer |> @lib.async_write_varint(25UL)
    writer |> @lib.async_write_double(self.time_created_secs)
  }
  for item in self.hparam_infos {
    writer |> @lib.async_write_varint(34UL)
    writer |> @lib.async_write_message(item)
  }
  for item in self.metric_infos {
    writer |> @lib.async_write_varint(42UL)
    writer |> @lib.async_write_message(item)
  }
}

///|
#deprecated("Use `==` instead")
pub extend Experiment with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Experiment with Eq::{not_equal}

///|
pub extend Experiment with Debug::{to_repr}

///|
pub extend Experiment with Default::{default}

///|
pub extend Experiment with @lib.Sized::{size_of}

///|
pub extend Experiment with @lib.Read::{read, read_with_limit}

///|
pub extend Experiment with @lib.Write::{write}

///|
pub extend Experiment with ToJson::{to_json}

///|
pub extend Experiment with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct HParamInfo {
  mut name : String
  mut display_name : String
  mut description : String
  mut type_ : DataType
  mut domain : HParamInfo_Domain
}

///|
#derive(Eq, Debug)
pub(all) enum HParamInfo_Domain {
  DomainDiscrete(@protobuf.ListValue)
  DomainInterval(Interval)
  NotSet
}

///|
pub impl Default for HParamInfo_Domain with fn default() -> HParamInfo_Domain {
  NotSet
}

///|
pub impl @json.FromJson for HParamInfo_Domain with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> HParamInfo_Domain raise {
  try HParamInfo_Domain::DomainDiscrete(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try HParamInfo_Domain::DomainInterval(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  HParamInfo_Domain::NotSet
}

///|
pub impl ToJson for HParamInfo_Domain with fn to_json(self : HParamInfo_Domain) -> Json {
  match self {
    HParamInfo_Domain::DomainDiscrete(v) => ToJson::to_json(v)
    HParamInfo_Domain::DomainInterval(v) => ToJson::to_json(v)
    HParamInfo_Domain::NotSet => Json::null()
  }
}

///|
#deprecated("Use `==` instead")
pub extend HParamInfo_Domain with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend HParamInfo_Domain with Eq::{not_equal}

///|
pub extend HParamInfo_Domain with Debug::{to_repr}

///|
pub extend HParamInfo_Domain with Default::{default}

///|
pub extend HParamInfo_Domain with ToJson::{to_json}

///|
pub extend HParamInfo_Domain with @json.FromJson::{from_json}

///|
pub impl @lib.Sized for HParamInfo with fn size_of(self) {
  let mut size = 0U
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.name))
  }
  if self.display_name != Default::default() {
    size += @lib.size_of_length_delimited_field(
      2U,
      @lib.size_of(self.display_name),
    )
  }
  if self.description != Default::default() {
    size += @lib.size_of_length_delimited_field(
      3U,
      @lib.size_of(self.description),
    )
  }
  if self.type_ != Default::default() {
    size += @lib.size_of_field(4U, @lib.size_of(self.type_))
  }
  match self.domain {
    DomainDiscrete(v) =>
      size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v))
    DomainInterval(v) =>
      size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v))
    NotSet => ()
  }
  size
}

///|
pub impl Default for HParamInfo with fn default() -> HParamInfo {
  HParamInfo::{
    name: Default::default(),
    display_name: Default::default(),
    description: Default::default(),
    type_: Default::default(),
    domain: HParamInfo_Domain::NotSet,
  }
}

///|
#alias(new, deprecated)
pub fn HParamInfo::HParamInfo(
  name : String,
  display_name : String,
  description : String,
  type_ : DataType,
  domain~ : HParamInfo_Domain = HParamInfo_Domain::NotSet,
) -> HParamInfo {
  HParamInfo::{ name, display_name, description, type_, domain, }
}

///|
pub impl @lib.Read for HParamInfo with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> HParamInfo raise {
  let msg : HParamInfo = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.read_string()
      (2, _) => msg.display_name = reader |> @lib.read_string()
      (3, _) => msg.description = reader |> @lib.read_string()
      (4, _) => msg.type_ = reader |> @lib.read_enum() |> DataType::from_enum
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.domain = (reader |> @lib.read_message() : @protobuf.ListValue)
          |> HParamInfo_Domain::DomainDiscrete
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.domain = (reader |> @lib.read_message() : Interval)
          |> HParamInfo_Domain::DomainInterval
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for HParamInfo with fn write(
  self : HParamInfo,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.name)
  }
  if self.display_name != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.display_name)
  }
  if self.description != Default::default() {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_string(self.description)
  }
  if self.type_ != Default::default() {
    writer |> @lib.write_varint(32UL)
    writer |> @lib.write_enum(self.type_.to_enum())
  }
  match self.domain {
    HParamInfo_Domain::DomainDiscrete(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_message(v)
    }
    HParamInfo_Domain::DomainInterval(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
    }
    HParamInfo_Domain::NotSet => ()
  }
}

///|
pub impl ToJson for HParamInfo with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.name != Default::default() {
    json["name"] = ToJson::to_json(self.name)
  }
  if self.display_name != Default::default() {
    json["displayName"] = ToJson::to_json(self.display_name)
  }
  if self.description != Default::default() {
    json["description"] = ToJson::to_json(self.description)
  }
  if self.type_ != Default::default() {
    json["type"] = ToJson::to_json(self.type_)
  }
  match self.domain {
    NotSet => ()
    DomainDiscrete(v) => json["domainDiscrete"] = ToJson::to_json(v)
    DomainInterval(v) => json["domainInterval"] = ToJson::to_json(v)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for HParamInfo with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> HParamInfo raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for HParamInfo"))
  }
  let message : HParamInfo = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = @json.from_json(value, path~)
      ("displayName", value) =>
        message.display_name = @json.from_json(value, path~)
      ("description", value) =>
        message.description = @json.from_json(value, path~)
      ("type", value) => message.type_ = @json.from_json(value, path~)
      ("domainDiscrete", value) =>
        message.domain = @json.from_json(value, path~)
      ("domainInterval", value) =>
        message.domain = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for HParamInfo with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> HParamInfo raise {
  let msg : HParamInfo = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.async_read_string()
      (2, _) => msg.display_name = reader |> @lib.async_read_string()
      (3, _) => msg.description = reader |> @lib.async_read_string()
      (4, _) =>
        msg.type_ = reader |> @lib.async_read_enum() |> DataType::from_enum
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.domain = (reader |> @lib.async_read_message() : @protobuf.ListValue)
          |> HParamInfo_Domain::DomainDiscrete
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.domain = (reader |> @lib.async_read_message() : Interval)
          |> HParamInfo_Domain::DomainInterval
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for HParamInfo with fn write(
  self : HParamInfo,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.name)
  }
  if self.display_name != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.display_name)
  }
  if self.description != Default::default() {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_string(self.description)
  }
  if self.type_ != Default::default() {
    writer |> @lib.async_write_varint(32UL)
    writer |> @lib.async_write_enum(self.type_.to_enum())
  }
  match self.domain {
    HParamInfo_Domain::DomainDiscrete(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_message(v)
    }
    HParamInfo_Domain::DomainInterval(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
    }
    HParamInfo_Domain::NotSet => ()
  }
}

///|
#deprecated("Use `==` instead")
pub extend HParamInfo with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend HParamInfo with Eq::{not_equal}

///|
pub extend HParamInfo with Debug::{to_repr}

///|
pub extend HParamInfo with Default::{default}

///|
pub extend HParamInfo with @lib.Sized::{size_of}

///|
pub extend HParamInfo with @lib.Read::{read, read_with_limit}

///|
pub extend HParamInfo with @lib.Write::{write}

///|
pub extend HParamInfo with ToJson::{to_json}

///|
pub extend HParamInfo with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct Interval {
  mut min_value : Double
  mut max_value : Double
}

///|
pub impl @lib.Sized for Interval with fn size_of(self) {
  let mut size = 0U
  if self.min_value != Default::default() {
    size += @lib.size_of_field(1U, 8U)
  }
  if self.max_value != Default::default() {
    size += @lib.size_of_field(2U, 8U)
  }
  size
}

///|
pub impl Default for Interval with fn default() -> Interval {
  Interval::{ min_value: Default::default(), max_value: Default::default(), }
}

///|
#alias(new, deprecated)
pub fn Interval::Interval(min_value : Double, max_value : Double) -> Interval {
  Interval::{ min_value, max_value, }
}

///|
pub impl @lib.Read for Interval with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> Interval raise {
  let msg : Interval = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.min_value = reader |> @lib.read_double()
      (2, _) => msg.max_value = reader |> @lib.read_double()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for Interval with fn write(
  self : Interval,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.min_value != Default::default() {
    writer |> @lib.write_varint(9UL)
    writer |> @lib.write_double(self.min_value)
  }
  if self.max_value != Default::default() {
    writer |> @lib.write_varint(17UL)
    writer |> @lib.write_double(self.max_value)
  }
}

///|
pub impl ToJson for Interval with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.min_value != Default::default() {
    json["minValue"] = ToJson::to_json(self.min_value)
  }
  if self.max_value != Default::default() {
    json["maxValue"] = ToJson::to_json(self.max_value)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for Interval with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Interval raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Interval"))
  }
  let message : Interval = Default::default()
  for key, value in obj {
    match (key, value) {
      ("minValue", value) => message.min_value = @json.from_json(value, path~)
      ("maxValue", value) => message.max_value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for Interval with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> Interval raise {
  let msg : Interval = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.min_value = reader |> @lib.async_read_double()
      (2, _) => msg.max_value = reader |> @lib.async_read_double()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for Interval with fn write(
  self : Interval,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.min_value != Default::default() {
    writer |> @lib.async_write_varint(9UL)
    writer |> @lib.async_write_double(self.min_value)
  }
  if self.max_value != Default::default() {
    writer |> @lib.async_write_varint(17UL)
    writer |> @lib.async_write_double(self.max_value)
  }
}

///|
#deprecated("Use `==` instead")
pub extend Interval with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Interval with Eq::{not_equal}

///|
pub extend Interval with Debug::{to_repr}

///|
pub extend Interval with Default::{default}

///|
pub extend Interval with @lib.Sized::{size_of}

///|
pub extend Interval with @lib.Read::{read, read_with_limit}

///|
pub extend Interval with @lib.Write::{write}

///|
pub extend Interval with ToJson::{to_json}

///|
pub extend Interval with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct MetricName {
  mut group : String
  mut tag : String
}

///|
pub impl @lib.Sized for MetricName with fn size_of(self) {
  let mut size = 0U
  if self.group != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.group))
  }
  if self.tag != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.tag))
  }
  size
}

///|
pub impl Default for MetricName with fn default() -> MetricName {
  MetricName::{ group: Default::default(), tag: Default::default(), }
}

///|
#alias(new, deprecated)
pub fn MetricName::MetricName(group : String, tag : String) -> MetricName {
  MetricName::{ group, tag, }
}

///|
pub impl @lib.Read for MetricName with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> MetricName raise {
  let msg : MetricName = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.group = reader |> @lib.read_string()
      (2, _) => msg.tag = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for MetricName with fn write(
  self : MetricName,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.group != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.group)
  }
  if self.tag != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.tag)
  }
}

///|
pub impl ToJson for MetricName with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.group != Default::default() {
    json["group"] = ToJson::to_json(self.group)
  }
  if self.tag != Default::default() {
    json["tag"] = ToJson::to_json(self.tag)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for MetricName with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> MetricName raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for MetricName"))
  }
  let message : MetricName = Default::default()
  for key, value in obj {
    match (key, value) {
      ("group", value) => message.group = @json.from_json(value, path~)
      ("tag", value) => message.tag = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for MetricName with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> MetricName raise {
  let msg : MetricName = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.group = reader |> @lib.async_read_string()
      (2, _) => msg.tag = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for MetricName with fn write(
  self : MetricName,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.group != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.group)
  }
  if self.tag != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.tag)
  }
}

///|
#deprecated("Use `==` instead")
pub extend MetricName with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend MetricName with Eq::{not_equal}

///|
pub extend MetricName with Debug::{to_repr}

///|
pub extend MetricName with Default::{default}

///|
pub extend MetricName with @lib.Sized::{size_of}

///|
pub extend MetricName with @lib.Read::{read, read_with_limit}

///|
pub extend MetricName with @lib.Write::{write}

///|
pub extend MetricName with ToJson::{to_json}

///|
pub extend MetricName with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct MetricInfo {
  mut name : MetricName?
  mut display_name : String
  mut description : String
  mut dataset_type : DatasetType
}

///|
pub impl @lib.Sized for MetricInfo with fn size_of(self) {
  let mut size = 0U
  if self.name is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.display_name != Default::default() {
    size += @lib.size_of_length_delimited_field(
      3U,
      @lib.size_of(self.display_name),
    )
  }
  if self.description != Default::default() {
    size += @lib.size_of_length_delimited_field(
      4U,
      @lib.size_of(self.description),
    )
  }
  if self.dataset_type != Default::default() {
    size += @lib.size_of_field(5U, @lib.size_of(self.dataset_type))
  }
  size
}

///|
pub impl Default for MetricInfo with fn default() -> MetricInfo {
  MetricInfo::{
    name: None,
    display_name: Default::default(),
    description: Default::default(),
    dataset_type: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn MetricInfo::MetricInfo(
  name? : MetricName,
  display_name : String,
  description : String,
  dataset_type : DatasetType,
) -> MetricInfo {
  MetricInfo::{ name, display_name, description, dataset_type, }
}

///|
pub impl @lib.Read for MetricInfo with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> MetricInfo raise {
  let msg : MetricInfo = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.name = (reader |> @lib.read_message() : MetricName) |> Some
      (3, _) => msg.display_name = reader |> @lib.read_string()
      (4, _) => msg.description = reader |> @lib.read_string()
      (5, _) =>
        msg.dataset_type = reader |> @lib.read_enum() |> DatasetType::from_enum
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for MetricInfo with fn write(
  self : MetricInfo,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.name is Some(v) {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(v)
  }
  if self.display_name != Default::default() {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_string(self.display_name)
  }
  if self.description != Default::default() {
    writer |> @lib.write_varint(34UL)
    writer |> @lib.write_string(self.description)
  }
  if self.dataset_type != Default::default() {
    writer |> @lib.write_varint(40UL)
    writer |> @lib.write_enum(self.dataset_type.to_enum())
  }
}

///|
pub impl ToJson for MetricInfo with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  match self.name {
    Some(v) => json["name"] = ToJson::to_json(v)
    _ => ()
  }
  if self.display_name != Default::default() {
    json["displayName"] = ToJson::to_json(self.display_name)
  }
  if self.description != Default::default() {
    json["description"] = ToJson::to_json(self.description)
  }
  if self.dataset_type != Default::default() {
    json["datasetType"] = ToJson::to_json(self.dataset_type)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for MetricInfo with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> MetricInfo raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for MetricInfo"))
  }
  let message : MetricInfo = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = Some(@json.from_json(value, path~))
      ("displayName", value) =>
        message.display_name = @json.from_json(value, path~)
      ("description", value) =>
        message.description = @json.from_json(value, path~)
      ("datasetType", value) =>
        message.dataset_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for MetricInfo with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> MetricInfo raise {
  let msg : MetricInfo = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.name = (reader |> @lib.async_read_message() : MetricName) |> Some
      (3, _) => msg.display_name = reader |> @lib.async_read_string()
      (4, _) => msg.description = reader |> @lib.async_read_string()
      (5, _) =>
        msg.dataset_type = reader
          |> @lib.async_read_enum()
          |> DatasetType::from_enum
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for MetricInfo with fn write(
  self : MetricInfo,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.name is Some(v) {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(v)
  }
  if self.display_name != Default::default() {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_string(self.display_name)
  }
  if self.description != Default::default() {
    writer |> @lib.async_write_varint(34UL)
    writer |> @lib.async_write_string(self.description)
  }
  if self.dataset_type != Default::default() {
    writer |> @lib.async_write_varint(40UL)
    writer |> @lib.async_write_enum(self.dataset_type.to_enum())
  }
}

///|
#deprecated("Use `==` instead")
pub extend MetricInfo with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend MetricInfo with Eq::{not_equal}

///|
pub extend MetricInfo with Debug::{to_repr}

///|
pub extend MetricInfo with Default::{default}

///|
pub extend MetricInfo with @lib.Sized::{size_of}

///|
pub extend MetricInfo with @lib.Read::{read, read_with_limit}

///|
pub extend MetricInfo with @lib.Write::{write}

///|
pub extend MetricInfo with ToJson::{to_json}

///|
pub extend MetricInfo with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct SessionGroup_HparamsEntry {
  mut key : String
  mut value : @protobuf.Value
}

///|
pub impl @lib.Sized for SessionGroup_HparamsEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  size
}

///|
pub impl Default for SessionGroup_HparamsEntry with fn default() -> SessionGroup_HparamsEntry {
  SessionGroup_HparamsEntry::{
    key: Default::default(),
    value: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn SessionGroup_HparamsEntry::SessionGroup_HparamsEntry(
  key : String,
  value : @protobuf.Value,
) -> SessionGroup_HparamsEntry {
  SessionGroup_HparamsEntry::{ key, value, }
}

///|
pub impl @lib.Read for SessionGroup_HparamsEntry with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> SessionGroup_HparamsEntry raise {
  let msg : SessionGroup_HparamsEntry = Default::default()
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
pub impl @lib.Write for SessionGroup_HparamsEntry with fn write(
  self : SessionGroup_HparamsEntry,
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
pub impl ToJson for SessionGroup_HparamsEntry with fn to_json(self) {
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
pub impl @json.FromJson for SessionGroup_HparamsEntry with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> SessionGroup_HparamsEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for SessionGroup_HparamsEntry"),
    )
  }
  let message : SessionGroup_HparamsEntry = Default::default()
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
pub impl @lib.AsyncRead for SessionGroup_HparamsEntry with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> SessionGroup_HparamsEntry raise {
  let msg : SessionGroup_HparamsEntry = Default::default()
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
pub impl @lib.AsyncWrite for SessionGroup_HparamsEntry with fn write(
  self : SessionGroup_HparamsEntry,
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
pub extend SessionGroup_HparamsEntry with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend SessionGroup_HparamsEntry with Eq::{not_equal}

///|
pub extend SessionGroup_HparamsEntry with Debug::{to_repr}

///|
pub extend SessionGroup_HparamsEntry with Default::{default}

///|
pub extend SessionGroup_HparamsEntry with @lib.Sized::{size_of}

///|
pub extend SessionGroup_HparamsEntry with @lib.Read::{read, read_with_limit}

///|
pub extend SessionGroup_HparamsEntry with @lib.Write::{write}

///|
pub extend SessionGroup_HparamsEntry with ToJson::{to_json}

///|
pub extend SessionGroup_HparamsEntry with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct SessionGroup {
  mut name : String
  mut hparams : Map[String, @protobuf.Value]
  mut metric_values : Array[MetricValue]
  mut sessions : Array[Session]
  mut monitor_url : String
}

///|
pub impl @lib.Sized for SessionGroup with fn size_of(self) {
  let mut size = 0U
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.name))
  }
  for k, v in self.hparams {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(2U, key_size + value_size)
  }
  for s in self.metric_values {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(s))
  }
  for s in self.sessions {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(s))
  }
  if self.monitor_url != Default::default() {
    size += @lib.size_of_length_delimited_field(
      5U,
      @lib.size_of(self.monitor_url),
    )
  }
  size
}

///|
pub impl Default for SessionGroup with fn default() -> SessionGroup {
  SessionGroup::{
    name: Default::default(),
    hparams: {},
    metric_values: [],
    sessions: [],
    monitor_url: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn SessionGroup::SessionGroup(
  name : String,
  hparams : Map[String, @protobuf.Value],
  metric_values : Array[MetricValue],
  sessions : Array[Session],
  monitor_url : String,
) -> SessionGroup {
  SessionGroup::{ name, hparams, metric_values, sessions, monitor_url, }
}

///|
pub impl @lib.Read for SessionGroup with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> SessionGroup raise {
  let msg : SessionGroup = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let { key, value, } = (
          reader |> @lib.read_message() : SessionGroup_HparamsEntry)
        msg.hparams[key] = value
      }
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.metric_values.push((reader |> @lib.read_message() : MetricValue))
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.sessions.push((reader |> @lib.read_message() : Session))
      (5, _) => msg.monitor_url = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for SessionGroup with fn write(
  self : SessionGroup,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.name)
  }
  let keys = self.hparams.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.hparams.get(k).unwrap()
    writer |> @lib.write_varint(18UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(v)
  }
  for item in self.metric_values {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_message(item)
  }
  for item in self.sessions {
    writer |> @lib.write_varint(34UL)
    writer |> @lib.write_message(item)
  }
  if self.monitor_url != Default::default() {
    writer |> @lib.write_varint(42UL)
    writer |> @lib.write_string(self.monitor_url)
  }
}

///|
pub impl ToJson for SessionGroup with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.name != Default::default() {
    json["name"] = ToJson::to_json(self.name)
  }
  if self.hparams != Default::default() {
    json["hparams"] = ToJson::to_json(self.hparams)
  }
  if self.metric_values != Default::default() {
    json["metricValues"] = ToJson::to_json(self.metric_values)
  }
  if self.sessions != Default::default() {
    json["sessions"] = ToJson::to_json(self.sessions)
  }
  if self.monitor_url != Default::default() {
    json["monitorUrl"] = ToJson::to_json(self.monitor_url)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for SessionGroup with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> SessionGroup raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for SessionGroup"))
  }
  let message : SessionGroup = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = @json.from_json(value, path~)
      ("hparams", _) => message.hparams = @json.from_json(value, path~)
      ("metricValues", Array(value)) =>
        message.metric_values = value.map(v => @json.from_json(v, path~))
      ("sessions", Array(value)) =>
        message.sessions = value.map(v => @json.from_json(v, path~))
      ("monitorUrl", value) =>
        message.monitor_url = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for SessionGroup with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> SessionGroup raise {
  let msg : SessionGroup = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let { key, value, } = (
          reader |> @lib.async_read_message() : SessionGroup_HparamsEntry)
        msg.hparams[key] = value
      }
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.metric_values.push(
          (reader |> @lib.async_read_message() : MetricValue),
        )
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.sessions.push((reader |> @lib.async_read_message() : Session))
      (5, _) => msg.monitor_url = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for SessionGroup with fn write(
  self : SessionGroup,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.name)
  }
  let keys = self.hparams.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.hparams.get(k).unwrap()
    writer |> @lib.async_write_varint(18UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(v)
  }
  for item in self.metric_values {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_message(item)
  }
  for item in self.sessions {
    writer |> @lib.async_write_varint(34UL)
    writer |> @lib.async_write_message(item)
  }
  if self.monitor_url != Default::default() {
    writer |> @lib.async_write_varint(42UL)
    writer |> @lib.async_write_string(self.monitor_url)
  }
}

///|
#deprecated("Use `==` instead")
pub extend SessionGroup with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend SessionGroup with Eq::{not_equal}

///|
pub extend SessionGroup with Debug::{to_repr}

///|
pub extend SessionGroup with Default::{default}

///|
pub extend SessionGroup with @lib.Sized::{size_of}

///|
pub extend SessionGroup with @lib.Read::{read, read_with_limit}

///|
pub extend SessionGroup with @lib.Write::{write}

///|
pub extend SessionGroup with ToJson::{to_json}

///|
pub extend SessionGroup with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct MetricValue {
  mut name : MetricName?
  mut value : Double
  mut training_step : Int32
  mut wall_time_secs : Double
}

///|
pub impl @lib.Sized for MetricValue with fn size_of(self) {
  let mut size = 0U
  if self.name is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.value != Default::default() {
    size += @lib.size_of_field(2U, 8U)
  }
  if self.training_step != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.training_step))
  }
  if self.wall_time_secs != Default::default() {
    size += @lib.size_of_field(4U, 8U)
  }
  size
}

///|
pub impl Default for MetricValue with fn default() -> MetricValue {
  MetricValue::{
    name: None,
    value: Default::default(),
    training_step: Default::default(),
    wall_time_secs: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn MetricValue::MetricValue(
  name? : MetricName,
  value : Double,
  training_step : Int32,
  wall_time_secs : Double,
) -> MetricValue {
  MetricValue::{ name, value, training_step, wall_time_secs, }
}

///|
pub impl @lib.Read for MetricValue with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> MetricValue raise {
  let msg : MetricValue = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.name = (reader |> @lib.read_message() : MetricName) |> Some
      (2, _) => msg.value = reader |> @lib.read_double()
      (3, _) => msg.training_step = reader |> @lib.read_int32()
      (4, _) => msg.wall_time_secs = reader |> @lib.read_double()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for MetricValue with fn write(
  self : MetricValue,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.name is Some(v) {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(v)
  }
  if self.value != Default::default() {
    writer |> @lib.write_varint(17UL)
    writer |> @lib.write_double(self.value)
  }
  if self.training_step != Default::default() {
    writer |> @lib.write_varint(24UL)
    writer |> @lib.write_int32(self.training_step)
  }
  if self.wall_time_secs != Default::default() {
    writer |> @lib.write_varint(33UL)
    writer |> @lib.write_double(self.wall_time_secs)
  }
}

///|
pub impl ToJson for MetricValue with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  match self.name {
    Some(v) => json["name"] = ToJson::to_json(v)
    _ => ()
  }
  if self.value != Default::default() {
    json["value"] = ToJson::to_json(self.value)
  }
  if self.training_step != Default::default() {
    json["trainingStep"] = ToJson::to_json(self.training_step)
  }
  if self.wall_time_secs != Default::default() {
    json["wallTimeSecs"] = ToJson::to_json(self.wall_time_secs)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for MetricValue with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> MetricValue raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for MetricValue"))
  }
  let message : MetricValue = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = Some(@json.from_json(value, path~))
      ("value", value) => message.value = @json.from_json(value, path~)
      ("trainingStep", value) =>
        message.training_step = @json.from_json(value, path~)
      ("wallTimeSecs", value) =>
        message.wall_time_secs = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for MetricValue with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> MetricValue raise {
  let msg : MetricValue = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.name = (reader |> @lib.async_read_message() : MetricName) |> Some
      (2, _) => msg.value = reader |> @lib.async_read_double()
      (3, _) => msg.training_step = reader |> @lib.async_read_int32()
      (4, _) => msg.wall_time_secs = reader |> @lib.async_read_double()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for MetricValue with fn write(
  self : MetricValue,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.name is Some(v) {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(v)
  }
  if self.value != Default::default() {
    writer |> @lib.async_write_varint(17UL)
    writer |> @lib.async_write_double(self.value)
  }
  if self.training_step != Default::default() {
    writer |> @lib.async_write_varint(24UL)
    writer |> @lib.async_write_int32(self.training_step)
  }
  if self.wall_time_secs != Default::default() {
    writer |> @lib.async_write_varint(33UL)
    writer |> @lib.async_write_double(self.wall_time_secs)
  }
}

///|
#deprecated("Use `==` instead")
pub extend MetricValue with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend MetricValue with Eq::{not_equal}

///|
pub extend MetricValue with Debug::{to_repr}

///|
pub extend MetricValue with Default::{default}

///|
pub extend MetricValue with @lib.Sized::{size_of}

///|
pub extend MetricValue with @lib.Read::{read, read_with_limit}

///|
pub extend MetricValue with @lib.Write::{write}

///|
pub extend MetricValue with ToJson::{to_json}

///|
pub extend MetricValue with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct Session {
  mut name : String
  mut start_time_secs : Double
  mut end_time_secs : Double
  mut status : Status
  mut model_uri : String
  mut metric_values : Array[MetricValue]
  mut monitor_url : String
}

///|
pub impl @lib.Sized for Session with fn size_of(self) {
  let mut size = 0U
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.name))
  }
  if self.start_time_secs != Default::default() {
    size += @lib.size_of_field(2U, 8U)
  }
  if self.end_time_secs != Default::default() {
    size += @lib.size_of_field(3U, 8U)
  }
  if self.status != Default::default() {
    size += @lib.size_of_field(4U, @lib.size_of(self.status))
  }
  if self.model_uri != Default::default() {
    size += @lib.size_of_length_delimited_field(
      5U,
      @lib.size_of(self.model_uri),
    )
  }
  for s in self.metric_values {
    size += @lib.size_of_length_delimited_field(6U, @lib.size_of(s))
  }
  if self.monitor_url != Default::default() {
    size += @lib.size_of_length_delimited_field(
      7U,
      @lib.size_of(self.monitor_url),
    )
  }
  size
}

///|
pub impl Default for Session with fn default() -> Session {
  Session::{
    name: Default::default(),
    start_time_secs: Default::default(),
    end_time_secs: Default::default(),
    status: Default::default(),
    model_uri: Default::default(),
    metric_values: [],
    monitor_url: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn Session::Session(
  name : String,
  start_time_secs : Double,
  end_time_secs : Double,
  status : Status,
  model_uri : String,
  metric_values : Array[MetricValue],
  monitor_url : String,
) -> Session {
  Session::{
    name,
    start_time_secs,
    end_time_secs,
    status,
    model_uri,
    metric_values,
    monitor_url,
  }
}

///|
pub impl @lib.Read for Session with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> Session raise {
  let msg : Session = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.read_string()
      (2, _) => msg.start_time_secs = reader |> @lib.read_double()
      (3, _) => msg.end_time_secs = reader |> @lib.read_double()
      (4, _) => msg.status = reader |> @lib.read_enum() |> Status::from_enum
      (5, _) => msg.model_uri = reader |> @lib.read_string()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.metric_values.push((reader |> @lib.read_message() : MetricValue))
      (7, _) => msg.monitor_url = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for Session with fn write(
  self : Session,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.name)
  }
  if self.start_time_secs != Default::default() {
    writer |> @lib.write_varint(17UL)
    writer |> @lib.write_double(self.start_time_secs)
  }
  if self.end_time_secs != Default::default() {
    writer |> @lib.write_varint(25UL)
    writer |> @lib.write_double(self.end_time_secs)
  }
  if self.status != Default::default() {
    writer |> @lib.write_varint(32UL)
    writer |> @lib.write_enum(self.status.to_enum())
  }
  if self.model_uri != Default::default() {
    writer |> @lib.write_varint(42UL)
    writer |> @lib.write_string(self.model_uri)
  }
  for item in self.metric_values {
    writer |> @lib.write_varint(50UL)
    writer |> @lib.write_message(item)
  }
  if self.monitor_url != Default::default() {
    writer |> @lib.write_varint(58UL)
    writer |> @lib.write_string(self.monitor_url)
  }
}

///|
pub impl ToJson for Session with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.name != Default::default() {
    json["name"] = ToJson::to_json(self.name)
  }
  if self.start_time_secs != Default::default() {
    json["startTimeSecs"] = ToJson::to_json(self.start_time_secs)
  }
  if self.end_time_secs != Default::default() {
    json["endTimeSecs"] = ToJson::to_json(self.end_time_secs)
  }
  if self.status != Default::default() {
    json["status"] = ToJson::to_json(self.status)
  }
  if self.model_uri != Default::default() {
    json["modelUri"] = ToJson::to_json(self.model_uri)
  }
  if self.metric_values != Default::default() {
    json["metricValues"] = ToJson::to_json(self.metric_values)
  }
  if self.monitor_url != Default::default() {
    json["monitorUrl"] = ToJson::to_json(self.monitor_url)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for Session with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Session raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Session"))
  }
  let message : Session = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = @json.from_json(value, path~)
      ("startTimeSecs", value) =>
        message.start_time_secs = @json.from_json(value, path~)
      ("endTimeSecs", value) =>
        message.end_time_secs = @json.from_json(value, path~)
      ("status", value) => message.status = @json.from_json(value, path~)
      ("modelUri", value) => message.model_uri = @json.from_json(value, path~)
      ("metricValues", Array(value)) =>
        message.metric_values = value.map(v => @json.from_json(v, path~))
      ("monitorUrl", value) =>
        message.monitor_url = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for Session with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> Session raise {
  let msg : Session = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.async_read_string()
      (2, _) => msg.start_time_secs = reader |> @lib.async_read_double()
      (3, _) => msg.end_time_secs = reader |> @lib.async_read_double()
      (4, _) =>
        msg.status = reader |> @lib.async_read_enum() |> Status::from_enum
      (5, _) => msg.model_uri = reader |> @lib.async_read_string()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.metric_values.push(
          (reader |> @lib.async_read_message() : MetricValue),
        )
      (7, _) => msg.monitor_url = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for Session with fn write(
  self : Session,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.name)
  }
  if self.start_time_secs != Default::default() {
    writer |> @lib.async_write_varint(17UL)
    writer |> @lib.async_write_double(self.start_time_secs)
  }
  if self.end_time_secs != Default::default() {
    writer |> @lib.async_write_varint(25UL)
    writer |> @lib.async_write_double(self.end_time_secs)
  }
  if self.status != Default::default() {
    writer |> @lib.async_write_varint(32UL)
    writer |> @lib.async_write_enum(self.status.to_enum())
  }
  if self.model_uri != Default::default() {
    writer |> @lib.async_write_varint(42UL)
    writer |> @lib.async_write_string(self.model_uri)
  }
  for item in self.metric_values {
    writer |> @lib.async_write_varint(50UL)
    writer |> @lib.async_write_message(item)
  }
  if self.monitor_url != Default::default() {
    writer |> @lib.async_write_varint(58UL)
    writer |> @lib.async_write_string(self.monitor_url)
  }
}

///|
#deprecated("Use `==` instead")
pub extend Session with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Session with Eq::{not_equal}

///|
pub extend Session with Debug::{to_repr}

///|
pub extend Session with Default::{default}

///|
pub extend Session with @lib.Sized::{size_of}

///|
pub extend Session with @lib.Read::{read, read_with_limit}

///|
pub extend Session with @lib.Write::{write}

///|
pub extend Session with ToJson::{to_json}

///|
pub extend Session with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct GetExperimentRequest {
  mut experiment_name : String
}

///|
pub impl @lib.Sized for GetExperimentRequest with fn size_of(self) {
  let mut size = 0U
  if self.experiment_name != Default::default() {
    size += @lib.size_of_length_delimited_field(
      1U,
      @lib.size_of(self.experiment_name),
    )
  }
  size
}

///|
pub impl Default for GetExperimentRequest with fn default() -> GetExperimentRequest {
  GetExperimentRequest::{ experiment_name: Default::default(), }
}

///|
#alias(new, deprecated)
pub fn GetExperimentRequest::GetExperimentRequest(
  experiment_name : String,
) -> GetExperimentRequest {
  GetExperimentRequest::{ experiment_name, }
}

///|
pub impl @lib.Read for GetExperimentRequest with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> GetExperimentRequest raise {
  let msg : GetExperimentRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.experiment_name = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for GetExperimentRequest with fn write(
  self : GetExperimentRequest,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.experiment_name != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.experiment_name)
  }
}

///|
pub impl ToJson for GetExperimentRequest with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.experiment_name != Default::default() {
    json["experimentName"] = ToJson::to_json(self.experiment_name)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for GetExperimentRequest with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> GetExperimentRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for GetExperimentRequest"),
    )
  }
  let message : GetExperimentRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("experimentName", value) =>
        message.experiment_name = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for GetExperimentRequest with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> GetExperimentRequest raise {
  let msg : GetExperimentRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.experiment_name = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for GetExperimentRequest with fn write(
  self : GetExperimentRequest,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.experiment_name != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.experiment_name)
  }
}

///|
#deprecated("Use `==` instead")
pub extend GetExperimentRequest with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend GetExperimentRequest with Eq::{not_equal}

///|
pub extend GetExperimentRequest with Debug::{to_repr}

///|
pub extend GetExperimentRequest with Default::{default}

///|
pub extend GetExperimentRequest with @lib.Sized::{size_of}

///|
pub extend GetExperimentRequest with @lib.Read::{read, read_with_limit}

///|
pub extend GetExperimentRequest with @lib.Write::{write}

///|
pub extend GetExperimentRequest with ToJson::{to_json}

///|
pub extend GetExperimentRequest with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct ListSessionGroupsRequest {
  mut experiment_name : String
  mut allowed_statuses : Array[Status]
  mut col_params : Array[ColParams]
  mut aggregation_type : AggregationType
  mut aggregation_metric : MetricName?
  mut start_index : Int32
  mut slice_size : Int32
}

///|
pub impl @lib.Sized for ListSessionGroupsRequest with fn size_of(self) {
  let mut size = 0U
  if self.experiment_name != Default::default() {
    size += @lib.size_of_length_delimited_field(
      6U,
      @lib.size_of(self.experiment_name),
    )
  }
  if !self.allowed_statuses.is_empty() {
    size += @lib.size_of_length_delimited_field(
      7U,
      self.allowed_statuses.iter().map(@lib.size_of).fold(init=0U, UInt32::add),
    )
  }
  for s in self.col_params {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  if self.aggregation_type != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.aggregation_type))
  }
  if self.aggregation_metric is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  if self.start_index != Default::default() {
    size += @lib.size_of_field(4U, @lib.size_of(self.start_index))
  }
  if self.slice_size != Default::default() {
    size += @lib.size_of_field(5U, @lib.size_of(self.slice_size))
  }
  size
}

///|
pub impl Default for ListSessionGroupsRequest with fn default() -> ListSessionGroupsRequest {
  ListSessionGroupsRequest::{
    experiment_name: Default::default(),
    allowed_statuses: [],
    col_params: [],
    aggregation_type: Default::default(),
    aggregation_metric: None,
    start_index: Default::default(),
    slice_size: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn ListSessionGroupsRequest::ListSessionGroupsRequest(
  experiment_name : String,
  allowed_statuses : Array[Status],
  col_params : Array[ColParams],
  aggregation_type : AggregationType,
  aggregation_metric? : MetricName,
  start_index : Int32,
  slice_size : Int32,
) -> ListSessionGroupsRequest {
  ListSessionGroupsRequest::{
    experiment_name,
    allowed_statuses,
    col_params,
    aggregation_type,
    aggregation_metric,
    start_index,
    slice_size,
  }
}

///|
pub impl @lib.Read for ListSessionGroupsRequest with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> ListSessionGroupsRequest raise {
  let msg : ListSessionGroupsRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (6, _) => msg.experiment_name = reader |> @lib.read_string()
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let packed = reader |> @lib.read_packed(@lib.read_enum, None)
        for item in packed {
          msg.allowed_statuses.push(Status::from_enum(item))
        }
      }
      (7, @lib.WIRE_TYPE_VARINT) =>
        msg.allowed_statuses.push(
          reader |> @lib.read_enum() |> Status::from_enum,
        )
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.col_params.push((reader |> @lib.read_message() : ColParams))
      (2, _) =>
        msg.aggregation_type = reader
          |> @lib.read_enum()
          |> AggregationType::from_enum
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.aggregation_metric = (reader |> @lib.read_message() : MetricName)
          |> Some
      (4, _) => msg.start_index = reader |> @lib.read_int32()
      (5, _) => msg.slice_size = reader |> @lib.read_int32()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for ListSessionGroupsRequest with fn write(
  self : ListSessionGroupsRequest,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.experiment_name != Default::default() {
    writer |> @lib.write_varint(50UL)
    writer |> @lib.write_string(self.experiment_name)
  }
  if !self.allowed_statuses.is_empty() {
    writer |> @lib.write_varint(58UL)
    let size = self.allowed_statuses
      .iter()
      .map(@lib.size_of)
      .fold(init=0U, UInt32::add)
    writer |> @lib.write_uint32(size)
    for item in self.allowed_statuses {
      writer |> @lib.write_enum(item.to_enum())
    }
  }
  for item in self.col_params {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
  if self.aggregation_type != Default::default() {
    writer |> @lib.write_varint(16UL)
    writer |> @lib.write_enum(self.aggregation_type.to_enum())
  }
  if self.aggregation_metric is Some(v) {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_message(v)
  }
  if self.start_index != Default::default() {
    writer |> @lib.write_varint(32UL)
    writer |> @lib.write_int32(self.start_index)
  }
  if self.slice_size != Default::default() {
    writer |> @lib.write_varint(40UL)
    writer |> @lib.write_int32(self.slice_size)
  }
}

///|
pub impl ToJson for ListSessionGroupsRequest with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.experiment_name != Default::default() {
    json["experimentName"] = ToJson::to_json(self.experiment_name)
  }
  if self.allowed_statuses != Default::default() {
    json["allowedStatuses"] = ToJson::to_json(self.allowed_statuses)
  }
  if self.col_params != Default::default() {
    json["colParams"] = ToJson::to_json(self.col_params)
  }
  if self.aggregation_type != Default::default() {
    json["aggregationType"] = ToJson::to_json(self.aggregation_type)
  }
  match self.aggregation_metric {
    Some(v) => json["aggregationMetric"] = ToJson::to_json(v)
    _ => ()
  }
  if self.start_index != Default::default() {
    json["startIndex"] = ToJson::to_json(self.start_index)
  }
  if self.slice_size != Default::default() {
    json["sliceSize"] = ToJson::to_json(self.slice_size)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for ListSessionGroupsRequest with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> ListSessionGroupsRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for ListSessionGroupsRequest"),
    )
  }
  let message : ListSessionGroupsRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("experimentName", value) =>
        message.experiment_name = @json.from_json(value, path~)
      ("allowedStatuses", Array(value)) =>
        message.allowed_statuses = value.map(v => @json.from_json(v, path~))
      ("colParams", Array(value)) =>
        message.col_params = value.map(v => @json.from_json(v, path~))
      ("aggregationType", value) =>
        message.aggregation_type = @json.from_json(value, path~)
      ("aggregationMetric", value) =>
        message.aggregation_metric = Some(@json.from_json(value, path~))
      ("startIndex", value) =>
        message.start_index = @json.from_json(value, path~)
      ("sliceSize", value) => message.slice_size = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for ListSessionGroupsRequest with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> ListSessionGroupsRequest raise {
  let msg : ListSessionGroupsRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (6, _) => msg.experiment_name = reader |> @lib.async_read_string()
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let packed = reader
          |> @lib.async_read_packed(@lib.async_read_enum, None)
        for item in packed {
          msg.allowed_statuses.push(Status::from_enum(item))
        }
      }
      (7, @lib.WIRE_TYPE_VARINT) =>
        msg.allowed_statuses.push(
          reader |> @lib.async_read_enum() |> Status::from_enum,
        )
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.col_params.push((reader |> @lib.async_read_message() : ColParams))
      (2, _) =>
        msg.aggregation_type = reader
          |> @lib.async_read_enum()
          |> AggregationType::from_enum
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.aggregation_metric = (
            reader |> @lib.async_read_message() : MetricName)
          |> Some
      (4, _) => msg.start_index = reader |> @lib.async_read_int32()
      (5, _) => msg.slice_size = reader |> @lib.async_read_int32()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for ListSessionGroupsRequest with fn write(
  self : ListSessionGroupsRequest,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.experiment_name != Default::default() {
    writer |> @lib.async_write_varint(50UL)
    writer |> @lib.async_write_string(self.experiment_name)
  }
  if !self.allowed_statuses.is_empty() {
    writer |> @lib.async_write_varint(58UL)
    let size = self.allowed_statuses
      .iter()
      .map(@lib.size_of)
      .fold(init=0U, UInt32::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.allowed_statuses {
      writer |> @lib.async_write_enum(item.to_enum())
    }
  }
  for item in self.col_params {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
  if self.aggregation_type != Default::default() {
    writer |> @lib.async_write_varint(16UL)
    writer |> @lib.async_write_enum(self.aggregation_type.to_enum())
  }
  if self.aggregation_metric is Some(v) {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_message(v)
  }
  if self.start_index != Default::default() {
    writer |> @lib.async_write_varint(32UL)
    writer |> @lib.async_write_int32(self.start_index)
  }
  if self.slice_size != Default::default() {
    writer |> @lib.async_write_varint(40UL)
    writer |> @lib.async_write_int32(self.slice_size)
  }
}

///|
#deprecated("Use `==` instead")
pub extend ListSessionGroupsRequest with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend ListSessionGroupsRequest with Eq::{not_equal}

///|
pub extend ListSessionGroupsRequest with Debug::{to_repr}

///|
pub extend ListSessionGroupsRequest with Default::{default}

///|
pub extend ListSessionGroupsRequest with @lib.Sized::{size_of}

///|
pub extend ListSessionGroupsRequest with @lib.Read::{read, read_with_limit}

///|
pub extend ListSessionGroupsRequest with @lib.Write::{write}

///|
pub extend ListSessionGroupsRequest with ToJson::{to_json}

///|
pub extend ListSessionGroupsRequest with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct ColParams {
  mut order : SortOrder
  mut missing_values_first : Bool
  mut exclude_missing_values : Bool
  mut name : ColParams_Name
  mut filter : ColParams_Filter
}

///|
#derive(Eq, Debug)
pub(all) enum ColParams_Name {
  Metric(MetricName)
  Hparam(String)
  NotSet
}

///|
pub impl Default for ColParams_Name with fn default() -> ColParams_Name {
  NotSet
}

///|
pub impl @json.FromJson for ColParams_Name with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> ColParams_Name raise {
  try ColParams_Name::Metric(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try ColParams_Name::Hparam(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  ColParams_Name::NotSet
}

///|
pub impl ToJson for ColParams_Name with fn to_json(self : ColParams_Name) -> Json {
  match self {
    ColParams_Name::Metric(v) => ToJson::to_json(v)
    ColParams_Name::Hparam(v) => ToJson::to_json(v)
    ColParams_Name::NotSet => Json::null()
  }
}

///|
#deprecated("Use `==` instead")
pub extend ColParams_Name with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend ColParams_Name with Eq::{not_equal}

///|
pub extend ColParams_Name with Debug::{to_repr}

///|
pub extend ColParams_Name with Default::{default}

///|
pub extend ColParams_Name with ToJson::{to_json}

///|
pub extend ColParams_Name with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) enum ColParams_Filter {
  FilterRegexp(String)
  FilterInterval(Interval)
  FilterDiscrete(@protobuf.ListValue)
  NotSet
}

///|
pub impl Default for ColParams_Filter with fn default() -> ColParams_Filter {
  NotSet
}

///|
pub impl @json.FromJson for ColParams_Filter with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> ColParams_Filter raise {
  try ColParams_Filter::FilterRegexp(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try ColParams_Filter::FilterInterval(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try ColParams_Filter::FilterDiscrete(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  ColParams_Filter::NotSet
}

///|
pub impl ToJson for ColParams_Filter with fn to_json(self : ColParams_Filter) -> Json {
  match self {
    ColParams_Filter::FilterRegexp(v) => ToJson::to_json(v)
    ColParams_Filter::FilterInterval(v) => ToJson::to_json(v)
    ColParams_Filter::FilterDiscrete(v) => ToJson::to_json(v)
    ColParams_Filter::NotSet => Json::null()
  }
}

///|
#deprecated("Use `==` instead")
pub extend ColParams_Filter with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend ColParams_Filter with Eq::{not_equal}

///|
pub extend ColParams_Filter with Debug::{to_repr}

///|
pub extend ColParams_Filter with Default::{default}

///|
pub extend ColParams_Filter with ToJson::{to_json}

///|
pub extend ColParams_Filter with @json.FromJson::{from_json}

///|
pub impl @lib.Sized for ColParams with fn size_of(self) {
  let mut size = 0U
  if self.order != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.order))
  }
  if self.missing_values_first != Default::default() {
    size += @lib.size_of_field(4U, @lib.size_of(self.missing_values_first))
  }
  if self.exclude_missing_values != Default::default() {
    size += @lib.size_of_field(8U, @lib.size_of(self.exclude_missing_values))
  }
  match self.name {
    Metric(v) =>
      size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
    Hparam(v) =>
      size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    NotSet => ()
  }
  match self.filter {
    FilterRegexp(v) =>
      size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v))
    FilterInterval(v) =>
      size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v))
    FilterDiscrete(v) =>
      size += @lib.size_of_length_delimited_field(7U, @lib.size_of(v))
    NotSet => ()
  }
  size
}

///|
pub impl Default for ColParams with fn default() -> ColParams {
  ColParams::{
    order: Default::default(),
    missing_values_first: Default::default(),
    exclude_missing_values: Default::default(),
    name: ColParams_Name::NotSet,
    filter: ColParams_Filter::NotSet,
  }
}

///|
#alias(new, deprecated)
pub fn ColParams::ColParams(
  order : SortOrder,
  missing_values_first : Bool,
  exclude_missing_values : Bool,
  name~ : ColParams_Name = ColParams_Name::NotSet,
  filter~ : ColParams_Filter = ColParams_Filter::NotSet,
) -> ColParams {
  ColParams::{
    order,
    missing_values_first,
    exclude_missing_values,
    name,
    filter,
  }
}

///|
pub impl @lib.Read for ColParams with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> ColParams raise {
  let msg : ColParams = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (3, _) => msg.order = reader |> @lib.read_enum() |> SortOrder::from_enum
      (4, _) => msg.missing_values_first = reader |> @lib.read_bool()
      (8, _) => msg.exclude_missing_values = reader |> @lib.read_bool()
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.name = (reader |> @lib.read_message() : MetricName)
          |> ColParams_Name::Metric
      (2, _) =>
        msg.name = reader |> @lib.read_string() |> ColParams_Name::Hparam
      (5, _) =>
        msg.filter = reader
          |> @lib.read_string()
          |> ColParams_Filter::FilterRegexp
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.filter = (reader |> @lib.read_message() : Interval)
          |> ColParams_Filter::FilterInterval
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.filter = (reader |> @lib.read_message() : @protobuf.ListValue)
          |> ColParams_Filter::FilterDiscrete
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for ColParams with fn write(
  self : ColParams,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.order != Default::default() {
    writer |> @lib.write_varint(24UL)
    writer |> @lib.write_enum(self.order.to_enum())
  }
  if self.missing_values_first != Default::default() {
    writer |> @lib.write_varint(32UL)
    writer |> @lib.write_bool(self.missing_values_first)
  }
  if self.exclude_missing_values != Default::default() {
    writer |> @lib.write_varint(64UL)
    writer |> @lib.write_bool(self.exclude_missing_values)
  }
  match self.name {
    ColParams_Name::Metric(v) => {
      writer |> @lib.write_varint(10UL)
      writer |> @lib.write_message(v)
    }
    ColParams_Name::Hparam(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_string(v)
    }
    ColParams_Name::NotSet => ()
  }
  match self.filter {
    ColParams_Filter::FilterRegexp(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_string(v)
    }
    ColParams_Filter::FilterInterval(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
    }
    ColParams_Filter::FilterDiscrete(v) => {
      writer |> @lib.write_varint(58UL)
      writer |> @lib.write_message(v)
    }
    ColParams_Filter::NotSet => ()
  }
}

///|
pub impl ToJson for ColParams with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.order != Default::default() {
    json["order"] = ToJson::to_json(self.order)
  }
  if self.missing_values_first != Default::default() {
    json["missingValuesFirst"] = ToJson::to_json(self.missing_values_first)
  }
  if self.exclude_missing_values != Default::default() {
    json["excludeMissingValues"] = ToJson::to_json(self.exclude_missing_values)
  }
  match self.name {
    NotSet => ()
    Metric(v) => json["metric"] = ToJson::to_json(v)
    Hparam(v) => json["hparam"] = ToJson::to_json(v)
  }
  match self.filter {
    NotSet => ()
    FilterRegexp(v) => json["filterRegexp"] = ToJson::to_json(v)
    FilterInterval(v) => json["filterInterval"] = ToJson::to_json(v)
    FilterDiscrete(v) => json["filterDiscrete"] = ToJson::to_json(v)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for ColParams with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> ColParams raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ColParams"))
  }
  let message : ColParams = Default::default()
  for key, value in obj {
    match (key, value) {
      ("order", value) => message.order = @json.from_json(value, path~)
      ("missingValuesFirst", value) =>
        message.missing_values_first = @json.from_json(value, path~)
      ("excludeMissingValues", value) =>
        message.exclude_missing_values = @json.from_json(value, path~)
      ("metric", value) => message.name = @json.from_json(value, path~)
      ("hparam", value) => message.name = @json.from_json(value, path~)
      ("filterRegexp", value) => message.filter = @json.from_json(value, path~)
      ("filterInterval", value) =>
        message.filter = @json.from_json(value, path~)
      ("filterDiscrete", value) =>
        message.filter = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for ColParams with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> ColParams raise {
  let msg : ColParams = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (3, _) =>
        msg.order = reader |> @lib.async_read_enum() |> SortOrder::from_enum
      (4, _) => msg.missing_values_first = reader |> @lib.async_read_bool()
      (8, _) => msg.exclude_missing_values = reader |> @lib.async_read_bool()
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.name = (reader |> @lib.async_read_message() : MetricName)
          |> ColParams_Name::Metric
      (2, _) =>
        msg.name = reader |> @lib.async_read_string() |> ColParams_Name::Hparam
      (5, _) =>
        msg.filter = reader
          |> @lib.async_read_string()
          |> ColParams_Filter::FilterRegexp
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.filter = (reader |> @lib.async_read_message() : Interval)
          |> ColParams_Filter::FilterInterval
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.filter = (reader |> @lib.async_read_message() : @protobuf.ListValue)
          |> ColParams_Filter::FilterDiscrete
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for ColParams with fn write(
  self : ColParams,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.order != Default::default() {
    writer |> @lib.async_write_varint(24UL)
    writer |> @lib.async_write_enum(self.order.to_enum())
  }
  if self.missing_values_first != Default::default() {
    writer |> @lib.async_write_varint(32UL)
    writer |> @lib.async_write_bool(self.missing_values_first)
  }
  if self.exclude_missing_values != Default::default() {
    writer |> @lib.async_write_varint(64UL)
    writer |> @lib.async_write_bool(self.exclude_missing_values)
  }
  match self.name {
    ColParams_Name::Metric(v) => {
      writer |> @lib.async_write_varint(10UL)
      writer |> @lib.async_write_message(v)
    }
    ColParams_Name::Hparam(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_string(v)
    }
    ColParams_Name::NotSet => ()
  }
  match self.filter {
    ColParams_Filter::FilterRegexp(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_string(v)
    }
    ColParams_Filter::FilterInterval(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
    }
    ColParams_Filter::FilterDiscrete(v) => {
      writer |> @lib.async_write_varint(58UL)
      writer |> @lib.async_write_message(v)
    }
    ColParams_Filter::NotSet => ()
  }
}

///|
#deprecated("Use `==` instead")
pub extend ColParams with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend ColParams with Eq::{not_equal}

///|
pub extend ColParams with Debug::{to_repr}

///|
pub extend ColParams with Default::{default}

///|
pub extend ColParams with @lib.Sized::{size_of}

///|
pub extend ColParams with @lib.Read::{read, read_with_limit}

///|
pub extend ColParams with @lib.Write::{write}

///|
pub extend ColParams with ToJson::{to_json}

///|
pub extend ColParams with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct ListSessionGroupsResponse {
  mut session_groups : Array[SessionGroup]
  mut total_size : Int32
}

///|
pub impl @lib.Sized for ListSessionGroupsResponse with fn size_of(self) {
  let mut size = 0U
  for s in self.session_groups {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  if self.total_size != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.total_size))
  }
  size
}

///|
pub impl Default for ListSessionGroupsResponse with fn default() -> ListSessionGroupsResponse {
  ListSessionGroupsResponse::{
    session_groups: [],
    total_size: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn ListSessionGroupsResponse::ListSessionGroupsResponse(
  session_groups : Array[SessionGroup],
  total_size : Int32,
) -> ListSessionGroupsResponse {
  ListSessionGroupsResponse::{ session_groups, total_size, }
}

///|
pub impl @lib.Read for ListSessionGroupsResponse with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> ListSessionGroupsResponse raise {
  let msg : ListSessionGroupsResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.session_groups.push((reader |> @lib.read_message() : SessionGroup))
      (3, _) => msg.total_size = reader |> @lib.read_int32()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for ListSessionGroupsResponse with fn write(
  self : ListSessionGroupsResponse,
  writer : &@lib.Writer,
) -> Unit raise {
  for item in self.session_groups {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
  if self.total_size != Default::default() {
    writer |> @lib.write_varint(24UL)
    writer |> @lib.write_int32(self.total_size)
  }
}

///|
pub impl ToJson for ListSessionGroupsResponse with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.session_groups != Default::default() {
    json["sessionGroups"] = ToJson::to_json(self.session_groups)
  }
  if self.total_size != Default::default() {
    json["totalSize"] = ToJson::to_json(self.total_size)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for ListSessionGroupsResponse with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> ListSessionGroupsResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for ListSessionGroupsResponse"),
    )
  }
  let message : ListSessionGroupsResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("sessionGroups", Array(value)) =>
        message.session_groups = value.map(v => @json.from_json(v, path~))
      ("totalSize", value) => message.total_size = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for ListSessionGroupsResponse with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> ListSessionGroupsResponse raise {
  let msg : ListSessionGroupsResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.session_groups.push(
          (reader |> @lib.async_read_message() : SessionGroup),
        )
      (3, _) => msg.total_size = reader |> @lib.async_read_int32()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for ListSessionGroupsResponse with fn write(
  self : ListSessionGroupsResponse,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  for item in self.session_groups {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
  if self.total_size != Default::default() {
    writer |> @lib.async_write_varint(24UL)
    writer |> @lib.async_write_int32(self.total_size)
  }
}

///|
#deprecated("Use `==` instead")
pub extend ListSessionGroupsResponse with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend ListSessionGroupsResponse with Eq::{not_equal}

///|
pub extend ListSessionGroupsResponse with Debug::{to_repr}

///|
pub extend ListSessionGroupsResponse with Default::{default}

///|
pub extend ListSessionGroupsResponse with @lib.Sized::{size_of}

///|
pub extend ListSessionGroupsResponse with @lib.Read::{read, read_with_limit}

///|
pub extend ListSessionGroupsResponse with @lib.Write::{write}

///|
pub extend ListSessionGroupsResponse with ToJson::{to_json}

///|
pub extend ListSessionGroupsResponse with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct ListMetricEvalsRequest {
  mut experiment_name : String
  mut session_name : String
  mut metric_name : MetricName?
}

///|
pub impl @lib.Sized for ListMetricEvalsRequest with fn size_of(self) {
  let mut size = 0U
  if self.experiment_name != Default::default() {
    size += @lib.size_of_length_delimited_field(
      3U,
      @lib.size_of(self.experiment_name),
    )
  }
  if self.session_name != Default::default() {
    size += @lib.size_of_length_delimited_field(
      1U,
      @lib.size_of(self.session_name),
    )
  }
  if self.metric_name is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  size
}

///|
pub impl Default for ListMetricEvalsRequest with fn default() -> ListMetricEvalsRequest {
  ListMetricEvalsRequest::{
    experiment_name: Default::default(),
    session_name: Default::default(),
    metric_name: None,
  }
}

///|
#alias(new, deprecated)
pub fn ListMetricEvalsRequest::ListMetricEvalsRequest(
  experiment_name : String,
  session_name : String,
  metric_name? : MetricName,
) -> ListMetricEvalsRequest {
  ListMetricEvalsRequest::{ experiment_name, session_name, metric_name, }
}

///|
pub impl @lib.Read for ListMetricEvalsRequest with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> ListMetricEvalsRequest raise {
  let msg : ListMetricEvalsRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (3, _) => msg.experiment_name = reader |> @lib.read_string()
      (1, _) => msg.session_name = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.metric_name = (reader |> @lib.read_message() : MetricName) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for ListMetricEvalsRequest with fn write(
  self : ListMetricEvalsRequest,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.experiment_name != Default::default() {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_string(self.experiment_name)
  }
  if self.session_name != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.session_name)
  }
  if self.metric_name is Some(v) {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(v)
  }
}

///|
pub impl ToJson for ListMetricEvalsRequest with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.experiment_name != Default::default() {
    json["experimentName"] = ToJson::to_json(self.experiment_name)
  }
  if self.session_name != Default::default() {
    json["sessionName"] = ToJson::to_json(self.session_name)
  }
  match self.metric_name {
    Some(v) => json["metricName"] = ToJson::to_json(v)
    _ => ()
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for ListMetricEvalsRequest with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> ListMetricEvalsRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for ListMetricEvalsRequest"),
    )
  }
  let message : ListMetricEvalsRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("experimentName", value) =>
        message.experiment_name = @json.from_json(value, path~)
      ("sessionName", value) =>
        message.session_name = @json.from_json(value, path~)
      ("metricName", value) =>
        message.metric_name = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for ListMetricEvalsRequest with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> ListMetricEvalsRequest raise {
  let msg : ListMetricEvalsRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (3, _) => msg.experiment_name = reader |> @lib.async_read_string()
      (1, _) => msg.session_name = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.metric_name = (reader |> @lib.async_read_message() : MetricName)
          |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for ListMetricEvalsRequest with fn write(
  self : ListMetricEvalsRequest,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.experiment_name != Default::default() {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_string(self.experiment_name)
  }
  if self.session_name != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.session_name)
  }
  if self.metric_name is Some(v) {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(v)
  }
}

///|
#deprecated("Use `==` instead")
pub extend ListMetricEvalsRequest with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend ListMetricEvalsRequest with Eq::{not_equal}

///|
pub extend ListMetricEvalsRequest with Debug::{to_repr}

///|
pub extend ListMetricEvalsRequest with Default::{default}

///|
pub extend ListMetricEvalsRequest with @lib.Sized::{size_of}

///|
pub extend ListMetricEvalsRequest with @lib.Read::{read, read_with_limit}

///|
pub extend ListMetricEvalsRequest with @lib.Write::{write}

///|
pub extend ListMetricEvalsRequest with ToJson::{to_json}

///|
pub extend ListMetricEvalsRequest with @json.FromJson::{from_json}
