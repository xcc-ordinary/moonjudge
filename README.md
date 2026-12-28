# moonjudge

[![CI](https://github.com/xcc-ordinary/moonjudge/actions/workflows/ci.yml/badge.svg)](https://github.com/xcc-ordinary/moonjudge/actions/workflows/ci.yml)

Local judge and stress-testing toolchain for MoonBit — a native reimplementation
of the strict checking semantics of [testlib.h](https://github.com/MikeMirzayanov/testlib)
(MIT, Codeforces), plus seeded data generation, a subprocess runner with timeout,
and a reproducible stress-testing ("对拍") CLI.

> 2026 MoonBit Hackathon entry · direction: developer tools.
>
> 中文文档：[README.zh-CN.md](README.zh-CN.md)

## Why

Competitive programming training (CSP / ICPC / Codeforces) relies on stress testing
and strict output validation. MoonBit already has algorithm libraries
(`ac-library-mbt`, `moongraph`) but no local judging / verification tooling —
a scan of ~100 mooncakes keywords found zero projects for `testlib` or judging.
`moonjudge` fills that gap with a toolchain written natively in MoonBit.

## Features

- **`checker`** — strict streaming validation core (`InStream`): `read_int`
  (sign / leading-zero / negative-zero / overflow / bounds / token-boundary rules),
  `read_double` (strict decimal / exponent, rejects non-finite), `read_token`, `read_line`, `read_eof`,
  `ensure`; `CheckError` and `Verdict`
  (`AC` / `WA` / `TLE` / `RE` / `CF`) types.
- **`checkers`** — ready-made checkers: `check_ints`, `check_int_sequence`,
  `check_unordered_ints` (multiset), `check_permutation` (of 1..n), `check_yes_no`
  (case-insensitive), `check_token` (exact), `check_double` / `check_doubles` /
  `check_double_sequence` (absolute/relative tolerance, testlib-style),
  `check_sorted` (nondecreasing integer sequence), `check_unordered_doubles`
  (tolerance multiset), `check_tokens` (string sequence, optional case-insensitive),
  `check_set_ints` (pairwise-distinct set), `check_lines` (strict line-by-line),
  `check_int_matrix` (rows × cols grid with bounds and cell-position errors),
  `check_double_bounds` (strict double sequence within inclusive bounds),
  `check_spanning_tree` (n-1 edges forming a tree on 1..n, union-find),
  `check_simple_graph` (exactly m edges, no self loops or duplicates),
  `check_dag` (exactly m edges, acyclic via Kahn topological sort).
  Tolerance comparison (`double_close`) is overflow-safe: non-finite operands
  or eps never inflate `inf <= inf` into a false match.
- **`gen`** — seedable, reproducible `Rng` (xorshift64*) with `next_int(min, max)`,
  `next_array`, `permutation` (Fisher-Yates), `next_double`, `shuffle`,
  `distinct_ints` (sampling without replacement, O(k) memory), `next_string`
  (custom alphabet), `tree` (random labeled tree with shuffled edges —
  no structural bias), `connected_graph` (random connected simple graph
  with exactly m edges; sparse sampling or dense complement, always connected),
  and `dag` (random DAG with exactly m edges via a hidden topological order).
- **`runner`** — async subprocess execution built on `core/async/process`
  (`@process.Cmd`): stdin feed, stdout/stderr capture, hard timeout kill, and verdict
  mapping (`judge`; spawn failures map to RE, not TLE). The child never inherits the
  parent's stdin — without an explicit `stdin` it reads EOF — and captured output is
  decoded lossily, so a solution printing invalid UTF-8 is still judged on its bytes.
- **`stress`** — reproducible comparison loop (`stress_inprocess`) with six compare
  modes (`Exact` / `Ints` / `UnorderedInts` / `Doubles(eps)` / `Tokens` /
  `Floats(eps)`); `Floats` compares token sequences with float tolerance, so mixed
  output like `Case #1: 3.14159` works. Returns the
  first counterexample with its seed for exact replay. `shrink_inprocess`
  minimizes a counterexample by greedy line deletion, and
  `shrink_tokens_inprocess` goes finer with token deletion; the CLI exposes
  both as `stress --shrink` (lines, then tokens), saving `input.min` beside
  the archived counterexample.
  The external CLI loop also
  detects generator/brute/fast timeouts (TLE) and execution errors (RE) and reports
  them as the failure reason instead of silently comparing empty output.
- **`selftest`** — an executable adversarial corpus of 157 must-reject /
  must-accept cases: beyond-Int64 and malformed integer tokens, non-finite and
  malformed doubles, non-ASCII look-alikes, separator and EOF rules, composed
  checkers, checker configuration, and stress comparison. Run it with
  `moonjudge selftest`; `moon test` fails if any case stops behaving as
  specified.
- **`cmd/moonjudge`** — CLI with `demo`, `judge`, `stress`, `batch`, `gen`, and
  `selftest` subcommands. `judge` validates format or, with `--answer FILE`, compares against
  a reference output (a real local judge); `--eps` sets the tolerance for the
  `doubles` / `floats` modes. `gen` batch-generates `NNN.in` cases
  (optionally `NNN.ans` via `--answer "CMD"`) ready for `batch`. Persists
  counterexamples to `moonjudge-failure/` for replay. `batch
  --stop-on-first-failure` stops at the first non-AC case; the reference modes
  (`exact` / `tokens` / `floats` / `unordered`) require `--answer`, and an
  unknown `--checker` is rejected instead of silently falling back to exact.
  Exit codes: `0` accepted / all rounds agree / all cases AC / selftest clean,
  `1` rejected output, counterexample, incomplete batch or selftest failure,
  `2` usage or configuration error.
- **`examples`** — dogfooding on real CSP-style problems: maximum subarray sum
  (all-negative Kadane bug) and lower_bound binary search (duplicate-element bug).

## Install from mooncakes

Published on [mooncakes.io](https://mooncakes.io) as `xcc-ordinary/moonjudge`:

```bash
moon add xcc-ordinary/moonjudge
```

Then import the packages you need, e.g. `xcc-ordinary/moonjudge/checkers`
(as `@checkers`) and `xcc-ordinary/moonjudge/stress`.

## Requirements

- MoonBit toolchain with `moonc` **>= 1.0.0-rc3** (developed and verified with v1.0.0-rc3).
  Install from <https://www.moonbitlang.com/download/>, then run `moon update`.
- The `wasm` target needs no C compiler (runs via `moonrun`); the `native` target
  additionally requires a system C compiler (`cc` / `gcc` / `clang`).

## Quickstart

```bash
moon test --target wasm          # full regression suite (190 tests)
moon test --target wasm-gc       # pure-logic packages (178 tests)
moon test --target js            # pure-logic packages on the JS backend (178 tests)
moon test --target native        # full suite on the native backend (needs a C compiler)

# Run the built-in adversarial strictness corpus (157 must-reject/accept cases).
moon run --target wasm cmd/moonjudge -- selftest

# Self-contained demo: catches a planted bug and saves the counterexample.
moon run --target wasm cmd/moonjudge -- demo

# Judge a solution: validate format, or compare against a reference answer.
moon run --target wasm cmd/moonjudge -- judge --prog "cmd.exe /c echo 42" --checker ints
moon run --target wasm cmd/moonjudge -- judge --prog "sol.exe" --answer ans.txt --checker doubles

# Float-tolerant token comparison (mixed text + numbers), tolerance via --eps.
moon run --target wasm cmd/moonjudge -- stress \
  --gen "gen.exe" --brute "brute.exe" --fast "fast.exe" --checker floats --eps 1e-6

# Stress-test external programs (generator receives the round seed as its last arg).
moon run --target wasm cmd/moonjudge -- stress \
  --gen "gen.exe" --brute "brute.exe" --fast "fast.exe" --rounds 100 --seed 42

# Batch-judge a program over a directory of cases (case.in + case.ans).
moon run --target wasm cmd/moonjudge -- batch --prog "sol.exe" --tests ./tests --checker ints

# Generate a test directory: NNN.in (+ NNN.ans with --answer), ready for batch.
moon run --target wasm cmd/moonjudge -- gen \
  --gen "gen.exe" --answer "brute.exe" --count 20 --seed 42 --out ./tests
```

The `wasm` target runs out of the box through `moonrun` and spawns real OS processes —
no C compiler required. The `native` target is also supported but needs a system C
compiler (`cc` / `gcc` / `clang`) to build the runtime.

### Demo output

```
Stress demo: sum 1..n, buggy fast solution (wrong when n % 7 == 0).
Counterexample at round 0 (seed=6255019084209693600):
  input = 0
  brute = 0
  fast  = -1
  reason= exact mismatch
Saved counterexample to moonjudge-failure/ (replay with the seed).
```

## Architecture

| Package | Responsibility |
|---|---|
| `checker` | Strict format/bounds validation core (testlib-style), error + verdict types |
| `checkers` | Ready-made checkers composed from the core |
| `gen` | Reproducible test-data generation |
| `runner` | Subprocess execution, timeout, capture, verdict mapping |
| `stress` | Reproducible brute-vs-fast comparison loop + counterexample capture |
| `selftest` | Executable adversarial strictness corpus (must-reject / must-accept) |
| `cmd/moonjudge` | CLI entry: `demo` / `judge` / `stress` / `batch` / `gen` / `selftest` |
| `examples` | Dogfooding: real CSP-style problem stress cases |
| `probe` | Minimal subprocess capability probe |

## Verification

- **190 tests passing** on `wasm` (full suite), **178** on `wasm-gc` and `js` (pure logic);
  the `native` backend runs the same suite in CI.
- The `selftest` corpus states 157 must-reject / must-accept cases; `moon test`
  fails if any of them stops behaving as specified.
- CI (GitHub Actions) runs `moon check --deny-warn`, a `moon fmt` format diff check,
  `moon build`, and the test suite on `wasm`, `wasm-gc`, `js`, and `native`
  for every push and pull request.
- A deliberately-wrong regression corpus exercises every strict integer / double rule.
- The stress demo plants a real bug (`n % 7 == 0` off-by-one) and the loop catches it;
  the same seed reproduces the identical counterexample.
- Dogfooding on a real CSP-style problem catches a genuine algorithm bug (see below).
- Cross-platform integration tests select `cmd.exe` / `sh` by OS.

### Benchmark

Throughput (wasm-gc, debug build, `moon test checkers`):

```
check_int_sequence:    4000000 ints in ~0.15s   (~27 million integers / second)
check_unordered_ints:  30000 ints (reversed) in ~0.003s
```

The unordered path uses the builtin `Array::sort`, **~34x faster** than the
previous insertion sort on this worst-case (reversed) input.

## Dogfooding (real CSP-style problem)

`examples/max_subarray.mbt` stress-tests **maximum subarray sum**: an O(n²) brute
force against a Kadane implementation with the classic "initialize best to 0" bug.
moonjudge finds a real counterexample at round 0 (seed reproducible):

```
input = 2 -4 -2      (n = 2, array [-4, -2])
brute = -2           (correct: max subarray is the single element -2)
buggy = 0            (wrong: Kadane clamped to 0 on an all-negative array)
```

The corrected Kadane (best initialized to `a[0]`) passes all 2000 rounds. This is
the tool catching a bug a competitive programmer actually makes, not a toy mismatch.

A second case, `examples/lower_bound.mbt`, stress-tests **lower_bound** binary search
against a linear scan. The buggy version uses `a[mid] <= target` (computing upper_bound),
which is wrong whenever the target has duplicates:

```
input = 8 1 0 0 1 3 3 4 4 4   (n = 8, target = 1, sorted array)
brute = 2                     (correct lower_bound: first index with a[i] >= 1)
buggy = 3                     (wrong: upper_bound, first index with a[i] > 1)
```

The corrected binary search (`a[mid] < target`) passes all 2000 rounds.

## testlib semantics covered

Strict integer reading rejects: leading zeros (`007`), negative zero (`-0`),
out-of-range values, missing token boundaries, and trailing garbage after EOF —
matching testlib.h's `readInt` / `readLong` contract, reimplemented natively.
Int64 overflow is rejected at the exact boundary (`9223372036854775808`,
`-9223372036854775809`): accumulation runs in the negative domain so no
out-of-range token can wrap around into an accepted negative value.
`read_line` strips only the CR of a CRLF pair; an embedded lone CR is content
and must match the reference line exactly.
Only ASCII whitespace (`\t \n \v \f \r` and space) separates tokens, matching
testlib's C-locale `isspace`; non-ASCII look-alikes such as U+3000 or U+00A0 are
content, so `1<U+3000>2` is rejected instead of silently read as two integers.
Checker configuration that cannot judge anything — a negative count, NaN or
inverted double bounds, zero stress rounds — is reported as an error instead of
passing vacuously.

## Roadmap

- [x] **W1** — strict checker core, built-in checkers, seeded RNG, subprocess probe.
- [x] **W2** — `runner`: subprocess management, timeout kill, capture, verdict mapping.
- [x] **W3** — stress core + CLI (`demo` / `judge` / `stress`), counterexample persistence.
- [x] **W4** — throughput benchmark, full documentation, reproducible demo.
- [x] **Post-MVP** — double/tolerance checkers, `check_permutation` / `check_yes_no` /
  `check_token`, `judge --answer` reference comparison + `Doubles` mode, two real
  CSP-style dogfooding cases (`examples`).
- [x] mooncakes publication (`xcc-ordinary/moonjudge` 0.1.0).
- [x] **0.2.0** — `check_unordered_doubles` / `check_tokens`, `batch` directory
  judging, Chinese README.
- [x] **0.2.1** — reject non-finite doubles; distinguish spawn errors (RE) from
  timeouts (TLE); GitHub Actions CI.
- [x] **0.2.2** — CLI argument validation, per-seed counterexample archive,
  `batch` `*.out` fallback, CHANGELOG.
- [x] **0.2.3** — explicit CI build step (check → build → test); documented
  toolchain requirement (`moonc` >= 0.10.16).
- [x] **0.3.0** — generator extensions (`next_double` / `shuffle` / `distinct_ints` /
  random labeled `tree`), `check_set_ints` / `check_lines`, CLI `gen` subcommand
  (test-directory generation, closes the gen → batch loop).
- [x] **0.4.0** — stress loop detects TLE/RE of external programs; `Tokens` compare
  mode; `check_int_matrix`; `Rng::next_string`.
- [x] **0.5.0** — `Floats(eps)` compare mode (token-wise float tolerance) + CLI
  `--checker floats` / `--eps`; `Rng::connected_graph` (connected simple graphs,
  sparse + dense); `check_double_bounds`.
- [x] **0.5.1** — `read_int` rejects beyond-Int64 integers at the exact boundary
  (acceptance-review fix); three-level overflow regression tests.
- [x] **0.6.0** — self-audit fixes (full-Int64-range sampling, `read_line` CR
  strictness); counterexample minimization (`shrink_inprocess`, `--shrink`);
  `check_spanning_tree`.
- [x] **0.7.0** — CLI self-audit fixes (`--seed` validation, quote-aware
  command splitting, judge tokens/floats guard); token-level shrink +
  two-stage `--shrink`; `batch --stop-on-first-failure`; `check_simple_graph`.
- [x] **0.8.0** — overflow-safe float tolerance (`double_close` / `close_enough`),
  `next_double` bounds validation + overflow-safe spans; `Rng::dag` and
  `check_dag` (Kahn cycle detection).
- [x] **0.9.0** — configuration guards (negative counts, NaN/inverted double
  bounds, zero-round stress, reference-mode `--answer`, unknown `--checker`,
  missing paths); CLI exit codes; new `selftest` adversarial corpus (157 cases).
- [x] **0.10.0** — MoonBit 1.0 toolchain compatibility (`moonc` >= 1.0.0-rc3):
  `runner` migrated from the deprecated `@shell` to `@process.Cmd` (stdin via
  `FeedFromParent`, output via `Collect`, hard-cancel timeout), whole tree
  reformatted with the 1.0 `moon fmt`, CI gains `--deny-warn`, a format check,
  and the `js` / `native` backends.
- [ ] Future: more validators.

## License & origin

MIT. Checker semantics are modeled on testlib.h (MIT); no testlib code is copied —
the rules are reimplemented natively in MoonBit. See `LICENSE`.

## AI usage

AI assisted code generation and API discovery. Goals, task decomposition, technical
choices, and final quality are owned and explainable by the participant; all development
is tracked through public commits.
