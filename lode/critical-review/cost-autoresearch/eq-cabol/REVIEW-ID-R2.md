verdict: REVISE
# CABOL identical-matrix lane: narrow second round

reviewer: gpt-6.1-sol (codex CLI; second round, narrow); author: Claude Sonnet 5.5

## Scope

Reviewed exactly `git diff 0fa64593c..HEAD` on `family/eq-cabol`, HEAD `e9a00a980060a02d0e35cbcd45634e94cc4e06e5`: compiler commit `0847621db`, tests `fe6a0627e`, four map goldens `e9a00a980`. The diff contains 11 files in the CABOL CPS path, its tests, and those goldens. Read the first-round dossier and the supplied revised register proposal. This is a bounded independent HARDEN review. R1–R4 and R6 are closed. R5 needs the text corrections specified below; no compiler change is requested.

No build, dune, lake, commit, push, or tracked source/fixture edit occurred. This dossier is the only repository change. Probe programs, outputs and instrumentation live in the authorized scratch directory.

Path abbreviations:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-eq-cabol
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/cabol-id2-probes"
C="$R/_build/install/default/bin"
ID1="$T/eq/cabol/id2/bin-id1"
R1="$T/eq/cabol/id/bin-r1"
PC="$T/bin3"
FIX="$T/pluc-probe/pluc-head/bin/pluc"
```

`ID1` is the reviewed strict compiler, not the earlier lane compiler `R1`. CABOL SHA256: final `ad5a272623c4e3def73eb29653ce756e2096d8e37ef25ed0455f1cba8e06ffaf`; ID1 `7080dd1dcc8f1b130043e82ecbf0592bb873d5f390a766049a3e2459c977d831`; R1 `6f19df1c0aba3e5ebe109b050a3e01a029a368a4bfa3cc0188b4e55012f7eedd`. PasCard SHA256 `81192f3ac0da5f070adc98b5005241ae799bf4c4b7ad24897c12169d1810b867`.

Both evaluators report `pluc version 0.2.0`; that string does not distinguish them. Pinned PATH binary: `/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc`, SHA256 `3e9abb12f8c881f26a7b81e861958710078a6a01118fc8c18dbbc7b7a04d968f`. FIX resolves to `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, SHA256 `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`.

Independent drivers, with compiler/evaluator argument vectors and results retained under P:

```sh
timeout 1200 python3 -u "$P/run_harness.py"
timeout 1200 python3 -u "$P/probe.py"
timeout 1200 python3 -u "$P/compile_all.py"
timeout 600 python3 -u "$P/goldens_counts.py"
timeout 300 python3 -u "$P/register_compare.py"
timeout 600 python3 scripts/test/family/route_sweep.py --langs cabol --out "$P/sweep-id2.jsonl"
timeout 120 _build/default/test/test_context_boundary_total.exe -runner sequential \
  -no-cache-filename -output-file "$P/ounit-boundary.log"
```

All drivers completed with exit 0. The compile driver records one source timing out with both compilers, qualified below. Setup errors while constructing the probes were corrected; they are not counted as runtime rejections. `probe-results.json` holds 430 evaluations/comparisons with exact Data arguments and evaluator identities; `probe-compiles.json` holds compiler commands and diagnostics.

## R1: physical children — closed

`txinfo_children` enumerates physical children before filtering for typed checks. It skips condition names and REDEFINES overlays, advances over FILLER, and preserves FIELD-INDEX independently of the physical counter. `validate_exact_typed` excludes FILLER from type checking in both TxInfo and checked TAG groups. `check_txinfo_positions` refuses an implicit typed position outside 0–15 before projections are generated.

Replayed the first-round sources and exact arguments with R1, ID1 and final. These value checks use FIX, including the ledger-shaped input containing an inline-datum constructor of tag 2.

| Replay | ID1 | Final | Earlier R1 |
|---|---|---|---|
| filler_ledger_inputs, actual ledger input list under typed FILLER | reject/check | accept | accept |
| typed_filler.datum_filler_wrong, integer under hash FILLER | reject/check | accept | accept |
| typed_filler.tx_filler_wrong, bytes under integer FILLER | reject/check | accept | accept |
| typed_filler.ok | accept | accept | accept |
| tx_redefines_overlay, integer FEE and FEE-ALIAS | reject/check | accept | accept |
| seventeenth_tx_child | reject/evaluator | compile refusal | accept |

Five new layout designs tested mixed FILLER/REDEFINES, a typed base with a differently typed overlay, an explicit index below an earlier implicit child, two typed children sharing explicit index 3, and the 15/16 position boundary. The last design was compiled before and after appending the extra child. Conforming declared values accept. A wrong real FEE rejects/check; changing an unchecked overlay's prospective physical slot does not cause a check. A typed position 15 accepts its integer and rejects bytes. Position 16 fails compilation, exit 1, with a located diagnostic:

```text
layout_edge16.cabol:29:16: TX-INFO child EXTRA is declared at implicit position 16, but a TxInfo has 16 fields (0 to 15). Remove the extra item, or name its field with FIELD-INDEX.
```

The original seventeenth-child source gets the same diagnostic at its own source location, `30:16`. These layout tests establish declaration/index behavior; permissive Data substitutions are not claims of ledger admissibility. The existing suite also confirms that an extra FILLER carries no typed-position refusal.

## R2: preamble kind tests and purposes — closed

The Minting bytes unwrap, Certifying and Proposing integer unwraps, and ANY constructor unwrap now follow `require_kind`. The first-round wrong-payload probes become reject/check under FIX, from ID1's reject/evaluator. The guards use Data-kind dispatch, not constructor-tag exceptions or allowances for the defective pinned evaluator.

Minimal unconditional-accept programs were freshly compiled for all six purposes. Contexts use `cost.contexts.purpose_context`, including the credential, certificate, voter and proposal payloads. Inner opaque payloads are not claimed to be recursively validated.

| Purpose | ScriptInfo outer shape | Final with FIX | Final with pinned PATH pluc |
|---|---|---|---|
| SPENDING | tag 1, 2 fields | accept | accept |
| MINTING | tag 0, 1 field; bytes symbol | accept | accept |
| CERTIFYING | tag 3, 2 fields; integer index | accept | accept |
| REWARDING | tag 2, 1 field | accept | reject/check |
| VOTING | tag 4, 1 field | accept | accept |
| PROPOSING | tag 5, 2 fields; integer index | accept | accept |

The pinned REWARDING result is the stated chooseData defect, not CABOL's law. ID1 also accepts all six with FIX. ANY accepted tags 0, 2, 7, 9, 126, 127 and 1000 with 0, 1 and 4 arbitrary fields using FIX; an integer ScriptInfo rejects/check. The arbitrary tag/count contract is preserved. Negative-tag ANY probes also accept with the tag-safe pinned setup described under R3.

The new tests use `Cabol_backend.Eval_reference`, not pluc. Its `ChooseData` reducer matches `Uplc_ast.Constr _` without inspecting the tag (`src/backend/eval_reference.ml:843`); `UnConstrData` accepts any `Constr (tag, fields)` (`:610`). It therefore classifies tags 2 and 7–126 correctly. The already-built boundary test executable passed all 9 tests, including ANY tag 9 and negative interval tags. This is actual production parser/validation/CPS/backend compilation followed by reference evaluation, not a source-text assertion. It does not establish external evaluator cost accuracy.

## R3: exact interval alternatives — closed

Closure accepts exactly zero-field tags 0 and 1. The non-finite point alternatives are exactly zero-field tags 0 and 2; Finite is exactly tag 1 with one integer. `tag_in` uses equality against the alternatives, replacing the negative-admitting inequalities.

Sixty fresh fixture/unused-range comparisons cover tags -2, -1, 0, 1, 2 and larger unknown tags, zero/one fields, and finite versus infinite points. Every negative closure or point ends in reject/check in the final compiler, including an unused declared range. The unused range accepts NegInf, Finite integer, PosInf and either valid closure. A field on an infinite point, absent finite time, wrong time kind, extra closure field, and unknown tags reject/check. Upper-bound replacements remain opaque; the fixture and the upper-bound reference test preserve that behavior.

Evaluator limitation: FIX rejects negative constructor tags in its argument parser, exit 2, with `Parse error: Constr tag must be non-negative` before executing the script. That is not a CABOL check rejection. See `fixed-negative-parser.json`. For negative-tag runtime probes, I replaced the opaque upper bound with `I 0` and used pinned PATH pluc; those exact arguments contain only constructor tags 0, 1 and the negative tag, never tag 2 or 7+. The OCaml reference suite independently confirms the negative-tag checks with its Data constructors. All positive tag-2/high-tag shape checks use FIX. No kind test was weakened to accommodate either evaluator.

## R4: walks, reuse, cost and soundness — closed

`validate_exact_typed` combines the exact-count proof and selected projections into one walk for TxInfo and checked TAG groups. Checked fields bind the existing field-cache variable where applicable; `wrap_txinfo_field_caches` skips those projections. Signature reuse requires a non-FILLER typed dynamic key-hash list at physical/effective field 8. Interval reuse requires a non-dynamic typed POSIX-TIME-RANGE at field 7. Other fields use fresh decomposition variables. Thus another declared range/list cannot replace the ledger field's cached value. Untyped declarations and declarations elsewhere keep the old decoder.

Six adversarial programs compare ID1 and final on 67 contexts. The contexts include ordinary fixture shapes, declared-shape substitutions at alternate fields, different values in the two candidate fields, wrong kinds, absent signer, below-deadline time, infinite lower bound, negative tags and malformed opaque upper bounds. FIX evaluates non-negative contexts; negative-tag rows use the tag-safe pinned setup above.

| Program | Discriminating behavior | Equal verdict/kind rows |
|---|---|---:|
| sound_elsewhere | Range at 6/list at 5; valid alternate values do not supply the policy's fields 7/8 | 12/12 |
| sound_two_ranges | Field 7 range followed by a different field 6 range; changing field 6's time cannot change the policy's comparison | 11/12 |
| sound_two_lists | Field 8 list followed by field 5 list; a signer in field 5 cannot satisfy missing membership in field 8 | 11/12 |
| sound_untyped_range | Named range and signatories with plain USAGE DATA; retains legacy decoding and its faults | 10/10 |
| sound_other_forms | AFTER plus BEFORE; finite upper positive control accepts; upper decoding and infinite-lower faults retain their old behavior | 9/11 |
| sound_purpose_untyped_tx | SPENDING without typed TxInfo children; finite lower comparison still uses legacy decoding | 10/10 |

The four differences are exactly R3: negative closure changes accept→reject/check in the two-range and two-list programs; negative closure/point changes reject/evaluator→reject/check in the other-forms program. All 63 other rows agree. No statement reused a different value from the value its original decoder would read. Nine unchanged evaluator-fault rows belong to retained, excluded legacy decoders; they are not claimed as total-decode passes.

The prescribed accepting-fixture measurements were reproduced with unchanged public default-optimization compile commands and pinned parameters:

| Compiler, pinned evaluator | CPU | Memory | Witness bytes | Exact fee, lovelace |
|---|---:|---:|---:|---:|
| ID1 reviewed state | 67,337,638 | 261,364 | 2,314 | 121,751.7464998 |
| Final CABOL | 58,459,223 | 230,102 | 2,111 | 110,375.7953783 |
| PasCard | 55,800,042 | 222,339 | 2,033 | 106,304.1433282 |

Rounded final CABOL fee: 110,376. The seven spending family cases retain identical CPU, memory, witness size and fee against ID1, including both fc05 and fc06 accepting paths. Minting fc04 changes by +782,757 CPU, +3,534 memory and +38 witness bytes from its new kind guard: 35,763,291→36,546,048 CPU, 1,087→1,125 bytes. The register's combined minting delta from pre-strictness R1 is correctly +10,940,668 CPU/+389 bytes.

Fresh FIX fixture measurements give the same CABOL and ID1 figures. PasCard with FIX is 55,799,447 CPU, 222,339 memory, 2,033 bytes, fee 106,304.1004287; the requested PasCard figure above is specifically the pinned result. This small evaluator-dependent measurement difference is recorded, not attributed to a compiler change.

Executed builtin counts were measured by wrapping the freshly emitted `unConstrData` and forced `tailList` functions with trace-return wrappers in scratch UPLC, then evaluating the accepting fixture with FIX and `--trace`. Every instrumented program returned unit, exit 0. Costs above use uninstrumented artifacts. `counts.json`, `instrumented-*.uplc` and `trace-*.log` retain the method and results.

| Builtin | Earlier R1 emitted/executed | ID1 emitted/executed | Final emitted/executed |
|---|---:|---:|---:|
| unConstrData | 13/13 | 17/17 | 11/11 |
| tailList | 45/44 | 68/67 | 35/34 |
| unListData, emitted | 1 | 2 | 1 |

Final TxInfo is unwrapped once; its interval/lower/point/closure are each unwrapped once. The new duplicate boundary walks and statement unwraps identified by R4 are removed. Plain duplicate work remains: the datum is unwrapped for the boundary check and again for policy field reads, and some legacy ScriptInfo binding/projection work remains. That work existed in earlier R1 and ID1, as recorded in the first dossier. Reusing checked datum scalar projections in field resolution is INFO for the cost loop, not another required R4 fix. Full-list validation and membership are separate operations; neither can be deleted merely because membership found a match. These counts do not allocate execution CPU among phases or promise another saving.

## Results preserved under both evaluators

Rebuilt the fixture matrices from fresh compiled artifacts, with identical row names and context hashes between CABOL and PasCard:

| Evaluator | CABOL accept/check-reject | PasCard accept/check-reject | Differing rows |
|---|---|---|---:|
| Pinned PATH pluc | 48/70 | 48/70 | 0/118 |
| FIX, passed through --pluc | 48/70 | 49/69 | 1/118 |

The sole FIX difference is `mutate.vesting_claim.root.0.7.0.1:wrong_tag`: CABOL reject/check; PasCard accept. It replaces closure with `Constr 2 []`. This is the specified open ruling point, not a compiler finding and not a request to change CABOL's exact Bool law.

For example, the explicit fixed matrix command was:

```sh
python3 "$H/guard.py" matrix --bindir "$C" --case locked-fc01-cabol \
  --pluc "$FIX" --out "$P/matrix-fixed-cabol.json"
```

The PasCard counterpart uses `--bindir "$PC" --case locked-fc01-pascard`. Full nine-case fixed matrices were also generated with repeated `--case` for fc00 through fc07 and locked-fc01-cabol. R1→final is never looser under **both** evaluators: 113 changed rows among 1,209 across nine cases, exactly 11 accept→reject/check on malformed fixture values and 102 reject/evaluator→reject/check; none ends in accept. Evidence: `changed-rows.json` and `changed-rows-fixed.json`. This is the earlier lane R1 comparison, not ID1→final, which intentionally repairs R1's FILLER/overlay false rejections.

All 688 `.cabol` sources under examples/ and test/ were attempted with ID1 and final using `compile -I <source-parent> -o <scratch-output> <source>` and a 240-second subprocess bound. The 687 completed sources have equal compiler exit codes: 641 pairs of exit 0, 20 of exit 1, 8 of exit 2 and 18 of exit 4. Both runs of `examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.cabol` timed out. Its compiler exit code is unverified; a matching timeout is not a successful compile or proof of equal eventual exits. This unchanged limit is INFO, not a new regression or an instruction to repair unrelated CU-229. See `compile-all.json`.

Route sweep exit 0: `sweep: 155 rows  HOLD 155  IMPROVE 0  REGRESS 0`. The existing installed compiler was used; no fallback build ran.

## R6: four map goldens and provenance — closed

Fresh compact and pretty source maps for test_replace_directive and evaluate_range_test equal all four checked-in `.uplc.map.golden` files after exactly the gate's normalization:

```sh
sed -E 's/^  "file": ".*",$/  "file": "<generated-output>",/'
```

Only that generated-output member is normalized. Source paths, spans, offsets and other members remain compared. Compilation used `-I copybooks --source-map`, plus `--pretty` for the pretty variants, from the repository root into scratch. The golden wrapper itself was not run because it invokes a build.

Reproduced provenance against the supplied bin3 base compiler and immutable `4d7c33441` golden blobs: the four original test_replace_directive/evaluate_range_test maps matched base; the six compact/pretty UPLC goldens for these two sources and size_error_test already failed at base; both size_error_test map goldens also failed at base. Those eight old failures remain outside this four-map correction. The revised proposal states this distinction truthfully. See `goldens.json`.

## R5: register text

The proposal now names eager declared-field checks versus PasCard's demand-driven checks, OPTIONAL Nothing reaching CABOL policy, ANY's outer-constructor requirement, Certifying/Proposing index differences, the other dynamic-list rule, and the genuine exclusions. Source inspection and fresh values support those compiler laws when read within the listed boundary scope.

DO/DON'T were rerun through the fixture value probes, typed-FILLER/overlay replays, unused-field/OPTIONAL programs, exact tag probes, alternate-layout programs and the reference suite. Open/closed finite lower bounds, multiple signers, empty/long reference id, signed/large index and negative deadline behave as stated. Wrong kinds, short/long checked records, wrong key-hash lengths and bad elements after a match reject/check. Typed FILLER and plain unread DATA stay opaque; a non-key-hash typed dynamic list accepts bytes elements under INTEGER; malformed upper/redeemer values do not gain new validation; Nothing reaches an unconditional CABOL ACCEPT but PasCard's datum cast rejects/check. The nested-group and no-child-TAG exclusions remain supported by the unchanged walker scope; they were not expanded into a fresh language audit.

Fresh comparisons with FIX also reproduce the named eager/demand differences for unused datum hash/time and signatories. Correct Minting bytes accept in both languages; integer Minting payload rejects/check in both. Byte Certifying/Proposing indices reject/check in CABOL and accept in the PasCard cast probes. Integer ANY ScriptInfo rejects/check in CABOL and accepts in the PasCard no-cast program. These outcomes are in `register-compare.json` and `probe-results.json`.

The closure sentence at proposal line 21 is no longer truthful as an unqualified PasCard law: with FIX, all tested zero-field closure tags 2–13, 100, 126, 127 and 1000 accept in PasCard and reject/check in CABOL. `src/pascard/ep_decode.ml:459` checks constructor kind and zero fields, then treats any tag other than Closed as open. The pinned rejects listed in the proposal arise from the already identified chooseData/unConstrData evaluator defects. “Cause not found” is obsolete. This is a register finding, not a finding against CABOL's allowed own law.

Read the last applied CBL-48 entry using the specified integration-branch `git show`. Its exact declared TAG-record count, FILLER counting, and condition-name/REDEFINES exclusions remain intact. CBL-49 fills CBL-48's previously stated kind/length gap; it does not change that entry's arity contract or justify rewriting historical review evidence. Its exclusions must remain explicit.

## Findings: R5 remains

Required changes are confined to the register proposal:

1. Qualify line 1's 118-row identity as the **pinned-evaluator** result. Record the sole FIX matrix difference by exact row name and outcomes, as the existing open closure-tag ruling point.
2. Replace line 21's unqualified rejection list and “cause not found” with the actual distinction: CABOL closure tags are exactly 0/1; PasCard interprets a zero-field closure constructor other than Closed as open; the tested tags 2–13, 100, 126, 127 and 1000 accept with FIX. Preserve the old rejection list only as a named pinned-evaluator observation, with the known evaluator cause. Retain CABOL's negative-tag rejection law; FIX's negative-tag argument parse refusal must not be called a script check rejection.
3. Make the remaining universal/ambiguous phrases state their tested scope: line 11 should say “any other **typed** OCCURS DYNAMIC item in the covered boundary”; line 20 should say PasCard rejects an **integer in place of the Minting bytes symbol**, while valid bytes accept in both; line 25 should introduce the deltas as measurements of the **context-declaring family programs**, not “every program.” No-context programs skip this preamble (`generate_v3_preamble`), and plain USAGE DATA does not receive a declared-type check (`check_declared`, None branch). Keep the exclusions and the already correct numbers.

No further executable findings. No requested parity change for unknown closure tags. R1, R2, R3, R4 and R6 do not need another implementation round. The remaining datum/binding duplication belongs to the cost loop as INFO, and the shared CU-229 timeout remains an explicit evidence limit.

## What I did not check

No builds, full dune gate, lake/Blaster proofs, release qualification, other-language regression suite, non-default optimization levels, ledger-node submission, cryptographic implementation audit, or broad old-surface audit. CU-229's eventual default compile exit is unverified. Later excluded decoders were checked only enough to distinguish preserved behavior from the changed boundary/reuse paths; their retained faults are not qualified as total. I did not promise CPU savings from the remaining duplicate datum decode or assign measured CPU to individual builtin counts. Accepted first-round points were not reopened.
