# REVIEW — CU-159-cardano-open-oracle-protocol x adabasic (W5 r1)

- **Verdict: ACCEPT** — zero blocking findings in all six rubric classes; three
  non-blocking observations (O-1..O-3) recorded for the controller, no
  correction required for acceptance. Per the verdict law and A6, record as
  **accepted-pending-route**: every locked-surface form used is
  fixture/authority/style-guide-sanctioned and the pre-lock route's rejection
  is reproduced by this reviewer and logged in VERIFICATION.md.
- **a6_confirmed: true** — (a) every form in the artifact body
  (`CONTRACT` / `TARGET PlutusV3` / `VALIDATOR` / indented
  `SPENDING CONTEXT Ctx` / apostrophe comments / indented `REJECT "…"` /
  `END VALIDATOR` / `END CONTRACT`) is sanctioned by the locked fixture
  (`test/family/locked_fc01/family_vesting_claim.abas`, sha256 re-verified
  below), the Phase 8 authority (LD-A3 boundary table; LD-A4 supplemental
  `REJECT "…"` example), and the style guide (ABA-01/03/04/06/17/18); and
  (b) the parse failure is reproduced and logged (§6 below).
- **Reviewer identity:** model GLM-5.3
  (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md) after the Kimi allowance was exhausted; date
  2026-09-29; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present this session: `git log --oneline -1 2c2700dcc…` →
  `2c2700dcc review(stage0): accept finite R4 exit correction`); W5 review
  round 1 (campaign plan T-21). Reviewer is not the author lane.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.abas`
  (146 lines, 1169 words, ASCII; sha256 verified below).
- **Source of record:** `mlabs-haskell/cardano-open-oracle-protocol` @
  `5f8f97e1b8ba35f60e0dae44d0bd79560c96aacf`,
  `coop-plutus/src/Coop/Plutus.hs` — **read in full this session** (683
  lines; sha256 verified below). Sibling files `Coop/Plutus/Types.hs` and
  `Coop/Plutus/Aux.hs` at the same pin were read for the citation audit;
  `resources/sample.json` was read to ground O-1.

---

## 1. Fidelity (rubric class 1 — blocking) — PASS

The pinned module defines six script entries — three spending validators
(`fsV` :39-43, `certV` :396-400, `exampleConsumer` :608-682) and three
minting policies dispatched on Burn/Mint redeemers (`mkFsMp` :46-53 with
`fsMpBurn` :66-97 / `fsMpMint` :105-139, `mkCertMp` :403-410 with
`certMpBurn` :423-470 / `certMpMint` :482-504, `mkAuthMp` :507-514 with
`authMpMint` :522-536 / `authMpBurn` :542-555) — plus shared helpers
(`phashInput` :212-220, `validateAuthInputs` :233-263, `parseInputWithAuth`
:270-309, `parseCertReferences` :311-331, `parseRefWithCert` :339-368,
`pmustSpendAtLeastAa` :562-592).

**Subject selection** (disclosed at `.abas:35-43`): the artifact renders
`exampleConsumer` — the only script that reads oracle data, i.e. the
Oracle-category row's consumption boundary — and records the other five
scripts and the helpers as companions in the provenance comments
(`:65-95`). Purpose is not swapped: the module's three minting policies
are recorded as an ABA-20 capability gap (only `SPENDING CONTEXT` is
sanctioned), and the two other spending validators are recorded as
companions. The header purpose token `mixed (spending x3 + minting x3;
built as spending)` (`.abas:8`) follows the accepted CU-143 disclosure
form (`CU-143….abas:8` `purpose: spending/minting (dual-purpose; built as
spending)`). Judged per the rubric on the recording, not the gap: the
recording is exhaustive and accurate.

**Subject policy mapping — every leg verified against the source:**

- `trustedCs` parameter (`:608`) recorded, not relocated (`.abas:108-113`):
  ABA-24(3) relocation is correctly declined because moving trusted-oracle
  selection into spender-supplied datum data changes the policy; no
  `CONST` alternative exists (ABA-16/FAM-2 open decision). Matches the
  accepted CU-060/CU-064 posture.
- spent datum and redeemer bound unused in the source (`:610`
  `plam $ \trustedCs _ _ ctx`) → no `USES`, no `DIM`. Correct: a stand-in
  schema would fabricate a construct with no exercised counterpart; the
  FsDatum actually read lives in a *reference* output this surface cannot
  reach. Matches accepted CU-084/CU-085/CU-060/CU-064/CU-143 no-USES
  posture (CU-085 `.abas:53`: "no USES schema is declared … a stand-in
  schema would fabricate a construct").
- head of reference inputs (`:612`, `:615`) — recorded (`.abas:48-50`).
- trusted-currency gate `phasCurrency` (`:619-620`, Aux.hs:59 — signature
  verified at that exact line) — recorded (`.abas:50-51`).
- FsDatum decode (`:625`) with field types `fd'fs : PData`,
  `fd'fsId : PByteString`, `fd'gcAfter : PExtended PPOSIXTime`,
  `fd'submitter : PPubKeyHash` — verified verbatim against Types.hs:44-55
  (gcAfter is line 51) — recorded (`.abas:51-53`).
- fd'fs map parse (`:628`) and the payload assertions — recorded with
  exact expected literals and correct line cites (`.abas:55-63`):
  "array"=[1,2,3] (:631-636), "boolean"=true (:639-641), "null"=Constr 2 []
  (:644-647), "integer"=123 (:650-652), "big_integer"=Constr 3
  [12300000000000000000000000, 0] (:655-659), "real"=Constr 3 [123123, -3]
  (:662-666), "big_real"=Constr 3 [12300000000000000000000000123, -3]
  (:669-673), "string"="Hello World" (:676-678) — **every literal matches
  the source exactly**; abort-at-:682 recorded (`.abas:62-63`). (Count
  nit → O-1.)
- Posture: the artifact body is a single `REJECT` (ABA-22 rung (b)
  fail-closed), with the rationale comment `.abas:141-143`. Net acceptance
  stated at `.abas:126-133`: "accepts nothing (empty acceptance set;
  strictly stronger than the source on any shared input)" plus an accurate
  statement of the source's own acceptance condition. Independently
  confirmed: a one-statement REJECT body accepts nothing.

**Companion mapping spot-audit — all verified against Aux.hs/Plutus.hs at
the pin:** `pmustBurnOwnSingletonValue` Aux.hs:419-456 (body read: single
currency symbol, single token, minted quantity exactly the negation of the
spent quantity — gloss matches); `pmustBeSignedBy` Aux.hs:295-307 exact;
`pmustValidateAfter` Aux.hs:258-271 exact; fsV/certV sinkhole description
with the source's own TODOs at :37 and :394 (both verified present
verbatim); `pmustSpendAtLeastAa` :562-592 accumulation + blake2b_256 over
concatenated (idx, txId) pairs (verified); mkFsMp/mkCertMp/mkAuthMp branch
line ranges all match. One prose-range nit: `.abas:81` cites "(:233-268)"
for the AUTH-pre-validation, whose driver `validateAuthInputs` spans
:233-263 (the range bleeds into `parseInputWithAuth`'s comment block) —
citation imprecision in a companion note, no policy content affected.

No policy-bearing literal, branch, operator, or state transition of the
rendered subject is missing, altered, or inverted; nothing of the five
unrendered scripts is silently dropped (each branch is individually
recorded with line cites).

## 2. Surface legality (rubric class 2 — blocking) — PASS

Complete code-position inventory of the body (`.abas:135-146`):
`CONTRACT FamilyOpenOracle` (fixture :1; ABA-01/17), `TARGET PlutusV3`
(fixture :2; LD-A3 boundary table row 1 — the locked spelling, not the
pre-lock `Cardano.PlutusV3` of FC00 `port.abas:2`), `VALIDATOR Consumer`
(fixture :5; ABA-04 — name has no ABI effect per LD-A3), indented
`SPENDING CONTEXT Ctx` (fixture :6; LD-A3), apostrophe comments (fixture
:9; LD-A3 — apostrophe is a sanctioned comment form), indented
`REJECT "fact statement consumption cannot be verified on this surface"`
(LD-A4 supplemental example `REJECT "refund is unavailable"`; ABA-06 —
quoted message, no numeric code, no `REQUIRE … ELSE`), `END VALIDATOR`
(fixture :14), `END CONTRACT` (fixture :15). No `USES` line — permitted
(ABA-01 skeleton marks `USES*` optional; CU-084/060/064/085/143 accepted
precedent), and inventing a schema module would violate ABA-03/LD-A3.

Forbidden-token grep (`grep -nE 'WITH |MATCH|WHEN |TRANSACTION_|CONST |FOR
EACH|SUM |WHILE|DO$|GOTO|REM |\*>|%|\(\*|SELECT CASE|IF |REQUIRE|DIM |USES|ACCEPT'`)
→ hits only at `.abas:114,118`, both inside apostrophe comments (prose
explaining why no USES/DIM is written). Zero cross-language leakage, zero
invented syntax; the wave-relevant minting-route trap (v3-pragma +
FC04 mint forms) does not apply — this is a spending shell with no pragma
and no mint forms. Four-space indent, one statement per line, uppercase
keywords; hygiene: 0 tabs, no trailing whitespace, no non-ASCII, no CR
(`file` → "ASCII text").

## 3. Idiomaticity (rubric class 3 — quality) — PASS

- Naming per ABA-17: `FamilyOpenOracle` (Family<Unit><Phrase> PascalCase),
  `Consumer`, `Ctx`.
- REJECT message follows the campaign formula "… cannot be verified on
  this surface" — identical pattern to accepted CU-084 ("spend-mint
  coupling…"), CU-085 ("delegated validation…"), CU-060 ("pyth price
  update…"), CU-064 ("proposal burn…").
- ABA-22 rung (b) posture with in-body rationale comment, matching the
  accepted CU-017/084/060/064/085/143 fail-closed family.
- Max line 81 at line 6 — the sha256 provenance line, the same
  comment-only over-width accepted in CU-027/CU-064 reviews (CU-041 header
  precedent). No ABA-18 breach in substance.

One precedent deviation found — in the controller-assembled companion, not
the artifact — recorded as O-2 below (LIMITATIONS thinness), classified
non-blocking per this round's CU-060 precedent (its O-1 was the same kind
of finding and its verdict was ACCEPT).

## 4. Honesty (rubric class 4 — blocking) — PASS

Every testable claim in SOURCE.md and LIMITATIONS.md (adabasic section)
audited; nothing fabricated, nothing overstated in substance, no fake
verification data:

- Provenance hashes: verified myself (§ below) — artifact, source,
  fixture, base commit, license all real and matching.
- SOURCE.md:31-33 — artifact path exists; purpose token matches
  `.abas:8` verbatim; "Provenance verified by lane: yes" — consistent
  with LIMITATIONS:38 (lane ran the hash check); independently re-proved
  by this review.
- LIMITATIONS adabasic bullet 1 (single-VALIDATOR surface, five scripts
  as companion notes, only SPENDING sanctioned, no purpose swaps) —
  verified against the artifact and ABA-20.
- Bullet 2 (whole policy inexpressible: no reference-input access,
  value/currency predicates, reference-output datum decode, map/Data-shape
  assertions, iteration, byte-string/hash literals, crypto predicates;
  fail-closed REJECT-all) — verified against ABA-08 (context exposes only
  `Ctx.Signers`/`Ctx.ValidityStart`), ABA-13 (no loop), ABA-20 capability
  table (value/payment predicates, crypto predicates, constant-literal
  spellings all gap rows), and the artifact body (single REJECT).
- Bullet 3 (trustedCs recorded not relocated; datum relocation would move
  trusted-oracle selection into spender data) — verified; correct
  ABA-16/ABA-24(3) application.
- Bullet 4 (no builds/parsers run by lane; text-only self-checks; parse
  evidence deferred to controller) — consistent with controller-owned
  VERIFICATION.md, whose gate I reproduced.
- Line-citation audit of the header's source claims: all subject cites
  exact; companion cites exact except the one prose-range nit noted in §1.
- The one inaccuracy found (the word "nine" at `.abas:55`, O-1) is
  self-corrected by the complete, correct eight-item enumeration in the
  same sentence (`.abas:56-61`); no policy element's disposition is
  misdescribed, so it is an accuracy blemish, not an overstated-fidelity
  or dishonest-evidence defect (contrast CU-027's F-1, where an "exact"
  claim masked a real one-tick operator divergence — REVISE there; here
  nothing is claimed translated that is not, and no rendered predicate
  exists to diverge).

## 5. License/provenance (rubric class 5 — blocking) — PASS

Header block `.abas:1-12` carries: unit-id (matches ask), corpus-row
CC-0159 (matches ask), source-repo, pinned commit, source-path,
source-sha256 (matches my `shasum`), license Apache-2.0 (matches corpus
row; repo LICENSE verified to open "Apache License / Version 2.0" — no
GPL/AGPL hygiene issue), base-commit (verified present in git), date
2026-09-29, lane `w5-cu-159-adabasic`, reviewer `queued` — correct for a
first-round artifact per the ask (queued-plus-reviewer-id is only for
artifacts already through an earlier round). SOURCE.md repeats row id,
repo, pin, path, sha256, license, base commit, date. Lane-id spelling
`w5-cu-159-adabasic` matches same-wave siblings (`w5-cu-027/028/064-adabasic`
unpadded; `w5-cu-0060/0063/0143-adabasic` padded — the wave itself is
mixed, and no accepted artifact W1-W5 follows ABA-24(2)'s literal
`wave-<unit-slug>` form); normalization is controller-owned and was
self-flagged by sibling lanes. Not a finding.

## 6. Parse evidence (rubric class 6 — blocking) — PASS, A6 satisfied

VERIFICATION.md:23-28 records the adabasic gate: command via
`_build/install/default/bin/adabasic` (snapshot copy), **exit 1**,
mechanical state `parse-rejected-route-prelock`, first diagnostic
`…CU-159-cardano-open-oracle-protocol.abas:136:1: [ABAS-E2101] TARGET
requires a dotted target name`.

Reproduced by this reviewer, exactly as the ask names it, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.abas:136:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Control proving the rejection is the locked surface, not an unsanctioned
construct:

```
$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

The locked fixture itself fails with the identical diagnostic on its own
`TARGET PlutusV3` line, and the artifact's `:136` is its own
`TARGET PlutusV3` line (`.abas:135` is `CONTRACT FamilyOpenOracle`,
`:136` is `TARGET PlutusV3`). This is the A6 evidence-not-defect case:
pre-lock route vs locked spelling. Both runs logged above; VERIFICATION.md
records the same command form, exit, state, and full diagnostic.

---

## Non-blocking observations (no correction required for acceptance; recorded for the controller)

1. **O-1 — "nine" should read "eight" (`.abas:55`).** The header says the
   subject "asserts nine payload shapes" and then enumerates eight
   (`.abas:56-61`). The source asserts exactly eight (plookups at Plutus.hs
   :631, :639, :644, :650, :655, :662, :669, :676), and the repo's own
   `resources/sample.json` carries exactly eight fields (read this
   session). The enumeration itself is complete with exact literals and
   correct line cites, so no policy element is missing or concealed; this
   is a one-word prose miscount. Correct opportunistically at the next
   touch of the file (it changes the artifact hash).
2. **O-2 — LIMITATIONS.md adabasic section omits the explicit
   net-acceptance-relation sentence.** The section claims "artifact is
   fail-closed REJECT-all" but, unlike the unit's cabol/karda/cardalog
   sections and unlike the accepted adabasic precedents CU-060
   ("Net acceptance relation: artifact accepts nothing … strictly
   stronger …"), CU-064 ("accepts nothing, strictly stronger than the
   source on every input"), CU-085 and CU-143, never states the
   stronger/weaker relation — the exact DON'T of ABA-22 ("claim
   fail-closed without the net relation sentence"). The artifact's own
   header carries the full, accurate relation (`.abas:126-133`), so the
   substance is present in the translator's output; the gap is in the
   controller-assembled companion. Same treatment as CU-060's O-1 in this
   round (ACCEPT + controller lifts the line when consolidating).
3. **O-3 — unit subject-story consistency (ABA-23).** Sibling languages
   rendered different subjects of the same module (karda/pascard: fsV;
   cabol: the minting side; cardalog: declared entry + tag facts), while
   adabasic renders exampleConsumer. Each lane disclosed its choice and
   the adabasic lane itself flagged the reconciliation need; per ABA-23
   the controller reconciles per unit. For this artifact the choice is
   disclosed (`.abas:35-43`) and defensible — exampleConsumer is the only
   script that reads oracle data, the essence of the Oracle row, and the
   alternatives are thin sinkholes delegating to unrenderable mint
   policies — so it is not blocking here.

## Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` artifact → `4a7062ae7db54031c0cb540e1f93387ac5f0caffb793fb8334984d52885e3d2a` (matches ask).
2. `shasum -a 256` corpus source Plutus.hs → `48299956a86a7e0ca8df5723c032f6edf5ee794582f88a35761c41e15f4aa344` (matches ask, corpus row, `.abas:6`, SOURCE.md:9).
3. `shasum -a 256` locked fixture → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide tier-1 pin).
4. Parse gate (§6, exact ask command) → exit 1, `…abas:136:1: [ABAS-E2101] TARGET requires a dotted target name`.
5. Fixture control parse (§6) → exit 1, identical diagnostic at `:2:1`.
6. Hygiene: `grep -c $'\t'` → 0; `grep -n ' $'` → none; `LC_ALL=C grep -n '[^ -~]'` → none; `file` → "ASCII text"; `wc` → 146 lines / 1169 words.
7. Full read of Plutus.hs (683 lines) with line-cite audit of every subject and companion claim in the header.
8. Citation audit against Aux.hs (phasCurrency :59; pmustValidateAfter :258-271; pmustBeSignedBy :295-307; pmustBurnOwnSingletonValue :419-456) and Types.hs (PFsDatum :44-55; gcAfter :51) at the pin.
9. Read `resources/sample.json` → 8 fields (grounds O-1).
10. Forbidden-token / structure grep (§2); max line length 81 at line 6.
11. `git log --oneline -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → present ("review(stage0): accept finite R4 exit correction"); branch left untouched.
12. `head -3` repo LICENSE → Apache License, Version 2.0.
13. Precedent reads: CU-017/CU-084/CU-060/CU-064/CU-085/CU-143 `.abas` + their LIMITATIONS adabasic sections; same-round W5-r1 review verdicts (CU-060-adabasic ACCEPT+observations; CU-027-adabasic REVISE) for calibration.
14. Lane-id survey: `grep -h "' lane:" */*.abas` across the corpus (see §5).

## What I did NOT check

- The other four language artifacts of this unit were not reviewed (out of
  scope for this per-artifact review); O-3 relies on the sibling sections
  of the unit's LIMITATIONS.md only.
- The campaign-level "70/70 provenance_ok" claim in SOURCE.md was not
  re-counted (ledger-level; this unit's provenance was independently
  re-verified instead).
- No dune build or make was run (forbidden by the ask); the parse used the
  existing `_build/install/default/bin/adabasic` binary, which was present
  and current enough to produce the logged diagnostic.
- The cabol-section claim about IntersectMBO/plutus c3077e3665ff Interval
  tags was not verified (not an adabasic claim).
- The "expected `ABAS-E2101`" behavior was verified only at the base-commit
  binary present on this host; no claim is made about post-lock routes.
