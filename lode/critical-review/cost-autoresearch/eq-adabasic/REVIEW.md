verdict: REVISE
# AdaBasic spent output reference: independent strictness review
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: Claude Sonnet 5.5

## scope

The implemented check is correct on the canonical SPENDING CONTEXT routes, and the fixture, matrices, costs and re-pins reproduce. REVISE because two other public surfaces declare/decode a spending context but bypass the rule: WITH CTX.SCRIPT AS SPENDING, and the earlier PURPOSE SPENDING / CONTEXT AS SCRIPTCONTEXT record surface. Reading REF.ID on the narrowing surface does not repair the omission. Required changes appear under findings.

Reviewed branch family/eq-adabasic, HEAD 05f86ad83, against 2f17eba11. Commands: git log --oneline 2f17eba11..HEAD and git diff 2f17eba11..HEAD. Exact log:

```text
05f86ad83 adabasic tests: re-pin size and cost ceilings for the spent-reference check
2f769b266 adabasic tests: malformed spent output references reject by explicit check
483faef4e adabasic: the spending boundary validates the spent output reference
```

The complete reviewed diff is saved in the scratch evidence directory as reviewed.diff. Eighteen files changed, all under src/adabasic or test/adabasic; 465 insertions and 51 deletions. No PasCard, other language, backend, lode, example or corpus source changed in these commits. git diff --check 2f17eba11..HEAD exited 0 with empty stdout/stderr. The worktree was clean at entry. No build, dune, lake, commit, push, or source edit was performed. This dossier is the only worktree file written by the reviewer.

The work order was read at the supplied adabasic-prompt.txt path. Requirement 1 says the boundary must validate the spent reference “for every AdaBasic program with a spending context.” PLAN.md:200 records the all-five-languages, all-13-shapes ruling. This review is a bounded assurance task.

Evidence locations and command abbreviations used below:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-eq-adabasic
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-probes
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
BASE=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin3
AFTER="$R/_build/install/default/bin"
```

All compiler calls and evaluator calls were bounded by subprocess timeouts (30–900 seconds). The prebuilt installed AdaBasic resolves to _build/default/src/adabasic/adabasic_main.exe. SHA256:

```text
base AdaBasic: c8d91640cd5af52cf95dd6cde8212e69e675661cac401f12afd3b730a7fb95d3
HEAD AdaBasic: 8c1952ff048a837e0af4a1fa04ad3accb2771eb59c7ce358834d0a7ad4f97d7d
base PasCard:  81192f3ac0da5f070adc98b5005241ae799bf4c4b7ad24897c12169d1810b867
```

Evaluator: pluc version 0.2.0. Pinned protocol-parameter SHA256: 66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7. Every snapshot AdaBasic manifest source was SHA256-compared with this worktree before compiling: all 14 matched.

Locked fixture SHA256, computed from git show 2f17eba11:<path> and the current file; all five match:

| Fixture suffix | SHA256 at base and HEAD |
|---|---|
| .abas | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| .cabol | `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5` |
| .clog | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |
| .karda | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| .pascard | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |

The route sweep command was exactly:

```sh
python3 scripts/test/family/route_sweep.py --langs adabasic --out "$P/sweep.jsonl"
```

It exited 0. Exact final output:

```text
sweep: 155 rows  HOLD 155  IMPROVE 0  REGRESS 0
  adabasic  HOLD 155  IMPROVE   0  REGRESS   0
```

This is parse-route continuity, not a runtime strictness test.

## the rule

### What PasCard checks

src/pascard/lib/PlutusV3.pasunit:4 declares TxOutRef = record constr 0 with id: Bytes and idx: Integer. Line 49 makes it the first SpendingScript payload field. ep_check.ml:535 resolves the purpose cast against the actual context parameter; ep_schema.ml:476 derives the non-datum payload checks from the declared unit record. ep_lower.ml:311 applies D.expect_record even though the vesting policy does not read outRef. The record check in ep_decode.ml:305 uses expect_constr_exact (line 237): discriminate Data kind before unConstrData, compare tag, prove exact field count before projections, then check each scalar kind. Bytes uses expect_bytes (line 254), Integer uses expect_int (line 258). The separate Bytes28 rule at line 262 is not the type of TxOutRef.id.

Therefore the reference rule is exactly Constr 0 [Bytes; Integer]. There is no byte-length constraint, no nonnegative-index constraint and no integer magnitude constraint. Malformed references reach the explicit reject term. All 19 reviewer reference probes on the actual PasCard fixture agreed with this reading: 14 malformed values reject/check and five boundary/control values accept (pascard-reference-probes.json).

### What AdaBasic checks

src/adabasic/basic_spent_ref.ml:55 implements with_reference; lines 91–111 check Data kind Constr, tag 0, exactly two fields, Bytes at position 0 and Integer at position 1. Each failed condition selects Builder.error / TError with reject_message at line 26. It proves nonempty lists before head/tail operations. It imposes neither byte length nor index range. This is the same reference shape as PasCard, no more and no less, where invoked.

The check is general code, not a test-name/source-text or fixture-constant match. with_reference uses an existing ScriptInfo field list; guard (line 130) walks the context afresh and calls it. The helper's precondition is a Spending ScriptInfo with a reference field. guard itself is not a total malformed-ScriptContext decoder: outer-context / ScriptInfo unConstrData and head/tail operations at lines 145–150 can still fault on malformed envelopes. Those envelope faults are outside this reference change and are reported below, not treated as the new reference check.

src/adabasic/lib/PlutusV3.abas:3 describes primitive-name/type declarations with authoritative OCaml checkers. It has no source-language executable TxOutRef decoder into which this condition could simply be inserted. Implementing the check in OCaml fits the current library design.

### Routes covered

| AdaBasic boundary / route | Rule at HEAD | Evidence |
|---|---|---|
| Canonical general SPENDING CONTEXT, including bound context reads | Yes, with_reference after purpose tag and exact ScriptInfo arity | basic_ctx_decode.ml:126,173; basic_general_cps.ml:349; named-time-context probe |
| Canonical basic_context_residual, including CONTEXT PARAMETER / sidecar and datum-WITH composition | Yes, guard around the fragment body | basic_context_residual.ml:616,642; CLI dispatch adabasic_canonical_cli.ml:1666; curried parameter probes |
| Canonical basic_core_residual fragment bodies, including unused declared CONTEXT and constant ACCEPT | Yes when purpose is Spending and context is present | basic_core_residual.ml:80; constant-context probe |
| Boolean/signer specialization in basic_core_residual | Yes inside the existing Spending gate | basic_core_residual.ml:695,699 |
| basic_value_residual, basic_datum_residual, basic_validity_end_residual | Yes, gated guard | respective files:1552,775,736 |
| FC01, FC03, FC05 Claim/Cancel, FC06 Claim/Refund factory residuals | Yes, guard around each body | basic_fc01_residual.ml:400; basic_fc03_residual.ml:337; basic_fc05_residual.ml:403,439; basic_fc06_residual.ml:267,303 |
| Public PLUTUS V3 / WITH CTX.SCRIPT AS SPENDING narrowing | **No**; neither unread reference nor REF.ID binding establishes the complete shape | adabasic_canonical_cli.ml:1933; residual_sc_surface.ml:51; residual_sc_narrowing.ml:1232; narrow-unread, narrow-ref-id probes |
| Public earlier PLUTUS V3 / PURPOSE SPENDING / CONTEXT AS SCRIPTCONTEXT record surface | **No** | residual_sc_surface.ml:55,64; residual_sc_record.ml:989; old-record probe |
| Earlier residual_sc_legs datum/leg API and Basic_ir.compile_program / legacy Surface API | No added rule; code inspection only | residual_sc_legs.ml:1216; basic_ir.ml:1173,1388; surface.ml:2514 |
| No-CONTEXT structural validator | No uniform reference rule; simple purpose-gated ACCEPT does not check it | adabasic_canonical_cli.ml:1149; no-context probe; FC00 matrix |
| Pure R1, ANY CONTEXT R2, or another named purpose | No spending reference rule; the named non-spending purposes have different payloads | basic_pure_cps.ml:638; basic_ctx_decode.ml:153,126; ANY probe |

The literal claim “validators with no CONTEXT clause decode nothing” is too broad: the structural ACCEPT route calls with_decoded_context at adabasic_canonical_cli.ml:1162, and factory / signer predicates also decode context portions. What is true is that the no-CONTEXT forms do not uniformly validate this reference. The explicit work-order boundary is the declared spending-context boundary; this review does not require converting R1/ANY into typed Spending programs or reviving the retired PROGRAM CLI. The PROGRAM CLI probe exited 1 with ABAS-CLI-LEGACY-RETIRE. The legacy library API remains reachable in code and is listed separately.

The two public declared spending-context surfaces omitted above violate the general-boundary requirement. They cannot be dismissed as an untyped/unused value exception: WITH CTX.SCRIPT AS SPENDING is the purpose narrowing, and the record surface explicitly declares PURPOSE SPENDING.

## matrix comparison

Ran python3 "$P/review_driver.py". It invokes the snapshot guard with --bindir "$BASE" and then --bindir "$AFTER", selecting every AdaBasic manifest case with repeated --case, outputs matrix-before.json and matrix-after.json, and invokes:

```sh
python3 "$H/guard.py" compare "$P/matrix-before.json" "$P/matrix-after.json" --out "$P/compare.json"
```

Both matrix commands exited 0; compare exited 1 for the expected strictness changes. The driver, exact argv, logs and JSON are retained under P. The same driver independently ran the locked PasCard matrix with --case locked-fc01-pascard and --bindir "$BASE" (exit 0).

Coverage: 14 AdaBasic cases, 11 measured and 3 explicitly excluded factory cases (fc05-adabasic-cancel, fc05-adabasic-claim, fc06-adabasic-refund). Exclusion means no runtime evidence for those manifest cells, not success. There are 1,613 measured rows at mutation depth 8 on each side. Before: 1,028 accept, 305 reject/check, 280 reject/evaluator. After: 959 accept, 374 reject/check, 280 reject/evaluator.

Changes by class: **69 accept → reject/check; 0 evaluator → check; 0 reject → accept; 0 check → evaluator; 0 other changes.** Every changed context was reconstructed from the snapshot generator and its actual ScriptInfo reference structurally examined: 12 non-Constr, 12 wrong-tag, 23 wrong-count, 11 id-not-Bytes and 11 index-not-Integer. No changed row has a well-formed checked value; no purpose/control or named rejecting row changed. All 15 accept.* rows still accept. A malformed reference can remain accepted in a no-CONTEXT case; the matrix is not a census of all language surfaces.

The full changed list is changed-rows.tsv under P, with case, context and exact before/after kind. All 69 entries match the author's changed-rows.tsv exactly, including kinds. All 1,613 context digests and verdict/kind pairs in each independently produced matrix also match the author's matrix-before.json and matrix-v5.json.

Changes by case:

| Case | accept → reject/check |
|---|---:|
| fc01-adabasic-claim | 12 |
| fc01-adabasic-port | 12 |
| fc03-adabasic-port | 6 |
| fc05-adabasic-port | 12 |
| fc06-adabasic-port | 12 |
| fc07-adabasic-port | 6 |
| locked-fc01-adabasic | 9 |

There are six reference mutations per affected accepting seed: root.2.0:wrong_kind, wrong_tag, missing_field, extra_field, and root.2.0.0:wrong_kind / root.2.0.1:wrong_kind. Eleven seeds give 66 rows, plus the fixture's three named reference shapes = 69. compare.json contains every exact row.

## the 13 shapes

All 13 reject at HEAD. Rejection kind is not uniform: nine check and four evaluator. The newly checked three reference shapes all reject/check. The unrelated datum/Maybe faults are unchanged.

| Shape | Base | HEAD |
|---|---|---|
| datum_extra_field | reject/check | reject/check |
| datum_integer | reject/evaluator | reject/evaluator |
| datum_missing_field | reject/evaluator | reject/evaluator |
| datum_tag_1 | reject/check | reject/check |
| maybe_integer | reject/evaluator | reject/evaluator |
| maybe_just_empty | reject/evaluator | reject/evaluator |
| maybe_just_extra | reject/check | reject/check |
| maybe_nothing | reject/check | reject/check |
| maybe_nothing_extra | reject/check | reject/check |
| maybe_tag_2 | reject/check | reject/check |
| reference_extra_field | accept/— | reject/check |
| reference_integer | accept/— | reject/check |
| reference_tag_1 | accept/— | reject/check |

Exact guard output for the fixture:

```text
base: locked-fc01-adabasic: 118 rows {'accept': 58, 'reject': 60}
HEAD: locked-fc01-adabasic: 118 rows {'accept': 49, 'reject': 69}
```

## remaining differences to PasCard

Compared all 118 same-name, same-context-digest fixture rows. There are **1 verdict difference and 27 rejection-kind differences**, no non-unit or experiment-error rows. These are outside this reference check, do not justify REVISE, and remain for the later ruling.

Verdict difference: mutate.vesting_claim.root.0.7.0.1:extra_field — AdaBasic accept, PasCard reject/check (extra field on the lower bound's closure constructor).

For the following 27 rows, both reject; AdaBasic uses evaluator fault, PasCard explicit check:

```text
malformed.datum_integer
malformed.datum_missing_field
malformed.maybe_integer
malformed.maybe_just_empty
mutate.vesting_claim.root.0.7.0.0.0:wrong_kind
mutate.vesting_claim.root.0.7.0.0:missing_field
mutate.vesting_claim.root.0.7.0.0:wrong_kind
mutate.vesting_claim.root.0.7.0.1:wrong_kind
mutate.vesting_claim.root.0.7.0:missing_field
mutate.vesting_claim.root.0.7.0:wrong_kind
mutate.vesting_claim.root.0.7:missing_field
mutate.vesting_claim.root.0.7:wrong_kind
mutate.vesting_claim.root.0.8:extra_field
mutate.vesting_claim.root.0.8:wrong_kind
mutate.vesting_claim.root.0.8[0]:wrong_kind
mutate.vesting_claim.root.0:missing_field
mutate.vesting_claim.root.0:wrong_kind
mutate.vesting_claim.root.2.1.0.0:wrong_kind
mutate.vesting_claim.root.2.1.0.1:wrong_kind
mutate.vesting_claim.root.2.1.0:missing_field
mutate.vesting_claim.root.2.1.0:wrong_kind
mutate.vesting_claim.root.2.1:missing_field
mutate.vesting_claim.root.2.1:wrong_kind
mutate.vesting_claim.root.2:missing_field
mutate.vesting_claim.root.2:wrong_kind
mutate.vesting_claim.root:missing_field
mutate.vesting_claim.root:wrong_kind
```

Full independently generated comparison: pascard-differences.json under P. The named 13 contain four of these kind differences: datum_integer, datum_missing_field, maybe_integer and maybe_just_empty. There is no remaining reference-rule difference on the covered fixture.

## adversarial probes

Ran python3 "$P/run_probes_v2.py"; exit 0. It compiles each independent program once through the real installed CLI, then passes actual Data arguments to pluc --costs-stdout. Sources, UPLC, compile logs, each .arg, and probes-v2.json are saved under P. An initial probe revision used an invalid untyped time comparison and invalid purpose-line spelling; those compile failures were corrected before counting results. They are not runtime evidence.

Three non-fixture canonical programs exercise the rule: constant-context.abas (SPENDING CONTEXT but does not read it), time-context.abas (reads only ValidityStart), named-time-context.abas (context named sr0, binds the validity start to a typed local before comparing). Each accepts the five valid/reference-boundary inputs and rejects all 14 malformed inputs by explicit check. PasCard's actual fixture has the same results on all 19 inputs.

The malformed set includes an empty constructor; a List in place of the reference; a Map in place of it; nested Constr/List/Map structures in the id and index positions; Lists in each field position; Constr 0 with right count but Integer instead of Bytes or Bytes instead of Integer, including both wrong; tag 2^63-1; and the three named reference failures. Boundary controls include empty Bytes with 0, empty Bytes with -1, and indices +2^128 and -2^128. None adds length, sign or magnitude restrictions.

Route bypass programs: narrow-unread.abas, narrow-ref-id.abas and old-record.abas. The unread narrowing and record programs accept all 19 reference inputs. The REF.ID program accepts wrong tag, surplus field, huge tag and all three wrong-index variants; eight non-decodable reference/id shapes fault in builtins. Its two empty-ID controls reject/check because the id is not in the signatory set, which is its explicit policy, not a length check.

Additional parameter probes use parameters sr0, sr1, sr2 and Other with a datum-WITH boundary. All compile on base and HEAD both with and without sidecar. Authentic evaluation of the curried artifacts with --arg '(con data (I 0))' followed by the context accepts valid and empty-bytes/negative inputs and rejects both deeply wrong field positions explicitly at HEAD (base accepts). These results are in curried-parameter-probes.json. No generated-name bypass was found.

Minimal reproducer for the main finding, narrow-unread.abas:

```text
PLUTUS V3
CONTEXT CTX AS SCRIPTCONTEXT
WITH CTX.SCRIPT AS SPENDING
  REQUIRE CTX.TX.VALIDITY.FROM >= 1000
  ACCEPT
END WITH
```

Commands and exact outputs (argument files contain the complete context; field 0 of ScriptInfo is the single changed value):

```sh
"$AFTER/adabasic" compile "$P/narrow-unread.abas" -o "$P/narrow-unread.uplc"
pluc --costs-stdout "$P/narrow-unread.uplc" --arg "$(cat "$P/narrow-unread--integer.arg")"
```

Compile exits 0. Evaluator exits 0, despite the reference being I 0:

```text
(program 1.1.0 (con unit ()))
({cpu: 16398174 | mem: 60364})
```

```sh
pluc --costs-stdout "$P/narrow-ref-id.uplc" --arg "$(cat "$P/narrow-ref-id--tag-1.arg")"
```

Exit 0, despite Constr 1 [Bytes; Integer]:

```text
(program 1.1.0 (con unit ()))
({cpu: 12702460 | mem: 47704})
```

The same program on I 0 exits 1 with exact stderr:

```text
Type mismatch: unConstrData() failed: empty Data
```

old-record.uplc on a deeply wrong id accepts with CPU 22,923,076, memory 63,153. A covered constant-context.uplc on a deeply wrong index exits 1 with “Evaluation error: Encountered error term”; time-context.uplc on empty Bytes/-1 returns unit, CPU 23,739,901, memory 89,181. Raw evaluator stdout/stderr and exit status are retained in the corresponding .pluc.txt files.

## cost

The driver ran the snapshot measure.py with the same 14 --case selections and base/HEAD --bindir; both commands exited 0. Full rows: cost-before.json, cost-after.json. CPU/memory are evaluator execution units; witness is double-CBOR bytes; fee is the harness's pinned size + execution fee without txFeeFixed, not the whole transaction fee. Exact locked-fixture reproduction:

| Metric | Base | HEAD | Delta |
|---|---:|---:|---:|
| CPU | 30,938,223 | 35,854,574 | +4,916,351 |
| Memory | 117,689 | 137,545 | +19,856 |
| Witness bytes | 1,074 | 1,240 | +166 |
| Fee, lovelace | 56,277.3011783 | 65,081.4612854 | +8,804.1601071 |
| Reference-script fee, lovelace | 25,131.3011783 | 29,121.4612854 | +3,990.1601071 |

This is CPU +15.9%, memory +16.9%, witness +15.5%, fee +15.6%. Family/control measurements also reproduce the author's cost-table.tsv (that table rounds fees):

| Case / accepting context | CPU base → HEAD | Memory base → HEAD | Witness base → HEAD | Fee base → HEAD (lovelace) |
|---|---:|---:|---:|---:|
| fc00-adabasic-port / spending_empty | 9745846 → 9745846 | 35485 → 35485 | 285 → 285 | 15290.1599966 → 15290.1599966 |
| fc01-adabasic-claim / vesting_at_deadline | 38679996 → 45486260 | 144465 → 171079 | 1186 → 1407 | 63308.4582116 → 75058.817646 |
| fc01-adabasic-claim / vesting_claim | 38679996 → 45486260 | 144465 → 171079 | 1186 → 1407 | 63308.4582116 → 75058.817646 |
| fc01-adabasic-port / vesting_at_deadline | 38679996 → 45486260 | 144465 → 171079 | 1186 → 1407 | 63308.4582116 → 75058.817646 |
| fc01-adabasic-port / vesting_claim | 38679996 → 45486260 | 144465 → 171079 | 1186 → 1407 | 63308.4582116 → 75058.817646 |
| fc01-adabasic-refund / refund_custodian | 12767456 → 12767456 | 49754 → 49754 | 446 → 446 | 23415.3393776 → 23415.3393776 |
| fc02-adabasic-port / hello_ok | 29210461 → 29210461 | 116468 → 116468 | 1084 → 1084 | 56522.2778381 → 56522.2778381 |
| fc03-adabasic-port / multisig_two | 19224871 → 25392858 | 76981 → 101261 | 1374 → 1575 | 66283.9168991 → 76973.5847618 |
| fc04-adabasic-port / mint_one | 17288576 → 17288576 | 68712 → 68712 | 634 → 634 | 33107.1887296 → 33107.1887296 |
| fc05-adabasic-port / vault_family_cancel | 41984288 → 48790552 | 156035 → 182649 | 3697 → 3918 | 174698.2866648 → 186448.6460992 |
| fc05-adabasic-port / vault_family_claim | 77287894 → 84094158 | 293153 → 319767 | 3697 → 3918 | 185155.3852574 → 196905.7446918 |
| fc06-adabasic-port / htlc_family_claim | 43935759 → 50742023 | 162427 → 189041 | 2414 → 2635 | 118755.8061239 → 130506.1655583 |
| fc06-adabasic-port / htlc_family_refund | 55683492 → 62489756 | 206344 → 232958 | 2414 → 2635 | 122136.8285732 → 133887.1880076 |
| fc07-adabasic-port / gift_locked | 21155387 → 27961651 | 80246 → 106860 | 655 → 875 | 34975.4976027 → 46681.8570371 |
| locked-fc01-adabasic / vesting_claim | 30938223 → 35854574 | 117689 → 137545 | 1074 → 1240 | 56277.3011783 → 65081.4612854 |

The overhead is plausible for three Data-kind discriminations, one tag comparison, the exact-count walk and conditional error paths; no obvious correctness-related redundant validation defect was found. INFO: guard at basic_spent_ref.ml:145 walks the context/ScriptInfo again even when the existing fragment/gate already decoded it. The general route instead passes si_fields directly. Reusing that proven field list is a possible later cost experiment, with value-level guard and fee measurements; it is not a required change or a claimed measured saving. No compiler-latency optimization or timing inference was made.

## tests and pins

Read the full test diff. test_eq_spent_ref.ml:106 distinguishes Eval.Failure "error term" from builtin failure/unsupported/success, compiles through the canonical route, and tests the fixture plus a non-fixture time-lock. Lines 90–99 contain ten malformed-reference variants. Lines 120–129 preserve valid, empty-ID and negative-index acceptance. These are value-level and discriminating tests; they are not text searches or reconstructed outputs. They cover two canonical bodies but omit the other public spending-context surfaces identified by the probes.

Ran prebuilt test executables directly, one runner at a time, using python3 "$P/run_tests.py", without dune/build. Each command is recorded in tests.json; runner options were -runner sequential -no-cache-filename -output-file "$P/<test>-verbose.log", TMPDIR=P. The a1b CLI/source environment was set to the actual installed worktree compiler and examples/adabasic/identity/{vesting_fc01,multisig_fc03,recovery_vault_fc05}. Exact results:

| Executable | Result |
|---|---|
| test_eq_spent_ref.exe | Ran: 3 tests; OK; exit 0 |
| test_a4g_fc03_live.exe | Ran: 15 tests; OK; exit 0 |
| test_a4h_fc01_live.exe | Ran: 10 tests; OK; exit 0 |
| test_a4g_fc05_residual.exe | Ran: 20; Errors 0, Failures 1; exit 1 |
| test_a1b_contract_cost.exe | Ran: 6 tests; OK; exit 0 |

The only failure is exactly a4g-fc05-residual:12:source map references / exact public Source Map v3 names, listed at line 1 of lode/language-family/residual-closure-2026-10-05/base-test-failures.txt. I did not rebuild the base test executable to re-prove its historical origin. No pin test failed. Relevant exact measurement output:

```text
FC03 accepting fingerprint=8bec38a9d16cca7110942b7da8981a61 pretty=80565 compact=38217 map=22335 flat=894 double=900 runtime=Unit_success cost=cpu=36613997 mem=151371
FC01 accepting fingerprint=a4c62c1420275c93f2a8e0ea80c4d913 pretty=62922 compact=26774 map=18079 flat=862 double=868 runtime=Unit_success cost=cpu=26009231 mem=100315
FC05 Claim fingerprint=901be05a4524a69fdf22680a2ec6eb32 measured pretty=275894 compact=103764 map=42388 flat=2138 double=2144 cost=cpu=40711003 mem=162026
FC05 Cancel fingerprint=b34749268a371d83ae3afd5a999803b6 measured pretty=43110 compact=22328 map=14822 flat=641 double=647 cost=cpu=19573644 mem=76368
```

Every changed pin below is generated-code size/cost, not an acceptance, rejection, timeout or cleanup assertion. All raised ceilings equal the measured value; none was raised beyond it. Existing unchanged ceilings can remain looser. Repeated FC05 assertions use the same values, as enumerated by source lines.

| Test / pin | Old assertion value | New value | Independent evidence |
|---|---:|---:|---|
| test_a4g_fc03_live.ml:744 CPU equality | 29,807,733 | 36,613,997 | Direct test's measurement |
| Same:747 memory equality | 124,757 | 151,371 | Direct test's measurement |
| test_a4h_fc01_live.ml:496 CPU ceiling | 20,000,000 | 26,009,231 | Direct test's measurement |
| Same:497 memory ceiling | 100,000 | 100,315 | Direct test's measurement |
| test_a1b_contract_cost.ml:103 Vesting pretty ceiling | 60,000 | 62,956 | Actual CLI cost: pretty 62,956 |
| Same:106 Authorize pretty ceiling | 65,000 | 80,727 | Actual CLI cost: pretty 80,727 |
| Same:113 Claim pretty ceiling | 250,000 | 275,996 | Actual CLI cost: pretty 275,996 |
| Same:113 Claim flat ceiling | 2,000 | 2,189 | Actual CLI cost: flat 2,189 |
| Same:113 Claim double-CBOR ceiling | 2,000 | 2,195 | Actual CLI cost: double 2,195 |
| Same:127 Cancel pretty ceiling | 32,000 | 43,148 | Actual CLI cost: pretty 43,148 |
| Same:127 Cancel compact ceiling | 20,000 | 22,366 | Actual CLI cost: compact 22,366 |
| Same:127 Cancel flat ceiling | 450 | 660 | Actual CLI cost: flat 660 |
| Same:127 Cancel double-CBOR ceiling | 450 | 666 | Actual CLI cost: double 666 |
| Same:147 Vesting CPU ceiling | 20,000,000 | 26,009,307 | Actual CLI cost: CPU 26,009,307 |
| Same:148 Vesting memory ceiling | 100,000 | 100,315 | Actual CLI cost: memory 100,315 |
| test_a4g_fc05_residual.ml:766,1323 Claim pretty ceilings | 250,000 | 275,894 | Direct test's measurement |
| Same:805,1342 Claim flat ceilings | 2,000 | 2,138 | Direct test's measurement |
| Same:806,1342 Claim double-CBOR ceilings | 2,000 | 2,144 | Direct test's measurement |
| Same:832,1327 Cancel pretty ceilings | 32,000 | 43,110 | Direct test's measurement |
| Same:833,856,1328 Cancel compact ceilings | 20,000 | 22,328 | Direct test's measurement |
| Same:842,1343 Cancel flat ceilings | 500 | 641 | Direct test's measurement |
| Same:843,1343 Cancel double-CBOR ceilings | 500 | 647 | Direct test's measurement |

The CLI-cost reproduction with both compilers used the exact a1b policy/live arguments from test_a1b_contract_cost.ml:165–181. All argv and results are in pin-cli-measurements.json. Printed size/cost before → after values match the updated comments. Test diagnostic wording was improved but no behavior assertion weakened.

### Register entry proposal

No register-entry proposal/report/final-answer file was present in the named author scratch directory when inspected. The supplied alternate adabasic-run.log path does not exist (ENOENT). cases.txt, a.txt and b.txt contain cases/cost data, not an entry. The author's stdout/build/test/matrix/cost artifacts do not supply its proposed title/law/DO/DON'T. A clarification was requested while the other checks continued; no proposal was available when this dossier was written. I cannot certify unseen sentences or claim to have run its exact DO and DON'T. This is an evidence limit, not an assertion that the author failed to propose one elsewhere. The independent canonical/narrowing probes above are not substituted for the missing examples.

## findings with severity and exact required changes

### R1 — HIGH: declared spending-context boundaries bypass the rule

The public narrowing route is selected at adabasic_canonical_cli.ml:1933 and residual_sc_surface.ml:33–51, then residual_sc_narrowing.ml:1232 emits the body without Basic_spent_ref. Its REF.ID binder at lines 1079–1087 calls the backend's partial projection; src/backend/residual_sc_fragment.ml:3131,3170 decodes the reference/id without proving tag, count or the unselected index. The public record route at residual_sc_surface.ml:55–64 similarly emits Fragment.term directly at residual_sc_record.ml:989–991. These are actual language entry points, not hypothetical direct backend API calls.

Value-level evidence: narrow-unread accepts I 0, empty constructor, List, Map, wrong field kinds, bad/huge tags and surplus fields; narrow-ref-id accepts Constr 1 [Bytes; Integer], an extra field and malformed index, and uses unConstrData faults for I 0; old-record accepts the entire malformed-reference set. Exact scripts, commands, outputs and Data are above / under P. This contradicts the work order's every-spending-context rule and explicit-rejection requirement where the reference is decoded. The covered fixture's success does not close this omission.

Required changes, in one fix round:

1. Apply the same Basic_spent_ref shape check at the public narrowing Spending boundary before any body or REF.ID/REF.INDEX projection, including programs that never read the reference. Do not add length/range checks or require a policy leg to trigger the rule.
2. Apply that same check at the public PURPOSE SPENDING / CONTEXT AS SCRIPTCONTEXT record boundary before its body, including unused references. Keep non-spending purpose behavior intact. Place the check in the shared decode/entry seam where feasible, rather than recognizing individual source examples.
3. Add discriminating compile-and-evaluate tests through these two real public surfaces: valid/empty-Bytes/zero/negative-index acceptance (with otherwise satisfied policy), wrong tag/count/kinds explicit rejection, and unread versus REF.ID-bound narrowing. Reuse the probes in this dossier as reproducers; builtin faults must not count as explicit rejection.
4. Re-run the affected value-level tests and the same base/changed matrices; all named accepting contexts must still accept, and changes must remain permitted malformed-reference changes. Update only affected measured code pins if necessary, without loosening behavior assertions. Make any register proposal accurately describe the resulting routes and execute its exact DO and DON'T before filing the fix-round report.

No other required code change. The missing register proposal remains a review limit until supplied. Legacy PROGRAM retirement, ANY semantics, no-CONTEXT policy forms, existing datum/Maybe/envelope faults and the 28 remaining PasCard differences are not additional required changes for this review.

### INFO — Possible cost seam

The full guard repeats a context/ScriptInfo walk while with_reference can consume existing validated fields. A measured reuse experiment may reduce overhead. No measured saving or required optimization is claimed.

## what you did not check

No builds, full adabasic/backend suites, whole-tree release gate, golden UPLC regeneration, Lean/lake/Blaster proofs, deployment, or other-language matrices (apart from the PasCard fixture comparison) were run. Only the five relevant prebuilt test executables were executed. The three factory manifest exclusions remain excluded, not passed. Source-map completeness for added synthetic guard spans was not independently qualified; the direct source-map test retains its recorded failure. Legacy Basic_ir / residual-leg library routes were inspected but not independently emitted/evaluated.

The sidecar-applied parameter text artifacts could not be evaluated by this pluc: both base and HEAD emit an integer Data constant spelled i, which pluc rejects with “Parse error: Unknown data constructor: i”. That unchanged printer/evaluator incompatibility is not verdict evidence or a finding in this strictness change. The corresponding curried programs were evaluated with both explicit arguments instead, without rewriting generated code. The exact proposed register DO and DON'T remain unchecked because their text was unavailable.

The prebuilt compiler executables were treated as the supplied base/HEAD artifacts; their correspondence was not established by a rebuild, which the user prohibited. All matrix/probe/cost evidence was generated afresh with their recorded SHA256 values.
