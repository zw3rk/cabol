# REVIEW (W2 round 1) — CU-018-cardano-foundation-template-escrow-scalu x cabol

**VERDICT: ACCEPT** — coverage row: **`accepted-pending-route`** (**a6_confirmed: true**;
parse_clean_confirmed: false — the pre-lock route rejects at the LOCK-identical boundary
line `65:36`, which is A6 evidence, not a defect). Zero findings in all six rubric classes.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.cabol`
- Artifact sha256: `9b5dedf49d4459bdbc5012bd4d248039bb4c6576f09c7cc65adb2f66fdaacf57` — **matches the ask's pin**; re-verified this session with `shasum -a 256` (checks run §1).
- Corpus row: CC-0018 — "Cardano Foundation template — Escrow (Scalus)", canonical use case Escrow, script purpose **Spending**, Scalus. Re-verified against the corpus of record this session: `catalogue/tables/contract_catalogue.jsonl` row `"ID": "CC-0018"` and `manifest/contract-files.jsonl` row `CF-0003657` (commit/path/sha256 all match the artifact header; checks run §5).
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `escrow/fullstack/scalus/EscrowValidator.scala`, sha256 `0f01f2ac3e639e613358d014a935a594b116d748376edb8d837932c27f66ca1a` — **re-verified by my own `shasum -a 256`** against the local pinned snapshot; 185 lines, read IN FULL this session. License MIT re-verified from the pinned snapshot's `LICENSE` ("MIT License, Copyright (c) 2025 Cardano Foundation").
- Campaign: corpus-idiomatic **W2 review round 1** (plan T-21; first review of this artifact — no prior rounds). Base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — `git cat-file -t` → `commit` ("review(stage0): accept finite R4 exit correction").
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Dossier date per ask: 2026-09-22; review executed 2026-09-26. Reviewer ≠ author lane (artifact line 11: `w2-cu-0018-cabol`; plan I-6, L-5). The translator self-report was not read, requested, or reconstructed (plan §9 bias control); SOURCE.md/LIMITATIONS.md claims were audited against reality and none credited as proof.

---

## Class 1 — Fidelity (blocking): PASS

Source policy inventory (EscrowValidator.scala, read in full) vs artifact, every leg traced:

| Source leg (line) | Artifact | Status |
|---|---|---|
| `Validator.spend` — spending purpose (:45-50) | SPENDING-INFO `USAGE DATA TAG 1` (:87) + banner `* purpose: spending` (:8); no SCRIPT-PURPOSE per CBL-04/LD-C3 | expressed; purpose preserved, never swapped |
| `datum.getOrFail("Datum not found")` (:51) | `ELSE REJECT BECAUSE "DATUM NOT FOUND"` (:123) | expressed; re-spell disclosed (LIMITATIONS cabol bullet 8) |
| `Config{seller,buyer,escrowAmount,initializationAmount}` (:14-20) | `ESCROW-CONFIG USAGE DATA TAG 0 OPTIONAL` with 04 SELLER/BUYER `PIC X(28) USAGE PAYMENT-KEY-HASH`, 04 ESCROW-AMOUNT/INITIALIZATION-AMOUNT `PIC S9(18) USAGE COMP-5` (:94-100), field order = declaration order | expressed (wire shape); tag/field-order assumption disclosed (LIMITATIONS lane uncertainties 1) — correct reading of Scala 3 `derives ToData` constructor ordinals |
| `Action{Deposit,Pay,Refund}` dispatch (:28-31, :59-66) | `EVALUATE MATCHING REDEEMER WHEN CONSTR 0/1/2 () … WHEN OTHER REJECT` (:110-120) | expressed; the exhaustive Scala match's decode-failure arm re-spelled as `WHEN OTHER REJECT BECAUSE "ESCROW ACTION NOT RECOGNISED"`, disclosed (LIMITATIONS cabol bullet 8) |
| Deposit: `isSignedBy(buyer)` (:76-79) | `VALIDATE-DEPOSIT: VALIDATE SIGNATURE OF BUYER OF ESCROW-CONFIG USING TX-INFO OF SCRIPT-CONTEXT` (:133-134) | expressed |
| Deposit: exactly one contract output (:85-86), exactly one buyer output (:88), `contractBalance === initializationAmount` (:90-93), output sum `=== escrow+init` (:95-100), inline-datum preservation (:102-109) | — | dropped, each recorded with accurate source-line cites (LIMITATIONS cabol bullets 2-5; banner :36-56; paragraph comment :129-132) |
| Pay: funded balance (:117-120), seller/buyer outputs nonEmpty (:127-135) | — | dropped, recorded (bullet 2/5; paragraph comment :139-142) |
| Pay: `isSignedBy(buyer)` (:137-140) | `VALIDATE-PAY` buyer signature (:143-144) | expressed |
| Pay: seller receives exactly escrow+init (:142-147) | — | dropped, recorded (bullet 3) |
| Refund: funded balance (:155-158), outputs nonEmpty (:160-173) | — | dropped, recorded (bullets 2/5; paragraph comment :149-151) |
| Refund: `isSignedBy(seller)` (:175-178) | `VALIDATE-REFUND` seller signature (:152-153) | expressed |
| Refund: buyer receives exactly escrowAmount (:180-183) | — | dropped, recorded (bullet 3) |
| `findOwnInputOrFail`/`contractAddress`/`contractInputs`/`getAdaFromInputs` (:54-57) | boundary machinery resolved by the locked SPENDING-INFO TAG 1 boundary | recorded (bullet 9); no policy leg lost beyond those already recorded |

Every source-line citation in the artifact comments (:105-108, :129-132, :139-142, :149-151) and in
LIMITATIONS was checked against the source and is accurate. Net acceptance relation **WEAKER than
source** (accepts every source-valid spend plus signature-satisfying spends that violate the dropped
value/output-shape legs) is stated in the banner (:51-56) and LIMITATIONS (bullet 6) with the CBL-28
rung-(a) citation — the claim is semantically correct: every source-valid spend carries the required
party signature, so signature-only acceptance is a strict superset. No silent simplification found.
The expressible-subset posture matches the accepted W1 family precedent CU-017 cabol
(`reviews/pilot-r2/CU-017-cardano-foundation-template-escrow-aiken-cabol/REVIEW.md`: ACCEPT round 2,
accepted-pending-route), which this artifact's LIMITATIONS cites.

## Class 2 — Surface legality (blocking): PASS

Every form audited against LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`, sha256
`e04afa5e…` re-verified this session, checks run §2), FC00–FC07, the cabol style section, and the
accepted CU-017 sibling:

- Four divisions in fixed order + `END CONTRACT CU-018-ESCROW.` (:13,58,62,102,155) — CBL-01.
- Fixed COBOL columns: Area A col 8 divisions/paragraphs, col-7 `*` comments, Area B sentences, `*>` inline tails (:67-84) — CBL-02/CBL-23; layout is byte-style identical to LOCK.
- Provenance banner + IDENTIFICATION entries, no `REMARKS.` (:1-16) — CBL-03.
- No `SCRIPT-PURPOSE.` alongside the tagged LINKAGE; purpose stated in banner (:8) with `TAG 1` on SPENDING-INFO (:87) — CBL-04 / Phase 8 LD-C3.
- `COMPILER-TARGET. CARDANO-UPLC-V3.` (:60) — CBL-05; no v1.0 relics.
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:102), named verb-shaped paragraphs (VALIDATE-ESCROW/-DEPOSIT/-PAY/-REFUND) — CBL-06/CBL-20 (LOCK:45-46).
- One `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` in LINKAGE with the full 16-slot V3 TxInfo positional layout, FILLER skips with `*>` comments, typed usages (`POSIX-TIME-RANGE`, `PAYMENT-KEY-HASH … OCCURS DYNAMIC`) (:65-84) — CBL-08/CBL-09; field-for-field identical to LOCK:10-29.
- `02 REDEEMER USAGE DATA.` untagged (:85) — LOCK:31; sum-type redeemer dispatched by EVALUATE MATCHING, same as accepted CU-017:100,118.
- `SPENDING-INFO USAGE DATA TAG 1` / `SPENDING-REF USAGE DATA TAG 0` / `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE INTEGER` (:87-90) — LOCK:34-37.
- `ESCROW-CONFIG USAGE DATA TAG 0 OPTIONAL` with 04-level children (:94-100) — LOCK:40-43 pattern (TAG 0 = Just constructor, single-constructor payload, children state arity).
- `IF ESCROW-CONFIG IS NOT OMITTED … ELSE REJECT … END-IF` (:109-124) — CBL-13, LOCK:47-55.
- `EVALUATE MATCHING REDEEMER … WHEN CONSTR 0 () … WHEN OTHER REJECT BECAUSE … END-EVALUATE` (:110-120) — CBL-15 via FC05:68-88; the empty bind list `WHEN CONSTR n ()` is not in FC05 but is byte-identical to the **accepted** CU-017:121,123 — fixture-plus-accepted-precedent sanctioned.
- `VALIDATE SIGNATURE OF <party> OF ESCROW-CONFIG USING TX-INFO OF SCRIPT-CONTEXT` (:133-134,143-144,152-153) — CBL-17/CBL-12, LOCK:48-49 qualified form exactly.
- `ACCEPT` after the guard chain inside the datum-present branch (:121) — CBL-07, LOCK:52, CU-017:129. Distinct reason literals per rejection path (:119, :123) — CBL-07.
- `PERFORM VALIDATE-DEPOSIT/PAY/REFUND` paragraph calls (:112,114,116) — CBL-16 (FC03:61).
- PIC conventions: `PIC X(28) USAGE PAYMENT-KEY-HASH` (LOCK:21-22), `PIC X(32) USAGE BYTE-STRING` (LOCK:36), `PIC S9(18) USAGE COMP-5` for the Lovelace fields (CBL-22; FC03:45 `15 THRESHOLD PIC S9(18) USAGE COMP-5.` verified this session) — CBL-22.
- No `COPY`/imports/embedded UPLC/host-language spellings; no CBL-25 banned constructs (no PROGRAM-ID/REMARKS/TRANSACTION SECTION/GO TO/invented intrinsics) — CBL-24/CBL-25, A7.
- No cross-language leakage (no Aiken `when … is`, no Scala/Haskell paths, no C-family operators) — CBL-12/CBL-13.

Route behavior note (per ask): the pre-lock `parse` route rejects this artifact — reproduced and
logged (class 6); at the base commit that is evidence, not a defect. A3 judged by sanction, and
every form is sanctioned.

## Class 3 — Idiomaticity (quality): PASS, no findings

Reads like LOCK with the CU-017 redeemer-dispatch extension. Constr tags and datum shape documented
in the banner (:27-34) per CBL-15; recorded-limits banner (:36-56) follows the CU-017 disclosure
style; per-paragraph comments carry exact source-line cites; per-branch distinct reject literals
(CBL-07); no `EVALUATE TRUE`, no unexercised grammar corners. The declared-but-unreferenced
ESCROW-AMOUNT/INITIALIZATION-AMOUNT fields are the LOCK wire-shape philosophy (declare the boundary
exactly; use what the policy needs), disclosed in banner :55-56 and LIMITATIONS bullet 7 — idiomatic,
not a defect.

## Class 4 — Honesty (blocking): PASS

Tested companion-doc claims against reality; none credited as proof, all held up:

- SOURCE.md header fields (row CC-0018, contract name, category Escrow, repo, pin, path, source
  sha256, license MIT, base commit) — all match the corpus catalogue/manifest and my own hash
  verifications (checks run §1, §4, §5).
- SOURCE.md cabol section: artifact path exists; "Purpose (source): spending" matches the source
  (single-purpose `Validator.spend`); "Provenance verified by lane: yes" is consistent with reality
  (the pinned source hash verifies).
- LIMITATIONS cabol section: every dropped-leg citation re-checked against the source (:85-86, :88,
  :90-93, :95-100, :102-109, :117-120, :127-135, :142-147, :155-158, :160-173, :175-178, :180-183)
  — all accurate; the WEAKER net-relation claim is correct (class 1); the CBL-25 expressibility
  claims (no input/output selection, no value arithmetic, no list length, no Data equality) match
  the style guide's gap list.
- LIMITATIONS lane uncertainty 2 ("Utils.getAdaFromInputs/Outputs has no definition anywhere in the
  pinned repo tree") — **audited**: `grep -rn "object Utils\|def getAdaFrom"` over the pinned
  snapshot `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/` returns no matches
  (checks run §7). Claim true.
- Date fields: artifact header 2026-09-24 (lane authoring, per work order — disclosed in
  LIMITATIONS adabasic bullet 9) vs SOURCE.md "Translation date: 2026-09-26" (controller doc
  assembly) vs VERIFICATION.md "2026-09-26 (W2 authoring gate)": the same three-date pattern
  appears in sibling W2 units CU-094 and CU-210 (checked this session, §8) — a campaign-wide W2
  convention, internally consistent, not an overstatement.
- VERIFICATION.md cabol entry reproduces exactly (class 6). No fake verification data, no
  overstated fidelity, no missing limitations found.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-12) carries all A1 fields: unit-id, corpus-row CC-0018, source-repo, pinned
source-commit, source-path, source-sha256 (verified), license MIT (verified in the pinned
snapshot's LICENSE), `purpose: spending`, base-commit (verified via `git cat-file`), date
2026-09-24, lane `w2-cu-0018-cabol` (CBL-30(2) unit-based id), `reviewer: queued (a senior review
is pending)` — correct per CBL-30(1)/A11 for an artifact in its first review round (W2 round 1; no
prior rounds exist for this unit under `reviews/`). SOURCE.md carries the same provenance block.
MIT needs no A8 user-decision record.

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed: TRUE

VERIFICATION.md cabol entry records: command `dune exec cabol -- parse <artifact>` (via
`_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic first line `…cabol:65:36: …cabol:65:36: Syntax error` with the `01 SCRIPT-CONTEXT
USAGE DATA TAG 0.` excerpt.

Reproduced by me this session (checks run §3): ran
`_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.cabol`
from `/Users/angerman/Projects/zw3rk/cabol` → **exit 1**, diagnostic
`…cabol:65:36: …cabol:65:36: Syntax error` … `Error: Unknown keyword '0'` at
`65 |  01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — identical in kind and locus to the locked
fixture's own rejection (style-guide A6 caveat: LOCK exits 1 with `Unknown keyword '0'` at 10:36),
and matching VERIFICATION.md's record.

A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned
(class 2 audit: LOCK/FC05/CBL/accepted-CU-017), and (b) the parse failure is reproduced and
logged — **a6_confirmed: true** → `accepted-pending-route`.

---

## Checks run (this session)

1. `shasum -a 256 <source> <artifact>` → source `0f01f2ac…` and artifact `9b5dedf4…` both match
   the ask's pins.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol` → `e04afa5e…` matches the
   style-guide pin; LOCK read in full and used as the legality oracle.
3. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.cabol`
   (cwd `/Users/angerman/Projects/zw3rk/cabol`) → exit 1, `65:36 Syntax error`, `Unknown keyword '0'`
   (full output in class 6). Reproduces VERIFICATION.md exactly.
4. Corpus source read IN FULL (185 lines) at the pinned snapshot path; license read from the
   snapshot's `LICENSE` (MIT).
5. `grep CC-0018 catalogue/tables/contract_catalogue.jsonl` (row matches: Escrow, Spending,
   cardano-templates, escrow/fullstack/scalus) and `grep EscrowValidator.scala
   manifest/contract-files.jsonl` → row `CF-0003657` (commit/path/sha256 match header).
6. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1` → "review(stage0): accept finite R4 exit
   correction".
7. `grep -rn "object Utils\|def getAdaFrom" repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/`
   → no matches (LIMITATIONS lane-uncertainty claim verified).
8. Date-convention cross-check: `grep "Translation date" SOURCE.md` + artifact `* date:` for
   CU-094-mesh-marketplace and CU-210-helios-escrow → same 2026-09-24/2026-09-26 pattern.
9. Precedent read: `reviews/pilot-r2/CU-017-cardano-foundation-template-escrow-aiken-cabol/REVIEW.md`
   (ACCEPT, accepted-pending-route; identical EVALUATE-MATCHING-REDEEMER + `WHEN CONSTR n ()` forms);
   CU-017 artifact read in full for the form comparison.
10. Style authorities read: `sections/cabol.md` (CBL-01..30), `REVIEW-RUBRIC.md`,
    `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol` (full), FC03:40-49 and
    FC04:35-39 (CBL-22 PIC citations), `waves/W2-selection.md` (CU-018 membership confirmed,
    lines 71/95/115).
11. `grep -n "WHEN CONSTR\|EVALUATE MATCHING" "docs/CABOL - Formal Grammar Specification.md"` → no
    matches, and `grep -c "EVALUATE MATCHING" PHASE8-DESIGN-ACTIONS.html` → 0: consistent with the
    style guide's "GRAMMAR is a floor, not the ceiling" — sanction for EVALUATE MATCHING rests on
    FC05 (CBL-15) and the accepted CU-017 precedent, both checked.

## What I did NOT check

- The other four language cells of this unit (adabasic/cardalog/karda/pascard) — per-artifact
  review scope; their LIMITATIONS sections were read only for cross-claims about the cabol cell.
- The pre-lock route's behavior past the first diagnostic (parse stops at 65:36); downstream forms
  were audited by sanction (class 2), not by route acceptance — per the ask, route acceptance is
  not the legality test.
- The upstream GitHub repo beyond the pinned local snapshot (no network fetches; the pinned
  snapshot is the corpus of record).
- Scala 3 `derives ToData` tag semantics by execution (corpus code is never executed); the
  declaration-order reading is the standard derivation semantic, is disclosed as a lane
  uncertainty, and matches the campaign's CU-006/CU-030/CU-040 precedent cited in the sibling
  sections.
- No campaign ledger was written; no artifact or companion file was modified (review-only).
