# REVIEW — CU-055-cardano-options x cabol (W4 round 2 FINAL, campaign plan T-21/L-5)

**VERDICT: ACCEPT** — record as **`accepted-pending-route`** (a6_confirmed =
true; the base-commit route rejects the locked surface, reproduced below).
Zero findings in all six rubric classes on the afresh scoring. Both round-1
corrections were applied exactly. This verdict is FINAL at round 2 per L-5.

Reviewer identity: model **GLM-5.3**
(`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 direction after the Kimi
allowance was exhausted (fourth substitution, CLAUDE.md). Date 2026-09-28
(review session; dossier written from the repo root at campaign base
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`). Reviewer is not the author
lane (plan I-6/L-5). The translator's and reviser's self-reports are not in
the repo and were neither requested nor reconstructed; SOURCE.md /
LIMITATIONS.md / VERIFICATION.md are controller-assembled and every
testable claim in them was audited against reality below — none credited
as proof where unverified.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.cabol`
sha256 `292d3d89faa6cda32097943f6ee39e7049fc93ea5bba7a6934b27307bf08d1e7`
(verified with `shasum -a 256`, matches the ask's pin; working tree clean
for the unit — `git status --porcelain <unit>` empty, so the committed
revise state is the state reviewed).
Source of record: `repositories/fallen-icarus/cardano-options/b69127fd6db0/aiken/validators/cardano-options.ak`
sha256 `0b8be87670b2eb40b15b2ab7f2fae7c809502e82a193c4443239598e906867ab`
(verified, matches the ask's pin; read in full, 656 lines).

---

## Round-1 corrections — verification on the current bytes

- **F-1 (class 5, purpose token): applied-exactly.** Artifact line 8 now
  reads `* purpose: spending+rewarding+certifying+minting` — exactly the
  round-1 prescription. `git show 2059ebb15` confirms the one-line change
  from `spending+rewarding+minting`. SOURCE.md's cabol "Purpose (header)"
  line (now :20) was updated to the same token (same commit diff).
  LIMITATIONS.md's lane-uncertainties paragraph was also updated to
  register **both** certifying endpoints with verified spans
  ("RegisterAddressObserverScript, 241-247; … RegisterProposalScript,
  645-651") — I re-verified both spans in the source (source :241-247 arm
  under address_observer_script; :645-651 arm under proposal_beacon_script,
  both `tx.Publish(CredentialRegistration(_)) -> True`). The
  awareness gap round-1 flagged is closed, slightly beyond the minimum
  correction and in the right direction. The token is the file's true
  endpoint set {spending, rewarding, certifying, minting} and follows the
  endpoint-set convention blessed at CU-050 W3-r2
  (`reviews/w3-r2/CU-050-projected-nft-whirlpool-cabol/REVIEW.md:173`).
- **F-2 (class 3, WS `*>` tails): applied-exactly** — rewrite option (a),
  delete. All 27 WORKING-STORAGE `*>` tails (round-1 lines 178-205) are
  gone; `git show 2059ebb15` shows exactly those 27 lines changed and
  nothing else in WS. My census: 0 `*>` tails between WORKING-STORAGE
  SECTION and LINKAGE SECTION in CU-055, and **0 across every cabol
  artifact in the corpus** (loop over
  `examples/corpus-idiomatic/cardano-2026-08-29/*/[A-Z]*.cabol`). The
  LINKAGE FILLER tails (artifact :211-229) were never in scope of the
  finding and remain — LOCK-attested (LOCK:12-29). Consequence predicted
  by round-1 F-2 confirmed: the artifact's first pre-lock parse failure
  moved back to the canonical mode — line 209 `01 SCRIPT-CONTEXT USAGE
  DATA TAG 0.`, **byte-identical to LOCK:10** (`sed -n '209p' | cat -A`
  vs `sed -n '10p' | cat -A` on LOCK — same bytes), failing at :36 with
  `Error: Unknown keyword '0'`, the same failure LOCK itself produces at
  10:36 (style guide §"Surface-baseline caveat"; reproduced by me, see
  Class 6). VERIFICATION.md was honestly re-gated to record the new
  diagnostic with the annotation "re-gated post w4-r1-revise 2026-09-28".

Note for the controller: the round-2 ask's parenthetical quoted the
round-1 diagnostic (`178:53`). The current VERIFICATION.md correctly
records the **post-revise** diagnostic `209:36`; the 178:53 location no
longer exists in the current bytes (line 178 is now a bare
`05 PD-PROPOSAL-BEACON-POLICY  USAGE DATA.`, 51 chars). I reviewed and
reproduced the current record — no discrepancy in the artifact's evidence.

The revision itself introduced no new defects: the artifact diff in
2059ebb15 is exactly the two hunks above; every other byte is identical to
the round-1-reviewed state.

---

## Class 1 — Fidelity: PASS (no finding)

- Five-way redeemer dispatch exact: `WHEN CONSTR 0 ()` → CLOSE-OR-UPDATE-
  PROPOSAL, `WHEN CONSTR 1 (PC-TERMS-INDEX)` → PURCHASE-CONTRACT,
  `WHEN CONSTR 2 ()` → EXECUTE-CONTRACT, `WHEN CONSTR 3 ()` →
  CLOSE-EXPIRED-CONTRACT, `WHEN CONSTR 4 (UP-NEW-ADDRESS,
  UP-DEPOSIT-INCREASE)` → UPDATE-PAYMENT-ADDRESS (artifact :256-266)
  matches OptionsRedeemer declaration order and payload arities/orders
  (redeemers.ak:4-20, read in full: CloseOrUpdateProposal;
  PurchaseContract{desired_terms_index: Int}; ExecuteContract;
  CloseExpiredContract; UpdatePaymentAddress{new_address: Address,
  deposit_increase: Int}). Aiken declaration-order tags — the assumption
  LIMITATIONS.md:22 discloses.
- Datum gates per arm exact: arms 0-1 `WHEN CONSTR 0` binding all 13
  ProposalDatum fields, arms 2-4 `WHEN CONSTR 1` binding all 14
  ActiveDatum fields. I re-derived the field orders token-by-token from
  datums.ak (ProposalDatum :14-41, ActiveDatum :45-75): every arm's bind
  list and the WS declarations match the source order position-for-
  position (automated extraction of all five bind lists + WS decls vs the
  datums.ak order — exact). Occurrence census: 13 distinct PD-* each
  exactly 3× (WS + arms 0/1); 14 distinct AD-* each exactly 4× (WS +
  arms 2/3/4); PC-TERMS-INDEX / UP-NEW-ADDRESS / UP-DEPOSIT-INCREASE each
  exactly 2× (WS + WHEN clause). Source error texts kept uppercased in
  the WHEN OTHER legs ("UTXO IS NOT A PROPOSAL UTXO" ×2 = source :58/:96;
  "UTXO IS NOT AN ACTIVE UTXO" ×3 = source :132/:166/:206 — the literal
  distribution mirrors the source exactly).
- Every inexpressible leg is recorded, with line cites that all verify
  against the source I read in full and the lib files I read:
  staking approval (source :63-67/:171-175/:209-213; utils.ak:60-77 read —
  None→True :68, pubkey `list.has(extra_signatories,skey)` :71, script
  `dict.has_key(withdrawals,svh)` :75); redeemers-map equalities
  (:99-108/:135-143/:169-184; utils.ak:126-141 `script_executed_with_
  redeemer` — mint-or-stake purpose disjunction :136 with whole-redeemer
  equality :137, matching the banner's per-arm descriptions, which
  correctly distinguish arm 0's either-purpose check from arms 1-3's
  mint-only `dict.get(redeemers, tx.Mint(...)) == Some(req_redeemer)`
  at :107/:142/:182); observer probe (:218-221; utils.ak:145-150
  `observer_script_executed`, a withdrawals dict lookup :149);
  value.tokens emptiness gates (:69-79/:177-184); find_input credential
  source (:52/:160/:200 — all three verified verbatim in the source).
  Companion disciplines cited at verified spans:
  proposal_validation.ak `proposal_beacons_destination_check` :259-302
  (grep: fn at 259, file len 302; body read — beacons only at options
  addresses with a staking credential :284-287, exactly four beacons
  :278/:296, fully validated ProposalDatum via valid_proposal_output
  :290 — the banner's three-part summary is accurate);
  purchase_execute_or_close_expired_validation.ak
  `valid_purchase_execute_or_close_expired` :1275-1344 (grep: fn at 1275,
  file len 1344; its content summary matches the validator file's own
  comment blocks at :378-477); address_update_validation.ak
  `valid_address_update` :256-272 (grep: fn at 256, file len 272; read —
  get_input_info + check_outputs delegation, consistent with the banner
  summary sourced from cardano-options.ak:256-266). core.ak: beacon-name
  sha2_256 derivation :127-167 (gen_pair_beacons 127-157 +
  gen_premium_asset_beacon 160-167), gen_contract_id :196-203, and the
  Terms record :174-178 (premium, strike_price, expiration — the banner's
  "Terms{premium, strike_price, expiration} list" is exact).
- Purpose not swapped: subject selection (spending options_script of a
  four-validator file) follows the accepted CU-050 one-boundary convention
  (W3-r2 REVIEW.md:173 area; LD-C3 one-ScriptInfo-constructor boundary),
  with all three companions recorded in the banner (:36-61), not silenced.
  Their spans re-verified: options_script 33-226, address_observer_script
  238-293 (Register 241-247, Observe 249-291†), active_beacon_script
  316-521 (PurchaseExecuteOrCloseExpired 319-498, BurnActiveBeacons
  500-518), proposal_beacon_script 541-654 (CreateCloseOrUpdateProposals
  544-623, BurnProposalBeacons 625-643, RegisterProposalScript 645-651).
  († immaterial nuance: the ObserveAddressUpdate arm body is :249-290 and
  :291 is the `when`-closing brace — a one-line comment-span overshoot
  that misstates no policy; not a finding.)
- Posture: reject-all fail-closed (CBL-28(b)) with the net-relation
  sentence present and correct (banner :150-160, LIMITATIONS.md:15): the
  artifact accepts nothing (the sole `ACCEPT` token in the file is the
  banner comment :152 explaining its absence); the source accepts
  writer-approved / beacon-checked spends including automatic approval for
  credential-less addresses (utils.ak:67-69), so the artifact is strictly
  stronger and rejects nothing the source rejects. Honest and correctly
  directed. Reject literals are distinct per policy branch (CBL-07);
  arms 1/2 share "ACTIVE BEACON REDEEMER CHECK NOT EXPRESSIBLE" — their
  source legs are the identical check (:107 and :142), so sharing is
  faithful, and their WHEN OTHER literals differ per datum shape.
- The spending datum is required (`IF OPTIONS-DATUM IS NOT OMITTED …
  ELSE REJECT "SPENDING DATUM IS REQUIRED"`, :254-273), faithful to the
  source's typed `datum: OptionsDatum` parameter (source :34); the guard
  shape is LOCK:47-54 / accepted CU-048:175-190.

## Class 2 — Surface legality: PASS (no finding)

- LINKAGE (:207-244) is LOCK's locked layout: `01 SCRIPT-CONTEXT USAGE
  DATA TAG 0` (:209) is byte-identical to LOCK:10; `02 TX-INFO USAGE DATA
  TAG 0` (:210) = LOCK:11; the 16 ordered TxInfo slots (:211-229) match
  LOCK:11-29 position-for-position (15 FILLER + SIGNATORY), with the
  validity-range slot a `FILLER USAGE DATA` + comment exactly as accepted
  CU-048 (accepted-pending-route, W3-r1 ACCEPT) does where LOCK types
  TIME-RANGE — correct here: options_script reads no validity_range
  (verified across all five arms of the source); SIGNATORY
  `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (:220-222) =
  LOCK:20-22 including the col-17 continuation lines; `02 REDEEMER
  USAGE DATA.` (:230) = LOCK:31; SPENDING-INFO TAG 1 / SPENDING-REF
  TAG 0 / TX-ID `PIC X(32) USAGE BYTE-STRING` / TX-INDEX
  `USAGE INTEGER` (:236-239) = LOCK:34-37; `03 OPTIONS-DATUM USAGE DATA
  OPTIONAL.` without TAG for the sum-type payload (:244) = the accepted
  CU-048 convention (EVALUATE MATCHING dispatches the arm).
- LD-C3 honored (Phase-8 authority HTML, sha256 `454ed2ab…f9bf4`
  re-verified against the style-guide pin; LD-C3 present): one inline
  tagged LINKAGE record with ordered positional fields; no
  `SCRIPT-PURPOSE.` emitted — the sole grep hit is the banner's
  explanation of its absence (:30), the same sanctioned mention the
  CU-050 W3-r2 review verified. Purpose stated in the banner per CBL-04's
  locked-surface clause.
- Fixed columns audited mechanically: 0 tabs; first-nonblank-column
  histogram of all 171 code lines = {8: 23 (divisions/sections/paragraphs/
  01 records — Area A), 11: 33 (02/05 levels), 12: 13 (sentences),
  14: 18 (03 levels), 16: 13 (WHEN clauses / nested EVALUATE — Area B
  continuations in the FC05 style), 17: 4 (PIC/OCCURS/04-level —
  byte-mirrors LOCK:21-22/36-37), 20/24/28 (EVALUATE-body continuations,
  FC05:69-88 style)}; all 231 full-line comments have `*` at col 7.
- Banned-form greps all 0: `PROGRAM-ID`, `REMARKS`, `FILE SECTION`,
  `TRANSACTION SECTION`, `GO TO`, `STOP RUN`, `GOBACK`,
  `NEXT SENTENCE`, `MINTING-POLICY-OF`, `EVALUATE TRUE`, `COPY`,
  `INSPECT`, `UNSTRING`, `STRING`, `CURRENT-TIME`, `CALL`, `FUNCTION`,
  `import`, `use aiken`, `fn `, `->`, `==`, `!=`, `&&`, `||`, `switch`,
  `match`, `case`, `txInfo`, `Context.Tx`, `MintsExactlyOne`,
  `AuthoritySpent`; no lowercase in code outside comments/string literals
  (the awk hits are all `*>` tails and banner comments). No minting
  teaching forms and no v3-pragma composition — this is a spending
  boundary with no mint shell.
- Forms used are all sanctioned: EVALUATE MATCHING / WHEN CONSTR n
  (binds) / WHEN OTHER / END-EVALUATE (FC05:68-88); nullary `()` arms are
  campaign-standard (CU-005:119/129/133; accepted CU-048:178-180);
  IF … IS NOT OMITTED … ELSE REJECT … END-IF (LOCK:47-54); the nested
  EVALUATE-in-IF dispatch skeleton is identical to accepted
  CU-048:175-190; PERFORM paragraphs (CBL-16); col-7 banner comments and
  `*>` LINKAGE tails (CBL-23, LOCK:12-29), including the two-line wrapped
  comment at :218-219 (tail + col-7 continuation).

## Class 3 — Idiomaticity: PASS (no finding)

- F-2 resolved by deletion: the WS section (:172-205) now carries no
  tails, matching the invoked FC05 pattern's own exemplar
  (FC05:46-53 — per-arm bind-target records, comment at :43-45) and the
  accepted CU-048/CU-052 WS sections; field semantics live in the banner's
  index tables (:66-83), exactly the FC05 documentation shape
  (FC05:10-25). The off-precedent evidence profile round-1 flagged is
  gone: the artifact now fails first on the canonical
  `01 SCRIPT-CONTEXT … TAG 0.` col-36 mode like every accepted
  locked-surface cabol artifact (LOCK 10:36, CU-048 136:36, CU-050
  273:36 — their VERIFICATION records; CU-055 now 209:36, reproduced).
- Remaining constructs read like the canonical set: banner-first policy
  narration with numbered per-arm records (CBL-03/FC05:6-32 shape);
  verb-noun paragraph names tracing the source's own redeemer
  constructors (CBL-20); WS- scratch prefixes (CBL-21); typed Int binds
  `PIC S9(18) USAGE COMP-5` for the redeemer's Int payloads with the
  shape-only-claim disclosed (banner :168-171, LIMITATIONS.md:17,19);
  opaque `USAGE DATA` for failing-leg datum fields (CU-048 convention,
  disclosed). AUTHOR/DATE-WRITTEN/lane tokens match the accepted
  CU-048/CU-052 convention (`AUTHOR. "W4-CU-0055-CABOL"` = the
  `W3-CU-0048-CABOL` pattern with the W4 wave prefix, CBL-30(2)).

## Class 4 — Honesty: PASS (no finding)

Every testable claim audited: artifact and source sha256s (match the
pins); all helper line-cites listed under Class 1 (all exact); datum and
redeemer field orders/arities (exact, automated); the four-purpose token
(true endpoint set); the net-relation / no-ACCEPT / declaration-order
statements (true and disclosed); "Parser/build not run (lane scope
forbids it; controller verifies)" is consistent with VERIFICATION.md
being the controller's mechanical record, whose diagnostic reproduces
exactly (Class 6) and whose post-revise re-gate is annotated in the file.
No overstated fidelity, no missing limitation, no fabricated verification
data. The LIMITATIONS cabol section exists and enumerates the gaps with
CBL-25/26/28/30 citations that each check out against the source and the
style guide. (The round-1 F-1 token omission is now fixed; it was never a
dishonest claim — the banner disclosed both registration arms throughout.)

## Class 5 — License/provenance: PASS (no finding)

All A1 fields present and correct in the artifact header (:1-12) and
SOURCE.md: unit-id CU-055-cardano-options, corpus-row CC-0055, repo
fallen-icarus/cardano-options, pin b69127fd6db0…, path
aiken/validators/cardano-options.ak, source sha256 (verified), license
Apache-2.0 (verified against the pinned repo's own `LICENSE.md` —
Apache License Version 2.0; permissive, no A8 issue), base-commit
2c2700dcc… (matches the campaign pin), date 2026-09-28, lane
w4-cu-0055-cabol (CBL-30(2) unit-based lane id). Reviewer token
`queued (a senior review is pending; you never self-accept)` —
queued-plus-prose, correct for an artifact not yet accepted at review
time (filled only by the controller after ACCEPT, CBL-30(1)); the ledger
records the review (A12, controller-side). CONTRACT-ID derived from the
unit id (CBL-20), AUTHOR/DATE-WRITTEN per CBL-03. F-1 is fixed; no other
defect.

## Class 6 — Parse evidence: PASS (no finding)

VERIFICATION.md (cabol section) records command
(`dune exec cabol -- parse <artifact>` via `_build/install/default/bin/cabol`,
snapshot copy), exit 1, mechanical state
`parse-rejected-route-prelock (re-gated post w4-r1-revise 2026-09-28)`,
diagnostic at 209:36. Reproduced by me, run exactly as the ask names it
from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.cabol
error: [CABOL-SYNTAX-ERROR] examples/.../CU-055-cardano-options.cabol:209:36
examples/.../CU-055-cardano-options.cabol:209:36: examples/.../CU-055-cardano-options.cabol:209:36: Syntax error

 209 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'
EXIT=1
```

My diagnostic (209:36) matches VERIFICATION.md's recorded first line
(truncated at ".cabo" in the record). The failing line is byte-identical
to LOCK:10, and LOCK itself fails the same way at 10:36 (reproduced:
same `Error: Unknown keyword '0'`) — i.e. the rejection is on the locked
anchor form itself, the expected A6 evidence, not a defect.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses
is authority-sanctioned — LOCK (byte-identical anchor and LINKAGE
layout), FC05 (EVALUATE MATCHING, bind targets, banner documentation),
Phase-8 LD-C3 (one inline tagged LINKAGE record, no SCRIPT-PURPOSE),
CBL-04/09/13/15/23/28/30, and the accepted CU-048/CU-050 W3 precedents —
including the form at the failure point; (b) the parse failure is
reproduced above and logged in VERIFICATION.md. Per the verdict law, the
artifact is **accepted-pending-route** — FINAL at this round.

---

## Checks run (all executed in this review session, from the repo root)

1. `shasum -a 256` on artifact, pinned source, LOCK, Phase-8 HTML,
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md (all recorded in
   SHA256SUMS); artifact `292d3d89…` and source `0b8be876…` match the
   ask's pins; LOCK `e04afa5e…` and Phase-8 `454ed2ab…` match the style
   guide's pins.
2. Read the pinned source in full (656 lines); read datums.ak (1-77 full),
   redeemers.ak (1-49 full), utils.ak (55-151), core.ak (110-209);
   `grep -n` + `wc -l` the three validation modules' cited functions;
   spot-read proposal_beacons_destination_check (259-302) and
   valid_address_update (256-272) bodies; read the pinned repo's
   LICENSE.md header.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1,
   diagnostic 209:36 `Error: Unknown keyword '0'` (full output above);
   same command on LOCK → 10:36, same error (canonical-mode
   cross-check). No dune build / make was run (ask's law).
4. `git show 2059ebb15 -- <unit>` — the revise diff (both hunks);
   `git status --porcelain <unit>` — clean.
5. Column/layout audit (awk first-nonblank-column histogram; tab grep = 0;
   col-7 comment census; `cat -A` byte-compare of artifact:209 vs LOCK:10).
6. Banned-form grep sweep (full list under Class 2) + lowercase-outside-
   comments check.
7. Bind-token census (grep -oE | sort | uniq -c) and positional-order
   extraction of all five WHEN CONSTR bind lists + WS declarations vs
   the datums.ak field order (exact).
8. WS-tail census across all corpus cabol artifacts (awk section extract;
   zero everywhere, including CU-055).
9. Purpose-token census across all corpus cabol artifacts; read the CU-050
   W3-r2 REVIEW.md purpose-token blessing and the CU-048 W3-r1 ACCEPT
   verdict (accepted-pending-route precedent); CU-048:130-190 and
   CU-052:15-16 read for the accepted LINKAGE/AUTHOR conventions;
   CU-005:119/129/133 for nullary arms.
10. Read the rubric, the cabol style guide (all CBL-01..CBL-30), LOCK in
    full, and FC05 ref.cabol in full.

## What I did NOT check

- The other four language cells of this unit (pascard/adabasic/karda/
  cardalog artifacts and their gates, including the adabasic sibling's
  datums.ak span fix in the same commit) — out of scope for this cabol
  review.
- Full bodies of purchase_execute_or_close_expired_validation.ak and
  address_update_validation.ak's internal helpers (get_input_info /
  check_outputs) — I verified the cited function spans, read the two
  shorter functions, and confirmed the banner's summaries against the
  validator file's own requirement comments; their internal logic is
  recorded (not rendered) in this artifact.
- FC00-FC04/FC06-FC07 ref.cabol files in full — the artifact uses none of
  their distinctive forms; those forms were checked against the style
  guide's verbatim FC citations instead. FC05 and LOCK (the operative
  authorities for every form used) were read in full.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — not opened, per the hard
  laws; SOURCE.md's "90/90 provenance_ok" claim is therefore untested by
  me beyond the sha256 and license verification above.
- No corpus code was executed; no files outside this dossier were written;
  the artifact and its companions were not modified.
