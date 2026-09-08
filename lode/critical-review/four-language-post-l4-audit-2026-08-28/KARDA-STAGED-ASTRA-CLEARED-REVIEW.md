# Independent cleared Karda staged review — 2026-09-08

**Disposition: REQUEST CHANGES** for the exact Karda source/test range
`d5eb11e31c3c7e07d36e70b0f43202ac23e52605..fefba12d4166259a25b10edf3bd7a38064e64735`.

One additional Karda-owned source-origin defect is confirmed independently of the known shared paid-output defect. Exact source approval cannot be given with only a shared-core composition hold.

Scope: benign Karda compiler source and tests, in `/Users/angerman/Projects/zw3rk/cabol-karda-astra-completion-20260908`. This is a cleared review, with no nested reviewer, provider dispatch, repository edit, commit, push, Dune command, install, or full build performed by this reviewer. Only external review evidence and the expressly permitted small copied probe were written. No whole-repository or security review was performed.

## Additional finding

### K1 — P2: Private checked residuals assign several different operations the same source origin

Affected construction points:

- `src/karda/fc01_cps.ml:44`, `:136`, `:141`: FC01 captures `span_of "selected"` for the output walk, then uses it for both the filter equality and the sum addition.
- `src/karda/fc01_cps.ml:190`, `:250`, `:254`: the new private FC05 builder repeats the output-phase collapse.
- `src/karda/fc01_cps.ml:270` and `:311`: FC05 captures `span_of "beneficiary_signed"` for the entire signer walk, including the distinct custodian equality.
- `src/karda/output_mask_residual.ml:238` and `src/karda/array_live_impl.ml:272`: static inspection finds the same selected-versus-sum collapse in the output-mask private residual helper. The caller supplies Array_ir operation 2 (`selected`) as the sole walk span; the helper uses it for equality and addition. This route was inspected, not dynamically probed.

The public checked residual APIs expose the wrong origins in `cps_program.body` **before optimization**. This is not a declaration-table discrepancy or the controller-owned `bounded_value_paid_to_at_least_core` problem. These builders construct their own list walks and do not call that shared paid-output core.

The copied probe calls the shipped installed `Fc01_residual.compile` and `Fc05_residual.compile`, using the candidate's existing one-output/one-signer fixtures. It reads checked RHS spans and the nearest actual CPS `TLocated` for each primitive:

| Route / generated operation | Correct checked RHS coordinate | Actual CPS coordinate |
| --- | --- | --- |
| FC01 filter `PEq`, `k_fc01_keep17` | `matches`, `2:9-2:40` | `selected`, `3:10-3:40` |
| FC01 sum `PAdd`, `k_fc01_add18` | `paid`, `4:6-4:17` | `selected`, `3:10-3:40` |
| FC05 filter `PEq`, `k_fc05_out_keep16` | `matches`, `2:9-2:40` | `selected`, `3:10-3:40` |
| FC05 sum `PAdd`, `k_fc05_out_added17` | `paid`, `4:6-4:17` | `selected`, `3:10-3:40` |
| FC05 custodian `PEq`, `k_fc05_sig_c41` | `custodian_signed`, `7:18-7:51` | `beneficiary_signed`, `6:20-6:55` |

Coordinates use one-based lines and zero-based columns, as CPS `Ast.loc` does. FC01's file is `examples/karda/fc01_fixture.karda`; FC05's file is `examples/karda/vault_s3_claim_cancel.karda`.

Positive controls are present in the same trace: FC01 payment/time comparisons retain `6:13-6:42` / `7:10-7:44`; FC05 payment/time comparisons retain `8:13-8:42` / `9:10-9:44`; FC05's beneficiary equality correctly owns `6:20-6:55`. Thus the probe distinguishes correct phase attribution from the incorrect sibling/phase attribution.

The candidate's existing residual origin tests both still pass. At `test/karda/test_ox_cps_spans.ml:442` and `:490`, they require located wrappers, the whole-program anchor, and a table; FC01 additionally checks filenames. They do not pin the filter, sum, or custodian primitive to its checked operation. The correct wrapper and filename therefore conceal the wrong operation coordinate. A uniform source shift also preserves this defect: the wrong phase's coordinate shifts with the file.

**Required repair:** pass each checked/Array_ir operation's span into the private constructor at the point where that operation and its operands are built. Separate filter, sum, beneficiary, custodian, and terminal/control origins as applicable. Retain explicit declaration tables separately. Add paired assertions that the actual primitive has its correct origin and does not inherit the selected/beneficiary/whole-program origin. Cover a repeated output walk and the beneficiary/custodian siblings. Keep the existing semantic positive/negative controls, raw public constructor shape, and located-versus-stripped UPLC identity. Do not add a name-to-location retrofit or a use queue.

Probe evidence: `karda-staged-cleared-probe/probe.ml`, `probe.log`, `compile.log`, and `provenance.json` under this report's directory. Compilation and execution both exited 0. Exit 0 means the diagnostic probe and copied existing assertions ran successfully; the trace above proves the missing regression assertions, not a successful source-origin gate.

## Known shared blocker and composition boundary

The preserved candidate `test_ox_cps_spans.log` is **22 tried / 2 failures / 0 errors / 0 skips**. Its failures remain visible:

1. FC01's three generated `matches` UPLC uses carry `test/karda/public-fc01.karda:6:13-6:42` instead of `:2:9-2:40`.
2. FC05 live CPS lacks its exact `matches` Array_ir coordinate `test/karda/public-fc05.karda:2:9-2:40`.

The recovered root handoff identifies the shared paid-output core's single threshold span. I checked that the Karda live call sites already supply distinct phase sites. The supervisor's reported separate repair result, 25/25 with 40 preserved UPLC signatures and public `.mli` preservation, is context supplied to this review; this review does not independently approve that shared repair.

At the start, HEAD was exactly `fefba12d4166259a25b10edf3bd7a38064e64735` and status was clean. During final read-only checks, HEAD advanced externally to `1178aa2af383ec39a82115a4317599da072ffb29` (`merge: compose reviewed paid-output phase origins for Karda`). The delta from the reviewed tip contains only `src/backend/residual_sc_fragment.ml`, `test/backend/dune`, and `test/backend/test_paid_phase_spans.ml`. The Karda files relevant to K1 still equal the requested immutable tip. The Karda `.cmxa` and `.a` used by the probe retain their recorded hashes. No later composed test result or approval is inferred. The reviewed scope remains the original exact range.

## Source, bounds, and test review

The exact range has **29 changed files: 16 source files and 13 test/config/client files**. All are under `src/karda/` or `test/karda/`. There are no example, shared-substrate, `.mli`, `src/karda/dune`, public API baseline/inventory, golden, published-map, or qualification-record changes. `git diff --check` passed.

The four commits are:

- `9e8ed4e8f`: enrolled bounds RED and separate Cancel control.
- `d3135cbf9`: sealed bounds consumption.
- `39d771faf`: source/CPS origin RED.
- `fefba12d4`: source-owned CPS composition.

The changed enrolled paths use `Enrolled_sc_fragment` for signers, paid outputs, authority inputs, and current-policy mint checks. FC03 chooses sealed S8 for the enrolled unannotated / S8 route; explicit teaching bounds remain distinct. Array-live mint/input routes similarly retain their explicit teaching-bound branch. I found no additional bound or purpose regression in the Karda changes.

The bounds suite selects its ten routes from the production census and checks route/source ID/role/path against its oracle. It invokes `_build/install/default/bin/karda` through `Public_compile_profile_suite.run_compile`; it then compares installed pretty, compact, map, and fingerprint bytes with the direct API on the same source and output path. Blueprint fingerprint and `compiledCode` are checked against the retained pretty bytes via Flat encoding, and map paths are checked against the actual source/output.

Dynamic cases pass `state.pretty` to real `pluc`; they do not evaluate the in-memory direct artifact or the host reference. FC05 Cancel and FC06 branch behaviors deliberately reuse their action-dispatch artifact identity. The preserved directory contains ten route directories and all 50 nonempty five-output files; this reviewer recorded their hashes without changing them.

The retained matrix covers S8 acceptance at the last position, missing signer, ninth-only success rejection, and early success plus an overlong tail. FC03's completing signer is distinct and the cardinalities are explicitly asserted. The analogous O8, I64, and P64 cases retain positive/negative controls and the early-success-overlong cases. FC05 Cancel accepts nine unread outputs on the same dispatch artifact; it is counted separately from the 52 bound walks. The inner-policy second-asset negative and four FC00 unread-field controls remain present.

All ten correct-purpose positives and fifty wrong-purpose executions use the same route artifacts. Source-purpose mutants either require an exact located structured refusal with no outputs/residue, or must execute a compiled mutant against the original-purpose context and reject. The recorded run has ten diagnosed mutants and zero compiled mutants. This supports refusal of incompatible source declarations, not support for compiling those alternate purposes.

`execute` requires success status and unit output for acceptance; rejection requires nonzero status, `Evaluation error`, and absence of `Parse error`. Missing tools, parse-only errors, and ordinary non-evaluation process failures do not automatically pass as validator rejection. This remains a textual evaluator-error classification, not an independently fault-injected timeout/crash classification proof. No timeout or cleanup assertions were weakened in this range.

The span changes remove name-ordered use queues while retaining declaration `loc_map`, `_program`, and output-file facts. `label_source_loop` is a local alpha-renaming pass: it leaves existing `TLocated` values intact, and declines if the requested stable name is already present. I did not find global source-location state or a post-construction name-to-source reassignment. The specialized checked-role lookup occurs during construction of the fixed checked plan. K1 concerns choosing the wrong operation span at those construction points.

Raw Array_core program bodies and the public Fc05 CPS facade are stripped of locations; the latter preserves its old source-agnostic call shape. Programmatic fusion explicitly disables its fabricated map, including when a caller requests map emission. Smoke's default map is disabled. The focused suite covers default disabled narrowing/script-argument routes, exact/empty/mismatched source paths, explicit declaration versus node origins, source shift/output leaf, early-use elimination, and O0–O3 fusion determinism. It does not establish a general all-route/configuration no-map guarantee: other legacy Array_core compile paths still request empty map skeletons, and checked residual configuration still forces source-map emission. Those are existing behaviors, not additional regressions attributed to this range.

No standalone new sibling/shadow regression for the alpha-renaming helper was found in the focused suite. Generic early/late occurrence tests are not a proof of all shadowing cases. The confirmed FC05 sibling error in K1 shows why operation-level tests remain necessary. The required full repeated-use O0–O3 case stops at its first failing iteration on this candidate; its presence is not a four-level green result.

Existing test changes add transparent `TLocated` traversal, move declaration expectations out of use queues, and replace the explicitly retired fabricated fusion-map assertion. Semantic acceptance/rejection controls remain. Some old queue-join assertions now intentionally compare empty lists; those are not counted here as replacement proof of exact use origins. The new residual tests need the nonvacuous strengthening described in K1.

## Verified evidence and limits

Commands below are preserved writer commands whose logs were read, **not rerun by this reviewer**:

| Command | Preserved result |
| --- | --- |
| `timeout --kill-after=30s 1200s dune exec test/karda/test_enrolled_bounds_purpose.exe` | Final exit 0; 13/13; 10 installed/direct identities, 40 signer assertions, 4 output, 4 input, 4 policy, separate Cancel, 50 wrong purposes, 10 diagnosed source mutants |
| `timeout --kill-after=30s 600s dune exec test/karda/test_ox_cps_spans.exe -- -runner sequential` | Exit 1; 22 cases, 2 known shared-phase failures |
| `timeout --kill-after=30s 600s dune exec test/karda/test_fl_w2_installed_client.exe -- -runner sequential` | Exit 0; 10/10, no skips reported |
| `timeout --kill-after=30s 1200s make test-karda` | Exit 2; both known phase assertions plus old AdaBasic nonexhaustive `TLocated` build error visible |
| `timeout --kill-after=30s 600s dune build @install --stop-on-first-error` | Exit 1; old AdaBasic `basic_ir.ml` nonexhaustive `TLocated` match |
| `timeout --kill-after=30s 600s make examples-karda` | Exit 0; five examples compiled |

`targeted-results.json` and its bounded focused logs also retain green residual/live/tooling/Karda runs. The writer's overall exit 124 is recorded in `karda-wall-checkpoint.json`, alongside an empty diff and the preserved process snapshot. It is not converted into a completed overall campaign result. The giant original job log was not read.

Reviewer checks were `git status --short`, `git rev-parse HEAD`, exact-range log/name/status/diff reads, `git diff --check`, source/build-copy byte comparisons, read-only retained-file hashing, and `ocamlobjinfo`. All 28 changed `.ml` files matched their build source copies when checked. `test/karda/dune` has no matching staged build-source copy; it was reviewed from the exact Git diff, not treated as an executable provenance proof.

The small copied probe used the inherited Nix-store OCaml tools, with `OCAMLPATH` pointing first to the candidate's `_build/install/default/lib` and retaining the inherited findlib paths. In external `karda-staged-cleared-probe/`:

```sh
timeout --kill-after=5s 120s ocamlfind ocamlopt -package cabol.karda,ounit2 -linkpkg -o probe.exe probe.ml
timeout --kill-after=5s 120s ./probe.exe
```

Both exited 0 promptly. Only the copied client was compiled; no project package or dependency was rebuilt. The initial diagnostic was refined once to print the checked RHS coordinates alongside the CPS coordinates; the final source and output are retained. The findlib duplicate-`digestif.cmi` warning is retained in `compile.log`.

**API proof limit:** source inspection confirms no public signature/inventory baseline edits, and the preserved installed client suite passes. The saved `smoke-{base,candidate}.interface` and `fc05_cps-{base,candidate}.interface` pairs are identical. However, `karda-astra/public-self-crc.json` contains the literal string `"Unit"` for every base/candidate entry, not hexadecimal self CRCs. It cannot substantiate the supplied 34/34 CRC claim. A fresh `ocamlobjinfo` extraction against the older `cabol-karda-rb01-bounds-20260908` installed tree finds 34 units on each side and 12 differing self CRCs; that older tree's CPS/UPLC interfaces lack `TLocated`, so this is **not an attribution of API breakage to the reviewed Karda range**. Exact-base CRC stability remains unverified without a baseline built with the same composed substrate. The actual extracted rows are retained in `public-self-crc-verified.json`; they must not be relabeled as an exact-range API failure or a 34/34 pass.

## Required next evidence

Repair K1 in the isolated Karda writer with exact operation-origin positives and wrong-origin negatives. Then schedule the smallest affected origin/residual checks against the exact recomposed candidate and rerun the existing strict bounds suite. Preserve the two original failing live assertions until they pass with the reviewed shared repair. Obtain a valid same-substrate exact-base public self-CRC comparison. Full lane/install and separate map/artifact deltas remain controller-owned gates when the heavy slot is available.

This report grants no artifact, L4, PREP_CEK, Wave 6, publication, push, or later-composition approval.
