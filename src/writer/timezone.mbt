///|
/// Parse a POSIX TZ string. The numeric offset is added to local time
/// to get UTC, the reverse of the offset used by calendar_name.
fn posix_offset(zone : String, seconds : Int64) -> Int32? {
  try parse_timezone(zone, seconds) catch {
    _ => None
  } noraise {
    n => Some(n)
  }
}

///|
fn parse_timezone(zone : String, seconds : Int64) -> Int32 raise {
  let mut pos = 0
  let size = zone.length()
  let invalid = LogError::Invalid("invalid TZ rule")
  fn take(c : UInt16) -> Bool {
    if pos < size && zone[pos] == c {
      pos += 1
      true
    } else {
      false
    }
  }
  fn label() -> Unit raise {
    let quoted = take('<')
    let start = pos
    while pos < size {
      let c = zone[pos]
      if (c >= 'A' && c <= 'Z') ||
        (c >= 'a' && c <= 'z') ||
        (quoted && (c == '+' || c == '-' || (c >= '0' && c <= '9'))) {
        pos += 1
      } else {
        break
      }
    }
    guard pos - start >= 3 && (!quoted || take('>')) else { raise invalid }
  }
  fn number(min : Int32, max : Int32) -> Int32 raise {
    let start = pos
    let mut n = 0
    while pos < size && zone[pos] >= '0' && zone[pos] <= '9' {
      n = n * 10 + zone[pos].to_int() - 48
      guard n <= max else { raise invalid }
      pos += 1
    }
    guard pos > start && n >= min else { raise invalid }
    n
  }
  fn clock(limit : Int32) -> Int32 raise {
    let negative = take('-')
    if !negative {
      ignore(take('+'))
    }
    let mut value = number(0, limit) * 3600
    if take(':') {
      value += number(0, 59) * 60
      if take(':') {
        value += number(0, 59)
      }
    }
    if negative {
      -value
    } else {
      value
    }
  }
  label()
  let standard = -clock(24)
  if pos == size {
    return standard
  }
  label()
  let summer = if pos < size && zone[pos] != ',' {
    -clock(24)
  } else {
    standard + 3600
  }
  let stamp = @storage.utc_stamp(seconds)
  let year = @string.parse_int(stamp[:4])
  let leap = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
  let lengths = [
    31,
    if leap {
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
  let y = year - 1
  let jan = (year - 1970) * 365 + y / 4 - y / 100 + y / 400 - 477
  fn transition(before : Int32) -> Int64 raise {
    guard take(',') else { raise invalid }
    let day = if take('M') {
      let month = number(1, 12)
      guard take('.') else { raise invalid }
      let week = number(1, 5)
      guard take('.') else { raise invalid }
      let weekday = number(0, 6)
      let mut first = 0
      for i in 0..<(month - 1) {
        first += lengths[i]
      }
      let delta = (weekday + 7 - (jan + first + 4) % 7) % 7 + 7 * (week - 1)
      first + (if delta >= lengths[month - 1] { delta - 7 } else { delta })
    } else if take('J') {
      let d = number(1, 365)
      if leap && d >= 60 {
        d
      } else {
        d - 1
      }
    } else {
      number(0, 365)
    }
    let at = if take('/') { clock(167) } else { 7200 }
    (jan + day).to_int64() * 86400L + (at - before).to_int64()
  }
  let start = transition(standard)
  let end = transition(summer)
  guard pos == size else { raise invalid }
  let active = if start < end {
    seconds >= start && seconds < end
  } else {
    start != end && (seconds >= start || seconds < end)
  }
  if active {
    summer
  } else {
    standard
  }
}
