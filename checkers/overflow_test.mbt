// Regression: composed checkers must reject beyond-Int64 integers,
// not accept them as wrapped negatives (acceptance-review finding).

///|
fn raised_ov(action : () -> Unit raise @checker.CheckError) -> Bool {
  try {
    action()
    false
  } catch {
    @checker.CheckError(_) => true
  }
}

///|
test "check_int_sequence rejects wrapped overflow integers" {
  assert_eq(
    raised_ov(() => @checkers.check_int_sequence("9223372036854775808")),
    true,
  )
  assert_eq(
    raised_ov(() => @checkers.check_int_sequence("1 -9223372036854775809")),
    true,
  )
}

///|
test "check_ints rejects overflow even inside the widest bounds" {
  assert_eq(
    raised_ov(
      () =>
        @checkers.check_ints(
          "9223372036854775808",
          1,
          min=-9223372036854775808L,
          max=9223372036854775807L,
        ),
    ),
    true,
  )
}

///|
test "check_ints accepts the exact Int64 extremes" {
  @checkers.check_ints("9223372036854775807 -9223372036854775808", 2)
}
