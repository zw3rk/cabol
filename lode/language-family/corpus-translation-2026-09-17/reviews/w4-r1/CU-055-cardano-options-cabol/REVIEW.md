# REVIEW — CU-055-cardano-options x cabol (W4 round 1, campaign plan T-21)

**VERDICT: REVISE** — two findings, both exact one-edit corrections: F-1
(class 5, provenance header) and F-2 (class 3, idiomaticity). No honesty,
fidelity, surface-legality or parse-evidence finding; the artifact is
otherwise faithful, sanctioned, honestly recorded and mechanically
reproduced. A6 is confirmed (a6_confirmed = true): the route rejection is
on authority-sanctioned locked-surface forms and is reproduced below.

Reviewer identity: model **GLM-5.3**
(`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 direction after the Kimi
allowance was exhausted (fourth substitution, CLAUDE.md). Date 2026-09-28.
Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer
is not the author lane (plan I-6/L-5). The translator's self-report was
neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md claims were
audited against reality and credited only where verified below.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.cabol`
sha256 `e805a5bb9cf9fb503880749eae5108294a34500006e5b4629857cdcca81f0544`
(verified, matches the ask's pin).
Source of record: `repositories/fallen-icarus/cardano-options/b69127fd6db0/aiken/validators/cardano-options.ak`
sha256 `0b8be87670b2eb40b15b2ab7f2fae7c809502e82a193c4443239598e906867ab`
(verified, matches the ask's pin; read in full, 656 lines).

---

## F-1 (class 5 — license/provenance, blocking): purpose token omits `certifying`

Artifact line 8: `* purpose: spending+rewarding+minting`. The pinned file
carries **four** endpoint purposes; the token lists three.

Evidence:

- Certifying endpoints in the source: `ScriptContext(_, tx.Publish(CredentialRegistration(_)))`
  at cardano-options.ak:244 (address_observer_script,
  RegisterAddressObserverScript arm) and :648 (proposal_beacon_script,
  RegisterProposalScript arm). Both arms are themselves documented in this
  artifact's banner (lines 37-39 "allows only registration
  (RegisterAddressObserverScript, 241-247)" and lines 60-61
  "RegisterProposalScript (645-651, registration only)") — the artifact's
  own records attest the certifying endpoints the token omits.
- The accepted convention is that the token lists the file's endpoint set:
  W3-r2 review of CU-050 (`reviews/w3-r2/CU-050-projected-nft-whirlpool-cabol/REVIEW.md:170-173`)
  explicitly blessed the `spending+minting` token for a spending-rendered +
  mint-dropped file ("Header purpose token `spending+minting` (:8;
  SOURCE.md :20) ✓"). Parity demands all unrendered endpoints appear.
- Unit siblings spell all four: this unit's adabasic and karda purposes are
  `spending/minting/rewarding/certifying` (SOURCE.md:32, 38).
- LIMITATIONS.md:22 discloses the token as extending the vocabulary
  ("because the file genuinely carries a rewarding endpoint") but never
  registers certifying — an awareness gap, not a disclosure.

Correction for the revise lane: change artifact line 8 to
`* purpose: spending+rewarding+certifying+minting` and update SOURCE.md:21
("Purpose (header)") to match. (If the controller prefers boundary-only
semantics the token would be `spending` — but the CU-050-blessed convention
is the file's endpoint set; pick one consistently.)

## F-2 (class 3 — idiomaticity, REVISE with rewrite): `*>` inline tails on WORKING-STORAGE declarations

27 `*>` tails on WS field declarations (artifact lines 178-205, e.g. line
178 `05 PD-PROPOSAL-BEACON-POLICY  USAGE DATA. *> 0 policy id`).

Evidence:

- Census: CU-055 is the **only** cabol artifact in the corpus with `*>`
  tails inside WORKING-STORAGE (loop over
  `examples/corpus-idiomatic/cardano-2026-08-29/*/[A-Z]*.cabol` awk
  WORKING-STORAGE→LINKAGE sections: total WS tails 27, all in CU-055).
  LOCK attests `*>` tails only on LINKAGE FILLER lines (LOCK:12-29); the
  invoked pattern's own exemplar — banner line 168 "Per-arm bind targets
  (the FC05 pattern)" — carries no WS tails
  (`examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol:46-53`;
  field semantics live in the banner, FC05:10-25), and neither do the
  accepted CU-048 (`:130-132`) or CU-052 WS sections. No justification is
  recorded anywhere in the unit (the ask's law: a W4 deviation from
  accepted precedent without recorded justification is an idiomaticity
  finding).
- Mechanical side effect: the tails move the artifact's first pre-lock
  parse failure off the canonical mode. Every prior locked-surface cabol
  artifact fails on its `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line at
  column 36 — LOCK at 10:36 (style guide §"Surface-baseline caveat"),
  CU-048 at 136:36, CU-050 at 273:36 (their VERIFICATION.md records) —
  because their tails all sit after that line. CU-055 fails earlier, at
  178:53, on a WS tail: the pre-lock lexer has no inline-tail support at
  all (`*` starting at column ≥ 20 lexes as MULTIPLY,
  `src/parser/lexer.mll:120-131`), so the tail's words lex as tokens and
  the parser dies on `id`. The failing **form** (`*>` tail on a
  data-division line) is CBL-23-sanctioned and LOCK-attested, so A6 stands
  — but the evidence profile is off-precedent for no recorded reason.

Rewrite for the revise lane (either is acceptable): (a) delete the 27
tails — the banner's field-index tables (lines 66-83) already document
every index, so the tails are redundant; or (b) convert them to col-7
full-line comments above each WS-BIND record (the FC05/CBL-23 banner
form); or (c) keep them and record the placement justification in
LIMITATIONS.md, noting the diagnostic-location consequence.

---

## Class 1 — Fidelity: PASS (no finding)

- Five-way redeemer dispatch exact: `WHEN CONSTR 0 ()`→CLOSE-OR-UPDATE,
  `WHEN CONSTR 1 (PC-TERMS-INDEX)`→PURCHASE, `WHEN CONSTR 2 ()`→EXECUTE,
  `WHEN CONSTR 3 ()`→CLOSE-EXPIRED, `WHEN CONSTR 4 (UP-NEW-ADDRESS,
  UP-DEPOSIT-INCREASE)`→UPDATE-ADDRESS (artifact 256-266) matches
  OptionsRedeemer declaration order and payload arities/orders
  (redeemers.ak:4-20, read: CloseOrUpdateProposal; PurchaseContract
  {desired_terms_index}; ExecuteContract; CloseExpiredContract;
  UpdatePaymentAddress{new_address, deposit_increase}). Aiken
  declaration-order tags, the assumption LIMITATIONS.md:22 discloses.
- Datum gates per arm exact: arms 0-1 `WHEN CONSTR 0` binding all 13
  ProposalDatum fields, arms 2-4 `WHEN CONSTR 1` binding all 14 ActiveDatum
  fields, names and order matching datums.ak:14-41/45-75 position by
  position (verified token-by-token: 13 distinct PD-* each appearing
  exactly 3× = WS decl + arms 0/1; 14 distinct AD-* each exactly 4× = WS
  decl + arms 2/3/4; PC/UP tokens exactly 2×). Source error texts kept
  uppercased in the WHEN OTHER legs ("UTXO IS NOT A PROPOSAL UTXO" /
  "…AN ACTIVE UTXO", source :58/:96/:132/:166/:206).
- Every inexpressible leg is recorded, with line cites that all verify:
  staking approval (source :63-67/:171-175/:209-213; utils.ak:60-77 —
  None→True :68, pubkey `list.has` :71, script `dict.has_key` :75);
  redeemers-map equalities (:99-108/:135-143/:169-184; utils.ak:126-141
  `script_executed_with_redeemer`); observer probe (:218-221; utils.ak
  :145-150 `observer_script_executed`); value.tokens emptiness gates
  (:69-79/:177-184); find_input credential source (:52/:160/:200).
  Companion disciplines cited at verified spans: proposal_validation.ak
  `proposal_beacons_destination_check` :259-302 (grep: fn at 259, file
  len 302); purchase_execute_or_close_expired_validation.ak
  `valid_purchase_execute_or_close_expired` :1275-1344 (fn at 1275, file
  len 1344); address_update_validation.ak `valid_address_update` :256-272
  (fn at 256, file len 272); core.ak `gen_pair_beacons` :127,
  `gen_contract_id` :196-203 (grep exact).
- Purpose not swapped: subject selection (spending options_script of a
  four-validator file) follows the accepted CU-050 one-boundary convention
  (CU-050 banner :43-47, LD-C3; the CU-050 W3-r2 review accepted it as
  "the honest-recording case the rubric accepts", REVIEW.md:170-172), with
  all three companions recorded, not silenced (banner :36-61).
- Posture: reject-all fail-closed (CBL-28(b)) with the net-relation
  sentence present and correct — the artifact accepts nothing, the source
  accepts writer-approved/beacon-checked spends including automatic
  approval for credential-less addresses, so the artifact is strictly
  stronger (banner :150-160, LIMITATIONS.md:15). Honest.

## Class 2 — Surface legality: PASS (no finding)

- LINKAGE (artifact 207-244) is LOCK's locked layout: `01 SCRIPT-CONTEXT
  USAGE DATA TAG 0` = LOCK:10; 16 ordered TxInfo slots = LOCK:11-29
  position-for-position (inputs→treasury donation), with the validity-range
  slot a `FILLER USAGE DATA` + comment exactly as accepted CU-048:143 does
  where LOCK types TIME-RANGE — correct here, no time policy exists in
  this validator (source has no validity_range read in options_script);
  SIGNATORY `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` = LOCK:20-22;
  `02 REDEEMER USAGE DATA.` = LOCK:31; SPENDING-INFO TAG 1 / SPENDING-REF
  TAG 0 / TX-ID `PIC X(32) USAGE BYTE-STRING` / TX-INDEX `USAGE INTEGER`
  = LOCK:34-37; `USAGE DATA OPTIONAL` without TAG for the sum-type payload
  = accepted CU-048:166 convention (EVALUATE MATCHING dispatches).
- LD-C3 honored: one inline tagged LINKAGE record with ordered positional
  fields (Phase-8 authority, `PHASE8-DESIGN-ACTIONS.html` action table:
  "One inline, tagged LINKAGE record with ordered positional fields");
  no `SCRIPT-PURPOSE.` emitted — the sole grep hit is the banner's
  explanation of its absence (artifact :30), the same sanctioned mention
  CU-050's accepted review verified ("only the banner's explanation of its
  absence", w3-r2 REVIEW.md:190-191). Purpose stated in the banner per
  CBL-04's locked-surface clause.
- Fixed columns audited mechanically against LOCK/FC05: divisions,
  sections, paragraphs and `01` records at col 8; `02`/`05` at col 11;
  `03` at col 14; sentences at col 12; all 243 full-line comments have `*`
  at col 7; zero tabs (awk RSTART measurements, samples at artifact lines
  166/167/172/173/177/191/207/209/210/211/230/236/237/246/247/254 vs
  LOCK:10/11/12/34/35/45/46/47 and FC05:38/39/46/47/55/56).
- Banned-form greps all clean (counts): `MINTING-POLICY-OF` 0,
  `PROGRAM-ID` 0, `REMARKS` 0, `FILE SECTION` 0, `TRANSACTION SECTION` 0,
  `GO TO`/`STOP RUN`/`GOBACK`/`NEXT SENTENCE` 0, `import`/`use aiken` 0,
  `==`/`!=`/`&&`/`||` 0, `fn `/`->` 0, `txInfo`/`Context.Tx`/
  `MintsExactlyOne`/`AuthoritySpent` 0, `COPY` 0, `CALL` 0, `FUNCTION` 0,
  `EVALUATE TRUE` 0, `STRING`/`UNSTRING`/`INSPECT` 0; no lowercase code
  outside comments/string literals. No FC04 mint-form + v3-pragma
  composition (this is a spending boundary; no mint shell present).
- Forms used are all sanctioned: EVALUATE MATCHING / WHEN CONSTR n
  (binds) / WHEN OTHER / END-EVALUATE (FC05:68-88; nullary `()` arms are
  campaign-standard — CU-005:119/129/133, CU-006, CU-007, CU-008);
  IF … IS NOT OMITTED … ELSE REJECT … END-IF (LOCK:47-54); nested
  EVALUATE-in-IF skeleton identical to accepted CU-048:175-190; PERFORM
  paragraphs (CBL-16); distinct REJECT BECAUSE literals per policy branch
  (CBL-07; arms 1/2 share one literal but their legs are the same source
  check and their WHEN OTHER literals differ — not flagged).

## Class 4 — Honesty: PASS (no finding)

Every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim audited:
sha256s (above), all helper line-cites (exact, listed under Class 1),
datum/redeemer orders and arities (exact), lane/author tokens match the
accepted W3 convention (`w4-cu-0055-cabol` / `AUTHOR. "W4-CU-0055-CABOL"`
= CU-048/CU-052/CU-056 pattern, CBL-30(2)), "Parser/build not run (lane
scope forbids it; controller verifies)" is consistent with VERIFICATION.md
being the controller's mechanical record, and the recorded diagnostic
reproduces exactly (Class 6). The net-relation, no-ACCEPT, and
declaration-order-assumption statements are all true and disclosed. No
overstated fidelity, no missing limitation, no fabricated verification
data. (F-1 is an incomplete header token, not a dishonest claim — the
banner discloses both registration arms.)

## Class 5 — License/provenance: F-1 above; otherwise PASS

All A1 fields present and correct: unit-id, corpus-row CC-0055, repo
fallen-icarus/cardano-options, pin b69127fd…, path, source sha256
(verified), license Apache-2.0 (permissive — no A8 issue), base-commit
2c2700dcc… (matches the campaign pin), date 2026-09-28, lane
w4-cu-0055-cabol, reviewer `queued (…)` — correct for a first-round
artifact per the ask (queued-plus-reviewer-id is only for artifacts
already through an earlier round). CONTRACT-ID derived from the unit id
(CBL-20). Only defect: the purpose token (F-1).

## Class 6 — Parse evidence: PASS (no finding)

VERIFICATION.md (cabol section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at 178:53. Reproduced by me:

```
$ _build/install/default/bin/cabol parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.cabol
examples/.../CU-055-cardano-options.cabol:178:53: examples/.../CU-055-cardano-options.cabol:178:53: Syntax error
 178 |           05 PD-PROPOSAL-BEACON-POLICY  USAGE DATA. *> 0 policy id
     |                                                     ^
Error: Unknown keyword 'id'
EXIT=1
```

The recorded diagnostic string matches the first line of my output
(VERIFICATION.md truncates at "CU-055-car"). The failing form is a
LOCK-attested `*>` inline tail (LOCK:12-29) plus plain `USAGE DATA.`
(LOCK:12-29) — sanctioned; the pre-lock route's rejection is the expected
A6 evidence, not a defect. Note the location nuance recorded under F-2.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form used is
authority-sanctioned (LOCK, FC05, Phase-8 LD-C3, CBL-04/09/13/15/23, and
the accepted CU-048 conventions), including the form at the failure point;
(b) the parse failure is reproduced above and logged in VERIFICATION.md.
Upon a clean F-1/F-2 revise round this artifact is eligible for
`accepted-pending-route`.

---

## Checks run (all executed in this review session, from the repo root)

1. `shasum -a 256` on artifact, source, LOCK, Phase-8 HTML, SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md — all recorded in SHA256SUMS; artifact
   and source match the ask's pins; LOCK `e04afa5e…` and Phase-8
   `454ed2ab…` match the style guide's pins.
2. Read the pinned source in full (656 lines); read datums.ak (1-80),
   redeemers.ak (1-60), utils.ak (55-151), core.ak (120-210); `grep -n`
   the three validation modules' cited functions and `wc -l` their files.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1,
   diagnostic 178:53 `Unknown keyword 'id'` (full output above).
4. Read `src/parser/lexer.mll:100-145` to characterize the failure mode
   (no inline-tail support; `*` at col ≥ 20 → MULTIPLY).
5. Column/layout audit vs LOCK and FC05 (awk RSTART; tab grep = 0).
6. Banned-form grep sweep (list under Class 2).
7. Bind-token occurrence census (grep -oE | sort | uniq -c).
8. WS-tail census across all corpus cabol artifacts (awk section extract).
9. Purpose-token census across all corpus cabol artifacts; read the CU-050
   W3-r2 REVIEW.md precedent (purpose-token blessing, one-boundary
   convention, col-7 strictness).
10. Read accepted precedents: CU-048 cabol (130-240), CU-052 cabol
    (155-190), CU-050 cabol banner (36-60); FC05 ref.cabol and LOCK in
    full; `grep` Phase-8 HTML for LD-C3.
11. Read-only git: CU-050 committed in W3-r2 FINAL commit 856456c45;
    CU-052 committed fca30f675 2026-09-27 (both accepted-wave provenance).

## What I did NOT check

- The other four language cells of this unit (pascard/adabasic/karda/
  cardalog artifacts and their gates) — out of scope for this cabol review.
- Full bodies of proposal_validation.ak,
  purchase_execute_or_close_expired_validation.ak and
  address_update_validation.ak — I verified the cited function spans and
  read the pinned validator's own comments describing them; their internal
  logic is recorded (not rendered) in this artifact.
- FC00-FC04/FC06-FC07 ref.cabol files in full — the artifact uses none of
  their distinctive forms; those forms were checked against the style
  guide's verbatim FC citations instead. FC05 and LOCK (the operative
  authorities for every form used) were read in full.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — not opened, per the hard
  laws; the 90/90 provenance_ok claim in SOURCE.md is therefore untested
  by me beyond the sha256 verification above.
- No corpus code was executed; no files outside this dossier were written;
  the artifact was not modified.
