// Generated from tensorboardX/proto/attr_value.proto by protoc-gen-mbt 0.3.0.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct AttrValue_ListValue {
  mut s : Array[Bytes]
  mut i : Array[Int64]
  mut f : Array[Float]
  mut b : Array[Bool]
  mut type_ : Array[DataType]
  mut shape : Array[TensorShapeProto]
  mut tensor : Array[TensorProto]
  mut func : Array[NameAttrList]
}

///|
pub impl @lib.Sized for AttrValue_ListValue with fn size_of(self) {
  let mut size = 0U
  for s in self.s {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  if !self.i.is_empty() {
    size += @lib.size_of_length_delimited_field(
      3U,
      self.i.iter().map(@lib.size_of).fold(init=0U, UInt32::add),
    )
  }
  if !self.f.is_empty() {
    size += @lib.size_of_length_delimited_field(
      4U,
      self.f.length().reinterpret_as_uint() * 4,
    )
  }
  if !self.b.is_empty() {
    size += @lib.size_of_length_delimited_field(
      5U,
      self.b.iter().map(@lib.size_of).fold(init=0U, UInt32::add),
    )
  }
  if !self.type_.is_empty() {
    size += @lib.size_of_length_delimited_field(
      6U,
      self.type_.iter().map(@lib.size_of).fold(init=0U, UInt32::add),
    )
  }
  for s in self.shape {
    size += @lib.size_of_length_delimited_field(7U, @lib.size_of(s))
  }
  for s in self.tensor {
    size += @lib.size_of_length_delimited_field(8U, @lib.size_of(s))
  }
  for s in self.func {
    size += @lib.size_of_length_delimited_field(9U, @lib.size_of(s))
  }
  size
}

///|
pub impl Default for AttrValue_ListValue with fn default() -> AttrValue_ListValue {
  AttrValue_ListValue::{
    s: [],
    i: [],
    f: [],
    b: [],
    type_: [],
    shape: [],
    tensor: [],
    func: [],
  }
}

///|
#alias(new, deprecated)
pub fn AttrValue_ListValue::AttrValue_ListValue(
  s : Array[Bytes],
  i : Array[Int64],
  f : Array[Float],
  b : Array[Bool],
  type_ : Array[DataType],
  shape : Array[TensorShapeProto],
  tensor : Array[TensorProto],
  func : Array[NameAttrList],
) -> AttrValue_ListValue {
  AttrValue_ListValue::{ s, i, f, b, type_, shape, tensor, func, }
}

///|
pub impl @lib.Read for AttrValue_ListValue with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> AttrValue_ListValue raise {
  let msg : AttrValue_ListValue = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) => msg.s.push(reader |> @lib.read_bytes())
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.i.push_iter(
          (reader |> @lib.read_packed(@lib.read_int64, None)).iter(),
        )
      (3, @lib.WIRE_TYPE_VARINT) => msg.i.push(reader |> @lib.read_int64())
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.f.push_iter(
          (reader |> @lib.read_packed(@lib.read_float, Some(4))).iter(),
        )
      (4, @lib.WIRE_TYPE_FIXED32) => msg.f.push(reader |> @lib.read_float())
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.b.push_iter(
          (reader |> @lib.read_packed(@lib.read_bool, None)).iter(),
        )
      (5, @lib.WIRE_TYPE_VARINT) => msg.b.push(reader |> @lib.read_bool())
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let packed = reader |> @lib.read_packed(@lib.read_enum, None)
        for item in packed {
          msg.type_.push(DataType::from_enum(item))
        }
      }
      (6, @lib.WIRE_TYPE_VARINT) =>
        msg.type_.push(reader |> @lib.read_enum() |> DataType::from_enum)
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.shape.push((reader |> @lib.read_message() : TensorShapeProto))
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.tensor.push((reader |> @lib.read_message() : TensorProto))
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.func.push((reader |> @lib.read_message() : NameAttrList))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for AttrValue_ListValue with fn write(
  self : AttrValue_ListValue,
  writer : &@lib.Writer,
) -> Unit raise {
  for item in self.s {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_bytes(item)
  }
  if !self.i.is_empty() {
    writer |> @lib.write_varint(26UL)
    let size = self.i.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.write_uint32(size)
    for item in self.i {
      writer |> @lib.write_int64(item)
    }
  }
  if !self.f.is_empty() {
    writer |> @lib.write_varint(34UL)
    let size = self.f.length().reinterpret_as_uint() * 4
    writer |> @lib.write_uint32(size)
    for item in self.f {
      writer |> @lib.write_float(item)
    }
  }
  if !self.b.is_empty() {
    writer |> @lib.write_varint(42UL)
    let size = self.b.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.write_uint32(size)
    for item in self.b {
      writer |> @lib.write_bool(item)
    }
  }
  if !self.type_.is_empty() {
    writer |> @lib.write_varint(50UL)
    let size = self.type_.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.write_uint32(size)
    for item in self.type_ {
      writer |> @lib.write_enum(item.to_enum())
    }
  }
  for item in self.shape {
    writer |> @lib.write_varint(58UL)
    writer |> @lib.write_message(item)
  }
  for item in self.tensor {
    writer |> @lib.write_varint(66UL)
    writer |> @lib.write_message(item)
  }
  for item in self.func {
    writer |> @lib.write_varint(74UL)
    writer |> @lib.write_message(item)
  }
}

///|
pub impl ToJson for AttrValue_ListValue with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.s != Default::default() {
    json["s"] = Json(self.s.map(@lib.base64_encode))
  }
  if self.i != Default::default() {
    json["i"] = ToJson::to_json(self.i)
  }
  if self.f != Default::default() {
    json["f"] = ToJson::to_json(self.f)
  }
  if self.b != Default::default() {
    json["b"] = ToJson::to_json(self.b)
  }
  if self.type_ != Default::default() {
    json["type"] = ToJson::to_json(self.type_)
  }
  if self.shape != Default::default() {
    json["shape"] = ToJson::to_json(self.shape)
  }
  if self.tensor != Default::default() {
    json["tensor"] = ToJson::to_json(self.tensor)
  }
  if self.func != Default::default() {
    json["func"] = ToJson::to_json(self.func)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for AttrValue_ListValue with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> AttrValue_ListValue raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for AttrValue_ListValue"),
    )
  }
  let message : AttrValue_ListValue = Default::default()
  for key, value in obj {
    match (key, value) {
      ("s", Array(value)) =>
        message.s = value.map(v => @json.from_json(v, path~))
      ("i", Array(value)) =>
        message.i = value.map(v => @json.from_json(v, path~))
      ("f", Array(value)) =>
        message.f = value.map(v => Float::from_double(@json.from_json(v, path~)))
      ("b", Array(value)) =>
        message.b = value.map(v => @json.from_json(v, path~))
      ("type", Array(value)) =>
        message.type_ = value.map(v => @json.from_json(v, path~))
      ("shape", Array(value)) =>
        message.shape = value.map(v => @json.from_json(v, path~))
      ("tensor", Array(value)) =>
        message.tensor = value.map(v => @json.from_json(v, path~))
      ("func", Array(value)) =>
        message.func = value.map(v => @json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for AttrValue_ListValue with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> AttrValue_ListValue raise {
  let msg : AttrValue_ListValue = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) => msg.s.push(reader |> @lib.async_read_bytes())
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.i.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_int64, None)).iter(),
        )
      (3, @lib.WIRE_TYPE_VARINT) =>
        msg.i.push(reader |> @lib.async_read_int64())
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.f.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_float, Some(4))).iter(),
        )
      (4, @lib.WIRE_TYPE_FIXED32) =>
        msg.f.push(reader |> @lib.async_read_float())
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.b.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_bool, None)).iter(),
        )
      (5, @lib.WIRE_TYPE_VARINT) => msg.b.push(reader |> @lib.async_read_bool())
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let packed = reader
          |> @lib.async_read_packed(@lib.async_read_enum, None)
        for item in packed {
          msg.type_.push(DataType::from_enum(item))
        }
      }
      (6, @lib.WIRE_TYPE_VARINT) =>
        msg.type_.push(reader |> @lib.async_read_enum() |> DataType::from_enum)
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.shape.push((reader |> @lib.async_read_message() : TensorShapeProto))
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.tensor.push((reader |> @lib.async_read_message() : TensorProto))
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.func.push((reader |> @lib.async_read_message() : NameAttrList))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for AttrValue_ListValue with fn write(
  self : AttrValue_ListValue,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  for item in self.s {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_bytes(item)
  }
  if !self.i.is_empty() {
    writer |> @lib.async_write_varint(26UL)
    let size = self.i.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.i {
      writer |> @lib.async_write_int64(item)
    }
  }
  if !self.f.is_empty() {
    writer |> @lib.async_write_varint(34UL)
    let size = self.f.length().reinterpret_as_uint() * 4
    writer |> @lib.async_write_uint32(size)
    for item in self.f {
      writer |> @lib.async_write_float(item)
    }
  }
  if !self.b.is_empty() {
    writer |> @lib.async_write_varint(42UL)
    let size = self.b.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.b {
      writer |> @lib.async_write_bool(item)
    }
  }
  if !self.type_.is_empty() {
    writer |> @lib.async_write_varint(50UL)
    let size = self.type_.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.type_ {
      writer |> @lib.async_write_enum(item.to_enum())
    }
  }
  for item in self.shape {
    writer |> @lib.async_write_varint(58UL)
    writer |> @lib.async_write_message(item)
  }
  for item in self.tensor {
    writer |> @lib.async_write_varint(66UL)
    writer |> @lib.async_write_message(item)
  }
  for item in self.func {
    writer |> @lib.async_write_varint(74UL)
    writer |> @lib.async_write_message(item)
  }
}

///|
#deprecated("Use `==` instead")
pub extend AttrValue_ListValue with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend AttrValue_ListValue with Eq::{not_equal}

///|
pub extend AttrValue_ListValue with Debug::{to_repr}

///|
pub extend AttrValue_ListValue with Default::{default}

///|
pub extend AttrValue_ListValue with @lib.Sized::{size_of}

///|
pub extend AttrValue_ListValue with @lib.Read::{read, read_with_limit}

///|
pub extend AttrValue_ListValue with @lib.Write::{write}

///|
pub extend AttrValue_ListValue with ToJson::{to_json}

///|
pub extend AttrValue_ListValue with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct AttrValue {
  mut value : AttrValue_Value
}

///|
#derive(Eq, Debug)
pub(all) enum AttrValue_Value {
  S(Bytes)
  I(Int64)
  F(Float)
  B(Bool)
  Type(DataType)
  Shape(TensorShapeProto)
  Tensor(TensorProto)
  List(AttrValue_ListValue)
  Func(NameAttrList)
  Placeholder(String)
  NotSet
}

///|
pub impl Default for AttrValue_Value with fn default() -> AttrValue_Value {
  NotSet
}

///|
pub impl @json.FromJson for AttrValue_Value with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> AttrValue_Value raise {
  try AttrValue_Value::S(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try AttrValue_Value::I(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try AttrValue_Value::F(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try AttrValue_Value::B(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try AttrValue_Value::Type(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try AttrValue_Value::Shape(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try AttrValue_Value::Tensor(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try AttrValue_Value::List(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try AttrValue_Value::Func(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  try AttrValue_Value::Placeholder(json |> @json.from_json(path~)) catch {
    _ => ()
  } noraise {
    v => return v
  }
  AttrValue_Value::NotSet
}

///|
pub impl ToJson for AttrValue_Value with fn to_json(self : AttrValue_Value) -> Json {
  match self {
    AttrValue_Value::S(v) => ToJson::to_json(v)
    AttrValue_Value::I(v) => ToJson::to_json(v)
    AttrValue_Value::F(v) => ToJson::to_json(v)
    AttrValue_Value::B(v) => ToJson::to_json(v)
    AttrValue_Value::Type(v) => ToJson::to_json(v)
    AttrValue_Value::Shape(v) => ToJson::to_json(v)
    AttrValue_Value::Tensor(v) => ToJson::to_json(v)
    AttrValue_Value::List(v) => ToJson::to_json(v)
    AttrValue_Value::Func(v) => ToJson::to_json(v)
    AttrValue_Value::Placeholder(v) => ToJson::to_json(v)
    AttrValue_Value::NotSet => Json::null()
  }
}

///|
#deprecated("Use `==` instead")
pub extend AttrValue_Value with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend AttrValue_Value with Eq::{not_equal}

///|
pub extend AttrValue_Value with Debug::{to_repr}

///|
pub extend AttrValue_Value with Default::{default}

///|
pub extend AttrValue_Value with ToJson::{to_json}

///|
pub extend AttrValue_Value with @json.FromJson::{from_json}

///|
pub impl @lib.Sized for AttrValue with fn size_of(self) {
  let mut size = 0U
  match self.value {
    S(v) => size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    I(v) => size += @lib.size_of_field(3U, @lib.size_of(v))
    F(_) => size += @lib.size_of_field(4U, 4U)
    B(v) => size += @lib.size_of_field(5U, @lib.size_of(v))
    Type(v) => size += @lib.size_of_field(6U, @lib.size_of(v))
    Shape(v) => size += @lib.size_of_length_delimited_field(7U, @lib.size_of(v))
    Tensor(v) =>
      size += @lib.size_of_length_delimited_field(8U, @lib.size_of(v))
    List(v) => size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
    Func(v) => size += @lib.size_of_length_delimited_field(10U, @lib.size_of(v))
    Placeholder(v) =>
      size += @lib.size_of_length_delimited_field(9U, @lib.size_of(v))
    NotSet => ()
  }
  size
}

///|
pub impl Default for AttrValue with fn default() -> AttrValue {
  AttrValue::{ value: AttrValue_Value::NotSet, }
}

///|
#alias(new, deprecated)
pub fn AttrValue::AttrValue(
  value~ : AttrValue_Value = AttrValue_Value::NotSet,
) -> AttrValue {
  AttrValue::{ value, }
}

///|
pub impl @lib.Read for AttrValue with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> AttrValue raise {
  let msg : AttrValue = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) => msg.value = reader |> @lib.read_bytes() |> AttrValue_Value::S
      (3, _) => msg.value = reader |> @lib.read_int64() |> AttrValue_Value::I
      (4, _) => msg.value = reader |> @lib.read_float() |> AttrValue_Value::F
      (5, _) => msg.value = reader |> @lib.read_bool() |> AttrValue_Value::B
      (6, _) =>
        msg.value = reader
          |> @lib.read_enum()
          |> DataType::from_enum
          |> AttrValue_Value::Type
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.read_message() : TensorShapeProto)
          |> AttrValue_Value::Shape
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.read_message() : TensorProto)
          |> AttrValue_Value::Tensor
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.read_message() : AttrValue_ListValue)
          |> AttrValue_Value::List
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.read_message() : NameAttrList)
          |> AttrValue_Value::Func
      (9, _) =>
        msg.value = reader |> @lib.read_string() |> AttrValue_Value::Placeholder
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for AttrValue with fn write(
  self : AttrValue,
  writer : &@lib.Writer,
) -> Unit raise {
  match self.value {
    AttrValue_Value::S(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_bytes(v)
    }
    AttrValue_Value::I(v) => {
      writer |> @lib.write_varint(24UL)
      writer |> @lib.write_int64(v)
    }
    AttrValue_Value::F(v) => {
      writer |> @lib.write_varint(37UL)
      writer |> @lib.write_float(v)
    }
    AttrValue_Value::B(v) => {
      writer |> @lib.write_varint(40UL)
      writer |> @lib.write_bool(v)
    }
    AttrValue_Value::Type(v) => {
      writer |> @lib.write_varint(48UL)
      writer |> @lib.write_enum(v.to_enum())
    }
    AttrValue_Value::Shape(v) => {
      writer |> @lib.write_varint(58UL)
      writer |> @lib.write_message(v)
    }
    AttrValue_Value::Tensor(v) => {
      writer |> @lib.write_varint(66UL)
      writer |> @lib.write_message(v)
    }
    AttrValue_Value::List(v) => {
      writer |> @lib.write_varint(10UL)
      writer |> @lib.write_message(v)
    }
    AttrValue_Value::Func(v) => {
      writer |> @lib.write_varint(82UL)
      writer |> @lib.write_message(v)
    }
    AttrValue_Value::Placeholder(v) => {
      writer |> @lib.write_varint(74UL)
      writer |> @lib.write_string(v)
    }
    AttrValue_Value::NotSet => ()
  }
}

///|
pub impl ToJson for AttrValue with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  match self.value {
    NotSet => ()
    S(v) => json["s"] = ToJson::to_json(v)
    I(v) => json["i"] = ToJson::to_json(v)
    F(v) => json["f"] = ToJson::to_json(v)
    B(v) => json["b"] = ToJson::to_json(v)
    Type(v) => json["type"] = ToJson::to_json(v)
    Shape(v) => json["shape"] = ToJson::to_json(v)
    Tensor(v) => json["tensor"] = ToJson::to_json(v)
    List(v) => json["list"] = ToJson::to_json(v)
    Func(v) => json["func"] = ToJson::to_json(v)
    Placeholder(v) => json["placeholder"] = ToJson::to_json(v)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for AttrValue with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> AttrValue raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for AttrValue"))
  }
  let message : AttrValue = Default::default()
  for key, value in obj {
    match (key, value) {
      ("s", value) => message.value = @json.from_json(value, path~)
      ("i", value) => message.value = @json.from_json(value, path~)
      ("f", value) => message.value = @json.from_json(value, path~)
      ("b", value) => message.value = @json.from_json(value, path~)
      ("type", value) => message.value = @json.from_json(value, path~)
      ("shape", value) => message.value = @json.from_json(value, path~)
      ("tensor", value) => message.value = @json.from_json(value, path~)
      ("list", value) => message.value = @json.from_json(value, path~)
      ("func", value) => message.value = @json.from_json(value, path~)
      ("placeholder", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for AttrValue with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> AttrValue raise {
  let msg : AttrValue = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) =>
        msg.value = reader |> @lib.async_read_bytes() |> AttrValue_Value::S
      (3, _) =>
        msg.value = reader |> @lib.async_read_int64() |> AttrValue_Value::I
      (4, _) =>
        msg.value = reader |> @lib.async_read_float() |> AttrValue_Value::F
      (5, _) =>
        msg.value = reader |> @lib.async_read_bool() |> AttrValue_Value::B
      (6, _) =>
        msg.value = reader
          |> @lib.async_read_enum()
          |> DataType::from_enum
          |> AttrValue_Value::Type
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.async_read_message() : TensorShapeProto)
          |> AttrValue_Value::Shape
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.async_read_message() : TensorProto)
          |> AttrValue_Value::Tensor
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.async_read_message() : AttrValue_ListValue)
          |> AttrValue_Value::List
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.value = (reader |> @lib.async_read_message() : NameAttrList)
          |> AttrValue_Value::Func
      (9, _) =>
        msg.value = reader
          |> @lib.async_read_string()
          |> AttrValue_Value::Placeholder
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for AttrValue with fn write(
  self : AttrValue,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  match self.value {
    AttrValue_Value::S(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_bytes(v)
    }
    AttrValue_Value::I(v) => {
      writer |> @lib.async_write_varint(24UL)
      writer |> @lib.async_write_int64(v)
    }
    AttrValue_Value::F(v) => {
      writer |> @lib.async_write_varint(37UL)
      writer |> @lib.async_write_float(v)
    }
    AttrValue_Value::B(v) => {
      writer |> @lib.async_write_varint(40UL)
      writer |> @lib.async_write_bool(v)
    }
    AttrValue_Value::Type(v) => {
      writer |> @lib.async_write_varint(48UL)
      writer |> @lib.async_write_enum(v.to_enum())
    }
    AttrValue_Value::Shape(v) => {
      writer |> @lib.async_write_varint(58UL)
      writer |> @lib.async_write_message(v)
    }
    AttrValue_Value::Tensor(v) => {
      writer |> @lib.async_write_varint(66UL)
      writer |> @lib.async_write_message(v)
    }
    AttrValue_Value::List(v) => {
      writer |> @lib.async_write_varint(10UL)
      writer |> @lib.async_write_message(v)
    }
    AttrValue_Value::Func(v) => {
      writer |> @lib.async_write_varint(82UL)
      writer |> @lib.async_write_message(v)
    }
    AttrValue_Value::Placeholder(v) => {
      writer |> @lib.async_write_varint(74UL)
      writer |> @lib.async_write_string(v)
    }
    AttrValue_Value::NotSet => ()
  }
}

///|
#deprecated("Use `==` instead")
pub extend AttrValue with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend AttrValue with Eq::{not_equal}

///|
pub extend AttrValue with Debug::{to_repr}

///|
pub extend AttrValue with Default::{default}

///|
pub extend AttrValue with @lib.Sized::{size_of}

///|
pub extend AttrValue with @lib.Read::{read, read_with_limit}

///|
pub extend AttrValue with @lib.Write::{write}

///|
pub extend AttrValue with ToJson::{to_json}

///|
pub extend AttrValue with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct NameAttrList_AttrEntry {
  mut key : String
  mut value : AttrValue
}

///|
pub impl @lib.Sized for NameAttrList_AttrEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  size
}

///|
pub impl Default for NameAttrList_AttrEntry with fn default() -> NameAttrList_AttrEntry {
  NameAttrList_AttrEntry::{
    key: Default::default(),
    value: Default::default(),
  }
}

///|
#alias(new, deprecated)
pub fn NameAttrList_AttrEntry::NameAttrList_AttrEntry(
  key : String,
  value : AttrValue,
) -> NameAttrList_AttrEntry {
  NameAttrList_AttrEntry::{ key, value, }
}

///|
pub impl @lib.Read for NameAttrList_AttrEntry with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> NameAttrList_AttrEntry raise {
  let msg : NameAttrList_AttrEntry = Default::default()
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
pub impl @lib.Write for NameAttrList_AttrEntry with fn write(
  self : NameAttrList_AttrEntry,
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
pub impl ToJson for NameAttrList_AttrEntry with fn to_json(self) {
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
pub impl @json.FromJson for NameAttrList_AttrEntry with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> NameAttrList_AttrEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError(
      (path, "Expected an object for NameAttrList_AttrEntry"),
    )
  }
  let message : NameAttrList_AttrEntry = Default::default()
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
pub impl @lib.AsyncRead for NameAttrList_AttrEntry with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> NameAttrList_AttrEntry raise {
  let msg : NameAttrList_AttrEntry = Default::default()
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
pub impl @lib.AsyncWrite for NameAttrList_AttrEntry with fn write(
  self : NameAttrList_AttrEntry,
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
pub extend NameAttrList_AttrEntry with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend NameAttrList_AttrEntry with Eq::{not_equal}

///|
pub extend NameAttrList_AttrEntry with Debug::{to_repr}

///|
pub extend NameAttrList_AttrEntry with Default::{default}

///|
pub extend NameAttrList_AttrEntry with @lib.Sized::{size_of}

///|
pub extend NameAttrList_AttrEntry with @lib.Read::{read, read_with_limit}

///|
pub extend NameAttrList_AttrEntry with @lib.Write::{write}

///|
pub extend NameAttrList_AttrEntry with ToJson::{to_json}

///|
pub extend NameAttrList_AttrEntry with @json.FromJson::{from_json}

///|
#derive(Eq, Debug)
pub(all) struct NameAttrList {
  mut name : String
  mut attr : Map[String, AttrValue]
}

///|
pub impl @lib.Sized for NameAttrList with fn size_of(self) {
  let mut size = 0U
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.name))
  }
  for k, v in self.attr {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(2U, key_size + value_size)
  }
  size
}

///|
pub impl Default for NameAttrList with fn default() -> NameAttrList {
  NameAttrList::{ name: Default::default(), attr: {}, }
}

///|
#alias(new, deprecated)
pub fn NameAttrList::NameAttrList(
  name : String,
  attr : Map[String, AttrValue],
) -> NameAttrList {
  NameAttrList::{ name, attr, }
}

///|
pub impl @lib.Read for NameAttrList with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> NameAttrList raise {
  let msg : NameAttrList = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let { key, value, } = (
          reader |> @lib.read_message() : NameAttrList_AttrEntry)
        msg.attr[key] = value
      }
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for NameAttrList with fn write(
  self : NameAttrList,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(self.name)
  }
  let keys = self.attr.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.attr.get(k).unwrap()
    writer |> @lib.write_varint(18UL)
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
pub impl ToJson for NameAttrList with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.name != Default::default() {
    json["name"] = ToJson::to_json(self.name)
  }
  if self.attr != Default::default() {
    json["attr"] = ToJson::to_json(self.attr)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for NameAttrList with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> NameAttrList raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for NameAttrList"))
  }
  let message : NameAttrList = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = @json.from_json(value, path~)
      ("attr", _) => message.attr = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for NameAttrList with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> NameAttrList raise {
  let msg : NameAttrList = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => {
        let { key, value, } = (
          reader |> @lib.async_read_message() : NameAttrList_AttrEntry)
        msg.attr[key] = value
      }
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for NameAttrList with fn write(
  self : NameAttrList,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.name != Default::default() {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(self.name)
  }
  let keys = self.attr.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.attr.get(k).unwrap()
    writer |> @lib.async_write_varint(18UL)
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
pub extend NameAttrList with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend NameAttrList with Eq::{not_equal}

///|
pub extend NameAttrList with Debug::{to_repr}

///|
pub extend NameAttrList with Default::{default}

///|
pub extend NameAttrList with @lib.Sized::{size_of}

///|
pub extend NameAttrList with @lib.Read::{read, read_with_limit}

///|
pub extend NameAttrList with @lib.Write::{write}

///|
pub extend NameAttrList with ToJson::{to_json}

///|
pub extend NameAttrList with @json.FromJson::{from_json}
