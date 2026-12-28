// Subprocess execution with timeout and output capture, plus verdict mapping.
// Built on the core/async/process package (native + wasm targets).

///|
/// The raw outcome of running a solution process.
pub struct RunResult {
  exit_code : Int32
  stdout : String
  stderr : String
  timed_out : Bool
}

///|
/// Run `program` with `args`, optionally feeding `stdin` text, capturing
/// stdout/stderr, and enforcing a wall-clock timeout (default 5000 ms).
///
/// The child never inherits the parent's stdin: when `stdin` is omitted it
/// reads EOF immediately, so a solution cannot steal input from the terminal.
/// A timeout kills the child and yields `timed_out = true`; other execution
/// failures yield `timed_out = false` with `exit_code = -1` (mapped to RE by
/// `judge`). Output is decoded lossily, so a solution that prints invalid
/// UTF-8 is still judged on its bytes instead of crashing the runner.
pub async fn run(
  program : String,
  args : ArrayView[String],
  stdin? : String,
  timeout_ms? : Int32,
) -> RunResult {
  let limit = timeout_ms.unwrap_or(5000)
  let cmd = @process.Cmd::Cmd(program, args)
  try {
    let outcome = @async.with_timeout_opt(limit, () => {
      let mut result : RunResult? = None
      @async.with_task_group(group => {
        let proc = cmd.spawn(
          group,
          stdin=@process.ProcessInput::FeedFromParent,
          stdout=@process.ProcessOutput::Collect,
          stderr=@process.ProcessOutput::Collect,
          cancel_handler=@process.hard_cancel(),
        )
        // Feed stdin in the background: a child that never reads must not
        // block the output readers below.
        group.spawn_bg(() => {
          defer proc.stdin.close()
          if stdin is Some(text) {
            proc.stdin.text.write_string(text) catch {
              _ => ()
            }
          }
        })
        let out_task = group.spawn(() => {
          defer proc.stdout.close()
          proc.stdout.read_all() catch {
            _ => b""
          }
        })
        let err_task = group.spawn(() => {
          defer proc.stderr.close()
          proc.stderr.read_all() catch {
            _ => b""
          }
        })
        let code = proc.wait()
        let out = out_task.wait()
        let err = err_task.wait()
        result = Some({
          exit_code: code,
          stdout: @utf8.decode_lossy(out),
          stderr: @utf8.decode_lossy(err),
          timed_out: false,
        })
      })
      match result {
        Some(r) => r
        None =>
          {
            exit_code: -1,
            stdout: "",
            stderr: "execution error: no result",
            timed_out: false,
          }
      }
    })
    match outcome {
      Some(r) => r
      None => { exit_code: -1, stdout: "", stderr: "timeout", timed_out: true, }
    }
  } catch {
    err =>
      {
        exit_code: -1,
        stdout: "",
        stderr: "execution error: \{err}",
        timed_out: false,
      }
  }
}

///|
/// Map a raw run result to a verdict by applying a strict checker to stdout.
/// Timeout -> TLE; non-zero exit -> RE; checker failure -> WA; otherwise AC.
pub fn judge(
  result : RunResult,
  check : (String) -> Unit raise @checker.CheckError,
) -> @checker.Verdict {
  if result.timed_out {
    return @checker.Verdict::TLE
  }
  if result.exit_code != 0 {
    return @checker.Verdict::RE(
      "exit code \{result.exit_code}: \{result.stderr.trim()}",
    )
  }
  try {
    check(result.stdout)
    @checker.Verdict::AC
  } catch {
    @checker.CheckError(msg) => @checker.Verdict::WA(msg)
  }
}
