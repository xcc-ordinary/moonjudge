// Floating-point checkers with absolute/relative tolerance (testlib style).

///|
fn dabs(x : Double) -> Double {
  if x < 0.0 {
    -x
  } else {
    x
  }
}

///|
/// Tolerance test: |a-b| <= eps * max(1, |a|, |b|).
/// Non-finite operands are close only to themselves (NaN to nothing); a
/// non-finite or negative eps never accepts. When |a-b| overflows to infinity
/// (finite operands of opposite sign), both sides are halved before comparing,
/// so two overflowing infinities can never mask a real mismatch.
pub fn double_close(a : Double, b : Double, eps : Double) -> Bool {
  if !a.is_finite() || !b.is_finite() {
    return a == b
  }
  if !eps.is_finite() || eps < 0.0 {
    return false
  }
  let diff = dabs(a - b)
  let mut scale = 1.0
  if dabs(a) > scale {
    scale = dabs(a)
  }
  if dabs(b) > scale {
    scale = dabs(b)
  }
  if diff.is_finite() {
    diff <= eps * scale
  } else {
    // |a-b| overflowed: halve both sides (exact at these magnitudes).
    dabs(a / 2.0 - b / 2.0) <= (eps / 2.0) * scale
  }
}

///|
/// Check the output is a single double close to `expected` within `eps`
/// (default 1.0e-6), followed by EOF.
pub fn check_double(
  output : String,
  expected : Double,
  eps? : Double,
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  let got = s.read_double()
  s.read_eof()
  let tol = eps.unwrap_or(1.0e-6)
  if !double_close(got, expected, tol) {
    raise @checker.check_error("expected \{expected}, got \{got} (eps=\{tol})")
  }
}

///|
/// Check the output is exactly `expected.length()` doubles, each close to the
/// corresponding expected value within `eps` (default 1.0e-6), followed by EOF.
pub fn check_doubles(
  output : String,
  expected : ArrayView[Double],
  eps? : Double,
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  let tol = eps.unwrap_or(1.0e-6)
  for i in 0..<expected.length() {
    let got = s.read_double()
    if !double_close(got, expected[i], tol) {
      raise @checker.check_error(
        "mismatch at \{i}: expected \{expected[i]}, got \{got}",
      )
    }
  }
  s.read_eof()
}

///|
/// Check the output is a permutation (multiset) of `expected` doubles, matched
/// within `eps` (default 1.0e-6) after sorting both sides, followed by EOF.
pub fn check_unordered_doubles(
  output : String,
  expected : ArrayView[Double],
  eps? : Double,
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  let got : Array[Double] = []
  while true {
    s.skip_space()
    if s.eof() {
      break
    }
    got.push(s.read_double())
  }
  s.read_eof()
  if got.length() != expected.length() {
    raise @checker.check_error(
      "wrong count: expected \{expected.length()}, got \{got.length()}",
    )
  }
  let exp : Array[Double] = []
  for x in expected {
    exp.push(x)
  }
  got.sort()
  exp.sort()
  let tol = eps.unwrap_or(1.0e-6)
  for i in 0..<got.length() {
    if !double_close(got[i], exp[i], tol) {
      raise @checker.check_error("multiset mismatch at position \{i}")
    }
  }
}

///|
/// Check the output is a well-formed strict double sequence of any length
/// with every value inside the inclusive bounds `[min, max]`, followed by EOF.
/// An empty output is accepted (zero values). Bounds are checked exactly,
/// without tolerance — use `check_doubles` for tolerance against a reference.
pub fn check_double_bounds(
  output : String,
  min : Double,
  max : Double,
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  // NaN bounds make every comparison false, which would accept any output;
  // inverted bounds are a configuration error too. Both are reported up front.
  s.ensure(
    !min.is_nan() && !max.is_nan(),
    "check_double_bounds: bounds must not be NaN",
  )
  s.ensure(
    min <= max,
    "check_double_bounds: require min <= max (got [\{min}, \{max}])",
  )
  let mut i = 0
  while true {
    s.skip_space()
    if s.eof() {
      break
    }
    let v = s.read_double()
    if v < min || v > max {
      raise @checker.check_error(
        "double \{v} at position \{i} outside [\{min}, \{max}]",
      )
    }
    i = i + 1
  }
  s.read_eof()
}
