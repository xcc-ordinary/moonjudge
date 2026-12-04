// Strict streaming input validation for judged output.
// Semantics modeled on testlib.h (MIT License, Codeforces):
// https://github.com/MikeMirzayanov/testlib

///|
/// Raised when the judged output violates the expected format or bounds.
/// Carries a human-readable reason, analogous to testlib's `fail` / `ensuref`.
pub suberror CheckError {
  CheckError(String)
}

///|
/// Public constructor so other packages can raise a CheckError
/// (suberror constructors are read-only across package boundaries).
pub fn check_error(msg : String) -> CheckError {
  CheckError(msg)
}

///|
/// A cursor over the judged output, read character by character under strict
/// format rules. Positions are counted in characters (not UTF-16 code units).
pub struct InStream {
  chars : Array[Char]
  mut pos : Int32
}

///|
/// Wrap a judged output string into a strict input stream.
pub fn InStream::new(text : String) -> InStream {
  { chars: text.to_array(), pos: 0, }
}

///|
fn InStream::advance(self : InStream) -> Unit {
  self.pos = self.pos + 1
}

///|
/// Whether the cursor has reached the end of the output.
pub fn InStream::eof(self : InStream) -> Bool {
  self.pos >= self.chars.length()
}

///|
/// Skip ASCII whitespace (space, \t, \n, \v, \f, \r), testlib-style.
pub fn InStream::skip_space(self : InStream) -> Unit {
  while self.pos < self.chars.length() &&
        self.chars[self.pos].is_ascii_whitespace() {
    self.pos = self.pos + 1
  }
}

///|
/// Assert a condition, otherwise fail with `msg` (testlib `ensuref`).
pub fn InStream::ensure(
  _self : InStream,
  cond : Bool,
  msg : String,
) -> Unit raise CheckError {
  if !cond {
    raise CheckError(msg)
  }
}

///|
/// Read a signed integer token with strict rules:
/// optional `+`/`-`, at least one digit, no leading zeros, no `-0`,
/// optional inclusive `[min, max]` bounds, and the token must be followed
/// by whitespace or EOF. Accumulation is guarded against Int64 overflow.
pub fn InStream::read_int(
  self : InStream,
  min? : Int64,
  max? : Int64,
) -> Int64 raise CheckError {
  self.skip_space()
  let n = self.chars.length()
  let mut p = self.pos
  if p >= n {
    raise CheckError("expected integer, found EOF")
  }
  let mut neg = false
  let c0 = self.chars[p]
  if c0 == '-' || c0 == '+' {
    neg = c0 == '-'
    p = p + 1
  }
  // Accumulate in the negative domain: the magnitude of the Int64 minimum
  // (9223372036854775808) is not representable as a positive Int64, so a
  // positive accumulator would wrap around at the exact boundary and accept
  // out-of-range tokens (e.g. 9223372036854775808) as ordinary negatives.
  let mut value : Int64 = 0L
  let mut digits = 0
  let mut first_digit : Char = '0'
  let cutoff = -922337203685477580L
  let limit_digit = if neg { 8L } else { 7L }
  while p < n {
    let c = self.chars[p]
    if !c.is_ascii_digit() {
      break
    }
    if digits == 0 {
      first_digit = c
    }
    let d = (c.to_int() - 48).to_int64()
    if value < cutoff || (value == cutoff && d > limit_digit) {
      raise CheckError("integer overflow")
    }
    value = value * 10L - d
    digits = digits + 1
    p = p + 1
  }
  self.pos = p
  if digits == 0 {
    raise CheckError("expected integer digits")
  }
  if digits > 1 && first_digit == '0' {
    raise CheckError("leading zeros are not allowed")
  }
  if neg && value == 0L {
    raise CheckError("negative zero is not allowed")
  }
  if !neg {
    value = -value
  }
  if p < n && !self.chars[p].is_ascii_whitespace() {
    raise CheckError("integer must be followed by whitespace or EOF")
  }
  match min {
    Some(lo) =>
      if value < lo {
        raise CheckError("integer \{value} below minimum \{lo}")
      }
    None => ()
  }
  match max {
    Some(hi) =>
      if value > hi {
        raise CheckError("integer \{value} above maximum \{hi}")
      }
    None => ()
  }
  value
}

///|
/// Read a non-empty whitespace-delimited token (testlib `readToken`).
pub fn InStream::read_token(self : InStream) -> String raise CheckError {
  self.skip_space()
  let start = self.pos
  while self.pos < self.chars.length() &&
        !self.chars[self.pos].is_ascii_whitespace() {
    self.advance()
  }
  if self.pos == start {
    raise CheckError("expected token, found EOF")
  }
  let buf : Array[Char] = []
  for i in start..<self.pos {
    buf.push(self.chars[i])
  }
  String::from_array(buf)
}

///|
/// Read a single line up to `\n`, stripping only the CR of a CRLF pair
/// (testlib `readLine`); an embedded lone CR is content.
pub fn InStream::read_line(self : InStream) -> String raise CheckError {
  if self.eof() {
    raise CheckError("expected line, found EOF")
  }
  let buf : Array[Char] = []
  let mut ended_nl = false
  while self.pos < self.chars.length() {
    let c = self.chars[self.pos]
    self.advance()
    if c == '\n' {
      ended_nl = true
      break
    }
    buf.push(c)
  }
  // Strip only the CR of a CRLF pair; an embedded lone CR is content.
  if ended_nl && buf.length() > 0 && buf[buf.length() - 1] == '\r' {
    ignore(buf.pop())
  }
  String::from_array(buf)
}

///|
/// Require that only whitespace remains before EOF (testlib `readEof`).
pub fn InStream::read_eof(self : InStream) -> Unit raise CheckError {
  self.skip_space()
  if !self.eof() {
    raise CheckError("expected EOF, found trailing content")
  }
}
