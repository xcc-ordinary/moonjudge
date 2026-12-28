// Tests for the Floats compare mode: token sequences with float tolerance.

///|
test "floats: identical mixed tokens pass" {
  assert_eq(
    @stress.compare(
      "Case #1: 3.5",
      "Case #1: 3.5",
      @stress.CompareMode::Floats(1.0e-6),
    ),
    None,
  )
}

///|
test "floats: numeric tokens within eps pass" {
  assert_eq(
    @stress.compare(
      "1.0 2.0",
      "1.0000001 2.0",
      @stress.CompareMode::Floats(1.0e-6),
    ),
    None,
  )
  assert_eq(
    @stress.compare("2", "2.0", @stress.CompareMode::Floats(1.0e-9)),
    None,
  )
}

///|
test "floats: numeric tokens outside eps fail" {
  match @stress.compare("1.0", "1.01", @stress.CompareMode::Floats(1.0e-6)) {
    Some(r) => assert_eq(r.contains("float mismatch"), true)
    None => assert_eq(true, false)
  }
}

///|
test "floats: differing non-numeric tokens fail" {
  match
    @stress.compare("yes 1.0", "no 1.0", @stress.CompareMode::Floats(1.0e-6)) {
    Some(r) => assert_eq(r.contains("token mismatch"), true)
    None => assert_eq(true, false)
  }
  match @stress.compare("nan", "1.0", @stress.CompareMode::Floats(1.0e-6)) {
    Some(r) => assert_eq(r.contains("token mismatch"), true)
    None => assert_eq(true, false)
  }
}

///|
test "floats: token count mismatch fails" {
  match @stress.compare("1.0 2.0", "1.0", @stress.CompareMode::Floats(1.0e-6)) {
    Some(r) => assert_eq(r.contains("token count"), true)
    None => assert_eq(true, false)
  }
}

///|
test "floats: whitespace layout is ignored" {
  assert_eq(
    @stress.compare(
      "a 1.0\nb",
      "a\t1.0  b",
      @stress.CompareMode::Floats(1.0e-6),
    ),
    None,
  )
}

///|
test "floats: stress loop tolerates tiny numeric drift" {
  let fail = @stress.stress_inprocess(
    50,
    7UL,
    s => "\{s % 1000UL}",
    input => {
      let n = @checker.InStream::new(input).read_int() catch { _ => 0L }
      "\{n.to_double() / 3.0}"
    },
    input => {
      let n = @checker.InStream::new(input).read_int() catch { _ => 0L }
      "\{n.to_double() / 3.0 + 1.0e-9}"
    },
    @stress.CompareMode::Floats(1.0e-6),
  )
  assert_eq(fail is None, true)
}
