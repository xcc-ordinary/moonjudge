// Stress-testing ("对拍") core: reproducible comparison loop and output comparators.
// Pure logic (no subprocess), so it runs on every backend and is fully unit-testable.
// The CLI wires external programs into this same comparison core via the runner.

///|
/// How two outputs are compared.
pub(all) enum CompareMode {
  /// Trimmed string equality.
  Exact
  /// Ordered integer-sequence equality (strict parsing).
  Ints
  /// Integer multiset equality (order-insensitive).
  UnorderedInts
  /// Ordered double-sequence equality within absolute/relative tolerance `eps`.
  Doubles(Double)
  /// Ordered token-sequence equality, ignoring how tokens are separated
  /// (spaces vs newlines vs tabs). Content must match token by token.
  Tokens
  /// Ordered token-sequence equality with float tolerance: identical tokens
  /// always match; differing tokens match only if both parse as strict finite
  /// doubles close within absolute/relative `eps`. Non-numeric tokens must be
  /// equal, so mixed output like "Case #1: 3.14159" compares correctly.
  Floats(Double)
}

///|
/// A discovered counterexample, with everything needed to replay it.
pub(all) struct Failure {
  round : Int32
  seed : UInt64
  input : String
  brute_out : String
  fast_out : String
  reason : String
}

///|
/// Compare two outputs under `mode`; return `Some(reason)` on mismatch.
pub fn compare(brute : String, fast : String, mode : CompareMode) -> String? {
  match mode {
    Exact =>
      if brute.trim() == fast.trim() {
        None
      } else {
        Some("exact mismatch")
      }
    Ints => compare_ints(brute, fast, true)
    UnorderedInts => compare_ints(brute, fast, false)
    Doubles(eps) => compare_doubles(brute, fast, eps)
    Tokens => compare_tokens(brute, fast)
    Floats(eps) => compare_floats(brute, fast, eps)
  }
}

///|
fn read_all_tokens(text : String) -> Array[String] raise @checker.CheckError {
  let s = @checker.InStream::new(text)
  let arr : Array[String] = []
  while true {
    s.skip_space()
    if s.eof() {
      break
    }
    arr.push(s.read_token())
  }
  arr
}

///|
fn compare_tokens(brute : String, fast : String) -> String? {
  try {
    let b = read_all_tokens(brute)
    let f = read_all_tokens(fast)
    if b.length() != f.length() {
      return Some("token count mismatch: \{b.length()} vs \{f.length()}")
    }
    for i in 0..<b.length() {
      if b[i] != f[i] {
        return Some("token mismatch at position \{i}")
      }
    }
    None
  } catch {
    @checker.CheckError(msg) => Some("parse error: " + msg)
  }
}

///|
/// Parse a whole token as a strict finite double; `None` if it is not one.
fn parse_strict_double(tok : String) -> Double? {
  try {
    let s = @checker.InStream::new(tok)
    let v = s.read_double()
    s.read_eof()
    Some(v)
  } catch {
    @checker.CheckError(_) => None
  }
}

///|
fn compare_floats(brute : String, fast : String, eps : Double) -> String? {
  try {
    let b = read_all_tokens(brute)
    let f = read_all_tokens(fast)
    if b.length() != f.length() {
      return Some("token count mismatch: \{b.length()} vs \{f.length()}")
    }
    for i in 0..<b.length() {
      if b[i] == f[i] {
        continue
      }
      match (parse_strict_double(b[i]), parse_strict_double(f[i])) {
        (Some(x), Some(y)) =>
          if !close_enough(x, y, eps) {
            return Some(
              "float mismatch at position \{i}: \{b[i]} vs \{f[i]}",
            )
          }
        _ => return Some("token mismatch at position \{i}")
      }
    }
    None
  } catch {
    @checker.CheckError(msg) => Some("parse error: " + msg)
  }
}

///|
fn read_all_ints(text : String) -> Array[Int64] raise @checker.CheckError {
  let s = @checker.InStream::new(text)
  let arr : Array[Int64] = []
  while true {
    s.skip_space()
    if s.eof() {
      break
    }
    arr.push(s.read_int())
  }
  s.read_eof()
  arr
}

///|
fn compare_ints(brute : String, fast : String, ordered : Bool) -> String? {
  try {
    let b = read_all_ints(brute)
    let f = read_all_ints(fast)
    if b.length() != f.length() {
      return Some("int count mismatch: \{b.length()} vs \{f.length()}")
    }
    if !ordered {
      sort_i64(b)
      sort_i64(f)
    }
    for i in 0..<b.length() {
      if b[i] != f[i] {
        return Some("int mismatch at position \{i}")
      }
    }
    None
  } catch {
    @checker.CheckError(msg) => Some("parse error: " + msg)
  }
}

///|
fn dabs(x : Double) -> Double {
  if x < 0.0 {
    -x
  } else {
    x
  }
}

///|
/// Hardened tolerance test (same contract as checkers::double_close):
/// non-finite operands are close only to themselves, a non-finite or negative
/// eps never accepts, and an overflowing |a-b| is compared at half scale so
/// inf <= inf can never inflate the tolerance into a false match.
fn close_enough(a : Double, b : Double, eps : Double) -> Bool {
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
    dabs(a / 2.0 - b / 2.0) <= (eps / 2.0) * scale
  }
}

///|
fn read_all_doubles(text : String) -> Array[Double] raise @checker.CheckError {
  let s = @checker.InStream::new(text)
  let arr : Array[Double] = []
  while true {
    s.skip_space()
    if s.eof() {
      break
    }
    arr.push(s.read_double())
  }
  s.read_eof()
  arr
}

///|
fn compare_doubles(brute : String, fast : String, eps : Double) -> String? {
  try {
    let b = read_all_doubles(brute)
    let f = read_all_doubles(fast)
    if b.length() != f.length() {
      return Some("double count mismatch: \{b.length()} vs \{f.length()}")
    }
    for i in 0..<b.length() {
      if !close_enough(b[i], f[i], eps) {
        return Some("double mismatch at position \{i}")
      }
    }
    None
  } catch {
    @checker.CheckError(msg) => Some("parse error: " + msg)
  }
}

///|
fn sort_i64(a : Array[Int64]) -> Unit {
  a.sort()
}

///|
/// Run `rounds` reproducible comparisons. `gen` maps a per-round seed to an input;
/// `brute` and `fast` map an input to an output. Returns the first counterexample,
/// or `None` if all rounds agree. Same `seed` => same search => same result.
pub fn stress_inprocess(
  rounds : Int32,
  seed : UInt64,
  gen : (UInt64) -> String,
  brute : (String) -> String,
  fast : (String) -> String,
  mode : CompareMode,
) -> Failure? {
  // Zero or negative rounds would report "all rounds agree" without testing
  // anything, so the vacuous pass is rejected outright.
  if rounds < 1 {
    abort("stress_inprocess: rounds must be >= 1")
  }
  let rng = @gen.Rng::new(seed)
  for i in 0..<rounds {
    let s = rng.next_u64()
    let input = gen(s)
    let b = brute(input)
    let f = fast(input)
    match compare(b, f, mode) {
      Some(reason) =>
        return Some({
          round: i,
          seed: s,
          input,
          brute_out: b,
          fast_out: f,
          reason,
        })
      None => ()
    }
  }
  None
}
