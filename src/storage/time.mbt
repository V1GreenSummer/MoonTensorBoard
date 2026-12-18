///|
pub fn utc_stamp(seconds : Int64) -> String raise UploadError {
  guard seconds >= 0L && seconds <= 253402300799L else {
    raise InvalidTimestamp
  }
  let mut days = (seconds / 86400L).to_int()
  let time = (seconds % 86400L).to_int()
  let mut year = 1970
  fn leap(y : Int32) -> Bool {
    y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)
  }
  while true {
    let span = if leap(year) { 366 } else { 365 }
    if days < span {
      break
    }
    days -= span
    year += 1
  }
  let lengths = [
    31,
    if leap(year) {
      29
    } else {
      28
    },
    31,
    30,
    31,
    30,
    31,
    31,
    30,
    31,
    30,
    31,
  ]
  let mut month = 0
  while days >= lengths[month] {
    days -= lengths[month]
    month += 1
  }
  fn two(n : Int32) -> String {
    if n < 10 {
      "0" + n.to_string()
    } else {
      n.to_string()
    }
  }
  year.to_string() +
  two(month + 1) +
  two(days + 1) +
  "T" +
  two(time / 3600) +
  two(time / 60 % 60) +
  two(time % 60) +
  "Z"
}
