// Generated from tensorboardX/proto/event.proto by protoc-gen-mbt 0.3.0.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct Event {
  mut wall_time : Double
  mut step : Int64
  mut what : Event_What
}

///|
#derive(Eq, Debug)
pub(all) enum Event_What {
  FileVersion(String)
  GraphDef(Bytes)
  Summary(Summary)
  LogMessage(LogMessage)
  SessionLog(SessionLog)
  TaggedRunMetadata(TaggedRunMetadata)
  MetaGraphDef(Bytes)
  NotSet
}

///|
pub impl Default for Event_What with fn default() -> Event_What {
  NotSet
}

///|
pub impl @json.FromJson for Event_What with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Event_What raise {
  try Event_What::FileVersion(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try Event_What::GraphDef(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try Event_What::Summary(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try Event_What::LogMessage(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try Event_What::SessionLog(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try Event_What::TaggedRunMetadata(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try Event_What::MetaGraphDef(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  Event_What::NotSet
}

///|
pub impl ToJson for Event_What with fn to_json(self : Event_What) -> Json {
  match self {
    Event_What::FileVersion(v) => ToJson::to_json(v)
    Event_What::GraphDef(v) => ToJson::to_json(v)
    Event_What::Summary(v) => ToJson::to_json(v)
    Event_What::LogMessage(v) => ToJson::to_json(v)
    Event_What::SessionLog(v) => ToJson::to_json(v)
    Event_What::TaggedRunMetadata(v) => ToJson::to_json(v)
    Event_What::MetaGraphDef(v) => ToJson::to_json(v)
    Event_What::NotSet => Json::null()
  }
}

///|
#deprecated("Use `==` instead")
pub extend Event_What with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Event_What with Eq::{not_equal}

///|
pub extend Event_What with Debug::{to_repr}

///|
pub extend Event_What with Default::{default}

///|
pub extend Event_What with ToJson::{to_json}

///|
pub extend Event_What with @json.FromJson::{from_json}

///|
pub impl @lib.Sized for Event with fn size_of(self) {
  let mut size = 0U
  if self.wall_time != Default::default() {
    size += @lib.size_of_field(1U, 8U)
  }
  if self.step != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.step))
  }
  match self.what {
    FileVersion(v) =>
      size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
    GraphDef(v) =>
      size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
    Summary(v) =>
      size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v))
    LogMessage(v) =>
      size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v))
    SessionLog(v) =>
      size += @lib.size_of_length_delimited_field(7U, @lib.size_of(v))
    TaggedRunMetadata(v) =>
      size += @lib.size_of_length_delimited_field(8U, @lib.size_of(v))
    MetaGraphDef(v) =>
      size += @lib.size_of_length_delimited_field(9U, @lib.size_of(v))
    NotSet => ()
  }
  size
}

///|
pub impl Default for Event with fn default() -> Event {
  Event::{
    wall_time: Default::default(),
    step: Default::default(),
    what: Event_What::NotSet,
  }
}

///|
#alias(new, deprecated)
pub fn Event::Event(
  wall_time : Double,
  step : Int64,
  what~ : Event_What = Event_What::NotSet,
) -> Event {
  Event::{ wall_time, step, what, }
}

///|
pub impl @lib.Read for Event with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> Event raise {
  let msg : Event = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.wall_time = reader |> @lib.read_double()
      (2, _) => msg.step = reader |> @lib.read_int64()
      (3, _) =>
        msg.what = reader |> @lib.read_string() |> Event_What::FileVersion
      (4, _) => msg.what = reader |> @lib.read_bytes() |> Event_What::GraphDef
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.what = (reader |> @lib.read_message() : Summary)
          |> Event_What::Summary
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.what = (reader |> @lib.read_message() : LogMessage)
          |> Event_What::LogMessage
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.what = (reader |> @lib.read_message() : SessionLog)
          |> Event_What::SessionLog
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.what = (reader |> @lib.read_message() : TaggedRunMetadata)
          |> Event_What::TaggedRunMetadata
      (9, _) =>
        msg.what = reader |> @lib.read_bytes() |> Event_What::MetaGraphDef
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for Event with fn write(self : Event, writer : &@lib.Writer) -> Unit raise {
  if self.wall_time != Default::default() {
    writer |> @lib.write_varint(9UL)
    writer |> @lib.write_double(self.wall_time)
  }
  if self.step != Default::default() {
    writer |> @lib.write_varint(16UL)
    writer |> @lib.write_int64(self.step)
  }
  match self.what {
    Event_What::FileVersion(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_string(v)
    }
    Event_What::GraphDef(v) => {
      writer |> @lib.write_varint(34UL)
      writer |> @lib.write_bytes(v)
    }
    Event_What::Summary(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_message(v)
    }
    Event_What::LogMessage(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
    }
    Event_What::SessionLog(v) => {
      writer |> @lib.write_varint(58UL)
      writer |> @lib.write_message(v)
    }
    Event_What::TaggedRunMetadata(v) => {
      writer |> @lib.write_varint(66UL)
      writer |> @lib.write_message(v)
    }
    Event_What::MetaGraphDef(v) => {
      writer |> @lib.write_varint(74UL)
      writer |> @lib.write_bytes(v)
    }
    Event_What::NotSet => ()
  }
}

///|
pub impl ToJson for Event with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.wall_time != Default::default() {
    json["wallTime"] = ToJson::to_json(self.wall_time)
  }
  if self.step != Default::default() {
    json["step"] = ToJson::to_json(self.step)
  }
  match self.what {
    NotSet => ()
    FileVersion(v) => json["fileVersion"] = ToJson::to_json(v)
    GraphDef(v) => json["graphDef"] = ToJson::to_json(v)
    Summary(v) => json["summary"] = ToJson::to_json(v)
    LogMessage(v) => json["logMessage"] = ToJson::to_json(v)
    SessionLog(v) => json["sessionLog"] = ToJson::to_json(v)
    TaggedRunMetadata(v) => json["taggedRunMetadata"] = ToJson::to_json(v)
    MetaGraphDef(v) => json["metaGraphDef"] = ToJson::to_json(v)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for Event with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> Event raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Event"))
  }
  let message : Event = Default::default()
  for key, value in obj {
    match (key, value) {
      ("wallTime", value) => message.wall_time = @json.from_json(value, path~)
      ("step", value) => message.step = @json.from_json(value, path~)
      ("fileVersion", value) => message.what = @json.from_json(value, path~)
      ("graphDef", value) => message.what = @json.from_json(value, path~)
      ("summary", value) => message.what = @json.from_json(value, path~)
      ("logMessage", value) => message.what = @json.from_json(value, path~)
      ("sessionLog", value) => message.what = @json.from_json(value, path~)
      ("taggedRunMetadata", value) =>
        message.what = @json.from_json(value, path~)
      ("metaGraphDef", value) => message.what = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for Event with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> Event raise {
  let msg : Event = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.wall_time = reader |> @lib.async_read_double()
      (2, _) => msg.step = reader |> @lib.async_read_int64()
      (3, _) =>
        msg.what = reader |> @lib.async_read_string() |> Event_What::FileVersion
      (4, _) =>
        msg.what = reader |> @lib.async_read_bytes() |> Event_What::GraphDef
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.what = (reader |> @lib.async_read_message() : Summary)
          |> Event_What::Summary
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.what = (reader |> @lib.async_read_message() : LogMessage)
          |> Event_What::LogMessage
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.what = (reader |> @lib.async_read_message() : SessionLog)
          |> Event_What::SessionLog
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.what = (reader |> @lib.async_read_message() : TaggedRunMetadata)
          |> Event_What::TaggedRunMetadata
      (9, _) =>
        msg.what = reader |> @lib.async_read_bytes() |> Event_What::MetaGraphDef
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for Event with fn write(
  self : Event,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.wall_time != Default::default() {
    writer |> @lib.async_write_varint(9UL)
    writer |> @lib.async_write_double(self.wall_time)
  }
  if self.step != Default::default() {
    writer |> @lib.async_write_varint(16UL)
    writer |> @lib.async_write_int64(self.step)
  }
  match self.what {
    Event_What::FileVersion(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_string(v)
    }
    Event_What::GraphDef(v) => {
      writer |> @lib.async_write_varint(34UL)
      writer |> @lib.async_write_bytes(v)
    }
    Event_What::Summary(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_message(v)
    }
    Event_What::LogMessage(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
    }
    Event_What::SessionLog(v) => {
      writer |> @lib.async_write_varint(58UL)
      writer |> @lib.async_write_message(v)
    }
    Event_What::TaggedRunMetadata(v) => {
      writer |> @lib.async_write_varint(66UL)
      writer |> @lib.async_write_message(v)
    }
    Event_What::MetaGraphDef(v) => {
      writer |> @lib.async_write_varint(74UL)
      writer |> @lib.async_write_bytes(v)
    }
    Event_What::NotSet => ()
  }
}

///|
#deprecated("Use `==` instead")
pub extend Event with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend Event with Eq::{not_equal}

///|
pub extend Event with Debug::{to_repr}

///|
pub extend Event with Default::{default}

///|
pub extend Event with @lib.Sized::{size_of}

///|
pub extend Event with @lib.Read::{read, read_with_limit}

///|
pub extend Event with @lib.Write::{write}

///|
pub extend Event with ToJson::{to_json}

///|
pub extend Event with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) enum LogMessage_Level {
  UNKNOWN
  DEBUG
  INFO
  WARN
  ERROR
  FATAL
  Unknown(@lib.Enum)
}

///|
pub fn LogMessage_Level::to_enum(self : LogMessage_Level) -> @lib.Enum {
  match self {
    LogMessage_Level::UNKNOWN => 0
    LogMessage_Level::DEBUG => 10
    LogMessage_Level::INFO => 20
    LogMessage_Level::WARN => 30
    LogMessage_Level::ERROR => 40
    LogMessage_Level::FATAL => 50
    LogMessage_Level::Unknown(value) => value
  }
}

///|
pub fn LogMessage_Level::from_enum(i : @lib.Enum) -> LogMessage_Level {
  match i.0 {
    0 => LogMessage_Level::UNKNOWN
    10 => LogMessage_Level::DEBUG
    20 => LogMessage_Level::INFO
    30 => LogMessage_Level::WARN
    40 => LogMessage_Level::ERROR
    50 => LogMessage_Level::FATAL
    _ => LogMessage_Level::Unknown(i)
  }
}

///|
pub impl Default for LogMessage_Level with fn default() -> LogMessage_Level {
  LogMessage_Level::UNKNOWN
}

///|
pub impl @lib.Sized for LogMessage_Level with fn size_of(
  self : LogMessage_Level,
) {
  @lib.Sized::size_of(self.to_enum())
}

///|
pub impl @json.FromJson for LogMessage_Level with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> LogMessage_Level raise {
  match json {
    String("UNKNOWN") => LogMessage_Level::UNKNOWN
    String("DEBUG") => LogMessage_Level::DEBUG
    String("INFO") => LogMessage_Level::INFO
    String("WARN") => LogMessage_Level::WARN
    String("ERROR") => LogMessage_Level::ERROR
    String("FATAL") => LogMessage_Level::FATAL
    Number(0, ..) => LogMessage_Level::UNKNOWN
    Number(10, ..) => LogMessage_Level::DEBUG
    Number(20, ..) => LogMessage_Level::INFO
    Number(30, ..) => LogMessage_Level::WARN
    Number(40, ..) => LogMessage_Level::ERROR
    Number(50, ..) => LogMessage_Level::FATAL
    Number(value, ..) =>
      if value.trunc() == value {
        LogMessage_Level::Unknown(@lib.Enum(value.to_uint()))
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
pub impl ToJson for LogMessage_Level with fn to_json(self : LogMessage_Level) -> Json {
  match self {
    LogMessage_Level::UNKNOWN => "UNKNOWN"
    LogMessage_Level::DEBUG => "DEBUG"
    LogMessage_Level::INFO => "INFO"
    LogMessage_Level::WARN => "WARN"
    LogMessage_Level::ERROR => "ERROR"
    LogMessage_Level::FATAL => "FATAL"
    LogMessage_Level::Unknown(value) => Json(value.0)
  }
}

///|
#deprecated("Use `==` instead")
pub extend LogMessage_Level with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend LogMessage_Level with Eq::{not_equal}

///|
pub extend LogMessage_Level with Debug::{to_repr}

///|
pub extend LogMessage_Level with Default::{default}

///|
pub extend LogMessage_Level with @lib.Sized::{size_of}

///|
pub extend LogMessage_Level with ToJson::{to_json}

///|
pub extend LogMessage_Level with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct LogMessage {
  mut level : LogMessage_Level
  mut message : String
}

///|
pub impl @lib.Sized for LogMessage with fn size_of(self) {
  let mut size = 0U
  if self.level != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.level))
  }
  if self.message != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.message))
  }
  size
}

///|
pub impl Default for LogMessage with fn default() -> LogMessage {
  LogMessage::{ level: Default::default(), message: Default::default(), }
}

///|
#alias(new, deprecated)
pub fn LogMessage::LogMessage(
  level : LogMessage_Level,
  message : String,
) -> LogMessage {
  LogMessage::{ level, message, }
}

///|
pub impl @lib.Read for LogMessage with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> LogMessage raise {
  let msg : LogMessage = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) =>
        msg.level = reader |> @lib.read_enum() |> LogMessage_Level::from_enum
      (2, _) => msg.message = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for LogMessage with fn write(
  self : LogMessage,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.level != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_enum(self.level.to_enum())
  }
  if self.message != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.message)
  }
}

///|
pub impl ToJson for LogMessage with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.level != Default::default() {
    json["level"] = ToJson::to_json(self.level)
  }
  if self.message != Default::default() {
    json["message"] = ToJson::to_json(self.message)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for LogMessage with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> LogMessage raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for LogMessage"))
  }
  let message : LogMessage = Default::default()
  for key, value in obj {
    match (key, value) {
      ("level", value) => message.level = @json.from_json(value, path~)
      ("message", value) => message.message = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for LogMessage with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> LogMessage raise {
  let msg : LogMessage = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) =>
        msg.level = reader
          |> @lib.async_read_enum()
          |> LogMessage_Level::from_enum
      (2, _) => msg.message = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for LogMessage with fn write(
  self : LogMessage,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.level != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_enum(self.level.to_enum())
  }
  if self.message != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.message)
  }
}

///|
#deprecated("Use `==` instead")
pub extend LogMessage with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend LogMessage with Eq::{not_equal}

///|
pub extend LogMessage with Debug::{to_repr}

///|
pub extend LogMessage with Default::{default}

///|
pub extend LogMessage with @lib.Sized::{size_of}

///|
pub extend LogMessage with @lib.Read::{read, read_with_limit}

///|
pub extend LogMessage with @lib.Write::{write}

///|
pub extend LogMessage with ToJson::{to_json}

///|
pub extend LogMessage with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) enum SessionLog_SessionStatus {
  STATUS_UNSPECIFIED
  START
  STOP
  CHECKPOINT
  Unknown(@lib.Enum)
}

///|
pub fn SessionLog_SessionStatus::to_enum(
  self : SessionLog_SessionStatus,
) -> @lib.Enum {
  match self {
    SessionLog_SessionStatus::STATUS_UNSPECIFIED => 0
    SessionLog_SessionStatus::START => 1
    SessionLog_SessionStatus::STOP => 2
    SessionLog_SessionStatus::CHECKPOINT => 3
    SessionLog_SessionStatus::Unknown(value) => value
  }
}

///|
pub fn SessionLog_SessionStatus::from_enum(
  i : @lib.Enum,
) -> SessionLog_SessionStatus {
  match i.0 {
    0 => SessionLog_SessionStatus::STATUS_UNSPECIFIED
    1 => SessionLog_SessionStatus::START
    2 => SessionLog_SessionStatus::STOP
    3 => SessionLog_SessionStatus::CHECKPOINT
    _ => SessionLog_SessionStatus::Unknown(i)
  }
}

///|
pub impl Default for SessionLog_SessionStatus with fn default() -> SessionLog_SessionStatus {
  SessionLog_SessionStatus::STATUS_UNSPECIFIED
}

///|
pub impl @lib.Sized for SessionLog_SessionStatus with fn size_of(
  self : SessionLog_SessionStatus,
) {
  @lib.Sized::size_of(self.to_enum())
}

///|
pub impl @json.FromJson for SessionLog_SessionStatus with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> SessionLog_SessionStatus raise {
  match json {
    String("STATUS_UNSPECIFIED") => SessionLog_SessionStatus::STATUS_UNSPECIFIED
    String("START") => SessionLog_SessionStatus::START
    String("STOP") => SessionLog_SessionStatus::STOP
    String("CHECKPOINT") => SessionLog_SessionStatus::CHECKPOINT
    Number(0, ..) => SessionLog_SessionStatus::STATUS_UNSPECIFIED
    Number(1, ..) => SessionLog_SessionStatus::START
    Number(2, ..) => SessionLog_SessionStatus::STOP
    Number(3, ..) => SessionLog_SessionStatus::CHECKPOINT
    Number(value, ..) =>
      if value.trunc() == value {
        SessionLog_SessionStatus::Unknown(@lib.Enum(value.to_uint()))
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
pub impl ToJson for SessionLog_SessionStatus with fn to_json(
  self : SessionLog_SessionStatus,
) -> Json {
  match self {
    SessionLog_SessionStatus::STATUS_UNSPECIFIED => "STATUS_UNSPECIFIED"
    SessionLog_SessionStatus::START => "START"
    SessionLog_SessionStatus::STOP => "STOP"
    SessionLog_SessionStatus::CHECKPOINT => "CHECKPOINT"
    SessionLog_SessionStatus::Unknown(value) => Json(value.0)
  }
}

///|
#deprecated("Use `==` instead")
pub extend SessionLog_SessionStatus with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend SessionLog_SessionStatus with Eq::{not_equal}

///|
pub extend SessionLog_SessionStatus with Debug::{to_repr}

///|
pub extend SessionLog_SessionStatus with Default::{default}

///|
pub extend SessionLog_SessionStatus with @lib.Sized::{size_of}

///|
pub extend SessionLog_SessionStatus with ToJson::{to_json}

///|
pub extend SessionLog_SessionStatus with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct SessionLog {
  mut status : SessionLog_SessionStatus
  mut checkpoint_path : String
  mut msg : String
}

///|
pub impl @lib.Sized for SessionLog with fn size_of(self) {
  let mut size = 0U
  if self.status != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.status))
  }
  if self.checkpoint_path != Default::default() {
    size += @lib.size_of_length_delimited_field(
      2U,
      @lib.size_of(self.checkpoint_path),
    )
  }
  if self.msg != Default::default() {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(self.msg))
  }
  size
}

///|
pub impl Default for SessionLog with fn default() -> SessionLog {
  SessionLog::{
    status: Default::default(),
    checkpoint_path: Default::default(),
    msg: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn SessionLog::SessionLog(
  status : SessionLog_SessionStatus,
  checkpoint_path : String,
  msg : String,
) -> SessionLog {
  SessionLog::{ status, checkpoint_path, msg, }
}

///|
pub impl @lib.Read for SessionLog with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> SessionLog raise {
  let msg : SessionLog = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) =>
        msg.status = reader
          |> @lib.read_enum()
          |> SessionLog_SessionStatus::from_enum
      (2, _) => msg.checkpoint_path = reader |> @lib.read_string()
      (3, _) => msg.msg = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for SessionLog with fn write(
  self : SessionLog,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.status != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_enum(self.status.to_enum())
  }
  if self.checkpoint_path != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.checkpoint_path)
  }
  if self.msg != Default::default() {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_string(self.msg)
  }
}

///|
pub impl ToJson for SessionLog with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.status != Default::default() {
    json["status"] = ToJson::to_json(self.status)
  }
  if self.checkpoint_path != Default::default() {
    json["checkpointPath"] = ToJson::to_json(self.checkpoint_path)
  }
  if self.msg != Default::default() {
    json["msg"] = ToJson::to_json(self.msg)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for SessionLog with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> SessionLog raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for SessionLog"))
  }
  let message : SessionLog = Default::default()
  for key, value in obj {
    match (key, value) {
      ("status", value) => message.status = @json.from_json(value, path~)
      ("checkpointPath", value) =>
        message.checkpoint_path = @json.from_json(value, path~)
      ("msg", value) => message.msg = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for SessionLog with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> SessionLog raise {
  let msg : SessionLog = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) =>
        msg.status = reader
          |> @lib.async_read_enum()
          |> SessionLog_SessionStatus::from_enum
      (2, _) => msg.checkpoint_path = reader |> @lib.async_read_string()
      (3, _) => msg.msg = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for SessionLog with fn write(
  self : SessionLog,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.status != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_enum(self.status.to_enum())
  }
  if self.checkpoint_path != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.checkpoint_path)
  }
  if self.msg != Default::default() {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_string(self.msg)
  }
}

///|
#deprecated("Use `==` instead")
pub extend SessionLog with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend SessionLog with Eq::{not_equal}

///|
pub extend SessionLog with Debug::{to_repr}

///|
pub extend SessionLog with Default::{default}

///|
pub extend SessionLog with @lib.Sized::{size_of}

///|
pub extend SessionLog with @lib.Read::{read, read_with_limit}

///|
pub extend SessionLog with @lib.Write::{write}

///|
pub extend SessionLog with ToJson::{to_json}

///|
pub extend SessionLog with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct TaggedRunMetadata {
  mut tag : String
  mut run_metadata : Bytes
}

///|
pub impl @lib.Sized for TaggedRunMetadata with fn size_of(self) {
  let mut size = 0U
  if self.tag != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.tag))
  }
  if self.run_metadata != Default::default() {
    size += @lib.size_of_length_delimited_field(
      2U,
      @lib.size_of(self.run_metadata),
    )
  }
  size
}

///|
pub impl Default for TaggedRunMetadata with fn default() -> TaggedRunMetadata {
  TaggedRunMetadata::{
    tag: Default::default(),
    run_metadata: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn TaggedRunMetadata::TaggedRunMetadata(
  tag : String,
  run_metadata : Bytes,
) -> TaggedRunMetadata {
  TaggedRunMetadata::{ tag, run_metadata, }
}

///|
pub impl @lib.Read for TaggedRunMetadata with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> TaggedRunMetadata raise {
  let msg : TaggedRunMetadata = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.tag = reader |> @lib.read_string()
      (2, _) => msg.run_metadata = reader |> @lib.read_bytes()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for TaggedRunMetadata with fn write(
  self : TaggedRunMetadata,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.tag != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.tag)
  }
  if self.run_metadata != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_bytes(self.run_metadata)
  }
}

///|
pub impl ToJson for TaggedRunMetadata with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.tag != Default::default() {
    json["tag"] = ToJson::to_json(self.tag)
  }
  if self.run_metadata != Default::default() {
    json["runMetadata"] = Json(@lib.base64_encode(self.run_metadata))
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for TaggedRunMetadata with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> TaggedRunMetadata raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for TaggedRunMetadata"),
    )
  }
  let message : TaggedRunMetadata = Default::default()
  for key, value in obj {
    match (key, value) {
      ("tag", value) => message.tag = @json.from_json(value, path~)
      ("runMetadata", String(value)) =>
        message.run_metadata = @lib.base64_decode(value) catch {
          _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding"))
        }
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for TaggedRunMetadata with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> TaggedRunMetadata raise {
  let msg : TaggedRunMetadata = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.tag = reader |> @lib.async_read_string()
      (2, _) => msg.run_metadata = reader |> @lib.async_read_bytes()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for TaggedRunMetadata with fn write(
  self : TaggedRunMetadata,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.tag != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.tag)
  }
  if self.run_metadata != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_bytes(self.run_metadata)
  }
}

///|
#deprecated("Use `==` instead")
pub extend TaggedRunMetadata with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend TaggedRunMetadata with Eq::{not_equal}

///|
pub extend TaggedRunMetadata with Debug::{to_repr}

///|
pub extend TaggedRunMetadata with Default::{default}

///|
pub extend TaggedRunMetadata with @lib.Sized::{size_of}

///|
pub extend TaggedRunMetadata with @lib.Read::{read, read_with_limit}

///|
pub extend TaggedRunMetadata with @lib.Write::{write}

///|
pub extend TaggedRunMetadata with ToJson::{to_json}

///|
pub extend TaggedRunMetadata with @json.FromJson::{from_json}
