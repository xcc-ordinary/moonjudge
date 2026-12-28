// Regression: line-deletion minimization keeps the mismatch and drops the rest.

///|
fn has_three(s : String) -> Bool {
  for c in s.to_array() {
    if c == '3' {
      return true
    }
  }
  false
}

///|
test "shrink minimizes to the offending line" {
  let brute = (s : String) => s
  let fast = (s : String) => if has_three(s) { "X" } else { s }
  let min = @stress.shrink_inprocess(
    brute,
    fast,
    @stress.CompareMode::Exact,
    "1\n2\n3\n4\n5\n",
  )
  assert_eq(min, "3")
}

///|
test "shrink can reach the empty input when every deletion still mismatches" {
  let brute = (s : String) => s
  let fast = (s : String) => s + "!"
  let min = @stress.shrink_inprocess(
    brute,
    fast,
    @stress.CompareMode::Exact,
    "a\nb\n",
  )
  assert_eq(min, "")
}

///|
test "shrink keeps both offending lines" {
  // Mismatch only when BOTH lines are present.
  let brute = (s : String) => s
  let fast = (s : String) => {
    if has_three(s) && s.to_array().length() > 2 {
      "X"
    } else {
      s
    }
  }
  let min = @stress.shrink_inprocess(
    brute,
    fast,
    @stress.CompareMode::Exact,
    "3\n3\n",
  )
  assert_eq(min, "3\n3")
}

///|
test "split_lines and join_lines round-trip exactly" {
  let t = "a\nb\r\nc\n"
  assert_eq(@stress.join_lines(@stress.split_lines(t)), t)
  assert_eq(@stress.join_lines(@stress.split_lines("")), "")
}

///|
test "token shrink isolates the offending number" {
  let brute = (s : String) => s
  let fast = (s : String) => {
    let out : Array[String] = []
    for t in @stress.split_ws_tokens(s) {
      out.push(if t == "7" { "8" } else { t })
    }
    @stress.join_ws_tokens(out)
  }
  let min = @stress.shrink_tokens_inprocess(
    brute,
    fast,
    @stress.CompareMode::Ints,
    "1 2 3 7 4 5 6",
  )
  assert_eq(min, "7")
}

///|
test "token shrink keeps both tokens when count matters" {
  let brute = (s : String) => s
  let fast = (s : String) => {
    if @stress.split_ws_tokens(s).length() == 2 {
      "X"
    } else {
      s
    }
  }
  let min = @stress.shrink_tokens_inprocess(
    brute,
    fast,
    @stress.CompareMode::Tokens,
    "3 4",
  )
  assert_eq(min, "3 4")
}

///|
test "split_ws_tokens normalizes whitespace runs" {
  assert_eq(@stress.split_ws_tokens("  a\t b\n\nc "), ["a", "b", "c"])
  assert_eq(@stress.split_ws_tokens("   "), [])
  assert_eq(@stress.join_ws_tokens(["a", "b"]), "a b")
}
