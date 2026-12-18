///|
test "inspect accepts inclusive step bounds and rejects invalid queries" {
  let q = parse_query(["inspect", "events", "--from", "-1", "--to", "0"])
  assert_true(q.includes(-1L) && q.includes(0L))
  assert_false(q.includes(-2L) || q.includes(1L))
  for
    flags in [
      ["--tag"],
      ["--to", "bad"],
      ["--from", "2", "--to", "1"],
      ["--csv", "--csv"],
      ["--unknown"],
    ] {
    assert_true(
      (Ok(parse_query(["inspect", "events"] + flags)) catch { e => Err(e) })
      is Err(_),
    )
  }
}

///|
test "CSV tags preserve commas, quotes and line breaks" {
  assert_eq(csv_tag("a,\"b\"\nc"), "\"a,\"\"b\"\"\nc\"")
}
