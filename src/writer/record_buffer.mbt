///|
/// CPython 3.13 on a 4 KiB block filesystem buffers each RecordWriter
/// write separately. Spilling a buffer is neither fsync nor remote flush.
const RECORD_BUFFER_SIZE : Int32 = 4096

///|
async fn EventWriter::drain_buffer_locked(
  self : EventWriter,
  data : Buffer,
) -> Unit {
  if data.length() > 0 {
    self.write_frames_locked(data.to_bytes())
    data.reset()
  }
}

///|
async fn EventWriter::buffer_bytes_locked(
  self : EventWriter,
  data : Buffer,
  bytes : Bytes,
) -> Unit {
  if bytes.length() > RECORD_BUFFER_SIZE - data.length() {
    self.drain_buffer_locked(data)
  }
  if bytes.length() >= RECORD_BUFFER_SIZE {
    self.write_frames_locked(bytes)
  } else {
    data.write_bytesview(bytes)
  }
}

///|
async fn EventWriter::buffer_record(
  self : EventWriter,
  data : Buffer,
  event : Bytes,
) -> Unit {
  self.enter()
  defer {
    self.busy = false
  }
  if event.length() <= RECORD_BUFFER_SIZE - data.length() - 16 {
    append_record(data, event)
    return
  }
  async fn checksum(bytes : Bytes) -> Unit {
    if data.length() > RECORD_BUFFER_SIZE - 4 {
      self.drain_buffer_locked(data)
    }
    data.write_uint_le(masked_crc(bytes))
  }
  let header = record_length(event)
  self.buffer_bytes_locked(data, header)
  checksum(header)
  self.buffer_bytes_locked(data, event)
  checksum(event)
}
