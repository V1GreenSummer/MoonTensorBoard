///|
/// Keep Python-only non-finite literals out of the JSON stream protocol.
fn SummaryWriter::python_history(self : SummaryWriter) -> String {
  let out = StringBuilder()
  out.write_char('{')
  let mut first = true
  for key, rows in self.history.rows {
    if !first {
      out.write_string(", ")
    }
    first = false
    scalar_key(out, key)
    out.write_string(": [")
    for i, row in rows {
      let (time, step, value) = row
      if i > 0 {
        out.write_string(", ")
      }
      out.write_char('[')
      out.write_string(time.history_text())
      out.write_string(", ")
      out.write_string(
        match step {
          Some(n) => n.history_text()
          None => "null"
        },
      )
      out.write_string(", ")
      out.write_string(scalar_number(value))
      out.write_char(']')
    }
    out.write_char(']')
  }
  out.write_char('}')
  out.to_string()
}

///|
/// Use this overload when the original type of the timestamp or step must
/// survive export. The usual add_scalars accepts Int64 steps and Double times.
pub async fn[T : NumericSource] SummaryWriter::add_grouped_scalars(
  self : SummaryWriter,
  main_tag : String,
  scalars : Map[String, T],
  step? : ScalarCoordinate,
  walltime? : ScalarCoordinate,
  input_warn~ : (String) -> Unit = message => println(message),
) -> Unit {
  if scalars.is_empty() {
    guard self.tensorboardx else { raise LogError::Invalid("empty scalars") }
    self.ensure_open()
    return
  }
  let time = walltime.unwrap_or_else(() => {
    Floating(if self.tensorboardx { clock() } else { self.timestamp() })
  })
  self.group_scalars(main_tag, scalars, step, time, input_warn, t => {
    if self.tensorboardx {
      make_np(t, warn=input_warn).scalar()
    } else {
      t.to_numeric_array().scalar()
    }
  })
}
