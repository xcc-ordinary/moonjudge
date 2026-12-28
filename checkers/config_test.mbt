// Configuration guards: a checker that cannot judge anything must report the
// configuration error instead of passing vacuously.

///|
fn raised_cfg(action : () -> Unit raise @checker.CheckError) -> Bool {
  try {
    action()
    false
  } catch {
    @checker.CheckError(_) => true
  }
}

///|
test "count-taking checkers reject negative counts" {
  assert_eq(raised_cfg(() => @checkers.check_ints("", -1)), true)
  assert_eq(raised_cfg(() => @checkers.check_ints("1 2", -1)), true)
  assert_eq(raised_cfg(() => @checkers.check_permutation("", -1)), true)
  assert_eq(raised_cfg(() => @checkers.check_set_ints("", -1)), true)
  assert_eq(raised_cfg(() => @checkers.check_int_matrix("", -1, 2)), true)
  assert_eq(raised_cfg(() => @checkers.check_int_matrix("", 2, -1)), true)
}

///|
test "zero counts still accept an empty output" {
  @checkers.check_ints("", 0)
  @checkers.check_permutation("", 0)
  @checkers.check_set_ints("", 0)
  @checkers.check_int_matrix("", 0, 0)
}

///|
test "check_double_bounds rejects NaN and inverted bounds" {
  let inf = 1.0e308 * 10.0
  let nan = inf - inf
  assert_eq(
    raised_cfg(() => @checkers.check_double_bounds("1", nan, 1.0)),
    true,
  )
  assert_eq(
    raised_cfg(() => @checkers.check_double_bounds("1", 1.0, nan)),
    true,
  )
  assert_eq(
    raised_cfg(() => @checkers.check_double_bounds("1", 2.0, 1.0)),
    true,
  )
}

///|
test "check_double_bounds still accepts infinite and valid bounds" {
  let inf = 1.0e308 * 10.0
  @checkers.check_double_bounds("1.0 -1.0", -inf, inf)
  @checkers.check_double_bounds("0.5", 0.0, 1.0)
  @checkers.check_double_bounds("", 0.0, 1.0)
}
