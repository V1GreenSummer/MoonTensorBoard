// Generated from tensorboardX/proto/versions.proto by protoc-gen-mbt 0.3.0.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct VersionDef {
  mut producer : Int32
  mut min_consumer : Int32
  mut bad_consumers : Array[Int32]
}

///|
pub impl @lib.Sized for VersionDef with fn size_of(self) {
  let mut size = 0U
  if self.producer != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.producer))
  }
  if self.min_consumer != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.min_consumer))
  }
  if !self.bad_consumers.is_empty() {
    size += @lib.size_of_length_delimited_field(
      3U,
      self.bad_consumers.iter().map(@lib.size_of).fold(init=0U, UInt32::add),
    )
  }
  size
}

///|
pub impl Default for VersionDef with fn default() -> VersionDef {
  VersionDef::{
    producer: Default::default(),
    min_consumer: Default::default(),
    bad_consumers: [],
  }
}

///|
#alias(new, deprecated)
pub fn VersionDef::VersionDef(
  producer : Int32,
  min_consumer : Int32,
  bad_consumers : Array[Int32],
) -> VersionDef {
  VersionDef::{ producer, min_consumer, bad_consumers, }
}

///|
pub impl @lib.Read for VersionDef with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> VersionDef raise {
  let msg : VersionDef = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.producer = reader |> @lib.read_int32()
      (2, _) => msg.min_consumer = reader |> @lib.read_int32()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.bad_consumers.push_iter(
          (reader |> @lib.read_packed(@lib.read_int32, None)).iter(),
        )
      (3, @lib.WIRE_TYPE_VARINT) =>
        msg.bad_consumers.push(reader |> @lib.read_int32())
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for VersionDef with fn write(
  self : VersionDef,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.producer != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_int32(self.producer)
  }
  if self.min_consumer != Default::default() {
    writer |> @lib.write_varint(16UL)
    writer |> @lib.write_int32(self.min_consumer)
  }
  if !self.bad_consumers.is_empty() {
    writer |> @lib.write_varint(26UL)
    let size = self.bad_consumers
      .iter()
      .map(@lib.size_of)
      .fold(init=0U, UInt32::add)
    writer |> @lib.write_uint32(size)
    for item in self.bad_consumers {
      writer |> @lib.write_int32(item)
    }
  }
}

///|
pub impl ToJson for VersionDef with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.producer != Default::default() {
    json["producer"] = ToJson::to_json(self.producer)
  }
  if self.min_consumer != Default::default() {
    json["minConsumer"] = ToJson::to_json(self.min_consumer)
  }
  if self.bad_consumers != Default::default() {
    json["badConsumers"] = ToJson::to_json(self.bad_consumers)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for VersionDef with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> VersionDef raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for VersionDef"))
  }
  let message : VersionDef = Default::default()
  for key, value in obj {
    match (key, value) {
      ("producer", value) => message.producer = @json.from_json(value, path~)
      ("minConsumer", value) =>
        message.min_consumer = @json.from_json(value, path~)
      ("badConsumers", Array(value)) =>
        message.bad_consumers = value.map(v => @json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for VersionDef with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> VersionDef raise {
  let msg : VersionDef = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.producer = reader |> @lib.async_read_int32()
      (2, _) => msg.min_consumer = reader |> @lib.async_read_int32()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.bad_consumers.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_int32, None)).iter(),
        )
      (3, @lib.WIRE_TYPE_VARINT) =>
        msg.bad_consumers.push(reader |> @lib.async_read_int32())
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for VersionDef with fn write(
  self : VersionDef,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.producer != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_int32(self.producer)
  }
  if self.min_consumer != Default::default() {
    writer |> @lib.async_write_varint(16UL)
    writer |> @lib.async_write_int32(self.min_consumer)
  }
  if !self.bad_consumers.is_empty() {
    writer |> @lib.async_write_varint(26UL)
    let size = self.bad_consumers
      .iter()
      .map(@lib.size_of)
      .fold(init=0U, UInt32::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.bad_consumers {
      writer |> @lib.async_write_int32(item)
    }
  }
}

///|
#deprecated("Use `==` instead")
pub extend VersionDef with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend VersionDef with Eq::{not_equal}

///|
pub extend VersionDef with Debug::{to_repr}

///|
pub extend VersionDef with Default::{default}

///|
pub extend VersionDef with @lib.Sized::{size_of}

///|
pub extend VersionDef with @lib.Read::{read, read_with_limit}

///|
pub extend VersionDef with @lib.Write::{write}

///|
pub extend VersionDef with ToJson::{to_json}

///|
pub extend VersionDef with @json.FromJson::{from_json}
