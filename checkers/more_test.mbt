// Tests for unordered-double and token-sequence checkers.

///|
fn raised_m(action : () -> Unit raise @checker.CheckError) -> Bool {
  try {
    action()
    false
  } catch {
    @checker.CheckError(_) => true
  }
}

///|
test "unordered doubles accepts shuffled within eps" {
  @checkers.check_unordered_doubles("2.0 1.0 3.0", [1.0, 2.0, 3.0])
  @checkers.check_unordered_doubles("1.0000001 2.0", [2.0, 1.0])
}

///|
test "unordered doubles rejects wrong multiset" {
  assert_eq(
    raised_m(() => @checkers.check_unordered_doubles("1.0 1.0", [1.0, 2.0])),
    true,
  )
  assert_eq(
    raised_m(() => @checkers.check_unordered_doubles("1.0", [1.0, 2.0])),
    true,
  )
}

///|
test "tokens exact sequence" {
  @checkers.check_tokens("alpha beta gamma", ["alpha", "beta", "gamma"])
  assert_eq(
    raised_m(() => @checkers.check_tokens("alpha beta", ["beta", "alpha"])),
    true,
  )
  assert_eq(
    raised_m(() => @checkers.check_tokens("alpha", ["alpha", "beta"])),
    true,
  )
}

///|
test "tokens ignore case" {
  @checkers.check_tokens("YES No", ["yes", "no"], ignore_case=true)
  assert_eq(
    raised_m(() => @checkers.check_tokens("YES", ["no"], ignore_case=true)),
    true,
  )
}

///|
test "set ints accepts distinct in any order" {
  @checkers.check_set_ints("3 1 2", 3)
  @checkers.check_set_ints("-5 0 7", 3)
  @checkers.check_set_ints("", 0)
}

///|
test "set ints rejects duplicates, wrong count, trailing content" {
  assert_eq(raised_m(() => @checkers.check_set_ints("1 2 2", 3)), true)
  assert_eq(raised_m(() => @checkers.check_set_ints("1 2", 3)), true)
  assert_eq(raised_m(() => @checkers.check_set_ints("1 2 3 4", 3)), true)
  assert_eq(raised_m(() => @checkers.check_set_ints("1 x", 2)), true)
}

///|
test "lines exact match with and without trailing newline" {
  @checkers.check_lines("ab\ncd\n", ["ab", "cd"])
  @checkers.check_lines("ab\ncd", ["ab", "cd"])
  @checkers.check_lines("ab\r\ncd\r\n", ["ab", "cd"])
  @checkers.check_lines("", [])
  @checkers.check_lines("\n", [""])
}

///|
test "lines rejects mismatch, missing line, extra blank line" {
  assert_eq(
    raised_m(() => @checkers.check_lines("ab\nxx\n", ["ab", "cd"])),
    true,
  )
  assert_eq(raised_m(() => @checkers.check_lines("ab\n", ["ab", "cd"])), true)
  assert_eq(raised_m(() => @checkers.check_lines("ab\n\n", ["ab"])), true)
  assert_eq(raised_m(() => @checkers.check_lines("ab", [])), true)
}
