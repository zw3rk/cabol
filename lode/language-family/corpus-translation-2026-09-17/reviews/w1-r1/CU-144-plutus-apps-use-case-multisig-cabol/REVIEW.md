# REVIEW — CU-144-plutus-apps-use-case-multisig x cabol

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.cabol`
- Artifact sha256: `f023ffe325514f73ee069309d1f14fd9214a7d2c87cb6056497f5d5371ee18c2` — matches the ask's pin and `coverage.jsonl` `artifact_sha256` for this cell; re-verified this session with `shasum -a 256`. Committed in `6697c680e` (W1 authoring); `git status --porcelain` on the unit directory is clean — the reviewed bytes are the committed bytes.
- Corpus row: CC-0144 (plutus-apps use case — MultiSig), category `Multisig wallet`, license Apache-2.0 (`units.jsonl` row read this session: `contract_id: "CC-0144"`, `row_number: 144`, `"license": "Apache-2.0"`, `"wave": "W1"`).
- Source of record: `IntersectMBO/plutus-apps` @ `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, `plutus-use-cases/src/Plutus/Contracts/MultiSig.hs`, sha256 `648c2e67a617b7e153e2e85a0e3f8e3cac050aafe740f33f22ba5d5e1bbaf3a6` — **verified this session** with `shasum -a 256` against the local corpus snapshot and **read in full** (101 lines).
- Campaign: corpus-idiomatic W1 review round 1 (T-14/T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git cat-file -t` → `commit`; `git log -1` → 2026-09-18 "review(stage0): accept finite R4 exit correction").

Zero blocking findings in all six rubric classes. Four non-blocking observations (OB-1..OB-4,
controller-side tokens and environment notes) plus two adjudications the lane explicitly queued
for the reviewer (§7) are listed below; none requires an artifact change, and per rubric §2
ACCEPT stands ("the artifact stands as-is"). Disposition of the wave-wide lane/date token
mismatch follows the already-adjudicated campaign precedent: pilot-t17 **S-9** (REVIEW.md:424-427,
read this session) and **STATUS.md item 2** ("reconcile once at the wave integration gate", read
this session), matching the concurrent round-1 sibling reviews (e.g.
`reviews/w1-r1/CU-030-…-cabol/REVIEW.md` OB-1/OB-2, ACCEPT / a6 true).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh
- Date: 2026-09-22 (per the review-dispatch pin; this session executed 2026-09-23 host-local)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (plan T-14/T-21)
- Reviewer lane: `reviewer cu-144 x cabol`. Reviewer is not the author lane (`w1-cc-0144-cabol`,
  artifact header line 11 / `AUTHOR. "W1-CC-0144-CABOL".` line 50).
- Bias control (plan §9): the translator's self-report is not in the repo (unit directory holds
  only the five language artifacts + SOURCE.md/LIMITATIONS.md/VERIFICATION.md — `ls` this session)
  and was not requested or reconstructed. SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as
  controller-assembled claims, audited against reality (§5), and credited as nothing else.

## 1. Class 1 — Fidelity (blocking): PASS

Source policy (read in full; all line refs are `MultiSig.hs`):

- `validate :: MultiSig -> () -> () -> V2.ScriptContext -> Bool` (:62) — a V2 **spending**
  validator (`Scripts.ValidatorTypes` instance :67-69 with `RedeemerType = ()`, `DatumType = ()`;
  `typedValidator` via `V2.mkTypedValidatorParam` :71-76; `lock` pays to the script :83, `unlock`
  spends script UTxOs :95). Purpose in the artifact: `* purpose: spending` (header line 8) plus
  the locked `TAG 1` SPENDING-INFO declaration (line 87). **Purpose never swapped (A9).**
- The one policy leg (:63-65): `present = length (filter (V2.txSignedBy (V2.scriptContextTxInfo p)
  . unPaymentPubKeyHash) signatories)`; accept iff `present >= minNumSignatures`; failure trace
  `traceIfFalse "not enough signatures"`.

Artifact trace (line refs are the artifact):

| Source element | Artifact rendering | Status |
|---|---|---|
| `signatories` (validator param, makeLift :56) | `04 MULTISIG-SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS 5 TIMES.` (:94-96) inside the spending datum | relocated, disclosed (banner item 1 :26-33; LIMITATIONS cabol entry 1) — CBL-30(3) default |
| `minNumSignatures` (validator param) | `04 MIN-NUM-SIGNATURES USAGE INTEGER.` (:97) | relocated, same disclosure |
| `txSignedBy (scriptContextTxInfo p)` membership | `IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS MULTISIG-SIGNATORY(WS-IDX)` (:123-124) against the locked TxInfo signatory table (:75-77) | canonical N-of-M pattern (CBL-17 parenthetical; FC03:52-57) |
| `length (filter …)` count | counted `PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 5` + `ADD 1 TO WS-PRESENT` (:121-127) | FC03 canonical bound; cap disclosed (banner item 2 :34-40; LIMITATIONS entry 2) |
| `present >= minNumSignatures` | `IF WS-PRESENT IS LESS THAN MIN-NUM-SIGNATURES` → REJECT, else ACCEPT (:133-136) | same predicate, inverted-guard spelling identical to FC03:64-67 |
| `traceIfFalse "not enough signatures"` | `REJECT BECAUSE "not enough signatures"` (:134) | source message preserved verbatim |
| datum `()` / redeemer `()` carry no policy | datum now carries relocated params; `02 REDEEMER USAGE DATA.` (:85) opaque and unreferenced | boundary-shape change disclosed (LIMITATIONS entry 4) |
| no time check in source | `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (:74) kept from the locked anchor, unreferenced | disclosed (banner item 4; LIMITATIONS entry 6) |
| off-chain `lock`/`unlock` endpoints (:80-100) | not translated | disclosed (banner item 3; LIMITATIONS entry 3) — Contract-monad tx assembly, no on-chain policy |
| doc comment "should not exceed length signatories" (:52) | not enforced | correctly not strengthened: it is a haddock comment, not on-chain policy, even in the source (verified :46-53, :61-65); LIMITATIONS entry 5 says exactly this (A2 no-strengthening) |

Semantic edges checked: (a) source counts the signatories list *with multiplicity*; the artifact
counts datum slots, so a duplicated configured pkh counts twice in both — equivalent. (b) The
`MULTISIG-DATUM IS NOT OMITTED` guard (:109-114) adds a Nothing-datum rejection the source
cannot have (its datum is unit): this is the forced fail-closed boundary of the disclosed
CBL-30(3) relocation, spelled exactly as LOCK:47-55, and LIMITATIONS entry 4 discloses it.
(c) The >5-signatory cap: configurations beyond 5 are unrepresentable; for representable
configurations the count is exact (padding-slot decoding is compiler-defined and honestly
flagged as unverifiable-without-a-build in LIMITATIONS "lane uncertainties"). The LIMITATIONS
net-acceptance sentence required by CBL-28 is present and correct in direction ("accepted set is
a subset of the source's (fail-closed direction) for >5-signer instances, neither weaker nor
stronger for <=5-signer instances"). No silent simplification found; nothing policy-bearing is
missing from the artifact-or-LIMITATIONS trace.

## 2. Class 2 — Surface legality (blocking): PASS

Form-by-form against the authorities (LOCK = `test/family/locked_fc01/family_vesting_claim.cabol`,
sha256 `e04afa5e…` re-verified this session against the style-guide pin; SG =
`sections/cabol.md`; P8 = `PHASE8-DESIGN-ACTIONS.html`, sha256 prefix `454ed2ab…` re-verified):

- Four divisions in fixed order (:48, :53, :57, :99) closed by `END CONTRACT CU-144-MULTISIG.`
  (:138) matching `CONTRACT-ID.` (:49) — CBL-01. No `SCRIPT-PURPOSE.` sentence anywhere (grep):
  correct on the locked tagged LINKAGE per CBL-04 correction and the P8 LD-C3 quote located this
  session ("SCRIPT-PURPOSE cannot accompany this linkage description"); purpose stated in the
  banner + `TAG 1` instead.
- Fixed columns: 0 tab characters; no non-comment line starts left of column 7; division/paragraph
  names in Area A (col 8); full-line comments exactly `      *` (mechanical checks this session:
  `grep -c $'\t'` → 0; awk first-non-space scan → no violations; col-7 asterisk scan → 0 bad) —
  CBL-02/CBL-23.
- LINKAGE (:65-97) is a **verbatim mirror of LOCK:10-43** — all sixteen TxInfo positions with
  `FILLER USAGE DATA. *>` skips, `03 TIME-RANGE USAGE POSIX-TIME-RANGE.`, `03 SIGNATORY PIC X(28)
  USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.`, `02 REDEEMER USAGE DATA.`, `SPENDING-INFO USAGE DATA
  TAG 1` with `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE INTEGER` — CBL-09; no
  renumbering, no dropped positions; LD-C3 "one inline, tagged LINKAGE record with ordered
  positional fields" (P8/ledger text read this session).
- Datum block `03 MULTISIG-DATUM USAGE DATA TAG 0 OPTIONAL.` (:93) = LOCK:40 form;
  `04 MULTISIG-SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS 5 TIMES.` (:94-96) = accepted
  CU-032:105-107 form verbatim; `04 MIN-NUM-SIGNATURES USAGE INTEGER.` (:97) = accepted
  CU-032:108 form (both pilot-r1 ACCEPT, a6 true — review-log rows read this session).
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:99) = LOCK:45 / CBL-06. `IF … IS NOT OMITTED …
  ELSE REJECT BECAUSE … END-IF.` (:109-114) = LOCK:47-55 / CBL-13. Argumentless `PERFORM
  <paragraph>` (:110-111) = CU-032:117-118 / CBL-16 (no parameterized subroutines — CBL-25).
  `PERFORM VARYING … FROM 1 BY 1 UNTIL WS-IDX > 5` (:121-122) = CBL-16's DO citation verbatim
  (FC03:52-53). `ADD 1 TO WS-PRESENT` (:125) = FC03:55. Word relational `IS LESS THAN` (:133) =
  CBL-13/FC03:64 with a datum-field RHS as FC03:64 itself does. `REJECT BECAUSE "<literal>"` +
  terminal `ACCEPT.` (:134-136) = CBL-07/FC03:65-67; lowercase reason literal attested (FC05
  "datum shape not recognised", CBL-15 citation). `WS-`-prefixed WORKING-STORAGE scratch identical
  to FC03:25-27 (CBL-21); LINKAGE holds only boundary items.
- No invented syntax, no host-language paths in code (Haskell identifiers appear only inside `*`
  comments as source citations — the accepted CU-041/CU-032 practice; CBL-12 binds code, not
  traceability comments). Single self-contained file, no COPY/imports/embedded UPLC (CBL-24, A7).
- **Qualified CONTAINS combination (lane-queued item): CONFIRMED sanctioned** — see §7.1.

Route behavior was not used as the legality test (ask; SG A6 caveat): the artifact uses locked
forms and exits nonzero on the pre-lock route, which is the expected, recorded evidence posture.

## 3. Class 3 — Idiomaticity (quality): PASS

Reads as the FC03/CU-032 canonical N-of-M family: numbered policy-step comments before each
paragraph (CBL-23 DO pattern, FC04:49-70 style), banner documenting the datum shape (CBL-03 long
form FC05:6-32 style), verb-noun paragraphs (`AUTHORIZE-SPEND`, `COUNT-PRESENT-SIGNATURES`,
`CHECK-THRESHOLD` — CBL-20), threshold check split into its own PERFORMed paragraph exactly as
FC03:61-67, and the source's own trace string as the reject literal (better traceability than
FC03's paraphrase). `CONTRACT-ID. CU-144-MULTISIG.` derives from the unit id per CBL-20 (same
shape as accepted `CU-032-SIMPLE-WALLET`). No non-idiomatic-but-legal constructs found; no
rewrite suggestions required.

## 4. Class 4 — Honesty (blocking): PASS

Every testable companion claim was audited (§5); none is overstated, no limitation is missing,
no verification data is fabricated. The LIMITATIONS cabol section states the CBL-28
net-acceptance-relation sentence, discloses the relocation as an instance/trust-model change,
and flags its own unverifiable points (padding-slot decoding, route posture) rather than
claiming them. The lane's precedent line-number citations were checked and are exact
(CU-032:127-132 counted loop; CU-041:78-79 qualified CONTAINS — both verified this session).

## 5. Companion-claim audit (SOURCE.md / LIMITATIONS.md / VERIFICATION.md — credited as claims, verified as facts)

- SOURCE.md cabol section: row/repo/pin/path/sha256/license match `units.jsonl` and
  `catalogue-map.jsonl` (both read this session) and my own `shasum` of the local source file;
  "Purpose (source): spending" is true (:62-76, :83, :95); "Provenance verified by lane: yes" is
  consistent with reality (my independent hash check agrees). Header data complete per A1: unit-id,
  corpus-row, repo, pin, path, sha256, license, purpose, base-commit, date, lane, reviewer
  (artifact :1-12). License Apache-2.0 — A8 clean (no GPL/AGPL decision needed).
- LIMITATIONS.md cabol entries 1-6: each verified against source and artifact as traced in §1
  (relocation, OCCURS-5 cap + net relation, off-chain endpoints, unit datum/redeemer, the
  doc-comment non-check, unreferenced TIME-RANGE). "Lane uncertainties" claims verified: parse not
  run by the lane is consistent with VERIFICATION.md being controller-run; CU-032/CU-148/CU-041
  accepted-pending-route posture confirmed via review-log (`pilot-r1-CU-148-…-cabol ACCEPT True`,
  `t17-r3-CU-041-cabol ACCEPT True`, `pilot-r1-CU-032-…-cabol ACCEPT True` — rows read this
  session); the "no single accepted artifact exhibits the exact combination" statement is true
  and correctly queued for reviewer confirmation (§7.1).
- VERIFICATION.md cabol section: command `dune exec cabol -- parse <artifact>` (executed via
  `_build/install/default/bin/cabol`), exit 1, state `parse-rejected-route-prelock`, first
  diagnostic line `…cabol:65:36: …cabol:65:36: Syntax error` — **reproduced byte-identically**
  (§6). `coverage.jsonl` row for this cell records the same exit/diagnostic/state/`artifact_sha256`
  (row read this session). No fake data anywhere.
- Header `reviewer:` token reads `queued (a senior review is pending; you never self-accept)`
  (:12) — correct for round 1 per CBL-30(1) and the ask (no reviewer id self-filled; the
  parenthetical is verbatim the accepted CU-032/CU-029 header convention).

## 6. Class 6 — Parse evidence (blocking): PASS; A6 confirmed

Run this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.cabol
examples/…CU-144-plutus-apps-use-case-multisig.cabol:65:36: examples/…CU-144-plutus-apps-use-case-multisig.cabol:65:36: Syntax error

  65 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?
EXIT=1
```

- Exit 1; first diagnostic line matches VERIFICATION.md's recorded line verbatim (the record
  carries the flattened truncated form of the same output, `… | Error: Unknown ke`), and matches
  the SG A6 baseline signature for LOCK (`Unknown keyword '0'` on the tagged `01 SCRIPT-CONTEXT`
  line). The rejection stems **only** from the locked `USAGE DATA TAG 0` form at :65 — an
  authority-sanctioned construct (LOCK:10; CBL-09; LD-C3), not from any unsanctioned syntax.
- A6 determination: **a6_confirmed = true** — (a) every locked-surface form the artifact uses is
  sanctioned (§2 form-by-form, against LOCK/P8/SG and accepted-artifact precedent), and (b) the
  parse failure is reproduced by me and logged in VERIFICATION.md. The artifact is not weakened
  toward the pre-lock route, per the A6 law.

## 7. Lane-queued adjudications (LIMITATIONS "lane uncertainties", answered)

1. **Qualified CONTAINS over the OCCURS DYNAMIC signatory table with a subscripted datum operand**
   (`IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS MULTISIG-SIGNATORY(WS-IDX)`, :123-124):
   **CONFIRMED sanctioned.** Each piece carries accepted authority: the qualified-CONTAINS
   spelling is CU-041:78-79 (t17-r3 ACCEPT, a6 true); the subscripted `OCCURS` datum operand is
   FC03:54 and CU-032:129 (pilot-r1 ACCEPT, a6 true); `OF`-qualification generally is CBL-12;
   CONTAINS + counted PERFORM is *the* canonical N-of-M aggregate per CBL-17's parenthetical.
   The composition introduces no new syntactic element and both operand types are
   `PIC X(28) … PAYMENT-KEY-HASH`, so the combination is a legal composition of sanctioned forms,
   not an invention (A3 judged by sanction, not by route).
2. **OCCURS 5 bound**: sanctioned — it is FC03's canonical bound (FC03:44,53) and accepted
   CU-032's bound; the SG cites exactly this loop shape (CBL-16). The lane's note that a
   controller-pinned different bound for cross-language consistency would force re-issue is
   correctly framed as controller-reconciled (pascard's sibling uses max 8 per its own
   LIMITATIONS); no cabol-side change is warranted by this review.

## 8. Non-blocking observations (no artifact change required)

- **OB-1 (lane token; controller-side, non-scoring).** Header reads `lane: w1-cc-0144-cabol`
  (:11, CC-row-based); `coverage.jsonl` records `"lane": "w1-cu-144-cabol"` (unit-based), and
  CBL-30(2) retires row-based header ids in favor of unit-based ids matching coverage.jsonl.
  Census this session: **all 24** W1 cabol headers use `w1-cc-NNNN-cabol` — a wave-wide
  controller-side mismatch, identical in class to the adjudicated pilot one (pilot-t17 S-9,
  REVIEW.md:424-427 "verified as real, keep it at the integration gate"; STATUS.md item 2
  "reconcile once at the wave integration gate"). Same disposition as the concurrent sibling
  reviews (CU-030 OB-1): keep at the integration gate; a per-artifact REVISE would burn an L-5
  round on a controller-owned normalization and desynchronize the wave.
- **OB-2 (date token; controller-side, non-scoring).** Header `date: 2026-09-22` /
  `DATE-WRITTEN. "2026-09-22"` (:10, :51) vs SOURCE.md "Translation date: 2026-09-23",
  VERIFICATION.md "date: 2026-09-23 (W1 authoring gate)" and coverage `"date": "2026-09-23"`.
  Wave-wide; disclosed, not concealed; same disposition as OB-1 (sibling CU-030 OB-2).
- **OB-3 (comment ordinal).** Banner item 4 (:44-46) says "TxInfo field 7" for the TIME-RANGE
  position; under LOCK's 1-based child order TIME-RANGE is the 8th `03` child (SIGNATORY the 9th),
  while FC03:38's comment counts signatories as "field 8" (0-based-style). The sentence is
  inherited verbatim from accepted CU-032 banner item 5, is comment-level only, and no policy
  depends on the ordinal (positions are encoded by declaration order, which mirrors LOCK exactly).
  Controller may normalize the counting convention wave-wide; no change demanded.
- **OB-4 (binary provenance note).** `_build/default/src/cabol.exe` mtime is Sep 14 08:54, which
  predates the base pin (Sep 18) and the last commits touching `src/cabol.ml` (Sep 14 10:01,
  `b8b2ee569`). The parse command reported no missing/stale executable; dune tracks content
  digests rather than mtimes, and the SG's own 2026-09-22 `dune exec` baseline check at the base
  pin (recorded in cabol.md "Checks run") left the exe mtime unchanged — consistent with the build
  being content-current at base. My diagnostic matches two independently recorded gates
  byte-for-byte on the first line (VERIFICATION.md 2026-09-23; SG baseline signature for LOCK).
  A rebuild to settle the question is forbidden by this ask; recorded as an environment note, not
  a defect.

## 9. Checks run this session (commands)

1. `mkdir -p lode/…/reviews/w1-r1/CU-144-plutus-apps-use-case-multisig-cabol` (only write, plus
   this REVIEW.md and SHA256SUMS).
2. `shasum -a 256` on the artifact and the local `MultiSig.hs` → both match the pins.
3. Read in full: artifact (139 lines), `MultiSig.hs` (101 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, SG `sections/cabol.md`, `REVIEW-RUBRIC.md`, LOCK, `FC03/cabol/ref.cabol`.
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic as quoted in §6.
5. `ls` unit directory (no self-report present); `ls`/`sed` CU-032 and CU-041 cabol artifacts
   (precedent forms and cited line numbers verified).
6. Ledger reads (read-only): `coverage.jsonl`, `units.jsonl`, `catalogue-map.jsonl`,
   `review-log.jsonl` (CU-032/CU-041/CU-148 verdict rows), `STATUS.md:50-60`,
   `staging/rows-shard-*.jsonl` CC-0144 row.
7. `grep`/`sed` on pilot-t17 REVIEW.md (S-7/S-9 text) and sibling `w1-r1` cabol REVIEW.md files
   (verdict headers, OB-1/OB-2 dispositions).
8. P8 HTML: `shasum` (prefix `454ed2ab` matches SG pin) + text extraction of the LD-C3
   "SCRIPT-PURPOSE cannot accompany this linkage description" quote and the LD-C3 tagged-LINKAGE
   rule; `phase8-action-ledger.json` LD-C3 acceptance rule.
9. `W1-selection.md` line 18 read (CC-0144 = "the simplest multisig row", W1, Apache-2.0).
10. Mechanical surface checks: tab count (0), first-non-space column scan (no left-margin
    violations), col-7 comment scan (0 bad), division order/`END CONTRACT` grep, lane-header
    census across all `CU-*.cabol` artifacts.
11. `git log`/`git status` on the artifact (committed in `6697c680e`, clean); `git cat-file -t`
    and `git log -1` on the base pin; `shasum` on LOCK (matches SG pin `e04afa5e…`);
    `shasum -a 256` over all evidence files → `SHA256SUMS` in this dossier.

## 10. What I did NOT check

- No `dune build`, no `make`, no rebuild of the cabol binary (forbidden by the ask); binary
  content-currency at base is inferred per OB-4, not proven by compilation.
- No execution of corpus code (forbidden); the Haskell source was read, never run.
- No compile/UPLC/execution-unit measurement of the artifact — impossible on the pre-lock route,
  which rejects the locked surface at parse time (this is the campaign's expected posture, not a
  gap in this review).
- The four sibling-language artifacts of CU-144 (.abas/.clog/.karda/.pascard) — out of scope; this
  review is cabol-only. Their VERIFICATION.md rows were read only as context for the unit's
  mechanical-gate record.
- Upstream GitHub state of `IntersectMBO/plutus-apps` — provenance was verified against the local
  corpus snapshot's pinned file via sha256 only (the campaign's recorded check), not re-fetched.
- Compiler-defined decoding of datum slots beyond a configured list length (would need a build);
  the lane's disclosure of this uncertainty is accepted as honest.
- The translator's self-report: not in the repo, not requested, not reconstructed (bias control).
