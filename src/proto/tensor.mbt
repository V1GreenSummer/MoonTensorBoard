// Generated from tensorboardX/proto/tensor.proto by protoc-gen-mbt 0.3.0.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) struct TensorProto {
  mut dtype : DataType
  mut tensor_shape : TensorShapeProto?
  mut version_number : Int32
  mut tensor_content : Bytes
  mut half_val : Array[Int32]
  mut float_val : Array[Float]
  mut double_val : Array[Double]
  mut int_val : Array[Int32]
  mut string_val : Array[Bytes]
  mut scomplex_val : Array[Float]
  mut int64_val : Array[Int64]
  mut bool_val : Array[Bool]
  mut dcomplex_val : Array[Double]
  mut resource_handle_val : Array[ResourceHandleProto]
}

///|
pub impl @lib.Sized for TensorProto with fn size_of(self) {
  let mut size = 0U
  if self.dtype != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.dtype))
  }
  if self.tensor_shape is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  if self.version_number != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.version_number))
  }
  if self.tensor_content != Default::default() {
    size += @lib.size_of_length_delimited_field(
      4U,
      @lib.size_of(self.tensor_content),
    )
  }
  if !self.half_val.is_empty() {
    size += @lib.size_of_length_delimited_field(
      13U,
      self.half_val.iter().map(@lib.size_of).fold(init=0U, UInt32::add),
    )
  }
  if !self.float_val.is_empty() {
    size += @lib.size_of_length_delimited_field(
      5U,
      self.float_val.length().reinterpret_as_uint() * 4,
    )
  }
  if !self.double_val.is_empty() {
    size += @lib.size_of_length_delimited_field(
      6U,
      self.double_val.length().reinterpret_as_uint() * 8,
    )
  }
  if !self.int_val.is_empty() {
    size += @lib.size_of_length_delimited_field(
      7U,
      self.int_val.iter().map(@lib.size_of).fold(init=0U, UInt32::add),
    )
  }
  for s in self.string_val {
    size += @lib.size_of_length_delimited_field(8U, @lib.size_of(s))
  }
  if !self.scomplex_val.is_empty() {
    size += @lib.size_of_length_delimited_field(
      9U,
      self.scomplex_val.length().reinterpret_as_uint() * 4,
    )
  }
  if !self.int64_val.is_empty() {
    size += @lib.size_of_length_delimited_field(
      10U,
      self.int64_val.iter().map(@lib.size_of).fold(init=0U, UInt32::add),
    )
  }
  if !self.bool_val.is_empty() {
    size += @lib.size_of_length_delimited_field(
      11U,
      self.bool_val.iter().map(@lib.size_of).fold(init=0U, UInt32::add),
    )
  }
  if !self.dcomplex_val.is_empty() {
    size += @lib.size_of_length_delimited_field(
      12U,
      self.dcomplex_val.length().reinterpret_as_uint() * 8,
    )
  }
  for s in self.resource_handle_val {
    size += @lib.size_of_length_delimited_field(14U, @lib.size_of(s))
  }
  size
}

///|
pub impl Default for TensorProto with fn default() -> TensorProto {
  TensorProto::{
    dtype: Default::default(),
    tensor_shape: None,
    version_number: Default::default(),
    tensor_content: Default::default(),
    half_val: [],
    float_val: [],
    double_val: [],
    int_val: [],
    string_val: [],
    scomplex_val: [],
    int64_val: [],
    bool_val: [],
    dcomplex_val: [],
    resource_handle_val: [],
  }
}

///|
#alias(new, deprecated)
pub fn TensorProto::TensorProto(
  dtype : DataType,
  tensor_shape? : TensorShapeProto,
  version_number : Int32,
  tensor_content : Bytes,
  half_val : Array[Int32],
  float_val : Array[Float],
  double_val : Array[Double],
  int_val : Array[Int32],
  string_val : Array[Bytes],
  scomplex_val : Array[Float],
  int64_val : Array[Int64],
  bool_val : Array[Bool],
  dcomplex_val : Array[Double],
  resource_handle_val : Array[ResourceHandleProto],
) -> TensorProto {
  TensorProto::{
    dtype,
    tensor_shape,
    version_number,
    tensor_content,
    half_val,
    float_val,
    double_val,
    int_val,
    string_val,
    scomplex_val,
    int64_val,
    bool_val,
    dcomplex_val,
    resource_handle_val,
  }
}

///|
pub impl @lib.Read for TensorProto with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.Reader],
) -> TensorProto raise {
  let msg : TensorProto = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.dtype = reader |> @lib.read_enum() |> DataType::from_enum
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.tensor_shape = (reader |> @lib.read_message() : TensorShapeProto)
          |> Some
      (3, _) => msg.version_number = reader |> @lib.read_int32()
      (4, _) => msg.tensor_content = reader |> @lib.read_bytes()
      (13, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.half_val.push_iter(
          (reader |> @lib.read_packed(@lib.read_int32, None)).iter(),
        )
      (13, @lib.WIRE_TYPE_VARINT) =>
        msg.half_val.push(reader |> @lib.read_int32())
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.float_val.push_iter(
          (reader |> @lib.read_packed(@lib.read_float, Some(4))).iter(),
        )
      (5, @lib.WIRE_TYPE_FIXED32) =>
        msg.float_val.push(reader |> @lib.read_float())
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.double_val.push_iter(
          (reader |> @lib.read_packed(@lib.read_double, Some(8))).iter(),
        )
      (6, @lib.WIRE_TYPE_FIXED64) =>
        msg.double_val.push(reader |> @lib.read_double())
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.int_val.push_iter(
          (reader |> @lib.read_packed(@lib.read_int32, None)).iter(),
        )
      (7, @lib.WIRE_TYPE_VARINT) =>
        msg.int_val.push(reader |> @lib.read_int32())
      (8, _) => msg.string_val.push(reader |> @lib.read_bytes())
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.scomplex_val.push_iter(
          (reader |> @lib.read_packed(@lib.read_float, Some(4))).iter(),
        )
      (9, @lib.WIRE_TYPE_FIXED32) =>
        msg.scomplex_val.push(reader |> @lib.read_float())
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.int64_val.push_iter(
          (reader |> @lib.read_packed(@lib.read_int64, None)).iter(),
        )
      (10, @lib.WIRE_TYPE_VARINT) =>
        msg.int64_val.push(reader |> @lib.read_int64())
      (11, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.bool_val.push_iter(
          (reader |> @lib.read_packed(@lib.read_bool, None)).iter(),
        )
      (11, @lib.WIRE_TYPE_VARINT) =>
        msg.bool_val.push(reader |> @lib.read_bool())
      (12, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.dcomplex_val.push_iter(
          (reader |> @lib.read_packed(@lib.read_double, Some(8))).iter(),
        )
      (12, @lib.WIRE_TYPE_FIXED64) =>
        msg.dcomplex_val.push(reader |> @lib.read_double())
      (14, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.resource_handle_val.push(
          (reader |> @lib.read_message() : ResourceHandleProto),
        )
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.Write for TensorProto with fn write(
  self : TensorProto,
  writer : &@lib.Writer,
) -> Unit raise {
  if self.dtype != Default::default() {
    writer |> @lib.write_varint(8UL)
    writer |> @lib.write_enum(self.dtype.to_enum())
  }
  if self.tensor_shape is Some(v) {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(v)
  }
  if self.version_number != Default::default() {
    writer |> @lib.write_varint(24UL)
    writer |> @lib.write_int32(self.version_number)
  }
  if self.tensor_content != Default::default() {
    writer |> @lib.write_varint(34UL)
    writer |> @lib.write_bytes(self.tensor_content)
  }
  if !self.half_val.is_empty() {
    writer |> @lib.write_varint(106UL)
    let size = self.half_val.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.write_uint32(size)
    for item in self.half_val {
      writer |> @lib.write_int32(item)
    }
  }
  if !self.float_val.is_empty() {
    writer |> @lib.write_varint(42UL)
    let size = self.float_val.length().reinterpret_as_uint() * 4
    writer |> @lib.write_uint32(size)
    for item in self.float_val {
      writer |> @lib.write_float(item)
    }
  }
  if !self.double_val.is_empty() {
    writer |> @lib.write_varint(50UL)
    let size = self.double_val.length().reinterpret_as_uint() * 8
    writer |> @lib.write_uint32(size)
    for item in self.double_val {
      writer |> @lib.write_double(item)
    }
  }
  if !self.int_val.is_empty() {
    writer |> @lib.write_varint(58UL)
    let size = self.int_val.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.write_uint32(size)
    for item in self.int_val {
      writer |> @lib.write_int32(item)
    }
  }
  for item in self.string_val {
    writer |> @lib.write_varint(66UL)
    writer |> @lib.write_bytes(item)
  }
  if !self.scomplex_val.is_empty() {
    writer |> @lib.write_varint(74UL)
    let size = self.scomplex_val.length().reinterpret_as_uint() * 4
    writer |> @lib.write_uint32(size)
    for item in self.scomplex_val {
      writer |> @lib.write_float(item)
    }
  }
  if !self.int64_val.is_empty() {
    writer |> @lib.write_varint(82UL)
    let size = self.int64_val
      .iter()
      .map(@lib.size_of)
      .fold(init=0U, UInt32::add)
    writer |> @lib.write_uint32(size)
    for item in self.int64_val {
      writer |> @lib.write_int64(item)
    }
  }
  if !self.bool_val.is_empty() {
    writer |> @lib.write_varint(90UL)
    let size = self.bool_val.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.write_uint32(size)
    for item in self.bool_val {
      writer |> @lib.write_bool(item)
    }
  }
  if !self.dcomplex_val.is_empty() {
    writer |> @lib.write_varint(98UL)
    let size = self.dcomplex_val.length().reinterpret_as_uint() * 8
    writer |> @lib.write_uint32(size)
    for item in self.dcomplex_val {
      writer |> @lib.write_double(item)
    }
  }
  for item in self.resource_handle_val {
    writer |> @lib.write_varint(114UL)
    writer |> @lib.write_message(item)
  }
}

///|
pub impl ToJson for TensorProto with fn to_json(self) {
  let json : Map[String, Json] = Map([])
  if self.dtype != Default::default() {
    json["dtype"] = ToJson::to_json(self.dtype)
  }
  match self.tensor_shape {
    Some(v) => json["tensorShape"] = ToJson::to_json(v)
    _ => ()
  }
  if self.version_number != Default::default() {
    json["versionNumber"] = ToJson::to_json(self.version_number)
  }
  if self.tensor_content != Default::default() {
    json["tensorContent"] = Json(@lib.base64_encode(self.tensor_content))
  }
  if self.half_val != Default::default() {
    json["halfVal"] = ToJson::to_json(self.half_val)
  }
  if self.float_val != Default::default() {
    json["floatVal"] = ToJson::to_json(self.float_val)
  }
  if self.double_val != Default::default() {
    json["doubleVal"] = ToJson::to_json(self.double_val)
  }
  if self.int_val != Default::default() {
    json["intVal"] = ToJson::to_json(self.int_val)
  }
  if self.string_val != Default::default() {
    json["stringVal"] = Json(self.string_val.map(@lib.base64_encode))
  }
  if self.scomplex_val != Default::default() {
    json["scomplexVal"] = ToJson::to_json(self.scomplex_val)
  }
  if self.int64_val != Default::default() {
    json["int64Val"] = ToJson::to_json(self.int64_val)
  }
  if self.bool_val != Default::default() {
    json["boolVal"] = ToJson::to_json(self.bool_val)
  }
  if self.dcomplex_val != Default::default() {
    json["dcomplexVal"] = ToJson::to_json(self.dcomplex_val)
  }
  if self.resource_handle_val != Default::default() {
    json["resourceHandleVal"] = ToJson::to_json(self.resource_handle_val)
  }
  Json::object(json)
}

///|
pub impl @json.FromJson for TensorProto with fn from_json(
  json : Json,
  path : @json.JsonPath,
) -> TensorProto raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for TensorProto"))
  }
  let message : TensorProto = Default::default()
  for key, value in obj {
    match (key, value) {
      ("dtype", value) => message.dtype = @json.from_json(value, path~)
      ("tensorShape", value) =>
        message.tensor_shape = Some(@json.from_json(value, path~))
      ("versionNumber", value) =>
        message.version_number = @json.from_json(value, path~)
      ("tensorContent", String(value)) =>
        message.tensor_content = @lib.base64_decode(value) catch {
          _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding"))
        }
      ("halfVal", Array(value)) =>
        message.half_val = value.map(v => @json.from_json(v, path~))
      ("floatVal", Array(value)) =>
        message.float_val = value.map(v => {
          Float::from_double(@json.from_json(v, path~))
        })
      ("doubleVal", Array(value)) =>
        message.double_val = value.map(v => @json.from_json(v, path~))
      ("intVal", Array(value)) =>
        message.int_val = value.map(v => @json.from_json(v, path~))
      ("stringVal", Array(value)) =>
        message.string_val = value.map(v => @json.from_json(v, path~))
      ("scomplexVal", Array(value)) =>
        message.scomplex_val = value.map(v => {
          Float::from_double(@json.from_json(v, path~))
        })
      ("int64Val", Array(value)) =>
        message.int64_val = value.map(v => @json.from_json(v, path~))
      ("boolVal", Array(value)) =>
        message.bool_val = value.map(v => @json.from_json(v, path~))
      ("dcomplexVal", Array(value)) =>
        message.dcomplex_val = value.map(v => @json.from_json(v, path~))
      ("resourceHandleVal", Array(value)) =>
        message.resource_handle_val = value.map(v => @json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}

///|
pub impl @lib.AsyncRead for TensorProto with fn read_with_limit(
  reader : @lib.LimitedReader[&@lib.AsyncReader],
) -> TensorProto raise {
  let msg : TensorProto = Default::default()
  while (reader |> @lib.async_read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) =>
        msg.dtype = reader |> @lib.async_read_enum() |> DataType::from_enum
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.tensor_shape = (
            reader |> @lib.async_read_message() : TensorShapeProto)
          |> Some
      (3, _) => msg.version_number = reader |> @lib.async_read_int32()
      (4, _) => msg.tensor_content = reader |> @lib.async_read_bytes()
      (13, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.half_val.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_int32, None)).iter(),
        )
      (13, @lib.WIRE_TYPE_VARINT) =>
        msg.half_val.push(reader |> @lib.async_read_int32())
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.float_val.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_float, Some(4))).iter(),
        )
      (5, @lib.WIRE_TYPE_FIXED32) =>
        msg.float_val.push(reader |> @lib.async_read_float())
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.double_val.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_double, Some(8))).iter(),
        )
      (6, @lib.WIRE_TYPE_FIXED64) =>
        msg.double_val.push(reader |> @lib.async_read_double())
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.int_val.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_int32, None)).iter(),
        )
      (7, @lib.WIRE_TYPE_VARINT) =>
        msg.int_val.push(reader |> @lib.async_read_int32())
      (8, _) => msg.string_val.push(reader |> @lib.async_read_bytes())
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.scomplex_val.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_float, Some(4))).iter(),
        )
      (9, @lib.WIRE_TYPE_FIXED32) =>
        msg.scomplex_val.push(reader |> @lib.async_read_float())
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.int64_val.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_int64, None)).iter(),
        )
      (10, @lib.WIRE_TYPE_VARINT) =>
        msg.int64_val.push(reader |> @lib.async_read_int64())
      (11, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.bool_val.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_bool, None)).iter(),
        )
      (11, @lib.WIRE_TYPE_VARINT) =>
        msg.bool_val.push(reader |> @lib.async_read_bool())
      (12, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.dcomplex_val.push_iter(
          (reader |> @lib.async_read_packed(@lib.async_read_double, Some(8))).iter(),
        )
      (12, @lib.WIRE_TYPE_FIXED64) =>
        msg.dcomplex_val.push(reader |> @lib.async_read_double())
      (14, @lib.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.resource_handle_val.push(
          (reader |> @lib.async_read_message() : ResourceHandleProto),
        )
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @lib.AsyncWrite for TensorProto with fn write(
  self : TensorProto,
  writer : &@lib.AsyncWriter,
) -> Unit raise {
  if self.dtype != Default::default() {
    writer |> @lib.async_write_varint(8UL)
    writer |> @lib.async_write_enum(self.dtype.to_enum())
  }
  if self.tensor_shape is Some(v) {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(v)
  }
  if self.version_number != Default::default() {
    writer |> @lib.async_write_varint(24UL)
    writer |> @lib.async_write_int32(self.version_number)
  }
  if self.tensor_content != Default::default() {
    writer |> @lib.async_write_varint(34UL)
    writer |> @lib.async_write_bytes(self.tensor_content)
  }
  if !self.half_val.is_empty() {
    writer |> @lib.async_write_varint(106UL)
    let size = self.half_val.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.half_val {
      writer |> @lib.async_write_int32(item)
    }
  }
  if !self.float_val.is_empty() {
    writer |> @lib.async_write_varint(42UL)
    let size = self.float_val.length().reinterpret_as_uint() * 4
    writer |> @lib.async_write_uint32(size)
    for item in self.float_val {
      writer |> @lib.async_write_float(item)
    }
  }
  if !self.double_val.is_empty() {
    writer |> @lib.async_write_varint(50UL)
    let size = self.double_val.length().reinterpret_as_uint() * 8
    writer |> @lib.async_write_uint32(size)
    for item in self.double_val {
      writer |> @lib.async_write_double(item)
    }
  }
  if !self.int_val.is_empty() {
    writer |> @lib.async_write_varint(58UL)
    let size = self.int_val.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.int_val {
      writer |> @lib.async_write_int32(item)
    }
  }
  for item in self.string_val {
    writer |> @lib.async_write_varint(66UL)
    writer |> @lib.async_write_bytes(item)
  }
  if !self.scomplex_val.is_empty() {
    writer |> @lib.async_write_varint(74UL)
    let size = self.scomplex_val.length().reinterpret_as_uint() * 4
    writer |> @lib.async_write_uint32(size)
    for item in self.scomplex_val {
      writer |> @lib.async_write_float(item)
    }
  }
  if !self.int64_val.is_empty() {
    writer |> @lib.async_write_varint(82UL)
    let size = self.int64_val
      .iter()
      .map(@lib.size_of)
      .fold(init=0U, UInt32::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.int64_val {
      writer |> @lib.async_write_int64(item)
    }
  }
  if !self.bool_val.is_empty() {
    writer |> @lib.async_write_varint(90UL)
    let size = self.bool_val.iter().map(@lib.size_of).fold(init=0U, UInt32::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.bool_val {
      writer |> @lib.async_write_bool(item)
    }
  }
  if !self.dcomplex_val.is_empty() {
    writer |> @lib.async_write_varint(98UL)
    let size = self.dcomplex_val.length().reinterpret_as_uint() * 8
    writer |> @lib.async_write_uint32(size)
    for item in self.dcomplex_val {
      writer |> @lib.async_write_double(item)
    }
  }
  for item in self.resource_handle_val {
    writer |> @lib.async_write_varint(114UL)
    writer |> @lib.async_write_message(item)
  }
}

///|
#deprecated("Use `==` instead")
pub extend TensorProto with Eq::{equal}

///|
#deprecated("Use `!=` instead")
pub extend TensorProto with Eq::{not_equal}

///|
pub extend TensorProto with Debug::{to_repr}

///|
pub extend TensorProto with Default::{default}

///|
pub extend TensorProto with @lib.Sized::{size_of}

///|
pub extend TensorProto with @lib.Read::{read, read_with_limit}

///|
pub extend TensorProto with @lib.Write::{write}

///|
pub extend TensorProto with ToJson::{to_json}

///|
pub extend TensorProto with @json.FromJson::{from_json}
