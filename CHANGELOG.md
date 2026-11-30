# Changelog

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