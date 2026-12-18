///|
/// Preserve the original JSON type for grouped scalar history. Event fields
/// have fixed types and are converted separately.
pub(all) enum ScalarCoordinate {
  Integer(Int64)
  Floating(Double)
  Boolean(Bool)
}

///|
pub fn ScalarCoordinate::event_step(
  self : ScalarCoordinate,
) -> Int64 raise LogError {
  match self {
    Integer(n) => n
    Boolean(b) => if b { 1L } else { 0L }
    Floating(n) => {
      guard n >= -9223372036854775808.0 && n < 9223372036854775808.0 else {
        raise LogError::Invalid("global_step outside Int64 range")
      }
      n.to_int64()
    }
  }
}

///|
pub fn ScalarCoordinate::event_time(self : ScalarCoordinate) -> Double {
  match self {
    Integer(n) => n.to_double()
    Floating(n) => n
    Boolean(b) => if b { 1.0 } else { 0.0 }
  }
}

///|
pub fn ScalarCoordinate::history_text(self : ScalarCoordinate) -> String {
  match self {
    Integer(n) => n.to_string()
    Floating(n) => scalar_number(n)
    Boolean(b) => b.to_string()
  }
}

///|
pub fn ScalarCoordinate::as_json(self : ScalarCoordinate) -> Json {
  match self {
    Integer(n) => Json::number(n.to_double(), repr=n.to_string())
    Floating(n) => Json::number(n)
    Boolean(b) => Json::boolean(b)
  }
}
