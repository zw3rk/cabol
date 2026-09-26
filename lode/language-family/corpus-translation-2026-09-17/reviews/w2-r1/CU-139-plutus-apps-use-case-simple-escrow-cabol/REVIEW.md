# REVIEW — CU-139-plutus-apps-use-case-simple-escrow x cabol (W2 round 1, campaign plan T-21)

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.cabol`
- Artifact sha256: `13ae4094223ab1039a279d3d965b93b26c6c8a7cf43d7bd78774eea378eab353` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0139 (plutus-apps use case — Simple escrow), category Escrow, license Apache-2.0
- Source of record: `IntersectMBO/plutus-apps` @ `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, `plutus-use-cases/src/Plutus/Contracts/SimpleEscrow.hs`, sha256 `04399cfeb4f7be6fec3c07ea847261e06601520c09c0b2680e9584102cc0b756` (verified this session with `shasum -a 256` on the local corpus checkout; read IN FULL — 188 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git cat-file -t` → `commit`, this session)

Zero blocking findings in all six rubric classes. Non-blocking observations O-1..O-3 at the
end; none requires an artifact change, and per rubric §2 ACCEPT stands ("the artifact stands
as-is").

## Reviewer identity

Model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max; date
2026-09-22 per the review dispatch (review executed 2026-09-26); reviewer lane `reviewer
cu-139 x cabol`; W2 review round 1 (campaign plan T-21); review provider per the user's
2026-09-24 third substitution (CLAUDE.md). Reviewer is not the author lane
(`w2-cu-0139-cabol`, artifact header line 11). The translator's self-report is not in the
repo and was not requested or reconstructed; SOURCE.md / LIMITATIONS.md / VERIFICATION.md
were treated as controller-assembled claims, audited against reality, and credited as
nothing else (bias control, plan §9). Writes this session: only this REVIEW.md and the
sibling SHA256SUMS in this dossier directory. No campaign ledger, artifact, corpus file, or
compiler source was modified.

## Class 1 — Fidelity: PASS (blocking class, no finding)

Source read IN FULL this session (corpus checkout path above; 188 lines). The on-chain
policy is `validate` (SimpleEscrow.hs:109-126), dispatched on `Action` (67-68), with
`EscrowParams` as datum (96). Full policy mapping:

| Source (SimpleEscrow.hs) | Disposition | Evidence |
|---|---|---|
| `EscrowParams` 4 fields in order — payee, paying, expecting, deadline (48-58); `unstableMakeIsData` (184) → Constr 0, positional | Declared positionally, order preserved | artifact 143-149: `03 ESCROW-DATUM USAGE DATA TAG 0 OPTIONAL.` with `04 PAYEE PIC X(28) USAGE PAYMENT-KEY-HASH`, `04 PAYING USAGE DATA`, `04 EXPECTING USAGE DATA`, `04 DEADLINE USAGE POSIX-TIME`; banner 29-35 documents indices 0-3 |
| `data Action = Redeem \| Refund` (67-68); `unstableMakeIsData` (186) → Constr 0 Redeem [], Constr 1 Refund [] | Correct positional tags | banner 36-37; arms `WHEN CONSTR 0 ()` (161) / `WHEN CONSTR 1 ()` (175) / `WHEN OTHER` reject (187-188) |
| Typed validator (101-106) NOT parameterized; datum decode precedes policy | Missing datum rejects on the boundary exactly as the source's decode failure | artifact 159 `IF ESCROW-DATUM IS NOT OMITTED` / 191-192 `ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (LOCK:47-55 pattern) |
| Redeem `notLapsed` = `deadline params `after` txInfoValidRange txInfo` (114), trace "escrow-deadline-lapsed" (117) | **Expressed, decision-exact on every bound class** (derivation below) | artifact 166-167 `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE DEADLINE OF ESCROW-DATUM` |
| Redeem `paid` = `valuePaidTo txInfo (unPaymentPubKeyHash $ payee params) `geq` expecting params` (116), trace "escrow-not-paid" (118) | **Inexpressible; keyed fail-closed (CBL-28(b))** after the expressible prefix | artifact 168-174 `REJECT BECAUSE "ESCROW-NOT-PAID LEG NOT EXPRESSIBLE"`; banner 71-85; LIMITATIONS.md cabol entry 1 |
| Refund `signed` = `txInfo `txSignedBy` unPaymentPubKeyHash (payee params)` (121), trace "escrow-not-signed" (124) | **Expressed, exact** — the code checks the *payee* | artifact 179-180 `VALIDATE SIGNATURE OF PAYEE OF ESCROW-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (LOCK:48-49 shape) |
| Refund `lapsed` = `(deadline params - 1) `before` txInfoValidRange txInfo` (123), trace "refund-too-early" (126) | **Expressed, decision-exact on every bound class** (derivation below) | artifact 185-186 `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER DEADLINE OF ESCROW-DATUM` (LOCK:50-51 shape) |
| Unknown redeemer shape | Source: `Action` decode failure → reject. Artifact: `WHEN OTHER REJECT` | artifact 187-188 |
| Inline refund comment says "person that locked value" (120) while code checks the payee (121) | Code translated; comment discrepancy disclosed, no policy deviation | banner 46-51; LIMITATIONS.md cabol entry 6 |
| Dead commented-out duplicate `-- && traceIfFalse "refund-too-early" lapsed` (125) | Not carried (comment, not policy); recorded | LIMITATIONS.md cabol entry 5; verified source:125 is commented out |
| `paying` read only by the wallet driver `lockEp` (133), never by `validate` | Field kept for datum-ABI fidelity (position is the encoding, CBL-09), unread on-chain — mirrors the source | artifact 147; banner 32-33; LIMITATIONS.md cabol entry 3 |
| Off-chain: endpoint schema (62-65), lockEp/redeemEp/refundEp (130-182), client time pre-check (157), `modifiesUtxoSet` guard (176), error/success types | Out of on-chain scope; recorded | banner 102-107; LIMITATIONS.md cabol entry 4 |

### Time-fence derivations (independently re-derived this session)

Helper ground truth, pinned corpus checkout `IntersectMBO/plutus c3077e3665ff`
`plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs` (sha256
`9e3da7bcb27794ea9ae0da12b3922b0ef0c31b3614298f4c812a20b4aab69b35`, this session):

- `before h (Interval f _) = lowerBound h < f` (425-427); `after h (Interval _ t) =
  upperBound h > t` (430-432); `lowerBound a = LowerBound (Finite a) True` (298-299);
  `upperBound a = UpperBound (Finite a) True` (304-305).
- `Ord (UpperBound a)` / `Ord (LowerBound a)` compare **via the inclusive projections**
  (261-264, 277-280: `b1 `compare` b2 = inclusiveUpperBound b1 `compare`
  inclusiveUpperBound b2`, and mirror), with `inclusiveUpperBound`: closed → v, open finite
  → `pred x`, PosInf unchanged (169-175). So on integer POSIXTime both fences reduce
  *definitionally* to inclusive-endpoint comparisons.

Redeem fence `deadline `after` range` ⟺ `Finite d > inclusiveUpperBound rangeUpper`:
closed upper u ⟺ u < d; open upper u ⟺ d > u−1 ⟺ u ≤ d; PosInf upper → False (reject).
Compiler `IS BEFORE` (`src/cps/transform_validate.ml:401-443`, read this session):
`ValidateTimeBefore` accepts iff `effective end < expiry` with effective end = value
(closed) / value − 1 (strict) via `bound_effective_endpoint ~dir:(-1)` (76-103; module doc
48-57); PosInf fails the `PUnIData` chain → reject. **Identical acceptance on all three
classes.** Spelling sanctioned: LOCK verb family (LOCK:50-51), pre-lock grammar
(`src/parser/parser.mly:1871` `VALIDATE TIME_RANGE IS BEFORE id`), CBL-18, the r1-ACCEPTed
CU-005 idiom (`CU-005-….cabol:127-128`, read this session; its pilot-r1 cabol REVIEW.md
header reads **VERDICT: ACCEPT**), the CU-022 round-1 R-1 prescription and round-2
confirmation (`reviews/w1-r1/CU-022-…-cabol/REVIEW.md` F-1; `reviews/w1-r2/CU-022-…-cabol/
REVIEW.md`:112 "exact on ledger class (F-1 repaired)"), TIME_VALIDATION_GUIDE.md:70-71
("This will compare RANGE-END < EXPIRY / VALIDATE TIME-RANGE IS BEFORE EXPIRY.").

Refund fence `(d−1) `before` range` ⟺ `Finite (d−1) < inclusiveLowerBound rangeLower`:
closed lower b ⟺ d−1 < b ⟺ b ≥ d; open lower b ⟺ d−1 < b+1 ⟺ b+1 ≥ d; NegInf lower →
False (reject). Compiler `IS AT OR AFTER` requires the effective interval start ≥ the
deadline (Phase 8 authority text, cited identically in the CU-022 w1-r2 dossier:129-130;
LOCK:50-51 uses the verbatim verb for the same vesting deadline fence; Phase 8: "A closed
lower bound t yields t; an open lower bound yields t + 1 millisecond. Infinite or malformed
lower bounds reject when that checked view is evaluated" — extracted from
PHASE8-DESIGN-ACTIONS.html this session). **Identical acceptance on all three classes,
including the source's −1 offset.**

### The paid-leg gap and the posture choice (CBL-28 adjudication)

The inexpressibility claim is verified, not credited: the shipped probe
`value-paid-to-pubkey` requires `(pkh, policy, name)` — one asset class
(`src/cps/transform.ml:2741-2756`, registration table 3565-3582, both read this session) —
and no shipped construct reads asset classes or quantities out of a datum-carried runtime
`Value` (CBL-25 final bullet). Rung (a) (expressible subset: fence only) would accept
transactions that drain the escrow without paying the payee — precisely the "authorize
unverified state transitions" trigger of CBL-28(b), so fail-closed is the mandated rung,
placed after the full expressible prefix (the fence) and keyed to exactly the missing leg —
the CU-138 script-target-arm pattern (`CU-138-….cabol:328-329`, read this session). The
declined alternative (relocating `expecting` to WORKING-STORAGE deployment constants) would
move the locker's per-lock price choice to the deployer — misrepresenting a source whose
validator is deliberately NOT parameterized (101-106; `DatumType Escrow = EscrowParams`,
96) — and would still be narrower than the source's multi-asset `geq`. The lane disclosed
this trade-off (LIMITATIONS.md cabol lane-uncertainties item 1); the posture is upheld.

Net acceptance relation as stated in banner 87-94 and LIMITATIONS.md cabol entry 1 is
**verified correct**: redeem arm strictly stronger (rejects every redeem, including every
redeem the source accepts); refund arm neither weaker nor stronger (both legs
decision-exact, including the −1 offset); datum boundary rejects exactly the source's
decode failures.

No silent simplification found; every dropped or narrowed source element is recorded in
LIMITATIONS.md. Purpose preserved: spending (source is a ScriptContextV2 spending
validator; artifact declares TAG 1 SPENDING-INFO and `* purpose: spending`, banner line 8).

## Class 2 — Surface legality: PASS (blocking class, no finding)

Form-by-form inventory against LOCK (sha256 `e04afa5e…379e3c`, re-verified this session,
matching the style-guide pin), Phase 8 LD-C3, and the style guide:

- Four divisions in fixed order, one contract, `END CONTRACT CU-139-SIMPLE-ESCROW.`
  (artifact 13/109/113/151/194) — CBL-01; LOCK:1-5,55.
- Column discipline: Area A col 8 for divisions/`01` levels, col-7 `*` full-line comments,
  `*>` inline tails, zero tab characters (checked with `grep -c "$(printf '\t')"` → 0);
  CBL-02/CBL-23.
- Tagged positional LINKAGE (116-149) is LOCK:10-43 **slot-for-slot**: `01 SCRIPT-CONTEXT
  USAGE DATA TAG 0`; `02 TX-INFO USAGE DATA TAG 0` with the 16 positional slots in LOCK's
  exact order (FILLER leaves with `*>` comments identical in text and position, 118-135);
  `03 TIME-RANGE USAGE POSIX-TIME-RANGE` (125, named TIME-RANGE per CBL-18);
  `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (126-128); `02 REDEEMER
  USAGE DATA` (137 = LOCK:31); `02 SPENDING-INFO USAGE DATA TAG 1` (139 = LOCK:34, the one
  purpose declaration per LD-C3 — Phase 8 HTML lines 584-589, read this session:
  "SCRIPT-PURPOSE cannot accompany this linkage description"; artifact correctly omits
  SCRIPT-PURPOSE and states `* purpose: spending` in the banner, CBL-04); `03 SPENDING-REF
  USAGE DATA TAG 0` + `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER`
  (140-142 = LOCK:35-37); `03 ESCROW-DATUM USAGE DATA TAG 0 OPTIONAL` (145 = LOCK:40
  pattern) with typed nested leaves `PAYEE PIC X(28) USAGE PAYMENT-KEY-HASH` (146 =
  LOCK:41-42) and `DEADLINE USAGE POSIX-TIME` (149 = LOCK:43).
- Named opaque `USAGE DATA` leaves for the two Value-typed datum fields (147-148):
  sanctioned by LOCK:31 (named `02 REDEEMER USAGE DATA.`) and the r1-ACCEPTed CU-005
  variable-shape precedent (`CU-005-….cabol` `04 HIGHEST-BIDDER USAGE DATA.` / `04
  ASSET-NAME USAGE DATA.` inside the TAG 0 OPTIONAL datum group, read this session at lines
  102-109). No VALUE usage exists on the locked surface (LOCK usages exhausted: DATA,
  POSIX-TIME-RANGE, PAYMENT-KEY-HASH, BYTE-STRING, INTEGER, POSIX-TIME) — the LIMITATIONS
  claim is accurate.
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (151 = LOCK:45); named verb-shaped paragraph
  `VALIDATE-ESCROW` (152) — CBL-06/CBL-20.
- `IF … IS NOT OMITTED … ELSE … END-IF` (159-193 = LOCK:47-55) — CBL-13.
- `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 () / WHEN CONSTR 1 () / WHEN OTHER REJECT /
  END-EVALUATE` (160-189): FC05:68-88 construct (CBL-15) with WHEN OTHER mandatory per
  CBL-14; empty bind lists `()` for zero-field constructors are the attested campaign
  spelling — CU-005:119/129/133, CU-006:167/173/184, CU-007:200, CU-008:162/180, and the
  same-source-family sibling CU-138:234/237 (all grepped this session).
- `VALIDATE SIGNATURE OF … OF ESCROW-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (179-180 =
  LOCK:48-49) — CBL-17; qualified `OF` access — CBL-12.
- `VALIDATE TIME-RANGE … IS BEFORE …` (166-167) and `… IS AT OR AFTER …` (185-186):
  sanction trail per the class-1 derivation (LOCK verb family, parser.mly:1871, Phase 8
  checked views, CU-005 r1-ACCEPT, CU-022 r2, CBL-18); `IS AT OR AFTER` is LOCK:51
  verbatim, pending-route by design.
- `REJECT BECAUSE "<literal>"` on every policy rejection (173-174, 188, 192), distinct
  reason literals; `ACCEPT` last after END-EVALUATE (190) — CBL-07; structure identical to
  CU-138:232-247.
- No invented syntax, no host-language paths, no pseudo-imports, no COPY, no embedded UPLC,
  no WORKING-STORAGE scratch (none needed; LOCK has none) — A7/CBL-24/CBL-25 clean.

Route behavior cross-check (per the ask, behavior is NOT the legality test): the pre-lock
grammar attests `IS BEFORE` (parser.mly:1871) but not `IS AT OR AFTER`, and neither LOCK
nor this artifact is expected to parse on today's route — the artifact's rejection stems
from the sanctioned `USAGE DATA TAG 0` line (116), the same sanctioned form that makes LOCK
itself fail at 10:36 (style guide A6 caveat, sections/cabol.md:25-29).

## Class 3 — Idiomaticity: PASS (quality class, no finding)

Reads as LOCK with FC05 dispatch — the campaign's locked idiom. Naming:
`CONTRACT-ID. CU-139-SIMPLE-ESCROW.` derived from the unit id (CBL-20); paragraph
verb-noun; PIC conventions follow LOCK/FC (PIC X(28) key hash, X(32) tx id; CBL-22);
numbered policy steps in col-7 comments inside arms (CBL-23 DO, FC04:49-70 pattern); long
provenance/datum banner is the FC05:6-32 long-form DO. No non-idiomatic-but-legal construct
found; no style-rule citation warranted.

## Class 4 — Honesty: PASS (blocking class, no finding)

Every testable SOURCE.md / LIMITATIONS.md claim was audited against reality and held:

- sha256 pins (artifact header line 6, SOURCE.md line 9): both verified this session.
- All source line citations in the banner (48-58, 62-65, 67-68, 96, 101-106, 109-126, 114,
  116, 120-121, 123, 125, 130-182, 133, 157, 165, 176): spot-verified verbatim against the
  pinned source (e.g. :116 is exactly the `valuePaidTo … geq expecting` line; :125 is
  exactly the dead commented-out duplicate; :121 checks the payee while :120's comment says
  "person that locked value").
- Interval.hs pin (banner 53-57): `before`/`after` bodies verified at
  Interval.hs:425-432 in the pinned corpus checkout; the closure-projection Ord instances
  (261-280) independently confirm the banner's "reduces on integer POSIXTime" claims.
- "shipped value probes … each name one asset class" (banner 74-76): verified at
  `src/cps/transform.ml:2741-2756` (`value-paid-to-pubkey requires (pkh, policy, name)`)
  and the registration table at 3565-3582.
- "no VALUE usage exists on the locked surface" (banner 96-100, LIMITATIONS entry 2):
  verified against LOCK's full usage inventory.
- Precedent citations: CU-005 r1-ACCEPT (pilot-r1 dossier header read: "VERDICT: ACCEPT …
  a6_confirmed: true"; idiom verified at CU-005:127-128); CU-022 "r2 R-1 prescribed it over
  the tx-valid-to CALL" (w1-r1 F-1 finding and w1-r2 confirmation read); CU-138
  script-target-arm and refund-fence patterns (artifact read in full); TIME_VALIDATION_GUIDE
  :70-71 (verified verbatim).
- "Parse/compile checks not run per ask … layout checks only" (LIMITATIONS entry 7) vs
  VERIFICATION.md's recorded mechanical gate: consistent — the lane ran no parsers (its
  work-order interlock), the controller ran the mechanical gate; my own reproduction
  matches VERIFICATION.md exactly. My independent layout check (tabs → 0; col-7 comment
  `*`; Area A col 8; one 87-column banner line, matching the accepted sibling convention —
  CU-138:62 and CU-005:409 are likewise 87 columns) corroborates.
- Lane uncertainties (LIMITATIONS.md cabol final paragraph): framed as disclosures, each
  verified accurate where testable (posture choice, IS BEFORE pinning provenance,
  parse-not-run-by-lane).
- Net acceptance relation stated with the exact weaker/stronger sentence CBL-28 requires;
  verified correct (class 1).

No overstated fidelity, no missing limitation found, no fake verification data.

## Class 5 — License/provenance: PASS (blocking class, no finding)

Header banner lines 1-12 carry every A1 field: unit-id, corpus-row, source-repo,
source-commit, source-path, source-sha256, license (Apache-2.0 — matches the corpus row; no
GPL/AGPL A8 decision needed), purpose, base-commit (verified to exist in history),
date, lane, reviewer. `CONTRACT-ID.`, `AUTHOR.`, `DATE-WRITTEN.` present (CBL-03). Reviewer
token `queued` is correct for an artifact not yet through a review round (CBL-30(1); this
is W2 round 1 — no prior verdict exists for this artifact). Lane id `w2-cu-0139-cabol` is
unit-based per CBL-30(2) and matches the sibling convention (`w2-cu-0138-cabol`). W2
selection verified (`waves/W2-selection.md:84` row 19 = CU-139, Escrow, Apache-2.0,
correct repo/path; `:187` confirms the `W0-candidate` wave tag SOURCE.md reports).
SOURCE.md cabol section (lines 23-27) matches reality (artifact path exists, purpose
spending, provenance verified).

## Class 6 — Parse evidence: PASS (blocking class, no finding); A6 determination

VERIFICATION.md cabol section records: command `dune exec cabol -- parse <artifact>`
(executed via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at `:116:36` ("Syntax error" on `01
SCRIPT-CONTEXT USAGE DATA TAG 0.`).

Reproduced this session, exact command from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.cabol
examples/…/CU-139-plutus-apps-use-case-simple-escrow.cabol:116:36: examples/…/CU-139-plutus-apps-use-case-simple-escrow.cabol:116:36: Syntax error
 116 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT: 1
```

Exit code and diagnostic line/column match VERIFICATION.md verbatim (including the doubled
location prefix the tool emits). **A6 determination: a6_confirmed = true** — (a) every
locked-surface form the artifact uses is authority-sanctioned (class-2 inventory: each
rejected-line form traces to LOCK, Phase 8 LD-C3, the style guide, or r1-ACCEPTed campaign
precedent), and (b) the parse failure is reproduced and logged in VERIFICATION.md. The
rejection stems from the sanctioned `USAGE DATA TAG 0` line — the identical form and error
(`Unknown keyword '0'`) that LOCK itself produces at 10:36 per the style-guide A6 caveat.
This is accepted-pending-route evidence, not a defect; no weakening was demanded.

## Checks run (all this session)

1. `shasum -a 256` artifact → `13ae4094…ab353` (matches ask pin). PASS.
2. `shasum -a 256` corpus source `SimpleEscrow.hs` → `04399cfe…0b756` (matches ask/corpus
   record/header). PASS.
3. `shasum -a 256` LOCK `test/family/locked_fc01/family_vesting_claim.cabol` →
   `e04afa5e…379e3c` (matches style-guide pin). PASS.
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic `116:36 Syntax
   error / Unknown keyword '0'` (matches VERIFICATION.md). PASS.
5. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`. PASS.
6. Read IN FULL: SimpleEscrow.hs (188 lines); the artifact (194 lines); LOCK (56 lines);
   CU-138 cabol artifact (348 lines); SOURCE.md / LIMITATIONS.md / VERIFICATION.md;
   REVIEW-RUBRIC.md; sections/cabol.md; FC05 and FC06 `ref.cabol`.
7. Excerpt reads (grep/sed): CU-005 cabol 95-140 (IS BEFORE idiom, empty binds, opaque
   USAGE DATA leaves); CU-005 pilot-r1 cabol REVIEW.md header (ACCEPT); CU-022 w1-r1
   REVIEW.md F-1 (R-1 prescription); CU-022 w1-r2 REVIEW.md 112-137 (sanction analysis);
   TIME_VALIDATION_GUIDE.md 64-72; `src/cps/transform_validate.ml` 40-110 and 384-443
   (`bound_effective_endpoint`, `ValidateTimeBefore`); `src/cps/transform.ml` 2741-2756,
   3560-3600 (probe signature + registration table); `src/parser/parser.mly` 94, 1857-1873
   (VALIDATE productions; `IS BEFORE` attested, `IS AT OR AFTER` absent — locked
   pending-route form); pinned `Interval.hs` 150-200, 255-306, 415-435 (inclusive-bound
   projections, Ord instances, bound constructors, before/after); PHASE8-DESIGN-ACTIONS.html
   LD-C3 rows/lines 142, 496, 584-589 and the open-lower-bound sentences;
   W2-selection.md 41, 84, 95, 110, 187; w2-r1 dossier directory listing (no prior CU-139
   cabol review); review-log.jsonl grep `cu-139` → no prior entries.
8. Layout checks on the artifact: `grep -c "$(printf '\t')"` → 0 tabs; col-7 `*` comment
   column spot-check; Area A (7 leading spaces) on division/`01` lines; `awk` width scan →
   one 87-col banner line (line 6, source-sha256), matching the accepted sibling convention
   (CU-138:62, CU-005:409). PASS.

## What I did NOT check

- No `dune build` / `make` run (forbidden by the ask); the compiler's `IS BEFORE` /
  `IS AT OR AFTER` semantics were verified by reading `src/cps/transform_validate.ml` at
  the working tree, not by executing compiled UPLC. The parse route itself reports no
  missing/stale executable (check 4 ran the installed binary successfully).
- The corpus plutus checkout `c3077e3665ff` was not independently proven to be the exact
  plutus revision plutus-apps `dbafa0d` builds against (the lane disclosed the same); the
  checkout is the corpus's own pin and the before/after + Ord-instance texts verified there
  are the ones the sibling CU-138 lineage cites.
- The sibling-language artifacts of this unit (.abas/.clog/.karda/.pascard) were not
  reviewed — one artifact per ask.
- Compiled-validator execution units / on-chain behavior: out of scope for the translation
  review (no `pluc` run; not named by the ask).
- The `Enum POSIXTime` instance chain behind `pred`/`succ` in `inclusive*Bound` (the
  `Enum a` constraint is visible at Interval.hs:261/277; the POSIXTime instance itself was
  not opened — immaterial to the acceptance-relation verdict since both sides use the same
  arithmetic).

## Non-blocking observations (no artifact change required)

- O-1: Header `* date: 2026-09-24` / `DATE-WRITTEN. "2026-09-24"` vs SOURCE.md
  "Translation date: 2026-09-26" — the same convention as the CU-138 sibling (lane
  authoring date vs controller W2-gate assembly date). Consistent; no action.
- O-2: The source's `traceIfFalse` diagnostic labels (escrow-deadline-lapsed :117,
  escrow-not-signed :124, refund-too-early :126) have no message channel on the locked
  surface for VALIDATE failures (the compiler emits its own located errors); they are not
  policy-bearing and the accepted CU-005/CU-022 convention does not treat them as policy.
  The one label attached to the inexpressible leg is preserved in spirit by the keyed
  literal "ESCROW-NOT-PAID LEG NOT EXPRESSIBLE". Recorded here for completeness; the
  cardalog/pascard lanes of this unit recorded the equivalent note explicitly.
- O-3: Banner line 6 is 87 columns (the 64-hex source-sha256 field); LOCK stays ≤80 but the
  accepted campaign siblings carry the identical 87-col sha256 line (CU-138:62, CU-005:409).
  Convention-consistent; no action.
