# Senior review (W3 round 1) — CU-020-cardano-foundation-template-factory-scal × karda

**VERDICT: ACCEPT** — coverage record: **accepted-pending-route** (rubric §5 /
plan A6: (a) every locked-surface form the artifact uses is fixture/Phase-8/style-guide
sanctioned; (b) the pre-lock route rejection is reproduced and logged). The artifact is an
expressible-subset (KRD-17(a)) spending validator: the source's one spellable conjunct
(`tx.isSignedBy(datum.creator)`, Factory.scala:179) is translated through the fixture's own
guard form with the source's own error string, and every other policy-bearing element of the
dual-purpose Scalus source is recorded as contract-in-comments plus `LIMITATIONS.md` entries
with the correct rule ids. The stated net acceptance relation ("strictly weaker") is true.
One non-blocking documentation observation (O-1) is recorded below; it meets no rubric
class's blocking trigger (reasoning in §7).

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); GLM-5.3 remains fallback. Reviewer ≠ author (authoring lane
  `w3-cu-0020-karda`; this reviewer is a fresh W3-r1 spawn, campaign plan T-21).
- Date: 2026-09-27. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Review round: W3 round 1 (no earlier review round for this cell; artifact reviewer
  field correctly reads `queued` — see §5).

## Identity of the bytes reviewed

Artifact:
`examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.karda`

```
$ shasum -a 256 <artifact>
4c05bc76af4b5e0ab7772c7bdbac94e7159feba91561cebc69222af33ecabfbc   (matches the ask pin)
```

Source of record (read in full, 205 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/fullstack/scalus/Factory.scala`

```
$ shasum -a 256 <Factory.scala>
610261602ee2859b0abaf770b2515c2dc3f4e41be63733ffed845a4bed1fe846   (matches the ask pin and artifact header :6)
```

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact and corpus source — both match their pins (above).
2. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.karda`
   → **exit 1**, stdout/stderr: `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
   Exactly reproduces VERIFICATION.md's karda entry (exit 1, parse-rejected-route-prelock,
   same diagnostic).
3. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → **exit 1**, identical diagnostic. A6 baseline: the campaign-base route speaks the
   pre-lock surface and rejects the byte-locked fixture itself, so the artifact's rejection
   is route-state evidence, not a defect (style guide verification note, karda.md:241-252).
4. Controller gate record `corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl`:
   this cell's row carries `"lane": "w3-cu-0020-karda"`, `"artifact_sha256": "4c05bc76…"`,
   `"parse_exit": 1`, the same `parse_diag`, `"purpose_header": "spending"`,
   `"provenance_ok": true` — corroborates header and VERIFICATION.md. `wc -l` → 120;
   `grep -c '"provenance_ok": true'` → 120: SOURCE.md's "120/120 provenance_ok" claim verified.
5. Corpus catalogue grep (`catalogue/tables/contract_catalogue.jsonl`, CC-0020): row exists —
   "Cardano Foundation template — Factory (Scalus)", canonical use case "Factory / instance
   creation", script purpose "Minting + spending" (confirms the dual-purpose source),
   source collection "Cardano Foundation cardano-templates". Matches SOURCE.md.
6. License: `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` reads
   "MIT License — Copyright (c) 2025 Cardano Foundation". Header `license: MIT` verified
   at the pin.
7. Datum-module residency: `grep -rn "ProductDatumV1" src/ test/` → no hits;
   `grep -rln "DatumV1" src/ test/` → only the locked fixtures. No datum-module file exists
   in-repo for any unit, so `imports:\`PlutusV3\`ProductDatumV1;` follows the fixture's own
   reference-without-module-file convention (fixture :2 imports `VestingDatumV1`, also
   file-less); the lane's "library-layer, not written by this lane" note (LIMITATIONS karda
   bullet 7) is verified true.
8. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html`: sha256 `454ed2ab…f9bf4` matches the pin
   recorded in karda.md:8; LD-K3 section extracted ("Karda — Pure policy logic composes with
   an explicit typed validator combinator"; family table: "Compiled library combinator plus
   explicit export registration") — grounds the combinator sanction the artifact relies on.
9. Precedent reads (karda artifacts): CU-019 (twin factory template, `purpose: spending`,
   fail-closed `0b` where no conjunct is spellable), CU-201 (minting-only source, no-export
   posture), CU-084 (no-entry posture), CU-040 (module-owns-field-byte-spelling pattern —
   LIMITATIONS karda bullets: "the module owns that field's spelling"), CU-018
   (EscrowDatumV1 constr tag 0, fields in source order, :68). The artifact's header
   citations (:32 CU-084/CU-201 disposition; :81 EscrowDatumV1 pattern; :84 CU-040 pattern)
   all verify.
10. Header-convention survey over all 82 corpus karda artifacts: every W3 lane id is
    `w3-cu-NNNN-karda` (this artifact's `w3-cu-0020-karda` matches, KRD-19(2)); reviewer
    fields are `queued` variants on unreviewed cells (KRD-19(1)).

## Per-class scoring

### 1. Fidelity (blocking) — PASS

The catalogue row's "Minting + spending" purpose tag (check 5) matches the pinned file: one
`@Compile object Factory` carrying a minting policy (`FactoryAction`-dispatched
`validateCreate`/`validateDestroy`, Factory.scala:88-127/145-155) and a spending validator
(`validateSpend`, :172-191). The artifact records `purpose: spending` (header :8), exports
the spending endpoint, and keeps the minting endpoint as contract-in-comments with no entry
registered — the sanctioned dual-purpose treatment (no minting combinator exists, KRD-15(2);
registering a spendingValidator in its place would swap purpose; CU-084/CU-201 disposition).
The recording is thorough; judged per the ask's dual-purpose clause.

Every policy-bearing element is traceable or recorded:

| Source element (Factory.scala) | Disposition | Evidence |
|---|---|---|
| `ProductDatum(tag: ByteString, creator: PubKeyHash)` (:21-25) | Datum ABI owned by the imported `ProductDatumV1` module; header pins constr tag 0, fields tag/creator in source order; tag's ByteString spelling module-owned (CU-040 pattern) | artifact :79-92, :94, :114-117; LIMITATIONS karda bullet 7; check 7 |
| `FactoryAction` enum Create(tag,seedUtxo)/Destroy (:33-35) | Minting redeemer: no minting combinator (KRD-15(2)), in-policy dispatch unexpressible (KRD-15(4)) — contract-in-comments, no entry | artifact :24-25, :29-53; LIMITATIONS bullet 1 |
| `computeTokenName` = blake2b_256(serialiseData(seedUtxo)) (:62-63) | No hash/serialise builtins on the locked surface — recorded | artifact :19-22, :52-53; LIMITATIONS bullet 2 |
| validateCreate: seed consumed (:96, SeedUtxoMustBeConsumed) | Needs the inputs view — recorded in the minting contract | artifact :36 |
| validateCreate: exactly-one mint, name match, qty 1 (:102-107; NoTokensMinted/MustMintExactlyOneToken/WrongTokenName) | Needs the mint view and the uncomputable token name — recorded | artifact :37-39 |
| validateCreate: product output at script credential holding qty 1 of the NFT (:110-116, MissingProductOutput) | Needs outputs/credential/value views — recorded | artifact :39-41 |
| validateCreate: inline-datum decode + tag match + creator sign (:121-126; MissingInlineDatum/DatumTagMismatch/CreatorMustSign) | Recorded, including the source's own creator-from-datum rationale (:118-120) | artifact :41-45 |
| validateDestroy: exactly-one burn qty −1 (:145-155, MustBurnExactlyOneToken) + cross-purpose authorization note (:133-138) | Recorded; the source's own "authorization is enforced by the spending validator" note is reproduced faithfully | artifact :46-50 (see O-1 for a label-completeness nuance) |
| validateSpend conjunct 1: `tx.isSignedBy(datum.creator)` (:179, CreatorMustSign) | **Translated**: `require["Creator must sign the transaction";(datum\`creator) in tx\`signatories]` — membership over the complete decoded signatory list (KRD-10), source error string (:193) verbatim | artifact :97-100 |
| validateSpend conjunct 2: own-input exactly-one factory token (:182-186; NoFactoryToken/MustHaveExactlyOneFactoryToken) | Dropped — no sanctioned inputs/value views (KRD-15(5)); kept as contract-in-comment with the source's own strings (:202-203 quoted verbatim), no weaker surrogate | artifact :60-63, :101-105; LIMITATIONS bullet 3 |
| validateSpend conjunct 3: that token burned qty −1 (:189-190, ProductNFTMustBeBurned) | Dropped — no sanctioned mint view (KRD-15(6)); source string (:204) quoted verbatim | artifact :63-64, :106-108; LIMITATIONS bullet 4 |
| `factoryPolicyId` parameter (:174) | KRD-19(3) datum-relocation default **declined with recorded reasoning**: a third field would change the datum shape the source's own validateCreate enforces on product outputs (:121-124), and the consuming legs stay inexpressible regardless; no fabricated policy-id literal (KRD-12/KRD-15(1)) — the rule's "relocation would change the policy" escape, disclosed | artifact :86-92; LIMITATIONS bullet 6 |
| `ownInputValue` parameter (:175) | Context-derived run-time argument whose only use is conjunct 2; folded into conjunct 2's recorded needs ("needs the own-input value") | artifact :61-62 |
| Error strings (:193-204) | Kept conjunct uses the exact string; dropped legs' spending-side strings quoted verbatim in comments | artifact :100, :104, :107 |

Net acceptance relation: header :69-77 and LIMITATIONS bullet 5 state **strictly weaker** —
every source-accepted spend is accepted here (identical signature conjunct; the combinator's
required-Just ProductDatum decode matches `validateSpend`'s required datum argument and
validateCreate's inline-datum enforcement), and some source-rejected spends are accepted
(creator-signed spends that neither hold nor burn the factory NFT). Verified true: dropping
conjuncts only widens acceptance, and the source's accepted set is non-empty. The
required-Just datum equivalence is an inference from this file (the wiring lives in
FactoryExample.scala, outside the pin) and is **disclosed as an inference** in LIMITATIONS'
lane-uncertainty paragraph — honest, not overstated.

Posture consistency with precedent: the twin CU-019 karda failed closed (`0b`) because *no*
conjunct of its source was spellable (owner is a parameter, everything else needs unavailable
views); here conjunct 1 *is* spellable (creator comes from the datum), so KRD-17 rung (a)
expressible-subset is the correct highest rung. The two postures differ because the surfaces
of expressibility differ — consistent application of the ladder, not divergence.

### 2. Surface legality (blocking) — PASS

Inventory of every form used (artifact :94-120): slash comments (KRD-02); the one-layer
locked four-part skeleton — `imports:\`PlutusV3\`ProductDatumV1;` (:94, fixture :2),
`validateSpend:{[tx;datum] … 1b };` (:97-110, fixture :3-7),
`compiledValidator:PlutusV3.spendingValidator[ProductDatumV1.ProductDatum; validateSpend];`
(:114-117, fixture :10-13, qualified module type per KRD-14),
`PlutusV3.exportValidator[\`compiledValidator;compiledValidator];` (:120, fixture :16).
The require guard uses the fixture's own shape (:100 vs fixture :4): parenthesized symbol-key
left of the infix `in` (KRD-06), distinct message, Boolean atom `1b` result (KRD-07, KRD-12).
No `plutus: v3` preamble, no percent comments, no `on Tag:` dispatch, no dot paths, no
identity literals, no dossier/retired syntax (KRD-01/02/12/13 clean). Not the W3
minting-shell case: no FC04 mint forms are present and no v3 pragma exists, so the
v3-pragma-plus-mint-forms grammar hazard does not apply. No cross-language leakage. The
route rejection is evidence, not defect (rubric §5; checks 2-3).

### 3. Idiomaticity (quality) — PASS

Layout, naming, and comment density mirror the fixture and the accepted precedents:
lowerCamelCase `validateSpend`/`compiledValidator` (KRD-11; the policy name reuse of the
source's own function name aids traceability), explicit name-blind entry selection (KRD-05),
slash-comment provenance block and multi-paragraph mapping prose in the CU-019/CU-201
accepted shape, guard-clause require with the source's own message ending `1b` (KRD-07).
No non-idiomatic-but-legal construct found.

### 4. Honesty (blocking) — PASS

Every testable claim verified this session: both sha256 pins (§Identity), the parse-gate
record (check 2, reproduced byte-for-byte), the controller gate row for this cell (check 4:
lane, sha256, exit, diagnostic, purpose all match), the "120/120 provenance_ok" census claim
(check 4), the corpus row and dual-purpose tag (check 5), the license (check 6), the
no-module-file claim (check 7), the header's precedent citations CU-084/CU-201/CU-040/
EscrowDatumV1 (check 9), and every KRD rule citation (KRD-15(2)/(4)/(5)/(6), KRD-12,
KRD-17(a), KRD-19(3) — all exist in karda.md and apply as cited). Fidelity is not overstated:
the artifact claims the *weakest* direction ("strictly weaker"), states it in both header and
LIMITATIONS, and flags its one inference (required-Just datum equivalence) as an inference.
The lane-uncertainty paragraph discloses what was not read (FactoryExample.scala) and what
was not run (the route). Verification data is genuine. No missing limitation of substance
(O-1 is comment-label completeness on an already-gapped endpoint — see §7).

### 5. License/provenance (blocking) — PASS

Header (artifact :1-12) carries unit-id, corpus-row CC-0020, source repo, pinned commit
`cbc86fc5…`, source path, source sha256 (recomputed — match), license MIT (verified at the
pin, check 6), `purpose: spending` (the rendered endpoint; dual-purpose source recorded per
the sanctioned treatment), base commit `2c2700dc…` (matches the campaign pin), date
2026-09-27, lane `w3-cu-0020-karda` (matches the controller gate row and the W3 lane-id
convention, checks 4/10), and reviewer `queued` — correct for a first review round
(KRD-19(1): lanes write `queued`, never self-fill; this cell has no earlier round).
SOURCE.md carries the same provenance and matches the catalogue row (check 5).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the karda mechanical gate: command `dune exec karda -- check
<artifact>` (via the `_build/install/default/bin/karda` snapshot copy), exit 1, mechanical
state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`. Reproduced exactly this session (check 2; same executable,
exit, and diagnostic), and the route rejects the byte-locked fixture with the identical
diagnostic (check 3) — the rejection is the documented pre-lock route state, not an artifact
defect. The controller's `w3-gate.jsonl` row corroborates (check 4). The LIMITATIONS "no
syntax/route check run" sentence refers to the authoring lane (prohibited), not to the
controller gate — no contradiction with VERIFICATION.md.

## A6 determination — CONFIRMED

(a) Every locked-surface form the artifact uses is sanctioned by the locked fixture
(:2/:3-7/:10-13/:16 forms reused verbatim-shaped), the Phase 8 authority (LD-K3 combinator
contract, check 8), and the style guide (KRD-03/04/05/06/07/10/11/12/14; posture per
KRD-17(a)). (b) The pre-lock route rejection is reproduced and logged (checks 2-3;
VERIFICATION.md; w3-gate.jsonl). No unsanctioned construct contributes to the rejection;
the artifact must not be weakened to please the pre-lock route. **a6_confirmed: true** —
the cell may be recorded `accepted-pending-route`.

## Non-blocking observations (controller awareness; no revise round spent)

- **O-1 (comment-label completeness, not policy-bearing):** the header's Destroy contract
  summary (artifact :46-48) names only `MustBurnExactlyOneToken`; the source's
  validateDestroy can also fail with `NoTokensMinted` (Factory.scala:150, when the mint map
  holds nothing under the policy). The stated obligation — "exactly one token burned under
  this policy, quantity -1" — semantically covers the no-tokens case (zero burned is not
  exactly one), so no policy-bearing condition is missing; the omitted token is an error
  *label* for a subcase of an endpoint that is recorded wholesale as contract-in-comments.
  The create-path summary (:37-39) does name its `NoTokensMinted` label. Class 1's trigger
  (policy-bearing element missing/altered/inverted) is not met; a one-token addition would
  close it if the file is next touched.

## What I did NOT check

- I did not run `dune build`/`make` (forbidden by the ask); the parse check used the
  pre-built `_build/install/default/bin/karda` executable exactly as the ask names.
- I did not execute any corpus code; the corpus tree was read-only.
- I did not read FactoryExample.scala (the off-chain/split wiring file) — outside the pinned
  source path; the lane disclosed not reading it, and the required-Just datum equivalence is
  an inference from the pinned file alone, disclosed as such.
- I did not review this unit's other four language artifacts (separate dossiers).
- I did not verify controller-side schema-registry resolution of `ProductDatumV1` beyond
  confirming no module file exists in-repo and the fixture uses the identical pattern.
- I did not inspect translator self-report staging files beyond the controller gate record
  (bias control, plan §9 — the gate record was used only to corroborate lane id, parse
  evidence, and the provenance census, not fidelity).

## Dossier

`lode/language-family/corpus-translation-2026-09-17/reviews/w3-r1/CU-020-cardano-foundation-template-factory-scal-karda/`
(REVIEW.md, SHA256SUMS)
