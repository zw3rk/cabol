Reviewer: codex gpt-6-astra, lane 80 review r1 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-12

# Verdict: REVISE

Lane 80 introduces a reproducible **BASE-success → HEAD runtime fault at both new scalar read-lift sites**. The representation record conflates differently cased names whose emitted bindings remain distinct. The stated FLAT-byte condition also fails: **37 existing matrix pairs grow by 1–9 bytes**. Four changed tracked theorem fixtures gain accepting executions; their changes are not behavior-identical. These are source-correct repairs, but fall under this review order's explicit sweep-specific blocking criterion.

Reviewed `family/repr-uses-20261112`, HEAD `fead9e248e74ba899e4ff3effe85b464b36a35d1`, against BASE `4768927c5`. Reused `T/repruses/r1/base-wt` without rebuilding or modifying it. `T` is `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover`. Evidence paths below are relative to `T/repruses/review-r1/`, unless explicitly qualified.

No compiler/test/documentation fixes, commits, pushes, or stash operations were made. HEAD and BASE Git working trees remain clean. The requested build and review-local scratch are the only generated work. A read-only delegated audit checked proof dependencies, matrix/fee evidence, documentation and the regression's causal chain; the primary reviewer independently ran the reported counterexamples, sweep evaluations, suite checks and persisted evidence audit.

# BLOCKING B1 — the read fact can describe a different emitted binding

Minimal program: `blocker-fn-mixed.cabol`.

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 N PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(42) TO n.
           GOBACK RETURNING FUNCTION LIST-DATA(N).
       END CONTRACT PROBE.
```

Both compilers compile this successfully. For the same Spending context, at **default, `-O 0`, and `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`**:

| Consumer | BASE | HEAD |
|---|---|---|
| `FUNCTION LIST-DATA(N)` | pluc 0, `(program 1.1.0 (con data (List [I 7])))` | pluc 6, `Type mismatch: in mkCons: element type does not match list element type` |
| `CALL "data-equals" USING N N RETURNING K`, then return K | pluc 0, `(program 1.1.0 (con integer 1))` | pluc 6, `Type mismatch: Expected data constant` |
| Direct witness, `GOBACK RETURNING N` | pluc 0, native integer 7 | pluc 0, native integer 7; byte-identical UPLC |

The CALL twin adds `01 K PIC 9 VALUE 0`; see `blocker-call-mixed.cabol`. The direct witness is `blocker-direct-mixed.cabol`. Replacing the source expression with `FUNCTION B-DATA("abc")` also reproduces the LIST regression in all modes (`blocker-bdata-mixed.cabol`). These are nine failing mode pairs, with two read consumers and one additional source-expression control.

The cause is concrete:

- `src/cps/transform_context.ml:592,597–599,614–616` uppercases the representation key. A write to `n` therefore installs Data for a subsequent lookup of `N`.
- `src/cps/transform.ml:2270–2271` records that fact but emits `TLet (id, ...)` with the original destination spelling, `n`.
- The WS read at `src/cps/transform_expr.ml:10029–10031` uses `lookup_var`; its fallback retains the original spelling (`transform_context.ml:788`). In this program the uppercase read still binds the native integer7 initializer.
- `lane76_reaching_repr` consults the conflated fact at `transform_expr.ml:8155`. The new `lane76_read_lift` returns Raw at `:8252`.
- The new FUNCTION-local `lift_data_arg` divert at `:10628–10630` and exported `lift_operand_to_data` divert at `:12441–12443` consequently omit the required `iData` around the actual native integer.

HEAD O0 UPLC independently exposes the mismatch: separate `N_1` and `n_7796` bindings remain; the latter receives `iData 42`, while the list item receives raw `N_1`. This is not inferred merely from source-level case rules.

The same-case controls (`blocker-{fn,call,direct}-same`) confirm the intended repair: when both write and read use `N`, the reaching value really is Data I42. HEAD's list/call results are then correct, and the direct witness returns Data I42 on both versions.

Integer7 is the **observed BASE behavior**, not a claim that BASE correctly implements case-insensitive COBOL assignment. The independent requirement forbidding BASE-success → HEAD fault still applies. The order identifies lane 69 as concurrent and unmerged; that does not authorize lane 80 to rely on another branch's future name-resolution changes. The fact used by a divert must describe the binding actually read, or remain Unknown.

Reproduce with `python3 blockers.py`. Complete commands, contexts, exits, diagnostics, values, costs, hashes and FLAT lengths are in `results.jsonl`; stable witnesses use the `blocker-` names. Earlier exploratory filenames differing only in case were superseded because this filesystem is case-insensitive; they are excluded from the verified totals and are not the retained evidence for this finding.

# BLOCKING B2 — FLAT-byte increases are excluded from the fee gate

The advertised “no fee rise anywhere” does not satisfy the requested **no FLAT-byte increase** condition. `T/repruses/r1/fee_r1.py:46–49` skips every BASE evaluator failure, including all repaired programs. It therefore measures only an unchanged successful subset.

Freshly serialized all **66 differing matrix UPLC pairs** with the required pluc and a 60-second bound per conversion:

- 64 pairs serialize successfully: **37 increases**, 27 equal sizes.
- Two overbudget O0 pairs fail parsing on both sides because of the nesting limit; they are inconclusive for FLAT serialization, not successful evaluations.
- Increases are **1–9 bytes**.
- Existing `r1-movechain/move-chain-hit`: **242 → 244 bytes** at default/b0, **874 → 879** at O0. BASE pluc6 `Expected data constant`; HEAD pluc0 unit.
- Existing branch-agree hit/miss O0: **1123 → 1132 bytes**.

The hit/miss pair was also freshly recompiled and evaluated, reproducing these lengths and outcomes. `matrix-flat.json` records every differing pair's conversion results; `matrix-audit.json` records the totals.

A smaller independent witness is `fee-minimal.cabol`. Use the same program header as B1, with:

```cobol
       WORKING-STORAGE SECTION.
       01 V USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 7 TO V.
           GOBACK RETURNING FUNCTION LIST-DATA(V).
       END CONTRACT PROBE.
```

| Mode | BASE | HEAD | FLAT bytes |
|---|---|---|---:|
| default/b0 | pluc6, mkCons element-type mismatch | pluc0, `(program 1.1.0 (con data (List [I 7])))` | 228 → 230 |
| O0 | same fault | same correct value | 944 → 949 |

The added lift at `src/cps/transform_expr.ml:10631–10633` repairs native-to-Data construction but costs bytes. The CALL-side counterpart at `:12444–12446` has the same coverage problem. This finding is about the explicit size constraint, not a claim that the corrected computation is undesirable or that failed BASE execution has a meaningful comparable successful CPU fee. Repair-size increases need an explicit acceptance decision; the existing success-only fee statistic cannot waive that requirement.

# BLOCKING B3 — tracked-source changes include new acceptance

Under question 1's explicit “a behaviour change … is BLOCKING” criterion, the sweep cannot be accepted as behavior-identical. All five changed programs were freshly compiled at default and b0 and evaluated with multiple positive/negative contexts. All ten pairs serialize successfully; none is an alpha-only change.

| Tracked source (abbreviated basename) | Structural UPLC change | BASE → HEAD result on the reached path | FLAT, default and b0 |
|---|---|---|---:|
| `blaster_constr_data_function_theorem_test.cabol` | Remove three outer `iData` applications around nested LIST-DATA, I-DATA and B-DATA results | integer-type fault → unit acceptance | 278 → 272 |
| `blaster_list_data_function_theorem_test.cabol` | Remove outer `iData` around I-DATA and B-DATA results | integer-type fault → unit acceptance | 283 → 279 |
| `blaster_list_accessor_function_theorem_test.cabol` | Remove outer `iData` around nested I-DATA | integer-type fault → unit acceptance | 273 → 271 |
| `blaster_selected_reference_input_function_filter_theorem_test.cabol` | Four `iData` → `bData` changes: computed policy, asset name, payload hash and nonce bytes | integer-type fault → unit acceptance on a matching reference input | 619 → 619 |
| `CU-051-encoins-core-aiken.cabol` | Remove outer `iData` around LIST-DATA in the signed triple | integer-type fault → later `unIData` bytes fault at PROOF-SIG | 353 → 351 |

The first three and selector are under `test/contracts/`; CU-051 is under `examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/`. The repairs follow FUNCTION result kinds in `lane76_reaching_repr` (`src/cps/transform_expr.ml:8233–8239`) and the new lifts (`:10628`, `:12441`). Their source code has unconditional ACCEPT after the relevant computations/select. These are **source-correct fault repairs, not BASE-success regressions**. Nevertheless they are concrete behavior changes, which the sweep-specific condition asks this review to block. Reporting the files merely as “EXPECTED” DIFFs and nonincreasing sizes does not establish identical behavior.

Reduced runtime witness: `sweep-reduced.cabol`, using B1's header, one `PAYLOAD USAGE DATA`, and:

```cobol
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 DN PIC 9.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION LIST-DATA(FUNCTION I-DATA(DN)) TO PAYLOAD.
           ACCEPT.
       END CONTRACT PROBE.
```

With datum `Constr 0 [I 7]`, BASE exits6 `Expected integer constant`, HEAD exits0 unit, at all three modes. A wrong-type bytes datum fails on both. The minimal source isolates the extra constructor removed by the read divert; the table above evaluates the actual tracked sources.

## Inputs and rejection controls

`run.py` constructs all exact input encodings; `results.jsonl` retains every pluc argument and complete output. `fresh-summary.json` gives the per-source results.

- First three fixtures: Spending datum `Constr 0 [B #6162, I 7]` reaches the computations. Each BASE faults and HEAD accepts. Swapped field types and a Minting-purpose context fail on both versions. Their source contains no business rejection branch; malformed/wrong-purpose contexts are the rejection controls.
- Selector: redeemer `Constr 0 [B #00, B #6162, B #616263, I 7, I 3]`. The reference input has the declared script credential, policy `SHA256(0000000000000007)`, asset name `03000000`, positive quantity, and inline datum `[SHA256(616263), I 2, B #0000000000000007, I 100000]`. HEAD accepts; BASE faults. No reference input rejects by error term on both. A wrong payload hash changes BASE's type fault to HEAD's clean error-term rejection.
- The selector's accepted encoded context has validity start0 and PRICE100000, contradicting its declared conclusion `SCRIPT ACCEPTS ⇒ start IS AFTER PRICE` (`test/contracts/blaster_selected_reference_input_function_filter_theorem_test.cabol:55–58`). This is a generated-UPLC counterexample, not a claim that the synthetic context meets every ledger-level transaction constraint, nor a claim that a previously proven theorem was disproved.
- CU-051 has **no accepting path**: the source ends in unconditional REJECT, even beyond the signature check. For a one-own-policy mint, BASE fails in triple construction; HEAD reaches the separate existing typed-PROOF-SIG unwrap fault (`unIData(B <64 zero bytes>)`). Empty mint and foreign-policy mint reject by error term on both; malformed redeemer fails on both. Reject-all acceptance is preserved, but the reached fault behavior is not identical and this row is not a completed source-correct runtime repair.

## Proof artifacts and status

No invalidated committed proof pin was demonstrated:

- `lode/BLASTER_STATUS.json` covers 24 bank/ctf entries, not these four theorem fixtures; `BLASTER_STATUS.md:3–8` states its historical generation date and zero product-closed fixtures.
- No corresponding committed sealed evidence/pins were found in `test/blaster_evidence`, `test/blaster_pins`, or the BLASTER status files.
- The first three fixtures are strict-smoke inputs (`scripts/test_blaster_smoke_strict.sh:187–203`). That script compiles each source and generates a fresh Blaster project at `:91–94`, then invokes Prepared/Obligations/Theorems/Diagnostics at `:96–100`.
- The selector is a generation/text fixture with Spec/Obligations builds (`scripts/test_blaster.sh:17323–17325`), not one of those strict theorem-proof cases.
- Generated Prepared imports the actual single-CBOR artifact (`src/blaster_scaffold_internal.ml:86–93`). `scripts/run_blaster_manifest.sh:9622–9628` consumes/copies generated project artifacts; provenance records artifact hashes (`scripts/blaster_provenance.py:990–1016`) and rejects changed hashes (`:1266–1286`). Proofs of old bytes do not establish proofs of HEAD bytes.

Consequently the proof subjects changed, and no fresh proof over these HEAD artifacts is claimed. **No Lake/Lean command was run**, as requested. B3 is the demonstrated sweep behavior change under the explicit review criterion, not an invented silent invalidation of a bank/ctf proof receipt.

# Read-site and element-fact audit

Beyond B1, I found no additional successful-BASE regression in the tested invalidation paths. This is bounded evidence, not a proof of all possible programs.

- Literal element writes record the stored inner kind at `src/cps/transform.ml:2748–2770`. Raw element-to-element copies carry a proven inner kind; other raw Data stores become unproven for typed unwrapping. FUNCTION arguments consume only Bytes/Int facts at `transform_expr.ml:10535–10546`, otherwise preserving the old unwrap.
- Dynamic-index writes invalidate all recorded elements of that array (`transform.ml:2771–2774`; `transform_context.ml:642–659`). Fresh variable-index and FUNCTION-index writes equal to literal1 at runtime both preserve BASE integer43. Straight-line literal overwrite and disagreeing/agreeing IF paths preserve BASE as well.
- Composite keys participate in the same snapshots and branch joins (`transform_context.ml:629–639,677–708`). Loop entry/exit and PERFORM effect invalidations use `lane76_invalidate_name_for_writes`, invalidating the base and its keys. Fresh TIMES, UNTIL, TEST AFTER, explicit EXIT, VARYING, and one-/two-call paragraph probes overwrite a formerly bytes element with integer42 and preserve the subsequent integer43 result at default/O0/b0. The b0 two-site paragraph uses the shared route: `shared-debug.json` records two PERFORM-CALL P sites on each compiler and byte identity with the evaluated artifacts. Element-copy bytes probes repair BASE to native length3.
- Arithmetic element writes record Int beside their integer stores. ADD/SUBTRACT on DATA tables are refused by the existing numeric-operand check, so those attempted probes are not runtime evidence. Numeric-PIC table controls compile and preserve their results.
- Whole-table SET/MOVE/CALL RETURNING/COMPUTE attempts are stopped by CBL-62. `CALL ... RETURNING ARR(1)` is not a supported parser form: `src/parser/parser.mly:3327–3328` accepts only an identifier. Thus the scalar-only CALL invalidation at `transform.ml:3198` is not a demonstrated missed successful element write on the present public route.
- Group MOVE involving these table fields is refused by existing checks. A CORRESPONDING control with no matching table leaf does not rewrite the element and remains a fault on both compilers; it is not proof of an actual table-copy operation. REDEFINES-table exploratory writes also fault on BASE and establish no successful alias overwrite. I do not promote these failing controls into alias/group soundness proofs.

The legacy scalar flow record was already extensively qualified in lane76 r7–r11; I read those reviews and CONTROLLER-ACCEPT-R11. Its explicit-Unknown joins, full-descent loop-effect union, paragraph guards and per-compilation allocation remain in place. The new scalar consumers nevertheless expose B1's separate binding-identity mismatch.

## SELECT follow-up

The SELECT shadow fix is correct for the reviewed `R_select` cases. Both the Unknown-cell arm (`transform_expr.ml:8161`) and known-cell arm (`:8195`) now ask the live SELECT binder fact. This matches the actual SELECT binding inside the WS preamble. Written/rebound SELECT spellings conservatively become Unknown through `lane34_binder_kind`/`live_select`; they do not reuse a stale VALUE cell. Qualified operands routed through `D_bare` reuse the same decision; genuine qualified WS bindings have their own read/storage identity.

Fresh script-hash SELECT probes cover numeric DATA VALUE7, valueless DATA, and PIC X VALUE initializers, with and without later Data writes, in all three modes: preserved successful results. The 36-cell databind suite also covers the reference-input shadow case. This establishes the targeted stale-initializer correction, not maximal precision for rewritten SELECTs or a cure for B1's ordinary-name collision.

# Repinned cells and DEBT corrections

The three repins are source-correct and do not weaken assertions:

- Fresh `move-chain-hit`: BASE data-type fault → HEAD unit; fresh `move-chain-miss`: BASE data-type fault → HEAD explicit error-term rejection. The source's ZERO rejection is the expected miss path. Both hold at default/O0/b0.
- Fresh q3 bytes FUNCTION cell: BASE `unIData(B #616263)` fault → HEAD exact `(program 1.1.0 (con integer 1))`, in all modes. FLAT sizes remain 286/1053/286. `check_accept_value` still requires success and the exact integer result; the WS helpers retain their existing unit/error-term checks and reference pins.

The documentation is not fully accurate against HEAD:

1. **`lode/DEBT.md:3241–3265` was not narrowed.** It still claims every DATA-table element uses unIData and quotes the exact repaired bytes-length program as faulting. The new test comment's reference to a “narrowed” entry is false. The remaining limitation is unproven/dynamic/linkage element kind, not the repaired literal-index reaching-Bytes case.
2. **MARK-FLOW `:3313–3316` says CBL-85 fires “exactly” for reaching Data.** `transform.ml:2497–2522` explicitly also preserves the historical declaration-based refusal for a native-valued DATA declaration. Lane76 controller acceptance retains that exception; the prose must retain it too.
3. **MARK-FLOW `:3323–3331` wrongly labels every listed lenient case Unknown.** `q1-call-rewrite` performs literal `MOVE "xyz" TO MV` before the group MOVE, so the record holds Bytes. Its group no-op remains BASE behavior; it is not an Unknown example.
4. ITEMB's named outcomes are supported: the later-rewrite element cell accepts integer1 on both, and freshly replayed `g2-item-b-remainder` faults identically. However, `:3288` should describe absence of a common reaching proof, not absence of any proven reaching write. Disagreeing proven writes also join to Unknown. A dynamic destination index does not itself make the scalar source's representation Unknown (`:3291`).
5. CORPBACK's simple hit/miss closure accurately describes the repaired bytes lift. Shared/loop fallback claims should remain bounded to the recorded conservative cases.

These are required report/documentation corrections, not additional demonstrated runtime regressions. They do not justify changing existing refusal semantics or reopening unrelated proof qualification.

# Matrix, survey, tests and limits

The stored matrix contains **7,050 paired records / 14,100 side rows / 2,350 probes at three modes**. Independent audit found complete evaluator return codes/full outputs for all successful compiles and correct saved UPLC SHA256 hashes for both sides. No missing artifacts or timeouts were found. Class totals match: SAME6340, BOTH-REFUSE644, FAULT-TO-OK41, FAULT-DIFF17, FAULT-SAME8.

The “58 changed” outcome rows are **41 successful repairs, 14 type-fault → explicit-error rejections, and three `g2-ba` fault-site changes**. `g2-ba` still attempts integer addition on bytes: unIData failure becomes `Expected integer constant`. It is disclosed in the report, but cannot be called a source-correct successful result. Eight further pairs have different UPLC with the same failure output; two are O0 pluc parsing failures. Thus 58 is not the number of all changed artifacts: there are 66 compiled pairs with differing UPLC.

All **5,659 both-success matrix pairs have identical UPLC bytes and identical complete evaluation/cost outputs**. Zero fee delta is established for that subset. It does not establish the universal size claim, contradicted by B2. `evidence.py`, `matrix-audit.json`, and `matrix-flat.json` retain the independent audit.

I read the survey script/aggregate and the author's order/report. The stored survey counts identify visited read decisions, not runtime correctness or changed-output proofs; its instrumentation is not present in final HEAD. No fresh instrumented survey or complete 799-source sweep was run. Instead every reported tracked DIFF was freshly compiled/evaluated and serialized, plus the selected matrix cells and adversarial sources described above.

Fresh verified scratch comprises **100 source variants / 295 BASE–HEAD compile-mode pairs**, including 51 paired compiler failures. Successful compiles were evaluated on 272 input-mode pairs: 119 same successful values, 93 BASE-failure → HEAD-success repairs, 51 both-failure controls, and **nine BASE-success → HEAD-fault pairs**, all B1. No changed successful value was found. All retained compiled artifact hashes recheck successfully. `fresh-summary.json` excludes superseded case-only filenames and the initial reserved-word exploratory sources; unsupported/refused programs and invalid exploratory forms are separately counted rather than treated as execution evidence.

Commands and outcomes:

- `DUNE_CACHE=disabled direnv exec . dune build -j 1 @install`, inside a 600-second subprocess timeout: **exit0**; `build.log`.
- `python3 run.py`, `adversarial.py`, `extra2.py`, `targeted.py`, `blockers.py`, plus the reduced sweep probes: serialized compiler runs bounded at 90s. Evaluation uses only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc --timeout 60`, with a 90s subprocess bound. Every command/context/result is recorded in `results.jsonl`.
- `_build/default/test/reg_CBL85_move_data_to_group.exe -runner sequential -no-cache-filename -output-file <review>/reg_CBL85_move_data_to_group.ounit.log`, 600s bound, review-local TMPDIR and exact pluc PATH: **544/544 pass**.
- `_build/default/test/reg_ws_databind_flows.exe -runner sequential -no-cache-filename -output-file <review>/ws-pinned.ounit.log`, 180s bound, HEAD CLI and cached **859baa83d** reference compiler: **36/36 pass**. An initial run mistakenly used lane80 BASE4768927c5 as this suite's historical reference and produced six reference-side expectation failures; `reg_ws_databind_flows.log` preserves that setup error, and `ws-pinned.log` preserves the corrected run. It is not a HEAD failure.
- `python3 evidence.py`: complete matrix artifact/evaluator audit and bounded FLAT conversions; **37 rises**, no missing/hash-mismatched matrix artifacts, no retained fresh hash mismatches.
- Final `git status --short` on HEAD and BASE: empty.

No full `dune test`, Lake/Lean, full fresh matrix, or fresh golden/sourcemap/register sweep was run. The author's additional focused/golden/map/register results remain supplied evidence. The passing tests and valid repins do not override the new runtime regression or the explicit size/sweep acceptance failures.

Verdict: **REVISE**.
