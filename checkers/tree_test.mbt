// Regression: spanning-tree validation accepts trees and rejects everything else.

///|
test "check_spanning_tree accepts path and star" {
  @checkers.check_spanning_tree("1 2\n2 3\n3 4\n", 4L)
  @checkers.check_spanning_tree("1 2\n1 3\n1 4", 4L)
}

///|
test "check_spanning_tree n=1 accepts empty output" {
  @checkers.check_spanning_tree("", 1L)
  @checkers.check_spanning_tree("\n", 1L)
}

///|
test "check_spanning_tree rejects duplicate edge" {
  let r = try {
    @checkers.check_spanning_tree("1 2\n1 2\n3 4", 4L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(r is Some(_), true)
}

///|
test "check_spanning_tree rejects cycle" {
  let r = try {
    @checkers.check_spanning_tree("1 2\n2 3\n1 3", 4L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(r is Some(_), true)
}

///|
test "check_spanning_tree rejects self loop" {
  let r = try {
    @checkers.check_spanning_tree("1 1\n2 3\n3 4", 4L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(r is Some(_), true)
}

///|
test "check_spanning_tree rejects out-of-range vertex" {
  let r = try {
    @checkers.check_spanning_tree("1 5\n2 3\n3 4", 4L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(r is Some(_), true)
}

///|
test "check_spanning_tree rejects missing edges and trailing garbage" {
  let missing = try {
    @checkers.check_spanning_tree("1 2\n2 3", 4L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(missing is Some(_), true)
  let extra = try {
    @checkers.check_spanning_tree("1 2\n2 3\n3 4\n5 6", 4L)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(extra is Some(_), true)
}
