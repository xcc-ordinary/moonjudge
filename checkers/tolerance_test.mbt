// Regression: tolerance comparison must never accept via infinity arithmetic.

///|
test "double_close rejects non-finite expected and tolerance" {
  let inf = 1.0e308 * 10.0
  let nan = inf - inf
  assert_eq(@checkers.double_close(1.0, inf, 1.0e-6), false)
  assert_eq(@checkers.double_close(inf, inf, 1.0e-6), true)
  assert_eq(@checkers.double_close(1.0, nan, 1.0e-6), false)
  assert_eq(@checkers.double_close(1.0, 2.0, inf), false)
  assert_eq(@checkers.double_close(1.0, 1.0, nan), false)
  assert_eq(@checkers.double_close(1.0, 1.0, -1.0), false)
}

///|
test "double_close overflow-safe on opposite-sign extremes" {
  // True |a-b| = 3.4e308; eps*scale = 3.06e308 -> must reject even though
  // both sides overflow to infinity in naive arithmetic.
  assert_eq(@checkers.double_close(1.7e308, -1.7e308, 1.8), false)
  // eps*scale = 4.25e308 >= 3.4e308 -> genuinely close, must accept.
  assert_eq(@checkers.double_close(1.7e308, -1.7e308, 2.5), true)
}

///|
test "double_close normal behavior unchanged" {
  assert_eq(@checkers.double_close(1.0, 1.0, 0.0), true)
  assert_eq(@checkers.double_close(1.0, 1.0000001, 1.0e-6), true)
  assert_eq(@checkers.double_close(-1.0, 1.0, 0.5), false)
  assert_eq(@checkers.double_close(0.0, 5.0e-7, 1.0e-6), true)
}

///|
test "check_double rejects infinite expected value" {
  let inf = 1.0e308 * 10.0
  let r = try {
    @checkers.check_double("1.0", inf)
    None
  } catch {
    @checker.CheckError(msg) => Some(msg)
  }
  assert_eq(r is Some(_), true)
}
