# v3-bench: twelve-compiler Plutus V3 benchmark (Wave 3 + ecosystem expansion)

Twelve compilers, four workloads, one wire ABI, one evaluator.

> Damp (`SeungheonOh/damp`, Lean 4) targets Midnight ZKIR, not Plutus
> V3/UPLC, so it cannot be measured by `pluc` on this wire ABI. It is
> tracked under `comparison/midnight-bench/` (see
> `comparison/midnight-bench/damp/README.md`).

| Compiler | Source language | Contracts |
|---|---|---|
| Aiken 1.1.17 | Aiken | `contracts/aiken/validators/*.ak` |
| Plinth (SOP + `asData`) | Haskell / PlutusTx | `contracts/plinth/src/*.hs` (prebuilt UPLC, see its `BUILD_STATUS.txt`) |
| CABOL | COBOL-85 | `contracts/cabol/*.cabol` |
| PasCard | Wirthian Pascal | `contracts/pascard/*.pascard` |
| AdaBasic | Structured BASIC | `contracts/adabasic/*.abas` |
| Karda | APL/K3–K4 | `contracts/karda/*.karda` |
| CardaLog | Edinburgh Prolog | `contracts/cardalog/*.clog` |
| Pebble 0.6.3 | Pebble | `contracts/pebble/*.pebble` |
| Moist | Lean 4 | `contracts/moist/Contracts/*.lean` (prebuilt UPLC, see its README) |
| Scalus | Scala 3 | `contracts/scalus/src/main/scala/v3bench/*.scala` (prebuilt UPLC) |
| Plutarch | Haskell | `contracts/plutarch/src/*.hs` (prebuilt UPLC, see its `BUILD_STATUS.txt`) |
| OpShin | Python | `contracts/opshin/*.py` (prebuilt UPLC, see its `BUILD_STATUS.txt`) |

Workloads: **auction** (CU-005 English Auction), **vesting**, **escrow**,
**minting**. `vectors.py` is the single source of truth for the wire ABI
(datum/redeemer Constr tags and field order), the rules, and the
accept/reject `ScriptContext` battery (4 workloads, 62 vectors). Every
compiler is run on the same vectors; a contract that disagrees with a
vector is reported as such and its costs are not compared.

Results: [`RESULTS.md`](RESULTS.md) (generated; do not edit by hand).

## Rules of the benchmark

- On-chain metrics (CPU units, memory units, Flat bytes, double-CBOR
  witness bytes) come only from the pinned `pluc` evaluating the compiled
  program on each context. Compiler wall time is a **separate** table.
- Nothing is estimated or taken from another tool. A compiler that cannot
  be built here, or a workload a language cannot express on the shared ABI,
  is reported as `not-built` / `not-expressible` with the exact reason
  (`BUILD_STATUS.txt`, `*.blocked`).
- A failed (rejecting) run prints no budget in pluc, so reject scenarios
  are verdict-only.
- Value maps in the contexts are sorted by policy id and token name, as the
  ledger emits them (sorted-map lookups in Aiken's stdlib depend on it).
- This flake is independent of the repository's root `flake.nix` /
  `flake.lock`.

## Reproduce

```bash
# 1. Build the CABOL-family compilers (repo root)
nix develop -c dune build -j 2

# 2. Run the benchmark inside the v3-bench shell (aiken 1.1.17 + pinned pluc)
nix develop path:comparison/v3-bench -c \
  python3 comparison/v3-bench/run_bench.py --report

# Subsets / release binaries
python3 comparison/v3-bench/run_bench.py --lang aiken --workload vesting --runs 1
python3 comparison/v3-bench/run_bench.py --bin-dir ./result/bin --report

# Explicit CABOL-family optimization level (-O1 or -O3; see below)
python3 comparison/v3-bench/run_bench.py --opt-level 1 --lang cabol --workload auction --runs 1
python3 comparison/v3-bench/run_bench.py --opt-level 1 --bin-dir ./result/bin --report

# Plutarch (clean checkout): cabal fetches the pinned upstream rev itself
# (source-repository-package, see contracts/plutarch/VENDOR.md); no vendored
# sources are needed or committed.
(cd comparison/v3-bench/contracts/plutarch && nix develop path:$PWD -c ./build.sh)
```

`--opt-level {1,3}` explicitly selects the optimization level for the five
CABOL-family compilers only (`cabol`, `pascard`, `adabasic`, `karda`,
`cardalog`): their compile command becomes
`<exe> compile SRC -O<LEVEL> -o OUT.uplc`. All other languages (Aiken,
Pebble, Plinth, and the prebuilt-UPLC languages) are unaffected, and values
other than `1` or `3` are rejected by the CLI. The option is unset by
default, in which case no `-O` flag is passed and the command, the
`results.json` environment, and the report are exactly as before (the
compilers' own default, currently O3). When the option is selected, the run
records it accurately: `results.json` gains `env.opt_level`,
`env.opt_level_applies_to` (the five family keys), and
`env.cabol_family_compile_command`, each family cell gains its exact
`compile_command` argv, and the generated report's Environment and §5
sections show the `-O<LEVEL>` command instead of the default. `--opt-level 3`
is therefore distinguishable from the unset default in the outputs even
though both compile at O3.

Exit status is strict by default: `run_bench.py` exits 1 if any *selected*
cell is missing/unbuilt (missing compiler or source, compile error, missing
prebuilt UPLC) or any measured verdict disagrees with `vectors.py`, and 2 on
setup failure (missing/unpinned `pluc`). Pass `--allow-partial` to tolerate
missing cells only (still reported); wrong verdicts still fail. Focused
regression tests (no heavy builds): `python3 -m unittest test_run_bench -v`
in this directory.

`run_bench.py` refuses to run unless `pluc` is the pinned store path
(`yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0`, root `flake.lock` input
`pluc`, rev `d35af1cca52894ca70a53b5a095fe9a1ded8cabd`); the login shell's
ambient `PATH` may find an older defective `pluc`.

Plinth is built separately (see `contracts/plinth/README.md` and
`contracts/plinth/BUILD_STATUS.txt`); `run_bench.py` reads its textual UPLC
from `contracts/plinth/out/<workload>.uplc` (override with `PLINTH_OUT`).

Ecosystem compilers (same pattern): Pebble is compiled directly by
`run_bench.py` (`contracts/pebble`, `npm install` for the pinned CLI);
Moist and Scalus are built by their `build.sh` scripts into
`contracts/<lang>/out/<workload>.uplc` (`MOIST_OUT` / `SCALUS_OUT`
override); Plutarch reads `contracts/plutarch/out/` (`PLUTARCH_OUT`).
Damp targets Midnight ZKIR and is tracked under
`comparison/midnight-bench/`, not in this Plutus V3 bench.

## Files

| File | Role |
|---|---|
| `flake.nix`, `flake.lock` | dev shell: Aiken, Python, pinned `pluc` |
| `vectors.py` | ABI + accept/reject battery (shared by every compiler) |
| `run_bench.py` | compile, size, evaluate, report (strict exit by default; `--allow-partial` tolerates missing cells only) |
| `test_run_bench.py` | focused unittest regressions for the exit-status contract and the Plutarch pin (no builds) |
| `protocol-parameters.json` | pinned protocol parameters (fee score prices); copied from the `archive/v0.1.0-closed-world` tag |
| `contracts/` | one directory per compiler |
| `results/results.json` | machine-readable output of the last run |
