# VERDICT: REVISE — CU-204-vesting × pascard (W1 review round 1, T-14/T-21)

**a6_confirmed: true.** Every locked-surface form the artifact uses is sanctioned
(§5, per-form table), and the mechanical gate was reproduced byte-identically
(exit 0, `parsed-clean`, `name: Vesting`) — there is no parse failure to log, so
no `accepted-pending-route` qualification applies; on correction the recordable
state is plain **accepted** (the route accepts this shell).

**REVISE, not ACCEPT:** two blocking findings, both false factual claims in the
artifact's permanent records (§6 F-1, F-2). Both corrections are prose-only
(header comment + LIMITATIONS pascard section); the policy code block
(`.pascard:63-84`) is correct as written and must not change by one byte.

**REVISE, not REJECT:** none of the three class-4 REJECT triggers fires. No
overstated fidelity claim (the declared posture "strictly weaker" is accurate —
if anything understated; the "exactly the source relation" sub-claim holds for
every ledger-reachable lower-bound class, §4.1), no materially missing
limitation (the dropped Cancel fence is prominently recorded; the unrecorded
one-tick class is ledger-unreachable, §4.1/A-1), and no fabricated verification
data (every hash, citation and the parse diagnostic reproduced exactly, §4.4,
§4.5, §4.6). The defects are two false statements about the contents of the
pinned source repo, offered as corroboration, whose conclusions survive
correction. Campaign precedent calibrates this to a revise round: the pilot's
false "fail-closed" posture claim (a *posture-inflating* falsehood, worse
direction than these) was fixed by forced re-wording in a revise round, not
REJECT (STYLE-GUIDE PAS-19 text: "the CU-017 cardalog wording round-1 review
forced in place of a false 'fail-closed' claim"). REJECT stays reserved for
fabricated/dishonest pass-evidence; none is present.

---

## 1. Reviewer identity and bias control

- Reviewer: model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh
  context, reasoning xhigh; date 2026-09-22; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (plan T-14/T-21).
- I am not the author lane (header `.pascard:60` `lane: w1-cc-0204-pascard`);
  reviewer never the author (plan I-6, L-5).
- The translator's self-report is not in the repo; I did not request or
  reconstruct it. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as
  controller-assembled claims under audit — every testable one was tested
  independently (§4); none was credited as proof.
- Sibling-dossier disclosure: my corpus verification (F-1, F-2 evidence) was
  complete — `pages/index.tsx` read, `helios.js` internals read, drivers grepped
  — before I opened any sibling review. I then read the completed CU-204
  adabasic/cardalog dossiers and the CU-021/CU-022/CU-039 pascard dossiers for
  disposition calibration on the wave-wide items (lane-id token, date split) and
  adopted none of their reasoning on this unit's fidelity/honesty questions.
  Reading them surfaced the O-3 propagation issue (§8).

## 2. Artifact and hash chain

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.pascard`
  — 84 lines (`wc -l`), sha256 `718cbab176c086c6396f3fa11f0343592a03ed02cb1061591f4a3925091e89d3`
  (my `shasum -a 256` run this session) = the hash the mandate names = the
  `artifact_sha256` in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
  (CU-204 pascard row, read this session).
- Corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/helios-examples/186166e1a8df/vesting/contracts/vesting.hl`
  — read IN FULL (35 lines of code) and hashed this session: sha256
  `035686d82cd54814b8d64a9101b3f4c2847661035d7eccb94a7e9919b54f0992` = the
  expected hash in the mandate, the artifact header (:55), SOURCE.md (:9) and
  units.jsonl. Corpus read and hashed only; no corpus code executed, nothing
  written inside the corpus root.

## 3. Source policy (my own reading of vesting.hl)

`spending vesting` (:1); `struct Datum {creator: PubKeyHash, beneficiary:
PubKeyHash, deadline: Time}` (:3-7); `enum Redeemer {Cancel, Claim}` (:9-12, so
Cancel=Constr 0, Claim=Constr 1 — independently corroborated by the repo's own
drivers: `pages/index.tsx:454` `ConstrData(0, [])` commented "Create the Cancel
redeemer", `:367` `ConstrData(1, [])` commented "Create the Claim redeemer");
`now = tx.time_range.start` (:16); Cancel arm `(now < datum.deadline) &&
tx.is_signed_by(datum.creator)` (:21, :24); Claim arm `(now > datum.deadline) &&
tx.is_signed_by(datum.beneficiary)` (:28, :31); `.trace("VS1:".."VS4:")`
wrappers on all four booleans. No value, output, mint or parameter constraint
anywhere in the source.

## 4. The six rubric classes

### 4.1 Fidelity (blocking) — PASS, one advisory (A-1)

Element-by-element trace (artifact line refs):

| Source element | Disposition in artifact | Verdict |
|---|---|---|
| `spending` purpose (:1) | `purpose spending` (:65) + header `purpose: spending` (:57) | ✓ never swapped (PAS-03) |
| Datum 3 fields, order creator/beneficiary/deadline (:3-7) | `type VestingDatum record creator; beneficiary; deadline end;` (:66-70), source field order | ✓ |
| `PubKeyHash` → `PaymentKeyHash` | (:67-68); recorded header :45-46, LIMITATIONS :59 | ✓ surface vocabulary (PAS-04 admits only PaymentKeyHash/Integer) |
| `Time` (POSIX ms) → `Integer` | (:69); recorded header :46-47 (PAS-15(10)), no unit conversion | ✓ |
| enum {Cancel, Claim} order (:9-12) | `type VestingAction = (Cancel, Claim);` (:71) — wire positions 0/1 preserved (PAS-18); both constructors kept | ✓ |
| Cancel fence `now < deadline` (:21) | DROPPED as recorded capability gap (header :26-33; LIMITATIONS :56) | ✓ gap is real — my census: only `StartsAtOrAfter`/`StartsAfter` exist across all 12 FC examples + the locked fixture (grep, §9 check 12); no before-form, no `not` (PAS-15(11)) |
| Cancel signer `is_signed_by(creator)` (:24) | `require Context.Tx.SignedBy(Datum.creator);` (:75) | ✓ PAS-19 rung (a) expressible subset, choice recorded with net relation |
| Claim fence `now > deadline` (:28), strict | `require Context.Validity.StartsAfter(Datum.deadline);` (:79) | ✓ strict spelling sanctioned: FC06 `port.pascard:23` (byte-identical form), PAS-10, PAS-16 by-helper rule; precedents CU-005 `.pascard:55` and CU-041 `.pascard:52` verified by direct read |
| Claim signer `is_signed_by(beneficiary)` (:31) | `require Context.Tx.SignedBy(Datum.beneficiary);` (:80) | ✓ |
| Source trace order (fence, then signer) | Claim arm :79-80 keeps fence→signer | ✓ |
| `.trace("VS1..VS4")` wrappers | Dropped, recorded (header :41-43; LIMITATIONS :60) | ✓ non-policy: vendored `vesting/src/helios.js:25143-25155` `__helios__bool__trace` = `__core__trace(prefix ++ show(self), self)` — returns the Bool unchanged (my read) |
| No value/output/mint constraint in source | None added | ✓ header :48 |

Boundary semantics — verified against the pin's own vendored compiler (my
reads of `vesting/src/helios.js`): `__helios__timerange__start` =
`field_0(field_0(field_0(self)))` raw extraction (:27327-27330);
`__helios__common__field_0` = `headList(fields(self))` (:24717-24720), so a
NegInf lower bound (`Constr 0 []`) fails → source rejects; `toValidTimeRangeData`
(:32715-32727) writes any set bound with the closed flag hard-coded
`ConstrData(1, [])` // true. Class analysis for the Claim arm:
- **closed-finite lower bound b** (the only finite class a ledger body carries,
  and the only class this repo's own drivers emit — `pages/index.tsx:384,471`
  `validFrom` → closed per :32715-32727): source ⇔ `b > deadline`;
  `StartsAfter` ⇔ effective `F = b` → `b > deadline` (PAS-16 reduction).
  **Exact match**, including at `b == deadline` where both reject (the header's
  boundary-tick claim :20-21 and LIMITATIONS :63 are correct).
- **NegInf lower bound**: source errors/rejects; `StartsAfter` with F = −∞
  rejects. **Match.**
- **open-finite lower bound** (synthetic; not constructible from a ledger tx
  body and not emitted by this repo's library): raw Helios reads `b`, the
  surface effective view reads `b+1 ms` → one-tick divergence at `b == deadline`
  (artifact accepts, source rejects) — weaker direction only. Sibling karda
  (LIMITATIONS :46) and cardalog (:34) recorded this class defensively; pascard
  did not, and the header's "The Claim arm is exactly the source relation"
  (:35-36) is unqualified. Because the class is ledger-unreachable, this is a
  completeness nit, not a missing limitation → advisory A-1, not blocking.

Net relation: header :35-39 and LIMITATIONS :57 declare "strictly weaker …
nothing the source accepts is rejected here" — I verified this true in **all**
three classes above (including the synthetic one, which only ever adds
acceptances). PAS-19's mandatory net-relation sentence is present and accurate;
the posture is declared in the artifact header itself (:35-39), not buried.
Fidelity class: pass.

### 4.2 Surface legality (blocking) — PASS

Per-form sanction (route behavior is not the test; sanction is — the artifact
parses clean, which for a shell-2 artifact is the expected PAS-17 outcome, as
for CU-041/CU-112/CU-039 whose coverage rows all read `parsed-clean`):

| Form (artifact line) | Sanction |
|---|---|
| `(** … *)` provenance banner (:1-61) | PAS-02; FC05/FC06 header form |
| `program Vesting;` / `params Context` / `purpose spending` / types / `begin … end.` (:63-84) | PAS-17 **shell 2** exactly (params-before-purpose, no era clause); pilot exemplars verified by direct read: CU-041 `.pascard:42-50`, CU-112 `.pascard:45-52`, CU-039 `.pascard:63-71` |
| `type VestingDatum record … end;` (:66-70) | PAS-04; FC01 `claim.pascard:3-6` shape; field types PaymentKeyHash/Integer only |
| `type VestingAction = (Cancel, Claim);` (:71) | PAS-04; FC05 `vault.pascard:13`, FC06 `port.pascard:14` |
| `case Context.Redeemer of` bare labels, `begin…end` branches, punctuation `end;` / `end` / `end` / `end.` (:73-84) | PAS-06; byte-pattern identical to FC05 `vault.pascard:15-26`; no default/otherwise branch (correctly — PAS-06 DON'T); exhaustive over both declared constructors |
| `require …;` sequence + final bare `accept` no semicolon (:75-76, :79-81) | PAS-07; FC01 `claim.pascard:8-10` |
| `Context.Tx.SignedBy(Datum.x)` (:75, :80) | PAS-08 route register; FC01 `claim.pascard:8`, FC05 `:17,23`, FC06 `:19,24` |
| `Context.Validity.StartsAfter(Datum.deadline)` (:79) | PAS-10 strict form; FC06 `port.pascard:23` byte-identical; PAS-16 DO precedents CU-005 `:55`, CU-041 `:52`; the route's own vocabulary knows it (`src/pascard/canonical_v2.ml:72`, `v2_teaching.ml:38-40` — read, not relied on for sanction) |
| `Datum.creator` implicit single-datum access (:75, :79-80) | PAS-05 route register; FC01 `claim.pascard:8` |

No invented syntax; no cross-language leakage (Helios/Pascal talk appears only
as prose inside the provenance comment, the FC06-sanctioned place); no `reject`,
no `not`/`and`/`or`, no if/then, no arithmetic, no `PosixTime`, no era clause,
no `uses`, no free identifiers. The locked fixture and the Phase 8 authority
(`PHASE8-DESIGN-ACTIONS.html`, "PasCard LOCKED" fc01 section, extracted this
session) sanction `SignedBy`/`StartsAtOrAfter` in the locked register; the
artifact consistently uses the route register, which PAS-17 pins as an
equal-footing sanctioned shell — register consistency is kept throughout
(unparenthesized `require`, per PAS-07's "pick the file's register and stay
consistent"). Class: pass.

### 4.3 Idiomaticity (quality) — PASS

Reads exactly like the FC05/FC06 case-dispatch exemplars with the CU-041 shell:
branches in declared enum order (FC05/FC06 idiom), one condition per `require`
line, fence→signer order inside Claim matching both the source trace order and
FC06's Refund arm, PascalCase program name derived from the unit slug
(`Vesting`, PAS-14; the route confirms: diagnostic `name: Vesting`), PascalCase
type names (`VestingDatum`, `VestingAction` — the FC05 `RecoveryAction` /
FC06 `HashlockAction` house pattern), lowercase record fields
(`creator`/`beneficiary`/`deadline`, PAS-14), lowercase keywords, two-space
indentation. No non-idiomatic-but-legal constructs to cite. The deep-prose
banner is wave convention (controller's coverage note: "A1 tokens verified
within the leading comment block (deep prose banner)"). Class: pass.

### 4.4 Honesty (blocking) — FINDINGS F-1, F-2 (§6); REJECT triggers absent

Everything testable was tested (§9). Verified true: both sha256 values; every
`vesting.hl` line citation in the header (:1, :3-7, :9-12, :16, :21, :24, :28,
:31 — all exact against my full read); the meshjs citation "vesting.ts:216-219
'invalidBefore strictly after lockShortSlot' with lockShortSlot + 1" —
`repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/offchain/meshjs/vesting.ts:217`
comment verbatim, `:219` `invalidBeforeSlot: lockShortSlot + 1` ✓, correctly
attributed to the *corpus's cardano-foundation* drivers (not to the lley154
pin); the pycardano citation "vesting.py:452,474 'validity_start must be
strictly after lock_until_slot'" — `:452` "Requires validity_start >
lock_until_slot and beneficiary's signature", `:474` comment verbatim ✓; the
two parenthetical file descriptions in header :22-23 (`pages/api/vesting.ts`
only serves the source file — read in full, true; `src/deploy-vesting.js` only
compiles and writes the validator hash/address — read in full, true); the
shell/precedent citations (CU-041/CU-112/CU-039, CU-005); the PAS rule
references (PAS-15(4)/(10)/(11), PAS-16, PAS-17 shell 2, PAS-18, PAS-19) —
all exist and say what the header claims; "no reject statement" (PAS-15(4),
and no `reject` in either register — style-guide grep-verified form, consistent
with my register reads).

Verified **false** (→ F-1, F-2):
1. Header :21-24 "This repo's own drivers set no validity window … so the
   on-chain comparisons are the only boundary ground here" — the pinned repo's
   actual tx builders set wall-clock validity windows on **both** policy paths:
   `pages/index.tsx:384-385` (Claim tx, `ConstrData(1)` at :367) and `:471-472`
   (Cancel tx, `ConstrData(0)` at :454), `validFrom(now − 5 min)` /
   `validTo(now + 2 h)` (:380-382, :467-469).
2. LIMITATIONS pascard lane-uncertainties (:63) "Helios library internals are
   not vendored in the pinned repo" — `vesting/src/helios.js` (812,142 bytes)
   **is** vendored; `__helios__timerange__start` sits at :27327-27330. The
   unit's own cabol section (:27 item 4) cites that exact file and lines.

Why these do not reach REJECT: neither inflates the artifact's posture (the
declared net relation is conservative and accurate), neither fabricates gate or
provenance data (all reproduced), and both conclusions survive correction —
the driver windows are wall-clock-relative and deadline-independent, so the
on-chain strict comparisons remain the only *deadline*-boundary ground (the
sentence's inferential point), and the vendored helios.js *confirms* the strict
mapping the lane grounded on the source literals + PAS-16. They are false
statements of checked fact in permanent records, repairable with exact text —
class-1-repairable record defects with class-4 adjacency, disposed per the
pilot precedent cited in the verdict header.

### 4.5 License/provenance (blocking) — PASS, two controller-routed observations (O-1, O-2)

Header A1 fields (:50-61), each checked: unit-id `CU-204-vesting` ✓ (directory
+ units.jsonl); corpus-row `CC-0204` ✓ (units.jsonl `contract_id`); source-repo
`lley154/helios-examples` ✓; source-commit `186166e1a8df…` ✓ (matches the pinned
checkout directory name and units.jsonl); source-path ✓ (file exists there);
source-sha256 ✓ (recomputed); license `MIT` ✓ — verified against the pin's own
`LICENSE` (first lines "MIT License / Copyright (c) 2023 Context Solutions
Inc."; permissive, no A8 concern); purpose `spending` ✓ (source :1);
base-commit `2c2700dcc…` ✓ (`git cat-file -t` → commit); date `2026-09-22`
(wave-wide work-order pin — see O-2); lane `w1-cc-0204-pascard` (see O-1);
`reviewer: queued (a senior review is pending; you never self-accept)` ✓ —
correct for round 1 per the mandate and PAS-21(1): `grep -c CU-204
review-log.jsonl` → 0, no earlier round exists. SOURCE.md carries row id, repo,
pin, path, source sha256, license, base commit, date, per-language artifact
paths and purpose — all values verified against the corpus and the ledgers;
"Provenance verified by lane: yes" is a process claim credited with nothing
(the values it asserts I verified myself). W1-selection.md:68 row matches
(repo :: path, MIT, Vesting / timelock). Class: pass (O-1/O-2 are
controller-owned ledger reconciliations, §8).

### 4.6 Parse evidence (blocking) — PASS

VERIFICATION.md pascard block (:37-42): command `dune exec pascard -- parse
<artifact>` via `_build/install/default/bin/pascard`, exit 0, state
`parsed-clean`, diagnostic "name: Vesting | params: [Context] | body: [case]".
My reproduction (§9 check 3): `_build/install/default/bin/pascard parse
examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.pascard`
→ exit 0, stdout exactly the three lines `name: Vesting` / `params: [Context]` /
`body: [case]` — byte-identical to the recorded diagnostic; first diagnostic
line `name: Vesting` as the mandate expects. Baseline-pin fidelity of the
reproduction: `git diff --stat 2c2700dcc…HEAD -- src/pascard` → empty (route
code identical at pin and HEAD); `_build/default/src/pascard/pascard_main.exe`
mtime Sep 14 08:44 postdates the last `src/pascard` commit (`2a52e488c`,
2026-09-13 23:49) — binary not stale; no build run (mandate forbids). Coverage
row agrees (`parse_exit: 0`, `parsed-clean`, `gate_verdict: OK`, `diagnostic:
"name: Vesting"`). The lane's "Parse gate not run by this lane" (LIMITATIONS
:61) is consistent with lane law; the controller's gate ran and I reproduced
it. Mechanical-state-law preamble in VERIFICATION.md quoted correctly. No
unlogged failure exists (the route accepts this shell — expected for shell 2
under PAS-17's `has_plutus` routing note). Class: pass.

## 5. A6 determination

- Every locked-surface form the artifact uses is authority-sanctioned: §4.2
  table (locked fixture + Phase 8 authority + style guide PAS-01…PAS-19 + the
  FC00-FC07 route register, all read this session).
- Parse failure: none — gate exits 0, reproduced and logged (§4.6). The
  A6 "reproduced and logged failure" leg is vacuously satisfied; the artifact
  needs no pending-route qualification.
- **a6_confirmed: true.**

## 6. Blocking findings — exact corrections (revise round 1 of max 2)

Ground rules for the revise lane: **do not alter the code block `.pascard:63-84`
(it is correct; keep it byte-identical)**; do not touch the `lane:`/`date:`
tokens (wave-pinned; controller-owned reconciliation, §8); after editing,
re-run `_build/install/default/bin/pascard parse <artifact>` and record exit 0
+ the three diagnostic lines in VERIFICATION.md's pascard block (the diagnostic
must remain `name: Vesting | params: [Context] | body: [case]`).

**F-1 (artifact header :21-24 — false claim about the pinned repo's drivers).**
Current text: "This repo's own drivers set no validity window
(pages/api/vesting.ts only serves the source file; src/deploy-vesting.js
only computes the validator hash), so the on-chain comparisons are the
only boundary ground here."
Replace with text stating the verified facts, e.g.:
"The repo's own tx builders set wall-clock validity windows unrelated to the
datum deadline (pages/index.tsx:384-385 Claim / :471-472 Cancel:
validFrom(now − 5 min), validTo(now + 2 h), written as closed-finite bounds by
the vendored helios.js toValidTimeRangeData, :32715-32727);
pages/api/vesting.ts only serves the source file and src/deploy-vesting.js only
computes the validator hash. The deadline-boundary ground is therefore the
on-chain comparisons alone."
Evidence: `pages/index.tsx:367,380-385,454,467-472` (read this session;
ConstrData(1)=Claim, ConstrData(0)=Cancel); `vesting/src/helios.js:32715-32727`.

**F-2 (LIMITATIONS.md pascard section, lane-uncertainties :63 — false claim
that the Helios internals are not vendored).** Current clause: "Helios
`tx.time_range.start` is read as the raw validity lower bound; Helios library
internals are not vendored in the pinned repo, so the strict mapping rests on
the source's own `>`/`<` operators (vesting.hl:21,28) plus PAS-16's by-helper
rule."
Replace with: "Helios `tx.time_range.start` is the raw validity lower bound:
the internals ARE vendored in the pinned repo (`vesting/src/helios.js`) —
`__helios__timerange__start` = field_0(field_0(field_0(self))) at :27327-27330,
`__helios__common__field_0` = headList(fields) at :24717-24720 (fails on a
NegInf lower bound, so the source rejects non-finite starts), and
`toValidTimeRangeData` at :32715-32727 hard-codes the closed flag. The strict
mapping rests on the source's own `>`/`<` operators (vesting.hl:21,28), PAS-16's
by-helper rule, and these vendored semantics."
Evidence: my reads cited in §4.1/§4.4; the same unit's cabol LIMITATIONS :27
already cites `vendored helios.js:27327-27330` — the contradiction is internal
to the unit record.

## 7. Advisory notes (apply with F-1/F-2; not verdict-changing on their own)

- **A-1 — scope the exactness claim / add the defensive one-tick note.** Header
  :35-36 "The Claim arm is exactly the source relation" holds for every
  ledger-reachable lower-bound class (NegInf; closed-finite — §4.1) but not for
  the synthetic open-finite class, where the raw Helios read (`b`) and the
  surface effective view (`b+1 ms`) diverge by one tick in the weaker
  direction. Sibling karda (:46) and cardalog (:34) sections record this class;
  the pascard record should too (one sentence in header and/or LIMITATIONS,
  e.g. "exact on every ledger-reachable bound class; the synthetic open-finite
  class diverges one tick weaker, as recorded by the sibling languages").
- **A-2 — "CU-039's CANCEL arm is the direct accepted precedent" (LIMITATIONS
  :63).** The shape citation is accurate (CU-039 `.pascard:82-85`: signer-only
  `Cancel: begin require Context.Tx.SignedBy(owner); accept end`, read this
  session), but CU-039 is a same-wave sibling that had not been reviewed at
  authoring time (its w1-r1 ACCEPT postdates the W1 authoring commit
  `6697c680e`); reword to "sibling W1 shape precedent" or cite the pilot's
  accepted policy-less-arm precedent (CU-005 `Withdraw` arm, PAS-18 DO) instead.

## 8. Controller-routed observations (not artifact corrections; consistent with sibling dispositions)

- **O-1 — lane-id scheme split.** Header :60 `lane: w1-cc-0204-pascard`
  (CC-row-based) vs coverage.jsonl CU-204 pascard `"lane": "w1-cu-204-pascard"`
  (unit-based) vs PAS-21(2)'s prescribed `wave-<unit-slug>-pascard`. Wave-wide,
  not this artifact's defect: my own census — CU-021 `.pascard:52`
  `w1-cc-0021-pascard`, CU-022 `:58` `w1-cc-0022-pascard`, CU-039 `:60`
  `w1-cc-0039-pascard` (all read) vs coverage rows `w1-cu-021/022/039-pascard`
  (read). STATUS.md item 2 queues the reconciliation "once at the wave
  integration gate"; pilot-t17 S-9 (:424-427) concurs ("verified as real, keep
  it at the integration gate"). Same disposition as the completed CU-021/CU-022/
  CU-039 pascard reviews (their O-1/O-3 notes). A per-artifact REVISE here
  would fight the wave's own pin.
- **O-2 — date split.** Header :59 `date: 2026-09-22` (wave-wide work-order pin
  — identical in CU-021 `:51`, CU-022 `:57`, CU-039 `:59`) vs SOURCE.md :12
  "Translation date: 2026-09-23" and coverage row `"date": "2026-09-23"`
  (controller assembly; W1 authoring commit `6697c680e`). Controller-owned
  reconciliation, same integration-gate item; the header carries a translation
  date per A1. Not an artifact defect.
- **O-3 — erratum propagation (wave-record hygiene).** The false F-1 claim also
  sits in the adabasic LIMITATIONS (:13 "The pinned repo's off-chain tx builder
  sets no validity range"; :18 "no time/valid/range/slot/deadline matches in
  vesting/pages/api/vesting.ts or components") and was certified "**TRUE** ✓"
  in the completed `reviews/w1-r1/CU-204-vesting-adabasic/REVIEW.md` (:99 "the
  pinned drivers set **no** validity range at all — verified"; :249 grep over
  `pages/api/vesting.ts`, `components/`, `src/deploy-vesting.js` → "zero
  matches") — a grep scope that excludes `pages/index.tsx`, where the builders
  live. The certification is wrong; the controller should erratum that dossier's
  claim table and sweep the CU-204 unit records (all five languages) for the
  same sentence. The adabasic artifact's *policy* conclusions are unaffected
  (the windows are deadline-independent), so this is record hygiene, not a
  re-review trigger — controller's call.

## 9. Checks run (this session, in order)

1. `shasum -a 256` on artifact + corpus source → both match the mandate
   (`718cba…`, `035686…`).
2. Read artifact (85-line Read; `wc -l` 84), vesting.hl IN FULL, SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/pascard.md
   (PAS-01…PAS-21), locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`.
3. **Parse gate reproduction:** `_build/install/default/bin/pascard parse
   examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.pascard`
   → `name: Vesting / params: [Context] / body: [case]`, `EXIT=0` —
   byte-identical to VERIFICATION.md:39-42.
4. Read FC01 claim/refund, FC05 vault, FC06 port, FC07 port pascard examples
   (full text, line-numbered).
5. Pinned-repo reads (corpus, read-only): `vesting/pages/api/vesting.ts` (full),
   `vesting/src/deploy-vesting.js` (full), `vesting/pages/index.tsx:330-400,
   420-490` + grep line numbers (:243, :367, :380-385, :454, :467-472),
   `vesting/components` + `vesting/pages` validity grep (matches only in
   index.tsx), `vesting/src/helios.js` :24715-24722, :25143-25156,
   :27300-27360, :32710-32730, `LICENSE` (MIT, Context Solutions Inc.),
   `find` over `vesting/` (file census).
6. Corpus cardano-foundation drivers: `cardano-templates/cbc86fc5d5a2/vesting/
   offchain/meshjs/vesting.ts:210-225` and `offchain/pycardano/vesting.py:448-478`
   — both cited passages verbatim-confirmed at the cited lines.
7. Precedent artifacts read: CU-005 `.pascard:50-58` (StartsAfter at :55),
   CU-041 `.pascard:42-56` (shell 2; StartsAfter at :52), CU-039 `.pascard:55-88`
   (shell 2; signer-only Withdraw :75-78 and Cancel :82-85 arms), CU-112
   `.pascard:43-52` (shell 2). Sibling W1 headers grepped (CU-021/CU-022/CU-039
   `lane:`/`date:` tokens).
8. Ledgers (READ-ONLY, no writes): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
   (CU-204 pascard row + CU-021/022/039/207/208 pascard rows), `units.jsonl`
   (CU-204 row), `review-log.jsonl` (schema sample; `grep -c CU-204` → 0;
   pilot CU-005/CU-041 pascard targets present), `STATUS.md:45-62` (items 1-5),
   `waves/W1-selection.md` (CU-204 row :68, ladder :86).
9. Baseline-pin fidelity: `git cat-file -t 2c2700dcc…` → commit; `git diff
   --stat 2c2700dcc…HEAD -- src/pascard` → empty; `pascard_main.exe` mtime
   Sep 14 08:44 vs last `src/pascard` commit `2a52e488c` 2026-09-13 23:49.
10. Phase 8 authority: `PHASE8-DESIGN-ACTIONS.html` — "PasCard LOCKED"
    fc01-pascard section extracted (helper vocabulary `SignedBy`,
    `StartsAtOrAfter`; checked-cast semantics), pascard grep index (LD-P2/P3/P4).
11. pilot-t17 `REVIEW.md:420-432` (S-9 lane-id disposition; §4a/S-8 context).
12. Register validity-vocabulary census: `grep Validity` over all
    `examples/family/contracts/*/pascard/*.pascard` + locked fixture → only
    `StartsAtOrAfter`/`StartsAfter`; before-form grep
    (`StartsBefore|EndsBefore|Before\(|EarlierThan`) → NONE. Grounds the
    Cancel-fence capability gap.
13. `src/pascard` StartsAfter grep (context only; sanction rests on the
    registers/style guide, not the route).
14. Sibling dossiers read AFTER my own analysis (calibration only): CU-204
    adabasic + cardalog REVIEW.md (greps + cited passages), CU-021/CU-022/CU-039
    pascard REVIEW.md (verdict headers + lane-id/date disposition notes),
    CU-204-vesting-cardalog SHA256SUMS (format precedent).

## 10. Not checked / out of scope

- The other four language artifacts of CU-204 (.abas/.cabol/.clog/.karda) —
  other reviewers' mandates; consulted only where their LIMITATIONS text bears
  on pascard claims (F-2's internal contradiction, A-1's sibling records).
- W1 authoring work-order text: not committed in the repo (same limitation the
  CU-039 reviewer recorded); the `lane:`/`date:` pin inference rests on the
  wave-wide sibling census, not the work order itself.
- Helios versions other than the pinned vendored `vesting/src/helios.js`.
- Ledger-context construction inside the Cardano node (the "open-finite lower
  bounds are not ledger-constructible" premise rests on the tx-body validity
  model as stated by the two sibling reviews' analyses + the vendored library's
  closed-flag hard-code; I did not trace node code).
- No build, no dune, no make run (mandate); no corpus code executed; nothing
  written outside this dossier directory; no campaign ledger modified (all
  ledger access was read-only).
- review-log.jsonl rows for pilot CU-005/CU-041 pascard exist (targets seen);
  their per-round verdict values I did not extract — the precedents' authority
  here is PAS-16/PAS-18's own DO-citations plus the artifacts' current accepted
  state, both verified directly.

## 11. Verdict

**REVISE** (round 1 of max 2; a fresh revise lane applies §6 F-1/F-2 and,
advisedly, §7 A-1/A-2; code block untouched; re-run and re-record the parse
gate). **a6_confirmed: true.** On corrected re-review with F-1/F-2 applied the
artifact stands recordable as **accepted** (route parses clean; no
pending-route qualification needed). Zero fidelity, surface-legality,
idiomaticity, license/provenance or parse-evidence defects; the two blocking
findings are false factual claims in the records, quoted and corrected above
with exact evidence.
