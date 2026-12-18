// Generated from tensorboardX/proto/plugin_mesh.proto by protoc-gen-mbt 0.3.0.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) enum MeshPluginData_ContentType {
  UNDEFINED
  VERTEX
  FACE
  COLOR
  Unknown(@lib.Enum)
}

///|
pub fn MeshPluginData_ContentType::to_enum(
  self : MeshPluginData_ContentType,
) -> @lib.Enum {
  match self {
    MeshPluginData_ContentType::UNDEFINED => 0
    MeshPluginData_ContentType::VERTEX => 1
    MeshPluginData_ContentType::FACE => 2
    MeshPluginData_ContentType::COLOR => 3
    MeshPluginData_ContentType::Unknown(value) => value
  }
}

///|
pub fn MeshPluginData_ContentType::from_enum(
  i : @lib.Enum,
) -> MeshPluginData_ContentType {
  match i.0 {
    0 => MeshPluginData_ContentType::UNDEFINED
    1 => MeshPluginData_ContentType::VERTEX
    2 => MeshPluginData_ContentType::FACE
    3 => MeshPluginData_ContentType::COLOR
    _ => MeshPluginData_ContentType::Unknown(i)
  }
}

///|
pub impl Default for MeshPluginData_ContentType with fn default() -> MeshPluginData_ContentType {
  MeshPluginData_ContentType::UNDEFINED
}

///|
pub impl @lib.Sized for MeshPluginData_ContentType with fn size_of(
  self : MeshPluginData_ContentType,
) {
  @lib.Sized::size_of(self.to_enum())
}

///|
pub impl @json.FromJson for MeshPluginData_ContentType with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> MeshPluginData_ContentType raise {
  match json {
    String("UNDEFINED") => MeshPluginData_ContentType::UNDEFINED
    String("VERTEX") => MeshPluginData_ContentType::VERTEX
    String("FACE") => MeshPluginData_ContentType::FACE
    String("COLOR") => MeshPluginData_ContentType::COLOR
    Number(0, ..) => MeshPluginData_ContentType::UNDEFINED
    Number(1, ..) => MeshPluginData_ContentType::VERTEX
    Number(2, ..) => MeshPluginData_ContentType::FACE
    Number(3, ..) => MeshPluginData_ContentType::COLOR
    Number(value, ..) =>
      if value.trunc() == value {
        MeshPluginData_ContentType::Unknown(@lib.Enum(value.to_uint()))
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
pub impl ToJson for MeshPluginData_ContentType with fn to_json(
  self : MeshPluginData_ContentType,
) -> Json {
  match self {
    MeshPluginData_ContentType::UNDEFINED => "UNDEFINED"
    MeshPluginData_ContentType::VERTEX => "VERTEX"
    MeshPluginData_ContentType::FACE => "FACE"
    MeshPluginData_ContentType::COLOR => "COLOR"
    MeshPluginData_ContentType::Unknown(value) => Json(value.0)
  }
}

///|
#deprecated("Use `==` instead")
pub extend MeshPluginData_ContentType with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend MeshPluginData_ContentType with Eq::{not_equal}

///|
pub extend MeshPluginData_ContentType with Debug::{to_repr}

///|
pub extend MeshPluginData_ContentType with Default::{default}

///|
pub extend MeshPluginData_ContentType with @lib.Sized::{size_of}

///|
pub extend MeshPluginData_ContentType with ToJson::{to_json}

///|
pub extend MeshPluginData_ContentType with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct MeshPluginData {
  mut version : Int32
  mut name : String
  mut content_type : MeshPluginData_ContentType
  mut json_config : String
  mut shape : Array[Int32]
}

///|
pub impl @lib.Sized for MeshPluginData with fn size_of(self) {
  let mut size = 0U
  if self.version != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.version))
  }
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.name))
  }
  if self.content_type != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.content_type))
  }
  if self.json_config != Default::default() {
    size += @lib.size_of_length_delimited_field(
      5U,
      @lib.size_of(self.json_config),
    )
  }
  if !self.shape.is_empty() {
    size += @lib.size_of_length_delimited_field(
      6U,
      self.shape.iter().map(@lib.size_of).fold(init=0U, UInt32::add),
    )
  }
  size
}

///|
pub impl Default for MeshPluginData with fn default() -> MeshPluginData {
  MeshPluginData::{
    version: Default::default(),
    name: Default::default(),
    content_type: Default::default(),
    json_config: Default::default(),
    shape: [],
  }
}

///|
#alias(new, deprecated)
pub fn MeshPluginData::MeshPluginData(
  version : Int32,
  name : String,
  content_type : MeshPluginData_ContentType,
  json_config : String,
  shape : Array[Int32],
) -> MeshPluginData {
  MeshPluginData::{ version, name, content_type, json_config, shape, }
}

///|
pub impl @lib.Read for MeshPluginData with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> MeshPluginData raise {
  let msg : MeshPluginData = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.read_int32()
      (2, _) => msg.name = reader |> @lib.read_string()
      (3, _) =>
        msg.content_type = reader
          |> @lib.read_enum()
          |> MeshPluginData_ContentType::from_enum
      (5, _) => msg.json_config = reader |> @lib.read_string()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.shape.push_iter(
          (reader |> @lib.read_packed(@lib.read_int32, None)).iter(),
        )
      (6, @lib.WIRE_TYPE_VARINT) => msg.shape.push(reader |> @lib.read_int32())
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for MeshPluginData with fn write(
  self : MeshPluginData,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.version != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_int32(self.version)
  }
  if self.name != Default::default() {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(self.name)
  }
  if self.content_type != Default::default() {
    writer |> @lib.write_varint(24UL)
    writer |> @lib.write_enum(self.content_type.to_enum())
  }
  if self.json_config != Default::default() {
    writer |> @lib.write_varint(42UL)
    writer |> @lib.write_string(self.json_config)
  }
  if !self.shape.is_empty() {
    writer |> @lib.write_varint(50UL)
    let size = self.shape.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.write_uint32(size)
    for item in self.shape {
      writer |> @lib.write_int32(item)
    }
  }
}

///|
pub impl ToJson for MeshPluginData with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.version != Default::default() {
    json["version"] = ToJson::to_json(self.version)
  }
  if self.name != Default::default() {
    json["name"] = ToJson::to_json(self.name)
  }
  if self.content_type != Default::default() {
    json["contentType"] = ToJson::to_json(self.content_type)
  }
  if self.json_config != Default::default() {
    json["jsonConfig"] = ToJson::to_json(self.json_config)
  }
  if self.shape != Default::default() {
    json["shape"] = ToJson::to_json(self.shape)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for MeshPluginData with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> MeshPluginData raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for MeshPluginData"))
  }
  let message : MeshPluginData = Default::default()
  for key, value in obj {
    match (key, value) {
      ("version", value) => message.version = @json.from_json(value, path~)
      ("name", value) => message.name = @json.from_json(value, path~)
      ("contentType", value) =>
        message.content_type = @json.from_json(value, path~)
      ("jsonConfig", value) =>
        message.json_config = @json.from_json(value, path~)
      ("shape", Array(value)) =>
        message.shape = value.map(v => @json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for MeshPluginData with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> MeshPluginData raise {
  let msg : MeshPluginData = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.async_read_int32()
      (2, _) => msg.name = reader |> @lib.async_read_string()
      (3, _) =>
        msg.content_type = reader
          |> @lib.async_read_enum()
          |> MeshPluginData_ContentType::from_enum
      (5, _) => msg.json_config = reader |> @lib.async_read_string()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.shape.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_int32, None)).iter(),
        )
      (6, @lib.WIRE_TYPE_VARINT) =>
        msg.shape.push(reader |> @lib.async_read_int32())
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for MeshPluginData with fn write(
  self : MeshPluginData,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.version != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_int32(self.version)
  }
  if self.name != Default::default() {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(self.name)
  }
  if self.content_type != Default::default() {
    writer |> @lib.async_write_varint(24UL)
    writer |> @lib.async_write_enum(self.content_type.to_enum())
  }
  if self.json_config != Default::default() {
    writer |> @lib.async_write_varint(42UL)
    writer |> @lib.async_write_string(self.json_config)
  }
  if !self.shape.is_empty() {
    writer |> @lib.async_write_varint(50UL)
    let size = self.shape.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.shape {
      writer |> @lib.async_write_int32(item)
    }
  }
}

///|
#deprecated("Use `==` instead")
pub extend MeshPluginData with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend MeshPluginData with Eq::{not_equal}

///|
pub extend MeshPluginData with Debug::{to_repr}

///|
pub extend MeshPluginData with Default::{default}

///|
pub extend MeshPluginData with @lib.Sized::{size_of}

///|
pub extend MeshPluginData with @lib.Read::{read, read_with_limit}

///|
pub extend MeshPluginData with @lib.Write::{write}

///|
pub extend MeshPluginData with ToJson::{to_json}

///|
pub extend MeshPluginData with @json.FromJson::{from_json}
