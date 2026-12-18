///|
pub fn check_image(
  width : Int32,
  height : Int32,
  channels : Int32,
  allow_la~ : Bool = false,
) -> Unit raise LogError {
  guard width > 0 &&
    height > 0 &&
    (
      channels == 1 ||
      (allow_la && channels == 2) ||
      channels == 3 ||
      channels == 4
    ) else {
    raise LogError::Invalid("invalid image dimensions or channel count")
  }
}

///|
/// Inclusive pixel coordinates, from the top left.
pub(all) struct Box {
  left : Int32
  top : Int32
  right : Int32
  bottom : Int32
}

///|
pub fn check_video_frame(
  width : Int32,
  height : Int32,
  channels : Int32,
) -> Unit raise LogError {
  guard width > 0 &&
    height > 0 &&
    channels > 0 &&
    width <= 1073741823 / height / channels.max(3) else {
    raise LogError::Invalid("invalid video frame dimensions")
  }
}

///|
// MoviePy casts prepared frames to uint8 without normalizing. Keep the
// low byte directly for integers, including values beyond Double precision.
pub fn NumericArray::video_bytes(self : NumericArray) -> Bytes raise LogError {
  match self.dtype {
    4 | 6 => self.data
    10 =>
      Bytes::makei(self.data.length(), i => {
        if self.data[i] == 0 {
          0
        } else {
          1
        }
      })
    1 | 2 | 19 => {
      let values = self.values()
      Bytes::makei(values.length(), i => {
        let x = values[i]
        if x >= -2147483648.0 && x < 2147483648.0 {
          x.to_int().to_byte()
        } else {
          0
        }
      })
    }
    _ => {
      let width = scalar_width(self.dtype)
      Bytes::makei(self.data.length() / width, i => self.data[i * width])
    }
  }
}

///|
pub(all) struct Sprite {
  images : Array[Bytes]
  size : Int32
  channels : Int32
}
