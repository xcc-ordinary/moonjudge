// Regression: next_double stays finite and in range even for extreme spans.

///|
test "next_double survives overflowing spans" {
  let rng = @gen.Rng::new(7UL)
  for _ in 0..<200 {
    let v = rng.next_double(-1.7e308, 1.7e308)
    assert_eq(v.is_finite(), true)
    assert_eq(v >= -1.7e308 && v <= 1.7e308, true)
  }
}

///|
test "next_double normal range deterministic and in range" {
  let a = @gen.Rng::new(42UL)
  let b = @gen.Rng::new(42UL)
  for _ in 0..<50 {
    let x = a.next_double(-1.0, 1.0)
    assert_eq(x, b.next_double(-1.0, 1.0))
    assert_eq(x >= -1.0 && x < 1.0, true)
  }
}

///|
test "next_double degenerate interval returns min" {
  let rng = @gen.Rng::new(3UL)
  for _ in 0..<10 {
    assert_eq(rng.next_double(2.5, 2.5), 2.5)
  }
}
