// Tests for matrix-shaped output validation.

///|
fn raised_mx(action : () -> Unit raise @checker.CheckError) -> Bool {
  try {
    action()
    false
  } catch {
    @checker.CheckError(_) => true
  }
}

///|
test "int matrix accepts row-major values in any whitespace layout" {
  @checkers.check_int_matrix("1 2 3\n4 5 6\n", 2, 3)
  @checkers.check_int_matrix("1 2 3 4 5 6", 2, 3)
  @checkers.check_int_matrix("7", 1, 1, min=0L, max=10L)
  @checkers.check_int_matrix("", 0, 0)
}

///|
test "int matrix rejects wrong count, bounds, malformed cells" {
  assert_eq(raised_mx(() => @checkers.check_int_matrix("1 2 3", 2, 3)), true)
  assert_eq(
    raised_mx(() => @checkers.check_int_matrix("1 2 3 4", 1, 3)),
    true,
  )
  assert_eq(
    raised_mx(() => @checkers.check_int_matrix("5 11", 1, 2, max=10L)),
    true,
  )
  assert_eq(raised_mx(() => @checkers.check_int_matrix("1 x", 1, 2)), true)
}
