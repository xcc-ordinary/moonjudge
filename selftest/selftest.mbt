// Adversarial strictness corpus for moonjudge.
//
// Every entry states whether the library must REJECT the input (raise
// `CheckError`, or report a mismatch through `@stress.compare`) or ACCEPT it.
// The corpus is executable documentation of the strict-parsing contract: it is
// run by `moonjudge selftest` and by the regression tests, so a change that
// lets an invalid output slip through fails the build instead of an acceptance
// run. The cases are written from the failure modes a judge must never miss:
// out-of-range integers, non-finite floats, non-ASCII look-alikes, truncated or
// padded output, and checker configurations that would otherwise pass
// vacuously.

///|
/// One corpus entry. `run` must raise `CheckError` when `expect_reject` is
/// true, and must complete normally otherwise.
pub(all) struct Case {
  name : String
  expect_reject : Bool
  run : () -> Unit raise @checker.CheckError
}

///|
/// The outcome of running one case.
pub(all) struct CaseResult {
  name : String
  ok : Bool
  detail : String
}

///|
/// Aggregate result of a full corpus run.
pub(all) struct Report {
  total : Int32
  failed : Int32
  results : Array[CaseResult]
}

///|
fn expect(
  name : String,
  expect_reject : Bool,
  run : () -> Unit raise @checker.CheckError,
) -> Case {
  { name, expect_reject, run, }
}

///|
/// A single integer token: `read_int` followed by `read_eof`.
fn int_token(name : String, tok : String, expect_reject : Bool) -> Case {
  expect(name, expect_reject, () => {
    let s = @checker.InStream::new(tok)
    let _ = s.read_int()
    s.read_eof()
  })
}

///|
/// A single double token: `read_double` followed by `read_eof`.
fn double_token(name : String, tok : String, expect_reject : Bool) -> Case {
  expect(name, expect_reject, () => {
    let s = @checker.InStream::new(tok)
    let _ = s.read_double()
    s.read_eof()
  })
}

///|
/// A strict integer sequence of any length.
fn int_seq(name : String, out : String, expect_reject : Bool) -> Case {
  expect(name, expect_reject, () => @checkers.check_int_sequence(out))
}

///|
/// A stress comparison: "reject" means `compare` must report a mismatch.
fn cmp(
  name : String,
  brute : String,
  fast : String,
  mode : @stress.CompareMode,
  expect_reject : Bool,
) -> Case {
  expect(name, expect_reject, () => {
    match @stress.compare(brute, fast, mode) {
      Some(reason) => raise @checker.check_error(reason)
      None => ()
    }
  })
}

///|
/// The full corpus: every case is a statement about what must be rejected.
pub fn corpus() -> Array[Case] {
  let cs : Array[Case] = []
  let inf = 1.0e308 * 10.0
  let nan = inf - inf

  // ---- integer tokens that must be rejected ----
  // Beyond-Int64 magnitudes (the original acceptance finding), malformed
  // tokens, and non-ASCII look-alikes that must never be treated as digits or
  // as whitespace.
  for
    tok in [
      "9223372036854775808", "9223372036854775809", "-9223372036854775809", "18446744073709551615",
      "18446744073709551616", "+9223372036854775808", "9999999999999999999999999999999999999999",
      "007", "-0", "+-1", "--1", "- 1", "1.0", "1e3", "0x10", "1_000", "1,000", "1x",
      "abc", "", "   ", "\u{FF11}\u{FF12}\u{FF13}", "1\u{3000}", "\u{00A0}1",
    ] {
    cs.push(int_token("int token must be rejected: " + tok, tok, true))
  }

  // ---- integer tokens that must be accepted ----
  for
    tok in [
      "0", "+0", "42", "-42", "+5", "-5", "9223372036854775807", "-9223372036854775808",
      "+9223372036854775807", "  7  ", "\t42\n",
    ] {
    cs.push(int_token("int token must be accepted: " + tok, tok, false))
  }

  // ---- double tokens that must be rejected ----
  // Overflow to infinity, non-finite spellings, negative zero, and half-written
  // literals.
  for
    tok in [
      "1e400", "1e999", "1e3080", "1.8e308", "inf", "-inf", "nan", "NaN", "Infinity",
      "1.", ".5", "1e", "1e+", "01", "1.5.2", "1_0", "0x1p3", "-0", "-0.0", "",
    ] {
    cs.push(double_token("double token must be rejected: " + tok, tok, true))
  }

  // ---- double tokens that must be accepted ----
  for
    tok in [
      "0", "0.0", "+1.5", "-1.5", "1e5", "1E5", "1.5e-3", "1e+5", "3.14159", "1e308",
      "-1e308", "0.000001", "  2.5  ",
    ] {
    cs.push(double_token("double token must be accepted: " + tok, tok, false))
  }

  // ---- separators: ASCII whitespace only ----
  for
    out in [
      "1 2", "1\n2", "1\t2", "1\r\n2", "1\u{000B}2", "1\u{000C}2", "1 2 ", " 1 2",
      "1\n\n2",
    ] {
    cs.push(int_seq("int sequence must be accepted: " + out, out, false))
  }
  for out in ["1\u{3000}2", "1\u{00A0}2", "1 2 x", "1 2 3.0"] {
    cs.push(int_seq("int sequence must be rejected: " + out, out, true))
  }

  // ---- checker configuration that must never pass vacuously ----
  cs.push(
    expect("check_ints rejects negative n", true, () => {
      @checkers.check_ints("", -1)
    }),
  )
  cs.push(
    expect("check_ints rejects negative n with output", true, () => {
      @checkers.check_ints("1", -1)
    }),
  )
  cs.push(
    expect("check_permutation rejects negative n", true, () => {
      @checkers.check_permutation("", -1)
    }),
  )
  cs.push(
    expect("check_set_ints rejects negative n", true, () => {
      @checkers.check_set_ints("", -1)
    }),
  )
  cs.push(
    expect("check_int_matrix rejects negative rows", true, () => {
      @checkers.check_int_matrix("", -1, 3)
    }),
  )
  cs.push(
    expect("check_int_matrix rejects negative cols", true, () => {
      @checkers.check_int_matrix("", 3, -1)
    }),
  )
  cs.push(
    expect("check_double_bounds rejects NaN minimum", true, () => {
      @checkers.check_double_bounds("1", nan, 1.0)
    }),
  )
  cs.push(
    expect("check_double_bounds rejects NaN maximum", true, () => {
      @checkers.check_double_bounds("1", 1.0, nan)
    }),
  )
  cs.push(
    expect("check_double_bounds rejects inverted bounds", true, () => {
      @checkers.check_double_bounds("1", 2.0, 1.0)
    }),
  )

  // ---- composed checkers: truncated, padded, and out-of-range output ----
  cs.push(
    expect("check_ints rejects beyond-Int64 inside widest bounds", true, () => {
      @checkers.check_ints(
        "9223372036854775808",
        1,
        min=-9223372036854775808L,
        max=9223372036854775807L,
      )
    }),
  )
  cs.push(
    expect("check_int_sequence rejects beyond-Int64", true, () => {
      @checkers.check_int_sequence("9223372036854775808")
    }),
  )
  cs.push(
    expect("check_ints rejects extra token", true, () => {
      @checkers.check_ints("1 2", 1)
    }),
  )
  cs.push(
    expect("check_ints rejects missing token", true, () => {
      @checkers.check_ints("1", 2)
    }),
  )
  cs.push(
    expect("check_ints rejects out-of-bounds value", true, () => {
      @checkers.check_ints("1 99", 2, max=10L)
    }),
  )
  cs.push(
    expect("check_permutation rejects wrong count", true, () => {
      @checkers.check_permutation("1 2", 3)
    }),
  )
  cs.push(
    expect("check_set_ints rejects duplicate", true, () => {
      @checkers.check_set_ints("1 2 2", 3)
    }),
  )
  cs.push(
    expect("check_unordered_ints rejects wrong count", true, () => {
      @checkers.check_unordered_ints("1 2", [1L, 2L, 3L])
    }),
  )
  cs.push(
    expect("check_lines rejects embedded lone CR", true, () => {
      @checkers.check_lines("a\rb\n", ["a", "b"])
    }),
  )
  cs.push(
    expect("check_lines rejects extra blank line", true, () => {
      @checkers.check_lines("ab\n\n", ["ab"])
    }),
  )
  cs.push(
    expect("check_tokens rejects reordered tokens", true, () => {
      @checkers.check_tokens("a b", ["b", "a"])
    }),
  )
  cs.push(
    expect("check_token rejects different token", true, () => {
      @checkers.check_token("abc", "abd")
    }),
  )
  cs.push(
    expect("check_yes_no rejects other words", true, () => {
      @checkers.check_yes_no("maybe")
    }),
  )
  cs.push(
    expect("check_double rejects wrong value", true, () => {
      @checkers.check_double("2.0", 1.0)
    }),
  )
  cs.push(
    expect("check_doubles rejects wrong count", true, () => {
      @checkers.check_doubles("1.0", [1.0, 2.0])
    }),
  )
  cs.push(
    expect("check_double_bounds rejects out-of-range value", true, () => {
      @checkers.check_double_bounds("1.5", 0.0, 1.0)
    }),
  )
  cs.push(
    expect("check_int_matrix rejects missing cell", true, () => {
      @checkers.check_int_matrix("1 2 3", 2, 2)
    }),
  )
  cs.push(
    expect("check_int_matrix rejects extra cell", true, () => {
      @checkers.check_int_matrix("1 2 3 4 5", 2, 2)
    }),
  )
  cs.push(
    expect("check_sorted rejects decreasing sequence", true, () => {
      @checkers.check_sorted("2 1")
    }),
  )
  cs.push(
    expect("check_simple_graph rejects self loop", true, () => {
      @checkers.check_simple_graph("1 1\n", 2, 1)
    }),
  )
  cs.push(
    expect("check_simple_graph rejects duplicate undirected edge", true, () => {
      @checkers.check_simple_graph("1 2\n2 1\n", 2, 2)
    }),
  )
  cs.push(
    expect("check_dag rejects cycle", true, () => {
      @checkers.check_dag("1 2\n2 3\n3 1\n", 3, 3)
    }),
  )
  cs.push(
    expect("check_spanning_tree rejects cycle", true, () => {
      @checkers.check_spanning_tree("1 2\n2 1\n", 3)
    }),
  )

  // ---- composed checkers: valid output must stay accepted ----
  cs.push(
    expect("check_ints accepts exact sequence", false, () => {
      @checkers.check_ints("1 2 3", 3)
    }),
  )
  cs.push(
    expect("check_ints accepts Int64 extremes", false, () => {
      @checkers.check_ints("9223372036854775807 -9223372036854775808", 2)
    }),
  )
  cs.push(
    expect("check_ints accepts zero values", false, () => {
      @checkers.check_ints("", 0)
    }),
  )
  cs.push(
    expect("check_ints accepts whitespace-only output for n=0", false, () => {
      @checkers.check_ints("   ", 0)
    }),
  )
  cs.push(
    expect("check_permutation accepts permutation", false, () => {
      @checkers.check_permutation("2 1", 2)
    }),
  )
  cs.push(
    expect("check_set_ints accepts zero values", false, () => {
      @checkers.check_set_ints("", 0)
    }),
  )
  cs.push(
    expect("check_unordered_ints accepts shuffled multiset", false, () => {
      @checkers.check_unordered_ints("3 1 2", [1L, 2L, 3L])
    }),
  )
  cs.push(
    expect("check_lines accepts empty expectation", false, () => {
      @checkers.check_lines("", [])
    }),
  )
  cs.push(
    expect("check_lines accepts CRLF output", false, () => {
      @checkers.check_lines("a\r\nb\r\n", ["a", "b"])
    }),
  )
  cs.push(
    expect("check_lines accepts missing final newline", false, () => {
      @checkers.check_lines("a\nb", ["a", "b"])
    }),
  )
  cs.push(
    expect("check_tokens accepts exact tokens", false, () => {
      @checkers.check_tokens("a b", ["a", "b"])
    }),
  )
  cs.push(
    expect("check_token accepts equal token", false, () => {
      @checkers.check_token("abc", "abc")
    }),
  )
  cs.push(
    expect("check_yes_no accepts uppercase YES", false, () => {
      @checkers.check_yes_no("YES")
    }),
  )
  cs.push(
    expect("check_double accepts value within tolerance", false, () => {
      @checkers.check_double("1.0000001", 1.0)
    }),
  )
  cs.push(
    expect("check_doubles accepts matching sequence", false, () => {
      @checkers.check_doubles("1.0 2.0", [1.0, 2.0])
    }),
  )
  cs.push(
    expect("check_unordered_doubles accepts shuffled multiset", false, () => {
      @checkers.check_unordered_doubles("2.0 1.0", [1.0, 2.0])
    }),
  )
  cs.push(
    expect("check_double_bounds accepts in-range values", false, () => {
      @checkers.check_double_bounds("0.5 1.0", 0.0, 1.0)
    }),
  )
  cs.push(
    expect("check_double_bounds accepts empty output", false, () => {
      @checkers.check_double_bounds("", 0.0, 1.0)
    }),
  )
  cs.push(
    expect("check_int_matrix accepts full matrix", false, () => {
      @checkers.check_int_matrix("1 2 3 4", 2, 2)
    }),
  )
  cs.push(
    expect("check_sorted accepts nondecreasing sequence", false, () => {
      @checkers.check_sorted("1 1 2")
    }),
  )
  cs.push(
    expect("check_simple_graph accepts single edge", false, () => {
      @checkers.check_simple_graph("1 2\n", 2, 1)
    }),
  )
  cs.push(
    expect("check_dag accepts acyclic edges", false, () => {
      @checkers.check_dag("1 2\n1 3\n", 3, 2)
    }),
  )
  cs.push(
    expect("check_spanning_tree accepts n=1 empty output", false, () => {
      @checkers.check_spanning_tree("", 1)
    }),
  )
  cs.push(
    expect("check_spanning_tree accepts a tree", false, () => {
      @checkers.check_spanning_tree("1 2\n2 3\n", 3)
    }),
  )

  // ---- stress comparison: mismatches that must be reported ----
  cs.push(
    cmp(
      "compare doubles rejects opposite-sign overflow",
      "1.7e308",
      "-1.7e308",
      @stress.CompareMode::Doubles(1.8),
      true,
    ),
  )
  cs.push(
    cmp(
      "compare ints rejects beyond-Int64 token",
      "9223372036854775808",
      "1",
      @stress.CompareMode::Ints,
      true,
    ),
  )
  cs.push(
    cmp(
      "compare ints rejects count mismatch",
      "1 2 3",
      "1 2",
      @stress.CompareMode::Ints,
      true,
    ),
  )
  cs.push(
    cmp(
      "compare ints rejects reordered output",
      "1 2 3",
      "3 2 1",
      @stress.CompareMode::Ints,
      true,
    ),
  )
  cs.push(
    cmp(
      "compare ints rejects malformed token",
      "1 2 x",
      "1 2 3",
      @stress.CompareMode::Ints,
      true,
    ),
  )
  cs.push(
    cmp(
      "compare tokens rejects content mismatch",
      "a b",
      "a c",
      @stress.CompareMode::Tokens,
      true,
    ),
  )
  cs.push(
    cmp(
      "compare tokens rejects case difference",
      "Yes",
      "yes",
      @stress.CompareMode::Tokens,
      true,
    ),
  )
  cs.push(
    cmp(
      "compare floats rejects distant values",
      "1.0",
      "2.0",
      @stress.CompareMode::Floats(1.0e-6),
      true,
    ),
  )
  cs.push(
    cmp(
      "compare floats rejects non-numeric token",
      "1.0",
      "1.0x",
      @stress.CompareMode::Floats(1.0e-6),
      true,
    ),
  )
  cs.push(
    cmp(
      "compare floats rejects mixed output difference",
      "Case #1: 3.14",
      "Case #1: 3.15",
      @stress.CompareMode::Floats(1.0e-6),
      true,
    ),
  )
  cs.push(
    cmp(
      "compare doubles rejects non-finite spelling",
      "inf",
      "inf",
      @stress.CompareMode::Doubles(1.0e-6),
      true,
    ),
  )
  cs.push(
    cmp(
      "compare exact rejects inner spacing difference",
      "1 2",
      "1  2",
      @stress.CompareMode::Exact,
      true,
    ),
  )

  // ---- stress comparison: agreements that must stay accepted ----
  cs.push(
    cmp(
      "compare ints accepts identical sequence",
      "1 2 3",
      "1 2 3",
      @stress.CompareMode::Ints,
      false,
    ),
  )
  cs.push(
    cmp(
      "compare unordered accepts reordered sequence",
      "3 2 1",
      "1 2 3",
      @stress.CompareMode::UnorderedInts,
      false,
    ),
  )
  cs.push(
    cmp(
      "compare tokens ignores layout",
      "1 2\n3",
      "1\t2 3\n",
      @stress.CompareMode::Tokens,
      false,
    ),
  )
  cs.push(
    cmp(
      "compare tokens accepts whitespace-only difference",
      "",
      "  \n",
      @stress.CompareMode::Tokens,
      false,
    ),
  )
  cs.push(
    cmp(
      "compare doubles accepts value within tolerance",
      "1.0",
      "1.0000001",
      @stress.CompareMode::Doubles(1.0e-6),
      false,
    ),
  )
  cs.push(
    cmp(
      "compare doubles accepts overflowing difference at large eps",
      "1.7e308",
      "-1.7e308",
      @stress.CompareMode::Doubles(2.5),
      false,
    ),
  )
  cs.push(
    cmp(
      "compare floats accepts value within tolerance",
      "1.0",
      "1.0000001",
      @stress.CompareMode::Floats(1.0e-6),
      false,
    ),
  )
  cs.push(
    cmp(
      "compare exact accepts trailing newline difference",
      "1 2",
      "1 2\n",
      @stress.CompareMode::Exact,
      false,
    ),
  )
  cs
}

///|
/// Run one case and classify the outcome against its expectation.
pub fn run_case(c : Case) -> CaseResult {
  try {
    (c.run)()
    if c.expect_reject {
      {
        name: c.name,
        ok: false,
        detail: "accepted an input that must be rejected",
      }
    } else {
      { name: c.name, ok: true, detail: "", }
    }
  } catch {
    @checker.CheckError(msg) =>
      if c.expect_reject {
        { name: c.name, ok: true, detail: "", }
      } else {
        { name: c.name, ok: false, detail: "rejected a valid input: " + msg, }
      }
  }
}

///|
/// Run the whole corpus and report every case that misbehaved.
pub fn selftest() -> Report {
  let results : Array[CaseResult] = []
  let mut failed = 0
  for c in corpus() {
    let r = run_case(c)
    if !r.ok {
      failed = failed + 1
    }
    results.push(r)
  }
  { total: results.length(), failed, results, }
}
