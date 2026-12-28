# moonjudge

MoonBit 本地评测与对拍工具链 —— 用 MoonBit 原生重写 [testlib.h](https://github.com/MikeMirzayanov/testlib)
（MIT，Codeforces）的严格校验语义，配套种子化数据生成、带超时的子进程运行器，以及可复现的对拍 CLI。

> 2026 MoonBit 黑客松参赛作品 · 方向：开发者工具。
>
> English: [README.md](README.md)

## 为什么做

竞赛训练（CSP / ICPC / Codeforces）离不开对拍与严格输出校验。MoonBit 已有
`ac-library-mbt`、`moongraph` 等算法库，却没有配套的本地评测/验证工具——
对 mooncakes 约 100 个关键词的查重显示 `testlib`、判题类项目为零。`moonjudge`
用原生 MoonBit 填补这一缺口。

## 安装（mooncakes）

已发布到 [mooncakes.io](https://mooncakes.io)，包名 `xcc-ordinary/moonjudge`：

```bash
moon add xcc-ordinary/moonjudge
```

然后按需导入，例如 `xcc-ordinary/moonjudge/checkers`（别名 `@checkers`）
与 `xcc-ordinary/moonjudge/stress`。

## 功能

- **`checker`** —— 严格流式校验核心（`InStream`）：`read_int`（符号/前导零/负零/
  溢出/边界/token 边界规则）、`read_double`（严格小数/指数，拒绝非有限值）、`read_token`、
  `read_line`、`read_eof`、`ensure`；`CheckError` 与 `Verdict`（AC/WA/TLE/RE/CF）。
- **`checkers`** —— 现成 checker：`check_ints`、`check_int_sequence`、
  `check_unordered_ints`（多重集）、`check_permutation`（1..n）、`check_yes_no`、
  `check_token`、`check_double`/`check_doubles`/`check_double_sequence`（绝对/相对容差）、
  `check_sorted`（非递减）、`check_unordered_doubles`（容差多重集）、
  `check_tokens`（字符串序列，可选大小写不敏感）、`check_set_ints`（互异集合）、
  `check_lines`（严格按行比对）、`check_int_matrix`（rows×cols 矩阵，含边界与单元格定位报错）、
  `check_double_bounds`（严格浮点序列且全部值落在闭区间内）、
  `check_spanning_tree`（1..n 上 n-1 条边构成生成树，并查集判环/重边）、
  `check_simple_graph`（恰 m 条边的简单无向图，拒自环/重边/越界）、
  `check_dag`（恰 m 条边的有向无环图，Kahn 拓扑排序判环）。
  容差比较（`double_close`）溢出安全：非有限操作数或 eps 不会借 `inf <= inf` 误判通过。
- **`gen`** —— 可复现 `Rng`（xorshift64*）：`next_int`、`next_array`、`permutation`、
  `next_double`、`shuffle`、`distinct_ints`（无放回采样，O(k) 内存）、
  `next_string`（可自定义字符集）、`tree`（随机带标号树，边序与方向均打乱，无结构偏置）、
  `connected_graph`（恰含 m 条边的随机连通简单图，稀疏采样/稠密补集两种路径，保证连通）、
  `dag`（隐藏随机拓扑序 + 前向边，恰含 m 条边的随机 DAG）。
- **`runner`** —— 基于 `core/async/process`（`@process.Cmd`）的异步子进程执行：stdin 喂入、
  stdout/stderr 捕获、超时强制终止、判定映射（spawn 失败映射为 RE 而非 TLE）。
  子进程不再继承父进程 stdin（未显式给 `stdin` 时读到 EOF），输出按宽松 UTF-8 解码，
  打印非法 UTF-8 的程序仍按字节被评测而不会让运行器崩溃。
- **`stress`** —— 可复现对拍循环（`stress_inprocess`），六种比较模式
  （Exact / Ints / UnorderedInts / Doubles(eps) / Tokens / Floats(eps)）；
  `Floats` 按 token 序列做浮点容差比对，支持 `Case #1: 3.14159` 这类混合输出；
  返回首个反例及其种子以便复现；`shrink_inprocess` 以贪心删行（delta debugging）
  最小化反例，`shrink_tokens_inprocess` 进一步做 token 级删减；CLI 以
  `stress --shrink` 两阶段（先删行再删 token）暴露并落盘 `input.min`；
  外部程序对拍会识别生成器/暴力/正解的超时（TLE）与执行错误（RE），按真实原因报告。
- **`selftest`** —— 可执行对抗语料库：157 条"必须拒绝/必须接受"的断言，覆盖
  超出 Int64 与畸形整数 token、非有限与畸形浮点、非 ASCII 伪空白、分隔符与 EOF 规则、
  组合 checker、checker 配置以及 stress 比对。可用 `moonjudge selftest` 运行；
  任一条行为走样即令 `moon test` 失败。
- **`cmd/moonjudge`** —— CLI：`demo` / `judge` / `stress` / `batch` / `gen` / `selftest`。`judge` 支持
  `--answer` 对参考答案评测，`--eps` 设定 `doubles`/`floats` 模式容差；`batch` 遍历目录批量评测；
  `gen` 批量生成 `NNN.in`（加 `--answer "CMD"` 同时产出 `NNN.ans`），与 `batch` 形成造题→评测闭环；
  `batch --stop-on-first-failure` 首个非 AC 即停；需要参考答案的模式
  （`exact`/`tokens`/`floats`/`unordered`）必须带 `--answer`；未知 `--checker` 直接报错而非静默回退到 exact；
  反例落盘 `moonjudge-failure/`。退出码：`0` 通过/全部轮次一致/全部 AC/selftest 干净，
  `1` 输出被拒、发现反例、批量未全过或 selftest 失败，`2` 用法或配置错误。

## 环境要求

- MoonBit 工具链：`moonc` **≥ 1.0.0-rc3**（开发与验证使用 v1.0.0-rc3）。
  从 <https://www.moonbitlang.cn/download/> 安装后执行 `moon update`。
- `wasm` 目标无需 C 编译器（经 `moonrun` 运行）；`native` 目标另需系统 C 编译器（cc/gcc/clang）。

## 快速开始

```bash
moon test --target wasm          # 全量回归（190 测试）
moon test --target wasm-gc       # 纯逻辑包（178 测试）
moon test --target js            # JS 后端纯逻辑包（178 测试）
moon test --target native        # native 后端全量（需 C 编译器）

# 运行内置对抗严格性语料库（157 条必须拒绝/必须接受用例）
moon run --target wasm cmd/moonjudge -- selftest

# 自包含演示：抓出植入 bug 并保存反例
moon run --target wasm cmd/moonjudge -- demo

# 评测单个程序：格式校验，或对参考答案比对
moon run --target wasm cmd/moonjudge -- judge --prog "sol.exe" --answer ans.txt --checker doubles

# 浮点容差的 token 比对（文本+数字混合输出），--eps 设定容差
moon run --target wasm cmd/moonjudge -- stress --gen "gen.exe" --brute "brute.exe" --fast "fast.exe" --checker floats --eps 1e-6

# 对拍外部程序（生成器以轮次种子作为最后一个参数）
moon run --target wasm cmd/moonjudge -- stress --gen "gen.exe" --brute "brute.exe" --fast "fast.exe" --rounds 100 --seed 42

# 批量评测目录（每个用例 case.in + case.ans）
moon run --target wasm cmd/moonjudge -- batch --prog "sol.exe" --tests ./tests --checker ints

# 批量造数据：NNN.in（加 --answer 同时产出 NNN.ans），可直接交给 batch
moon run --target wasm cmd/moonjudge -- gen --gen "gen.exe" --answer "brute.exe" --count 20 --seed 42 --out ./tests
```

`wasm` 目标经 `moonrun` 开箱即用，可 spawn 真实操作系统进程，无需 C 编译器；
`native` 目标亦支持，但需系统 C 编译器（cc/gcc/clang）构建运行时。

## 真实对拍案例（dogfooding）

- **最大子段和**：O(n²) 暴力 vs Kadane（"best 初始化为 0" 经典 bug）。
  反例 `input=[2 -4 -2]`，brute=-2 / buggy=0；修正后 2000 轮全过。
- **lower_bound 二分**：`a[mid] <= target` 误算成 upper_bound，重复元素时出错。
  反例 `input=[8 1 0 0 1 3 3 4 4 4]` target=1，brute=2 / buggy=3；修正后全过。

## 性能（可复现基准）

`moon test --target wasm-gc checkers`：

```
check_int_sequence:    4000000 ints in ~0.15s   (~2700 万整数/秒)
check_unordered_ints:  30000 ints (reversed) in ~0.003s
```

无序校验改用内置 `Array::sort`，最坏（逆序）输入较原插入排序**提速约 34×**。
绝对数值随硬件与构建模式变化（此处 wasm-gc debug），测试已提交可复现。

## 验证

- wasm 全量 **190 测试通过**，wasm-gc 与 js 纯逻辑 **178** 通过；`native` 后端在 CI 中跑同一套全量测试。
- `selftest` 语料库固化 157 条"必须拒绝/必须接受"断言，任一条走样即测试失败。
- CI（GitHub Actions）在每次 push/PR 时跑 `moon check --deny-warn`、`moon fmt` 格式差异校验、
  `moon build`，以及 `wasm` / `wasm-gc` / `js` / `native` 四个后端的测试。
- 故意构造的错误回归样例库覆盖每条严格整数/浮点规则。
- 跨平台集成测试按操作系统选择 `cmd.exe` / `sh`。

## 许可与来源

MIT。校验语义参照 testlib.h（MIT），未复制任何 testlib 代码，规则均以 MoonBit
原生重写。见 `LICENSE`。

## AI 使用说明

AI 辅助代码生成与 API 探索。目标、任务拆解、技术选型与最终质量由参赛者掌握并可解释；
全部开发通过公开提交记录追踪。
