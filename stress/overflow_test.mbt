// Regression: compare modes must surface beyond-Int64 tokens as parse
// errors, never as wrapped negative values (acceptance-review finding).

///|
test "ints compare rejects out-of-Int64 tokens instead of wrapping" {
  match
    @stress.compare(
      "9223372036854775807",
      "9223372036854775808",
      @stress.CompareMode::Ints,
    ) {
    Some(r) => assert_eq(r.contains("parse error"), true)
    None => assert_eq(true, false)
  }
  match
    @stress.compare(
      "0",
      "-9223372036854775809",
      @stress.CompareMode::UnorderedInts,
    ) {
    Some(r) => assert_eq(r.contains("parse error"), true)
    None => assert_eq(true, false)
  }
}

///|
test "ints compare accepts the exact Int64 extremes" {
  assert_eq(
    @stress.compare(
      "9223372036854775807 -9223372036854775808",
      "9223372036854775807 -9223372036854775808",
      @stress.CompareMode::Ints,
    ),
    None,
  )
}
