# ACCEPT — lane 42, round 3 — reviewer: gpt-6.1-sol

Reviewed HEAD `0b84fa755`, especially `852315181..0b84fa755`, against MAINX. HEADL MD5 verified: `269f3e4c8bbf46d1c19a0b88d4c46f4f`. Repository remained untouched. Only the fixed `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` evaluated or Flat-encoded programs.

**BLOCKING: none found under the round-1 severity rule.** Three NONBLOCKING findings follow.

1. **Direct routes do not isolate numbering between variants** — `src/cabol.ml:307`, `:351`. On b14 default, capture of the actual UPLC passed to fixed pluc shows gated `run`/`blueprint` text differs from standalone `CABOL_DEBUG_NO_SWEEP=1`: **44,248 versus 44,233 text bytes**, including `factor_2789373` versus `factor_1993038`. Both encode to identical **1,141 Flat bytes** (`cmp` exit 0); blueprint `compiledCode` also matches. Standalone plain text equals MAINX. Thus the requested standalone-text/state-isolation property is incomplete for these routes, but no value, Flat-growth, map, or nondeterminism defect is established. Preserve/restore each variant's starting name/span state. Reproducer: `T/bin/heavy.sh r3g-direct bash R/static/direct.sh`; evidence: `R/static/summary.txt` and captured programs.

2. **Imported encoder has a safe coverage gap** — `src/uplc/flat_encode.ml:324`. `(program 1.1.0 (con data Constr 4611686018427387904 [I 1]))` returns encoder `None`, while fixed pluc emits **23 bytes**; tag `9223372036854775807` does likewise. `Z.to_int` overflows before the general-tag encoding, contrary to the nearby “everything below 2^63” comment. The gate keeps plain, so this loses optimization coverage rather than permitting growth. Reproducer: `TMPDIR=$PWD T/bin/heavy.sh r3g-encoder-final timeout 180 ./probe.exe` in `R/encoder`; evidence: `results.tsv` and `ENCODER-REVIEW.md`. No broader lane-43 review is implied.

3. **Qualify the guarantee's scope** — `src/backend/compile.ml:362`, `:820`; `src/cabol.ml:417`. “For every program” needs **with the gate enabled**: `CABOL_DEBUG_NO_GATE=1` intentionally bypasses comparison. The three nesting-limit improvements are measured cases, not a general guarantee that selected programs satisfy pluc's depth limit. External process timeouts/termination cannot trigger the OCaml exception fallback. CPU, memory, fee, and latency are not bounded; the existing CPU/memory/fee disclaimer is correct.

**Encoder checks.** The copied, unchanged encoder was tested on the existing 212 cases plus 75 constructed cases: **275 byte-exact, 3 rejected by both, 7 nesting-limit gaps, 2 safe coverage gaps, 0 byte mismatches**. Coverage includes signed 16,384-bit integers, 64 KiB raw/Data bytestrings, nested Data, applied forced builtins, lambda depth 1023 and application depth 1022. Deeper fixtures demonstrate the disclosed difference between encoder capability and pluc limits.

**Size and baseline checks.** Actual fixed-pluc Flat bytes:

| Program | -O 1 MAINX → HEAD | Default MAINX → HEAD |
|---|---:|---:|
| b14 | 118525 → 24348 | 1141 → 1141 |
| b15 | 42763 → 3721 | 1103 → 1103 |
| g05b | 51673 → 2975 | 1182 → 1182 |
| g05c | 33741 → 2643 | 1123 → 1123 |

The default ungated swept artifacts were respectively **9921, 7460, 8051, 7161** bytes; the gate correctly discarded all four. A seeded sample (`4203`) of 30 distinct survey contents measurable on MAINX at both levels produced **60/60 nongrowing results** and **60/60 byte-identical plain-versus-MAINX textual outputs**. Two sampled program-levels shrank. Selection and raw results are in `R/sample.json` and `R/survey/results.jsonl`.

**Gate, artifacts, and maps.** Normal positive-share compile paths select swept only through `s < p`; ties, encoder failure, and failed outcomes select plain. Zero-share paths skip comparison. LSP uses the same backend gate (`src/lsp/compile_helper.ml:871`); LSP routing was inspected, not exercised through JSON-RPC. Backend entry resets supplies/tables and returns the entire selected outcome, including diagnostics and map. All eight targeted program-levels matched standalone selected-variant text and maps, ignoring only the map's output filename; decoded mapping bounds were valid. b14 repeated compiles matched at both levels. Forced swept refusal and exception returned standalone plain text/maps at both levels. Direct `run` and `blueprint` fallback modes also returned plain successfully, with matching Flat/compiledCode. Backend warning diagnostics are selected with the outcome; existing O1 optimization statistics can print twice, as observed on an inherited refusal.

**Merge and values.** All requested lane-41 probe sets ran at both levels: **596 program-level pairs**, comprising **556 compiled pairs**, **910 evaluated input pairs** (842 successful values, 68 matching evaluator errors), and **40 matching inherited compile refusals**. There were **0 value/verdict/failure-kind differences and 0 timeouts**. All six named corpus programs compiled at both levels; 60 generic failure outcomes matched. Authentic corpus vectors added **10 matching accept values and 28 matching rejects**. Acceptance witnesses cover CU-044, CU-043, compliance_registry, and vaa_consumer; none was established for CU-132 or CU-225. Details and inputs: `R/values/RESULTS.md`, `results.jsonl`, `vectors.log`, and `extra-vectors.json`.

Fresh recompilation of all three reported nesting cases reproduced MAINX's `Parse error: Term nesting too deep in flat encode` (exit 2), while HEAD emitted **2267, 2267, 4335** bytes. Evaluations matched on both inputs: **3000/10500**, **3000/10500**, **6000/21000**. These cases support the report's specific observations; they do not establish a universal depth guarantee. Evidence: `R/nesting/results.jsonl`.

**Tests and merge inspection.** Existing CBL42 runner against frozen HEADL/MAINX: **27 tests, OK, 0 failures/skips, 1163.57 seconds**. Exact b14/b15 pins and fallback cells are value-level. The new both-fail cell fails during parsing, so it does not itself exercise “swept succeeds, plain fails”; that selection arm was inspected. No new lane-owned assertion weakening was found in the requested test delta; inherited main changes were separated. Both requested protected-path diffs are empty. Main's `force_gate` lowering remains intact, and the post-sweep `assert_no_halt_erase` is unconditional for O1/O2/O3 (`src/cps/optimize.ml:1405`); O0 does not sweep.

**Latency.** No quiet-host timing claim. The common no-share case already skips the second pipeline: **58/60 sampled program-levels** did so. No safe positive-share shortcut was established without a proven final-size bound or the final plain artifact; b14 demonstrates why a CPS/estimator win is insufficient. The author's contended corpus totals do not isolate gate overhead reliably.

Reproduction uses `T` from the request and `R=T/codex/eq/contshare-probes/r3g`:

- `T/bin/heavy.sh review-r3g-survey python3 R/survey.py`
- `T/bin/heavy.sh review-r3g-gate python3 R/gate.py`
- `T/bin/heavy.sh review-r3g-cbl42 bash R/checks/run.sh`
- `T/bin/heavy.sh review-r3g-nesting python3 R/nesting.py`
- Value/vector commands and complete outcomes are recorded in `R/values/RESULTS.md`.

All probe jobs finished. No background processes were left running.
