# VERDICT: REVISE — CU-164-plinth-plutarch-comparison-vesting-spend × pascard (W1 round 1)

- reviewer: qwen3.8-max (qwen-alibaba-model-studio-intl), fresh context, reasoning xhigh
- date: 2026-09-22 (reviewer identity per dispatch ask; host clock reads 2026-09-23 +0900 at session time)
- campaign base commit (surface pin): 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (campaign.lock.json `campaign_base_commit`)
- repo HEAD at review time: 6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b, branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.pascard`
  sha256 `a3ddaf5f01eba100b53561c1ccddce160520cb9283bbc07f926b7b74c9f3fe1c` (verified this session, matches the ask and coverage.jsonl)
- a6_confirmed: **true** (every form authority-sanctioned; parse reproduced exit 0 — no failure to reproduce; see §5)
- recordable state on revision acceptance: route accepts (exit 0), so the state is plain
  `accepted` on a later ACCEPT, **not** `accepted-pending-route` (pilot-t17 F-4 precedent,
  `reviews/pilot-t17/REVIEW.md:122-145`)
- write-set law honored: this review wrote only `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory. No ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md), no src/, test/, Makefile, examples/, no locked-surface migration
  file touched. git read-only; no dune build / make; no corpus code executed; corpus read-only.
- bias control: the translator's self-report was not requested or reconstructed. SOURCE.md /
  LIMITATIONS.md were treated as controller-assembled claims and audited against the source and
  the artifact; none was credited as proof.

## 0. Why REVISE and not ACCEPT / REJECT

The policy rendering itself is sound: every policy leg of the Plutarch source is either rendered
or recorded, the surface forms are all route-register sanctioned (parse exit 0, reproduced), the
verification data is byte-exact, and the gap disclosure is unusually complete. But three header/
record defects require exact corrections before acceptance: the header's net-acceptance sentence
contradicts the header's own one-tick disclosure (§2 F-1), the header misidentifies the pinned
source as the *Plinth* half when it is the *Plutarch* half and never records the Plinth twin as
the mandated variant (§2 F-2), and the header lane id does not match coverage.jsonl per PAS-21.2
(§2 F-3). REJECT grounds are absent: nothing is fabricated, no verification datum is false, and
no gap is concealed — F-1 is a summary-sentence mislabel whose correct content is recorded twice
elsewhere in the same doc set (artifact header :28-32; LIMITATIONS.md :77/:79), which under the
pilot precedent (pilot-t17 F-1/F-2 handling: contradicted-but-disclosed record errors → REVISE,
"no systemic dishonesty; REJECT grounds are absent", `reviews/pilot-t17/REVIEW.md:50-52,101-107`)
is scored as a class-1 record-accuracy defect, not a class-4 fabrication.

## 1. Scores by rubric class

| Class | Score | Basis |
|---|---|---|
| 1 Fidelity (blocking) | **REVISE-grade** (F-1, F-4) | every source leg rendered-or-recorded (§3 table); purpose preserved (spending); but header net-relation sentence mislabels the one-tick subclass direction (F-1) and the strict-guard derivation omits the overfunded-contract proviso (F-4) |
| 2 Surface legality (blocking) | **PASS** | all forms route-register sanctioned (§4); PAS-17 shell 2 exact; no invented syntax; no cross-language leakage; parse exit 0 reproduced |
| 3 Idiomaticity (quality) | **PASS** | reads exactly as FC01/CU-041: shell 2, two `require` guards, bare `accept`; PAS-14 naming throughout (§4) |
| 4 Honesty (blocking) | **PASS with note** | verification data byte-exact (§5); hashes match; gaps comprehensively disclosed; F-1 scored under class 1 with rationale in §0 — no fabricated or concealed evidence |
| 5 License/provenance (blocking) | **REVISE-grade** (F-2, F-3, F-5) | license clean (BSD-3-Clause, user-directed promotion recorded); but header mislabels the source half and drops the twin-variant record (F-2), lane id mismatched (F-3), date discrepancy vs controller records (F-5) |
| 6 Parse evidence (blocking) | **PASS** | VERIFICATION.md pascard section complete and exactly reproduced by my own run (§5) |

## 2. Blocking findings — exact corrections for the revise lane

**F-1 — header net-acceptance sentence mislabels the one-tick subclass as fail-closed.**
Cell: artifact `.pascard:55-56` — "fail-closed on the non-positive-release, infinite-bound and
one-tick subclasses above". The same header :28-32 records the one-tick subclass as **fail-open**
("the guard accepts one tick the source arithmetic rejects: a one-tick fail-open subclass,
recorded"), and LIMITATIONS.md :77 records it as fail-open while :79 correctly counts "the two
subclasses above" (infinite-bound :75, non-positive-release :76) as fail-closed. Verified against
semantics: at an open lower bound n = startTimestamp the surface effective bound is n+1 (PAS-16
ground, `sections/pascard.md:406-412`), so the guard accepts, while the source reads raw t =
start (Vesting.hs:123-129 ignores bound closure — `PLowerBound ext _`) and admits at most the
zero/excess-release continuation set there; at that boundary the artifact's accept-set is a
superset of the source's — purely fail-open, never fail-closed. The headline "neither weaker nor
stronger" stays correct; the enumeration is wrong.
**Fix (exact):** in `.pascard:55-56`, replace "fail-closed on the non-positive-release,
infinite-bound and one-tick subclasses above" with "fail-closed on the non-positive-release and
infinite-bound subclasses above, fail-open on the one-tick subclass". No other change needed;
LIMITATIONS.md is already correct.

**F-2 — header misidentifies the pinned source half (Plinth vs Plutarch) and the Plinth twin is
not recorded as the mandated variant.**
Cell: artifact `.pascard:2-5` — "seungheonoh/plinth-plutarch-comparison
src/Vesting/Contracts/Vesting.hs, the Plinth mkVestingValidator half of the comparison".
Evidence: the pinned file is the **Plutarch** implementation — `import Plutarch.LedgerApi.V3`,
`Plutarch.Prelude`, `Plutarch.Unsafe (punsafeCoerce)` (Vesting.hs:15-17), Plutarch term syntax
throughout (`plam`/`pmatch`/`pif`/`#==`, e.g. :159-160), exporting `mkVestingValidator`
(Vesting.hs:11-13). The Plinth twin is `src/Vesting/Contracts/VestingPlinth.hs` in the same pinned
snapshot (`{-# OPTIONS_GHC -fplugin Plinth.Plugin #-}` :6, `import Plinth.Plugin` :16,
`import PlutusTx qualified` :22, exporting `plinthVestingScript` :13-14). The campaign selection
mandates "pick the Plutarch main source, record the Plinth twin as variant"
(`waves/W1-selection.md:67`), and the staging row records the pair ("Vesting.hs 10KB /
VestingPlinth.hs 9KB", `staging/rows-shard-*.jsonl` CC-0164 notes). Neither the artifact header
nor LIMITATIONS.md (pascard section) records the twin as an untranslated variant; the header
instead attributes the translated file to the wrong framework. The functional provenance fields
(repo, commit, path, sha256) are all correct — this is a prose/description defect, but it is
A1-header content and it propagates: SOURCE.md :38 (controller-assembled, karda section) carries
the same "Plinth mkVestingValidator" mislabel — flagged for the controller, who owns that file.
**Fix (exact):** in `.pascard:4-5`, replace "the Plinth mkVestingValidator half of the
comparison" with "the Plutarch mkVestingValidator half of the comparison (the Plinth twin
src/Vesting/Contracts/VestingPlinth.hs is a recorded variant, not translated)". Controller: also
correct SOURCE.md :38 and check the sibling-language headers for the same mislabel (unit-level
reconciliation, outside this artifact's revise lane).

**F-3 — header lane id does not match coverage.jsonl (PAS-21.2).**
Cell: artifact `.pascard:68` — `lane: w1-cc-0164-pascard`. coverage.jsonl for this artifact
records `"lane": "w1-cu-164-pascard"`. PAS-21.2 (`sections/pascard.md:522-525`, v1.1, in force
before W1 authoring — committed at e7d9a30f7, prior to the W1 authoring commit 6697c680e):
"Lane ids are unit-based, `wave-<unit-slug>-pascard`, matching coverage.jsonl; the pilot's
CC-row-based … ids are retired (S-9)". The artifact's id is CC-row-based (`cc-0164`).
Scope note (verified this session): the mismatch is wave-wide — all 169 coverage.jsonl lanes are
`-cu-`-based while every pascard artifact header I censused (34/34) is `-cc-`-based; STATUS.md:55
already queues a one-time reconciliation "at the wave integration gate" (pilot-t17 S-9 precedent:
"keep it at the integration gate"). The controller may therefore batch-fix this field across the
wave instead of per-artifact revise lanes; either way the field as it stands is wrong for this
artifact and it must be corrected before the row is recorded accepted.
**Fix (exact):** `.pascard:68` → `   lane: w1-cu-164-pascard` (or the wave-wide batch
reconciliation STATUS.md:55 names, applied to this artifact).

## 2a. Minor findings (non-blocking; fold into the same revise touch)

**F-4 — strict-guard derivation omits the overfunded-contract proviso (record-precision).**
Artifact `.pascard:20-23` grounds `StartsAfter(Datum.startTimestamp)` in "the source's own
arithmetic consequence that a positive release needs vested > 0, hence raw elapsed > 0". That
implication holds only when released ≥ 0, i.e. contractAmount ≤ totalAmount; the source does not
guarantee it — with an overfunded own input (contractAmount > totalAmount), released < 0 and
releaseAmount = vested − released > 0 is possible at t ≤ startTimestamp (Vesting.hs:213-220,
:143-153), which the source can accept (declaredAmount = contractAmount − totalAmount, plus the
balance and continuation legs :223-247) and the artifact rejects. This is one more over-rejected
subclass in the **same fail-closed direction** as the recorded ones; the net relation ("neither
weaker nor stronger") is unchanged. Suggested fix: qualify the derivation ("for non-negative
released") or add the overfunded pre-start subclass to the recorded fail-closed list
(header :23-28 and LIMITATIONS.md pascard section).

**F-5 — translation-date discrepancy between header and controller records (wave-wide).**
Artifact `.pascard:67` `date: 2026-09-22` vs SOURCE.md :12, VERIFICATION.md :3, and
coverage.jsonl `date` all reading 2026-09-23; the W1 authoring commit landed 2026-09-23 13:03
+0900 (host timezone is +0900). All 34 censused pascard headers read 2026-09-22, so this looks
like a work-order-pinned dispatch date vs controller integration date — I cannot determine from
the repo which is authoritative. Controller: reconcile the A1 translation-date convention once
for the wave; if the controller records govern, set `.pascard:67` to `date: 2026-09-23`.

## 2b. Observations (no correction required of this artifact)

**O-1 — unit-level posture split (controller reconciliation item).** This pascard artifact takes
PAS-19 rung (a) — expressible-subset enforcement (signature leg + derived strict time fence),
documented fail-open on the amount/balance/continuation legs — while all four siblings
(adabasic, cabol, cardalog, karda LIMITATIONS sections) took fail-closed reject-everything
postures; the karda section explicitly flags the divergence for controller reconciliation
(LIMITATIONS.md :63, :66). The pascard choice is defensible and precedent-matched: a conjunct
survives translation (pilot-t17 S-2 default "enforce the expressible subset where any conjunct
survives", `reviews/pilot-t17/REVIEW.md:388-395`; PAS-19), and the accepted pilot CU-041
pascard — the same vesting shape — renders exactly `SignedBy(beneficiary)` + `StartsAfter` +
bare `accept` (`CU-041-…/CU-041-….pascard:52-57`, review-log r2 ACCEPT). Recorded cross-language
posture splits were adjudicated acceptable in the pilot (pilot-t17 §3, "recorded-and-therefore-
acceptable"). The controller should nonetheless reconcile the unit's five net-relation stories
at integration (karda lane asked for exactly this).

**O-2 — no redeemer enum declared: correct.** PAS-18 does not trigger: the source redeemer is a
single constructor `Release Integer` (VestingState.hs:40-45, Vesting.hs:209-210), so nothing is
dropped from a declared order and no wire position can shift; the artifact records this
(header :34-37, LIMITATIONS.md :71). The lane's floated alternative (an unused
`type VestingRedeemer = (Release);`) is not required and not precedent-backed — no accepted
artifact declares an enum without a `case` dispatch (CU-041, CU-211, FC01 all omit it; FC05/FC06
declare enums only alongside dispatch).

**O-3 — cross-reference accuracy.** The header's comparative claim "Unlike the pebble
linear-vesting sibling this source has no amount > 0 assert and maps a non-finite lower bound to
t = 0 instead of rejecting" (`.pascard:23-28`) checks out against both records: CU-211's artifact
header states the pebble Finite-destructure rejection of infinite bounds and the amount > 0
assert (`CU-211-….pascard:11-17,22-24`), and this source indeed has no amount>0 assert
(Vesting.hs:239-247 — pcheck of the three conjuncts only) and maps non-finite to 0
(Vesting.hs:127-129).

## 3. Fidelity audit — source policy legs vs artifact/record

Source read in full this session (252 lines, sha256-verified `ed3a77b0…` = ask/SOURCE.md/header
pin). Datum/redeemer shapes from the sibling `src/Vesting/Types/VestingState.hs` (sha256
`9d1a79aad655becb80876f45f77982226974267664a8ef50a60c16752d15ec59`, matching the cabol section's
in-session claim `9d1a79aa…`; sibling file, outside the row-pinned hash — noted, consistent with
LIMITATIONS.md :32).

| Source leg (Vesting.hs) | Disposition | Record |
|---|---|---|
| beneficiary must sign (:197-199, pmustBeSignedBy :115-121, else perror :249) | **rendered** `.pascard:81` `require Context.Tx.SignedBy(Datum.beneficiary);` | header :19-20 |
| PSpendingScript narrowing + PDJust datum (:169-177); PDNothing/non-Spending → perror (:250-251) | surface `purpose spending` (:73) + implicit `Datum` binding; boundary legs rejected at that binding | header :47-50 |
| redeemer `Release Integer` payload declaredAmount (:209-210; VestingState.hs:42,70) | inexpressible (no constructor-payload binding, no integer redeemer predicate); accepted unconstrained; single constructor → no ABI shift (PAS-18 n/a) | header :34-37; LIMITATIONS :71 |
| txEarliestTime = raw Finite lower bound, non-finite → 0 (:123-129, :211) | **deviation, recorded**: derived strict guard `StartsAfter(Datum.startTimestamp)` (:82); over-rejects non-finite-bound and pre/at-start settlements (fail-closed); one-tick open-bound fail-open (see F-1 for the mislabel) | header :8-9,20-32; LIMITATIONS :75-77 |
| linearVesting clamp/div schedule (:143-153) | inexpressible — arithmetic (gap register 11, PAS-15(11)) | header :10-13,37-39; LIMITATIONS :70 |
| released = total − own-input lovelace; releaseAmount = vested − released (:203-208,213-220; pfindOwnInput :36-44; pgetLovelaceAmount :52-64) | inexpressible — own-input lookup + Value access (gaps 6/12) | header :39-43; LIMITATIONS :72 |
| declaredAmount == releaseAmount (:241-242) | inexpressible (needs arithmetic + redeemer payload) | header :37-39; LIMITATIONS :70-71 |
| beneAdaOut == declaredAmount + beneAdaIn − fee (:243-246; folds :67-99; fee :212; PubKeyCredential-only refinement :46-50) | inexpressible — collection scans/Value/fee | header :40-42; LIMITATIONS :73, :78 (refinement) |
| checkContractOutput: declared==contractAmount shortcut, else exactly one output at own address with datum equality (:223-238; helpers :28-30,101-113,131-137) | inexpressible — own-address refs, output scans, output-datum reads, record equality | header :42-44; LIMITATIONS :74 |
| datum field names/order [beneficiary, startTimestamp, duration, amount] (VestingState.hs:26-31,51-59) | **rendered** `.pascard:74-79`, lowercase source names, Constr order preserved; POSIX times as `Integer` (no PosixTime, gap 10) | header :44-47; LIMITATIONS :80 |
| punsafeCoerce casts (:128,136,174,177), phoistAcyclic/pfix plumbing, comparison harness | host machinery, not translated (A7) | header :50-52; LIMITATIONS :81 |
| purpose (PSpendingScript, :169) | preserved — `purpose spending` (:73), header `purpose: spending` (:65) | never swapped |

No policy-bearing literal exists in the source (fully datum-driven); none invented in the
artifact. Every leg is rendered or recorded — no silent simplification found. Net-acceptance
relation sentence present per PAS-19 (header :52-56, LIMITATIONS :79) — correct headline
("neither weaker nor stronger"), defective enumeration (F-1). F-4 adds one unenumerated
over-rejected subclass in the recorded fail-closed direction.

## 4. Surface legality and idiomaticity

Register: route register throughout; **PAS-17 shell 2 exact** — `program N;` / `params Context` /
`purpose spending` / `type … record … end;` / `begin … end.`, no era clause (`.pascard:71-84`),
matching the shell-2 DO exemplars (CU-041 `.pascard:42-57` verified side-by-side this session;
CU-019/CU-029/CU-112 cited by PAS-17). Form-by-form sanction:

| Form (artifact line) | Sanction |
|---|---|
| `(** … *)` provenance header (:1-69) | PAS-02; FC06 `port.pascard:1-4` shape; A1 fields present (see §6) |
| `program PlinthPlutarchComparisonVestingSpend;` (:71) | PAS-01, PAS-14 (PascalCase from unit slug) |
| `params Context` (:72) | FC01 `claim.pascard:2`; PAS-17 shell 2 |
| `purpose spending` (:73) | FC07 `port.pascard:3`; PAS-03 |
| `type VestingDatum record … end;` with lowercase fields, `PaymentKeyHash`/`Integer` only (:74-79) | PAS-04 (FC01 `claim.pascard:3-6`); PAS-14; PAS-15(10) respected |
| `require Context.Tx.SignedBy(Datum.beneficiary);` (:81) | PAS-05/PAS-08 route form — FC01 `claim.pascard:8` verbatim shape |
| `require Context.Validity.StartsAfter(Datum.startTimestamp);` (:82) | PAS-10 strict route form — FC06 `port.pascard:23` verbatim shape |
| `accept` bare, no semicolon; `end.` (:83-84) | PAS-07 — FC01 `claim.pascard:9-11` |

No locked-register-only forms (`uses`/`plutus v3`/typed params/parenthesized `require(…)`), no
invented syntax, no foreign-language leakage, no arithmetic/loops/reject (PAS-15 items 4-6,11-12
avoided and recorded), no dossier-only forms. PAS-16 does not pin this source (no vodka/opshin
helper — the fence is derived from raw Plutarch arithmetic); the lane documented the derivation
and its over/under-rejection directions (header :20-32), satisfying PAS-10's "preserve the
source's strictness … record in provenance when the distinction matters" in spirit; the
derivation's residual imprecision is F-4. PAS-18 not triggered (O-2). Idiomaticity: reads exactly
like the accepted CU-041/FC01 exemplar — no class-3 finding.

## 5. Parse evidence (A5/A6) — reproduced

My run this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.pascard
name: PlinthPlutarchComparisonVestingSpend
params: [Context]
body: [require; require; accept]
$ echo EXIT=$?  → 0
```

Byte-identical to VERIFICATION.md's pascard section (command `dune exec pascard -- parse
<artifact>` via `_build/install/default/bin/pascard`, exit 0, state `parsed-clean`, diagnostic
"name: PlinthPlutarchComparisonVestingSpend | params: [Context] | body: [require; require;
accept]") and to coverage.jsonl (`parse_exit: 0`, `parse_state: "parsed-clean"`, diagnostic
"name: PlinthPlutarchComparisonVestingSpend", `artifact_sha256` = disk hash). HARNESS.md names
`dune exec pascard -- parse <file>` as the gate (HARNESS.md:22). No build was run (prohibited);
the binary's output matching the recorded gate byte-for-byte is the evidence it is not stale for
this artifact.

**A6 determination: a6_confirmed = true.** (a) Every form the artifact uses is sanctioned by the
style authorities (§4 table — FC01/FC06/FC07 + PAS-17 shell 2 + accepted pilot CU-041); the
artifact uses no locked-register form the pre-lock route rejects. (b) There is no parse failure
to reproduce — the route accepts (exit 0, reproduced above) and the clean parse is logged in
VERIFICATION.md. Consequence per pilot-t17 F-4: this artifact's recordable state on ACCEPT is
plain `accepted`, never `accepted-pending-route`.

## 6. License / provenance (A1/A8)

Header A1 fields (`.pascard:58-69`): unit-id ✓, corpus-row CC-0164 ✓ (= units.jsonl), source-repo
✓, source-commit e21532661107f5d4feb380f9b1dcdf3ddb3b023f ✓ (= ask, SOURCE.md, units.jsonl),
source-path ✓, source-sha256 ed3a77b0… ✓ (recomputed, matches), license BSD-3-Clause ✓ (cabal
`license: BSD-3-Clause` verified in the pinned snapshot; no LICENSE text file in the snapshot —
recorded in the staging row's deferral reason; promotion to W1 by recorded user directive,
commit e7d9a30f7 "license rulings applied (24 rows promoted per user directive)"; not GPL/AGPL →
A8 clean), purpose spending ✓ (source PSpendingScript :169), base-commit 2c2700dc… ✓ (=
campaign.lock.json), date — present, disputed (F-5), lane — present, wrong form (F-3),
`reviewer: queued` ✓ correct: review-log.jsonl (80 rows, dumped in full) has **no** CU-164 entry,
so this is round 1 and the token must be bare `queued` (PAS-21.1). Defects: F-2 (source-half
mislabel + missing twin-variant record), F-3, F-5.

## 7. Checks run this session

1. `shasum -a 256` artifact → `a3ddaf5f…` — matches ask + coverage.jsonl.
2. `shasum -a 256` corpus `…/e21532661107/src/Vesting/Contracts/Vesting.hs` → `ed3a77b0…` — matches ask/SOURCE.md/header.
3. `shasum -a 256` sibling `…/src/Vesting/Types/VestingState.hs` → `9d1a79aa…` — matches cabol LIMITATIONS claim.
4. `_build/install/default/bin/pascard parse <artifact>` → exit 0, output byte-identical to VERIFICATION.md (§5).
5. Full reads: artifact (85 lines), Vesting.hs (252 lines), VestingState.hs (79 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, `sections/pascard.md` (all PAS rules incl. v1.1), REVIEW-RUBRIC.md, pilot-t17 REVIEW.md (452 lines), locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`, FC01 `claim.pascard`, FC06 `port.pascard`, FC07 `port.pascard`, CU-211 + CU-041 pascard artifacts.
6. coverage.jsonl: CU-164 rows (5 languages) read; lane census 0 cc-based / 169 cu-based; hash/exit/state cross-checks.
7. review-log.jsonl: all 80 rows dumped (date/verdict/target) — no CU-164 row (round 1); pilot precedent verdicts located (CU-041 pascard r2 ACCEPT etc.).
8. units.jsonl CC-0164 row; staging rows-shard CC-0164 entry (license deferral reason + pair note); cabal license field grep; `find` snapshot root (no LICENSE file); VestingPlinth.hs head (Plinth imports confirmed).
9. campaign.lock.json (base commit, corpus root, locked-fixture digest `3a8ae2ce…` matches style-guide citation).
10. `waves/W1-selection.md:67` (CU-164 row: "pick the Plutarch main source, record the Plinth twin as variant"); STATUS.md:55 (lane-id reconciliation queued).
11. git: authoring commit 6697c680e date (2026-09-23 13:03 +0900), promotion commit e7d9a30f7 (units.jsonl +24, STYLE-GUIDE v1.1), HEAD/branch recorded; `date +%z` = +0900.
12. Header census over all 34 pascard artifacts (`lane|date|reviewer` grep) — wave-wide lane-id and date patterns established.
13. Phase 8 authority grep (`PHASE8-DESIGN-ACTIONS.html`): locked-register `SignedBy(ctx.TxInfo, …)` and `StartsAtOrAfter` attested; route-register sanction taken from FC00–FC07 + PAS rules per the style guide's two-register doctrine.

## 8. What I did NOT check / could not verify

- No `dune build`/`make` (prohibited); the `_build` binary's build provenance/staleness is not independently verified — only its byte-identical agreement with the recorded gate output.
- No corpus code executed; no upstream network fetch — the pin is verified against the local corpus snapshot only (corpus root per campaign.lock.json).
- Route **runtime** semantics of `StartsAfter` (effective-bound normalization, non-finite rejection) rest on the style-guide/PAS-16 and pilot-t17 §4a records, not on an executable route test; only `parse` was run.
- The four sibling artifacts (.abas/.cabol/.clog/.karda) are out of scope of this single-artifact ask; their LIMITATIONS sections were read for cross-reference claims only and not independently audited.
- CU-211's pebble source was not re-verified; O-3 audits the cross-reference against CU-211's artifact text only.
- Whether the W1 work order pinned shell 2 for this cell could not be checked — no per-lane W1 work-order copies are in the repo (only WORK-ORDER-TEMPLATE.md with placeholders); shell choice judged against PAS-17's sanctioned set directly.
- The authoritative translation date (F-5) is undeterminable from repo contents alone.

## 9. Result JSON (returned to the workflow)

```json
{
  "unit_id": "CU-164-plinth-plutarch-comparison-vesting-spend",
  "language": "pascard",
  "verdict": "REVISE",
  "a6_confirmed": true,
  "findings": [
    "F-1 (blocking, fidelity/honesty record accuracy): artifact .pascard:55-56 lists the one-tick subclass under 'fail-closed', contradicting the same header :28-32 and LIMITATIONS.md :77/:79 which correctly record it as fail-open (verified against semantics: at an open bound n=startTimestamp the artifact accept-set is a superset of the source's). Fix: re-spell the enumeration as 'fail-closed on the non-positive-release and infinite-bound subclasses above, fail-open on the one-tick subclass'. Headline 'neither weaker nor stronger' stands.",
    "F-2 (blocking, provenance): artifact .pascard:4-5 calls the pinned source 'the Plinth mkVestingValidator half'; Vesting.hs is the Plutarch half (Plutarch.* imports :15-17; Plinth twin is VestingPlinth.hs, Plinth.Plugin :6/16, plinthVestingScript :13-14) and W1-selection.md:67 mandates recording the twin as variant — absent from header and LIMITATIONS. Fix: re-spell 'the Plutarch mkVestingValidator half … (the Plinth twin src/Vesting/Contracts/VestingPlinth.hs is a recorded variant, not translated)'. Same mislabel propagates to SOURCE.md:38 (controller-owned).",
    "F-3 (blocking, header data): .pascard:68 'lane: w1-cc-0164-pascard' ≠ coverage.jsonl 'w1-cu-164-pascard'; PAS-21.2 (in force pre-W1, commit e7d9a30f7) requires unit-based ids matching coverage. Wave-wide (34/34 pascard headers cc-based; 169/169 coverage lanes cu-based); STATUS.md:55 queues batch reconciliation at the integration gate — batch fix acceptable, but the field must be corrected before acceptance.",
    "F-4 (minor, record precision): the strict-guard derivation 'a positive release needs vested > 0' (.pascard:20-23) presumes released ≥ 0; an overfunded own input (contractAmount > totalAmount) yields releaseAmount > 0 at t ≤ startTimestamp (Vesting.hs:213-220), a source-accepted positive pre-start settlement the artifact over-rejects — an unenumerated fail-closed subclass, net relation unchanged. Fix: add the proviso or enumerate the subclass.",
    "F-5 (minor, header data): .pascard:67 'date: 2026-09-22' vs SOURCE.md:12 / VERIFICATION.md:3 / coverage.jsonl '2026-09-23' (wave-wide; authoring commit 6697c680e landed 2026-09-23 13:03 +0900). Controller to reconcile the authoritative translation date.",
    "O-1 (observation, controller item): unit posture split — pascard takes PAS-19 rung (a) (SignedBy + derived StartsAfter, documented fail-open on amount/balance/continuation legs) while all four siblings fail-closed reject-everything; karda LIMITATIONS :63/:66 flags it for reconciliation. Precedent-matched (accepted CU-041 pascard identical shape; pilot-t17 §3/S-2) — acceptable as recorded, controller reconciles the unit story.",
    "O-2 (observation): no redeemer enum declared — correct; PAS-18 not triggered (single constructor Release, VestingState.hs:42; no wire-position shift); CU-041/CU-211/FC01 precedent concur; the lane's unused-enum alternative is not required.",
    "Surface legality PASS: PAS-17 shell 2 exact; SignedBy per FC01 claim.pascard:8; StartsAfter per FC06 port.pascard:23; record per FC01:3-6; no invented syntax, no leakage, no locked-register forms.",
    "Parse evidence PASS: reproduced exit 0 with output byte-identical to VERIFICATION.md and coverage.jsonl; a6_confirmed=true; on a later ACCEPT the recordable state is plain 'accepted' (pilot-t17 F-4), not accepted-pending-route.",
    "License PASS: BSD-3-Clause (cabal field verified; no LICENSE text in snapshot — recorded; user-directed promotion e7d9a30f7); reviewer: queued correct (no prior CU-164 row in review-log.jsonl — round 1)."
  ],
  "checks_run": [
    "shasum -a 256 artifact = a3ddaf5f01eba100b53561c1ccddce160520cb9283bbc07f926b7b74c9f3fe1c (matches ask + coverage.jsonl)",
    "shasum -a 256 corpus Vesting.hs = ed3a77b01cdc1d070c19835a06b3c4b2c4b024f0f4e36b9048bc0a524df038f5 (matches ask/SOURCE.md/header)",
    "shasum -a 256 sibling VestingState.hs = 9d1a79aad655… (matches cabol LIMITATIONS in-session claim)",
    "_build/install/default/bin/pascard parse <artifact> → exit 0; 'name: PlinthPlutarchComparisonVestingSpend / params: [Context] / body: [require; require; accept]' byte-identical to VERIFICATION.md",
    "full reads: artifact, Vesting.hs (252 lines), VestingState.hs, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, sections/pascard.md, REVIEW-RUBRIC.md, pilot-t17 REVIEW.md, locked fixture, FC01/FC06/FC07 pascard, CU-211/CU-041 pascard",
    "coverage.jsonl CU-164 rows + lane census (0 cc / 169 cu); review-log.jsonl all 80 rows (no CU-164 → round 1); units.jsonl + staging row CC-0164; campaign.lock.json; W1-selection.md:67; STATUS.md:55",
    "cabal license field (BSD-3-Clause) + find snapshot root (no LICENSE file); VestingPlinth.hs head (Plinth.Plugin/PlutusTx imports)",
    "git: e7d9a30f7 (promotion + STYLE-GUIDE v1.1, pre-W1), 6697c680e (authoring, 2026-09-23 13:03 +0900), HEAD/branch; header census over all 34 pascard artifacts",
    "Phase 8 HTML grep (SignedBy(ctx.TxInfo,…)/StartsAtOrAfter attested for the locked register)",
    "NOT run: dune build/make (prohibited); no corpus execution; no upstream fetch; sibling-language artifacts not reviewed; route runtime semantics not executed"
  ],
  "dossier": "lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-164-plinth-plutarch-comparison-vesting-spend-pascard/"
}
```
