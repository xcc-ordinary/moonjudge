// White-box regression: the stress comparator's tolerance must be overflow-safe.

///|
test "close_enough hardened against overflow and non-finite tolerance" {
  let inf = 1.0e308 * 10.0
  assert_eq(close_enough(1.7e308, -1.7e308, 1.8), false)
  assert_eq(close_enough(1.7e308, -1.7e308, 2.5), true)
  assert_eq(close_enough(1.0, 2.0, inf), false)
  assert_eq(close_enough(1.0, inf, 1.0e-6), false)
  assert_eq(close_enough(1.0, 1.0, 0.0), true)
}

///|
test "compare Doubles/Floats reject overflow-inflated tolerance" {
  assert_eq(
    compare("1.7e308", "-1.7e308", CompareMode::Doubles(1.8)) is Some(_),
    true,
  )
  assert_eq(
    compare("1.7e308", "-1.7e308", CompareMode::Doubles(2.5)) is None,
    true,
  )
  assert_eq(
    compare("x 1.7e308", "x -1.7e308", CompareMode::Floats(1.8)) is Some(_),
    true,
  )
}
