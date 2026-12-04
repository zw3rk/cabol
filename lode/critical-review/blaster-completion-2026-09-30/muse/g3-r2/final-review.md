# Muse Gate 3 round 2 — theorem semantics after D-INT\n\nYou are an independent reviewer who has not seen round 1. **Read-only: no\nedits, no builds, no Lean/Lake/Nix runs** (cheap grep/sed/python3 -c ok).\n\n## Candidate\n\n- This worktree's HEAD. Round 1 (different fresh reviewer; verbatim at\n  `muse/g3/final-review.md`) returned REVISE with two P2s:\n  - P2-1: `cabolDataListTail []` returned `some []` where CEK `tailList []`\n    fails (empty-list tail must fail like CEK; the model-HEAD pair was\n    inconsistent).\n  - P2-2: the ctf-08 precondition guard hardcoded `some (Data.Constr 0 _)`,\n    excluding future nonzero-tag CEK-success contexts; should assert\n    Constr-shape (`some (Data.Constr _ _)`) with the tag value left to the\n    theorem's own predicates.\n  Corrective lane D-INT applied both exact edits (single commit; plus the\n  authorized byte-identity spec pin update in test_blaster_theorem_keywords.ml\n  with both reviewed reasons inline).\n\n## Verify (narrow follow-up)\n\n1. P2-1 fixed: `src/blaster_spec_internal.ml` —\n   `| Data.List (_ :: tail) => some (Data.List tail)` (empty/non-list ⇒\n   none); pins updated in test_blaster_theorem_partial.ml +\n   test/test_blaster_theorem.ml; comments corrected (incl.\n   src/blaster_operand_internal.ml ~:1737).\n2. P2-2 fixed: `src/blaster_theorem_internal.ml` guard emits\n   `some (Data.Constr _ _)`; the two pinned strings in\n   `test_ctf08_validated_precondition_hypothesis_present` updated; comment\n",
  "original_output_bytes": 1645,
  "original_output_tokens": 412,
  "truncated": false
}
{
  "chunk_id": "exec-12-1",
  "command": "cd test/contracts && for f in ctf_01_sell_nft_shared_payment_defect.cabol ctf_02_vesting_defect.cabol ctf_03_multisig_treasury_forged_multisig_defect.cabol ctf_04_tipjar_unbounded_message_defect.cabol ctf_05_purchase_offer_shared_sale_defect.cabol ctf_06_tipjar_v2_token_bloat_defect.cabol ctf_07_multisig_treasury_v2_token_escape_defect.cabol ctf_08_lending_missing_borrower_payment_defect.cabol ctf_09_multisig_treasury_v3_double_satisfaction_defect.cabol ctf_10_king_of_cardano_extra_continuation_defect.cabol bank_00_core_invariant_overdraw_defect.cabol bank_01_deposit_owner_takeover_defect.cabol bank_02_mutual_exclusion_increase_branch_defect.cabol bank_03_increase_balance_without_deposit_defect.cabol bank_04_lifecycle_forged_account_defect.cabol bank_05_misconfiguration_fake_config_defect.cabol bank_06_free_mint_extra_account_token_defect.cabol bank_07_no_mint_no_problem_token_escape_defect.cabol bank_08_self_collision_token_escape_defect.cabol bank_09_twin_bank_double_satisfaction_defect.cabol bank_10_transfer_negative_second_output_defect.cabol bank_11_cheques_unbound_key_defect.cabol bank_12_free_pass_replay_defect.cabol bank_13_almost_there_cheque_id_defect.cabol; do hits=$(grep -cE 'FUNCTION (HEAD-LIST|TAIL-LIST|UN-I-DATA|UN-B-DATA|DATA-CONSTR-TAG|DATA-CONSTR-FIELD-(INT|BYTES|DATA)|LIST-FIELDS|DIVIDE-INTEGER|QUOTIENT-INTEGER|REMAINDER-INTEGER|MOD-INTEGER)' \"$f\"); echo \"$hits $f\"; done",
  "description": "Census corroboration restricted to 24 product rows",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "0 ctf_01_sell_nft_shared_payment_defect.cabol\n0 ctf_02_vesting_defect.cabol\n0 ctf_03_multisig_treasury_forged_multisig_defect.cabol\n0 ctf_04_tipjar_unbounded_message_defect.cabol\n0 ctf_05_purchase_offer_shared_sale_defect.cabol\n0 ctf_06_tipjar_v2_token_bloat_defect.cabol\n0 ctf_07_multisig_treasury_v2_token_escape_defect.cabol\n8 ctf_08_lending_missing_borrower_payment_defect.cabol\n0 ctf_09_multisig_treasury_v3_double_satisfaction_defect.cabol\n0 ctf_10_king_of_cardano_extra_continuation_defect.cabol\n0 bank_00_core_invariant_overdraw_defect.cabol\n0 bank_01_deposit_owner_takeover_defect.cabol\n0 bank_02_mutual_exclusion_increase_branch_defect.cabol\n0 bank_03_increase_balance_without_deposit_defect.cabol\n0 bank_04_lifecycle_forged_account_defect.cabol\n0 bank_05_misconfiguration_fake_config_defect.cabol\n0 bank_06_free_mint_extra_account_token_defect.cabol\n0 bank_07_no_mint_no_problem_token_escape_defect.cabol\n0 bank_08_self_collision_token_escape_defect.cabol\n0 bank_09_twin_bank_double_satisfaction_defect.cabol\n0 bank_10_transfer_negative_second_output_defect.cabol\n0 bank_11_cheques_unbound_key_defect.cabol\n0 bank_12_free_pass_replay_defect.cabol\n0 bank_13_almost_there_cheque_id_defect.cabol\n",
  "original_output_bytes": 1204,
  "original_output_tokens": 301,
  "truncated": false
}
{
  "chunk_id": "exec-13-1",
  "command": "sed -n '75,115p' test/contracts/ctf_08_lending_missing_borrower_payment_defect.cabol",
  "description": "Read ctf-08 tag-pinning predicates",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "      *       nearly vacuous and produced a residual Falsified model\n      *       (direct-matrix counterexample with amount = -5853).\n      *       Positive ADA on script I/O (empty-value Falsified without).\n      *       OCCURS 3 / indexed payment probes hung Lean Theorems\n      *       elaborating with 0 Valid (2026-07-31) — keep OCCURS 2.\n      *       Borrower addresses are Address-shaped (Constr 0) with PubKey\n      *       payment credential (inner Constr 0). Unsolved residual branch\n      *       was all-ScriptCredential payment match (~575 Valid / 1 unsolved);\n      *       PubKey credential is domain-natural for borrower payouts.\n             AND CURRENT-REDEEMER DATA-FIELD 0 CONSTR-TAG IS 0\n             AND CURRENT-REDEEMER DATA-FIELD 2 CONSTR-TAG IS 0\n             AND FUNCTION LE-INTEGER(\n                    FUNCTION DATA-CONSTR-TAG(\n                       FUNCTION DATA-CONSTR-FIELD-DATA(\n                          FIRST-BORROWER-ADDRESS OF LENDING-REDEEMER, 0)),\n                    0) IS TRUE\n             AND FUNCTION LE-INTEGER(\n                    0,\n                    FUNCTION DATA-CONSTR-TAG(\n                       FUNCTION DATA-CONSTR-FIELD-DATA(\n                          FIRST-BORROWER-ADDRESS OF LENDING-REDEEMER, 0))) IS TRUE\n             AND FUNCTION LE-INTEGER(\n                    FUNCTION DATA-CONSTR-TAG(\n                       FUNCTION DATA-CONSTR-FIELD-DATA(\n                          SKIPPED-BORROWER-ADDRESS OF LENDING-REDEEMER, 0)),\n                    0) IS TRUE\n             AND FUNCTION LE-INTEGER(\n                    0,\n                    FUNCTION DATA-CONSTR-TAG(\n                       FUNCTION DATA-CONSTR-FIELD-DATA(\n                          SKIPPED-BORROWER-ADDRESS OF LENDING-REDEEMER, 0))) IS TRUE\n             AND CURRENT-REDEEMER DATA-FIELD 1 IS GREATER THAN 0\n             AND CURRENT-REDEEMER DATA-FIELD 3 IS GREATER THAN 0\n             THEN SCRIPT ACCEPTS.\n       END-THEOREM.\n      *\n       PROCEDURE DIVISION.\n       MAIN.\n           CALL \"count-tx-inputs-at-script\"\n                USING LENDING-SCRIPT\n                RETURNING WS-LENDING-INPUTS.\n",
  "original_output_bytes": 2122,
  "original_output_tokens": 531,
  "truncated": false
}
{
  "chunk_id": "exec-14-1",
  "command": "sed -n '190,203p' src/blaster_theorem_internal.ml; echo '=== occurs suite tests:'; grep -c 'let test_' test/blaster_theorem_occurs.ml; grep -n 'Eval_reference\\|eval_reference' test/blaster_theorem_occurs.ml | head -4; echo '=== keyword gate:'; sed -n '1302,1340p' src/blaster_model_internal.ml | grep -n 'failwith\\|keyword\\|Keyword' | head -8; echo '=== keyword pins:'; grep -n '\"lean_source\"\\|\"manifest\"\\|\"spec\"\\|\"obligations\"\\|\"prepared\"\\|\"diagnostics\"\\|\"readme\"' test/blaster_theorem_keywords.ml",
  "description": "Spot-check OCCURS guards and keyword gate",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "let theorem_list_length_at_most_guard ~tail_prefix list_expr limit =\n  let rec loop remaining expr =\n    if remaining <= 0 then\n      Printf.sprintf \"(match %s with | [] => True | _ :: _ => False)\"\n        expr\n    else\n      let tail = Printf.sprintf \"%s%d\" tail_prefix remaining in\n      Printf.sprintf\n        \"(match %s with | [] => True | _ :: %s => %s)\"\n        expr\n        tail\n        (loop (remaining - 1) tail)\n  in\n  loop limit list_expr\n=== occurs suite tests:\n5\n25:      pipeline + Eval_reference.\n39:module Eval = Cabol_backend.Eval_reference\n89:(* compile_to_uplc + Eval_reference: apply a ScriptContext Data argument\n512:   frozen compiler and evaluated with Eval_reference. The bounded\n=== keyword gate:\n7:       (* WO-D3 fallback: a theorem whose name lowers onto a Lean keyword\n15:       if is_lean_decl_keyword lowered then\n16:         failwith\n19:                 \"Blaster theorem %s lowers to Lean keyword %s; theorem names that collide with Lean keywords are rejected because the generated declaration and the project manifest could not record the same (escaped) name; rename the theorem\"\n23:          keyword gate above). *)\n28:           failwith\n=== keyword pins:\n261:  [ (\"lean_source\",\n263:    (\"manifest\",\n266:    (\"spec\", Cabol_blaster.Blaster_gen.spec_source ~program);\n267:    (\"obligations\",\n269:    (\"prepared\",\n271:    (\"diagnostics\",\n273:    (\"readme\",\n282:  [ (\"lean_source\", \"67663f3d5afcde4221184657b79a450c\");\n283:    (\"manifest\", \"f30c5f08e8deb460c84a240f06194d42\");\n284:    (\"spec\", \"c7e16826d6fe8452998eadf3fa4e79d7\");\n293:    (\"obligations\", \"03e0a1b979a91575336af0574986c6a1\");\n294:    (\"prepared\", \"ecd8130c8330e772c3751f645fdaf80c\");\n295:    (\"diagnostics\", \"b42a447338132bfeac5fbab15758bbd5\");\n296:    (\"readme\", \"7ceba0592c5e8a4499cab262fec00cdd\") ]\n",
  "original_output_bytes": 1800,
  "original_output_tokens": 450,
  "truncated": false
}
{
  "chunk_id": "exec-15-1",
  "command": "sed -n '911,933p;951,958p' src/blaster_spec_internal.ml; echo '=== tail comments in test_blaster_theorem.ml:'; grep -n -i 'tail' test/test_blaster_theorem.ml | grep -i 'comment\\|(\\*\\|empty\\|valid\\|stays' | head; echo '=== all tail mentions:'; grep -n 'Tail' test/test_blaster_theorem.ml | head -20",
  "description": "Check prelude drift and tail comments",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "def cabolDataConstrTag (data : Data) : Option Integer :=\n  match data with\n  | Data.Constr tag _ => some tag\n  | _ => none\n\ndef cabolDataConstrFieldData (data : Data) (index : Nat) : Option Data :=\n  match data with\n  | Data.Constr _ fields =>\n      match fields[index]? with\n      | some value => some value\n      | none => none\n  | _ => none\n\ndef cabolDataConstrFieldInteger (data : Data) (index : Nat) : Option Integer :=\n  match cabolDataConstrFieldData data index with\n  | some (Data.I value) => some value\n  | _ => none\n\ndef cabolDataConstrFieldBytes (data : Data) (index : Nat) : Option CurrencySymbol :=\n  match cabolDataConstrFieldData data index with\n  | some (Data.B value) => some value\n  | _ => none\n\ndef cabolUnIData : Data -> Option Integer\n  | Data.I value => some value\n  | _ => none\n\ndef cabolUnBData : Data -> Option CurrencySymbol\n  | Data.B value => some value\n  | _ => none\n\n=== tail comments in test_blaster_theorem.ml:\n=== all tail mentions:\n17797:    \"def cabolDataListTail : Data -> Option Data\\n  | Data.List (_ :: tail) => some (Data.List tail)\\n  | _ => none\";\n17803:    \"def cabolData_function_tail_list_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___ (ctx : ScriptContext) : Data :=\\n  (match cabolDataListTail (cabolData_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp__ ctx) with\\n   | some value => value\\n   | none => Data.Constr 0 [])\";\n",
  "original_output_bytes": 1422,
  "original_output_tokens": 356,
  "truncated": false
}
All
 checks
 complete. Comp
iling the review.

## Findings

**
P1 —
 none. P2 — none remaining
.** Both round-1 P
2s are
 fixed per
 the exact edits.

**
P2-1 fixed ✓
**
 — [
src/blaster_spec_internal.ml](/
private/tmp/cabol-blaster-g3
-ws/review/src/blaster_spec_internal
.ml:942)
 now reads `| Data.List (_ ::
 tail) => some (Data.List tail
)` with `| _
 => none`,
 so empty-list and non-list tail
 fail like
 CEK `tailList []` (
consistent
 with `cabol
DataListHead`,
 and with the suite's
 own `test_cek_head_tail_empty
_fails`). Pins updated in [test
/blaster_theorem_partial.ml](/private
/tmp/cabol-blaster-g3-w
s/review/test/blaster_theorem_partial
.ml:467) and [test/test
_blaster_theorem.ml](/private/tmp
/cabol-blaster-g3-ws
/review/test/test_blaster_theorem.ml
:17797); comments corrected
 ([
operand
_internal.ml:
1737-
1741](/private
/tmp/cabol-blaster-g3-w
s/review/src/blaster_operand_internal
.ml:1737),
 [partial.ml:456-458](/
private/tmp/cabol-blaster-g3
-ws/review/test/blaster_theorem
_partial.ml:456)). Zero hits
 for
 the old `Data.List tail => some
` text or any
 tail
 "
stays valid" comment remain
 in `
src/`/`
test/`.

**P2-2
 fixed ✓** — the
 precondition guard at [src/blaster_the
orem_internal.ml:336](/private/tmp
/cabol-blaster-g3-ws
/review/src/blaster_theorem_internal.ml
:336) emits `some (Data
.Constr _ _
)`; both pinned strings in
 `test_ctf08_validated_pre
condition_hypothesis_present` updated ([
partial.ml:506,508
](/private/tmp/cabol-blaster-g
3-ws/review/test/blaster_the
orem_partial.ml:506)); comment at
 :284-295 states shape-only with
 tag value
 from the theorem's own predicates. c
tf-08's domain is unchanged:
 its source still pins
 `TAG(...) =
 0` from both sides (`LE
(tag
,0)`
 ∧ `LE(0,tag)
`) for both
 borrower addresses (
contract lines 
87–104), so nonzero-tag
 contexts remain
 excluded by the
 theorem's own hyps and non-Con
str/missing contexts by the guard
. The remaining `Data.Con
str 0 _` strings
 (theorem
_internal :
246/:
253 +
 two pins) belong
 to the
 separate `theorem_constructor_guard_expr` mechanism
 (
linkage roots),
 untouched
 by the
 P
2-2 exact edit — correct to
 leave
.

**No regressions
 (round
-1 PASS spot-check
s)
 ✓**
 — `theorem_list
_length_at_most_guard` intact
; occurs suite present
 (5 tests, frozen pipeline + `
Eval_reference`); census methodology intact
 (24 rows;
 only ctf-08 exercises `c
abolDataConstrTag`/`c
abolDataConstrFieldData`,
 rest asserted
 empty); keyword
 gate intact (`validate_theorem_names`
 rejects Lean
-keyword collisions with source-located error
); all 7 byte
-identity pins present with only `spec
` carrying the documented D2b+D
-INT update comment (
both reviewed reasons inline); prelude otherwise
 byte-identical to round-1-qu
oted text; D
UMP2 still zero hits
.
 I
 additionally
 corroborated the census
 at source level: across
 the 24 product-row
 contracts, only ctf-08 mentions
 any audited FUNCTION (8 lines);
 all other 23 rows have 0
.

**P3 parking
 lawful
 ✓ (
sub
stance),
 with a
 process gap (
P
3 below
)**
 — residuals are exactly as round-1
 described and untouched
 by D-INT
 (`cabolSerialiseData … |
 none => ""`, `cabolData
ListNull … | _ => true`
); SERIAL
ISE-DATA corpus
 use
 confirmed
 as
 bank-11/12/13 (+
2 unit fixtures
). No
 current corpus soundness impact beyond the census
: no
 aud
ited chain is exercised outside
 ctf-08, and the one
 exercised residual models a CEK-unreachable
 case (`serialiseData` is total
 on the CEK
; Lean
 `encodeData` byte-fidelity is
 in-tree-un
verifiable, as round-1 noted
 — genuine
 follow-up material). B3.4
 explicitly provides "track
 broader coverage separately
," and round-1 itself recommended parking
.

### P3 (
non-blocking)

- **P3-a
.** [
test/blaster_theorem_partial.ml:
493-498](/private
/tmp/cabol-blaster-g3-w
s/review/test/blaster_theorem_partial
.ml:493) still says the precondition
ed fields "have the expected Constr-
0 shape."
 True of ctf-08's domain
 (verified
 above)
 but now overstates what the hypothesis asserts
.
 Suggest
: "have
 Constr shape (tag 0 pinned by
 the theorem's own predicates)."

- **P3-b.** No written
 tracking entry for the parked P3-
1/P3-2 follow
-ups found in `ledger.json`, `
BLASTER_NEXT.md`, `CAMPA
IGN.md`, `GAPS.md`,
 or `ROADMAP.md` (only
 WO-D-INT's scope-ex
clusion line). Ledger `D2b
` entry
 still
 `status: running`
 (round-1 P3-3
, still
 stale);
 no D-INT entry
. Recommend
 the controller record both
 follow-ups +
 update
 the ledger so B3.
4 tracking is durable.
- **P
3-c.** WO-D-INT's
 "Allowed writes" om
its `test/blaster_theorem_keywords
.ml` though the brief
 authorizes the spec-pin update (
reasons inline, verified
). Recommend am
ending the WO or recording brief
-as-authorization.

## Commands run


Read-only `grep`
/`sed`/`python3` only
,
 plus file
 reads.
 `git log/status
` un
usable (dangling work
tree pointer to `/Users/angerman
/...
`, denied here
)
 — same limitation
 round
-1 disclosed. No suites executed
 per
 the
 read-only law; the
 "
four suites green"
 and
 "single commit" claims are taken from
 the controller,
 unverified
.
 Byte
 digests not recomputed (same as
 round-1).

## Frozen-syntax statement


No frozen CABOL
 syntax change. All verified edits are confined
 to the
 Bl
aster generator (`src/blaster_{
spec,theorem,operand}_internal.ml
`) and test pins/comments; corpus
 sources,
 lexer, parser, and
 grammar are untouched (ctf
-08 uses pre
-existing syntax).
 Diff-against-base confirmation was impossible without
 VCS access — disclosed,
 not a finding.

## Claims statement


Every check
able claim holds: both
 P2 exact
 edits applied verbatim with
 pins and comments; spot
-checked PASS items
 intact
; P
3-
1/P3-2 parking substant
ively lawful under B3.4 with
 no corpus
 sound
ness impact beyond the census. G
aps are disclosure
-level
 only: commit-
ancestry claims
 unverifiable (
no git), suite-green
 claims
 taken as given
 (no runs
), dig
ests not recomputed, and the written
 P3 tracking
 entry missing (P3-b).

VER
DICT: ACCEPT
All checks complete. Compiling the review.

## Findings

**P1 — none. P2 — none remaining.** Both round-1 P2s are fixed per the exact edits.

**P2-1 fixed ✓** — [src/blaster_spec_internal.ml](/private/tmp/cabol-blaster-g3-ws/review/src/blaster_spec_internal.ml:942) now reads `| Data.List (_ :: tail) => some (Data.List tail)` with `| _ => none`, so empty-list and non-list tail fail like CEK `tailList []` (consistent with `cabolDataListHead`, and with the suite's own `test_cek_head_tail_empty_fails`). Pins updated in [test/blaster_theorem_partial.ml](/private/tmp/cabol-blaster-g3-ws/review/test/blaster_theorem_partial.ml:467) and [test/test_blaster_theorem.ml](/private/tmp/cabol-blaster-g3-ws/review/test/test_blaster_theorem.ml:17797); comments corrected ([operand_internal.ml:1737-1741](/private/tmp/cabol-blaster-g3-ws/review/src/blaster_operand_internal.ml:1737), [partial.ml:456-458](/private/tmp/cabol-blaster-g3-ws/review/test/blaster_theorem_partial.ml:456)). Zero hits for the old `Data.List tail => some` text or any tail "stays valid" comment remain in `src/`/`test/`.

**P2-2 fixed ✓** — the precondition guard at [src/blaster_theorem_internal.ml:336](/private/tmp/cabol-blaster-g3-ws/review/src/blaster_theorem_internal.ml:336) emits `some (Data.Constr _ _)`; both pinned strings in `test_ctf08_validated_precondition_hypothesis_present` updated ([partial.ml:506,508](/private/tmp/cabol-blaster-g3-ws/review/test/blaster_theorem_partial.ml:506)); comment at :284-295 states shape-only with tag value from the theorem's own predicates. ctf-08's domain is unchanged: its source still pins `TAG(...) = 0` from both sides (`LE(tag,0)` ∧ `LE(0,tag)`) for both borrower addresses (contract lines 87–104), so nonzero-tag contexts remain excluded by the theorem's own hyps and non-Constr/missing contexts by the guard. The remaining `Data.Constr 0 _` strings (theorem_internal :246/:253 + two pins) belong to the separate `theorem_constructor_guard_expr` mechanism (linkage roots), untouched by the P2-2 exact edit — correct to leave.

**No regressions (round-1 PASS spot-checks) ✓** — `theorem_list_length_at_most_guard` intact; occurs suite present (5 tests, frozen pipeline + `Eval_reference`); census methodology intact (24 rows; only ctf-08 exercises `cabolDataConstrTag`/`cabolDataConstrFieldData`, rest asserted empty); keyword gate intact (`validate_theorem_names` rejects Lean-keyword collisions with source-located error); all 7 byte-identity pins present with only `spec` carrying the documented D2b+D-INT update comment (both reviewed reasons inline); prelude otherwise byte-identical to round-1-quoted text; DUMP2 still zero hits. I additionally corroborated the census at source level: across the 24 product-row contracts, only ctf-08 mentions any audited FUNCTION (8 lines); all other 23 rows have 0.

**P3 parking lawful ✓ (substance), with a process gap (P3 below)** — residuals are exactly as round-1 described and untouched by D-INT (`cabolSerialiseData … | none => ""`, `cabolDataListNull … | _ => true`); SERIALISE-DATA corpus use confirmed as bank-11/12/13 (+2 unit fixtures). No current corpus soundness impact beyond the census: no audited chain is exercised outside ctf-08, and the one exercised residual models a CEK-unreachable case (`serialiseData` is total on the CEK; Lean `encodeData` byte-fidelity is in-tree-unverifiable, as round-1 noted — genuine follow-up material). B3.4 explicitly provides "track broader coverage separately," and round-1 itself recommended parking.

### P3 (non-blocking)

- **P3-a.** [test/blaster_theorem_partial.ml:493-498](/private/tmp/cabol-blaster-g3-ws/review/test/blaster_theorem_partial.ml:493) still says the preconditioned fields "have the expected Constr-0 shape." True of ctf-08's domain (verified above) but now overstates what the hypothesis asserts. Suggest: "have Constr shape (tag 0 pinned by the theorem's own predicates)."
- **P3-b.** No written tracking entry for the parked P3-1/P3-2 follow-ups found in `ledger.json`, `BLASTER_NEXT.md`, `CAMPAIGN.md`, `GAPS.md`, or `ROADMAP.md` (only WO-D-INT's scope-exclusion line). Ledger `D2b` entry still `status: running` (round-1 P3-3, still stale); no D-INT entry. Recommend the controller record both follow-ups + update the ledger so B3.4 tracking is durable.
- **P3-c.** WO-D-INT's "Allowed writes" omits `test/blaster_theorem_keywords.ml` though the brief authorizes the spec-pin update (reasons inline, verified). Recommend amending the WO or recording brief-as-authorization.

## Commands run

Read-only `grep`/`sed`/`python3` only, plus file reads. `git log/status` unusable (dangling worktree pointer to `/Users/angerman/...`, denied here) — same limitation round-1 disclosed. No suites executed per the read-only law; the "four suites green" and "single commit" claims are taken from the controller, unverified. Byte digests not recomputed (same as round-1).

## Frozen-syntax statement

No frozen CABOL syntax change. All verified edits are confined to the Blaster generator (`src/blaster_{spec,theorem,operand}_internal.ml`) and test pins/comments; corpus sources, lexer, parser, and grammar are untouched (ctf-08 uses pre-existing syntax). Diff-against-base confirmation was impossible without VCS access — disclosed, not a finding.

## Claims statement

Every checkable claim holds: both P2 exact edits applied verbatim with pins and comments; spot-checked PASS items intact; P3-1/P3-2 parking substantively lawful under B3.4 with no corpus soundness impact beyond the census. Gaps are disclosure-level only: commit-ancestry claims unverifiable (no git), suite-green claims taken as given (no runs), digests not recomputed, and the written P3 tracking entry missing (P3-b).

VERDICT: ACCEPT
