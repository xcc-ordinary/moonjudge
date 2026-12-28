// Regression: DAG edge-list validation (cycles, duplicates, range, garbage).

///|
test "check_dag accepts chain, diamond and empty graph" {
  @checkers.check_dag("1 2\n2 3\n1 3\n", 3L, 3L)
  @checkers.check_dag("1 2\n1 3\n2 4\n3 4", 4L, 4L)
  @checkers.check_dag("", 1L, 0L)
  @checkers.check_dag("", 5L, 0L)
}

///|
test "check_dag rejects two- and three-cycles" {
  let two = try {
    @checkers.check_dag("1 2\n2 1", 2L, 2L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(two is Some(_), true)
  let three = try {
    @checkers.check_dag("1 2\n2 3\n3 1", 3L, 3L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(three is Some(_), true)
}

///|
test "check_dag rejects self loop and duplicate directed edge" {
  let loop_ = try {
    @checkers.check_dag("1 1\n2 3", 3L, 2L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(loop_ is Some(_), true)
  let dup = try {
    @checkers.check_dag("1 2\n1 2", 3L, 2L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(dup is Some(_), true)
}

///|
test "check_dag rejects out-of-range vertex and bad m" {
  let vertex = try {
    @checkers.check_dag("1 4\n2 3", 3L, 2L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(vertex is Some(_), true)
  let bad_m = try {
    @checkers.check_dag("1 2\n2 3\n1 3", 3L, 4L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(bad_m is Some(_), true)
}

///|
test "check_dag rejects wrong edge count and trailing garbage" {
  let missing = try {
    @checkers.check_dag("1 2", 3L, 2L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(missing is Some(_), true)
  let extra = try {
    @checkers.check_dag("1 2\n2 3\n1 3\n1 2", 3L, 3L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(extra is Some(_), true)
}

///|
test "check_dag accepts disconnected components" {
  @checkers.check_dag("1 2\n3 4\n5 6", 6L, 3L)
}
