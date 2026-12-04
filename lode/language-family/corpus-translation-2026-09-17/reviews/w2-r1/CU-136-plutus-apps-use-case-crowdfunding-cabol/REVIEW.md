# Senior review (W2 round 1) — CU-136-plutus-apps-use-case-crowdfunding × cabol

**VERDICT: REVISE** — one repairable class-1 (fidelity) finding: the Collect arm's
upper validity fence is off by one millisecond (fail-open at the collection-window
edge) because the lane misread the source's `ValidityInterval.interval` as
closed-closed when the pinned module documents and implements it half-open
`[deadline, collectionDeadline)`. The exact correction is a one-word operator change
(`IS GREATER THAN` → `IS NOT LESS THAN`, the same-wave same-repo CU-138 spelling)
plus banner/LIMITATIONS text corrections (F-1, §1). Classes 2, 3, 5, 6 pass clean;
class 4 passes (the misstatement is a traceable misreading, not fabrication — every
checkable claim I re-ran is true). **a6_confirmed: true** (both limbs, §6): every
locked-surface form the artifact uses is authority-sanctioned (form-by-form
inventory, §2), and the pre-lock route rejection is reproduced and logged byte-for-byte.
The finding is semantic, not syntactic: the artifact must not be recorded accepted
(even accepted-pending-route) until F-1 is fixed; after the fix the A6 state is
accepted-pending-route, not plain accepted (the route still rejects the locked
surface — reproduced, §6).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.cabol`
  — 216 lines (`wc -l`), sha256 `d40b7f5ec2ba5a135b8a145590fe46b613366dd569b213f092ce3efb9e4fd4ce`
  (my `shasum -a 256` run) = the hash the ask records = `coverage.jsonl`
  CU-136/cabol `artifact_sha256`. `git status --porcelain` on the unit dir is empty;
  the artifact is committed at HEAD (`908fdbacc`, W2 authoring commit).
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs`
  — read **in full** this session (279 lines); sha256
  `1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45` (my run) =
  artifact header :6 = `SOURCE.md`:9 = `units.jsonl` CU-136 `source_sha256` = the
  ask's expected value.
- **Companions audited as claims, credited as none:** `SOURCE.md`, `LIMITATIONS.md`,
  `VERIFICATION.md` (hashes in SHA256SUMS). Bias control (plan §9): the translator's
  self-report is not in the repo and was not requested or reconstructed.

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max; review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md). Review executed **2026-09-26** (the ask's "date 2026-09-22" is the
  stale template pin; the session date is authoritative and recorded here).
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W2 review round 1
  (campaign plan T-21). Not the author lane; no prior review of this unit exists
  (`grep -i cu-136 corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` — no hits;
  250 log lines present).

## 1. Fidelity (blocking) — ONE finding

### F-1 (class 1, REVISE): Collect upper fence admits the collection-deadline millisecond the source excludes

**Source facts (verified in the pinned checkouts this session):**

- `Crowdfunding.hs:127` — `collectionRange cmp = ValidityInterval.interval
  (campaignDeadline cmp) (campaignCollectionDeadline cmp)`. The qualified import is
  `Ledger.Tx.Constraints.ValidityInterval` (`Crowdfunding.hs:64`), **not** plutus's
  `Ledger.Interval` (`Crowdfunding.hs:61`).
- Pinned `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs`
  (sha256 `6e95be23…f0c48`, my run): :53-54 "`ValidityInterval` is a half open
  interval. Closed (inclusive) on the bottom, open (exclusive) on the top"; :67-70
  "`interval a b` … In math. notation: [a,b)"; :105 `toUpperBound (Just v) =
  UpperBound (Finite v) False` (the converted plutus upper bound is **open**); :100
  `toLowerBound (Just v) = LowerBound (Finite v) True` (closed bottom).
- `Crowdfunding.hs:158` — the on-chain Collect test is
  `ValidityInterval.toPlutusInterval (collectionRange campaign) `Interval.contains`
  V2.txInfoValidRange txinfo`.
- Pinned `plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs` (IntersectMBO/plutus
  `c3077e3665ff`, sha256 `9e3da7bc…b69b35`, my run): :410 `contains (Interval l1 h1)
  (Interval l2 h2) = l1 <= l2 && h2 <= h1`; :261-263 `Ord (UpperBound)` compares via
  `inclusiveUpperBound`; :178 `inclusiveUpperBound (UpperBound (Finite x) False) =
  Finite $ pred x`.
- Therefore the source's Collect upper leg accepts iff the tx validity range's last
  contained millisecond ≤ `collectionDeadline − 1`. The collection window is
  `[campaignDeadline, collectionDeadline)`; `refundRange = ValidityInterval.from
  (campaignCollectionDeadline cmp)` (`Crowdfunding.hs:132`; ValidityInterval.hs:72-76
  `[a,+∞]`) owns ms `collectionDeadline` itself. The two windows partition the
  timeline at `collectionDeadline` with no overlap.

**Artifact:** `:195-199` — `CALL "tx-valid-to" RETURNING WS-VALID-TO` /
`MOVE COLLECTION-DEADLINE TO WS-COLLECT-DDL` / `IF WS-VALID-TO IS GREATER THAN
WS-COLLECT-DDL REJECT …`. `tx-valid-to` returns the closure-adjusted effective upper
bound (closed u → u, open u → u−1; substrate `src/cps/transform_v3_helpers.ml`:2099-2120
doc comment, read this session). The guard accepts iff effective upper ≤
`collectionDeadline`. A Collect spend whose validity range's last contained
millisecond is exactly `collectionDeadline` (e.g. closed upper bound at
`collectionDeadline`, or open at `collectionDeadline + 1`), signed by the owner, is
**accepted by the artifact and rejected by the source** — a one-millisecond
fail-open exactly at the boundary that separates collection from refund eligibility
(at that millisecond the source gives the contributor's Refund arm exclusive
rights; the artifact admits both arms).

**Recording status:** not only unrecorded — affirmatively denied. The banner claims
the source interval is "closed at both ends" (:31-33) and that the probe comparison
is "decision-exact" (:66-67); LIMITATIONS.md cabol bullet (:23) repeats
"decision-exact … spelling note, not a verdict change", and the net-relation bullet
(:25) claims "neither weaker nor stronger" — currently false on the Collect arm.

**Root cause (traceable, honest):** the lane conflated plutus's own
`Interval.interval` — which **is** closed-closed `[a,b]`
(`PlutusLedgerApi/V1/Interval.hs`:341-344) — with plutus-apps'
`ValidityInterval.interval` `[a,b)`. The same misreading appears in all four
sibling languages' LIMITATIONS for this unit (karda even pins `Interval.hs:341-345`
for "closed bounds"); in the siblings the upper fence was judged inexpressible so
the error stayed descriptive, but in cabol the exact spelling exists and the error
landed in the operator. Sibling cells are their own reviews' scope; the controller
reconciles per unit.

**Exact corrections for the revise lane:**

1. Artifact :197 — `IF WS-VALID-TO IS GREATER THAN WS-COLLECT-DDL` → `IF WS-VALID-TO
   IS NOT LESS THAN WS-COLLECT-DDL`. Sanction: GRAMMAR (`docs/CABOL - Formal Grammar
   Specification.md`:172 `IS [NOT] LESS THAN`); same-wave same-repo precedent
   `CU-138-plutus-apps-use-case-escrow.cabol`:260 (`IS NOT LESS THAN` over
   `tx-valid-to` for the same `ValidityInterval` strict-top semantics; its banner
   :62-76 pins the identical inclusive-endpoint reading at the same plutus
   checkout). Accept iff effective upper < collectionDeadline ⇔ ≤ cd−1 — decision-exact.
2. Banner :31-33 — replace "Interval.interval campaignDeadline
   campaignCollectionDeadline (125-127, closed at both ends)" with the half-open
   reading: `ValidityInterval.interval` `[deadline, collectionDeadline)`, open top
   via `toUpperBound` (ValidityInterval.hs:53-54, 67-70, 105; contains via
   inclusiveUpperBound, Interval.hs:410, 261-263, 178).
3. Banner :64-69 and the VALIDATE-COLLECTION comment :187-190 — replace "closed
   upper end"/"decision-exact" phrasing with the half-open top and the strict
   reject guard.
4. LIMITATIONS.md cabol :23 — re-describe the fence as strict-top via
   `IS NOT LESS THAN` (after the fix it is decision-exact for finite bounds; the
   PosInf probe-error sentence stands — substrate-verified, §2 inventory).
5. LIMITATIONS.md cabol :25 — after correction 1 the "neither weaker nor stronger"
   sentence becomes true; re-state it as resting on the corrected fence, and record
   the round-1 1-ms corner as corrected.

### Verified exact (no findings)

- **Redeemer dispatch:** `CampaignAction = Collect | Refund` (`Crowdfunding.hs:99`),
  `unstableMakeIsData` (:101) tags in declaration order → Constr 0 Collect /
  Constr 1 Refund; artifact :167-176 `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 ()
  / WHEN CONSTR 1 () / WHEN OTHER REJECT`. Source's case is total over two
  constructors; any other redeemer shape fails the untyped decode — matched by
  WHEN OTHER REJECT.
- **Refund lower fence — decision-exact:** source requires
  `inclusiveLowerBound(txLower) ≥ collectionDeadline` (Interval.hs:410, 277-279,
  226-232; closed b→b, open b→b+1); artifact :211-212 `VALIDATE TIME-RANGE …
  IS AT OR AFTER COLLECTION-DEADLINE` is the locked verb with exactly the
  effective-lower-bound semantics (phase8-action-ledger.json:68, LD-C3 acceptance
  rule: "IS AT OR AFTER requires the validity interval to start at or after the
  deadline … infinite or malformed lower bounds reject"). PosInf upper on the
  refund tx: source `h2 ≤ PosInf` always true; artifact checks no upper bound on
  that arm — correct.
- **Collect lower fence — decision-exact:** same verb against `CAMPAIGN-DEADLINE`
  (:193-194); source's closed lower bound at `campaignDeadline` ⇒
  `effective lower ≥ deadline` both sides.
- **Signature legs:** source `txSignedBy` owner (:160) / contributor (:152);
  artifact `VALIDATE SIGNATURE OF CAMPAIGN-OWNER …` (:200-201) / `… CONTRIBUTOR …`
  (:213-214) — phase8 pins VALIDATE SIGNATURE as signatory-list membership
  (ledger :68). Exact.
- **Datum-required guard:** source's `mkUntypedValidator` decode fails on missing
  datum; artifact :162/:179 `IF CROWDFUND-DATUM IS NOT OMITTED … ELSE REJECT
  BECAUSE "SPENDING DATUM IS REQUIRED"` (LOCK:47,54 shape).
- **Validator parameter relocation:** `Campaign` is a `makeLift` parameter applied
  client-side, part of the script address (`Crowdfunding.hs:93,139-142`, doc
  :163-169); the locked surface has no validator-parameter construct, so CBL-30(3)'s
  default relocation into the spending datum applies, and it is disclosed in both
  the banner (:40-55) and LIMITATIONS (:20-21) as an instance/trust-model change
  (one shared script address; campaign selection moves to output-datum
  configuration). The redesigned datum `Constr 0 [contributor, deadline,
  collectionDeadline, owner]` matches LINKAGE :146-152 field-for-field. The banner's
  net-relation sentence is correctly conditioned ("given a datum that records the
  intended campaign").
- **Off-chain exclusion:** contribute/scheduleCollection endpoints and tx assembly
  (:188-254, incl. client `lessThan` window :208), `theCampaign` (:192-197),
  emulator traces (:258-279) — no on-chain expression; disclosed in banner :71-79
  and LIMITATIONS :22. Correct: contributions pay **to** the script and never run
  the spending validator.
- All banner line citations I spot-checked against the source are accurate
  (mkValidator 170-175, validRefund 146-152, validCollection 154-160, Campaign
  83-91, datum type 137, ranges 125-132).

## 2. Surface legality (blocking) — no findings

Form-by-form sanction inventory (authorities: LOCK = `test/family/locked_fc01/family_vesting_claim.cabol`,
sha256 `e04afa5e…` re-verified this session, = style-guide pin; Phase 8 =
`PHASE8-DESIGN-ACTIONS.html` sha256 `454ed2ab…f9bf4` re-verified, = style-guide pin;
`phase8-action-ledger.json`:68 LD-C3 acceptance rule quoted below; style guide
`sections/cabol.md`):

- Four divisions in fixed order + `END CONTRACT CU-136-CROWDFUNDING.` matching
  `CONTRACT-ID.` (CBL-01; LOCK:1-5,55). Columns: every division/paragraph header at
  col 8 (my `grep -nE "^( {7})[A-Z]"` — lines 89-216), 140 full-line comments with
  `*` at col 7 and zero malformed variants, zero tabs (`awk 'index($0,"\t")'`).
  Three banner lines >72 cols (:5, :6, :12 — commit/sha256/reviewer) — accepted
  campaign practice (CU-005 banner; CU-041 round-2 precedent; CU-047 same-wave note).
- No `SCRIPT-PURPOSE.` + `TAG 1` on SPENDING-INFO (:136) — exactly the LD-C3 rule
  ("TAG 1 on SPENDING-INFO is the one purpose declaration … SCRIPT-PURPOSE cannot
  accompany this linkage description"; CBL-04). Purpose is in the banner (:8).
- Locked LINKAGE: `USAGE DATA TAG n` positional declaration, all sixteen V3 TxInfo
  positions in order with seven post-signatory FILLERs (:110-129, byte-shaped after
  LOCK:10-29 — LD-C3's verbatim normative extract), typed usages `PAYMENT-KEY-HASH`
  `PIC X(28)`, `POSIX-TIME-RANGE`, `POSIX-TIME`, `BYTE-STRING PIC X(32)`,
  `INTEGER`, `OPTIONAL`, `OCCURS DYNAMIC` (CBL-09/CBL-22; LOCK:19-43). SpendingScript
  = TAG 1 with TxOutRef TAG 0 leaves (:136-139; LOCK:34-37). Datum `USAGE DATA TAG 0
  OPTIONAL` (:146; LOCK:40).
- `EVALUATE MATCHING REDEEMER` over a raw `USAGE DATA` redeemer (:133) with empty
  bind lists `WHEN CONSTR 0 ()` — the accepted CU-005 spelling (`CU-005…cabol`:95,
  :118-119, r1 ACCEPT; also CU-006/008/105/204/205/047/138 in-corpus). CBL-15 shape
  with WHEN OTHER + distinct REJECT literal (CBL-07/CBL-14). Substrate lowering
  (`src/cps/transform.ml`:3893-3912, read this session) dispatches on the Constr
  tag via PUnConstrData; empty binds assert no fields — arity-blindness on extra
  fields is a property of the sanctioned idiom shared by every accepted user
  (CU-005 first), recorded here as an observation, not a finding.
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER <field> OF
  <datum>` (:193-194, :211-212) — LOCK:50-51 qualified form (CBL-18); the range
  field is named `TIME-RANGE` (:119) per CBL-18. Helper reading pinned by the
  helper (CBL-27 discipline) and here verified against the pinned plutus source
  (§1): the inclusive family is correct for `ValidityInterval.from` /
  `ValidityInterval.interval`'s closed bottom.
- `CALL "tx-valid-to" RETURNING WS-VALID-TO` (:195) — substrate probe registry
  `src/cps/transform.ml`:3572 + semantics doc `src/cps/transform_v3_helpers.ml`:2099-2120
  (closure-adjusted; errors on PosInf — matching the banner's claim and the source's
  containment failure on PosInf). Corpus idiom: CU-089 (W1, accepted) :164,
  CU-135 :312, CU-138 :259.
- `MOVE COLLECTION-DEADLINE TO WS-COLLECT-DDL` (:196) — GRAMMAR:140
  `MOVE <operand> TO <identifier>`; unqualified nested-datum-field operand follows
  accepted CU-040:388 (`MOVE WAIT-TIME TO WS-DEADLINE`, WAIT-TIME a datum field,
  CU-040 W1 accepted). POSIX-TIME → S9(18) COMP-5 receiver mix likewise attested
  (CU-040).
- Word relationals `IS GREATER THAN` (:197), `IS NOT OMITTED` (:162) — CBL-13;
  legal forms (the operator's *choice* is the §1 finding, not its legality).
- `PERFORM VALIDATE-COLLECTION` / `PERFORM VALIDATE-REFUND` (:170/:173) — CBL-16
  paragraph PERFORM (FC03:61). Paragraphs named, verb-shaped (CBL-06/CBL-20).
- WS scratch `WS-VALID-TO`/`WS-COLLECT-DDL` `PIC S9(18) USAGE COMP-5 VALUE 0`
  (:104-106) — CBL-21/CBL-22 (FC03:25-27,45).
- Single self-contained file; no COPY/imports/embedded UPLC/host syntax (CBL-24;
  my foreign-token sweep `== != && || { } switch while for import COPY txInfo.
  datum. ctx. PROGRAM-ID REMARKS SCRIPT-PURPOSE FILE/TRANSACTION SECTION GO TO
  STOP RUN` — zero non-comment hits).
- Route behavior not credited as legality (A6): the base-commit route speaks the
  pre-lock surface (`src/parser/parser.mly`:1869-1873 knows only `IS AFTER`/`IS
  BEFORE`; no `USAGE DATA TAG`), so the locked forms must reject — reproduced, §6.

## 3. Idiomaticity (quality) — no findings

Reads as LOCK extended with the FC05 dispatch: numbered policy comments (CBL-23,
FC04 register), banner documenting redeemer Constr tags and datum shape
(CBL-03/CBL-15, FC05:6-32 register), qualified `OF` access throughout (CBL-12;
zero host-language paths), `TIME-RANGE` naming (CBL-18), distinct REJECT reason
literals per branch (CBL-07), single-sentence paragraphs with terminal periods
matching LOCK:47-55 and FC05:68-88, WS-to-WS comparison staging (CU-040 idiom).
Nothing non-idiomatic-but-legal to rewrite beyond F-1's operator.

## 4. Honesty (blocking) — passes; the F-1 misstatement is error, not fabrication

- Every checkable companion claim I re-ran is true: source sha256 (my run, matches
  pin), parse exit + diagnostic (reproduced, §6), LOCK/AUTH hashes (match
  style-guide pins), precedence claims (CU-089/CU-112/CU-135/CU-040/CU-138/CU-154
  exist with the cited shapes; CU-112 r1-ACCEPTED with `IS AT OR AFTER` per CBL-27).
- The "closed at both ends"/"decision-exact" claims (F-1) are wrong, but traceably
  so: plutus's own `Interval.interval` is closed-closed (Interval.hs:341-344 — the
  very lines the karda sibling pinned), and the lane's confusion with
  `ValidityInterval.interval` `[a,b)` is an understandable qualified-import
  misreading, openly reasoned in the banner. The lane separately disclosed its
  genuine uncertainties (NegInf corner, MOVE operand resolution) — diligence, not
  concealment. F-1 is corrected as fidelity (§1), not dishonesty.
- LIMITATIONS.md exists and is detailed (A10). Its NegInf entry (:24) is
  over-cautious, not overstated: phase8 (ledger :68) actually pins "infinite or
  malformed lower bounds reject" for IS AT OR AFTER, so that corner is pinned
  reject, not "unpinned … potential fail-open". Optional tidy-up for the revise
  lane; harmless as written (a recorded limitation that is stricter than reality
  never weakens the artifact).

## 5. License/provenance (blocking) — passes

Header carries all A1 fields (:1-12): unit-id, corpus-row CC-0136, repo
IntersectMBO/plutus-apps, pin dbafa0ff…, path, source sha256 (verified), license
Apache-2.0 (verified against the pinned checkout's `LICENSE` — "Apache License
Version 2.0"), purpose spending, base commit 2c2700dcc…, date, lane, reviewer
`queued` — correct for round 1 (no prior CU-136 entries in review-log.jsonl).
`SOURCE.md` fields match `units.jsonl` CU-136 row-for-row. Observations, not
findings: (a) header lane token `w2-cu-0136-cabol` vs coverage.jsonl's
`w2-cu-136-cabol` — the zero-padded header token is the campaign-wide authoring
convention with accepted precedent (CU-005 `pilot-cu-0005-cabol`, CU-154
`w1-cu-0154-cabol`; all five CU-136 siblings carry `w2-cu-0136-*`); (b) header
date `2026-09-24` vs SOURCE.md `2026-09-26` — ask-token convention (CU-047 note).
Also observed: `units.jsonl`'s catalogue *note* for CC-0136 describes
"Track/Collect/Refund actions over a contribution Map<pkh,Integer>" — that does
not match the pinned source (`Collect | Refund`, `PaymentPubKeyHash` datum); the
artifact correctly follows the pinned source, not the stale catalogue note (the
note itself says "Legacy PAB-era note"). No reviewer action; flagged for the
controller's catalogue hygiene.

## 6. Parse evidence (blocking) — passes; A6 both limbs confirmed

- VERIFICATION.md cabol entry (:18-21) records command
  `dune exec cabol -- parse <artifact>` (via `_build/install/default/bin/cabol`),
  exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line
  `…cabol:110:36: …cabol:110:36: Syntax error` with the caret excerpt.
- My reproduction (this session, from `/Users/angerman/Projects/zw3rk/cabol`):
  `_build/install/default/bin/cabol parse
  examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.cabol`
  → **exit 1**, first diagnostic line byte-identical
  (`…:110:36: …:110:36: Syntax error`), same caret on `01 SCRIPT-CONTEXT USAGE
  DATA TAG 0.`, followed by `Error: Unknown keyword '0'` — the exact LOCK failure
  signature (style-guide A6: LOCK fails at 10:36 with `Unknown keyword '0'`). The
  recorded evidence is truthful.
- A6 limb (a): every locked-surface form is authority-sanctioned — §2 inventory.
  A6 limb (b): parse failure reproduced and logged — this section. **a6_confirmed:
  true.** After F-1 is fixed, the correct coverage state is accepted-pending-route
  (the route still rejects the locked surface); never weaken the artifact to the
  pre-lock route (rubric §5).

## Checks run (this session, all from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256` on the artifact → `d40b7f5e…d4ce` = ask = coverage.jsonl.
2. `shasum -a 256` on the pinned corpus source `Crowdfunding.hs` → `1854906d…2e45`
   = ask = artifact header :6 = SOURCE.md :9 = units.jsonl.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic at
   110:36 (byte-identical first line to VERIFICATION.md's record).
4. `shasum -a 256` on LOCK (`e04afa5e…79e3c`) and PHASE8 (`454ed2ab…f9bf4`) —
   both match the style-guide pins.
5. Full reads: artifact (216 lines), source (279 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK, FC05 ref.cabol
   (relevant ranges), phase8-action-ledger.json LD-C3 entry (:68).
6. Pinned-module reads (corpus, read-only): `ValidityInterval.hs` :50-110
   (half-open doc :53-54; interval [a,b) :67-70; toLowerBound closed :100;
   toUpperBound open :105; toPlutusInterval :110) and plutus
   `PlutusLedgerApi/V1/Interval.hs` (contains :410; UpperBound/LowerBound Ord via
   inclusive endpoints :261-263/:277-279; inclusiveUpperBound pred :178;
   inclusiveLowerBound succ :230; closed-closed `interval` :341-344).
7. Substrate reads (read-only): `src/cps/transform.ml`:3572 (tx-valid-to registry),
   :2690-2716 (probe doc), :3893-3960 (EVALUATE MATCHING lowering);
   `src/cps/transform_v3_helpers.ml`:2099-2136 (closure-adjusted effective
   endpoints; PosInf/NegInf error); `src/cps/transform_validate.ml`:40-75
   (effective-endpoint rule documented as the Plutus bound comparisons);
   `src/parser/parser.mly`:1869-1873 (pre-lock route knows only IS AFTER/IS
   BEFORE).
8. Ledger reads (read-only, no writes): coverage.jsonl CU-136 rows (all five
   languages; cabol sha256 + diagnostic match); review-log.jsonl `grep -i cu-136`
   → no prior reviews; units.jsonl CU-136 row (all pinned fields match SOURCE.md).
9. Structural greps on the artifact: zero tabs; Area A headers col 8; 140 col-7
   comment lines, zero malformed; 3 banner lines >72 cols (:5,:6,:12); foreign-token
   sweep zero non-comment hits.
10. Precedent verifications: CU-005 (r1 ACCEPT) redeemer dispatch shape
    (:95,:118-119); CU-040:388 unqualified MOVE of a datum field; CU-089:164 /
    CU-135:312 / CU-138:259-260 tx-valid-to idiom incl. `IS NOT LESS THAN`;
    GRAMMAR:140 (MOVE), :172-175 (`IS [NOT] LESS THAN` family).
11. License: pinned checkout `LICENSE` head — "Apache License, Version 2.0".
12. `git status --porcelain` on the unit dir — clean; artifact committed at
    `908fdbacc`.

## What I did NOT check

- No builds (`dune build`/`make` forbidden and not run); no corpus code executed
  (corpus reads were file reads only). The pre-lock parser binary used in check 3
  is the installed one (`_build/install/default/bin/cabol`, symlink to
  `src/cabal.exe` build of 2026-09-14); it reported no missing/stale executable.
- I did not execute the compiled UPLC (no compile route exists for the locked
  surface at the base commit); semantic claims are derived from the pinned
  Haskell sources and the substrate's documented lowering, cited above.
- Sibling languages' artifacts (.abas/.clog/.karda/.pascard) were read only as
  context for unit-level consistency (their reviews are separate dossiers).
- The `reviewer:` header token's future controller fill (A11/A12) is controller
  scope.

## Findings summary

- **F-1 (class 1, REVISE):** Collect upper fence off by one millisecond (fail-open
  at the window top); source window is half-open `[deadline, collectionDeadline)`;
  fix = `IS GREATER THAN` → `IS NOT LESS THAN` at artifact :197 + banner/LIMITATIONS
  text corrections (§1 corrections 1-5). Optional tidy: LIMITATIONS :24 NegInf
  corner is pinned-reject per phase8, not unpinned (§4).
- Observations (non-blocking): redeemer empty-bind arity-blindness is the
  sanctioned accepted idiom (§2); lane-token zero-padding and date-token
  conventions per accepted precedent (§5); stale catalogue note in units.jsonl for
  CC-0136 (§5, controller hygiene).
