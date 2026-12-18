// Generated from tensorboardX/proto/types.proto by protoc-gen-mbt 0.3.0.
// See src/proto/NOTICE for licenses and generator adjustments.

///|
#derive(Eq, Debug)
pub(all) enum DataType {
  DT_INVALID
  DT_FLOAT
  DT_DOUBLE
  DT_INT32
  DT_UINT8
  DT_INT16
  DT_INT8
  DT_STRING
  DT_COMPLEX64
  DT_INT64
  DT_BOOL
  DT_QINT8
  DT_QUINT8
  DT_QINT32
  DT_BFLOAT16
  DT_QINT16
  DT_QUINT16
  DT_UINT16
  DT_COMPLEX128
  DT_HALF
  DT_RESOURCE
  DT_FLOAT_REF
  DT_DOUBLE_REF
  DT_INT32_REF
  DT_UINT8_REF
  DT_INT16_REF
  DT_INT8_REF
  DT_STRING_REF
  DT_COMPLEX64_REF
  DT_INT64_REF
  DT_BOOL_REF
  DT_QINT8_REF
  DT_QUINT8_REF
  DT_QINT32_REF
  DT_BFLOAT16_REF
  DT_QINT16_REF
  DT_QUINT16_REF
  DT_UINT16_REF
  DT_COMPLEX128_REF
  DT_HALF_REF
  DT_RESOURCE_REF
  Unknown(@lib.Enum)
}

///|
pub fn DataType::to_enum(self : DataType) -> @lib.Enum {
  match self {
    DataType::DT_INVALID => 0
    DataType::DT_FLOAT => 1
    DataType::DT_DOUBLE => 2
    DataType::DT_INT32 => 3
    DataType::DT_UINT8 => 4
    DataType::DT_INT16 => 5
    DataType::DT_INT8 => 6
    DataType::DT_STRING => 7
    DataType::DT_COMPLEX64 => 8
    DataType::DT_INT64 => 9
    DataType::DT_BOOL => 10
    DataType::DT_QINT8 => 11
    DataType::DT_QUINT8 => 12
    DataType::DT_QINT32 => 13
    DataType::DT_BFLOAT16 => 14
    DataType::DT_QINT16 => 15
    DataType::DT_QUINT16 => 16
    DataType::DT_UINT16 => 17
    DataType::DT_COMPLEX128 => 18
    DataType::DT_HALF => 19
    DataType::DT_RESOURCE => 20
    DataType::DT_FLOAT_REF => 101
    DataType::DT_DOUBLE_REF => 102
    DataType::DT_INT32_REF => 103
    DataType::DT_UINT8_REF => 104
    DataType::DT_INT16_REF => 105
    DataType::DT_INT8_REF => 106
    DataType::DT_STRING_REF => 107
    DataType::DT_COMPLEX64_REF => 108
    DataType::DT_INT64_REF => 109
    DataType::DT_BOOL_REF => 110
    DataType::DT_QINT8_REF => 111
    DataType::DT_QUINT8_REF => 112
    DataType::DT_QINT32_REF => 113
    DataType::DT_BFLOAT16_REF => 114
    DataType::DT_QINT16_REF => 115
    DataType::DT_QUINT16_REF => 116
    DataType::DT_UINT16_REF => 117
    DataType::DT_COMPLEX128_REF => 118
    DataType::DT_HALF_REF => 119
    DataType::DT_RESOURCE_REF => 120
    DataType::Unknown(value) => value
  }
}

///|
pub fn DataType::from_enum(i : @lib.Enum) -> DataType {
  match i.0 {
    0 => DataType::DT_INVALID
    1 => DataType::DT_FLOAT
    2 => DataType::DT_DOUBLE
    3 => DataType::DT_INT32
    4 => DataType::DT_UINT8
    5 => DataType::DT_INT16
    6 => DataType::DT_INT8
    7 => DataType::DT_STRING
    8 => DataType::DT_COMPLEX64
    9 => DataType::DT_INT64
    10 => DataType::DT_BOOL
    11 => DataType::DT_QINT8
    12 => DataType::DT_QUINT8
    13 => DataType::DT_QINT32
    14 => DataType::DT_BFLOAT16
    15 => DataType::DT_QINT16
    16 => DataType::DT_QUINT16
    17 => DataType::DT_UINT16
    18 => DataType::DT_COMPLEX128
    19 => DataType::DT_HALF
    20 => DataType::DT_RESOURCE
    101 => DataType::DT_FLOAT_REF
    102 => DataType::DT_DOUBLE_REF
    103 => DataType::DT_INT32_REF
    104 => DataType::DT_UINT8_REF
    105 => DataType::DT_INT16_REF
    106 => DataType::DT_INT8_REF
    107 => DataType::DT_STRING_REF
    108 => DataType::DT_COMPLEX64_REF
    109 => DataType::DT_INT64_REF
    110 => DataType::DT_BOOL_REF
    111 => DataType::DT_QINT8_REF
    112 => DataType::DT_QUINT8_REF
    113 => DataType::DT_QINT32_REF
    114 => DataType::DT_BFLOAT16_REF
    115 => DataType::DT_QINT16_REF
    116 => DataType::DT_QUINT16_REF
    117 => DataType::DT_UINT16_REF
    118 => DataType::DT_COMPLEX128_REF
    119 => DataType::DT_HALF_REF
    120 => DataType::DT_RESOURCE_REF
    _ => DataType::Unknown(i)
  }
}

///|
pub impl Default for DataType with fn default() -> DataType {
  DataType::DT_INVALID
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
    String("DT_INVALID") => DataType::DT_INVALID
    String("DT_FLOAT") => DataType::DT_FLOAT
    String("DT_DOUBLE") => DataType::DT_DOUBLE
    String("DT_INT32") => DataType::DT_INT32
    String("DT_UINT8") => DataType::DT_UINT8
    String("DT_INT16") => DataType::DT_INT16
    String("DT_INT8") => DataType::DT_INT8
    String("DT_STRING") => DataType::DT_STRING
    String("DT_COMPLEX64") => DataType::DT_COMPLEX64
    String("DT_INT64") => DataType::DT_INT64
    String("DT_BOOL") => DataType::DT_BOOL
    String("DT_QINT8") => DataType::DT_QINT8
    String("DT_QUINT8") => DataType::DT_QUINT8
    String("DT_QINT32") => DataType::DT_QINT32
    String("DT_BFLOAT16") => DataType::DT_BFLOAT16
    String("DT_QINT16") => DataType::DT_QINT16
    String("DT_QUINT16") => DataType::DT_QUINT16
    String("DT_UINT16") => DataType::DT_UINT16
    String("DT_COMPLEX128") => DataType::DT_COMPLEX128
    String("DT_HALF") => DataType::DT_HALF
    String("DT_RESOURCE") => DataType::DT_RESOURCE
    String("DT_FLOAT_REF") => DataType::DT_FLOAT_REF
    String("DT_DOUBLE_REF") => DataType::DT_DOUBLE_REF
    String("DT_INT32_REF") => DataType::DT_INT32_REF
    String("DT_UINT8_REF") => DataType::DT_UINT8_REF
    String("DT_INT16_REF") => DataType::DT_INT16_REF
    String("DT_INT8_REF") => DataType::DT_INT8_REF
    String("DT_STRING_REF") => DataType::DT_STRING_REF
    String("DT_COMPLEX64_REF") => DataType::DT_COMPLEX64_REF
    String("DT_INT64_REF") => DataType::DT_INT64_REF
    String("DT_BOOL_REF") => DataType::DT_BOOL_REF
    String("DT_QINT8_REF") => DataType::DT_QINT8_REF
    String("DT_QUINT8_REF") => DataType::DT_QUINT8_REF
    String("DT_QINT32_REF") => DataType::DT_QINT32_REF
    String("DT_BFLOAT16_REF") => DataType::DT_BFLOAT16_REF
    String("DT_QINT16_REF") => DataType::DT_QINT16_REF
    String("DT_QUINT16_REF") => DataType::DT_QUINT16_REF
    String("DT_UINT16_REF") => DataType::DT_UINT16_REF
    String("DT_COMPLEX128_REF") => DataType::DT_COMPLEX128_REF
    String("DT_HALF_REF") => DataType::DT_HALF_REF
    String("DT_RESOURCE_REF") => DataType::DT_RESOURCE_REF
    Number(0, ..) => DataType::DT_INVALID
    Number(1, ..) => DataType::DT_FLOAT
    Number(2, ..) => DataType::DT_DOUBLE
    Number(3, ..) => DataType::DT_INT32
    Number(4, ..) => DataType::DT_UINT8
    Number(5, ..) => DataType::DT_INT16
    Number(6, ..) => DataType::DT_INT8
    Number(7, ..) => DataType::DT_STRING
    Number(8, ..) => DataType::DT_COMPLEX64
    Number(9, ..) => DataType::DT_INT64
    Number(10, ..) => DataType::DT_BOOL
    Number(11, ..) => DataType::DT_QINT8
    Number(12, ..) => DataType::DT_QUINT8
    Number(13, ..) => DataType::DT_QINT32
    Number(14, ..) => DataType::DT_BFLOAT16
    Number(15, ..) => DataType::DT_QINT16
    Number(16, ..) => DataType::DT_QUINT16
    Number(17, ..) => DataType::DT_UINT16
    Number(18, ..) => DataType::DT_COMPLEX128
    Number(19, ..) => DataType::DT_HALF
    Number(20, ..) => DataType::DT_RESOURCE
    Number(101, ..) => DataType::DT_FLOAT_REF
    Number(102, ..) => DataType::DT_DOUBLE_REF
    Number(103, ..) => DataType::DT_INT32_REF
    Number(104, ..) => DataType::DT_UINT8_REF
    Number(105, ..) => DataType::DT_INT16_REF
    Number(106, ..) => DataType::DT_INT8_REF
    Number(107, ..) => DataType::DT_STRING_REF
    Number(108, ..) => DataType::DT_COMPLEX64_REF
    Number(109, ..) => DataType::DT_INT64_REF
    Number(110, ..) => DataType::DT_BOOL_REF
    Number(111, ..) => DataType::DT_QINT8_REF
    Number(112, ..) => DataType::DT_QUINT8_REF
    Number(113, ..) => DataType::DT_QINT32_REF
    Number(114, ..) => DataType::DT_BFLOAT16_REF
    Number(115, ..) => DataType::DT_QINT16_REF
    Number(116, ..) => DataType::DT_QUINT16_REF
    Number(117, ..) => DataType::DT_UINT16_REF
    Number(118, ..) => DataType::DT_COMPLEX128_REF
    Number(119, ..) => DataType::DT_HALF_REF
    Number(120, ..) => DataType::DT_RESOURCE_REF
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
    DataType::DT_INVALID => "DT_INVALID"
    DataType::DT_FLOAT => "DT_FLOAT"
    DataType::DT_DOUBLE => "DT_DOUBLE"
    DataType::DT_INT32 => "DT_INT32"
    DataType::DT_UINT8 => "DT_UINT8"
    DataType::DT_INT16 => "DT_INT16"
    DataType::DT_INT8 => "DT_INT8"
    DataType::DT_STRING => "DT_STRING"
    DataType::DT_COMPLEX64 => "DT_COMPLEX64"
    DataType::DT_INT64 => "DT_INT64"
    DataType::DT_BOOL => "DT_BOOL"
    DataType::DT_QINT8 => "DT_QINT8"
    DataType::DT_QUINT8 => "DT_QUINT8"
    DataType::DT_QINT32 => "DT_QINT32"
    DataType::DT_BFLOAT16 => "DT_BFLOAT16"
    DataType::DT_QINT16 => "DT_QINT16"
    DataType::DT_QUINT16 => "DT_QUINT16"
    DataType::DT_UINT16 => "DT_UINT16"
    DataType::DT_COMPLEX128 => "DT_COMPLEX128"
    DataType::DT_HALF => "DT_HALF"
    DataType::DT_RESOURCE => "DT_RESOURCE"
    DataType::DT_FLOAT_REF => "DT_FLOAT_REF"
    DataType::DT_DOUBLE_REF => "DT_DOUBLE_REF"
    DataType::DT_INT32_REF => "DT_INT32_REF"
    DataType::DT_UINT8_REF => "DT_UINT8_REF"
    DataType::DT_INT16_REF => "DT_INT16_REF"
    DataType::DT_INT8_REF => "DT_INT8_REF"
    DataType::DT_STRING_REF => "DT_STRING_REF"
    DataType::DT_COMPLEX64_REF => "DT_COMPLEX64_REF"
    DataType::DT_INT64_REF => "DT_INT64_REF"
    DataType::DT_BOOL_REF => "DT_BOOL_REF"
    DataType::DT_QINT8_REF => "DT_QINT8_REF"
    DataType::DT_QUINT8_REF => "DT_QUINT8_REF"
    DataType::DT_QINT32_REF => "DT_QINT32_REF"
    DataType::DT_BFLOAT16_REF => "DT_BFLOAT16_REF"
    DataType::DT_QINT16_REF => "DT_QINT16_REF"
    DataType::DT_QUINT16_REF => "DT_QUINT16_REF"
    DataType::DT_UINT16_REF => "DT_UINT16_REF"
    DataType::DT_COMPLEX128_REF => "DT_COMPLEX128_REF"
    DataType::DT_HALF_REF => "DT_HALF_REF"
    DataType::DT_RESOURCE_REF => "DT_RESOURCE_REF"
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
