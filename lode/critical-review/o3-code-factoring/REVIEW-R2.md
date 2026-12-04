verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review round 2; author: muse. Reviewed `1b8d5727ba110ab132b054f30ba7bd7e0daaa90c` on `family/o3-code-factoring` against base `85352d76f` / baseline-r6. F2–F4 pass the requested reruns. F1 remains open: both dynamic multiplicity and the per-call cost model admit measured fee increases. The corpus improvements and sampled re-pins reproduce; they do not establish the guard's general safety.

All reported fees use `witness_bytes*44 + memory*0.0577 + cpu*0.0000721`. Every independent encoding/evaluation uses `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` (0.2.0). Direct-pass comparisons are original versus the exported `factor_repeated_subtrees`; full-O3 comparisons are factor-disabled versus enabled O3. Values come from pluc, not reconstructed evaluator output.

Findings

F1a [P1; exported pass and full O3] — Delays are re-enterable computations, but the data exemption counts them once.

`src/uplc/optimize.ml:2530` checks for lambdas, traversing through `Delay` without treating it as a closure. `factor_data_shaped` at `:2550` therefore accepts a lambda-free delayed computation as plain data. Its entry multiplicity becomes one at `:3249`; repeated `Force (Var thunk)` uses do not propagate re-entry through the head-application walk at `:2734`. UPLC delays are not memoized.

`forced-thunk-loop` is an open named term, applied after optimization with integer 29: `lambda x. let thunk = delay(big(x) + big(x)) in repeat100(force thunk)`. `big` is the round-1 seven-level arithmetic expression. Both sides return integer 41000. Full O3 factors the two expressions in the delayed body and raises the fee:

| Metric | Factor disabled | Factor enabled |
|---|---:|---:|
| Witness bytes | 146 | 116 |
| CPU | 351343533 | 360991533 |
| Memory | 925901 | 986201 |
| Fee, lovelace | 85180.3564293 | 88035.2872293 |

Increase: **2854.9308000 lovelace**. The exported pass has the same fee increase. One hundred straight-line forces also reproduce it, so this is not confined to recursive syntax. A factory returning the delay is refused by the direct pass but simplifies into the same failing case under full O3. Nested 20-by-20 loops over one delayed body preserve value 164000 but raise the full-O3 fee **15317.4108000**; the required multiplicity is 400, not one.

Evidence: [loop probes](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/loops/probes.ml), [exact fee summary](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/loops/summary.json), [raw results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/loops/probe-results.json).

F1b [P1; exported pass] — The linear-continuation exemption ignores escaping uses and eager work removed by callee resolution.

`factor_param_app_uses` at `:2608` counts direct applications of the selected parameter, but ignores its other variable occurrences (`:2639`). Thus a callee that calls `k` once and also forwards `k` to a helper that invokes it 100 times satisfies the purported linear exemption at `:2688`. `linear-kont-forwarded` returns integer 41410 before and after, but direct factoring raises the fee **93977.9906732 → 96874.4630732**, an increase of **2896.4724000**. Full O3 declines this particular candidate.

Separately, `factor_resolve_callable` at `:2661`–`:2665` drops an eager beta-redex argument while finding callable parameters/body. In `lambda k. let ignored = repeat100(k 0) in k 1`, the resolver examines only `k 1` and loses the hundred earlier calls. `linear-kont-eager-let` independently produces the same direct-pass increase **2896.4724000**, with unchanged value 41410. Full O3 simplifies this example and saves fees; this second finding is scoped to the exported pass.

The simple continuation placed directly inside each loop iteration (`linear-kont-in-loop`) is correctly refused. That successful control does not cover forwarding or eager let arguments. The one-shot factory precision and let-aware traversal therefore do not establish the claimed execution bound for arbitrary exported-pass inputs.

Evidence: the two named rows in [loop results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/loops/probe-results.json).

F1c [P1; exported pass and full O3] — Calls with three or more parameters cost more than the guard charges; non-recursive definition binding is omitted.

`factor_steps_per_call` at `:2144` uses `2*(k+1)`. Independent measurements with two and three calls isolate **3*k** added CEK steps per call, plus **3** for the definition binding. CPU deltas divided by 16000 and memory deltas divided by 100 agree exactly in all ten probes:

| Free parameters | Measured steps per call | Guard steps per call |
|---:|---:|---:|
| 1 | 3 | 4 |
| 2 | 6 | 6 |
| 3 | 9 | 8 |
| 4 | 12 | 10 |
| 8 | 24 | 18 |

The non-recursive fee branch at `:3450`–`:3464` omits definition binding altogether. The recursive branch at `:3473` includes a binding allowance, but still uses the undercounted call cost.

`arity3-depth50-100` has a three-parameter wrapper called at 100 static sites, with two repeated arithmetic expressions in its body. No unbounded loop or name inference is involved. Both full-O3 variants return integer 1791366. Witness bytes **1685 → 1416**, CPU **1804867892 → 1833715892**, memory **4432098 → 4612398**, fee **460003.0296132 → 460650.2804132**: **+647.2508000 lovelace**. Direct factoring increases the fee **691.2508000**. A separate four-parameter, nine-call probe increases the direct-pass fee **64.2684000**.

Evidence: [measured call-cost results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/call-cost/results.json), [call-cost log](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/call-cost/evaluation.log), [full-O3 reproducer](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/call-guard/probes.ml), [full-O3 results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/call-guard/probe-results.json), [independent four-parameter probe](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/bounds/callsteps-results.json).

F1d [P2; bound analysis] — The new bound summaries are not conservative proofs.

These are exact helper counterexamples against the interpreted current source. The separate entry-multiplicity gate can mask them: the closed mislabel probes below are refused. I do not claim an additional emitted-program fee increase from these helpers alone.

- **Guard implication:** `factor_int_comparisons` (`:2826`) recursively extracts comparisons anywhere inside a condition; `factor_guarded_calls` (`:2885`, `:2904`) assigns the whole condition's polarity to each extracted comparison. A true `(i < 1 OR i < 1000)` does not imply `i < 1`. The helper nevertheless returns bound **1** for a loop with **1001 body entries** from zero. Syntactic nesting is not logical domination. There is no separate provenance-aware checked-list-length proof in this path.
- **Alternative paths and final entry:** the fold at `:3059` takes the minimum across distinct recursive sites. With a constant flag selecting the 1000-transition site rather than the 1-transition site, it still returns **1**. Even a single `i < 3` loop from zero returns **3** although the complete body is entered **4** times, including the exit iteration. The summary is used for every candidate in the body. Clipping an upper bound down to 1000000000 (`:3071`) is also not conservative without an independent execution-limit proof.
- **Names are not provenance:** `factor_list_kind_of_names` (`:2331`) and `factor_loop_vocab` (`:3120`) use the loop name and every nested binder. The same non-ledger list receives bounds **546**, **399**, or **16384** when labelled `signer`, `paid`, or anonymous. An unrelated inner `input_ignored` binder changes it to **442**. No ledger projection or identity of the list argument is established. A wrong guess can select a smaller, unjustified bound. `Unknown` returns `Some 16384`, not refusal, so the comment that it refuses everything is not a proof.
- **Descent is not proved:** `factor_walk_call` (`:3079`) needs only one self-call argument containing a `TailList` builtin anywhere. An irrelevant tail argument qualifies while the actual list argument is unchanged; one tail-recursive site also qualifies a second non-descending site. Neither establishes a bound on all recursive edges or on nested multiplicity.
- **The element-size premises are wrong or ambiguous:** the input encoding `[bytes32, 0]` is **36** bytes, not 37. A canonical Babbage map output with an enterprise address and 1000000 lovelace is **39** bytes, not 41; its minimum-UTxO calculation under the pinned 4310 price is 857690 lovelace. Four hundred such output encodings occupy 15600 bytes before the enclosing list/header and other transaction fields, so `/41` is not justified by a minimum-element argument. A mint map with one policy and **500** distinct assets encodes in **2034** bytes; the 455 figure cannot bound an inner asset list. Withdrawal key/value bytes can be **32**, not 34, because the map header is shared. Signatory bytes28 is 30 bytes, but that only helps once signatory-list provenance is established.

The CBOR fixtures follow the official [Conway CDDL](https://github.com/IntersectMBO/cardano-ledger/blob/master/eras/conway/impl/cddl/data/conway.cddl) and [Babbage output implementation](https://raw.githubusercontent.com/IntersectMBO/cardano-ledger/master/eras/babbage/impl/src/Cardano/Ledger/Babbage/TxOut.hs). Those sources were retrieved from current master on 2026-10-24, not a repository-pinned ledger revision. These are encoded structures and arithmetic checks, not submitted or fully validated ledger transactions; I make no claim that 443 inputs or 400 outputs form a complete valid transaction under all ledger rules. They disprove the stated minimum-size premises, not every possible stronger bound from other rules.

Evidence: [bound probes](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/bounds/probes.ml), [helper results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/bounds/summary.json), [CBOR sizes](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/bounds/cbor-sizes.json), [closed mislabel results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/bounds/mislabel-results.json).

F2, F3, F4 — Requested fixes pass the rerun scope.

128 probes / 512 pinned-pluc evaluations preserve exact values, remain closed, encode successfully, and introduce no witness-size or fee increases. The exported output matches the interpreted reviewed source. Coverage includes 121 Data/list/pair/integer boundaries: integer/CBOR cutoffs, bytestring lengths around 23/24, 63/64/65, 253/254/255/256 and 509/510/511, list lengths through 256, constructor tags 0/6/7/127/128, and nested structured constants.

- `marshal-small-list`: unchanged, **21 witness bytes**, **950.54801 lovelace**, direct and full O3.
- `marshal-small-pair`: unchanged direct; full-O3 enabled and disabled agree.
- `prelude-exact-shadow`: direct pass refuses the unsafe candidate; every stage returns **410**.
- Function-name collision, open function-name collision, parameter-name collision and dummy-parameter collision preserve **410**, **410**, **426**, and **492**, respectively. Generated function/parameter names avoid the supplied names.

Evidence: [hygiene probes](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/hygiene/probes.ml), [results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/hygiene/probe-results.json), [summary](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/hygiene/summary.json). This is sampled boundary evidence, not a universal proof of the Flat size model.

Exact revision list

1. Treat delayed computations and other re-enterable callable values as such. Count their forces/calls and all enclosing multiplicities, including factory-returned values; refuse factoring inside them when that count is unknown. A lambda-free delay must not take the data-once exemption.
2. Make the linear-continuation exemption require that all uses are accounted for. Forwarding, storage, aliases or unresolved use must prevent the exemption unless their invocation counts are proved. Preserve eager argument evaluation and its parameter uses while resolving beta-redex/partial-application callees; otherwise refuse.
3. Replace the undercounted per-call formula with a measured conservative model covering parameter arity, argument evaluation and nested lambdas. Include definition binding in every profitability branch. Preserve conservative multiplication/summation for static calls and nested loops; reject unknown counts/overflow rather than reducing an upper bound.
4. Accept counter/length bounds only from logically implied guards that dominate every re-entry edge, with a common monotone progress argument, maximum across alternative paths and the final body entry counted. Remove downward clipping of proved bounds. An unproved checked-length condition must not supply a bound.
5. Replace name-based ledger assumptions with proved list provenance and descent on every edge, or refuse those candidates. Distinguish policy and asset lists; rederive any protocol bound from the pinned era/rules and correct encodings. Unknown/computed/user-data bounds must be `None` unless independently proved. Names may guide diagnostics, never the safety decision.
6. Add the concrete delayed-body, forwarding/eager-let, three-plus-parameter, guard-implication, alternative-path, final-entry and mislabel regressions. After the guard changes, rerun the affected value/fee/matrix/tracer comparisons and regenerate only pins changed by the pass. Keep the existing F2–F4 fixes.

What I checked

Build freshness and scope: every `src/` file is byte-identical to its `_build/default/src/` source copy. `src` last changed at `abc85a3fa`; the remaining commits through HEAD are test/artifact re-pins. The pass source mtime is 2026-10-20 12:41:54; native/bytecode optimizer objects are 12:42:18/20, the installed UPLC archive 12:42:21, the five compiler binaries 12:42:23–45 and tracer 12:42:32. Interpreted-source/direct-installed-pass equality provides another check on the reviewed implementation. Exact hashes/times are in [build-freshness.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/build-freshness.json). No build, dune, lake, commit or push was run.

Requested F1 controls: public `hot-loop.cabol` now emits byte-identical enabled/disabled full O3, accepts in both, and has identical **559 witness bytes**, **353471079 CPU**, **999194 memory**, **107734.7585959 lovelace**. A loop with its bound supplied as an argument, unique-binder nested loops, and a continuation directly invoked once per iteration are refused by both pass routes. Three closed 600-element user-data loops named `paid`, `signer`, and anonymous are also refused; each returns **246000**, with zero fee delta. The unsafe helper summaries are therefore distinguished from observed fee regressions.

Value and fee campaign: independently regenerated **201** measurement rows using the five installed public compilers. Status, verdict, reject kind and error equal baseline-r6. All CPU/memory/Flat/witness/hash/fee fields equal the author's R3 JSON. There are **84 accept rows and zero fee rises in this corpus**. Fresh guard matrix: **71 cases / 8963 cells**, `guard.py compare` exits 0 with no flips; the five locked-language matrices compare equal. Six tracer samples span all five languages and FC03/FC05; pinned-pluc outcome and attributed CPU/memory are exact, both residuals zero.

| Language | Baseline fee total | Current fee total | Change |
|---|---:|---:|---:|
| AdaBasic | 546204.5478988 | 503136.7754988 | -7.8849% |
| CABOL | 433838.0851904 | 423610.4179904 | -2.3575% |
| CardaLog | 535043.9751583 | 508944.5999583 | -4.8780% |
| Karda | 544113.0251679 | 499249.9827679 | -8.2452% |
| PasCard | 492832.0023978 | 451475.5643978 | -8.3916% |

For a pinned sample, FC03 AdaBasic port / `multisig_two` has Flat **926 → 677**, CPU **10524724 → 10572724**, memory **42068 → 42368**, fee **44194.1562004 → 33258.9270004**, exactly the author's stored row. Evidence: [corpus-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/corpus/corpus-results.json), [fresh measure](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/corpus/measure.json), [tracer records](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/corpus/attribute-results.json).

R3 re-pins: sampled `c0d596f70` goldens (`amm_stage2`, `proposal_validator_weighted`, `treasury_withdrawal`, `value_of_asset_test`); `45d26da9c` examples/maps (`auction_dutch`, `hydra_channel`); and `8dabb4dc7` compact/pretty O3 sourcemap goldens/maps (`many_vars`, `evaluate_range_test`). Every sampled enabled artifact equals HEAD; setting `CABOL_DEBUG_UPLC_DISABLE=factor` reproduces the base artifact. All 24 compilation invocations exit 0. Public PasCard vault API reproduces HEAD's fingerprint/text/map/Flat/SHA/Claim/Cancel cost pins and factor-disabled r6 pins, with equal rejection kinds and lower fees. The cell API reproduces HEAD digest `c8029acb…` / 10384 bytes and factor-disabled r6 digest `e7d914fb…` / 12525; the R3 cell re-pin changes only one digest/size row and preserves semantic flags and roots. Evidence: [re-pin validation](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/corpus/repin-validation.json), [re-pin records](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/corpus/repin-results.json), [API checks](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/corpus/api-results.json).

`test/dune` and `test/family/dune` have identical base/HEAD blobs. The O1 range source and all four non-golden compact/pretty UPLC/map artifacts are also unchanged; fresh compact O1 matches. Its pretty companion retains the same inherited mismatch already documented in round 1 (`REVIEW.md:151`), not a new lane change. The O3 `.golden` companions are the intentional re-pins above. Evidence: [metadata-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/r2/corpus/metadata-results.json).

Reproduction commands (from the worktree; `P` below is the round-1 probe root, `R2=$P/r2`; wrappers only interpret OCaml source against installed libraries):

```sh
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes
R2=$P/r2
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
sh "$R2/hygiene/run_ocaml.sh" "$R2/hygiene/probes.ml"
CABOL_DEBUG_UPLC_DISABLE=factor sh "$R2/hygiene/run_ocaml.sh" "$R2/hygiene/probes.ml"
PYTHONDONTWRITEBYTECODE=1 timeout 240 python3 -B "$R2/hygiene/evaluate_probes.py"
sh "$P/run_ocaml.sh" "$R2/loops/probes.ml"
CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_ocaml.sh" "$R2/loops/probes.ml"
PYTHONDONTWRITEBYTECODE=1 timeout 150 python3 -B "$R2/loops/evaluate_probes.py"
PYTHONDONTWRITEBYTECODE=1 timeout 150 python3 -B "$R2/loops/sample_loop.py"
sh "$P/run_ocaml.sh" "$R2/call-guard/probes.ml"
CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_ocaml.sh" "$R2/call-guard/probes.ml"
PYTHONDONTWRITEBYTECODE=1 timeout 150 python3 -B "$R2/call-guard/evaluate_probes.py"
sh "$R2/call-cost/run_ocaml.sh" "$R2/call-cost/probes.ml"
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 -B "$R2/call-cost/evaluate.py"
sh "$P/run_ocaml.sh" "$R2/bounds/probes.ml"
sh "$P/run_ocaml.sh" "$R2/bounds/callsteps.ml"
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 -B "$R2/bounds/evaluate_callsteps.py"
sh "$P/run_ocaml.sh" "$R2/bounds/mislabel.ml"
CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_ocaml.sh" "$R2/bounds/mislabel.ml"
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 -B "$R2/bounds/evaluate_mislabel.py"
PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 -B scripts/cost/measure.py --bindir _build/install/default/bin --pluc "$PLUC" --out "$R2/corpus/measure.json" --work "$R2/corpus/measure.work"
PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 -B scripts/cost/guard.py matrix --bindir _build/install/default/bin --pluc "$PLUC" --out "$R2/corpus/matrix.json" --work "$R2/corpus/matrix.work"
PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 -B "$R2/corpus/check_corpus_r2.py"
PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 -B "$R2/corpus/check_repins_r2.py"
python3 -B "$R2/corpus/validate_repins_r2.py"
sh "$P/run_ocaml.sh" "$R2/corpus/api_r2.ml"
CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_ocaml.sh" "$R2/corpus/api_r2.ml"
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 -B "$R2/corpus/check_api_r2.py"
git diff 85352d76f HEAD -- test/dune test/family/dune
```

Exact subprocess argv/stdout/stderr are retained in the linked result files and logs. The re-pin validator deliberately records the inherited O1 pretty mismatch; it does not change that fixture. No full test/build campaign was rerun. Only this dossier and files under the authorized `r2/` probe directory were written. No unrelated findings or release claims are added.
