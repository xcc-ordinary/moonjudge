// Regression: extreme-range sampling must not trap or wrap.

///|
test "next_int full Int64 range does not trap and is reproducible" {
  let a = @gen.Rng::new(7UL)
  let b = @gen.Rng::new(7UL)
  let mut seen_diff = false
  let mut prev : Int64 = 0L
  for i in 0..<16 {
    let x = a.next_int(-9223372036854775808L, 9223372036854775807L)
    let y = b.next_int(-9223372036854775808L, 9223372036854775807L)
    assert_eq(x, y)
    if i > 0 && x != prev {
      seen_diff = true
    }
    prev = x
  }
  assert_eq(seen_diff, true)
}

///|
test "next_int two-value range at the negative extreme" {
  let r = @gen.Rng::new(3UL)
  let mut lo = false
  let mut hi = false
  for _ in 0..<32 {
    let x = r.next_int(-9223372036854775808L, -9223372036854775807L)
    if x == -9223372036854775808L {
      lo = true
    }
    if x == -9223372036854775807L {
      hi = true
    }
  }
  assert_eq(lo && hi, true)
}

///|
test "next_int singleton range returns the bound" {
  let r = @gen.Rng::new(1UL)
  for _ in 0..<8 {
    assert_eq(r.next_int(5L, 5L), 5L)
  }
}

///|
test "distinct_ints over the full Int64 range stays unique and reproducible" {
  let r = @gen.Rng::new(11UL)
  let a = r.distinct_ints(6, -9223372036854775808L, 9223372036854775807L)
  assert_eq(a.length(), 6)
  for i in 0..<6 {
    for j in (i + 1)..<6 {
      assert_eq(a[i] != a[j], true)
    }
  }
  let r2 = @gen.Rng::new(11UL)
  assert_eq(r2.distinct_ints(6, -9223372036854775808L, 9223372036854775807L), a)
}

///|
test "distinct_ints normal range unchanged semantics" {
  let r = @gen.Rng::new(5UL)
  let a = r.distinct_ints(4, 1L, 10L)
  assert_eq(a.length(), 4)
  for i in 0..<4 {
    assert_eq(a[i] >= 1L && a[i] <= 10L, true)
    for j in (i + 1)..<4 {
      assert_eq(a[i] != a[j], true)
    }
  }
}
