verdict: REVISE
# CABOL identical-matrix strictness review

reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: Claude Sonnet 5.5

## Scope

Reviewed exactly `git diff 4d7c33441..HEAD`, with HEAD `36ec350c8ee1abe9ae1d7009d3cdc42846ab06fe`: e038e07a6 (laws), 1c8ee89e7 (goldens), and 36ec350c8 (tests, test contexts and primop pins). The locked matrix passes. The general boundary implementation and the register need the changes below.

Read the supplied `cabol-id-order.txt`, the proposal, and rulings 5 and 9 with `git show integration/residual-closure-staging-20261013:lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`. This was a bounded HARDEN review. Independent read-only subreviews covered tests/AST and goldens; I reproduced the matrices, costs, extra programs, and emitted-code evidence. No build, dune, lake, commit, push, or fixture edit occurred. This dossier is the only worktree change.

Path abbreviations used in commands and evidence descriptions:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-eq-cabol
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/cabol-id-probes"
C="$R/_build/install/default/bin"
B="$T/eq/cabol/id/bin-r1"
PC="$T/bin3"
```

The prescribed saved round-1 compiler exists; no fallback to the older bin3 CABOL compiler was needed for the never-looser comparison. SHA256: current CABOL `7080dd1dcc8f1b130043e82ecbf0592bb873d5f390a766049a3e2459c977d831`; round-1 `6f19df1c0aba3e5ebe109b050a3e01a029a368a4bfa3cc0188b4e55012f7eedd`. Evaluator reports `pluc version 0.2.0`; pinned parameters SHA256 `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`. Store package names are not used as evaluator version evidence.

Scope check: the diff changes 23 files, exclusively shared AST metadata, CABOL parser/CPS, CABOL tests and the listed golden artifacts. No Midnight path, PasCard, other language, shared backend, lode, example, corpus source, or locked fixture changed. All six tracked files under `test/family/locked_fc01` have identical base/HEAD SHA256 values, recorded in [locked-sha256.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/goldens/locked-sha256.json). Shared AST effects are qualified under tests and pins; “no program parses differently” is not literally true.

Route sweep, run without building:

```sh
timeout 600 python3 "$R/scripts/test/family/route_sweep.py" --langs cabol --out "$P/sweep-id.jsonl"
```

Exit 0, exact output:

```text
sweep: 155 rows  HOLD 155  IMPROVE 0  REGRESS 0
  cabol     HOLD 155  IMPROVE   0  REGRESS   0
```

## Acceptance test

The independent driver [run_harness.py](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/run_harness.py) ran `guard.py matrix` with the current compiler over all nine CABOL manifest cases, the saved round-1 compiler over the same cases, and bin3 PasCard over its locked case. Each subprocess has a 600-second timeout; the driver was bounded by:

```sh
timeout 1200 python3 -u "$P/run_harness.py"
```

Its exact resolved argument vectors are printed by the driver and stored in matrix/measurement JSON. In particular, the fixture invocation is `python3 "$H/guard.py" matrix --bindir "$C" --out "$P/matrix-after.json"`, with repeated `--case` for fc00-cabol-ref through fc07-cabol-ref and locked-fc01-cabol.

```text
locked-fc01-cabol: 118 rows {'accept': 48, 'reject': 70}
FIXTURE 118 verdicts Counter({('reject', 'check'): 70, ('accept', None): 48}) target differences 0 rerun reference differs False
```

Compared every name, verdict and reject_kind with the supplied `target-pascard-matrix.json`, case locked-fc01-pascard. All 118 context hashes also agree with both that target and my fresh PasCard run. No experiment errors or builtin-fault rejects occur in the candidate fixture matrix. [fixture-differences.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/fixture-differences.json) is `[]`; evidence is [matrix-after.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/matrix-after.json) and [matrix-pascard.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/matrix-pascard.json).

## The laws value by value (PasCard, CABOL, same or different)

PasCard's primary decode is `src/pascard/ep_decode.ml`; kind dispatch is at 176–205, exact constructor validation at 237–251, and its null-tested count proof at 210–231. Schema declarations are `src/pascard/lib/PlutusV3.pasunit:4–58`. CABOL's new kind gate is `src/cps/transform_v3_helpers.ml:106–118`; exact constructor/count helpers are at 46–130. Checks use declared types and positions, not fixture beneficiary bytes, deadlines, or datum names. My differently named CUSTOM-PAYLOAD programs exercise this.

| Value | PasCard | CABOL | Judgment |
|---|---|---|---|
| ScriptContext | `ep_decode.ml:286–291`: Constr tag 0, exactly 3; redeemer opaque | `transform.ml:6055–6065`: same kind/tag/count and projections | Same on the locked route |
| TxInfo | `ep_decode.ml:294–296`, schema `PlutusV3.pasunit:29`: tag 0, exactly 16; unread children opaque | `transform.ml:6066–6082`: same outer shape; declared typed children additionally checked eagerly | Same for fixture; own eager law for other programs, with layout defects below |
| Interval | `ep_decode.ml:425–439`: tag 0, exactly 2; lower side consumed, upper opaque | `helpers.ml:231–239`: same outer shape, lower checked eagerly | Same fixture; unread lower still checked by CABOL |
| Lower Bound | PasCard: tag 0, exactly 2 | `helpers.ml:233`: tag 0, exactly 2 | Same |
| Extended point | `ep_decode.ml:440–455`: consumed lower must be Finite tag 1, exactly one integer; infinities reject through the time policy | `helpers.ml:204–227`: Finite one integer; NegInf/PosInf empty permitted by boundary, then time statement fails closed | Same fixture decision. CABOL's unread-range law permits infinities. Negative tags incorrectly pass its shape check |
| Closure | `ep_decode.ml:459–482`: constructor, empty fields, compare with Closed; source treats other tags as open | `helpers.ml:192–200`: constructor, empty, tag < 2 | Intended CABOL law is Bool 0/1. Documented positive unknown-tag difference is coherent; negative-tag hole contradicts that law |
| Upper Bound | Not inspected by lower-bound primitive | Not inspected by new boundary | Same, including malformed upper values |
| Signatories | `ep_decode.ml:365–419`, `ep_lower.ml:134–154`: list; every element bytes28, even after a match; no cap | `helpers.ml:145–169`: list and all elements bytes28, before procedure; later membership is separate | Same fixture; eager check applies even if procedure never asks for a signature |
| Spending ScriptInfo | `ep_decode.ml:299–301`, schema: tag 1, exactly 2 | `transform.ml:5861–5870`: same; tagged child walker at `transform_si_walker.ml:129–152` | Same |
| Spent reference | `ep_decode.ml:305–325`, applied by `ep_lower.ml:294–327`: Constr 0, 2 fields, bytes of any length and integer of any sign | Declared TAG group gets kind/tag/exact count; BYTE-STRING and INTEGER children get kind checks | Same fixture. PIC X(32) imposes no length; negative/huge index still accepted |
| Maybe | `ep_decode.ml:330–356`: constructor; Just 0 exactly 1, Nothing 1 exactly 0; datum cast rejects absent | `transform_si_walker.ml:182–268`: same envelope shapes; OPTIONAL Nothing reaches procedure | Same fixture rejection because its procedure requires a datum. Different on an unconditional-accept optional program; pre-existing |
| Datum | `ep_decode.ml:361–363`, `ep_lower.ml:281–292`: declared record tag/count | Tagged Just payload: same declaration-derived kind/tag/count | Same fixture; not hardcoded to two children or tag 0 |
| Datum scalars | `ep_lower.ml:88–118`: integers or bytes28 checked when policy reads that operand | `helpers.ml:252–261`, `si_walker.ml:109–121`: supported declarations checked before procedure, including unused fields | Same fixture, whose policy reads both. Coherent own eager law elsewhere; comparison must be recorded |

INTEGER and POSIX-TIME metadata both carry integer-kind checks. BYTE-STRING permits all lengths; PAYMENT-KEY-HASH requires 28 regardless of PIC. Only PAYMENT-KEY-HASH OCCURS DYNAMIC validates every element. Other typed OCCURS DYNAMIC declarations check list kind alone (`helpers.ml:255`); this additional exclusion is missing from the proposal.

The generic preamble is not fully total yet. Minting unwraps bytes at `transform.ml:5893`, Certifying unwraps an integer at 5930, Proposing at 6005, and ANY unwraps ScriptInfo at 6046 before any kind test. The first three occur before the new declared-child walker can reject; the ANY child-walker exclusion does not explain the missing kind guard on its outer ScriptInfo. These branches retain the same faults as round-1. They share the changed generic preamble and contradict its claimed total-decode law; require kind guards, without imposing new payload structure or new ANY arity rules.

## Probes beyond the 118 rows

Reran the author's deeper check against the worktree compiler and bin3 PasCard, bounded by 600 seconds:

```sh
timeout 600 python3 -u "$T/eq/cabol/id/deep.py" "$C" "$PC" "$P/deep-work"
```

Exact result: `contexts: 1941 differing: 0`. All 20 base verdicts also match, including open/closed thresholds, infinite lower bounds, several signers, no signers, empty/long reference id, negative/huge index and negative deadline. Output is [deep.log](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/deep.log). These are 20 bases plus mutations to depth 9, not 1,941 independent ledger transactions.

My independent [probes.py](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/probes.py), run as `timeout 600 python3 -u "$P/probes.py"`, evaluated 208 contexts through both unchanged locked fixtures. It crosses all three lower and upper point kinds with both closures; tries finite threshold/big/negative times; changes kind at every decoded level to bytes, integer, list, map or constructor as applicable; adds and removes record fields; and replaces upper bound/point/closure values too. It tests 0/1/3/9/20 signatories, malformed elements at front/middle/end, 27- and 29-byte hashes, datum hash lengths 0/1/27/28/29/32/64, wrong datum-field kinds, reference id lengths 0/1/27/28/29/32/64 and signed/big indexes. Added-field probes include context, transaction, interval, lower bound, point, closure, ScriptInfo, reference, Maybe and datum. List/constructor substitutions are included. Outcomes: 57 accepts, 151 explicit-check rejects, zero evaluator faults.

Exact output: `OWN FIXTURE PROBES 208 differences 5`. The only differences are:

| Exact row label | CABOL | PasCard |
|---|---|---|
| closure.tag.3 | reject/check | accept |
| closure.tag.4 | reject/check | accept |
| closure.tag.5 | reject/check | accept |
| closure.tag.6 | reject/check | accept |
| closure.tag.1000 | reject/check | accept |

All five full evaluator arguments are in [value-differences.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/value-differences.json). Precisely: take the unchanged guard accepting context `vesting_claim` and replace only `root.0.7.0.1` with `Constr t []`, for each listed t. Tags 2, 7–13 and 100 reject/check in both. These positive unknown tags are malformed Bools and their difference is already named by the proposal; ruling 9 permits CABOL's own law. No fix requested merely to copy PasCard's anomaly.

[value-probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/value-probes.json) contains the complete rendered argument, verdict and kind for every row, including all malformed upper values accepted by both. Do not call upper opacity a total check of the whole interval.

Further cases are in [extra-probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/extra-probes.json), produced by `timeout 600 python3 -u "$P/extra.py"`. Negative closure tags -1/-2 accept in both locked fixtures. Negative point tags reject/check in both fixtures because their time policies require Finite, but the unused-range CABOL program accepts them. The unused-range program also accepts closure -1/-2. This is a defect against CABOL's own stated alternatives, not a demand to match PasCard on more rows. pluc admits these arguments and returned actual unit success, not an experiment error.

## Generality

Three independently written spending programs use the same public compile route, retain the ledger context/transaction shapes, rename the payload CUSTOM-PAYLOAD, and change its declared fields and policy:

| Program in P | Law it must enforce | Independent outcomes |
|---|---|---|
| integer_datum.cabol | Datum tag0/exact2: NUMBER INTEGER and OWNER PAYMENT-KEY-HASH; typed range/signatories also eager. Policy reads only NUMBER = 17 | Valid accepts; 18 rejects by own decision; wrong integer kind rejects/check; unused owner integer/27-byte hash and unused malformed signer reject/check |
| three_field_datum.cabol | Datum tag0/exact3: NOTE BYTE-STRING, CLOCK POSIX-TIME, TALLY INTEGER. Policy reads only TALLY = 3 | Valid accepts; empty note accepts; unread note integer or clock bytes reject/check; wrong tally kind and extra datum field reject/check |
| unused_fields.cabol | Context/TxInfo/ScriptInfo/Maybe/reference plus unused datum integer/hash checks; range/signatories declared only FILLER DATA. Procedure ACCEPT | Valid accepts; unused integer/hash wrong kinds reject/check; malformed undeclared range/signatories accept; Nothing reaches ACCEPT |

The final 28 base generality results and all exact arguments are [generality-probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/generality-probes.json). Equivalent policy probes were compiled with PasCard as well. Its allowed locked datum scalar layouts use PosixTime for numeric operands and PaymentKeyHash for the ignored byte slot; no identical public BYTE-STRING declaration claim is made for the PasCard counterpart. Unused owner/hash/time fields and unconsumed signatories accept there, while CABOL rejects them. Those are coherent eager-vs-demand-driven differences under ruling 9, not required behavior changes.

Additional new defects by value:

| Probe | Current | Round-1 | PasCard counterpart |
|---|---|---|---|
| typed_filler.datum_filler_wrong: datum's FILLER PAYMENT-KEY-HASH holds I 0 | reject/check | accept | accept |
| typed_filler.tx_filler_wrong: fee FILLER INTEGER holds bytes | reject/check | accept | accept |
| filler_ledger_inputs: inputs FILLER INTEGER holds the actual ledger input list | reject/check | accept | accept |
| tx_redefines_overlay: FEE INTEGER and FEE-ALIAS REDEFINES FEE INTEGER, actual fee integer | reject/check | accept | accept |
| seventeenth_tx_child: 16 physical fields declared, followed by EXTRA INTEGER | reject/evaluator | accept | not compared: invalid CABOL layout |
| dynamic_integer: INTEGER OCCURS DYNAMIC contains bytes | accept | accept | not compared |

Sources and full exact contexts are linked by label in generality/extra JSON. FILLER skipping exists only for immediate ScriptInfo children (`si_walker.ml:129`). Shared typed-child checks at `helpers.ml:302–311` do not skip it, so typed FILLER inside TX-INFO or a TAG group is checked. In TX-INFO, `transform.ml:5820–5825` enumerates REDEFINES as fresh positions; FEE-ALIAS is incorrectly checked at field4, the mint map, instead of representing the existing fee field3. The 16-field count proof does not justify a subsequent head at implicit position16; current compilation succeeds and the script builtin-faults. Explicit FIELD-INDEX bounds already have validator DATA008 (`validator.ml:117–122`); implicit positions need a corresponding located refusal.

Direct pluc runs corroborate the fault classification. The exact command vectors, including full `--arg` strings, and raw stdout/stderr are in [raw-errors.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/raw-errors.json). All three return1. FILLER and REDEFINES emit `Evaluation error: Encountered error term` (with generated file/line prefix); the seventeenth-child program emits exactly `Evaluation error: headList: empty list`.

Other purpose programs and PasCard cast counterparts were run too; all complete arguments are [purpose-comparison.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/purpose-comparison.json):

| Mutation of ScriptInfo | Current CABOL | Round-1 CABOL | PasCard |
|---|---|---|---|
| Minting tag0, one integer rather than bytes | reject/evaluator | reject/evaluator | reject/check |
| Certifying tag3, byte index rather than integer | reject/evaluator | reject/evaluator | accept |
| Proposing tag5, byte index rather than integer | reject/evaluator | reject/evaluator | accept |
| ANY: integer ScriptInfo rather than Constr | reject/evaluator | reject/evaluator | accept |

These are not newly loosened verdicts. They establish the proposal's total-decode overstatement. CABOL's index/outer-ScriptInfo requirements may remain its own law; they should reject malformed values explicitly. Do not copy PasCard acceptance of malformed payloads merely to make these other programs equal.

Register audit: proposal `register-proposal-id.md:3–10` is not yet entirely true. Its DO examples were exercised by the locked matrix, deep run and my exact value table: kind/count/hash checks, arbitrary BYTE-STRING length, integer index signs, negative deadline, multiple signers and upper opacity behave as described. Its DON'T for plain FILLER DATA is confirmed by the unused-fields program. Its typed-FILLER exclusion is false. Its exact Bool/Extended alternatives omit negative tags that currently pass. Its blanket total-decode opening omits four retained preamble faults and the invalid-position fault. Its surface list omits non-key-hash dynamic-list element opacity and known eager-vs-PasCard differences.

The remaining listed exclusions are true by the inspected walker/checker: no recursive descent into a group nested inside a checked group; TAG group without children has kind/tag but no declared arity; untagged ScriptInfo records use generic legacy binding; ANY skips tagged child walking while typed TX-INFO checks still run; redeemer opaque; untyped TxInfo fields opaque beyond outer count; upper bound opaque; later CALL/ASSERT/EVALUATE MATCHING decoding keeps its own rules. Thus the supplied exclusion list is neither complete nor wholly true. Keep the genuine exclusions; correct the implementation defects and add the missing qualifications. Existing alternative statement/reference-input decoding was inspected only enough to bound the claim, not requalified as total.

## Never-looser comparison

All 1,209 rows in all nine CABOL manifest cases were recompiled/evaluated with both prescribed binaries; all cases measured successfully. `cost.guard.compare_matrices` checked identical coverage, including source/context hashes, evaluator, parameters and generator configuration. [changed-rows.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/changed-rows.json) contains every change.

```text
NEVER LOOSER changes 112 classes Counter({('reject', 'evaluator', 'reject', 'check'): 101, ('accept', None, 'reject', 'check'): 11})
```

No reject-to-accept, no formerly accepting named accepting seed lost, and no other change class. The 11 new rejects are malformed lower interval/closure/count, signatory-list or datum scalar values in the fixture. The 101 faults converted to checks are the 23 fixture rows plus 78 family rows at root, root.0, root.2 and root.2.1. All eight family contracts use the changed generic preamble; their older declaration surfaces do not acquire the whole tagged typed law.

| Case | Rows | Fault-to-check | Accept-to-check |
|---|---:|---:|---:|
| fc00-cabol-ref | 95 | 8 | 0 |
| fc01-cabol-ref | 106 | 8 | 0 |
| fc02-cabol-ref | 106 | 8 | 0 |
| fc03-cabol-ref | 117 | 8 | 0 |
| fc04-cabol-ref | 140 | 6 | 0 |
| fc05-cabol-ref | 202 | 16 | 0 |
| fc06-cabol-ref | 223 | 16 | 0 |
| fc07-cabol-ref | 102 | 8 | 0 |
| locked-fc01-cabol | 118 | 23 | 11 |

This guard passes the requested never-looser condition on its manifest. It does not cover the new FILLER/REDEFINES programs, whose newly rejected well-formed contexts are recorded separately.

## Well-formed contexts

The author's 19 extra table cases and 20 deep bases reach the same decisions as PasCard. Empty/long transaction ids, negative reference indexes and inverted intervals are permissive Data boundary probes, not claims that the ledger produces those values.

My eight additional ledger-shaped fixture contexts use a 32-byte reference and transaction id, index0, a script-address input with matching inline datum, corresponding spending redeemer map entry, one ordinary output, nonnegative fee and matching input/output lovelace, finite validity [2000,3000), and 1/2/9/20 28-byte signatories. Both closure values on the lower finite bound were evaluated. All eight accept in both fixtures. Full structures are `ledger_positive.*` in extra-probes.json. These are value-level ledger-shape tests; no transaction submission or ledger-node validation was performed.

There are introduced well-formed-context regressions on other same-route programs: ignored typed FILLER rejects the authentic input list, and a fee REDEFINES alias rejects an integer fee by looking at the mint map. Both accept with round-1 and the PasCard acceptance counterpart. They are compiler defects, not legitimate newly rejected malformed context values under the stated law.

There is also a pre-existing well-formed difference: `unused_fields.nothing` has Nothing datum and a matching input with no output datum. CABOL current and round-1 accept; PasCard's explicit datum cast rejects/check. OPTIONAL allows CABOL's ACCEPT procedure to decide after absence; PasCard's cast requires presence. Malformed Nothing-with-extra-field and empty Just reject in current CABOL. See points for a ruling; do not change OPTIONAL behavior in this fix round solely for cross-language equality.

## Tests and pins

Existing behavior assertions were not weakened, reversed, removed or replaced with text matching. The only modified expectations in existing tests are three CPS number pins: `test_call_cps.ml:5660` PEq 4→8, 5663 PNullList 4→26, and 5682 the same null count on the bounded declaration. The increase follows four new kind/equality guards and null checks at each fixed step; the pinned numbers equal the measured counts, not higher ceilings. Shape-independence assertion remains.

Context corrections:

| Change | Why old input/source was malformed | What the test still proves |
|---|---|---|
| `test_ep_purpose.ml:161–171` local c01_accept_fixture | Kernel stand-in `sc_fixture.ml:667` is a 19-byte hash; PAYMENT-KEY-HASH means 28. Both datum and signatories are corrected together | Same signing, time, purpose, optional-datum, arity and qualified-leaf decisions; all 40 current tests pass. The author's historical eight-failure count is not eight changed assertions |
| `test_linkage_group_arity.ml:89–105` | Same 19-byte stand-in violates declared hash | Same exact-arity rejection/acceptance assertions; 2 current tests pass |
| `test_call_cps.ml:13514–13524` sp_spending_ctx | Its one-child datum formerly held an integer beneficiary; declaration requires a 28-byte hash | Same applied-parameter value decisions; spent reference is intentionally FILLER and not schema-decoded |
| `sp_fee_lock_source:13236`, `sp_two_param_source:13284`, `sp_constr_param_source:13338` | TIME-RANGE was the ninth child/index8, the signatories list. Ledger validity is index7 (`plutus_v3.ml:28–29`, fixture `sc_fixture.ml:348–351`). One FILLER moved after it, retaining 16 children | Before and after: fee 42 accepts/43 rejects (13529–13535); ordered OWNER-PKH+FEE sidecar accepts and swapped names fail BE-PARAM-NAME; CONFIG Constr0[I100] accepts/[I99] rejects (13651–13657). Procedures do not read TIME-RANGE. Only corrected unused declaration lets their unchanged assertions reach their intended policy under eager boundary checks |

The new tests compile through production parser, validation, CPS and compile_from_cps (`test_context_boundary_total.ml:28–62`) and evaluate actual Data. `verdict` at 68–74 distinguishes unit success, exact `error term`, and builtin faults. Boundary_cases contains 137 entries: 118 guard rows, 48 accepts/70 rejects, plus 19 positives/own decisions. The fixture assertion would fail on the round-1 compiler in the independently demonstrated 34 rows. The second-program malformed cases are also discriminating. The upper-bound test intentionally preserves older opacity; it is a regression-preservation check, not evidence of new strictness. Missing regressions are named in findings.

Built binaries were run from R with `-runner sequential -no-cache-filename -no-output-file`, individually bounded by Python subprocess timeout120. No build commands. Outcomes:

```text
test_context_boundary_total: exit 0, 3 tests, OK
test_linkage_group_arity: exit 0, 2 tests, OK
test_ep_purpose: exit 0, 40 tests, OK
reg_C02_cip57_pic: exit 0, 5 tests, OK
reg_M1_M2_validator: exit 0, 4 tests, OK
test_call_cps: index76 plus 266–279, exit 0
Ran: 286 tests in: 0.24 seconds.
OK: Cases: 286 Skip: 271
test_qr_route_landing: exit 0, 26 tests, OK
lsp/test_inlay_hints: exit 0, 2 tests, OK
lsp/test_semantic_tokens: exit 0, 2 tests, OK
lsp/test_pic_types: exit 0
```

The exact test_call_cps selection took `-list-test` entries containing `:76:` or index266 through279 and passed each as `-only-test <full-listed-name>`. This is the changed preamble pin plus all SCRIPT-PARAMETERS tests, not a full test_call_cps qualification.

AST/parser: `declared_type` and `occurs_dynamic` retain existing usage/occurs values and grammar alternatives (`parser.mly:1056,1122,1222–1294`). Only parser and the two test literal record constructions (`reg_C02_cip57_pic.ml:46`, `reg_M1_M2_validator.ml:30`) needed new fields. Unchanged validation, LSP and Midnight consumers read existing fields (`validation/type_checker.ml:60`, `common/type_expansion.ml:29`, `lsp/lsp_inlay.ml:35`, `midnight/midnight_ir.ml:479`). No Midnight path changed.

Qualification: existing parser source-level bookkeeping structurally hashes whole descriptions (`syntax_helper.ml:29`, `parser.mly:209,323`). Added metadata splits an old collision. [source-level-hash.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/ast-tests/source-level-hash.cabol) contains correctly nested WORKING-STORAGE groups named SAME, one DATA and one POSIX-TIME-RANGE. Old bin3 `cabol parse` exits1 PARSE-041 at 11:9; current exits0, `Successfully parsed`, contract SOURCE-LEVEL-HASH. This repairs an old false rejection. Do not restore it; qualify “purely additive/no program parses differently.” No exhaustive all-program parse equivalence is claimed.

Golden verification ran [goldens/audit.py](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/goldens/audit.py) with current and saved round-1 compilers, each source in compact and pretty modes: `compile SOURCE -I copybooks -o SCRATCH --source-map [--pretty]`. All sources equal their base blobs. All six regenerated .uplc/.pretty.uplc match current output byte-for-byte; both changed size_error maps match after normalizing only `file`. All 24 individual base/current candidate/golden comparisons and exact argument vectors are in [goldens/results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/goldens/results.json).

The stale-file claim is partly false:

| Artifact group | Matches base compiler | Matches candidate compiler |
|---|---:|---:|
| Six .uplc.golden / .pretty.uplc.golden | 0/6 | 0/6 |
| Two size_error map.goldens | 0/2 | 0/2 |
| Four test_replace/evaluate_range map.goldens | **4/4** | **0/4** |
| Four unchanged candidate maps for test_replace/evaluate_range | 0/4 | 0/4 |

The actual golden script compares `.golden` peers (`scripts/test_golden_sourcemaps.sh:46–47,81,88`), normalizing `file` at 53–54. All six complete variants already failed at base through their UPLC assertion. Nevertheless four previously correct map assertions now fail: this change introduced their staleness. Re-pin these four, and correct the report. The wrapper calls make build, so it was not run; its comparisons were reproduced directly without building. Existing stale UPLC goldens and size_error map goldens are reported as base debt, not newly introduced failures.

## Cost

Reproduced using fixed measure.py, default public compile invocations (no added optimization flag), same contexts, evaluator and protocol parameters. run_harness.py runs measure three times: all nine CABOL cases with B, all nine with C, and locked-fc01-pascard with PC. Logs and full exact fees/CPU/memory/sizes are cost-before.json, cost-after.json and cost-pascard.json under P.

| Locked accepting fixture | CPU | Memory | Witness bytes | Fee, lovelace |
|---|---:|---:|---:|---:|
| CABOL round-1 | 28,592,251 | 102,694 | 870 | 46,266.9450971 |
| CABOL candidate | 67,337,638 | 261,364 | 2,314 | 121,751.7464998 |
| PasCard reference | 55,800,042 | 222,339 | 2,033 | 106,304.1433282 |

Family accepting contexts, before→after; fees rounded here only for readability (exact decimal strings in JSON):

| Case/context | CPU | Memory | Witness | Fee |
|---|---|---|---|---|
| fc00_byte | 10,596,942→22,318,574 | 38,720→86,582 | 311→723 | 16,682→38,417 |
| fc01 vesting_claim | 21,011,628→32,733,260 | 73,736→121,598 | 641→1,053 | 33,974→55,708 |
| fc02 hello_constr | 16,341,244→28,062,876 | 56,198→104,060 | 483→895 | 25,673→47,408 |
| fc03 cabol_multisig | 88,371,695→100,093,327 | 323,401→371,263 | 665→1,077 | 54,292→76,027 |
| fc04 mint_cabol_auth | 25,605,380→35,763,291 | 88,815→130,077 | 736→1,087 | 39,355→57,912 |
| fc05 vesting_claim / vesting_at_deadline | 21,841,230→33,562,862 | 77,134→124,996 | 981→1,393 | 49,189→70,924 |
| fc06 htlc_cabol_claim | 18,582,549→30,304,181 | 63,524→111,386 | 1,042→1,454 | 50,853→72,588 |
| fc06 htlc_cabol_refund | 23,077,868→34,799,500 | 81,260→129,122 | 1,042→1,454 | 52,201→73,935 |
| fc07 gift_locked | 15,485,749→27,207,381 | 53,068→100,930 | 443→855 | 23,671→45,405 |

Seven spending-family cases have the same +11,721,632 CPU/+47,862 memory/+412 witness delta. Minting fc04 has +10,157,911/+41,262/+351: “every program +11.7M/+412” needs that qualification. Fixture total increase is +38,745,387 CPU/+158,670 memory/+1,444 witness. No phase-specific CPU allocation or claimed optimization saving was measured.

Emitted UPLC was captured with each binary's `compile --stdout --pretty "$R/test/family/locked_fc01/family_vesting_claim.cabol"`; [emitted-counts.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-id-probes/emitted-counts.json) records commands, hashes and counts:

| Builtin occurrences | Round-1 | Candidate |
|---|---:|---:|
| chooseData | 0 | 17 |
| equalsInteger | 9 | 31 |
| nullList | 12 | 45 |
| tailList | 45 | 68 |
| unConstrData | 13 | 17 |
| unListData | 1 | 2 |
| ifThenElse | 29 | 89 |
| lengthOfByteString | 0 | 2 |

The necessary new work is kind tests, short-record null tests, declared hash-length/full-list validation, and interval-lower shape validation. Counts describe emitted work, not a profile assigning all CPU to these calls.

Plain redundant work survives:

1. TxInfo count-only proof (`transform.ml:6070`) walks 16 tails, then `check_declared_children` independently restarts for positions7 and8 (`helpers.ml:309`), adding 15 tail steps just to re-project already traversed fields. TAG reference/datum likewise count first and restart for each typed child (`si_walker.ml:109–121`). The existing exact-count-with-fields helper (`helpers.ml:65–88`) already supports one count/projection walk; no new chooseList is needed.
2. New boundary decodes interval/lower/Extended/closure, then time validation decodes the same values again (`transform_validate.ml:688–709,86`). New boundary unwraps signatory Data to a list, then signature validation unwraps that same Data again (`helpers.ml:164`, `transform_validate.ml:203`). Reuse those boundary decompositions; the later predicate still needs its own semantic membership/comparison work. A validation scan and a membership query are distinct operations, so their existence alone is not a redundant-validation finding.
3. Emitted candidate `unConstrData TX_INFO_37953` occurs three times, e.g. emitted-current.uplc:640,729 and the outer preamble. This duplication also existed in round-1, as did datum re-unwrapping and the two occurrences of lessThanEqualsInteger from a duplicated endpoint continuation (`transform_validate.ml:94–98`). Their provenance is retained; do not present them as newly introduced defects. New boundary decomposition should use existing caches rather than adding another decode of values consumers already need.

The major continuation explosion described by the author is absent: interval alternatives yield a small result before one continuation/body (`helpers.ml:180–239`). I did not reproduce the author's discarded 5,023-byte version because it is not this candidate. Missing chooseList in shared CPS is INFO for a later cost loop, not a blocker for the concrete duplicate walk/unwrap corrections above. No shared-backend primitive addition is requested.

## Findings with severity and exact required changes

### R1 — P1: Correct physical-child selection before eager checks

At `transform.ml:5820–5825` and `helpers.ml:302–311`, implement the stated schema rules consistently. FILLER occupies a physical position and contributes to arity but carries no kind/length/type check, including typed FILLER in TX-INFO and inside TAG groups. REDEFINES must not create another physical TxInfo position; follow the existing TAG-group non-overlay layout (`si_walker.ml:79–82`) rather than enumerate overlays as fields. Preserve each real child's intended index and explicit FIELD-INDEX. Reject a typed child whose effective implicit position is outside0–15 at compile time with a located diagnostic, before generating any head/tail projection.

Add value-level regressions for typed FILLER in both locations, the conforming integer FEE/FEE-ALIAS case, and the seventeenth-child compile refusal. The ledger-shaped input/fee cases must reach ACCEPT, as they do in round-1. This fixes introduced well-formed-input rejection and the introduced builtin fault; no fixture exception or assertion weakening.

### R2 — P2: Guard the remaining generic preamble unwraps

Add kind tests before Minting PUnBData, Certifying/Proposing PUnIData and ANY PUnConstrData at `transform.ml:5893,5930,6005,6046`. Keep existing value requirements, roundtrips and ANY arbitrary tag/count behavior. Malformed arguments in purpose-comparison.json must become explicit-check rejects, not evaluator faults. Add tests even when the payload name is unused. These are retained faults, but this same generic preamble is expressly claimed to decode totally for every purpose; the ANY child exclusion does not exempt its outer constructor-kind proof.

### R3 — P2: Enforce exact nonnegative interval alternatives

At `helpers.ml:195,216`, accept closure exactly0/1 and nonfinite Extended exactly0/2 (Finite remains exactly1). An upper bound is still opaque. Reject negative tags explicitly, including when the declared range is unused. The current `<2`/`<3` tests admit every negative integer. Add the negative closure/point contexts from extra-probes.json as discriminating tests. This repairs CABOL's stated law; it does not ask for parity with PasCard's unknown-tag acceptance.

### R4 — P2: Remove the added duplicate boundary walks/unwraps

Combine record arity proof and typed-field projections in one walk for TX-INFO and checked TAG groups, using the existing helper or equivalent. Retain bound fields/decompositions and reuse the new interval/lower/point/closure and signatory-list decode in the corresponding statement paths; preserve fallbacks for surfaces without the declared check. Keep all eager checks and rejection kinds. Do not remove a full-list validation just because membership found a match. Re-measure the identical fixture and family cases after the change; no numerical saving is promised here. No chooseList/shared-backend change is necessary to avoid the already identified duplicate projections and unwraps.

### R5 — P2: Make the register and report describe the actual law

After fixes, explicitly name eager declared-field validation versus PasCard's consumed-field validation; OPTIONAL Nothing reaching CABOL policy versus PasCard datum-cast rejection; ANY outer-constructor requirement versus PasCard's untouched raw ScriptInfo; and the remaining per-purpose payload-law differences. Add the non-key-hash dynamic-list rule: list kind only, no element checks. Keep the truthful nested-group, no-child TAG, untagged-record, ANY-child, redeemer, untyped-field, upper-bound and later-statement exclusions. Correct the literal parse-additivity and “all goldens stale at base” claims. Qualify the generic cost increase for minting. Do not claim totality for excluded later decoders. Run the proposal DO/DON'T again after the compiler fixes and retain the known malformed positive closure-tag difference.

### R6 — P3: Re-pin the four map goldens newly made stale

Regenerate compact and pretty `.uplc.map.golden` for test_replace_directive and evaluate_range_test with this compiler, using the same path normalization/comparison as the real golden gate. These four matched the base compiler and no longer match. Re-pin their measured maps without weakening assertions. The six stale UPLC goldens and two stale size_error map goldens predate the diff; keep that provenance separate rather than calling every stale file an introduced regression or claiming every golden was already stale.

## Points for a ruling

The already documented positive unknown closure tags are malformed input, covered by ruling9's own-law allowance, and need no new ruling or compiler parity fix.

One well-formed difference exists outside the fixture and predates this change: `unused_fields.nothing` accepts in both CABOL binaries and rejects at PasCard's datum cast. Preserve CABOL OPTIONAL semantics unless the user chooses another common boundary law. The proposal should state this comparison explicitly.

The proposal presently omits the eager-vs-demand-driven comparisons and the other-purpose/ANY comparisons above. Those policy choices themselves do not independently cause REVISE: ruling9 permits coherent CABOL laws. Required revisions are truthful recording and explicit rejection rather than builtin faults, not copying PasCard acceptance on malformed input. Apart from FILLER/REDEFINES defects, I found no newly introduced well-formed fixture mismatch to seek a ruling on.

## What you did not check

No build, dune suite, lake/Blaster proof, release qualification, transaction submission, default-O3 migration, nondefault optimization-level parity, or full old-surface audit. The existing Midnight binary was attempted in the independent test subreview with a 120-second bound and timed out after partial progress: inconclusive, not a Midnight runtime pass. No Midnight source changed, and focused parser/LSP tests passed; that is narrower evidence than full Midnight compatibility.

No benchmark against a discarded continuation-explosion version, no phase instrumentation/CPU attribution, and no promised optimization gain. The source-level-hash probe used the specified pre-strictness bin3 binary; other base comparisons used the available prescribed round-1 copy. Existing stale golden failures are reported, not silently reclassified. Every final probe used freshly compiled scratch output, separate CABOL/PasCard artifact names, and pluc verdicts; setup failures during probe construction were corrected and are not counted as script rejections.
