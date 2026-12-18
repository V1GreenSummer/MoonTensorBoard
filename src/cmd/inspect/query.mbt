///|
priv struct Query {
  tag : String?
  first : Int64?
  last : Int64?
  csv : Bool
}

///|
fn Query::includes(self : Query, step : Int64) -> Bool {
  if self.first is Some(lo) && step < lo {
    return false
  }
  if self.last is Some(hi) && step > hi {
    return false
  }
  true
}

///|
fn parse_query(args : Array[String]) -> Query raise {
  let usage = "usage: inspect <file> [--tag NAME] [--from STEP] [--to STEP] [--csv]"
  guard args.length() >= 2 else { fail(usage) }
  let mut tag = None
  let mut first = None
  let mut last = None
  let mut csv = false
  let mut i = 2
  while i < args.length() {
    let key = args[i]
    i += 1
    if key == "--csv" && !csv {
      csv = true
      continue
    }
    guard i < args.length() else { fail(usage) }
    let value = args[i]
    match key {
      "--tag" if tag is None => tag = Some(value)
      "--from" if first is None => first = Some(@string.parse_int64(value))
      "--to" if last is None => last = Some(@string.parse_int64(value))
      _ => fail(usage)
    }
    i += 1
  }
  if first is Some(lo) && last is Some(hi) && lo > hi {
    fail("--from must not exceed --to")
  }
  { tag, first, last, csv, }
}

///|
fn csv_tag(tag : String) -> String {
  let escaped = tag.split("\"").join("\"\"")
  "\"\{escaped}\""
}
