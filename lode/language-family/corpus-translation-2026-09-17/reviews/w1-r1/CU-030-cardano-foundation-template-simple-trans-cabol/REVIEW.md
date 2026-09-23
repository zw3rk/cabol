# REVIEW — CU-030-cardano-foundation-template-simple-trans x cabol

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.cabol`
- Artifact sha256: `7d674c811f4d0bf8219602422de396e0d1cd1c6bbf47dfda57834ba017dca372` — matches the ask's pin and `coverage.jsonl` `artifact_sha256`; re-verified this session with `shasum -a 256`
- Corpus row: CC-0030 (Cardano Foundation template — Simple transfer (Scalus)), category `Transfer / payment`, wave `W0-candidate`, license MIT (`units.jsonl` row read this session; `contract_id: "CC-0030"`, `row_number: 30`, `"license": "MIT"`)
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `simple-transfer/fullstack/scalus/SimpleTransferValidator.scala`, sha256 `69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc` — **verified this session** against the local corpus snapshot (read in full, 101 lines)
- Campaign: corpus-idiomatic W1 review round 1 (T-14/T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git cat-file -t` → `commit`, 2026-09-18 "review(stage0): accept finite R4 exit correction")

Zero blocking findings in all six rubric classes. Six non-blocking observations (OB-1..OB-6,
controller-side or companion-prose precision) are listed at the end; none requires an artifact
change, and per rubric §2 ACCEPT stands ("the artifact stands as-is"). Standard applied is the
recorded ACCEPT-with-observations precedent (`reviews/pilot-r1/CU-005-…-cabol/REVIEW.md` and the
concurrent `reviews/w1-r1/CU-001-…-cabol/REVIEW.md`, both ACCEPT / accepted-pending-route /
a6 true), including their S-9-grounded disposition of the wave-wide lane/date token mismatch.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh
- Date: 2026-09-22 (per review dispatch pin; this session executed 2026-09-23 host-local)
- Role: independent senior reviewer; not the author of the artifact; no translator self-report
  was requested, received, or reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md/
  VERIFICATION.md were treated as controller-assembled claims under audit and credited as proof
  of nothing; every testable claim in them was independently re-derived this session.
- Only writes performed: this REVIEW.md and SHA256SUMS in this dossier directory. No ledger
  (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl,
  STATUS.md), src/, test/, examples/, or migration-dossier file was written. No build was run
  (`dune build`/`make` never invoked). Corpus root was read-only; no corpus code was executed.

## The artifact in one paragraph

A locked-surface cabol rendering of the Scalus simple-transfer escrow: the `Parties(owner,
recipient)` datum decodes through the locked tagged LINKAGE boundary (`SPENDING-INFO TAG 1`,
`PARTIES-DATUM … TAG 0 OPTIONAL`), the `Action` redeemer dispatches via `EVALUATE MATCHING
REDEEMER WHEN CONSTR 0/1` with per-arm integer bind targets, each arm runs its two expressible
source legs (signer, positivity) in source order, and — because every continuation leg
(own-input/own-output enumeration, value conservation, datum preservation, balance split) is a
recorded CBL-25 capability gap — each arm then ends in an unconditional fail-closed `REJECT`
(CBL-28(b)). The artifact therefore accepts nothing; the banner and LIMITATIONS state the net
relation "reject-all … strictly stronger … no source acceptance preserved", which I verified
against the code (there is no `ACCEPT` and no path that does not reject).

## Class 1 — Fidelity (blocking): PASS

Full trace of the source (all line numbers are `SimpleTransferValidator.scala`, read in full
this session; all artifact line numbers are the `.cabol`):

| Source element | Artifact counterpart | Status |
|---|---|---|
| `case class Parties(owner: PubKeyHash, recipient: PubKeyHash) derives ToData` (12-16) → Constr 0, two PKH fields in order | `03 PARTIES-DATUM USAGE DATA TAG 0 OPTIONAL.` with `04 OWNER-PKH` / `04 RECIPIENT-PKH` `PIC X(28) USAGE PAYMENT-KEY-HASH` (135-139) | expressed |
| `enum Action derives ToData: Deposit(amount: Value); Withdraw(amount: Value)` (19-21) → Constr 0 / Constr 1 | `EVALUATE MATCHING REDEEMER WHEN CONSTR 0 (DEPOSIT-AMOUNT) … WHEN CONSTR 1 (WITHDRAW-AMOUNT)` (154-164); banner 24-25 | expressed (payload-type restriction recorded, below) |
| `datum.getOrFail("Datum not found")` (48) | `IF PARTIES-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "DATUM NOT FOUND"` (153, 177-178) | expressed |
| `datumData.to[Parties]` decode failure (49) | boundary decode rejection; banner 45-47 | recorded |
| `findOwnInputOrFail(ownRef).resolved`, `contractAddress`, `contractInputs/Outputs`, `balance` (50-54) | no introspection at the locked boundary; `FILLER` inputs/outputs (104, 106); banner 56-60, 67-68; LIMITATIONS cabol §1-2 | recorded gap |
| exactly-one-own-input / at-most-one-own-output double-satisfaction gates (56-61) | banner 58-61 (cites lines 56-61) | recorded gap |
| `redeemer.to[Action] match` non-Action failure (63) | `WHEN OTHER REJECT BECAUSE "TRANSFER ACTION NOT RECOGNISED"` (173-175) | expressed |
| Deposit `require(tx.isSignedBy(owner))` (65) | `VALIDATE SIGNATURE OF OWNER-PKH OF PARTIES-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (156-158) | expressed |
| Deposit `require(amount.isPositive)` (66) | `IF DEPOSIT-AMOUNT IS LESS THAN OR EQUAL TO 0 REJECT BECAUSE "NEGATIVE DEPOSIT AMOUNT" END-IF` (159-161) | expressed (integer reading; see below) |
| Deposit exactly-one-own-output (68-71), `value === balance + amount` (72-76), datum preservation (77-78) | banner 61-66 cites lines 68-71, 73-76, 77-78; LIMITATIONS cabol §1 | recorded gaps; arm ends fail-closed `REJECT BECAUSE "DEPOSIT CONTINUATION CANNOT BE VERIFIED"` (162-163) |
| Withdraw `require(tx.isSignedBy(recipient))` (80) | `VALIDATE SIGNATURE OF RECIPIENT-PKH OF PARTIES-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (165-167) | expressed |
| Withdraw `require(withdraw.isPositive)` (81) | `IF WITHDRAW-AMOUNT IS LESS THAN OR EQUAL TO 0 REJECT BECAUSE "NEGATIVE WITHDRAW AMOUNT" END-IF` (168-170) | expressed |
| Withdraw three-way split: `withdraw === balance` → `contractOutputs.isEmpty` (82-84); `(balance - withdraw).isPositive` → exactly-one-output + `value === balance - withdraw` + datum preservation (85-97); `else fail("Withdraw exceeds balance")` (98) | banner 36-40 (narrative) and 61-68 (gap cites lines 84, 87-90, 91-95, 96-97, 82-98); LIMITATIONS cabol §2 | recorded gaps; arm ends fail-closed `REJECT BECAUSE "WITHDRAW CONTINUATION CANNOT BE VERIFIED"` (171-172) |

- **Constr-tag verification (beyond the lanes' derivation-order assumption):** the corpus
  snapshot vendors Scalus (`repositories/scalus3/scalus/ea3f939bdc3b`);
  `scalus-core/shared/src/main/scala/scalus/uplc/builtin/ToDataMacros.scala:202` tags enum cases
  by `typeSymbol.children.zipWithIndex` (declaration order, 0-based) and `findADTConstrIndex`
  (lines 250-264) returns 0 for a lone case class. Deposit=Constr 0, Withdraw=Constr 1 and
  Parties=Constr 0 are therefore verified against the library source, not just convention.
- **Purpose never swapped (A9):** the source is a single `inline override def spend` validator
  (42-47); artifact banner `* purpose: spending` (8) + `SPENDING-INFO … TAG 1` (129), no
  `SCRIPT-PURPOSE` line (grep), per CBL-04/LD-C3.
- **Value→integer binding restriction:** the source amounts are multi-asset `Value`s; the
  artifact binds them to `PIC S9(18) USAGE COMP-5` (96, 98). The restriction and its direction
  ("map-valued amounts reject … a restriction the source does not have") are recorded in banner
  78-82 and LIMITATIONS cabol §4. Under the reject-all posture this cannot change the net
  acceptance relation (every invocation rejects regardless of the bind outcome). Edge-case
  note: Scalus `Value.isPositive` on an *empty* value is a vacuous-truth corner the integer
  `<= 0` reading does not reproduce; likewise unobservable under reject-all, and the whole
  Value leg is recorded as a CBL-25 gap — no fidelity impact.
- **No silent simplification:** every dropped leg carries a LIMITATIONS cabol entry with the
  exact source lines, and the banner's line citations (48, 50-53, 56-61, 65-66, 68-71, 73-76,
  77-78, 80-81, 82-98) each check out against the source I read.
- **Posture (CBL-28):** rung (b) fail-closed is correctly taken — accepting on signer+positivity
  alone would authorize unverified state transitions (e.g. an owner-signed Deposit consuming the
  UTxO with no `balance + amount` continuation, or a Withdraw claiming 1 lovelace while draining
  everything and mutating the datum — all source-rejected at 73-76/92-97). Reject-all is an
  explicitly permitted posture (CBL-28, "the CU-017 adabasic shape"), and the required net
  relation sentence is present in both LIMITATIONS cabol §3 and banner 72-76. The cabol cell's
  posture differs from the pascard sibling's (weaker/accepting); unit-level reconciliation is
  the controller's job (the karda and cardalog sections already flag the split to KRD-18/CLG-18
  — CLG-18 is cardalog's rule id; the reconciliation owner is the controller per plan).

## Class 2 — Surface legality (blocking): PASS; A6 confirmed

Every form in the artifact is sanctioned by LOCK / Phase 8 / the canonical set / the grammar;
route behavior was not used as the legality test (per the ask and cabol.md A6 caveat):

- Locked LINKAGE boundary, structurally identical to LOCK:10-43: `01 SCRIPT-CONTEXT USAGE DATA
  TAG 0.` (102 = LOCK:10), `02 TX-INFO USAGE DATA TAG 0.` (103), all 16 TxInfo positions in
  LOCK order with `03 FILLER USAGE DATA. *> …` for the unused ones (104-121), typed
  `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (111 = LOCK:19), `03 SIGNATORY PIC X(28) USAGE
  PAYMENT-KEY-HASH OCCURS DYNAMIC.` (112-114 = LOCK:20-22), `02 REDEEMER USAGE DATA.` (125 =
  LOCK:31), `02 SPENDING-INFO USAGE DATA TAG 1.` (129 = LOCK:34), `SPENDING-REF … TAG 0` with
  `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE INTEGER` (130-132 = LOCK:35-37),
  `PARTIES-DATUM USAGE DATA TAG 0 OPTIONAL` (135 = LOCK:40 pattern). CBL-09; Phase 8 LD-C3
  (verified this session in PHASE8-DESIGN-ACTIONS.html: "SCRIPT-PURPOSE cannot accompany this
  linkage description"; parser paths "accept the locked levels 02–04, TAG, usages, OPTIONAL,
  OMITTED, and OCCURS DYNAMIC").
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (141 = LOCK:45), `IF … IS NOT OMITTED` (153 =
  LOCK:47), qualified `VALIDATE SIGNATURE OF x OF y USING TX-INFO OF SCRIPT-CONTEXT` (156-158,
  165-167 = LOCK:48-49), `REJECT BECAUSE "…"` (LOCK:54), `END CONTRACT <id>.` (180 = LOCK:56).
  CBL-06/12/17.
- `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR n (binds)` / `WHEN OTHER` / `END-EVALUATE`
  (154-176): FC05:68-88 (canonical, parse-verified set per cabol.md "Checks run"), CBL-15;
  dispatch on the REDEEMER identifier specifically follows CU-022 `.cabol:126-133` (verified
  this session). Grammar floor `EVALUATE (<identifier> | TRUE)` (GRAMMAR:128-131) takes any
  identifier; REDEEMER is `USAGE DATA` (125).
- Per-arm bind groups `01 WS-BIND-DEPOSIT.` / `05 DEPOSIT-AMOUNT PIC S9(18) USAGE COMP-5
  VALUE 0.` (95-98): exact FC05:46-53 pattern (`01 WS-BIND-TL.` / `05 TL-UNLOCK-TIME PIC
  S9(18) USAGE COMP-5 VALUE 0.`); CBL-21/22 satisfied (WS-prefixed group; leaf naming and PIC
  conventions follow the exemplar, as FC05 itself does).
- `IS LESS THAN OR EQUAL TO` (159, 168): GRAMMAR:174 word relational; CBL-13. The banner's
  claim "the grammar has no sign condition" checks out (`grep -n POSITIVE` over GRAMMAR: no
  match).
- Sentence/period discipline matches LOCK:47-55 (statements unpunctuated inside IF/ELSE, single
  period at `END-IF.`), and wrapped reason literals match FC05:72-73.
- No invented syntax, no cross-language leakage in code (no `==`/`&&`, no `txInfo.signatories`
  paths; host-language names appear only inside documentation comments, exactly as LOCK's own
  comments do), no `SCRIPT-PURPOSE`/`COPY`/`PROGRAM-ID`/`CALL`/`MOVE`/`GO TO` (grep: zero
  matches), single self-contained file (CBL-24), no embedded UPLC (A7).
- **A6:** (a) every locked form above is authority-sanctioned; (b) the parse failure is
  reproduced by me this session (Class 6 below) and logged in VERIFICATION.md. →
  **a6_confirmed: true**. The rejection point (102:36, `Unknown keyword '0'` on `01
  SCRIPT-CONTEXT USAGE DATA TAG 0.`) is the identical line/shape/column the style guide records
  for LOCK itself (`10:36`), i.e. the rejection is purely the pre-lock route meeting the
  sanctioned locked surface — evidence, not defect.

## Class 3 — Idiomaticity (quality): PASS, no findings

Reads as LOCK × FC05, which is the target register for a locked-surface corpus artifact:
verb-noun paragraph `VALIDATE-TRANSFER` (142, CBL-20); `CONTRACT-ID. CU-030-SIMPLE-TRANSFER.`
traces to unit id + source name (CBL-20); numbered policy-step comments before the code
(144-151, FC04 pattern per CBL-23); upper-cased branch-distinct reason literals (LOCK:54
register, CBL-07 distinctness); banner documents datum/redeemer shapes in the FC05:6-32 long
form (CBL-03). Layout machine-checked: no tabs, no trailing whitespace, no non-ASCII, all
full-line comments at column 7, all division/paragraph/record headers at Area A col 8,
sentences in Area B, single trailing newline, 180 lines. The 87-column sha256 banner line
exceeds classic 72-col COBOL, but the canonical set itself does this (FC05:42 is 82 columns)
and no campaign rule enforces 72 — not a finding. No rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the unit companions was audited (none credited as proof):

- LIMITATIONS cabol §1-2 (gap lists with source lines) — each cited line range re-checked
  against the source: accurate (table in Class 1).
- §3 net relation "reject-all … strictly stronger … no source acceptance preserved" — verified
  true against the code: no `ACCEPT` token exists (grep); ELSE, WHEN OTHER, and both arms'
  terminal unconditional REJECTs cover every path.
- §4 Value→integer bind restriction — accurate and direction-correct (a restriction, honestly
  labeled as one).
- §5 CBL-25 gaps "never improvised" — verified: no invented constructs anywhere (Class 2).
- §6 "No ACCEPT path exists … CU-001 cabol precedent" — CU-001 `.cabol:120` is a bare
  fail-closed `REJECT BECAUSE "REVEAL COMMITMENT CANNOT BE VERIFIED".` with zero ACCEPTs
  (grep this session): the shape precedent is real. (Status caveat in OB-3.)
- §7 reason literals "upper-cased and branch-distinct … not verbatim source messages" —
  verified (4 distinct upper-case literals; source messages differ: "Datum not found",
  "Negative amount").
- §8 TIME-RANGE kept-but-unreferenced; inputs/outputs FILLER — verified (111 declared, never
  used in PROCEDURE; source performs no time check — read in full).
- §9 "Not machine-parsed or compiled in this lane (controller verifies); the reproduced A6
  diagnostic is therefore not reported by me" — consistent with VERIFICATION.md/coverage.jsonl
  being controller-run; no fake tool output claimed anywhere.
- Cited precedents CU-022 (`EVALUATE MATCHING REDEEMER` at `.cabol:126`, `PIC X(32)` preimage
  bind at `:71`) and FC05 (bind convention) exist as described.
- SOURCE.md: row/repo/pin/path/sha/license/base-commit all match `units.jsonl` and my own
  shasum/git checks; "Purpose (source): spending" is true (single spend validator).

No overstated fidelity claim, no missing limitation, no fabricated verification data found.
Two precision notes on companion prose (not artifact content) are recorded as OB-3/OB-4; they
fabricate nothing and no substantive claim rests on them.

## Class 5 — License/provenance (blocking): PASS; two controller-side observations (OB-1, OB-2)

A1 header block complete and verified: unit-id (1), corpus-row CC-0030 (2 — matches
`units.jsonl`), source-repo (3), source-commit (4 — the pinned corpus snapshot directory name
`cbc86fc5d5a2` matches its prefix), source-path (5 — file exists at that path), source-sha256
(6 — matches my shasum), license MIT (7 — matches `units.jsonl`; A8 satisfied, permissive, no
GPL/AGPL; consistent with the recorded license rulings commit e7d9a30f7), purpose (8),
base-commit 2c2700dcc… (9 — exists in history), date (10 — see OB-2), lane (11 — see OB-1),
reviewer `queued` (12 — correct for round 1 per the ask and CBL-30(1); the descriptive
parenthetical carries no reviewer id and matches accepted CU-029's header verbatim).
`IDENTIFICATION DIVISION` provenance entries (`CONTRACT-ID.`, `AUTHOR. "W1-CC-0030-CABOL".`,
`DATE-WRITTEN. "2026-09-22".`) follow CBL-03. SOURCE.md carries the same row data.

**OB-1 (lane token; controller-side, non-scoring).** Artifact header reads `lane:
w1-cc-0030-cabol` (CC-row-based); `coverage.jsonl` records `"lane": "w1-cu-030-cabol"`
(unit-based), and CBL-30(2) retires row-based header ids in favor of unit-based ids matching
coverage.jsonl. This is the exact mismatch class the campaign already adjudicated as a
controller-side integration-gate item, not a per-artifact defect: pilot-t17 **S-9** (verified
verbatim this session, REVIEW.md:424-427: "artifact headers `pilot-cc-NNNN-lang` vs coverage
`pilot-cu-NNNN-lang` … verified as real, keep it at the integration gate"), campaign
**STATUS.md:55** ("reconcile once at the wave integration gate"), and 49/50 pilot artifacts
were accepted carrying it (CU-005 `pilot-cc-0005-cabol`, CU-029 `pilot-cc-0029-cabol` — both
still in accepted artifacts' headers today). I verified wave-uniformity myself: every W1
`.cabol` header carries `w1-cc-NNNN-cabol` (grep across `examples/corpus-idiomatic/…/CU-*`),
and this unit's pascard LIMITATIONS states the token was ask-pinned and defers reconciliation
to the controller. The concurrent CU-001-cabol review (OB-1) reached the same disposition
independently. Disposition: refer to the controller for the queued W1 integration-gate
reconciliation (normalize header lane tokens wave-wide, or amend the convention record). A
per-artifact REVISE here would burn one of two L-5 revise rounds on a controller-owned,
already-queued normalization and desynchronize this cell from its four siblings and the wave.

**OB-2 (date token; controller-side, non-scoring).** Header `date: 2026-09-22` /
`DATE-WRITTEN. "2026-09-22"` vs SOURCE.md "Translation date: 2026-09-23", VERIFICATION.md
"date: 2026-09-23 (W1 authoring gate)" and `coverage.jsonl` `"date": "2026-09-23"`; the W1
authoring commit 6697c680e is dated 2026-09-23 13:03:14 +0900 (git). All five CU-030 sibling
artifacts and CU-029 carry `2026-09-22` (grep) — a uniformly pinned work-order token (the
concurrent CU-001 review documents the same, citing the cardalog lane's explicit "pinned to
2026-09-22 by the work order" note). Substantive provenance is complete and verified; the
token discrepancy is disclosed, not concealed. Same disposition as OB-1.

## Class 6 — Parse evidence (blocking): PASS; A6 confirmed

VERIFICATION.md cabol section records: command `dune exec cabol -- parse <artifact>` (executed
via `_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`,
and a diagnostic whose first line matches my reproduction byte-for-byte.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.cabol:102:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.cabol:102:36: Syntax error

 102 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

EXIT=1
```

- Exit 1, first diagnostic line `…cabol:102:36: …cabol:102:36: Syntax error` — identical to the
  ask's quoted line and to VERIFICATION.md; identical failure mode to LOCK's recorded
  `10:36 Unknown keyword '0'` (cabol.md "Surface-baseline caveat", re-verified by me on the
  artifact's LOCK-clone line). The binary existed and ran; no build was needed or performed.
- `coverage.jsonl` CU-030 cabol row agrees: `"parse_exit": 1`, `"parse_state":
  "parse-rejected-route-prelock"`, `"gate_verdict": "OK"`, `"artifact_sha256": "7d674c81…"`,
  `"review": "queued (W1 round 1)"`. Its `diagnostic` field is mechanically truncated mid-path
  ("…cabo") — the truncation is visible in the ledger's own fixed-width field and in the ask's
  quote; VERIFICATION.md carries the fuller text; no integrity concern (OB-6).
- A6 (rubric §5): (a) the rejected forms are sanctioned (Class 2 itemization — LOCK verbatim
  patterns, FC05 canonical, GRAMMAR:174, Phase 8 LD-C3); (b) the failure is reproduced (above)
  and logged (VERIFICATION.md + coverage.jsonl). → **a6_confirmed: true**; recommended state
  `accepted-pending-route`. No weakening to satisfy the pre-lock route was demanded or needed.

## Observations (non-blocking, for the controller)

- **OB-1** Lane-token scheme mismatch (`w1-cc-0030-cabol` header vs `w1-cu-030-cabol`
  coverage.jsonl; CBL-30(2)) — wave-wide, work-order-pinned; dispositioned to the W1
  integration-gate reconciliation per pilot-t17 S-9 and STATUS.md:55. Evidence in Class 5.
- **OB-2** Date token `2026-09-22` (header) vs `2026-09-23` (SOURCE.md / VERIFICATION.md /
  coverage.jsonl / authoring commit) — wave-wide pinned token; same disposition. Evidence in
  Class 5.
- **OB-3** LIMITATIONS cabol "lane uncertainties" says surface conformance is grounded in
  "accepted W1 siblings CU-022/CU-029/CU-001": at authoring time CU-022 and CU-001 were
  `queued (W1 round 1)` per coverage.jsonl (CU-001 was accepted only by the concurrent round-1
  review; CU-022 remains queued), and CU-029 is a *pilot* unit (`pilot-cu-029-cabol`, ACCEPT
  pilot round 1), not W1. The *substance* holds — all three artifacts exist in-tree with the
  exact shapes cited (verified), and the primary sanctions (LOCK, Phase 8, FC set) are
  independent of sibling review status — so this is companion-prose imprecision, not fabricated
  evidence. Controller may wish to normalize the wording when assembling future unit docs.
- **OB-4** Banner 81-82 states map-valued redeemer amounts "reject at the bind" assertively,
  while the lane's own LIMITATIONS (uncertainties §) concedes bind-vs-WHEN-OTHER is
  unobservable compiler behavior. Both outcomes reject; the net-relation sentence does not
  depend on the mechanism. Precision note only.
- **OB-5** Ledger-side: `units.jsonl` CC-0030 `notes` says "Deposit(amount)/Release redeemer",
  but the pinned source's constructors are `Deposit`/`Withdraw` (scala:19-21). The artifact
  correctly follows the source (WITHDRAW arm, banner 24-25); the selection-note inaccuracy is
  for the controller (I write no ledger).
- **OB-6** `coverage.jsonl` `diagnostic` field truncates mid-path ("…cabo"); cosmetic,
  fixed-width ledger artifact; VERIFICATION.md holds the fuller text and my reproduction holds
  the full output.

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol unless absolute)

1. `shasum -a 256` on the pinned corpus source and the artifact → `69b507f8…abecc` (matches
   expected) and `7d674c81…dca372` (matches the ask's pin).
2. Read `SimpleTransferValidator.scala` in full (101 lines) from the corpus snapshot (read-only).
3. Read the artifact in full (180 lines + trailing newline).
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic `102:36 Syntax
   error / Unknown keyword '0'` (full output quoted in Class 6).
5. `shasum -a 256` on PHASE8-DESIGN-ACTIONS.html → `454ed2ab…f9bf4` (matches cabol.md pin);
   text extraction confirms LD-C3's "SCRIPT-PURPOSE cannot accompany this linkage description"
   and the locked-forms acceptance clause.
6. `shasum -a 256` on LOCK → `e04afa5e…9e3c` (matches cabol.md pin); read LOCK in full; line-by-
   line structural comparison against artifact LINKAGE/PROCEDURE.
7. Read FC05 `ref.cabol` in full (bind groups, EVALUATE MATCHING, nested IF-in-arm, wrapped
   reason literals); measured FC05:42 width (82 cols).
8. Grammar greps: relational `IS [NOT] LESS THAN OR EQUAL TO` (GRAMMAR:174), `<evaluate-
   statement>` (128-131), `POSITIVE` (no match — banner claim confirmed).
9. Python mechanical layout audit of the artifact: bytes 9306, 180 lines, single trailing
   newline, 0 tabs, 0 trailing-whitespace lines, 0 non-ASCII, max width 87 (line 6, sha256
   banner), all column-7 comments and Area-A headers in place (no violations printed).
10. Banned-form grep on the artifact (`SCRIPT-PURPOSE|COPY|PROGRAM-ID|CALL |MOVE |GO TO`) →
    zero matches; ACCEPT-token grep → zero matches (reject-all verified).
11. `git log` on the unit directory → single commit 6697c680e (2026-09-23 13:03:14 +0900),
    worktree clean for the directory; `git cat-file -t 2c2700dcc…` → `commit` (2026-09-18).
12. Ledger reads (read-only): `coverage.jsonl` CU-030 cabol row (sha/lane/parse/review fields
    quoted above); all-cabol lane/review dump (CU-022, CU-001 `queued (W1 round 1)`; CU-029
    `ACCEPT (pilot round 1)`); `units.jsonl` CC-0030 row (title/category/license/source/sha).
13. Wave-uniformity grep: `* lane:` over all corpus `.cabol` artifacts → every W1 cell carries
    `w1-cc-NNNN-cabol`; sibling banner-date grep → all five CU-030 artifacts and CU-029 carry
    `date: 2026-09-22`.
14. Precedent reads: CU-001 `.cabol:120` (fail-closed, no ACCEPT), CU-022 `.cabol:71,126-133`
    (X(32) bind, EVALUATE MATCHING REDEEMER); pilot-t17 REVIEW.md:420-432 (S-9 verbatim);
    STATUS.md:21,47,55 (T-16 integration-gate reconciliation); pilot-r1 CU-005-cabol REVIEW.md
    header (ACCEPT / accepted-pending-route / a6 true); w1-r1 CU-001-cabol REVIEW.md Class 5
    (OB-1/OB-2 disposition).
15. Scalus tag-derivation verification (read-only, corpus snapshot):
    `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/uplc/
    builtin/ToDataMacros.scala` lines 64-83, 202, 250-264 (zipWithIndex enum tags;
    findADTConstrIndex for case classes).
16. `shasum -a 256` over every file this review relies on → SHA256SUMS in this dossier.

## Not checked / not run

- No build (`dune build`, `make`) and no compile-to-UPLC — barred by the ask, and the pre-lock
  route rejects the locked surface at parse anyway; no runtime semantics of `VALIDATE
  SIGNATURE`, boundary decode, or bind-vs-WHEN-OTHER rejection were observed (OB-4).
- No corpus code was executed; the vendored Scalus file was read only.
- The Scalus version resolved by the template's own sbt build was not checked; tag derivation
  was verified against the corpus-vendored Scalus snapshot `ea3f939bdc3b` (the derivation is
  the library's standard `ToData.derived` path).
- The lane's actual authoring wall-clock (09-22 vs 09-23) is not verifiable beyond commit
  metadata; OB-2 records both tokens.
- Sibling-language artifacts (adabasic/cardalog/karda/pascard) were not reviewed (other
  reviewers own them); I read only their banner dates and LIMITATIONS cross-references.
- `campaign.lock.json`, `catalogue-map.jsonl`, `review-log.jsonl` were not read (not needed
  for the six classes); no ledger was written.
- Per rubric bias control, no translator self-report was requested or reconstructed; SOURCE.md
  and LIMITATIONS.md were audited as claims only.

## Verdict

**ACCEPT** — recommended coverage state `accepted-pending-route`, **a6_confirmed: true**.
OB-1..OB-6 are referred to the controller for the W1 integration-gate pass; none requires an
artifact change, and none overturns a recorded disposition.
