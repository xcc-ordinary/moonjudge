// Strictness tests for the reader core: separators, EOF, and non-ASCII
// look-alikes. The token tables live in the adversarial corpus (`selftest`);
// these pin the boundary behavior of the stream itself.

///|
fn raised_st(action : () -> Unit raise @checker.CheckError) -> Bool {
  try {
    action()
    false
  } catch {
    @checker.CheckError(_) => true
  }
}

///|
test "read_int accepts every ASCII whitespace separator" {
  let s = @checker.InStream::new("1\u{000B}2\u{000C}3\t4\n5\r\n6")
  for expected in [1L, 2L, 3L, 4L, 5L, 6L] {
    assert_eq(s.read_int(), expected)
  }
  s.read_eof()
}

///|
test "read_int rejects non-ASCII separators" {
  for tok in ["1\u{3000}2", "1\u{00A0}2", "\u{2003}1"] {
    let s = @checker.InStream::new(tok)
    assert_eq(
      raised_st(() => {
        let _ = s.read_int()
        s.read_eof()
      }),
      true,
    )
  }
}

///|
test "read_token treats non-ASCII whitespace as content" {
  let s = @checker.InStream::new("\u{3000}abc def")
  assert_eq(s.read_token(), "\u{3000}abc")
  assert_eq(s.read_token(), "def")
}

///|
test "read_line keeps a trailing CR when the line is not newline-terminated" {
  let s = @checker.InStream::new("abc\r")
  assert_eq(s.read_line(), "abc\r")
}

///|
test "read_line keeps an embedded CR and rejects EOF" {
  let s = @checker.InStream::new("a\rb\n")
  assert_eq(s.read_line(), "a\rb")
  assert_eq(
    raised_st(() => {
      let _ = s.read_line()
      ()
    }),
    true,
  )
}

///|
test "read_int after a complete token hits EOF cleanly" {
  let s = @checker.InStream::new("7")
  assert_eq(s.read_int(), 7L)
  s.read_eof()
  assert_eq(
    raised_st(() => {
      let _ = s.read_int()
      ()
    }),
    true,
  )
}
