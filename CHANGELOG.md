# Changelog

## 0.10.0
- Toolchain: the project now requires `moonc` **>= 1.0.0-rc3** and is developed and
  verified with v1.0.0-rc3 (previously 0.10.16).
- Fix: `runner` no longer uses the deprecated `core/async/shell` package. It is
  rebuilt on `core/async/process` (`@process.Cmd`): stdin is fed through a
  `FeedFromParent` pipe, stdout/stderr are collected concurrently, and a timeout
  hard-cancels the child. `moon check --deny-warn` is now clean on every target.
- Behavior: a child process no longer inherits the parent's stdin — without an
  explicit `stdin` it reads EOF, so a solution cannot consume the terminal.
  Captured output is decoded lossily, so a solution that prints invalid UTF-8 is
  judged on its bytes instead of failing the runner.
- Formatting: the whole tree is formatted with the 1.0 `moon fmt`; CI fails on a
  format diff.
- CI: `moon check --deny-warn`, a `moon fmt` format diff check, `moon build`, and
  the test suite on `wasm`, `wasm-gc`, `js`, and `native`.
- Tests: 190 (wasm) / 178 (wasm-gc, js).

## 0.9.0
- Fix (self-audit): count-taking checkers accepted a negative count by reading
  nothing and then requiring EOF, so an empty output passed vacuously
  (`check_ints`, `check_permutation`, `check_set_ints`, `check_int_matrix`);
  a negative count is now a reported configuration error.
- Fix (self-audit): `check_double_bounds` compared against NaN bounds, where
  every comparison is false, so any well-formed sequence passed; NaN and
  inverted bounds are now rejected (infinite bounds still work).
- Fix (self-audit): `stress_inprocess` reported "all rounds agree" for zero or
  negative rounds; it now aborts instead of passing vacuously.
- Fix (self-audit): `judge` without `--answer` accepted any output in the
  `exact` / `tokens` / `floats` / `unordered` modes; a reference is now
  required, and the fallback branch raises instead of passing.
- Fix (self-audit): an unknown `--checker` value silently fell back to exact
  comparison; unknown modes are now rejected in `judge` / `stress` / `batch`.
- Fix (self-audit): a missing `--input` / `--answer` file, a missing `--tests`
  directory, or a directory without `*.in` cases crashed or printed a
  misleading `0/0 AC`; all three are now reported as configuration errors.
- CLI: exit codes — `0` accepted / all rounds agree / all cases AC / selftest
  clean, `1` rejected output, counterexample, incomplete batch or selftest
  failure, `2` usage or configuration error (`demo` always exits 0).
- New package `selftest`: an executable adversarial corpus (157 cases) of
  must-reject / must-accept statements about token parsing, separators, EOF
  handling, composed checkers, checker configuration, and stress comparison;
  exposed as `moonjudge selftest` and gated by `moon test`.
- Tests: 190 (wasm) / 178 (wasm-gc).

## 0.8.0
- Fix (self-audit): `double_close` accepted any output against a non-finite
  expected value (`inf <= inf`), and two finite opposite-sign extremes whose
  difference overflows could compare equal to an overflowing tolerance.
  Non-finite operands are now close only to themselves, non-finite/negative
  eps never accepts, and an overflowing difference is compared at half scale.
- Fix (self-audit): the stress comparator's `close_enough` (Doubles / Floats
  modes) received the same hardening.
- Fix (self-audit): `Rng::next_double` silently sampled reversed ranges and
  produced NaN/infinity when `max - min` overflowed; it now aborts on
  non-finite or reversed bounds and interpolates without forming the span
  when the span overflows (normal ranges are bit-identical).
- gen: `Rng::dag(n, m)` — random DAG with exactly m edges via a hidden random
  topological order (forward edges only); sparse sampling / dense complement,
  distinct edges, shuffled order, reproducible.
- checkers: `check_dag` — validates exactly m edges of a DAG on 1..n (range,
  self-loop, duplicate directed edge, cycle detection via Kahn's algorithm,
  trailing-garbage rejection); O(m) memory.
- Tests: 176 (wasm) / 164 (wasm-gc).

## 0.7.0
- Fix (self-audit): `--seed` no longer silently falls back to 42 on invalid
  input; stress/gen reject it with a clear message.
- Fix (self-audit): `split_cmd` is quote-aware, so commands with quoted
  arguments containing spaces (e.g. `pwsh -Command "..."`) work.
- Fix (self-audit): `judge --checker tokens/floats` without `--answer` now
  errors instead of silently accepting any output.
- stress: `shrink_tokens_inprocess` — token-level (finer than line) greedy
  minimization for whitespace-insensitive modes; `split_ws_tokens` /
  `join_ws_tokens` helpers.
- CLI: `--shrink` now runs two stages (line deletion, then token deletion for
  non-Exact modes); `batch --stop-on-first-failure` stops at the first non-AC
  case and reports the partial tally.
- checkers: `check_simple_graph` — validates exactly m edges of a simple
  undirected graph on 1..n (range, self-loop, orientation-insensitive
  duplicate, trailing-garbage rejection).
- Tests: 158 (wasm) / 146 (wasm-gc).

## 0.6.0
- Fix (self-audit): `Rng::next_int` trapped with "remainder by zero" on the full
  Int64 range (span wraps to 0); unsigned span arithmetic now samples the whole
  2^64 range, and `max < min` aborts with a clear message.
- Fix (self-audit): `Rng::distinct_ints` wrapped its span on extreme ranges;
  rewritten with unsigned offsets (same draw sequence for normal ranges).
- Fix (self-audit): `read_line` dropped every embedded '\r'; now only the CR of
  a CRLF pair is stripped, so lone-CR content is no longer silently accepted.
- stress: `shrink_inprocess` — greedy line-deletion minimization (delta
  debugging) of a counterexample; `split_lines` / `join_lines` helpers.
- CLI: `stress --shrink` minimizes the found counterexample with external
  programs (execution failures never accepted as deletions) and saves
  `input.min` next to the archived counterexample.
- checkers: `check_spanning_tree` — validates n-1 edges forming a spanning tree
  on 1..n (range, self-loop, cycle/duplicate and trailing-garbage rejection).
- Tests: 146 (wasm) / 137 (wasm-gc).

## 0.5.1
- Fix (acceptance review): `read_int` rejected most overflow tokens but wrapped
  at the exact Int64 boundary — `9223372036854775808` was accepted as
  `-9223372036854775808`. Accumulation now runs in the negative domain with an
  exact cutoff, so beyond-Int64 integers are always rejected and the true
  extremes (`9223372036854775807` / `-9223372036854775808`) still parse.
- Regression tests at three levels: `read_int` boundary cases, composed
  checkers (`check_int_sequence` / `check_ints` with widest bounds), and
  `Ints` / `UnorderedInts` compare modes.
- Tests: 127 (wasm) / 118 (wasm-gc).

## 0.5.0
- stress: `Floats(eps)` compare mode — token-sequence comparison with float
  tolerance: identical tokens match, differing tokens match only when both are
  strict finite doubles within eps; non-numeric tokens must be equal.
- CLI: `--checker floats` for judge/stress/batch; `--eps E` sets the tolerance
  for `doubles` and `floats` modes (validated positive finite, default 1e-6).
- gen: `Rng::connected_graph(n, m)` — random connected simple undirected graph
  with exactly m edges (tree backbone + uniform extra edges; dense graphs sample
  the complement instead, so both regimes stay efficient); orientations and
  edge order randomized; property tests cover connectivity and uniqueness.
- checkers: `check_double_bounds` — strict double sequence of any length with
  every value inside inclusive bounds.
- Tests: 120 (wasm) / 111 (wasm-gc).

## 0.4.0
- Fix: external stress loop detects generator/brute/fast timeouts (TLE) and
  execution errors (RE) and saves them as the failure reason, instead of
  silently comparing empty output.
- stress: `Tokens` compare mode (whitespace-insensitive token sequence);
  CLI `--checker tokens`.
- checkers: `check_int_matrix` (rows × cols integer grid, optional bounds,
  cell-position error messages).
- gen: `Rng::next_string` (random string, custom alphabet).
- Tests: 103 (wasm) / 94 (wasm-gc).

## 0.3.0
- gen: `next_double` (uniform 53-bit fraction), `shuffle` (in-place Fisher-Yates),
  `distinct_ints` (sampling without replacement, O(k) memory via swap map),
  `tree` (random labeled tree; relabeled, edge order/orientation shuffled).
- checkers: `check_set_ints` (pairwise-distinct set, rejects duplicates),
  `check_lines` (strict line-by-line comparison, rejects extra/blank lines).
- CLI: `gen` subcommand — batch-generate `NNN.in` cases with per-case seeds;
  `--answer "CMD"` also writes `NNN.ans`, closing the gen → batch loop.
- Tests: 97 (wasm) / 88 (wasm-gc), including tree connectivity and
  sampling-uniqueness property tests.

## 0.2.3
- CI: add an explicit `moon build --target wasm` step (check → build → test coverage).
- Docs: state the minimum toolchain version (`moonc` >= 0.10.16) in both READMEs.

## 0.2.2
- CLI: validate required commands and positive numeric options (clear errors instead of silent defaults).
- CLI: archive each counterexample under `moonjudge-failure/<seed>/` to preserve history.
- CLI: `batch` accepts `*.out` answer files as a fallback to `*.ans`.
- CI: bump `actions/checkout` to v5 (remove Node 20 deprecation warning).

## 0.2.1
- Fix: `read_double` rejects non-finite values (overflow to infinity).
- Fix: runner distinguishes timeouts (TLE) from spawn/execution errors (RE).
- CI: GitHub Actions runs check + tests (wasm, wasm-gc) on every push and PR.

## 0.2.0
- Add `check_unordered_doubles` (tolerance multiset) and `check_tokens` (string sequence).
- Add `batch` subcommand: judge a program over a directory of `*.in` / `*.ans` cases.
- Add Chinese README (`README.zh-CN.md`).

## 0.1.0
- Initial public release on mooncakes.
- Strict testlib-style checker core (`read_int` / `read_double` / `read_token` / `read_line`).
- Built-in checkers: ints, sequence, unordered, permutation, yes/no, token, doubles, sorted.
- Seeded reproducible RNG (`next_int`, `next_array`, `permutation`).
- Subprocess runner with timeout and verdict mapping; stress loop; CLI `demo` / `judge` / `stress`.
- Performance: builtin sort for unordered comparison (~34x on reversed input).
