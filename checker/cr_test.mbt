// Regression: read_line must strip only the CR of a CRLF pair.

///|
test "read_line strips CRLF but keeps embedded CR" {
  let s = @checker.InStream::new("a\rb\r\nc\n")
  assert_eq(s.read_line(), "a\rb")
  assert_eq(s.read_line(), "c")
  s.read_eof()
}

///|
test "read_line keeps trailing CR at EOF without newline" {
  let s = @checker.InStream::new("a\r")
  assert_eq(s.read_line(), "a\r")
  s.read_eof()
}

///|
test "read_line empty CRLF line" {
  let s = @checker.InStream::new("\r\nx\n")
  assert_eq(s.read_line(), "")
  assert_eq(s.read_line(), "x")
  s.read_eof()
}
