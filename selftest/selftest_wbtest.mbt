// The corpus doubles as a regression gate: a case that stops behaving as
// specified fails `moon test` instead of an acceptance run.

///|
test "selftest corpus: every case behaves as specified" {
  let r = selftest()
  for res in r.results {
    if !res.ok {
      println("SELFTEST FAIL " + res.name + ": " + res.detail)
    }
  }
  assert_eq(r.failed, 0)
  assert_eq(r.total, corpus().length())
}

///|
test "selftest corpus covers both reject and accept expectations" {
  let cs = corpus()
  let mut rejects = 0
  let mut accepts = 0
  for c in cs {
    if c.expect_reject {
      rejects = rejects + 1
    } else {
      accepts = accepts + 1
    }
  }
  assert_true(rejects >= 60)
  assert_true(accepts >= 30)
}

///|
test "run_case flags a case that must be rejected but is accepted" {
  let r = run_case(expect("synthetic", true, () => ()))
  assert_eq(r.ok, false)
}

///|
test "run_case flags a case that must be accepted but is rejected" {
  let r = run_case(
    expect("synthetic", false, () => raise @checker.check_error("nope")),
  )
  assert_eq(r.ok, false)
}
