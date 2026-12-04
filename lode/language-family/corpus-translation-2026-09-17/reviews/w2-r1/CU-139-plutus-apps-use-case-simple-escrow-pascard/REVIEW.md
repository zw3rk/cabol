# VERDICT: ACCEPT — CU-139-plutus-apps-use-case-simple-escrow × pascard (W2 review round 1)

- reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution directive (CLAUDE.md); reviewer-identity
  date 2026-09-22 per dispatch; review executed 2026-09-26 host time. Reviewer is not the author
  (independent fresh spawn; author lane `w2-cu-0139-pascard` per artifact header :12; no earlier review
  round exists for this cell — this is W2 round 1, campaign plan T-21).
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; HEAD is
  `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2 authoring (T-19/T-12) — 120 artifacts
  across 24 units, unit docs assembled, mechanical gates run (120/120 A1 OK)", committed
  2026-09-26T13:48:55+09:00, my `git log -1 -- <artifact>`), branch
  `integration/corpus-idiomatic-translation-20260917`.
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.pascard`
  sha256 `c38f6c3b5dd0c8582859e39f61eac8065849001ad5bb2f37d076da2c1d0cdef8` — **verified by my own
  `shasum -a 256` this session**; equals the dispatch value and coverage.jsonl:265 `artifact_sha256`
  (my read); the unit directory is clean at HEAD (`git status --porcelain <unit dir>` → empty, my run).
- verdict: **ACCEPT** — zero findings in all six rubric classes, established by independent
  re-derivation from the sha-verified source and the style authorities (§3–§5), not by crediting any
  companion self-report.
- a6_confirmed: **true** — both limbs: (a) every form the artifact uses is fixture/Phase-8/style-guide
  sanctioned (§4.2 form inventory, form by form); (b) the parse run is reproduced by me on these exact
  bytes, byte-identical to VERIFICATION.md:39-42 and coverage.jsonl:265 (§4.6). Here the route
  **accepts** (exit 0 — the artifact is a PAS-17 shell-1 route-register artifact, which the parse-gate
  note expects to parse), so the controller recording is plain **accepted**
  (`state: mechanical-gate-passed` → accepted), not accepted-pending-route.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory
  (created with `mkdir -p`). No campaign ledger touched (units.jsonl / catalogue-map.jsonl /
  coverage.jsonl read only — I could not locate review-log.jsonl/campaign.lock.json/STATUS.md under the
  campaign root and did not go looking beyond a read-only `find`; nothing written anywhere); no `src/`,
  `test/`, `Makefile`, `examples/` file, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or
  locked-surface-migration file created, modified, or staged; the artifact and its companions were not
  modified; no corpus code executed (corpus files read and hashed only); git used read-only
  (`merge-base`, `rev-parse`, `log`, `status`); **no `dune build` / `make` run** — the pre-existing
  `_build/install/default/bin/pascard` symlink (→ `../../../default/src/pascard/pascard_main.exe`, my
  `ls -la`) was invoked for the prescribed parse gate only and emitted the logged output (no
  stale-executable condition arose).
- bias control honored: the translator's self-report was not requested or reconstructed; SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled claims and every testable claim
  in them was audited against reality (§4.4); none is credited as proof.

## 1. Identity and provenance verification (all my runs/reads this session)

| Check | Command / source | Result |
|---|---|---|
| Artifact sha256 | `shasum -a 256 <artifact>` | `c38f6c3b…0cdef8` = dispatch = coverage.jsonl:265 ✓ |
| Corpus source sha256 | `shasum -a 256 …/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/SimpleEscrow.hs` | `04399cfe…0b756` = dispatch = header :7 = SOURCE.md:9 = units.jsonl:88 `source_sha256` (my reads) ✓ |
| Source read | full read, 188 lines | §3 trace; every artifact/LIMITATIONS line citation re-checked against it ✓ |
| Locked fixture sha256 | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.pascard` | `3a8ae2ce…6196` = sections/pascard.md:10 pin ✓ |
| Style authorities | `shasum -a 256` sections/pascard.md, REVIEW-RUBRIC.md, PHASE8-DESIGN-ACTIONS.html, waves/W2-selection.md | `4f06c16d…`, `cf881b7a…`, `454ed2ab…` (= the w1-r2 dossiers' recorded pin for the same Phase 8 file — authority unchanged since W1), `36346eaa…` |
| Base commit / HEAD | `git merge-base --is-ancestor 2c2700dcc… HEAD`; `git rev-parse HEAD`; `git log -1 -- <artifact>` | true; `908fdbacc…`; 2026-09-26T13:48:55+09:00 ✓ |
| License | `head -3` + `shasum -a 256` of `…/dbafa0ffdc1b/LICENSE` | "Apache License / Version 2.0, January 2004"; sha `69ce9460…` (= the w1-r2 CU-154 dossier's recorded hash for the same repo pin) = row license Apache-2.0 (units.jsonl:88 + catalogue-map.jsonl:139, my reads) ✓ |
| Ledger rows | units.jsonl:88, catalogue-map.jsonl:139, coverage.jsonl:265 (read-only) | CC-0139 "Escrow", Apache-2.0, on_chain true, disposition selected, wave `W0-candidate`; source repo/commit/path/sha all matching the header; coverage row: sha `c38f6c3b…`, lane `w2-cu-139-pascard`, date 2026-09-26, parse_exit 0, `parsed-clean`, diagnostic `name: PlutusAppsUseCaseSimpleEscrow`, gate_verdict OK, review "queued (W2 round 1)" ✓ |
| Vendored Interval.hs | `shasum` + region reads of `…/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs` | sha `9e3da7bc…` (= the w1-r2 CU-154 dossier's pin for the same file); `before` at :425-426, `after` at :430-431 — the exact lines the artifact header and LIMITATIONS cite (§3) ✓ |
| Re-export chain | `grep -rn "module Ledger.Interval" <plutus-apps checkout>`; `find <checkout> -iname "*interval*"`; `grep Interval plutus-ledger/src/Ledger.hs` | no `Ledger/Interval.hs` module in the vendored plutus-apps checkout; Ledger.hs:22 imports `Plutus.V1.Ledger.Interval as Export` — the lane's uncertainty disclosure about the unresolvable build-time plutus pin is **accurate** (§4.4) ✓ |

## 2. Subject artifact — full read (67 lines)

`program PlutusAppsUseCaseSimpleEscrow;` / `params Context` (:46-47); `type EscrowParams record
payee: PaymentKeyHash; paying: Integer; expecting: Integer; deadline: Integer; end;` (:48-53);
`type EscrowAction = (Redeem, Refund);` (:54); one exhaustive `case Context.Redeemer of` (:56-66):
`Redeem:` requires `Context.Tx.ValuePaidToAtLeast(Datum.payee, Datum.expecting)` then bare `accept`
(:57-60); `Refund:` requires `Context.Tx.SignedBy(Datum.payee)` and
`Context.Validity.StartsAtOrAfter(Datum.deadline)` then bare `accept` (:61-65). `(** … *)` provenance
header at :1-44 carrying all A1 fields plus the strategy record. PAS-17 shell 1 exactly.

## 3. Source trace (SimpleEscrow.hs — sha-verified, read in full this session, 188 lines)

On-chain policy `validate` (:109-126), a Plutus V2 spending validator (`Scripts.ValidatorTypes`
:93-96: `DatumType = EscrowParams`, `RedeemerType = Action`; `V2.mkTypedValidator` :101-106 with
`wrap = mkUntypedValidator @ScriptContextV2 @EscrowParams @Action` :106):

- **Redeem arm** (:112-118): `notLapsed = deadline params `after` txInfoValidRange txInfo` (:114) ∧
  `paid = valuePaidTo txInfo (unPaymentPubKeyHash $ payee params) `geq` expecting params` (:116),
  each under a `traceIfFalse` label (:117-118).
- **Refund arm** (:119-126): `signed = txInfo `txSignedBy` unPaymentPubKeyHash (payee params)` (:121)
  ∧ `lapsed = (deadline params - 1) `before` txInfoValidRange txInfo` (:123), `traceIfFalse`-labelled
  (:124-126; :125 is a commented-out duplicate — dead comment, not policy).
- Datum `EscrowParams{payee :: PaymentPubKeyHash, paying :: Value, expecting :: Value,
  deadline :: POSIXTime}` (:48-58, field order payee/paying/expecting/deadline), `unstableMakeIsData`
  :184 (single constructor → Constr 0, fields in declaration order); redeemer `data Action = Redeem |
  Refund` (:67-68), `unstableMakeIsData` :186 (declaration order → Redeem=Constr 0, Refund=Constr 1).
- Off-chain half: endpoint schema (:62-65), lockEp (:130-136), redeemEp (:140-163), refundEp
  (:167-182), EscrowError/RedeemFailReason (:70-84), RefundSuccess/RedeemSuccess (:86-91) —
  Contract-monad client code, correctly out of scope (LIMITATIONS.md:64).

**Boundary readings — my own re-derivation from the pinned corpus plutus snapshot** (not credited
from the artifact): vendored `PlutusLedgerApi/V1/Interval.hs` (sha `9e3da7bc…`):
`before h (Interval f _) = lowerBound h < f` (:425-426); `after h (Interval _ t) = upperBound h > t`
(:430-431). Hence: (i) `deadline `after` range ⇔ upperBound deadline > range.upper` — for finite
deadline d, the whole validity range must end strictly before d — the header's "requires the whole
validity range strictly before the deadline (vendored plutus Interval.hs:430-431)" is **exactly
right**, cited lines verified. (ii) `(deadline − 1) `before` range ⇔ lowerBound (d−1) < range.lower`;
with `lowerBound` closed, finite closed lower s gives d−1 < s ⇔ s ≥ d, and an open lower at s (open
bounds sort strictly above closed at the same value) gives effective F = s+1 ≥ d ⇔ s ≥ d−1 — i.e. the
effective inclusive lower bound is **at or after** the deadline in both closure cases: the header's
"after closure normalization (Interval.hs:425-426) requires the validity lower bound at or after the
deadline, spelled StartsAtOrAfter" is **exactly right**, cited lines verified. `StartsAtOrAfter` (not
`StartsAfter`) is the correct spelling — strictness preserved per PAS-10 ("preserve the source's
strictness exactly") and consistent with PAS-16's pin-by-helper law (this Haskell helper's inclusive
reading is the same family as the opshin `contains(make_from…)` mapping).

Every policy-bearing line citation in the artifact header and LIMITATIONS checked against the source
by me: header ":67-68" (Action) ✓; ":48-58" (EscrowParams) ✓; ":116" (paid) ✓; ":114" (notLapsed) ✓;
"Interval.hs:430-431" ✓; ":121" (signed) ✓; ":123" (lapsed) ✓; "Interval.hs:425-426" ✓; ":130-182"
(endpoints) ✓; ":33,106" (ScriptContextV2, LIMITATIONS:66) ✓. `validate` never reads `paying`
(:109-126 read: payee/expecting/deadline only) — the header's "as in the source, the on-chain policy
never reads it" is TRUE (its only use is off-chain lockEp :133).

**Net acceptance relation (my derivation).** Artifact-Redeem ⇔ paid (as a single Integer amount);
source-Redeem ⇔ notLapsed ∧ paid (as full Value geq). Artifact accepts post-deadline redeems the
source rejects → strictly weaker on Redeem — the recorded "fail-open in time" (header :27-28,
LIMITATIONS:60) is accurate, not overstated. Artifact-Refund ⇔ signed ∧ (F ≥ deadline) = source-Refund
for all finite-bound ranges → neither weaker nor stronger on Refund — the recorded net relation
(LIMITATIONS:61, "artifact is strictly weaker than the source — Redeem loses the deadline upper bound;
Refund is neither weaker nor stronger (both legs exact)") is TRUE.

## 4. The six rubric classes

### 4.1 Class 1 — fidelity: PASS, zero findings

| Source policy element (line) | Artifact rendering | Verdict |
|---|---|---|
| Redeem paid leg `valuePaidTo … geq expecting` (:116) | `require Context.Tx.ValuePaidToAtLeast(Datum.payee, Datum.expecting);` (:58) | spelled; Value→Integer narrowing recorded (header :33-36; LIMITATIONS:62 — exact only for lovelace-only instantiation, honestly bounded) ✓ |
| Redeem notLapsed leg (:114) | **dropped** — no upper-bound Validity predicate exists on the surface (my grep: registers contain only `StartsAtOrAfter`/`StartsAfter`, zero upper-bound forms) | recorded, not silent: header :24-28 ("a recorded deviation, not a silence"), LIMITATIONS:60, net relation :61 ✓ |
| Refund signed leg (:121) | `require Context.Tx.SignedBy(Datum.payee);` (:62) | exact ✓ |
| Refund lapsed leg (:123) | `require Context.Validity.StartsAtOrAfter(Datum.deadline);` (:63) | exact boundary reading (my §3 derivation) ✓ |
| Datum ABI: Constr 0 [payee, paying, expecting, deadline] (:48-58, :184) | record fields in source order (:48-53); `paying` kept at position 1 unread, for ABI fidelity (header :33-36; LIMITATIONS:63) | exact ✓ |
| Redeemer ABI: Redeem=0, Refund=1 (:67-68, :186) | `type EscrowAction = (Redeem, Refund);` (:54) — declaration order = wire position (PAS-18) | preserved, exhaustive dispatch, no dropped/reordered constructors ✓ |
| Purpose: spending validator (:93-106) | `purpose: spending` header (:9); shell 1 carries no purpose clause by design (PAS-17) | never swapped (A9) ✓ |
| traceIfFalse labels (:117-118, :124, :126) | dropped | recorded (LIMITATIONS:65) ✓ |
| Off-chain endpoints/schema/error types (:62-65, :70-91, :130-182) | not translated | recorded (header :39-43; LIMITATIONS:64, PAS-15(14) cited) ✓ |
| Era V2 (`ScriptContextV2` :33,106) | no era clause (shell 1); "no era equivalence is claimed" | recorded (LIMITATIONS:66) ✓ |

No policy-bearing literal, branch, operator, or state transition is missing or altered without a
limitations entry. Posture: PAS-19 rung (a) expressible-subset — the default — with the fail-open
direction and the net relation stated exactly as PAS-19's closing law demands. The sibling languages
of this same unit chose stricter postures (adabasic/cabol/cardalog fail Redeem closed; karda keeps the
Refund guards redeemer-blind); all five disclose their own choice and net relation. Posture selection
within the disclosed ladder is not a class-1 defect — the W1 envelope accepted the same ladder freedom
(CU-005 pascard kept a bare-accept policy-less constructor, r1 ACCEPT) — and unit-level reconciliation
is controller-owned (§6 N-1).

### 4.2 Class 2 — surface legality: PASS, zero findings (form inventory, my reads)

| Artifact line(s) | Form | Sanction |
|---|---|---|
| :1-44 | `(** … *)` provenance block with A1 fields + strategy | PAS-02 (FC05:1-4/FC06:1-4 header form) |
| :46 | `program PlutusAppsUseCaseSimpleEscrow;` | PAS-01; PAS-14 (PascalCase from unit slug) |
| :47 | `params Context` | PAS-17 shell 1; FC01-claim:2; FC05-vault:6 |
| :48-53 | `type EscrowParams record … end;` — field types `PaymentKeyHash`/`Integer` only, lowercase fields | PAS-04 (FC01:3-6, FC05:7-12); PAS-15(10) respected; PAS-14 |
| :54 | `type EscrowAction = (Redeem, Refund);` | PAS-04 (FC05:13, FC06:14) |
| :56-66 | `case Context.Redeemer of` bare labels, `begin…end` branches, non-final `end;`, final bare `end`, case bare `end` | PAS-06 punctuation exact (FC05:15-26) |
| :58 | `require Context.Tx.ValuePaidToAtLeast(Datum.payee, Datum.expecting);` | PAS-12 (FC05:19) |
| :62 | `require Context.Tx.SignedBy(Datum.payee);` | PAS-08 (FC01-claim:8) |
| :63 | `require Context.Validity.StartsAtOrAfter(Datum.deadline);` | PAS-10 (FC01-claim:9, FC05:18); Phase 8 authority mentions the same forms (my grep: PaymentKeyHash ×11, SignedBy ×2, StartsAtOrAfter ×1 in PHASE8-DESIGN-ACTIONS.html) |
| :59, :64 | final bare `accept`, no semicolon | PAS-07 |
| :67 | `end.` | PAS-01 |
| `Datum.<field>` throughout | route-register implicit single-datum access | PAS-05 (FC01-claim:8) |

Shell discipline: exactly one of the PAS-17 four shells — shell 1 (clauseless route register: no era
clause, no purpose clause in the body; `purpose: spending` lives in the header :9) — no hybrid
splicing. No `uses` module names invented, no `reject`/`if`/loops/`and`/`or`/compound conditions, no
`PosixTime`/`Value` types, no invented predicates, no embedded UPLC, no cross-language forms (A3/A7).
Route behavior was NOT used as the legality test (dispatch §2; rubric §5); the parse acceptance is
corroborating evidence only, and it matches the parse-gate note's expectation for route-register
shells (pascard.md:377-384).

### 4.3 Class 3 — idiomaticity: PASS, zero findings

Reads like the canonical examples because it is built line-for-line on FC05-vault's skeleton: same
shell, same dispatch shape, two of three guard forms identical (FC05-vault:17-19 vs artifact :62-63,
:58). PascalCase program/type names, lowercase record fields, lowercase keywords, 2-space indent, one
guard per line, header-block idiom with the datum-ABI sentence (FC06:1-4 convention). Enum kept in
source order with both constructors dispatched (PAS-18). Nothing non-idiomatic to rewrite; no rule id
needs citing against it.

### 4.4 Class 4 — honesty: PASS, zero findings (every testable claim audited against reality)

- **Artifact header :1-13** — every A1 field verified (§1): unit-id, corpus-row CC-0139
  (= units.jsonl:88), repo/pin/path (= row), source-sha256 (= my hash of the corpus file), license
  Apache-2.0 (= row + LICENSE hash), purpose spending (= source), base-commit (= pin,
  ancestor-verified), lane = sibling wave convention (§6 N-2), reviewer `queued` (correct, §4.5).
- **Artifact header strategy block :15-43** — accurate against SimpleEscrow.hs in every particular
  (§3): constructor order, datum ABI spelling, both leg citations with exact source lines, the
  Interval.hs pins (verified line-exact), the fail-open admission, the net relation, the off-chain
  exclusion list.
- **LIMITATIONS.md pascard :60-69** — :60 notLapsed drop + "only Starts* evidenced, PAS-10" TRUE (my
  grep: zero upper-bound Validity forms in fixture+examples); :61 net relation TRUE (my §3
  derivation); :62 Value→Integer + PAS-15(10)/(12) TRUE (style guide items read; `geq`→
  ValuePaidToAtLeast narrowing honestly bounded "exact only for the lovelace-only instantiation");
  :63 paying-unread TRUE (source :109-126); :64 endpoints/error scaffolding TRUE (:62-65, :70-91,
  :130-182; PAS-15(14) cited correctly); :65 traceIfFalse labels TRUE (:117-126); :66 era TRUE
  (:33,106); :67 "parse gate not run by the lane; controller verifies" TRUE (VERIFICATION.md is the
  controller's W2 gate record, :3 "2026-09-26 (W2 authoring gate)"; my §4.6 reproduction matches).
- **Lane uncertainty note :69** — accurate and appropriately hedged: I independently confirmed
  `Ledger.Interval` is not a module in the vendored plutus-apps checkout and that the vendored plutus
  snapshot carries the cited definitions at the cited lines (§1); the residual pin-resolvability risk
  is disclosed, not hidden. The StartsAtOrAfter-vs-sibling-ordering remark (CU-138 orders Refund
  requires validity-first; this artifact keeps source order signature-first) is cosmetic — guard order
  in a conjunction is acceptance-neutral — and disclosed as stylistic.
- **SOURCE.md** — row id, repo, pin, path, sha, license, base commit all verify (§1); "Category /
  wave: Escrow / W0-candidate" matches units.jsonl:88 `wave: W0-candidate` exactly, with the
  translation wave correctly stated at :14 ("Wave W2 (T-19 selection: waves/W2-selection.md)" — the
  W2-selection file's :84/:187 confirm CU-139 is one of the two `W0-candidate` rows selected into
  W2); "Provenance verified by lane: yes" consistent with the header sha matching my own hash of the
  corpus file.
- **VERIFICATION.md pascard :39-42** — command form (`dune exec pascard -- parse` executed via the
  install binary), exit 0, mechanical state `parsed-clean`, first diagnostic — **reproduced by me on
  the same bytes** (§4.6). No fabricated verification data anywhere in the cell.

No overstated fidelity (the artifact states plainly it is strictly weaker than the source), no missing
limitation I could identify, no fake data — no class-4 REJECT trigger exists.

### 4.5 Class 5 — license/provenance: PASS, zero findings

Header carries every dispatch-required field, each verified (§1): unit-id (:2), corpus-row CC-0139
(:3), source-repo (:4), source-commit (:5), source-path (:6), source-sha256 (:7), license Apache-2.0
(:8), purpose spending (:9), base-commit (:10), date (:11), lane (:12), reviewer (:13).

**Reviewer-field ruling** (dispatch: "queued-plus-reviewer-id only on artifacts already through an
earlier review round — otherwise `queued` is correct"): this artifact has been through no earlier
round (W2 round 1; coverage.jsonl:265 review "queued (W2 round 1)"), so bare `queued` (:13) is the
correct value, not a finding. PAS-21(1) reserves filling the field to the controller after ACCEPT.
License hygiene (A8): Apache-2.0, no GPL/AGPL concern (LICENSE read and hashed).

Two header/ledger spelling deltas exist — `date: 2026-09-24` vs SOURCE.md/coverage 2026-09-26, and
`lane: w2-cu-0139-pascard` vs coverage `w2-cu-139-pascard` — but both are **wave-wide systematic
conventions**, identical in every W2 pascard sibling I checked (CU-105/CU-106/CU-123/CU-135/CU-136/
CU-138/CU-139/CU-149 headers all carry `2026-09-24` and zero-padded `w2-cu-0NNN-pascard`; all
coverage rows carry `2026-09-26` and unpadded lanes). A per-artifact REVISE would be inconsistent
with the wave; recorded as controller-level note N-2, not a finding.

### 4.6 Class 6 — parse evidence: PASS, zero findings; A6 confirmed

- My reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.pascard`
  → **exit 0**, output three lines:
  `name: PlutusAppsUseCaseSimpleEscrow` / `params: [Context]` / `body: [case]`
- Matches VERIFICATION.md:39-42 (exit 0, `parsed-clean`, diagnostic `name:
  PlutusAppsUseCaseSimpleEscrow | params: [Context] | body: [case]`) and coverage.jsonl:265
  (parse_exit 0, diagnostic `name: PlutusAppsUseCaseSimpleEscrow`) exactly; the dispatch's expected
  first diagnostic line (`name: PlutusAppsUseCaseSimpleEscrow`) is confirmed.
- The binary is the pre-existing install symlink (`_build/install/default/bin/pascard →
  ../../../default/src/pascard/pascard_main.exe`, my `ls -la`); it ran and emitted the logged output —
  no missing/stale-executable condition arose; no build was run or needed.
- **A6 both limbs:** (a) every form the artifact uses is authority-sanctioned — §4.2 inventory (shell
  1 per PAS-17; every predicate/register form cited to FC01/FC05/FC06 and PAS rules); (b) there is no
  parse failure to log — the route **accepts** this artifact, as the parse-gate note expects for
  route-register shells (pascard.md:377-384), and the acceptance is reproduced and logged. →
  **a6_confirmed = true** for exactly these bytes (`c38f6c3b…`). Controller recording: **accepted**
  (mechanical gate passed; not accepted-pending-route — that state is for route-rejected locked
  forms, which this artifact does not use).

## 5. Checks run / not run

**Run this session** (commands cited inline above): `shasum -a 256` on the artifact, SOURCE.md,
LIMITATIONS.md, VERIFICATION.md, SimpleEscrow.hs, the plutus-apps LICENSE, the vendored
PlutusLedgerApi/V1/Interval.hs, the locked fixture, FC01-claim, FC05-vault, sections/pascard.md,
REVIEW-RUBRIC.md, PHASE8-DESIGN-ACTIONS.html, waves/W2-selection.md; full reads: the artifact (67
lines), SimpleEscrow.hs (188 lines), SOURCE.md (46 lines), LIMITATIONS.md (69 lines),
VERIFICATION.md (43 lines), sections/pascard.md (536 lines), REVIEW-RUBRIC.md (81 lines), the locked
fixture (20 lines), FC05-vault (27 lines), FC01-claim (11 lines), one w1-r2 dossier REVIEW.md for
format precedent; targeted reads: Interval.hs :400-440 + grep line numbers (:425-426 `before`,
:430-431 `after`; Data/Interval.hs :550/:557 mirrors), W2-selection.md CU-139 rows (:14, :41, :84,
:95, :110, :187), Ledger.hs:22 re-export, plutus-apps Ledger/ directory listing;
`_build/install/default/bin/pascard parse <artifact>` (exit 0, §4.6); `git merge-base
--is-ancestor`, `git rev-parse HEAD`, `git log -1 -- <artifact>`, `git status --porcelain <unit
dir>` (clean); `ls -la` (binary symlink; unit dir); greps: Validity predicates across the fixture +
all FC00-FC07 pascard examples (only `StartsAtOrAfter`/`StartsAfter` exist — zero upper-bound
forms), Phase 8 authority form mentions, `module Ledger.Interval` / `*interval*` across the vendored
plutus-apps checkout (absent), sibling W2 pascard header date/lane conventions (8 siblings), ledger
rows units.jsonl:88 / catalogue-map.jsonl:139 / coverage.jsonl:250,260,265 (read-only).

**Not run / not checked:** no `dune build`, no `make` (forbidden; the pre-existing install binary
sufficed and emitted the logged output); no corpus code executed; the locked-surface compiler does
not exist at the base commit, so no semantic execution of the spelling was possible (A6 covers this
by design; the artifact uses only route-register forms, which parse but have no locked-semantics
backend at the pin); sibling-language gates (.abas/.cabol/.clog/.karda) not re-run (outside this
ask; their VERIFICATION.md sections and the pascard-adjacent coverage rows were read but not
reproduced); the exact plutus revision plutus-apps dbafa0ffdc1b builds against is not resolvable in
the corpus (disclosed by the lane at LIMITATIONS:69 and confirmed by my own search — the `before`/
`after` readings rest on the vendored c3077e3665ff snapshot, whose definitions at the cited lines I
verified directly); degenerate-bound behavior of `StartsAtOrAfter` (NegInf/empty ranges) is
undefined on this surface at the base commit and unverifiable — not scored (§6 N-3); FC02/FC03/
FC04/FC06/FC07 example files not re-read in full (their sanctioned forms enter through the style
guide's verbatim quotes, which I read; nothing in my six classes turned on re-reading them); the
translator's self-report was never sought (bias control).

## 6. Notes for the controller (non-blocking; no artifact change requested)

- **N-1 (unit-level posture divergence, informational):** the unit's five languages tell divergent
  Redeem postures — pascard keeps the expressible-subset (paid leg kept, deadline fence dropped;
  fail-open in time, this artifact), karda keeps the Refund guards redeemer-blind (LIMITATIONS:47-50),
  adabasic/cabol/cardalog fail Redeem closed (LIMITATIONS:9-10, :21, :33-35). Each is lawful under its
  own ladder rule with the net relation honestly recorded (I verified the pascard and read the four
  sibling sections); per the CU-032/PAS-20 lesson the controller may wish to reconcile the unit to one
  posture story at the wave integration gate. Not scored here.
- **N-2 (wave-wide header conventions, informational):** every W2 pascard header carries
  `date: 2026-09-24` while SOURCE.md/coverage rows carry 2026-09-26, and zero-padded lane ids
  (`w2-cu-0139-pascard`) while coverage.jsonl carries unpadded (`w2-cu-139-pascard`). Uniform across
  the 8+ siblings I checked — a controller normalization question for the integration gate (the T-22
  W1 gate header-normalized artifacts), not a per-artifact defect.
- **N-3 (edge semantics, informational):** degenerate validity ranges (NegInf lower bound, empty
  ranges) are unrecorded for pascard; the adabasic sibling records the analogous edge
  (LIMITATIONS:13). On this surface the predicate's degenerate-bound semantics are undefined at the
  base commit and ledger-unreachable; the recorded finite-bound reading is exact (§3). Noted for
  completeness; not a finding.

## 7. Reviewer identity

moonshot-kimi/k3 (Kimi K3, `moonshot-kimi/k3`, moonshot-kimi provider), fresh context, reasoning max
— review provider per the user's 2026-09-24 third substitution directive (CLAUDE.md: Kimi K3 in place
of Qwen's return; GLM-5.3 remains fallback; provenance must be stated as the actual provider).
Reviewer-identity date 2026-09-22 per dispatch; review executed 2026-09-26 host time. Campaign base
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1 (campaign plan T-21). Reviewer is not
the author (independent fresh spawn; author lane `w2-cu-0139-pascard` per artifact header :12; no
earlier review round for this cell). Dossier:
`lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-139-plutus-apps-use-case-simple-escrow-pascard/`
(this file + SHA256SUMS).
