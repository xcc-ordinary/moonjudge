// Additional testlib-style built-in checkers.

///|
/// Check the output is a permutation of 1..n (each integer appears once).
pub fn check_permutation(
  output : String,
  n : Int32,
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  s.ensure(n >= 0, "check_permutation: n must be >= 0 (got \{n})")
  let got : Array[Int64] = []
  for _ in 0..<n {
    got.push(s.read_int())
  }
  s.read_eof()
  sort_i64(got)
  for i in 0..<n {
    if got[i] != (i + 1).to_int64() {
      raise @checker.check_error("not a permutation of 1..\{n}")
    }
  }
}

///|
/// Check the output is a single case-insensitive "yes" or "no" token.
pub fn check_yes_no(output : String) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  let t = s.read_token()
  s.read_eof()
  let ls = lower(t)
  if ls != "yes" && ls != "no" {
    raise @checker.check_error("expected yes/no, got \{t}")
  }
}

///|
/// Check the output is exactly one token equal to `expected`.
pub fn check_token(
  output : String,
  expected : String,
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  let t = s.read_token()
  s.read_eof()
  if t != expected {
    raise @checker.check_error("expected token \{expected}, got \{t}")
  }
}

///|
/// Check the output is a well-formed strict double sequence of any length.
pub fn check_double_sequence(output : String) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  while true {
    s.skip_space()
    if s.eof() {
      break
    }
    let _ = s.read_double()
  }
  s.read_eof()
}

///|
fn lower(t : String) -> String {
  let a : Array[Char] = []
  for c in t.to_array() {
    a.push(c.to_ascii_lowercase())
  }
  String::from_array(a)
}

///|
/// Check the output is exactly the expected whitespace-separated token sequence.
/// With `ignore_case=true`, comparison is ASCII case-insensitive.
pub fn check_tokens(
  output : String,
  expected : ArrayView[String],
  ignore_case? : Bool,
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  let ic = ignore_case.unwrap_or(false)
  for i in 0..<expected.length() {
    let t = s.read_token()
    let ok = if ic {
      lower(t) == lower(expected[i])
    } else {
      t == expected[i]
    }
    if !ok {
      raise @checker.check_error(
        "token mismatch at \{i}: expected \{expected[i]}, got \{t}",
      )
    }
  }
  s.read_eof()
}

///|
/// Check the output is a set of exactly `n` pairwise-distinct integers
/// (any order), followed by EOF. Unlike `check_unordered_ints`, duplicates
/// in the output are rejected even if the multiset would otherwise match.
pub fn check_set_ints(output : String, n : Int32) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  s.ensure(n >= 0, "check_set_ints: n must be >= 0 (got \{n})")
  let got : Array[Int64] = []
  for _ in 0..<n {
    got.push(s.read_int())
  }
  s.read_eof()
  sort_i64(got)
  for i in 1..<got.length() {
    if got[i] == got[i - 1] {
      raise @checker.check_error("duplicate element \{got[i]} in set")
    }
  }
}

///|
/// Check the output line-by-line against `expected` (exact comparison,
/// `\r` stripped, `\n`-terminated). After the last expected line the output
/// must end immediately — extra lines, even blank ones, are rejected.
pub fn check_lines(
  output : String,
  expected : ArrayView[String],
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  for i in 0..<expected.length() {
    let line = s.read_line()
    if line != expected[i] {
      raise @checker.check_error(
        "line \{i + 1} mismatch: expected \{expected[i]}, got \{line}",
      )
    }
  }
  s.ensure(s.eof(), "expected EOF after \{expected.length()} line(s)")
}
