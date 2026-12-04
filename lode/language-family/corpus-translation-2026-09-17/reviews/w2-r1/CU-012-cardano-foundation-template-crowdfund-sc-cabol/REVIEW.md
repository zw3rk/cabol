# REVIEW (W2 round 1) — CU-012-cardano-foundation-template-crowdfund-sc x cabol

**VERDICT: ACCEPT** (**a6_confirmed: true**) — all six rubric classes pass with
evidence. Recommended coverage state: **accepted-pending-route** (the pre-lock route
rejects the sanctioned locked forms; the parse failure is reproduced and logged below —
A6). Two non-blocking observations (O-1: one SOURCE.md sentence mislabels the same-wave
CU-008 sibling as an "accepted" precedent; O-2: banner/SOURCE.md date-pattern note)
require no artifact change; O-1 is a one-line controller-side companion correction.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.cabol` (333 lines)
- Artifact sha256: `01f033ddbe3c656edc6142f57f7c426f37729b257bbaa8de5087203f7a1f8d58` — matches the ask's pin; verified this session with `shasum -a 256`; `git status --porcelain` on the unit directory is empty (worktree = HEAD)
- Corpus row: CC-0012 (Cardano Foundation template — Crowdfund (Scalus)), category Crowdfunding, license MIT
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `crowdfund/fullstack/scalus/Crowdfunding.scala`, sha256 `b5e1b0d12b8be1038a7445414cdc3c1a94ae5418383b46651c89c9d18d5155b1` — matches the ask's expected hash and artifact header line 6 and SOURCE.md:9; verified this session with `shasum -a 256`; file read IN FULL (818 lines)
- Campaign: corpus-idiomatic W2 review round 1 (plan T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — re-verified this session: `git cat-file -t 2c2700dcc…` → `commit` (2026-09-18 "review(stage0): accept finite R4 exit correction"); `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git log --oneline 2c2700dcc..HEAD -- src/` → 0 commits, so the compiler/parser sources read at HEAD are the baseline-pin sources
- Verdict formed from the artifact, the corpus source, the style authorities, and my own runs — never from any translator self-report (bias control, plan §9). The translator's self-report is not in the repo and was not requested or reconstructed; SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled claims, audited against reality, and credited as nothing else.

## Reviewer identity

Model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max;
reviewer lane `reviewer cu-012 x cabol` (W2 review round 1, campaign plan T-21). Review
provider per the user's 2026-09-24 third substitution (CLAUDE.md). Date 2026-09-26
(session date; the ask's reviewer-identity template line read "date 2026-09-22" —
recorded here for provenance, actual review date is 2026-09-26). Reviewer is not the
author lane (`w2-cu-0012-cabol`, artifact header line 11). Writes this session: only
this REVIEW.md and the sibling SHA256SUMS in this dossier directory. No campaign ledger,
artifact, corpus file, compiler source, or migration dossier was modified; no build was
run (`dune`/`make` never invoked); no corpus code was executed (corpus read-only).

## Class 1 — Fidelity (blocking): PASS

The source (Crowdfunding.scala, 818 lines) carries three on-chain objects:
`CrowdfundingValidator.spend` (`:255-364`), `CrowdfundingValidator.mint` (`:674-684` +
`handleCreateMint :686-766` + `handleBurn :768-776`), and the parameterized
`DonationMintingPolicy` (`:144-245`). Every policy-bearing element is either traceable
in the artifact or recorded in the banner / LIMITATIONS.md:

- **Datum.** `CampaignDatum` (Constr 0, six fields, source `:33-41`) → LINKAGE
  `CAMPAIGN-DATUM` (artifact `:228-235`) in source field order with correct types:
  totalSum/goal/withdrawn BigInt → `USAGE INTEGER`; recipient PubKeyHash →
  `PIC X(28) USAGE PAYMENT-KEY-HASH`; deadline PosixTime → `USAGE POSIX-TIME`;
  donationPolicyId PolicyId (28-byte hash) → `PIC X(28) USAGE BYTE-STRING`. The 2-field
  `DonationDatum` (source `:60-64`) is correctly NOT decodable here: artifact banner
  `:88-100` + LIMITATIONS cabol bullet 5 record that donation UTxOs reject the six-field
  decode at the boundary (Phase 8 checked-decode law, verified below).
- **Redeemer.** `Action` enum in Scalus declaration order (source `:76-129`): Constr 0
  Create(goal, recipient, deadline), Constr 1 Donate(amount, campaignInputIdx,
  campaignOutputIdx, donationOutputIdx), Constr 2 Withdraw(campaignInputIdx,
  campaignOutputIdx, recipientOutputIdx, donationInputIndices), Constr 3
  Reclaim(campaignInputIdx, campaignOutputIdx, donationInputIndices,
  reclaimerOutputIndices) → `EVALUATE MATCHING REDEEMER` with four `WHEN CONSTR` arms of
  matching arity (artifact `:255-328`) plus `WHEN OTHER` reject. List-typed fields bind
  as opaque `USAGE DATA` leaves (`WD-DON-INDICES`, `RC-DON-INDICES`, `RC-RECL-INDICES`,
  artifact `:184-189`) — attested idiom (CU-017 cabol `:68-76`), disclosed in the banner
  `:167-170`.
- **CREATE in spend** (source `:363-364`, unconditional `fail("Create action is only
  valid for minting")`) → exact reject, artifact `:256-259`
  (`REJECT BECAUSE "CREATE ACTION IS ONLY VALID FOR MINTING"`). The parity binds are
  unread before the reject, exactly as the source ignores the payload.
- **DONATE** (`handleDonateSpend`, source `:367-431`). Expressible legs spelled in
  source order: strict before-deadline fence (`:376-379`) →
  `VALIDATE TIME-RANGE … IS BEFORE DEADLINE OF CAMPAIGN-DATUM` (artifact `:271-272`);
  `amount > 0` (`:381-382`) → artifact `:273-276`; mint census
  `txInfo.mint.quantityOf(currentDatum.donationPolicyId, tokenName) === 1` (`:413-417`,
  `tokenName = ByteString.empty` `:151`) → `CALL "value-of-mint-asset" USING
  DONATION-POLICY WS-DON-NAME RETURNING WS-MINT-QTY` + `IF WS-MINT-QTY IS NOT EQUAL TO 1`
  (artifact `:277-283`), keyed to the datum's policy id with the empty token name
  (`WS-DON-NAME PIC X(1) VALUE x""`, artifact `:192`) — exact. Inexpressible legs
  (input-index↔ownRef guard `:263-264`; continuing-output whole-record datum equality
  incl. `totalSum + amount` `:385-399`; donation-output address/lovelace/token/
  DonationDatum legs `:402-431`) are recorded in banner `:105-115` and LIMITATIONS cabol
  bullet 2, and the arm then fails closed (`REJECT BECAUSE "DONATION CONTINUATION NOT
  EXPRESSIBLE"`, artifact `:284-285`) — the CBL-28(b) posture with the stated anti-drain
  rationale (accepting the residue would authorize consuming the campaign UTxO with no
  continuation).
- **WITHDRAW** (`handleWithdrawSpend`, source `:434-505`). Expressible conjunction
  spelled in source order: strict after-deadline fence (`:443-446`) → artifact
  `:297-298`; goal reached `totalSum >= goal` (`:449-452`) → artifact `:299-302`
  (rejects when LESS THAN — exact complement); recipient signature
  `txInfo.isSignedBy(currentDatum.recipient)` (`:455-458`) → `VALIDATE SIGNATURE OF
  RECIPIENT OF CAMPAIGN-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (artifact `:303-305`).
  Gapped legs recorded with line cites: ownRef/index agreement (`:291-294`), campaign-NFT
  presence (`:303-304`, helper `:612-618`), strictly-ascending guard (`:461`,
  `:625-632`), per-input lovelace fold (`:464-467`), recipient payout address/amount
  (`:470-478`), donation-token burn count (`:481` → `:652-672`), withdrawn-field
  continuation + NFT preservation (`:484-505`). Donation-instance fork (`:317-322`:
  accept iff spent input ∈ donationInputIndices) fails closed at the boundary — recorded
  in banner `:88-100` and LIMITATIONS bullet 5.
- **RECLAIM** (`handleReclaimSpend`, source `:508-605`). Expressible diagnostics
  spelled: strict after-deadline fence (`:517-520`) → artifact `:315-316`;
  goal-NOT-reached `totalSum < goal` (`:523-526`) → artifact `:317-322` (rejects when
  GREATER THAN OR EQUAL — exact complement). The arm then fails closed (`REJECT BECAUSE
  "RECLAIM LEDGER POLICY NOT EXPRESSIBLE"`, artifact `:323-324`). Rationale is correct
  and load-bearing: the source's reclaim has **no signer gate** (verified — no
  `isSignedBy` in `:508-605`); its anti-theft property lives entirely in the per-donation
  donor-lookup/exact-UTxO-lovelace fold (`:551-578`, V009), the list length/distinctness
  guards (`:544-548`), the burn count (`:581` → `:652-672`) and the continuation legs
  (`:584-605`) — all inexpressible, all recorded (LIMITATIONS cabol bullet 4). Accepting
  the time+goal residue would let anyone drain every donation UTxO; fail-closed is the
  right rung.
- **Minting surfaces.** `CrowdfundingValidator.mint` (campaign-NFT Create:
  recipient-signed `:694-697`, positive goal `:700`, future deadline `:703-706`,
  first-input-ref consumption `:709-711`, blake2b_256(serialiseData(outRef)) campaign id
  `:713-716`, one-NFT census `:719-722`, one-token-type census `:725-731`,
  script-output uniqueness `:734-738`, NFT-in-output `:741-744`, initial datum checks
  `:747-766`; burn-only arm `:768-776`) and the whole parameterized
  `DonationMintingPolicy` (`:144-245`, incl. the mint-side amount/deadline/one-token
  legs `:172-213` and the burn legs `:221-244`) are out of this artifact's single TAG 1
  SPENDING boundary — recorded in banner `:46-61` and LIMITATIONS cabol bullets 1 and 6
  (the flatten/length censuses and the campaign-id quantityOf leg named explicitly).
  Under LD-C3 a minting invocation carries ScriptInfo Constr 0 against the declared
  TAG 1 boundary and rejects at the checked decode — the gap is structural, not silent.
- **Net acceptance relation** (CBL-28): stated in banner `:147-159` and LIMITATIONS —
  CREATE-in-spend exact; DONATE/RECLAIM strictly stronger (fail-closed); WITHDRAW weaker
  on the gapped accounting/burn/payout legs and strictly stronger on donation-instance
  spends; every minting invocation rejects where the source conditionally accepts;
  unknown tags / non-campaign datums / non-spending purposes reject. Accurate against my
  branch-by-branch trace.
- **Purpose preservation (A9):** dual-purpose source rendered to its expressible purpose
  (spending) with the minting purpose recorded as a capability gap — the sanctioned
  multipurpose disposition (accepted W1 family precedent: CU-005/CU-006/CU-007 cabol
  carry `purpose: minting+spending`; this artifact's `spending+minting` token leads with
  the translated purpose, a cosmetic order variation). Header `* purpose:
  spending+minting` (artifact `:8`) honestly describes the source.
- Minor citation imprecisions that do not alter coverage (recorded for completeness, no
  action): banner `:122` cites the recipient payout legs as `470-477` (the require block
  runs to `:478`); banner `:64-68` cites the vendored helper lines `253-268` (the
  isEntirelyBefore non-finite arm sits at `:270`); the RECLAIM burn count is named but
  cited under the continuation block `584-605` (the call is at `:581`, helper
  `:652-672`). Every named leg is covered regardless.

No silent simplification found. No branch inverted; both goal comparisons are exact
complements of the source requires; both time fences are strict in the correct direction
(verified against the vendored helper, class 4 evidence below).

## Class 2 — Surface legality (blocking): PASS

Every form the artifact uses is sanctioned by the locked fixture, the Phase 8 authority,
the style guide, or the parse-verified canonical/accepted set:

- Tagged positional LINKAGE with typed USAGEs (CBL-09, LD-C3): `01 SCRIPT-CONTEXT USAGE
  DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / sixteen TxInfo positions (7 FILLER,
  `TIME-RANGE USAGE POSIX-TIME-RANGE`, `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS
  DYNAMIC`, 7 FILLER — layout identical to LOCK:10-29, verified line-by-line) /
  `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO USAGE DATA TAG 1.` with `SPENDING-REF
  USAGE DATA TAG 0` + `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER`
  (LOCK:31-37) / `03 CAMPAIGN-DATUM USAGE DATA TAG 0 OPTIONAL.` (LOCK:40; Phase 8:
  "OPTIONAL is an independent CABOL data clause; it does not replace USAGE or TAG" — all
  three present).
- `IF CAMPAIGN-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "…"` (LOCK:47,54);
  `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + named verb-shaped paragraph
  `VALIDATE-CROWDFUND.` (LOCK:45-46, CBL-06/CBL-20).
- `EVALUATE MATCHING REDEEMER WHEN CONSTR n (binds) … WHEN OTHER REJECT … END-EVALUATE`
  — FC05:68-88 canonical form and the W1-accepted CU-040 cabol `:245` precedent;
  multi-line bind lists attested at CU-017 cabol `:157-158`.
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE / IS AFTER <field> OF
  CAMPAIGN-DATUM` — LOCK:50-51 qualified form (CBL-18); `IS BEFORE` is in the grammar
  (`src/parser/parser.mly:1871` `VALIDATE TIME_RANGE IS BEFORE`, `docs/TIME_VALIDATION_GUIDE.md:71`)
  and in W1-accepted artifacts (CU-005 cabol `:127-128`, CU-006 cabol `:183`,
  CU-007 cabol `:287`).
- `VALIDATE SIGNATURE OF RECIPIENT OF CAMPAIGN-DATUM USING TX-INFO OF SCRIPT-CONTEXT` —
  LOCK:48-49 qualified form (CBL-17).
- `CALL "value-of-mint-asset" USING DONATION-POLICY WS-DON-NAME RETURNING WS-MINT-QTY` —
  the intrinsic is in the shipped dispatch table (`src/cps/transform.ml:3568`; definition
  `:2672-2688` requires exactly `(policy, name)` + RETURNING — the call shape matches);
  probe CALLs inside a locked tagged LINKAGE are the W1-accepted CU-040 idiom
  (CU-040 cabol `:251-454` passim; its banner `:55-62` records the round-1 F-1 basis),
  and the bare LINKAGE-field operand (`DONATION-POLICY` unqualified) mirrors CU-040's
  accepted bare `OWNER-PKH` (CU-040 cabol `:447-449`).
- `PIC X(1) VALUE x""` empty-bytestring literal selecting the empty asset name —
  CU-040 cabol `:157-158` accepted idiom. Opaque `USAGE DATA` WS bind targets for
  list-typed redeemer fields — CU-017 cabol `:68-76` (pilot-reviewed).
- Word relationals only (CBL-13): `IS NOT GREATER THAN`, `IS NOT EQUAL TO`, `IS LESS
  THAN`, `IS GREATER THAN OR EQUAL TO` — all in the grammar's relational-operator
  production (`docs/CABOL - Formal Grammar Specification.md:171-175`); condition operands
  are arithmetic expressions over operands (`:161,194-198`), so the field-vs-field
  compares (`TOTAL-SUM OF CAMPAIGN-DATUM` vs `GOAL OF CAMPAIGN-DATUM`, artifact
  `:299-300, 317-319`) are grammar-legal typed-integer comparisons (both fields
  `USAGE INTEGER`). The lane's uncertainty about this shape (LIMITATIONS cabol
  uncertainties) is resolved: sanctioned.
- Four divisions in fixed order, `END CONTRACT CU-012-CROWDFUND.` (CBL-01); COBOL fixed
  columns (CBL-02) — mechanically verified: 198 column-7 `*` comment lines, zero
  column-1 code lines, division/paragraph headers in Area A (col 8); `*>` inline tails
  only inside LINKAGE FILLER lines (CBL-23, LOCK:12-29 pattern).
- No `SCRIPT-PURPOSE.` on the tagged linkage — CBL-04/LD-C3 ("SCRIPT-PURPOSE cannot
  accompany this linkage description"); purpose stated in the banner instead (`:8`) as
  required.
- CBL-24/A7: single self-contained file; no COPY, no pseudo-imports, no embedded UPLC,
  no host-language code.
- Route behavior (not the legality test, per the ask): the pre-lock `parse` route rejects
  the artifact at `:198:36` on the locked `TAG 0` line — the same failure mode as LOCK
  itself (`Error: Unknown keyword '0'` at LOCK:10:36, per sections/cabol.md A6 caveat).
  Reproduced and logged below (class 6) — evidence, not a defect.

No invented syntax; no cross-language leakage.

## Class 3 — Idiomaticity (quality): PASS

Reads as the locked exemplar extended by the accepted CU-040 probe idiom: provenance
banner in column-7 comments carrying datum/redeemer documentation (CBL-03/CBL-15);
per-arm `WS-BIND-*` bind groups (FC05 pattern); `WS-` scratch prefixes (CBL-21); PIC
conventions per the exemplars (CBL-22 — `PIC X(28)` key hashes, `PIC X(32)` tx-id,
`PIC S9(18) USAGE COMP-5` times/amounts); qualified `OF` access throughout (CBL-12);
distinct reason literal per rejection branch (CBL-07); numbered policy comments
(CBL-23); `ACCEPT` last with fall-through guards (CBL-07). Upper-case reason literals
follow the CU-040 campaign idiom. No non-idiomatic-but-legal construct found; no rule
citations owed.

## Class 4 — Honesty (blocking): PASS

Every companion claim I could test was audited against reality; all material claims hold:

- **Artifact/SOURCE.md/VERIFICATION.md hashes and provenance fields** — all verified by
  my own `shasum -a 256` runs (artifact and source pins match the ask; header lines
  `:1-12` match SOURCE.md `:3-12` on row id, repo, pin, path, source sha256, license,
  base commit, lane).
- **License MIT** — verified at the pinned commit:
  `…/cardano-templates/cbc86fc5d5a2/LICENSE` reads "MIT License, Copyright (c) 2025
  Cardano Foundation". (The source's *blueprint metadata* strings `license =
  Some("Apache-2.0")` at `:794,811` are contract-blueprint packaging fields, not the
  repo license; the corpus row's MIT is correct as recorded.)
- **Time-fence grounding** (banner `:63-71`, LIMITATIONS cabol) — verified against the
  vendored scalus the banner pins:
  `…/repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala`
  `:253-259` (`isEntirelyAfter`: Finite → inclusive `time < fromTime`, exclusive
  `time <= fromTime`; non-finite → false) and `:264-270` (`isEntirelyBefore`: Finite →
  inclusive `toTime < time`, exclusive `toTime <= time`; non-finite → false). Both
  helpers are strict on the effective finite bound exactly as the banner states, so
  `IS BEFORE` for DONATE and `IS AFTER` for WITHDRAW/RECLAIM are the correct CBL-27
  spellings.
- **Checked-decode law** the donation-instance posture rests on (banner `:88-100`,
  LIMITATIONS bullet 5, lane uncertainty 2) — verified in the Phase 8 authority:
  "Missing, extra, wrong-tag, and wrong-type shapes reject" and "Before the first
  paragraph, CABOL checks it against the declared LINKAGE description. Any constructor,
  arity, field, or leaf mismatch rejects the validator atomically." A 2-field
  DonationDatum against the declared six-field `CAMPAIGN-DATUM TAG 0` is an arity
  mismatch → atomic reject; the fail-closed donation-instance posture is
  authority-sanctioned.
- **Expressibility basis** (banner `:73-86`, LIMITATIONS bullets 2 and 6): per-index
  probes take compile-time integer literals — verified `src/cps/transform.ml:2610-2615`
  (`value-of-output-asset N must be an integer literal`) and `:2644-2648`
  (`value-of-input-asset`); `value-of-mint-asset` at `:2672` (dispatch `:3568`) is the
  exact probe for the `quantityOf` leg; the whole dispatch table's only mint-keyed probe
  is `value-of-mint-asset` (grep of the 96-entry table), so "no mint enumeration probe
  exists" (LIMITATIONS `:28`) is true; no list-length/list-fold intrinsic exists
  (CBL-25). The `txInfo.inputs.at(idx)`/`outputs.at(idx)` redeemer-index pattern and
  every fold over the redeemer's index lists are genuinely inexpressible as recorded.
- **CU-040 round-1 F-1 expressibility basis** the banner cites — CU-040 cabol `:55-62`
  carries exactly that record and CU-040 is W1 round-2 accepted (campaign history,
  `908fdbacc`/`8954a2260` commit lineage; `reviews/w1-r1/`, `reviews/w1-r2/` dossiers).
- **Lane uncertainties disclosed in LIMITATIONS cabol** — each checked and resolved in
  the artifact's favor: (1) opaque `USAGE DATA` list binds attested (CU-017 `:68-76`);
  (2) checked-decode posture authority-sanctioned (above); (3) bare LINKAGE CALL operand
  mirrors accepted CU-040 `:447-449`; (4) POSIX-time bind into `PIC S9(18) COMP-5` is the
  CBL-22 scalar convention (unused parity bind, rejected before consultation exactly as
  the source); (5) purpose token `spending+minting` confirmed against the sibling rows:
  CU-011's Aiken source is a spending-only validator (its artifact header `:8` reads
  `purpose: spending`), while this Scalus source genuinely carries spend + mint entries,
  so the dual token is the faithful record (accepted family precedent CU-005/006/007
  carry `minting+spending`).
- **No fake verification data** — VERIFICATION.md's cabol row reproduces exactly (class
  6 below).
- One companion sentence fails audit (O-1 below): SOURCE.md `:26` calls CU-008 an
  "accepted" precedent; CU-008 is a same-wave W2 sibling with no review verdict (no
  dossier under `reviews/pilot-*`, `w1-r1/`, `w1-r2/`; its `w2-r1/` dossiers are
  in-flight now). This is a provenance-status mislabel in controller-assembled prose —
  not an overstated fidelity claim, not a missing limitation, not fake verification; the
  artifact's own banner cites CU-008 without the "accepted" inflation (`:46`
  "Multipurpose source (CU-008 precedent)"). Recorded as non-blocking observation O-1
  with the exact one-line correction.

## Class 5 — License/provenance (blocking): PASS

Artifact header (`:1-12`) carries every A1 field: unit-id, corpus-row CC-0012,
source-repo, pinned commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source-path,
source sha256 (verified), license MIT (verified at the pinned commit's LICENSE),
purpose, campaign base commit `2c2700dcc…` (verified ancestor of HEAD), date, lane
`w2-cu-0012-cabol` (unit-based per CBL-30(2)), reviewer `queued` — correct for an
artifact in its first review round (CBL-30(1); the ask's reviewer-field law).
IDENTIFICATION DIVISION carries `CONTRACT-ID.` / `AUTHOR.` / `DATE-WRITTEN.` per CBL-03.
No GPL/AGPL anywhere in the row (A8).

## Class 6 — Parse evidence (blocking): PASS (reproduced)

VERIFICATION.md cabol row records: command `dune exec cabol -- parse <artifact>`
(executed via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at `:198:36`.

My reproduction this session (from `/Users/angerman/Projects/zw3rk/cabol`, executable
`_build/install/default/bin/cabol` — a pre-existing Mach-O arm64 binary; no build run):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.cabol:198:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.cabol:198:36: Syntax error

 198 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?


 198 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

EXIT=1
```

Exit 1 and the first diagnostic line match VERIFICATION.md and the ask's expectation
exactly; the failure is on the locked `TAG 0` boundary line — the same pre-lock failure
mode as LOCK itself (sections/cabol.md A6 caveat: LOCK exits 1 `Unknown keyword '0'` at
`10:36`).

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (class 2 enumeration: LOCK-tagged LINKAGE with TAG/OPTIONAL/
POSIX-TIME-RANGE/OCCURS DYNAMIC, LD-C3 single-purpose TAG 1 boundary, qualified
VALIDATE forms, EVALUATE MATCHING, shipped probe CALL, `x""` empty literal — each cited
to LOCK, the Phase 8 authority, the style guide, the grammar, or a W1-accepted corpus
artifact). (b) The parse failure is reproduced and logged (above). No unsanctioned
construct contributes to the rejection; the artifact is not weakened to satisfy the
pre-lock route. → **accepted-pending-route**.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact → `01f033dd…` (matches ask pin).
2. `shasum -a 256` on the corpus source → `b5e1b0d1…` (matches ask pin, header, SOURCE.md).
3. Full reads: artifact (333 lines), corpus source (818 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK, FC05 ref.cabol, FC06
   ref.cabol, CU-040/CU-008 (partial)/CU-011 (grep)/CU-017 (grep) cabol precedents.
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic reproduced
   verbatim (class 6).
5. `git cat-file -t 2c2700dcc…` → commit; `git merge-base --is-ancestor 2c2700dcc… HEAD`
   → yes; `git log --oneline 2c2700dcc..HEAD -- src/` → 0 commits; `git status
   --porcelain` on the unit dir → empty.
6. `shasum -a 256` on the four style authorities → LOCK `e04afa5e…`, Phase 8 HTML
   `454ed2ab…`, rubric `cf881b7a…`, cabol.md `27ff76ce…` (all match the style guide's
   pins).
7. Compiler-source verification: `grep`/`sed` reads of `src/cps/transform.ml`
   (`:2610-2615, 2644-2648, 2672-2688` integer-literal index and probe definitions;
   `:3568` dispatch; 96-entry table grep → only mint-keyed probe is
   `value-of-mint-asset`).
8. Grammar checks: `docs/CABOL - Formal Grammar Specification.md:161-175,194-198`
   (condition/relational productions); `grep` of `src/parser/parser.mly:1871` (`VALIDATE
   TIME_RANGE IS BEFORE`); `docs/TIME_VALIDATION_GUIDE.md:71`.
9. Vendored scalus verification: read of `…/scalus/ea3f939bdc3b/…/v1/Contexts.scala:230-289`
   (isEntirelyAfter `:253-259`, isEntirelyBefore `:264-270`).
10. Phase 8 authority text extraction (tag-stripped): LD-C3 "One inline, tagged LINKAGE
    record", "SCRIPT-PURPOSE cannot accompany this linkage description", "Missing, extra,
    wrong-tag, and wrong-type shapes reject", "Any constructor, arity, field, or leaf
    mismatch rejects the validator atomically", "OPTIONAL is an independent CABOL data
    clause".
11. Precedent census: purpose-token census across all cabol campaign artifacts
    (`minting+spending` ×6 incl. W1-accepted CU-005/006/007; `spending+minting` ×2 =
    CU-008 + this artifact); `IS BEFORE` usage census across accepted W1 artifacts;
    CU-017 `USAGE DATA` binds; CU-011 purpose token `spending`; prior-review census for
    CU-008 (none: no dossier in `reviews/pilot-*`, `w1-r1/`, `w1-r2/`).
12. License verification: read of `…/cardano-templates/cbc86fc5d5a2/LICENSE` (MIT).
13. Fixed-column mechanical check: `awk`/`grep` — 198 col-7 `*` lines, no col-1 code
    lines, Area A discipline.

## What I did NOT check

- The other four languages' artifacts and VERIFICATION.md rows in this unit (sibling
  reviewers own those cells; I audited only the cabol cell and the unit-level companion
  prose touching cabol).
- Scalus's Data-derivation macro implementation (Constr tag = declaration order): relied
  on the artifact's documented declaration-order mapping plus the accepted same-family
  practice (CU-006/CU-008), not on a re-read of `ToDataMacros.scala`.
- Execution of compiled UPLC (no `pluc` run; not required by the rubric) and any compile
  beyond the pre-lock `parse` route (the locked-surface migration is pending; A6 covers
  this).
- The corpus catalogue's CC-0012 row metadata beyond the ask-provided fields and the
  source hash (row id/category taken from the ask; repo/path/pin/license/hash verified
  directly).
- Corpus code was never executed (read-only law); no `dune`/`make`/build command was run
  (the parse used the pre-existing `_build/install/default/bin/cabol` binary).

## Non-blocking observations (no artifact change required)

- **O-1 (companion correction, controller-side):** SOURCE.md `:26` — "the multipurpose
  purpose token follows the accepted CU-008 precedent for this exact source shape."
  CU-008 is a same-wave W2 sibling whose own review is pending in this round (no
  accepted verdict exists); the accepted precedent for a dual-purpose token on the
  TAG-1-only boundary is the W1 family (CU-005/CU-006/CU-007 cabol,
  `purpose: minting+spending`). Exact one-line correction: replace "the accepted CU-008
  precedent" with "the same-wave CU-008 disposition, continuing the accepted W1
  dual-purpose precedent (CU-006)". The artifact itself makes the citation correctly
  (banner `:46`, no status claim); LIMITATIONS cabol `:23` likewise says only "CU-008
  precedent".
- **O-2 (date-pattern note):** artifact banner/DATE-WRITTEN read 2026-09-24 while
  SOURCE.md's "Translation date" reads 2026-09-26. The same pattern holds wave-wide
  (CU-008: 2026-09-24 vs 2026-09-26; CU-040 W1: 2026-09-22 vs 2026-09-23) — banner date
  = lane authoring date, SOURCE.md date = controller assembly date. Internally
  consistent; no action.
