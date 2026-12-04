// Counterexample minimization (delta debugging) for the stress loop.

///|
/// Split text into lines; `join_lines(split_lines(t)) == t` exactly.
pub fn split_lines(text : String) -> Array[String] {
  let out : Array[String] = []
  let buf : Array[Char] = []
  for c in text.to_array() {
    if c == '\n' {
      out.push(String::from_array(buf))
      buf.clear()
    } else {
      buf.push(c)
    }
  }
  out.push(String::from_array(buf))
  out
}

///|
/// Join lines with '\n' (inverse of `split_lines`).
pub fn join_lines(lines : Array[String]) -> String {
  let buf : Array[Char] = []
  for i in 0..<lines.length() {
    if i > 0 {
      buf.push('\n')
    }
    for c in lines[i].to_array() {
      buf.push(c)
    }
  }
  String::from_array(buf)
}

///|
/// Minimize a counterexample input by greedy line deletion: repeatedly drop a
/// line while `brute` and `fast` still disagree under `mode`. The result is a
/// locally minimal input (possibly empty) that still reproduces the mismatch,
/// which makes hand-debugging a found bug far cheaper. Deterministic.
pub fn shrink_inprocess(
  brute : (String) -> String,
  fast : (String) -> String,
  mode : CompareMode,
  input : String,
) -> String {
  let mut cur = split_lines(input)
  let mut i = 0
  while i < cur.length() {
    let cand : Array[String] = []
    for j in 0..<cur.length() {
      if j != i {
        cand.push(cur[j])
      }
    }
    let text = join_lines(cand)
    if compare(brute(text), fast(text), mode) is Some(_) {
      cur = cand
    } else {
      i = i + 1
    }
  }
  join_lines(cur)
}

///|
/// Split into whitespace-delimited tokens (runs of ASCII whitespace).
pub fn split_ws_tokens(text : String) -> Array[String] {
  let out : Array[String] = []
  let buf : Array[Char] = []
  for c in text.to_array() {
    if c.is_ascii_whitespace() {
      if buf.length() > 0 {
        out.push(String::from_array(buf))
        buf.clear()
      }
    } else {
      buf.push(c)
    }
  }
  if buf.length() > 0 {
    out.push(String::from_array(buf))
  }
  out
}

///|
/// Join tokens with single spaces (whitespace-normalized inverse of
/// `split_ws_tokens`).
pub fn join_ws_tokens(tokens : Array[String]) -> String {
  let buf : Array[Char] = []
  for i in 0..<tokens.length() {
    if i > 0 {
      buf.push(' ')
    }
    for c in tokens[i].to_array() {
      buf.push(c)
    }
  }
  String::from_array(buf)
}

///|
/// Token-level minimization: greedy token deletion, finer than line deletion.
/// Only meaningful for whitespace-insensitive modes (Ints / UnorderedInts /
/// Doubles / Tokens / Floats); never use with Exact, whose comparison includes
/// the very whitespace that re-joining normalizes away.
pub fn shrink_tokens_inprocess(
  brute : (String) -> String,
  fast : (String) -> String,
  mode : CompareMode,
  input : String,
) -> String {
  let mut cur = split_ws_tokens(input)
  let mut i = 0
  while i < cur.length() {
    let cand : Array[String] = []
    for j in 0..<cur.length() {
      if j != i {
        cand.push(cur[j])
      }
    }
    let text = join_ws_tokens(cand)
    if compare(brute(text), fast(text), mode) is Some(_) {
      cur = cand
    } else {
      i = i + 1
    }
  }
  join_ws_tokens(cur)
}
