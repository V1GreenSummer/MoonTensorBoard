// Generated from tensorboardX/proto/node_def.proto by protoc-gen-mbt 0.3.0.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct NodeDef_AttrEntry {
  mut key : String
  mut value : AttrValue
}

///|
pub impl @lib.Sized for NodeDef_AttrEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  size
}

///|
pub impl Default for NodeDef_AttrEntry with fn default() -> NodeDef_AttrEntry {
  NodeDef_AttrEntry::{ key: Default::default(), value: Default::default(), }
}

///|
#alias(new, deprecated)
pub fn NodeDef_AttrEntry::NodeDef_AttrEntry(
  key : String,
  value : AttrValue,
) -> NodeDef_AttrEntry {
  NodeDef_AttrEntry::{ key, value, }
}

///|
pub impl @lib.Read for NodeDef_AttrEntry with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> NodeDef_AttrEntry raise {
  let msg : NodeDef_AttrEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.read_message() : AttrValue)
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for NodeDef_AttrEntry with fn write(
  self : NodeDef_AttrEntry,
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
pub impl ToJson for NodeDef_AttrEntry with fn to_json(self) {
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
pub impl @json.FromJson for NodeDef_AttrEntry with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> NodeDef_AttrEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for NodeDef_AttrEntry"),
    )
  }
  let message : NodeDef_AttrEntry = Default::default()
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
pub impl @lib.AsyncRead for NodeDef_AttrEntry with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> NodeDef_AttrEntry raise {
  let msg : NodeDef_AttrEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.async_read_message() : AttrValue)
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for NodeDef_AttrEntry with fn write(
  self : NodeDef_AttrEntry,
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
pub extend NodeDef_AttrEntry with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend NodeDef_AttrEntry with Eq::{not_equal}

///|
pub extend NodeDef_AttrEntry with Debug::{to_repr}

///|
pub extend NodeDef_AttrEntry with Default::{default}

///|
pub extend NodeDef_AttrEntry with @lib.Sized::{size_of}

///|
pub extend NodeDef_AttrEntry with @lib.Read::{read, read_with_limit}

///|
pub extend NodeDef_AttrEntry with @lib.Write::{write}

///|
pub extend NodeDef_AttrEntry with ToJson::{to_json}

///|
pub extend NodeDef_AttrEntry with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct NodeDef {
  mut name : String
  mut op : String
  mut input : Array[String]
  mut device : String
  mut attr : Map[String, AttrValue]
}

///|
pub impl @lib.Sized for NodeDef with fn size_of(self) {
  let mut size = 0U
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.name))
  }
  if self.op != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.op))
  }
  for s in self.input {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(s))
  }
  if self.device != Default::default() {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(self.device))
  }
  for k, v in self.attr {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(5U, key_size + value_size)
  }
  size
}

///|
pub impl Default for NodeDef with fn default() -> NodeDef {
  NodeDef::{
    name: Default::default(),
    op: Default::default(),
    input: [],
    device: Default::default(),
    attr: {},
  }
}

///|
#alias(new, deprecated)
pub fn NodeDef::NodeDef(
  name : String,
  op : String,
  input : Array[String],
  device : String,
  attr : Map[String, AttrValue],
) -> NodeDef {
  NodeDef::{ name, op, input, device, attr, }
}

///|
pub impl @lib.Read for NodeDef with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> NodeDef raise {
  let msg : NodeDef = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.read_string()
      (2, _) => msg.op = reader |> @lib.read_string()
      (3, _) => msg.input.push(reader |> @lib.read_string())
      (4, _) => msg.device = reader |> @lib.read_string()
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let { key, value, } = (reader |> @lib.read_message() : NodeDef_AttrEntry)
        msg.attr[key] = value
      }
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for NodeDef with fn write(
  self : NodeDef,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.name)
  }
  if self.op != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.op)
  }
  for item in self.input {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_string(item)
  }
  if self.device != Default::default() {
    writer |> @lib.write_varint(34UL)
    writer |> @lib.write_string(self.device)
  }
  let keys = self.attr.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.attr.get(k).unwrap()
    writer |> @lib.write_varint(42UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(v)
  }
}

///|
pub impl ToJson for NodeDef with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.name != Default::default() {
    json["name"] = ToJson::to_json(self.name)
  }
  if self.op != Default::default() {
    json["op"] = ToJson::to_json(self.op)
  }
  if self.input != Default::default() {
    json["input"] = ToJson::to_json(self.input)
  }
  if self.device != Default::default() {
    json["device"] = ToJson::to_json(self.device)
  }
  if self.attr != Default::default() {
    json["attr"] = ToJson::to_json(self.attr)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for NodeDef with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> NodeDef raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for NodeDef"))
  }
  let message : NodeDef = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = @json.from_json(value, path~)
      ("op", value) => message.op = @json.from_json(value, path~)
      ("input", Array(value)) =>
        message.input = value.map(v => @json.from_json(v, path~))
      ("device", value) => message.device = @json.from_json(value, path~)
      ("attr", _) => message.attr = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for NodeDef with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> NodeDef raise {
  let msg : NodeDef = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.async_read_string()
      (2, _) => msg.op = reader |> @lib.async_read_string()
      (3, _) => msg.input.push(reader |> @lib.async_read_string())
      (4, _) => msg.device = reader |> @lib.async_read_string()
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let { key, value, } = (
          reader |> @lib.async_read_message() : NodeDef_AttrEntry)
        msg.attr[key] = value
      }
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for NodeDef with fn write(
  self : NodeDef,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.name)
  }
  if self.op != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.op)
  }
  for item in self.input {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_string(item)
  }
  if self.device != Default::default() {
    writer |> @lib.async_write_varint(34UL)
    writer |> @lib.async_write_string(self.device)
  }
  let keys = self.attr.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.attr.get(k).unwrap()
    writer |> @lib.async_write_varint(42UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(v)
  }
}

///|
#deprecated("Use `==` instead")
pub extend NodeDef with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend NodeDef with Eq::{not_equal}

///|
pub extend NodeDef with Debug::{to_repr}

///|
pub extend NodeDef with Default::{default}

///|
pub extend NodeDef with @lib.Sized::{size_of}

///|
pub extend NodeDef with @lib.Read::{read, read_with_limit}

///|
pub extend NodeDef with @lib.Write::{write}

///|
pub extend NodeDef with ToJson::{to_json}

///|
pub extend NodeDef with @json.FromJson::{from_json}
