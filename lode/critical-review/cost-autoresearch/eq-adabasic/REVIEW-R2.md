verdict: ACCEPT
# AdaBasic spent output reference: narrow second review
reviewer: gpt-6.1-sol (codex CLI; second round, narrow); author: Claude Sonnet 5.5

## scope

R1 is closed. No remaining change is required within this review's scope.

Reviewed exactly `git diff c01320518..HEAD` on branch `family/eq-adabasic`, at HEAD `b49e2d94f47145c63ad38bb78f1f355a2792e00f`. The single author commit changes `residual_sc_narrowing.ml`, `residual_sc_record.ml`, and `test_eq_spent_ref.ml`: 117 insertions, 13 deletions. `git diff --check c01320518..HEAD` exited 0. The worktree was clean on entry. This dossier is the only repository file changed by the reviewer; no build or commit was performed.

Read the round-1 dossier and the supplied author R2 probes and register proposal. Independently generated the evidence reported below through the supplied public CLI and `pluc`, rather than treating the author's results as verification. Round-1 accepted points were not reopened.

Evidence and command abbreviations:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-eq-adabasic
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-probes/r2
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
BASE=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin3
NEW="$R/_build/install/default/bin/adabasic"
```

`NEW` resolves to `_build/default/src/adabasic/adabasic_main.exe`. Its SHA256 is `68f18338a245b49361f13d3bcf367d1acffc36afa62fc994dfcbdbae920548da`; the supplied base compiler's SHA256 is `c8d91640cd5af52cf95dd6cde8212e69e675661cac401f12afd3b730a7fb95d3`. Evaluator: `pluc version 0.2.0`. Compiler/evaluator subprocesses were bounded by 30-second timeouts, the test by 180 seconds, and each matrix/measurement command by 900 seconds. Drivers, sources, arguments, emitted UPLC, commands, and results are under `P`.

## R1

Both changed entry points now wrap the complete fragment body in `Basic_spent_ref.guard ~context_var:"ctx"` when the resolved purpose is Spending. The guard precedes body bindings and projections, applies to unused references, and is conditional on the declared purpose rather than source-example recognition. The previously accepted helper still discriminates Data kind before partial decoding, proves tag 0 and exactly two fields before projection, and checks Bytes then Integer. It adds no byte length or integer range restriction.

Ran `python3 "$P/replay.py"` (the round-1 `run_probes_v2.py` copied into the new evidence directory), exit 0. Eight compiling programs received the original 19 reference inputs, for 152 actual runtime outcomes; the legacy program was separately refused. Results:

| Program | Well-formed controls | Malformed references |
|---|---|---|
| `narrow-unread` | All five accept | All 14 reject/check |
| `narrow-ref-id` | Three accept; the two empty-ID cases fail its signer policy | All 14 reject/check |
| `old-record` | All five accept | All 14 reject/check |
| `constant-context`, `time-context`, `named-time-context` | All five accept in each | All 14 reject/check in each |
| `no-context`, `any-time-context` | All five accept in each | All 14 still accept in each |

The five controls are signer ID/index zero, empty Bytes/zero, empty Bytes/-1, and signer ID with indices +2^128 and -2^128. The malformed set includes wrong/huge tag, surplus fields, empty constructor, Integer/List/Map replacing the reference, wrong scalar kinds, and deeply nested malformed values in either field. Every malformed-reference rejection on the two repaired surfaces is the explicit error term; none is a builtin fault or experiment error.

`extra.py` additionally supplied a one-field reference, Bytes replacing the reference, and swapped scalar fields to all three R1 programs: all nine reject/check. The REF.ID program also accepts empty Bytes/index -1 after empty Bytes is included in the signatories, proving that its original empty-ID rejection is policy behavior, not an ID-length restriction.

Exactly four new program variants attempted to reopen R1:

| Variant | Public CLI result and value evidence |
|---|---|
| Narrowing binds `REF.INDEX` only, using `VALIDITY.FROM >= REF.INDEX` | Compiles; all 17 malformed references reject/check. Empty Bytes/zero and empty Bytes/-1 accept. +2^128 fails the stated comparison; -2^128 accepts. |
| Narrowing has several legs: reference signer, literal signer, and validity | Compiles; all 17 malformed references reject/check. Satisfied signer controls, including negative indices, accept; empty IDs fail the signer leg as expected. |
| Record body attempts `REQUIRE HAS_SIGNER CONTEXT.REF` | Compile exits 1: `[ABAS-SC-RECORD] unknown ScriptContext field "REF"; the record exposes DATUM and REDEEMER`. This grammar has no spent-reference projection to evaluate. A compile refusal is not runtime strictness evidence. |
| Narrowing with a typed datum and signer/deadline legs | Compiles; all five well-formed controls accept and all 17 malformed references reject/check. |

Ordering probes use the compiling datum narrowing and record programs with an otherwise faulting datum. With a valid reference, datum decoding faults in a builtin; with an Integer reference, both reject by the explicit error term first (`ordering-probes.json`). REF.ID and REF.INDEX probes likewise reject malformed reference shapes explicitly before their partial projections. An initial datum-ordering invocation named a nonexistent artifact; it was corrected and is not counted as a runtime result.

Replayed the round-1 curried parameter probes for `sr0`, `sr1`, `sr2`, and `Other`: compile each public source, then evaluate with `--arg '(con data (I 0))'` followed by the complete context. All 16 outcomes are preserved: valid and empty-Bytes/negative accept; deeply malformed ID and index reject/check. Evidence: `curried-parameter-probes.json`.

## surfaces without the rule

No additional public surface declaring a spending context was found without the rule. The author's exclusions are accurate, with public reachability and purpose behavior checked as follows:

| Named exclusion | Confirmation |
|---|---|
| `VALIDATOR V SPENDING` without a CONTEXT clause, with lone `ACCEPT` | Compiles and accepts all 19 reference inputs. It also accepts each non-spending purpose in the otherwise satisfied context, matching base. It does not declare a spending context. |
| `ANY CONTEXT Ctx` reading validity | Compiles and accepts all 19 reference inputs and all five non-spending purposes with satisfied validity, matching base. It declares an unrestricted context, rather than a spending context. |
| Non-spending purposes | All five canonical context declarations and all five narrowing declarations compile and accept their own satisfied purpose contexts. Their wrong-spending-purpose controls reject, including a malformed reference. The record surface compiles Minting and accepts its satisfied context; its other four purposes remain refused by name on base and new. |
| Retired legacy `PROGRAM` | The original probe and a complete legacy datum/legs program exit 1 with `ABAS-CLI-LEGACY-RETIRE`. No script is emitted or evaluated. |
| Legacy `residual_sc_legs` route | Unreachable through the public CLI: `route_source` sends PROGRAM to retirement; the only noncanonical admitted openers are PLUTUS and CONTEXT, which select the record or narrowing candidate before legacy legs. Authentic legacy legs with either opener prepended are refused by those parsers. These inaccessible library routes are not findings. |

Also compiled the original spending narrowing/record sources with both base and new and evaluated each on the five non-spending ScriptInfos, preserving the satisfied TxInfo and redeemer. All three reject/check on every such input. Across these tests and the exclusion/non-spending program controls, all 58 paired base/new value outcomes match, including rejection kind. Compile refusals for the four unsupported record purposes also match. Evidence: `extra-compile.json`, `extra-values.json`.

## round-1 results preserved

Ran `python3 "$P/matrix_driver.py"`. It selected all 14 AdaBasic manifest cases and first SHA256-compared every snapshot source with the worktree: all match. Exact selections are recorded in the driver and command logs. Its commands are:

```sh
python3 "$H/guard.py" matrix --bindir "$BASE" <all 14 --case selections> --out "$P/matrix-before.json"
python3 "$H/guard.py" matrix --bindir "$R/_build/install/default/bin" <same selections> --out "$P/matrix-after.json"
python3 "$H/guard.py" compare "$P/matrix-before.json" "$P/matrix-after.json" --out "$P/compare.json"
python3 "$H/measure.py" --bindir "$R/_build/install/default/bin" --case locked-fc01-adabasic --out "$P/cost-after.json"
```

Both matrix commands exit 0. Eleven measured cases contain 1,613 rows; the same three declared factory gaps remain excluded, not passed. Compare exits 1 because it reports the expected 69 flips: every one is accept → reject/check, with no other verdict or rejection-kind change. The complete comparison JSON equals the round-1 `compare.json` exactly. Every new after-matrix case's status and full value rows also equal the round-1 after-matrix. The protocol-parameter SHA256 remains `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.

The measurement exits 0 and reproduces the locked fixture exactly:

| CPU | Memory | Witness bytes |
|---:|---:|---:|
| 35,854,574 | 137,545 | 1,240 |

Ran the requested sweep using the existing installed compiler, with no build fallback:

```sh
python3 scripts/test/family/route_sweep.py --langs adabasic --out "$P/sweep-r2.jsonl"
```

Exit 0: `sweep: 155 rows  HOLD 155  IMPROVE 0  REGRESS 0`. This preserves parse-route results; HOLD is not substituted for runtime acceptance.

## tests

The additions in `test/adabasic/test_eq_spent_ref.ml` are value-level tests. `Ctx.compile_ok` calls `Adabasic_canonical_cli.compile_source`, the public compile seam; evaluation receives actual Data through `Eval_reference.evaluate_validator_with_data`. Acceptance requires unit success. Malformed references require exactly `Eval.Failure "error term"`; builtin faults, unsupported evaluation, and success all fail the assertion. The tests cover unread narrowing, REF.ID-bound narrowing, and the record program, with accepting controls and preserved wrong-purpose rejection. The signer-policy negative control remains present.

Executed the supplied prebuilt test directly, with `OUNIT_RUNNER=sequential`, scratch TMPDIR, and scratch working directory:

```sh
"$R/_build/default/test/adabasic/test_eq_spent_ref.exe" -runner sequential -no-cache-filename -output-file "$P/test-eq-verbose.log"
```

Exit 0: `Ran: 6 tests in: 0.15 seconds. OK`. Command and output: `test-eq-command.json`, `test-eq.log`.

The three new regression bodies are byte-identical to the preserved round-1 reviewer sources. Fresh evaluation of their preserved round-1 UPLC proves the additions would fail there: unread narrowing and record accept wrong-tag, Integer, and wrong-index references; REF.ID accepts wrong-tag/wrong-index references and faults in a builtin on Integer. The new exact explicit-rejection assertions fail on each of these outcomes. This is counterfactual evidence from the preserved round-1 artifacts, not a claim that a newly rebuilt round-1 test executable was run.

Changing the shared beneficiary from `"ben"` to 28 bytes corrects the accepting fixture to a ledger-sized beneficiary key hash; it does not weaken a test. The existing assertions are unchanged, the malformed set grows from 10 to 12 shapes, and ID values for signer-policy probes are chosen to satisfy that policy before testing reference shape. There is no new reference-ID length requirement: empty ID controls still accept where policy allows. Direct CLI value controls with both three-byte `ben` and 28-byte beneficiaries also accept on all three R1 bodies. Thus the fixture change neither hides a short-reference rejection nor relaxes a behavior assertion.

## register text

Read every sentence of the supplied `register-proposal.md`. Its spending-context scope, exact reference shape, absence of byte-length/index-range restrictions, explicit error behavior for malformed references, three covered surface descriptions, and listed exclusions are true of the new compiler within the established reference-rule scope. The proposal does not claim to make malformed outer ScriptContext/ScriptInfo envelopes total; those already accepted round-1 limits remain unchanged.

Executed its actual DO and DON'T on the stated unread narrowing program, with validity starting at 1000, and on the stated PURPOSE SPENDING record program with satisfied datum/signer/deadline policy. For each:

```sh
"$NEW" compile "$P/<program>.abas" -o "$P/<program>.uplc"
pluc --costs-stdout "$P/<program>.uplc" --arg <complete valid context>
pluc --costs-stdout "$P/<program>.uplc" --arg <same context, reference tag changed to 1>
```

DO exits 0 and prints `(program 1.1.0 (con unit ()))`. DON'T exits 1 with `Evaluation error: Encountered error term`, not a builtin fault. Complete argv and raw stdout/stderr are in `narrow-unread-{valid,tag-1}.pluc.txt` and `old-record-{valid,tag-1}.pluc.txt`. Its other DON'T shapes and DO boundary controls were also exercised by the reference probes above. No register wording change is required.

## findings

none

## what you did not check

No dune, lake, build, full AdaBasic/backend suite, whole-tree audit, other-language requalification, release gate, deployment, commit, or register edit. No new performance claim or optimization experiment. Round-1 accepted source-map, datum/Maybe/envelope, cost-pin, and other-language matters were not reopened. The three existing manifest exclusions remain exclusions. Unsupported record reference projections and retired legacy routes have no runtime result; library-only emission was not substituted for public CLI reachability.

The supplied compiler/test executables were used as built; correspondence with the source was not established by a prohibited rebuild. The preserved round-1 regression UPLC was used only to demonstrate that the new tests discriminate the old behavior. All second-round replay, matrix, cost, sweep, ordering, register, and current-test results were generated afresh.
