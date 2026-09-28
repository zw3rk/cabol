# REVIEW — CU-107-opshin-example-nft-marketplace-validator × adabasic (W3 round 1)

**VERDICT: ACCEPT** (recordable `accepted-pending-route`: a6_confirmed = true — every
locked-surface form used is fixture/Phase-8 sanctioned and the pre-lock parse failure is
reproduced below and logged in the unit's VERIFICATION.md).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.abas` (95 lines)
- Source: `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/nft_marketplace_validator.py` (48 lines, read in full)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet §2)
- Date: 2026-09-27 · Campaign base: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` · W3 review round 1 (campaign plan T-21)
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes)

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source traces to the artifact or to a recorded gap:

| Source | Artifact / record |
|---|---|
| Spending-purpose assert (`:32-35`) | `SPENDING CONTEXT Ctx` (abas:70), rejection-site move disclosed (LIMITATIONS.md:42) |
| `own_datum_unsafe` datum decode (`:37`), decoded **before** redeemer dispatch | `DIM Listing AS NftListingDatum = Ctx.Datum` (abas:74), placed before `SELECT CASE` — order preserved; CU-112 mapping cited in header (abas:25-29) |
| Cancel leg `cancel_key in tx.signatories` (`:43-45`) | `REQUIRE Listing.CancelKey IN Ctx.Signers` (abas:86) — sanctioned typed membership (ABA-15) |
| `else: assert False "Invalid redeemer"` (`:46-47`) | `CASE ELSE REJECT "unsupported redeemer"` (abas:88-91) |
| Buy leg `has_valid_payment` (`:14-26`, applied `:42`) | Fail-closed rung (b) `REJECT "buy payment cannot be verified"` (abas:83); every sub-constraint recorded: output iteration (ABA-13), output-address/value projections and data equality, inline `SomeOutputDatum` datum ≡ own-input identity (ABA-08, ABA-20) — LIMITATIONS.md:36-38, header abas:33-41 |
| Datum triple `Value/Address/PubKeyHash` (`:11`) | Stand-in module `NftListingDatumV1`, shape mirrored, Price/Address carried but never read — disclosed (LIMITATIONS.md:40-41; verified: only `Listing.CancelKey` is referenced in the body, abas:86) |

Int-redeemer presentation: the source redeemer is a plain `int` (Buy=0/Cancel=1, `:7-9`), not a
Constr union. No numeric CASE label is attested on the locked surface, and ABA-20's redeemer row
prescribes exactly the treatment used: the bare LD-A4 `SELECT CASE REDEEMER` shape with the gap
recorded. The lane named the arms with the source's own constants and disclosed the mapping in the
header (abas:43-48) and LIMITATIONS (LIMITATIONS.md:39 and uncertainty 1 at :48). Not a silent
simplification. Net acceptance relation is stated as required by ABA-22 ("strictly stronger
overall", LIMITATIONS.md:46, header abas:56-63).

## Class 2 — Surface legality (blocking): PASS

Statement inventory is a subset of fixture ∪ LD-A4 authority; I verified each against the
sha-verified fixture and the authority extract:

- Fixture forms (fixture sha re-verified `964b9604…`, matches style-guide pin): `CONTRACT` →
  `TARGET PlutusV3` → `USES <Module>V1` → `VALIDATOR` → `SPENDING CONTEXT Ctx` → `DIM … AS … =
  Ctx.Datum` → `REQUIRE <Field> IN Ctx.Signers` → `ACCEPT` → `END VALIDATOR` → `END CONTRACT`.
- LD-A4 supplemental forms (extracted from
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`):
  `SELECT CASE REDEEMER` / `CASE <Name>` / `CASE ELSE` / `REJECT "…"` / `END SELECT` — the
  authority's own supplemental example carries bare-name CASE labels (`CASE Claim`, `CASE Refund`)
  and the exact `REJECT "unsupported redeemer"` spelling.
- Context access only `Ctx.Datum` and `Ctx.Signers` (ABA-08 sanctioned set). No pre-lock forms:
  no `WITH` nesting, no `TRANSACTION_*` builtins, no `MATCH/WHEN`, no dotted
  `Cardano.PlutusV3`, no loops/functions/constants (ABA-13/16/20 respected). Zero cross-language
  leakage.
- The parse rejection `ABAS-E2101 TARGET requires a dotted target name` at abas:66 is the pre-lock
  route rejecting the locked `TARGET PlutusV3` spelling — the A6 situation, evidence not a defect.

## Class 3 — Idiomaticity (quality): PASS (one minor observation)

The artifact mirrors the accepted W2 precedent CU-105 adabasic
(`examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/…​.abas`, W2-r1
ACCEPT) nearly form-for-form: same contract/validator naming pattern
(`FamilyOpshinNftMarketplace`/`Marketplace`, ABA-17), same DIM-before-dispatch, same CASE ladder
with per-leg rationale comments, same house spelling `"unsupported redeemer"`, same schema-note and
net-relation header paragraphs, same header key style. Layout per ABA-18: apostrophe comments, one
statement per line, four-space indent per level; mechanical scan: 0 tabs, no non-ASCII, no CR;
max column 81 is the sha256-carrying provenance comment (abas:6), which must carry the hash
verbatim. No FC00–FC07 idiom conflicts.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the adabasic sections of SOURCE.md/LIMITATIONS.md audited against bytes:

- "Buy leg fail-closed … rejects all buys" — abas:83 ✓. "Datum fields Price and Address decoded
  but never read" — body references only `Listing.CancelKey` ✓. "CASE ELSE rejects all other
  values, mirroring the source's assert False" — abas:88-91 ↔ source :46-47 ✓. "House spelling
  'unsupported redeemer' (CU-105 precedent)" — CU-105:85 identical ✓. "No functions/constants …
  no syntax invented" — inventory check above ✓. "Parse route not run by this lane" — consistent
  with controller-run VERIFICATION.md ✓.
- VERIFICATION.md's adabasic gate reproduced exactly by me (Class 6 below) — no fake data.
- F-3 (minor, non-blocking): the net-relation sentence "both accept exactly when the datum decodes
  and the cancel key signs" (abas:59-60, LIMITATIONS.md:46) presupposes that named CASE labels
  match the source's integer redeemer values; that matching semantics are unattested is disclosed
  as uncertainty 1 in the same LIMITATIONS section (:48), so the claim is conditioned rather than
  inflated. If a later base attests label-matching (or numeric labels), update the mapping note in
  place per the ABA-21 staleness law.

## Class 5 — License/provenance (blocking): PASS

Header (abas:1-12) carries every A1 field: unit-id, corpus-row CC-0107, repo
`OpShin/opshin`, commit `870817746fec…`, path, source-sha256, license MIT, purpose spending,
base-commit `2c2700dcc…`, date 2026-09-27, lane `w3-cu-0107-adabasic`. Both hashes verified by me
(see checks). Lane id matches the coverage ledger row exactly; `reviewer: queued` is correct for a
first-round artifact (coverage records "queued (W3 round 1)"). F-1 (minor, non-blocking): the
controller-assembled SOURCE.md says "Category / wave: NFT marketplace / W2" (SOURCE.md:5) while
its own line 14 and this review round say W3 — the W2 tag is the pre-slide corpus tag;
`waves/W3-selection.md:43,83,186` records CU-107's row-note-sanctioned W2→W3 slide. The artifact
header itself carries no wave field, so no header correction is required; the companion should
eventually say "W2→W3 (slide)" on line 5.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate (command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line). I reproduced it from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.abas:66:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Identical site (66:1), code and text to the logged diagnostic (the unit's copy truncates at
"nam"; same line). A6: (a) every locked-surface form used is sanctioned (Class 2), (b) failure
reproduced and logged — **a6_confirmed = true**.

## Checks run (this review, this session)

1. `shasum -a 256 <artifact>` → `ce88dc8c7bee5241a8a942f6378188452761e892b69d6fcb6a781c66435f0c6f` (matches ask).
2. `shasum -a 256 <corpus source>` → `fe7c23baefdea5f90a5f935f8f0c64d47d0ede1591c01f334d353fbab30d31e4` (matches corpus row + artifact header abas:6).
3. Read the pinned source `nft_marketplace_validator.py` in full (48 lines).
4. Read the artifact in full (95 lines) + SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. Parse gate reproduction (Class 6, exact command and output above).
6. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide pin).
7. Authority extract from PHASE8-DESIGN-ACTIONS.html: LD-A4 supplemental `SELECT CASE REDEEMER` example and LD-A3 `SPENDING CONTEXT Ctx` — all forms the artifact uses are present.
8. `grep CU-107 waves/W3-selection.md` → :43,:83,:109,:186 (W2→W3 slide recorded; unit is W3).
9. Read-only grep of `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` for CU-107 → adabasic lane `w3-cu-0107-adabasic`, review "queued (W3 round 1)".
10. Read the CU-105 adabasic precedent artifact in full + its `reviews/w2-r1/…-adabasic/REVIEW.md` verdict line: ACCEPT.
11. Character scan (python3): 0 tabs, no non-ASCII, no CR, 95 lines, max col 81.
12. Statement-inventory legality check against the fixture and the ABA-20 gap table (Class 2).

## Not checked

- Campaign-wide "120/120 provenance_ok" (SOURCE.md:15) — a campaign-level claim; only this unit's
  provenance was re-verified (checks 1-2).
- The four sibling-language artifacts of this unit — out of scope for this review.
- Post-lock label-matching semantics of `SELECT CASE REDEEMER` against an integer redeemer — not
  exercisable at this base (the route rejects at TARGET before reaching line 76); unattested on
  the surface and disclosed as lane uncertainty 1 (LIMITATIONS.md:48).
- No build/make/dune build was run (per the review rules); the parse executable used was the
  existing `_build/install/default/bin/adabasic`.
