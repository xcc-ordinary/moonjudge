// Tests for bounded double-sequence validation.

///|
fn raised_db(action : () -> Unit raise @checker.CheckError) -> Bool {
  try {
    action()
    false
  } catch {
    @checker.CheckError(_) => true
  }
}

///|
test "double bounds accept in-range values in any layout" {
  @checkers.check_double_bounds("0.5 -1.25 3.0", -2.0, 3.0)
  @checkers.check_double_bounds("1.0\n2.0\n", 1.0, 2.0)
  @checkers.check_double_bounds("", 0.0, 1.0)
  @checkers.check_double_bounds("1.0 2", 0.0, 2.0)
}

///|
test "double bounds are inclusive" {
  @checkers.check_double_bounds("-2.0 3.0", -2.0, 3.0)
}

///|
test "double bounds reject out-of-range values" {
  assert_eq(
    raised_db(() => @checkers.check_double_bounds("3.01", 0.0, 3.0)),
    true,
  )
  assert_eq(
    raised_db(() => @checkers.check_double_bounds("-0.1", 0.0, 3.0)),
    true,
  )
}

///|
test "double bounds reject malformed or trailing content" {
  assert_eq(
    raised_db(() => @checkers.check_double_bounds("1.0 x", 0.0, 2.0)),
    true,
  )
  assert_eq(
    raised_db(() => @checkers.check_double_bounds("01.0", 0.0, 2.0)),
    true,
  )
}
