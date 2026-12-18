// Generated from tensorboardX/proto/layout.proto by protoc-gen-mbt 0.3.0.
// Copyright 2017 The TensorFlow Authors. All Rights Reserved.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct Chart {
  mut title : String
  mut content : Chart_Content
}

///|
#derive(Eq, Debug)
pub(all) enum Chart_Content {
  Multiline(MultilineChartContent)
  Margin(MarginChartContent)
  NotSet
}

///|
pub impl Default for Chart_Content with fn default() -> Chart_Content {
  NotSet
}

///|
pub impl @json.FromJson for Chart_Content with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Chart_Content raise {
  try Chart_Content::Multiline(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try Chart_Content::Margin(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  Chart_Content::NotSet
}

///|
pub impl ToJson for Chart_Content with fn to_json(self : Chart_Content) -> Json {
  match self {
    Chart_Content::Multiline(v) => ToJson::to_json(v)
    Chart_Content::Margin(v) => ToJson::to_json(v)
    Chart_Content::NotSet => Json::null()
  }
}

///|
#deprecated("Use `==` instead")
pub extend Chart_Content with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Chart_Content with Eq::{not_equal}

///|
pub extend Chart_Content with Debug::{to_repr}

///|
pub extend Chart_Content with Default::{default}

///|
pub extend Chart_Content with ToJson::{to_json}

///|
pub extend Chart_Content with @json.FromJson::{from_json}

///|
pub impl @lib.Sized for Chart with fn size_of(self) {
  let mut size = 0U
  if self.title != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.title))
  }
  match self.content {
    Multiline(v) =>
      size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    Margin(v) =>
      size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
    NotSet => ()
  }
  size
}

///|
pub impl Default for Chart with fn default() -> Chart {
  Chart::{ title: Default::default(), content: Chart_Content::NotSet, }
}

///|
#alias(new, deprecated)
pub fn Chart::Chart(
  title : String,
  content~ : Chart_Content = Chart_Content::NotSet,
) -> Chart {
  Chart::{ title, content, }
}

///|
pub impl @lib.Read for Chart with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> Chart raise {
  let msg : Chart = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.title = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.content = (reader |> @lib.read_message() : MultilineChartContent)
          |> Chart_Content::Multiline
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.content = (reader |> @lib.read_message() : MarginChartContent)
          |> Chart_Content::Margin
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for Chart with fn write(self : Chart, writer : &@lib.Writer) -> Unit raise {
  if self.title != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.title)
  }
  match self.content {
    Chart_Content::Multiline(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
    }
    Chart_Content::Margin(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_message(v)
    }
    Chart_Content::NotSet => ()
  }
}

///|
pub impl ToJson for Chart with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.title != Default::default() {
    json["title"] = ToJson::to_json(self.title)
  }
  match self.content {
    NotSet => ()
    Multiline(v) => json["multiline"] = ToJson::to_json(v)
    Margin(v) => json["margin"] = ToJson::to_json(v)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for Chart with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Chart raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Chart"))
  }
  let message : Chart = Default::default()
  for key, value in obj {
    match (key, value) {
      ("title", value) => message.title = @json.from_json(value, path~)
      ("multiline", value) => message.content = @json.from_json(value, path~)
      ("margin", value) => message.content = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for Chart with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> Chart raise {
  let msg : Chart = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.title = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.content = (
            reader |> @lib.async_read_message() : MultilineChartContent)
          |> Chart_Content::Multiline
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.content = (reader |> @lib.async_read_message() : MarginChartContent)
          |> Chart_Content::Margin
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for Chart with fn write(
  self : Chart,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.title != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.title)
  }
  match self.content {
    Chart_Content::Multiline(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
    }
    Chart_Content::Margin(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_message(v)
    }
    Chart_Content::NotSet => ()
  }
}

///|
#deprecated("Use `==` instead")
pub extend Chart with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Chart with Eq::{not_equal}

///|
pub extend Chart with Debug::{to_repr}

///|
pub extend Chart with Default::{default}

///|
pub extend Chart with @lib.Sized::{size_of}

///|
pub extend Chart with @lib.Read::{read, read_with_limit}

///|
pub extend Chart with @lib.Write::{write}

///|
pub extend Chart with ToJson::{to_json}

///|
pub extend Chart with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct MultilineChartContent {
  mut tag : Array[String]
}

///|
pub impl @lib.Sized for MultilineChartContent with fn size_of(self) {
  let mut size = 0U
  for s in self.tag {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  size
}

///|
pub impl Default for MultilineChartContent with fn default() -> MultilineChartContent {
  MultilineChartContent::{ tag: [], }
}

///|
#alias(new, deprecated)
pub fn MultilineChartContent::MultilineChartContent(
  tag : Array[String],
) -> MultilineChartContent {
  MultilineChartContent::{ tag, }
}

///|
pub impl @lib.Read for MultilineChartContent with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> MultilineChartContent raise {
  let msg : MultilineChartContent = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.tag.push(reader |> @lib.read_string())
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for MultilineChartContent with fn write(
  self : MultilineChartContent,
  writer : &@lib.Writer,
) -> Unit raise {
  for item in self.tag {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(item)
  }
}

///|
pub impl ToJson for MultilineChartContent with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.tag != Default::default() {
    json["tag"] = ToJson::to_json(self.tag)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for MultilineChartContent with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> MultilineChartContent raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for MultilineChartContent"),
    )
  }
  let message : MultilineChartContent = Default::default()
  for key, value in obj {
    match (key, value) {
      ("tag", Array(value)) =>
        message.tag = value.map(v => @json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for MultilineChartContent with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> MultilineChartContent raise {
  let msg : MultilineChartContent = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.tag.push(reader |> @lib.async_read_string())
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for MultilineChartContent with fn write(
  self : MultilineChartContent,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  for item in self.tag {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(item)
  }
}

///|
#deprecated("Use `==` instead")
pub extend MultilineChartContent with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend MultilineChartContent with Eq::{not_equal}

///|
pub extend MultilineChartContent with Debug::{to_repr}

///|
pub extend MultilineChartContent with Default::{default}

///|
pub extend MultilineChartContent with @lib.Sized::{size_of}

///|
pub extend MultilineChartContent with @lib.Read::{read, read_with_limit}

///|
pub extend MultilineChartContent with @lib.Write::{write}

///|
pub extend MultilineChartContent with ToJson::{to_json}

///|
pub extend MultilineChartContent with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct MarginChartContent_Series {
  mut value : String
  mut lower : String
  mut upper : String
}

///|
pub impl @lib.Sized for MarginChartContent_Series with fn size_of(self) {
  let mut size = 0U
  if self.value != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.value))
  }
  if self.lower != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.lower))
  }
  if self.upper != Default::default() {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(self.upper))
  }
  size
}

///|
pub impl Default for MarginChartContent_Series with fn default() -> MarginChartContent_Series {
  MarginChartContent_Series::{
    value: Default::default(),
    lower: Default::default(),
    upper: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn MarginChartContent_Series::MarginChartContent_Series(
  value : String,
  lower : String,
  upper : String,
) -> MarginChartContent_Series {
  MarginChartContent_Series::{ value, lower, upper, }
}

///|
pub impl @lib.Read for MarginChartContent_Series with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> MarginChartContent_Series raise {
  let msg : MarginChartContent_Series = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.value = reader |> @lib.read_string()
      (2, _) => msg.lower = reader |> @lib.read_string()
      (3, _) => msg.upper = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for MarginChartContent_Series with fn write(
  self : MarginChartContent_Series,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.value != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.value)
  }
  if self.lower != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.lower)
  }
  if self.upper != Default::default() {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_string(self.upper)
  }
}

///|
pub impl ToJson for MarginChartContent_Series with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.value != Default::default() {
    json["value"] = ToJson::to_json(self.value)
  }
  if self.lower != Default::default() {
    json["lower"] = ToJson::to_json(self.lower)
  }
  if self.upper != Default::default() {
    json["upper"] = ToJson::to_json(self.upper)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for MarginChartContent_Series with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> MarginChartContent_Series raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for MarginChartContent_Series"),
    )
  }
  let message : MarginChartContent_Series = Default::default()
  for key, value in obj {
    match (key, value) {
      ("value", value) => message.value = @json.from_json(value, path~)
      ("lower", value) => message.lower = @json.from_json(value, path~)
      ("upper", value) => message.upper = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for MarginChartContent_Series with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> MarginChartContent_Series raise {
  let msg : MarginChartContent_Series = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.value = reader |> @lib.async_read_string()
      (2, _) => msg.lower = reader |> @lib.async_read_string()
      (3, _) => msg.upper = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for MarginChartContent_Series with fn write(
  self : MarginChartContent_Series,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.value != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.value)
  }
  if self.lower != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.lower)
  }
  if self.upper != Default::default() {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_string(self.upper)
  }
}

///|
#deprecated("Use `==` instead")
pub extend MarginChartContent_Series with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend MarginChartContent_Series with Eq::{not_equal}

///|
pub extend MarginChartContent_Series with Debug::{to_repr}

///|
pub extend MarginChartContent_Series with Default::{default}

///|
pub extend MarginChartContent_Series with @lib.Sized::{size_of}

///|
pub extend MarginChartContent_Series with @lib.Read::{read, read_with_limit}

///|
pub extend MarginChartContent_Series with @lib.Write::{write}

///|
pub extend MarginChartContent_Series with ToJson::{to_json}

///|
pub extend MarginChartContent_Series with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct MarginChartContent {
  mut series : Array[MarginChartContent_Series]
}

///|
pub impl @lib.Sized for MarginChartContent with fn size_of(self) {
  let mut size = 0U
  for s in self.series {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  size
}

///|
pub impl Default for MarginChartContent with fn default() -> MarginChartContent {
  MarginChartContent::{ series: [], }
}

///|
#alias(new, deprecated)
pub fn MarginChartContent::MarginChartContent(
  series : Array[MarginChartContent_Series],
) -> MarginChartContent {
  MarginChartContent::{ series, }
}

///|
pub impl @lib.Read for MarginChartContent with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> MarginChartContent raise {
  let msg : MarginChartContent = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.series.push(
          (reader |> @lib.read_message() : MarginChartContent_Series),
        )
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for MarginChartContent with fn write(
  self : MarginChartContent,
  writer : &@lib.Writer,
) -> Unit raise {
  for item in self.series {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
}

///|
pub impl ToJson for MarginChartContent with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.series != Default::default() {
    json["series"] = ToJson::to_json(self.series)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for MarginChartContent with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> MarginChartContent raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for MarginChartContent"),
    )
  }
  let message : MarginChartContent = Default::default()
  for key, value in obj {
    match (key, value) {
      ("series", Array(value)) =>
        message.series = value.map(v => @json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for MarginChartContent with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> MarginChartContent raise {
  let msg : MarginChartContent = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.series.push(
          (reader |> @lib.async_read_message() : MarginChartContent_Series),
        )
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for MarginChartContent with fn write(
  self : MarginChartContent,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  for item in self.series {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
}

///|
#deprecated("Use `==` instead")
pub extend MarginChartContent with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend MarginChartContent with Eq::{not_equal}

///|
pub extend MarginChartContent with Debug::{to_repr}

///|
pub extend MarginChartContent with Default::{default}

///|
pub extend MarginChartContent with @lib.Sized::{size_of}

///|
pub extend MarginChartContent with @lib.Read::{read, read_with_limit}

///|
pub extend MarginChartContent with @lib.Write::{write}

///|
pub extend MarginChartContent with ToJson::{to_json}

///|
pub extend MarginChartContent with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct Category {
  mut title : String
  mut chart : Array[Chart]
  mut closed : Bool
}

///|
pub impl @lib.Sized for Category with fn size_of(self) {
  let mut size = 0U
  if self.title != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.title))
  }
  for s in self.chart {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  if self.closed != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.closed))
  }
  size
}

///|
pub impl Default for Category with fn default() -> Category {
  Category::{
    title: Default::default(),
    chart: [],
    closed: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn Category::Category(
  title : String,
  chart : Array[Chart],
  closed : Bool,
) -> Category {
  Category::{ title, chart, closed, }
}

///|
pub impl @lib.Read for Category with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> Category raise {
  let msg : Category = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.title = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.chart.push((reader |> @lib.read_message() : Chart))
      (3, _) => msg.closed = reader |> @lib.read_bool()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for Category with fn write(
  self : Category,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.title != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.title)
  }
  for item in self.chart {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
  if self.closed != Default::default() {
    writer |> @lib.write_varint(24UL)
    writer |> @lib.write_bool(self.closed)
  }
}

///|
pub impl ToJson for Category with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.title != Default::default() {
    json["title"] = ToJson::to_json(self.title)
  }
  if self.chart != Default::default() {
    json["chart"] = ToJson::to_json(self.chart)
  }
  if self.closed != Default::default() {
    json["closed"] = ToJson::to_json(self.closed)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for Category with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Category raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Category"))
  }
  let message : Category = Default::default()
  for key, value in obj {
    match (key, value) {
      ("title", value) => message.title = @json.from_json(value, path~)
      ("chart", Array(value)) =>
        message.chart = value.map(v => @json.from_json(v, path~))
      ("closed", value) => message.closed = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for Category with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> Category raise {
  let msg : Category = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.title = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.chart.push((reader |> @lib.async_read_message() : Chart))
      (3, _) => msg.closed = reader |> @lib.async_read_bool()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for Category with fn write(
  self : Category,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.title != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.title)
  }
  for item in self.chart {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
  if self.closed != Default::default() {
    writer |> @lib.async_write_varint(24UL)
    writer |> @lib.async_write_bool(self.closed)
  }
}

///|
#deprecated("Use `==` instead")
pub extend Category with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Category with Eq::{not_equal}

///|
pub extend Category with Debug::{to_repr}

///|
pub extend Category with Default::{default}

///|
pub extend Category with @lib.Sized::{size_of}

///|
pub extend Category with @lib.Read::{read, read_with_limit}

///|
pub extend Category with @lib.Write::{write}

///|
pub extend Category with ToJson::{to_json}

///|
pub extend Category with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct Layout {
  mut version : Int32
  mut category : Array[Category]
}

///|
pub impl @lib.Sized for Layout with fn size_of(self) {
  let mut size = 0U
  if self.version != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.version))
  }
  for s in self.category {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  size
}

///|
pub impl Default for Layout with fn default() -> Layout {
  Layout::{ version: Default::default(), category: [], }
}

///|
#alias(new, deprecated)
pub fn Layout::Layout(version : Int32, category : Array[Category]) -> Layout {
  Layout::{ version, category, }
}

///|
pub impl @lib.Read for Layout with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> Layout raise {
  let msg : Layout = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.read_int32()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.category.push((reader |> @lib.read_message() : Category))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for Layout with fn write(
  self : Layout,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.version != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_int32(self.version)
  }
  for item in self.category {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
}

///|
pub impl ToJson for Layout with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.version != Default::default() {
    json["version"] = ToJson::to_json(self.version)
  }
  if self.category != Default::default() {
    json["category"] = ToJson::to_json(self.category)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for Layout with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Layout raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Layout"))
  }
  let message : Layout = Default::default()
  for key, value in obj {
    match (key, value) {
      ("version", value) => message.version = @json.from_json(value, path~)
      ("category", Array(value)) =>
        message.category = value.map(v => @json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for Layout with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> Layout raise {
  let msg : Layout = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.async_read_int32()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.category.push((reader |> @lib.async_read_message() : Category))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for Layout with fn write(
  self : Layout,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.version != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_int32(self.version)
  }
  for item in self.category {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
}

///|
#deprecated("Use `==` instead")
pub extend Layout with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Layout with Eq::{not_equal}

///|
pub extend Layout with Debug::{to_repr}

///|
pub extend Layout with Default::{default}

///|
pub extend Layout with @lib.Sized::{size_of}

///|
pub extend Layout with @lib.Read::{read, read_with_limit}

///|
pub extend Layout with @lib.Write::{write}

///|
pub extend Layout with ToJson::{to_json}

///|
pub extend Layout with @json.FromJson::{from_json}
