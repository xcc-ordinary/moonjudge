// moonjudge CLI: local judging and stress testing.
// Subcommands: demo | judge | stress | batch | gen. Run via:
//   moon run cmd/moonjudge --target wasm -- demo

///|
fn main {
  let args = @env.args()
  if args.length() < 2 {
    print_usage()
    @env.exit(2)
  }
  match args[1] {
    "demo" => demo()
    "judge" => judge_cli(args)
    "stress" => stress_cli(args)
    "batch" => batch_cli(args)
    "gen" => gen_cli(args)
    "selftest" => selftest_cli()
    _ => {
      print_usage()
      @env.exit(2)
    }
  }
}

///|
fn print_usage() -> Unit {
  println("moonjudge - local judge & stress testing for MoonBit")
  println("")
  println("usage:")
  println("  moonjudge demo")
  println(
    "      Run the built-in planted-bug stress demo; saves a counterexample.",
  )
  println("  moonjudge judge --prog \"CMD\" [--input FILE | --stdin TEXT]")
  println(
    "                  [--answer FILE] [--checker exact|ints|unordered|doubles|tokens|floats]",
  )
  println("                  [--timeout MS] [--eps E]")
  println(
    "      Run a solution; with --answer, compare against a reference output.",
  )
  println("  moonjudge stress --gen \"CMD\" --brute \"CMD\" --fast \"CMD\"")
  println(
    "                   [--rounds N] [--seed S] [--checker MODE] [--timeout MS] [--eps E] [--shrink]",
  )
  println(
    "      Stress-test fast vs brute; the generator receives the round seed",
  )
  println(
    "      as its last argument. Saves the first counterexample for replay.",
  )
  println(
    "      --shrink minimizes the counterexample (lines, then tokens) into input.min.",
  )
  println("  moonjudge batch --prog \"CMD\" --tests DIR")
  println(
    "                  [--checker MODE] [--timeout MS] [--eps E] [--stop-on-first-failure]",
  )
  println(
    "      Judge a program over every DIR/*.in case against its DIR/*.ans or *.out.",
  )
  println(
    "      floats mode: token-wise compare with double tolerance --eps (default 1e-6).",
  )
  println("  moonjudge gen --gen \"CMD\" [--count N] [--seed S] [--out DIR]")
  println(
    "                [--answer \"CMD\"] [--timeout MS]",
  )
  println(
    "      Generate DIR/NNN.in cases (the generator receives the case seed",
  )
  println(
    "      as its last argument); with --answer, also write NNN.ans so the",
  )
  println("      directory is ready for `moonjudge batch`.")
  println("  moonjudge selftest")
  println(
    "      Run the built-in adversarial strictness corpus (must-reject and",
  )
  println(
    "      must-accept cases) and report every case that misbehaves.",
  )
  println("")
  println("exit codes:")
  println("  0  accepted / all rounds agree / all cases AC / selftest clean")
  println(
    "  1  rejected output, counterexample found, batch not all AC, selftest failure",
  )
  println(
    "  2  usage or configuration error (bad flag, unknown --checker, missing file)",
  )
  println("  (`demo` always exits 0: it demonstrates finding a planted bug.)")
}

// ---- argument helpers ----

///|
fn get_opt(args : Array[String], name : String) -> String? {
  for i in 0..<args.length() {
    if args[i] == name && i + 1 < args.length() {
      return Some(args[i + 1])
    }
  }
  None
}

///|
fn parse_positive(s : String) -> Int32? {
  let v = @string.parse_int(s) catch {
    _ => return None
  }
  if v > 0 {
    Some(v)
  } else {
    None
  }
}

///|
fn parse_seed(s : String) -> UInt64? {
  Some(@string.parse_uint64(s)) catch {
    _ => None
  }
}

///|
fn parse_eps(s : String) -> Double? {
  let v = @string.parse_double(s) catch {
    _ => return None
  }
  if v.is_finite() && v > 0.0 {
    Some(v)
  } else {
    None
  }
}

///|
fn parse_mode(s : String, eps : Double) -> @stress.CompareMode {
  match s {
    "ints" => @stress.CompareMode::Ints
    "unordered" => @stress.CompareMode::UnorderedInts
    "doubles" => @stress.CompareMode::Doubles(eps)
    "tokens" => @stress.CompareMode::Tokens
    "floats" => @stress.CompareMode::Floats(eps)
    _ => @stress.CompareMode::Exact
  }
}

///|
/// Valid `--checker` names. An unknown name is a configuration error: falling
/// back to exact comparison silently would judge under different rules than
/// the caller asked for.
fn mode_is_valid(s : String) -> Bool {
  match s {
    "exact" | "ints" | "unordered" | "doubles" | "tokens" | "floats" => true
    _ => false
  }
}

///|
/// Print a usage/configuration error and exit with code 2. Generic in the
/// return type so it can stand in for any expression that must produce a value.
fn[T] usage_error(msg : String) -> T {
  println(msg)
  @env.exit(2)
}

///|
/// Read and validate the `--checker` option of a subcommand.
fn read_mode(
  args : Array[String],
  sub : String,
  eps : Double,
) -> @stress.CompareMode {
  let name = get_opt(args, "--checker").unwrap_or("exact")
  if !mode_is_valid(name) {
    usage_error(
      "\{sub}: unknown --checker '\{name}' (expected exact|ints|unordered|doubles|tokens|floats)",
    )
  }
  parse_mode(name, eps)
}

///|
fn split_cmd(s : String) -> (String, Array[String]) {
  // Quote-aware: double quotes group spaces into one argument and are removed.
  let parts : Array[String] = []
  let buf : Array[Char] = []
  let mut in_quote = false
  let mut has = false
  for c in s.to_array() {
    if c == '"' {
      in_quote = !in_quote
      has = true
    } else if c == ' ' && !in_quote {
      if has {
        parts.push(String::from_array(buf))
        buf.clear()
        has = false
      }
    } else {
      buf.push(c)
      has = true
    }
  }
  if has {
    parts.push(String::from_array(buf))
  }
  if parts.length() == 0 {
    return ("", [])
  }
  let args : Array[String] = []
  for i in 1..<parts.length() {
    args.push(parts[i])
  }
  (parts[0], args)
}

///|
fn verdict_string(v : @checker.Verdict) -> String {
  match v {
    @checker.Verdict::AC => "AC"
    @checker.Verdict::WA(msg) => "WA: " + msg
    @checker.Verdict::TLE => "TLE"
    @checker.Verdict::RE(msg) => "RE: " + msg
    @checker.Verdict::CF(msg) => "CF: " + msg
  }
}

// ---- demo: a self-contained stress run that catches a planted bug ----

///|
fn to_n(input : String) -> Int64 {
  @checker.InStream::new(input).read_int() catch {
    _ => 0L
  }
}

///|
fn demo_gen(s : UInt64) -> String {
  let n = (s % 100UL).reinterpret_as_int64()
  "\{n}\n"
}

///|
fn demo_brute(input : String) -> String {
  let n = to_n(input)
  let mut sum = 0L
  for k in 1L..<=n {
    sum = sum + k
  }
  "\{sum}"
}

///|
fn demo_fast(input : String) -> String {
  let n = to_n(input)
  let mut sum = 0L
  for k in 1L..<=n {
    sum = sum + k
  }
  if n % 7L == 0L {
    sum = sum - 1L
  }
  "\{sum}"
}

///|
async fn demo() -> Unit {
  println("Stress demo: sum 1..n, buggy fast solution (wrong when n % 7 == 0).")
  let fail = @stress.stress_inprocess(
    1000,
    42UL,
    demo_gen,
    demo_brute,
    demo_fast,
    @stress.CompareMode::Exact,
  )
  match fail {
    Some(f) => {
      println("Counterexample at round \{f.round} (seed=\{f.seed}):")
      println("  input = \{f.input.trim()}")
      println("  brute = \{f.brute_out}")
      println("  fast  = \{f.fast_out}")
      println("  reason= \{f.reason}")
      save_failure(f)
    }
    None => println("No counterexample found.")
  }
}

///|
async fn save_failure(f : @stress.Failure, min_input? : String) -> Unit {
  let dir = "moonjudge-failure/\{f.seed}"
  @fs.mkdir(dir, recursive=true, allow_existing=true)
  @fs.write_text(dir + "/input.txt", f.input)
  @fs.write_text(dir + "/brute.txt", f.brute_out)
  @fs.write_text(dir + "/fast.txt", f.fast_out)
  @fs.write_text(dir + "/seed.txt", "\{f.seed}")
  @fs.write_text(dir + "/reason.txt", f.reason)
  match min_input {
    Some(m) => @fs.write_text(dir + "/input.min", m)
    None => ()
  }
  println("Saved counterexample to \{dir}/ (replay with the seed).")
}

// ---- judge: run one solution and judge its output ----

///|
async fn judge_cli(args : Array[String]) -> Unit {
  if get_opt(args, "--prog") is None {
    usage_error("judge: need --prog \"CMD\"")
  }
  let (p, a) = split_cmd(get_opt(args, "--prog").unwrap_or(""))
  if p == "" {
    usage_error("judge: --prog must not be empty")
  }
  let eps = match parse_eps(get_opt(args, "--eps").unwrap_or("1e-6")) {
    Some(e) => e
    None => usage_error("judge: --eps must be a positive finite number")
  }
  let mode_name = get_opt(args, "--checker").unwrap_or("exact")
  let mode = read_mode(args, "judge", eps)
  let timeout = match parse_positive(get_opt(args, "--timeout").unwrap_or("5000")) {
    Some(n) => n
    None => usage_error("judge: --timeout must be a positive integer")
  }
  let input = match get_opt(args, "--input") {
    Some(file) =>
      if !@fs.exists(file) {
        usage_error("judge: --input file not found: \{file}")
      } else {
        @fs.read_text(file)
      }
    None => get_opt(args, "--stdin").unwrap_or("")
  }
  let answer = match get_opt(args, "--answer") {
    Some(file) =>
      if !@fs.exists(file) {
        usage_error("judge: --answer file not found: \{file}")
      } else {
        Some(@fs.read_text(file))
      }
    None => None
  }
  // Modes that compare against a reference cannot judge anything without one;
  // accepting the output anyway would be a vacuous pass.
  let needs_answer = mode is @stress.CompareMode::Exact ||
    mode is @stress.CompareMode::Tokens ||
    mode is @stress.CompareMode::Floats(_) ||
    mode is @stress.CompareMode::UnorderedInts
  if answer is None && needs_answer {
    usage_error(
      "judge: --checker \{mode_name} compares against a reference and requires --answer FILE",
    )
  }
  let r = @runner.run(p, a, stdin=input, timeout_ms=timeout)
  let check : (String) -> Unit raise @checker.CheckError = match answer {
    Some(exp) =>
      out => {
        match @stress.compare(exp, out, mode) {
          Some(reason) => raise @checker.check_error(reason)
          None => ()
        }
      }
    None =>
      match mode {
        @stress.CompareMode::Ints => out => @checkers.check_int_sequence(out)
        @stress.CompareMode::Doubles(_) =>
          out => @checkers.check_double_sequence(out)
        _ =>
          out => {
            let _ = out
            raise @checker.check_error(
              "judge: --checker \{mode_name} requires --answer FILE",
            )
          }
      }
  }
  let v = @runner.judge(r, check)
  println(verdict_string(v))
  match v {
    @checker.Verdict::AC => ()
    _ => @env.exit(1)
  }
}

// ---- stress: external generator / brute / fast ----

///|
/// Classify an execution failure: timeout -> TLE, non-zero exit -> RE.
fn run_failure(label : String, r : @runner.RunResult) -> String? {
  if r.timed_out {
    Some(label + ": TLE")
  } else if r.exit_code != 0 {
    Some(label + ": RE (exit \{r.exit_code}: \{r.stderr.trim()})")
  } else {
    None
  }
}

///|
/// External-program counterpart of the in-process shrinkers: greedy deletion
/// of lines (`tokenwise=false`) or whitespace tokens (`tokenwise=true`),
/// re-running brute and fast per candidate. A candidate whose execution fails
/// (TLE/RE) is never accepted, so minimization cannot manufacture a new bug.
async fn shrink_external(
  bp : String,
  ba : Array[String],
  fp : String,
  fa : Array[String],
  timeout : Int32,
  mode : @stress.CompareMode,
  input : String,
  tokenwise : Bool,
) -> String {
  let mut cur = if tokenwise {
    @stress.split_ws_tokens(input)
  } else {
    @stress.split_lines(input)
  }
  let mut i = 0
  while i < cur.length() {
    let cand : Array[String] = []
    for j in 0..<cur.length() {
      if j != i {
        cand.push(cur[j])
      }
    }
    let text = if tokenwise {
      @stress.join_ws_tokens(cand)
    } else {
      @stress.join_lines(cand)
    }
    let br = @runner.run(bp, ba, stdin=text, timeout_ms=timeout)
    let fr = @runner.run(fp, fa, stdin=text, timeout_ms=timeout)
    let ok = run_failure("brute", br) is None &&
      run_failure("fast", fr) is None &&
      @stress.compare(br.stdout, fr.stdout, mode) is Some(_)
    if ok {
      cur = cand
    } else {
      i = i + 1
    }
  }
  if tokenwise {
    @stress.join_ws_tokens(cur)
  } else {
    @stress.join_lines(cur)
  }
}

///|
async fn stress_cli(args : Array[String]) -> Unit {
  if get_opt(args, "--gen") is None ||
     get_opt(args, "--brute") is None ||
     get_opt(args, "--fast") is None {
    usage_error("stress: need --gen, --brute and --fast \"CMD\"")
  }
  let (gp, ga) = split_cmd(get_opt(args, "--gen").unwrap_or(""))
  let (bp, ba) = split_cmd(get_opt(args, "--brute").unwrap_or(""))
  let (fp, fa) = split_cmd(get_opt(args, "--fast").unwrap_or(""))
  if gp == "" || bp == "" || fp == "" {
    usage_error("stress: --gen, --brute and --fast must each name a program")
  }
  let rounds = match parse_positive(get_opt(args, "--rounds").unwrap_or("100")) {
    Some(n) => n
    None => usage_error("stress: --rounds must be a positive integer")
  }
  let seed = match parse_seed(get_opt(args, "--seed").unwrap_or("42")) {
    Some(v) => v
    None => usage_error("--seed must be a non-negative integer (UInt64)")
  }
  let eps = match parse_eps(get_opt(args, "--eps").unwrap_or("1e-6")) {
    Some(e) => e
    None => usage_error("stress: --eps must be a positive finite number")
  }
  let mode = read_mode(args, "stress", eps)
  let timeout = match parse_positive(get_opt(args, "--timeout").unwrap_or("5000")) {
    Some(n) => n
    None => usage_error("stress: --timeout must be a positive integer")
  }
  let rng = @gen.Rng::new(seed)
  for i in 0..<rounds {
    let s = rng.next_u64()
    let gargs : Array[String] = []
    for x in ga {
      gargs.push(x)
    }
    gargs.push("\{s}")
    let gr = @runner.run(gp, gargs, timeout_ms=timeout)
    match run_failure("generator", gr) {
      Some(reason) => {
        let f : @stress.Failure = {
          round: i,
          seed: s,
          input: "",
          brute_out: "",
          fast_out: "",
          reason,
        }
        println("Stopped at round \{i} (seed=\{s}): \{reason}")
        save_failure(f)
        @env.exit(1)
      }
      None => ()
    }
    let input = gr.stdout
    let br = @runner.run(bp, ba, stdin=input, timeout_ms=timeout)
    let fr = @runner.run(fp, fa, stdin=input, timeout_ms=timeout)
    let exec_fail = match run_failure("brute", br) {
      Some(reason) => Some(reason)
      None => run_failure("fast", fr)
    }
    match exec_fail {
      Some(reason) => {
        let f : @stress.Failure = {
          round: i,
          seed: s,
          input,
          brute_out: br.stdout,
          fast_out: fr.stdout,
          reason,
        }
        println("Stopped at round \{i} (seed=\{s}): \{reason}")
        save_failure(f)
        @env.exit(1)
      }
      None => ()
    }
    match @stress.compare(br.stdout, fr.stdout, mode) {
      Some(reason) => {
        let f : @stress.Failure = {
          round: i,
          seed: s,
          input,
          brute_out: br.stdout,
          fast_out: fr.stdout,
          reason,
        }
        println("Counterexample at round \{i} (seed=\{s}): \{reason}")
        if args.contains("--shrink") {
          let mut min = shrink_external(
            bp, ba, fp, fa, timeout, mode, input, false,
          )
          // Second, finer stage: token deletion (whitespace-insensitive modes).
          if !(mode is @stress.CompareMode::Exact) {
            min = shrink_external(bp, ba, fp, fa, timeout, mode, min, true)
          }
          println(
            "Minimized input: \{input.length()} -> \{min.length()} chars (input.min).",
          )
          save_failure(f, min_input=min)
        } else {
          save_failure(f)
        }
        @env.exit(1)
      }
      None => ()
    }
  }
  println("All \{rounds} rounds agree (seed=\{seed}).")
}

// ---- batch: judge a program over a directory of *.in / *.ans (or *.out) cases ----

///|
async fn batch_cli(args : Array[String]) -> Unit {
  let (p, a) = split_cmd(get_opt(args, "--prog").unwrap_or(""))
  let dir = get_opt(args, "--tests").unwrap_or("")
  let eps = match parse_eps(get_opt(args, "--eps").unwrap_or("1e-6")) {
    Some(e) => e
    None => usage_error("batch: --eps must be a positive finite number")
  }
  let mode = read_mode(args, "batch", eps)
  let timeout = match parse_positive(get_opt(args, "--timeout").unwrap_or("5000")) {
    Some(n) => n
    None => usage_error("batch: --timeout must be a positive integer")
  }
  if p == "" || dir == "" {
    usage_error("batch: need --prog \"CMD\" and --tests DIR")
  }
  if !@fs.exists(dir) {
    usage_error("batch: --tests directory not found: \{dir}")
  }
  let names = @fs.readdir(dir, sort=true)
  let mut in_count = 0
  for name in names {
    if name.strip_suffix(".in") is Some(_) {
      in_count = in_count + 1
    }
  }
  // A directory without cases would print "0/0 AC", which reads like a clean
  // run, so it is reported as a configuration error instead.
  if in_count == 0 {
    usage_error("batch: no *.in cases found in \{dir}")
  }
  let stop = args.contains("--stop-on-first-failure")
  let mut total = 0
  let mut ac = 0
  for name in names {
    match name.strip_suffix(".in") {
      Some(base_view) => {
        total = total + 1
        let base = base_view.to_owned()
        let input = @fs.read_text(dir + "/" + name)
        let answer : String? = Some(@fs.read_text(dir + "/" + base + ".ans")) catch {
          _ => None
        }
        let answer = match answer {
          Some(a) => Some(a)
          None =>
            Some(@fs.read_text(dir + "/" + base + ".out")) catch {
              _ => None
            }
        }
        match answer {
          None => {
            println("\{base}: CF (missing .ans/.out file)")
            if stop {
              println("\{ac}/\{total} AC (stopped at first failure)")
              @env.exit(1)
            }
          }
          Some(exp) => {
            let r = @runner.run(p, a, stdin=input, timeout_ms=timeout)
            let check : (String) -> Unit raise @checker.CheckError = out => {
              match @stress.compare(exp, out, mode) {
                Some(reason) => raise @checker.check_error(reason)
                None => ()
              }
            }
            let v = @runner.judge(r, check)
            match v {
              @checker.Verdict::AC => ac = ac + 1
              _ => {
                if stop {
                  println("\{base}: \{verdict_string(v)}")
                  println("\{ac}/\{total} AC (stopped at first failure)")
                  @env.exit(1)
                }
              }
            }
            println("\{base}: \{verdict_string(v)}")
          }
        }
      }
      None => ()
    }
  }
  println("\{ac}/\{total} AC")
  if ac != total {
    @env.exit(1)
  }
}

// ---- gen: batch-generate test inputs (and optional answers) into a directory ----

///|
fn pad3(n : Int32) -> String {
  if n < 10 {
    "00\{n}"
  } else if n < 100 {
    "0\{n}"
  } else {
    "\{n}"
  }
}

///|
async fn gen_cli(args : Array[String]) -> Unit {
  if get_opt(args, "--gen") is None {
    usage_error("gen: need --gen \"CMD\"")
  }
  let (gp, ga) = split_cmd(get_opt(args, "--gen").unwrap_or(""))
  if gp == "" {
    usage_error("gen: --gen must name a program")
  }
  let count = match parse_positive(get_opt(args, "--count").unwrap_or("10")) {
    Some(n) => n
    None => usage_error("gen: --count must be a positive integer")
  }
  let timeout = match parse_positive(get_opt(args, "--timeout").unwrap_or("5000")) {
    Some(n) => n
    None => usage_error("gen: --timeout must be a positive integer")
  }
  let seed = match parse_seed(get_opt(args, "--seed").unwrap_or("42")) {
    Some(v) => v
    None => usage_error("--seed must be a non-negative integer (UInt64)")
  }
  let out = get_opt(args, "--out").unwrap_or("moonjudge-tests")
  let answer_cmd = get_opt(args, "--answer")
  @fs.mkdir(out, recursive=true, allow_existing=true)
  let rng = @gen.Rng::new(seed)
  for i in 0..<count {
    let s = rng.next_u64()
    let gargs : Array[String] = []
    for x in ga {
      gargs.push(x)
    }
    gargs.push("\{s}")
    let gr = @runner.run(gp, gargs, timeout_ms=timeout)
    if gr.timed_out || gr.exit_code != 0 {
      println(
        "gen: generator failed at case \{i + 1} (seed=\{s}): \{gr.stderr.trim()}",
      )
      @env.exit(1)
    }
    let base = out + "/" + pad3(i + 1)
    @fs.write_text(base + ".in", gr.stdout)
    match answer_cmd {
      Some(cmd) => {
        let (ap, aa) = split_cmd(cmd)
        let ar = @runner.run(ap, aa, stdin=gr.stdout, timeout_ms=timeout)
        if ar.timed_out || ar.exit_code != 0 {
          println(
            "gen: answer program failed at case \{i + 1} (seed=\{s}): \{ar.stderr.trim()}",
          )
          @env.exit(1)
        }
        @fs.write_text(base + ".ans", ar.stdout)
      }
      None => ()
    }
    println("\{pad3(i + 1)}.in (seed=\{s})")
  }
  println("Generated \{count} case(s) in \{out}/ (seed=\{seed}).")
}

// ---- selftest: run the built-in adversarial strictness corpus ----

///|
fn selftest_cli() -> Unit {
  let r = @selftest.selftest()
  for res in r.results {
    if !res.ok {
      println("FAIL  " + res.name + ": " + res.detail)
    }
  }
  println(
    "selftest: \{r.total - r.failed}/\{r.total} cases behaved as specified",
  )
  if r.failed > 0 {
    println("SELFTEST FAILED")
    @env.exit(1)
  }
  println("SELFTEST OK")
}
