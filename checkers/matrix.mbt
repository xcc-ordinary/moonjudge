// Matrix-shaped output validation.

///|
/// Check the output is exactly `rows * cols` integers (each within optional
/// inclusive bounds), in row-major order, followed by EOF. Line layout is
/// not enforced — use `check_lines` when the row structure itself matters.
pub fn check_int_matrix(
  output : String,
  rows : Int32,
  cols : Int32,
  min? : Int64,
  max? : Int64,
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  // Negative dimensions would read nothing and accept an empty output.
  s.ensure(
    rows >= 0 && cols >= 0,
    "check_int_matrix: rows and cols must be >= 0 (got \{rows}x\{cols})",
  )
  for r in 0..<rows {
    for c in 0..<cols {
      let v = s.read_int(min?, max?) catch {
        @checker.CheckError(msg) =>
          raise @checker.check_error("cell (\{r},\{c}): " + msg)
      }
      let _ = v
    }
  }
  s.read_eof()
}
