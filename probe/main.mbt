// Minimal probe: verify subprocess spawn + capture + timeout on Windows.
// Run with: moon run probe --target wasm  (or --target native with a C compiler)

///|
async fn main {
  let cmd = @process.Cmd::Cmd("cmd.exe", ["/c", "echo moonjudge-probe-ok"])
  let out = cmd.run(
    stdout=@process.ProcessOutput::Collect,
    stderr=@process.ProcessOutput::Collect,
  )
  println("exit=\{out.exit_code}")
  println("stdout=\{@utf8.decode_lossy(out.stdout_binary()).trim()}")
}
