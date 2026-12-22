///|
/// Errors are recoverable, including malformed records and invalid writer input.
pub(all) suberror LogError {
  Invalid(String)
  Corrupt(String)
  Closed
  Busy
}

///|
pub fn masked_crc(data : BytesView) -> UInt32 {
  let x = @checksum.update(0U, data)
  ((x >> 15) | (x << 17)) + 0xa282ead8U
}

///|
/// Frame a serialized Event as a TensorFlow TFRecord.
pub fn frame(event : Bytes) -> Bytes {
  let out = Buffer()
  append_record(out, event)
  out.to_bytes()
}

///|
pub fn record_length(event : Bytes) -> Bytes {
  let len = Buffer()
  len.write_int64_le(event.length().to_int64())
  len.to_bytes()
}

///|
pub fn append_record(out : Buffer, event : Bytes) -> Unit {
  let header = record_length(event)
  out.write_bytesview(header)
  out.write_uint_le(masked_crc(header))
  out.write_bytesview(event)
  out.write_uint_le(masked_crc(event))
}

///|
/// Small protobuf encoder. Unsigned LEB128 is protobuf's varint representation.
pub struct Proto {
  buf : Buffer
}

///|
pub fn msg() -> Proto {
  { buf: Buffer(), }
}

///|
pub fn Proto::bytes(self : Proto) -> Bytes {
  self.buf.to_bytes()
}

///|
pub fn Proto::key(self : Proto, id : Int32, wire : Int32) -> Unit {
  self.buf.write_leb128(((id << 3) | wire).reinterpret_as_uint())
}

///|
pub fn Proto::num(self : Proto, id : Int32, v : Int64) -> Unit {
  self.key(id, 0)
  self.buf.write_leb128(v.reinterpret_as_uint64())
}

///|
pub fn Proto::f32(self : Proto, id : Int32, v : Double) -> Unit {
  self.key(id, 5)
  self.buf.write_float_le(Float::from_double(v))
}

///|
pub fn Proto::f64(self : Proto, id : Int32, v : Double) -> Unit {
  self.key(id, 1)
  self.buf.write_double_le(v)
}

///|
pub fn Proto::blob(self : Proto, id : Int32, data : Bytes) -> Unit {
  self.key(id, 2)
  self.buf.write_leb128(data.length().reinterpret_as_uint())
  self.buf.write_bytesview(data)
}

///|
pub fn Proto::str(self : Proto, id : Int32, value : String) -> Unit {
  self.blob(id, @utf8.encode(value))
}

///|
pub fn Proto::sub(self : Proto, id : Int32, value : Proto) -> Unit {
  self.blob(id, value.bytes())
}

///|
pub fn read32(b : BytesView, start : Int32) -> UInt32 {
  let mut x = 0U
  for i = 3; i >= 0; i = i - 1 {
    x = (x << 8) | b[start + i].to_uint()
  }
  x
}

///|
pub fn read64(b : BytesView, start : Int32) -> UInt64 {
  let mut x = 0UL
  for i = 7; i >= 0; i = i - 1 {
    x = (x << 8) | b[start + i].to_uint64()
  }
  x
}

///|
/// Castagnoli checksum used by TFRecord.
pub fn crc32c(data : BytesView) -> UInt32 {
  @checksum.update(0U, data)
}

///|
/// Masked checksum stored in the length and data trailers.
pub fn masked_crc32c(data : BytesView) -> UInt32 {
  masked_crc(data)
}

///|
/// Convert a label into a TensorFlow operation name.
pub fn make_valid_tf_name(name : String) -> String {
  let out = StringBuilder()
  let mut first = true
  let mut sep = false
  for c in name {
    let valid_start = c.is_ascii_alphabetic() || c.is_ascii_digit() || c == '.'
    if first && !valid_start {
      out.write_char('.')
    }
    first = false
    if valid_start || c == '_' || c == '-' || c == '/' {
      if sep {
        out.write_char('_')
        sep = false
      }
      out.write_char(c)
    } else {
      sep = true
    }
  }
  if first {
    "."
  } else {
    out.to_string()
  }
}

///|
/// Continue a Castagnoli checksum from crc32c or a previous update. Use zero to start.
pub fn crc_update(previous : UInt32, data : BytesView) -> UInt32 {
  @checksum.update(previous, data)
}

///|
/// Keep the low 32 bits of the given value.
pub fn u32(value : Int64) -> UInt32 {
  value.to_int().reinterpret_as_uint()
}

///|
/// As in tensorboardX, crc_update returns an already finalized 32-bit checksum.
pub fn crc_finalize(value : UInt32) -> UInt32 {
  value
}

///|
/// The staging directory remains available if a scoped remote write fails.
pub(all) suberror RemoteError {
  StagedWriteFailed(String, Error)
}

///|
pub fn proto_bytes(
  message : &@protobuf.Write,
  name : String,
) -> Bytes raise LogError {
  let data = Buffer()
  message.write(data) catch {
    e => raise Invalid("cannot serialize " + name + ": " + e.to_string())
  }
  data.to_bytes()
}
