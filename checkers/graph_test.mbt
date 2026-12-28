// Regression: simple-graph edge-list validation.

///|
test "check_simple_graph accepts triangle and empty graph" {
  @checkers.check_simple_graph("1 2\n2 3\n1 3\n", 3L, 3L)
  @checkers.check_simple_graph("", 1L, 0L)
  @checkers.check_simple_graph("", 5L, 0L)
}

///|
test "check_simple_graph accepts reversed duplicate-free orientation" {
  @checkers.check_simple_graph("2 1\n3 2\n3 1", 3L, 3L)
}

///|
test "check_simple_graph rejects duplicate edge in either orientation" {
  let r = try {
    @checkers.check_simple_graph("1 2\n2 1\n2 3", 3L, 3L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(r is Some(_), true)
}

///|
test "check_simple_graph rejects self loop" {
  let r = try {
    @checkers.check_simple_graph("1 1\n2 3", 3L, 2L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(r is Some(_), true)
}

///|
test "check_simple_graph rejects out-of-range vertex and bad m" {
  let vertex = try {
    @checkers.check_simple_graph("1 4\n2 3", 3L, 2L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(vertex is Some(_), true)
  let bad_m = try {
    @checkers.check_simple_graph("1 2\n2 3\n1 3", 3L, 4L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(bad_m is Some(_), true)
}

///|
test "check_simple_graph rejects wrong edge count and trailing garbage" {
  let missing = try {
    @checkers.check_simple_graph("1 2", 3L, 2L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(missing is Some(_), true)
  let extra = try {
    @checkers.check_simple_graph("1 2\n2 3\n1 3\n1 2", 3L, 3L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(extra is Some(_), true)
}
