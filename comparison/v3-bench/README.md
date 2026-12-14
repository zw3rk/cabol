# v3-bench: twelve-compiler Plutus V3 benchmark (Wave 3 + ecosystem expansion)

Twelve compilers, four workloads, one wire ABI, one evaluator.

> Damp (`SeungheonOh/damp`, Lean 4) targets Midnight ZKIR, not Plutus
> V3/UPLC, so it cannot be measured by `pluc` on this wire ABI. It is
> tracked under `comparison/midnight-bench/` (see
> `comparison/midnight-bench/damp/README.md`).

| Compiler | Source language | Contracts |
|---|---|---|
| Aiken 1.1.24 | Aiken | `contracts/aiken/validators/*.ak` |
| Plinth (SOP + `asData`) | Haskell / PlutusTx | `contracts/plinth/src/*.hs` (prebuilt UPLC, see its `BUILD_STATUS.txt`) |
| CABOL | COBOL-85 | `contracts/cabol/*.cabol` |
| PasCard | Wirthian Pascal | `contracts/pascard/*.pascard` |
| AdaBasic | Structured BASIC | `contracts/adabasic/*.abas` |
| Karda | APL/K3–K4 | `contracts/karda/*.karda` |
| CardaLog | Edinburgh Prolog | `contracts/cardalog/*.clog` |
| Pebble 0.7.1 | Pebble | `contracts/pebble/*.pebble` |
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

The [12-compiler comparison](results/wave4e/COMPARISON.md) shows fee scores
and per-contract rankings for Flat size, CPU, memory and fee. The
[interactive dashboard](../../docs/benchmark-dashboard.html) lets you sort
by each metric. See the [before and after tables](results/wave4e/REPORT.md)
for family improvements and [the original snapshot](RESULTS.md) for the
historical ecosystem run.

Regenerate the comparison from the saved results at the repository root.

```bash
python3 scripts/test/report_wave4e.py --comparison-out comparison/v3-bench/results/wave4e/COMPARISON.md
```

## Wave 4e

The `wave4e/` directory keeps the original unified IR baseline and the
latest family measurements. The `after-o*.json` runs use the v0.3.0
Round 2 optimizer at `117f661d8`. The dashboard shows the intermediate
“Policy filters” build (`1bb777c10`) and the final “Data signers” build.
See [the measured tradeoffs](../../lode/STATE.md#v030-round-2-ledger-scans-2026-12-14).
For a direct v0.2.0 comparison, compare with
“Calls and reductions” on the dashboard or read those two files at
the `v0.2.0` tag. The “New compilers” snapshot holds the family fixed
and changes only Aiken and Pebble.

From the repository root, point `bindir` at a release build containing
`cabol`, `pascard`, `adabasic`, `cardalog` and `karda`. To rerun both
levels without overwriting the ecosystem snapshot, use

```bash
bindir=./result/bin
work=$(mktemp -d)
for level in 1 3; do
  timeout 1290 python3 comparison/v3-bench/run_bench.py \
    --runs 1 --workers 3 --opt-level "$level" --bin-dir "$bindir" \
    --lang cabol --lang pascard --lang adabasic --lang cardalog --lang karda \
    --out "$work/out-o$level" --results-json "$work/after-o$level.json"
done
d=comparison/v3-bench/results
python3 scripts/test/report_wave4e.py --reference "$d/wave4e/external.json" \
  --before-o1 "$d/wave4e/before-o1.json" --before-o3 "$d/wave4e/before-o3.json" \
  --after-o1 "$work/after-o1.json" --after-o3 "$work/after-o3.json" \
  --out "$work/REPORT.md"
```

The report checks the pinned evaluator identity, vector names, expected
verdicts and actual outcomes. Timings are host observations. Rankings use
Flat bytes, execution units and the fee score for the first accepting
scenario. Both family builds and the seven external compilers were
evaluated against identical vectors. The current TxOut encoder omits
zero balances. All 62 scenario names and verdicts are unchanged. Use
`results/wave4e/external.json` for the reference scores. The historical
ecosystem snapshot uses the earlier encodings. For the reference rerun,
the five prebuilt scripts per workload (Moist, Plinth, Plutarch, Scalus
and OpShin) matched the SHA-256 hashes in the original snapshot. The
family JSON includes the compiler revision and binary hashes.

The Aiken 1.1.24 and Pebble 0.7.1 refresh replaces eight cells in
`external.json`. Both passed all 62 vectors under the same pinned evaluator.
The other five external compilers retain their original measurements.
The top-level `env.git_head` and load averages refer to those five.
`env.refresh` records the two refreshed languages, their base revision
before the pin updates, load averages and toolchain dependencies.
`env.aiken` and `env.pebble` identify the compilers for the refreshed rows.
The same Aiken standard library sources used in the earlier run are
pinned by commit in `contracts/aiken/aiken.lock`.

### Validation outside the scored vectors

The following probes mutate one field at a time in V1 and E1. Each
original passed. The table counts **rejections** of malformed variants.
These inputs do not contribute to the 62 scenarios or to the rankings.

| Scripts | V1 wrong context or datum tag or field count | E1 duplicate ADA or unrelated zero balance |
|---|---:|---:|
| Each family compiler at O1 and O3 | 4/4 | 2/2 |
| Aiken 1.1.24 | 0/4 | 0/2 |
| Pebble 0.7.1 | 0/4 | 2/2 |
| Moist | 0/4 | 0/2 |

These probes show a difference in validation behavior. They do not
isolate how much of the measured size or execution cost comes from
these checks.

Two further probes add 20 foreign assets to M1. The contract's own
policy sorts first. Each family build and all three references accepted one
own token and rejected two in both layouts. The table gives CPU and
memory for the accepting cases. CABOL looks up its own policy directly.
The other four programs validate all inner maps and preserve duplicate
policies. Their policy filters can skip foreign token loops when the source
leaves those fields unread. CardaLog still has a full second fold.

| Compiler | One foreign policy with 20 tokens, CPU / memory | 20 foreign policies with one token each, CPU / memory |
|---|---:|---:|
| CABOL O3 | 6,702,835 / 27,563 | 6,702,835 / 27,563 |
| PasCard O3 | 8,660,473 / 38,722 | 35,466,205 / 179,683 |
| AdaBasic O3 | 8,437,898 / 37,879 | 29,494,705 / 153,323 |
| CardaLog O3 | 31,451,315 / 154,702 | 60,412,122 / 319,546 |
| Karda O3 | 9,736,825 / 44,866 | 43,478,602 / 225,746 |
| Aiken 1.1.24 | 10,086,305 / 27,813 | 10,086,305 / 27,813 |
| Pebble 0.7.1 | 16,042,018 / 36,023 | 19,692,488 / 36,441 |
| Moist | 8,886,386 / 32,425 | 8,886,386 / 32,425 |

Seven further cases per family build check which mint entries the source
program reads. All use explicit wire order. A malformed inner map before
or after the own policy fails in each full fold. CABOL only reads the
first matching policy. With a wrong own quantity and malformed later map,
CABOL reaches its explicit rejection while all four folds fail on the map.
CardaLog projects the token name and quantity even on foreign rows. The
other programs leave both unread. Every build rejects a duplicate own
token. Only CABOL accepts a repeated policy with a valid first entry.
The checker distinguishes explicit rejections from evaluator faults.

To rerun the probes, use the family output directories
above, the directory containing `pebble-*.uplc` and `aiken-*.uplc`
from the source builds below, plus the prebuilt Moist directory. The script checks the evaluator and UPLC hashes
against the saved rows before comparing verdicts.

```bash
timeout 180 python3 comparison/v3-bench/check_wave4e_guards.py \
  --o1 "$work/out-o1" --o3 "$work/out-o3" \
  --pebble "$ecosystem_out" --aiken "$ecosystem_out" --moist "$MOIST_OUT"
```

To measure signer position and policy placement on just the five
family builds, run the following after the two benchmark commands above.
The 70 cases per level include malformed signers before and after a
match and malformed policy keys on empty and nonempty maps.

```bash
for level in 1 3; do
  timeout 300 python3 comparison/v3-bench/profile_scans.py \
    "$work/out-o$level" "$work/after-o$level.json"
done
```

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

# 2. Enter the benchmark shell for Aiken 1.1.24, Node.js and pinned pluc.
nix develop ./comparison/v3-bench
npm ci --prefix comparison/v3-bench/contracts/pebble --ignore-scripts --no-audit --no-fund

# 3. Rerun the two source-built external compilers in a fresh directory.
ecosystem_out=$(mktemp -d)
timeout 360 python3 comparison/v3-bench/run_bench.py --lang aiken --lang pebble \
  --runs 1 --workers 3 --out "$ecosystem_out" --results-json "$ecosystem_out/external.json"

# All languages after building the remaining external scripts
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
setup failure (missing or unpinned `pluc` or an unexpected Aiken or Pebble
version). `--allow-partial` tolerates missing cells only. Wrong verdicts
still fail. Focused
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
`run_bench.py` (`contracts/pebble`, `npm ci` for the pinned CLI);
Moist and Scalus are built by their `build.sh` scripts into
`contracts/<lang>/out/<workload>.uplc` (`MOIST_OUT` / `SCALUS_OUT`
override); Plutarch reads `contracts/plutarch/out/` (`PLUTARCH_OUT`).
Damp targets Midnight ZKIR and is tracked under
`comparison/midnight-bench/`, not in this Plutus V3 bench.

## Files

| File | Role |
|---|---|
| `flake.nix`, `flake.lock` | dev shell: Aiken, Node.js, Python, pinned `pluc` |
| `vectors.py` | ABI + accept/reject battery (shared by every compiler) |
| `run_bench.py` | compile, size, evaluate, report (strict exit by default; `--allow-partial` tolerates missing cells only) |
| `test_run_bench.py` | focused unittest regressions for the exit-status contract and the Plutarch pin (no builds) |
| `protocol-parameters.json` | pinned protocol parameters (fee score prices); copied from the `archive/v0.1.0-closed-world` tag |
| `contracts/` | one directory per compiler |
| `results/results.json` | machine-readable output of the last run |
