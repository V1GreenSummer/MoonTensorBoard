///|
priv struct EventNames {
  mut sequence : UInt64
  mut last_trial : Int64
}

///|
let event_names : EventNames = { sequence: 0UL, last_trial: 0L, }

///|
// The host clock has millisecond resolution. Reserve a distinct fractional
// second for each unnamed trial, including bursts in one clock tick.
fn trial_name() -> String {
  let micros = (@env.now().reinterpret_as_int64() * 1000L).max(
    event_names.last_trial + 1L,
  )
  event_names.last_trial = micros
  let fraction = (1000000L + micros % 1000000L).to_string()
  let mut end = fraction.length()
  while end > 2 && fraction[end - 1] == '0' {
    end -= 1
  }
  (micros / 1000000L).to_string() + "." + fraction[1:end].to_owned()
}

///|
async fn machine_name() -> String {
  let host = @fs.read_text("/proc/sys/kernel/hostname") catch {
    err => {
      if @async.is_being_cancelled() {
        raise err
      }
      @env.get_env_var("HOSTNAME").unwrap_or(
        @env.get_env_var("COMPUTERNAME").unwrap_or("moon"),
      )
    }
  }
  let trimmed = host.trim().to_owned()
  if trimmed.is_empty() ||
    trimmed.contains("/") ||
    trimmed.contains("\\") ||
    trimmed.contains(":") ||
    trimmed.contains("\u0000") {
    "moon"
  } else {
    trimmed
  }
}

///|
async fn process_number() -> String {
  let proc = @fs.realpath("/proc/self") catch {
    err => {
      if @async.is_being_cancelled() {
        raise err
      }
      ""
    }
  }
  if proc.has_prefix("/proc/") {
    let number = @string.parse_int(proc[6:]) catch { _ => 0 }
    if number > 0 {
      return number.to_string()
    }
  }
  match @env.rand(8) {
    Some(bytes) => read64(bytes, 0).to_string()
    None => @env.now().to_string()
  }
}

///|
async fn event_path(prefix : String, suffix : String) -> String {
  guard !suffix.contains("/") &&
    !suffix.contains("\\") &&
    !suffix.contains("\u0000") else {
    raise LogError::Invalid("invalid filename suffix")
  }
  let host = machine_name()
  let pid = process_number()
  let seconds = @env.now() / 1000UL
  while true {
    event_names.sequence += 1UL
    let file = "\{prefix}.out.tfevents.\{seconds}.\{host}.\{pid}.\{event_names.sequence}\{suffix}"
    if prefix.contains("://") || !@fs.exists(file) {
      return file
    }
  }
  abort("unreachable")
}

///|
fn tz_word(data : Bytes, pos : Int32) -> Int32 {
  (data[pos].to_int() << 24) |
  (data[pos + 1].to_int() << 16) |
  (data[pos + 2].to_int() << 8) |
  data[pos + 3].to_int()
}

///|
// Zoneinfo contains an initial 32-bit transition table and, for TZif
// versions 2 and later, a second table with signed 64-bit timestamps.
fn zone_offset(data : Bytes, seconds : Int64) -> Int32? {
  let mut header = 0
  let mut width = 4
  for pass in 0..<2 {
    guard header >= 0 &&
      header <= data.length() - 44 &&
      data[header:header + 4] == b"TZif"[:] else {
      return None
    }
    let counts = Array::makei(6, i => tz_word(data, header + 20 + 4 * i))
    guard counts.all(n => n >= 0 && n <= 1048576) else { return None }
    let times = counts[3]
    let types = counts[4]
    let start = header + 44
    let indices = start + width * times
    let info = indices + times
    let end = info +
      types * 6 +
      counts[5] +
      (width + 4) * counts[2] +
      counts[0] +
      counts[1]
    guard types > 0 && types <= 256 && end <= data.length() else { return None }
    if pass == 0 && data[4] != 0 {
      header = end
      width = 8
      continue
    }
    let mut lo = 0
    let mut hi = times
    while lo < hi {
      let mid = (lo + hi) / 2
      let pos = start + width * mid
      let first = tz_word(data, pos).to_int64()
      let when = if width == 4 {
        first
      } else {
        (first << 32) | (tz_word(data, pos + 4).to_int64() & 4294967295L)
      }
      if when <= seconds {
        lo = mid + 1
      } else {
        hi = mid
      }
    }
    // TZif v2+ can encode recurring future transitions in a POSIX footer.
    if width == 8 &&
      lo == times &&
      end + 2 < data.length() &&
      data[end] == 10 &&
      data[data.length() - 1] == 10 {
      let rule = @utf8.decode(data[end + 1:data.length() - 1]) catch { _ => "" }
      if posix_offset(rule, seconds) is Some(offset) {
        return Some(offset)
      }
    }
    let kind = if lo == 0 { 0 } else { data[indices + lo - 1].to_int() }
    guard kind < types else { return None }
    let offset = tz_word(data, info + 6 * kind)
    guard offset >= -86400 && offset <= 86400 else { return None }
    return Some(offset)
  }
  None
}

///|
async fn local_offset(seconds : Int64) -> Int32 {
  let zone_setting = @env.get_env_var("TZ")
  let path = match zone_setting {
    None => "/etc/localtime"
    Some("") | Some("UTC") | Some("UTC0") | Some("GMT") | Some("GMT0") =>
      return 0
    Some(zone) => {
      let name = if zone.has_prefix(":") { zone[1:].to_owned() } else { zone }
      if name.contains("..") || name.contains("\u0000") {
        return 0
      }
      if name.has_prefix("/") {
        name
      } else {
        "/usr/share/zoneinfo/" + name
      }
    }
  }
  try {
    let f = @fs.open(path, mode=ReadOnly)
    defer f.close()
    let size = f.size()
    guard size >= 44L && size <= 1048576L else { return 0 }
    zone_offset(f.read_exactly(size.to_int()), seconds).unwrap_or(0)
  } catch {
    err => {
      if @async.is_being_cancelled() {
        raise err
      }
      guard zone_setting is Some(zone) else { return 0 }
      let rule = if zone.has_prefix(":") { zone[1:].to_owned() } else { zone }
      posix_offset(rule, seconds).unwrap_or(0)
    }
  }
}

///|
fn calendar_name(
  seconds : Int64,
  offset : Int32,
  host : String,
) -> String raise {
  let stamp = @storage.utc_stamp(seconds + offset.to_int64())
  let month = @string.parse_int(stamp[4:6])
  let months = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov",
    "Dec",
  ]
  months[month - 1] +
  stamp[6:8].to_owned() +
  "_" +
  stamp[9:11].to_owned() +
  "-" +
  stamp[11:13].to_owned() +
  "-" +
  stamp[13:15].to_owned() +
  "_" +
  host
}

///|
async fn run_name() -> String {
  let seconds = (@env.now() / 1000UL).reinterpret_as_int64()
  calendar_name(seconds, local_offset(seconds), machine_name())
}
