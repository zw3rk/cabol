# REVIEW — CU-048-nebula × karda (W3, round 1)

**Verdict: ACCEPT** (accepted-pending-route: `a6_confirmed = true` — every locked-surface form the
artifact uses is authority-sanctioned, and the pre-lock route's rejection is reproduced and logged
below).

- unit-id: CU-048-nebula
- language: karda
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.karda`
- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md); reviewer is not the
  author lane.
- review date: 2026-09-27 (campaign W3 review round 1, plan T-21)
- campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f

Zero findings in all six rubric classes. Per-class evidence follows.

---

## Class 1 — Fidelity (blocking): PASS

Source of record read IN FULL:
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/spacebudz/nebula/4226eae252f3/contract/src/nebula/validators/nebula.ak`
(57 lines; sha256 verified, see checks). Sibling modules read in full from the same snapshot:
`contract/src/nebula/lib/nebula/types.ak` (85 lines), `lib/nebula/utils.ak` (224 lines),
`lib/nebula/validation.ak` (392 lines), `lib/nebula/constants.ak` (26 lines).

The artifact expresses exactly one policy leg — the Cancel arm's payment-key signer check
(`CU-048-nebula.karda:131`:
`require["only the listing or bid owner may cancel";(datum`owner) in tx`signatories];`).
Traced against the source:

- Source Cancel arm is `nebula.ak:48-54`: owner extracted from either datum variant, sole condition
  `tx_signed_by_address(tx, owner)`. Verified.
- `tx_signed_by_address` key-credential arm is `utils.ak:45-46`:
  `VerificationKeyCredential(keyhash) -> list.has(tx.extra_signatories, keyhash)`. Verified — plain
  membership, which is exactly the artifact's `in tx`signatories` guard.
- Purpose preserved: the source is `validator spend(...)` (`nebula.ak:10`); the artifact uses the
  `spendingValidator` combinator (`CU-048-nebula.karda:144-147`), purpose spending stated at the
  call site per LD-K3. No purpose swap. (Corpus catalogue row CC-0048 lists "Spending + minting"
  for the repo, but the pinned source path is the spend validator file; W3-selection.md:95 names
  "nebula.ak main" as this unit's subject. Consistent.)

Every other policy-bearing element of the pinned file is recorded, not silenced. Each header /
LIMITATIONS citation was re-verified against the snapshot:

| Dropped/altered element | Artifact/LIMITATIONS citation | Verified at |
|---|---|---|
| Sell arm (Bid datum, own-input lovelace price, paid_fee, paid_protocol, paid_buyer) | nebula.ak:21-31 | nebula.ak:21-31 exactly the Sell arm; `value.lovelace_of(own_input.output.value)` at :23 |
| Buy arm (Listing datum, requested_lovelace, paid_fee remainder, private-listing signer, paid_protocol, paid_seller) | nebula.ak:32-47 | nebula.ak:32-47 exactly the Buy arm; private-listing `when … Some(owner) -> tx_signed_by_address … None -> True` at :37-40 |
| paid_fee reference-input royalty-token scan + RoyaltyInfo decode | validation.ak:76-102 | exact span of `paid_fee` |
| fee recursion, `accepted*10/fee`, min/max clamps | validation.ak:18-55 | `checked_fee_recipients`; rate at :28, clamps via `utils.adjust_lower/upper_bound` :32-33 |
| paid_protocol output scan over `Option<PublicKeyHash>` | validation.ak:57-74 | exact span |
| paid_buyer three bid cases (SpecificValue / policy-constraints / metadata-traits), CIP-0067 labels | validation.ak:168-258, constants.ak:1-8 | exact span; labels `label_length/label_100/label_500/label_600` at constants.ak:1-8 |
| paid_seller output scan | validation.ak:332-341 | exact span |
| PaymentDatum output-reference tagging on payment outputs | nebula.ak:16-18, utils.ak:91-107 | `payment_datum = PaymentDatum { output_reference: own_input.output_reference }` at nebula.ak:17-18; `value_paid_to_with_datum` at utils.ak:91-107 |
| script-credential arm of `tx_signed_by_address` (same-script input scan) | utils.ak:47, 51-66, split at 44-48 | verified; an inputs traversal with no locked-surface form (KRD-15(5)) |
| datum TradeDatum two-constructor sum; owner common field | types.ak:71-74, :17, :23 | verified — both `ListingDetails.owner` (:17) and `BiddingDetails.owner` (:23) |
| variant payloads requested_lovelace / private_listing / requested_option | types.ak:16-25 | verified |
| validator parameters protocol_key, royalty_token | nebula.ak:10-13, types.ak:66-69 | verified; their only consumers (`paid_protocol`, `paid_fee`) sit in dropped legs |
| redeemer TradeAction Sell/Buy/Cancel dispatch invisible to locked policy | types.ak:76-80, KRD-15(4) | verified; locked combinator hands the policy `[tx;datum]` only |
| no validity-range leg in source (KRD-16 n/a) | header :94 | verified — nebula.ak contains no validity-interval read |

The redeemer-blind guard's disclosed veto (owner-signature requirement now applies to Sell/Buy
paths the source does not sign-gate) is stated in the header (:64-72) and LIMITATIONS (karda
section), following the accepted CU-047 disclosed-veto pattern. The net-acceptance claim
("strictly stronger; admits nothing the source rejects") is sound at the policy level because the
source's Cancel arm carries no condition beyond the owner signature — any spend the artifact
admits (datum decodes with owner key-hash h, h ∈ signatories) is source-admissible via Cancel.
The Address→PubKeyHash owner narrowing and the module-owned datum encoding that claim rides on
are themselves disclosed in the same paragraph and in LIMITATIONS. No silent simplification
found.

## Class 2 — Surface legality (blocking): PASS

Full form inventory of the artifact body (`CU-048-nebula.karda:123-150`); every form is sanctioned
by the locked fixture `test/family/locked_fc01/family_vesting_claim.karda` (read in full, 16
lines), the Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html` §Karda actions, LD-K1/LD-K2/LD-K3 read
at lines 865-922), and the style guide (`sections/karda.md`, read in full):

- Slash comments — KRD-02; fixture:1.
- `imports:`PlutusV3`TradeDatumV1;` (:123) — KRD-03(1); fixture:2 pattern.
- Named pure policy lambda `cancelLogic:{[tx;datum] … 1b };` (:128-139) — KRD-03(2)/KRD-04;
  fixture:3-7 shape; result is the Boolean atom, no raw boundary operations.
- `require["msg";cond]` guard clause, single condition, distinct message, ends `1b` (:131,138) —
  KRD-07; fixture:4-6.
- `(datum`owner) in tx`signatories` (:131) — symbol-key lookup parenthesized left of infix `in`
  (KRD-06), membership over the documented complete `tx`signatories` view (KRD-10); identical in
  shape to fixture:4 `(datum`beneficiary) in tx`signatories`.
- `compiledValidator:PlutusV3.spendingValidator[TradeDatumV1.TradeDatum; cancelLogic];`
  (:144-147) — KRD-03(3), qualified module reference per KRD-14; fixture:10-13.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:150) — KRD-05; fixture:16
  verbatim pattern.

No invented syntax (KRD-13 clean: no dossier algebra, no retired vector-leg route, no glyph
syntax), no pre-lock layer mixing (KRD-01: no `plutus: v3` preamble, no percent comments, no
`on Tag:` dispatch), no pseudo-imports or embedded UPLC (A7), no identity literals (KRD-12 — none
needed; parameters recorded as a gap instead, per KRD-19(3) as declined in accepted CU-016/CU-020).
The W3-specific mint-shell composition hazard named in the review ask does not apply: the artifact
uses no minting forms and no v3 pragma. The datum module `TradeDatumV1` is referenced, not defined
— the fixture's own pattern (`VestingDatumV1` likewise) and the accepted W2 siblings'
("resolved from the installed module set", CU-047/CU-094/CU-105/CU-135).

## Class 3 — Idiomaticity (quality): PASS

Reads as the locked fixture with the campaign's accepted corpus conventions:

- Four-part skeleton (comment header, `imports:`, policy lambda, combinator + export) — KRD-01/KRD-03.
- lowerCamelCase bindings `cancelLogic`, `compiledValidator` — KRD-11; sibling convention
  (`withdrawOrUpdateLogic` CU-047:52, `marketplaceLogic` CU-094:91).
- Require message is a source-faithful prohibition sentence — matches CU-047:53
  ("only the listing owner may withdraw or update").
- In-body comments name the dropped Sell/Buy conjuncts as recorded gaps with "no surrogate stands
  in" (:132-137) — same device as accepted CU-094:96-101.
- Within-wave header conventions match accepted W3 karda siblings (CU-016/CU-020/CU-050/CU-051/
  CU-137): zero-padded lane id `w3-cu-0048-karda`, `queued` reviewer long form. No deviation from
  accepted precedent without recorded justification found.

## Class 4 — Honesty (blocking): PASS

Audited every testable SOURCE.md / LIMITATIONS.md / VERIFICATION.md claim:

- SOURCE.md provenance fields — all verified: row CC-0048 = Nebula, Aiken, category
  "Marketplace / NFT" (corpus catalogue `tables/` JSON + CSV rows for CC-0048); repo
  spacebudz/nebula; pinned commit path exists in the snapshot; source sha256 recomputed (see
  checks); license MIT (`repositories/spacebudz/nebula/4226eae252f3/LICENSE:1` "MIT License");
  base commit and date match the campaign values; karda purpose spending.
- LIMITATIONS karda section — every line citation re-verified (table in Class 1 above); the
  stated net acceptance relation ("strictly stronger … admits nothing the source rejects") is
  present as KRD-17 requires, and the dropped-leg list matches the source structure exactly.
- LIMITATIONS lane uncertainties are honestly flagged (module resolution is controller-owned;
  Aiken constr-tag declaration-order inference labeled as inference; `queued` token note matches
  the header). No overstated fidelity: the header itself enumerates the source-admissible spends
  the artifact rejects (:60-72).
- VERIFICATION.md karda section reproduced byte-for-byte (see Class 6). No fake verification
  data.

## Class 5 — License/provenance (blocking): PASS

Artifact header (`CU-048-nebula.karda:1-12`) carries the complete A1 block: unit-id, corpus-row
(CC-0048), source-repo, source-commit (4226eae252f35288e2f082ebff72e1573f72f7e1), source-path,
source-sha256 (recomputed — matches), license MIT (verified against the snapshot LICENSE),
purpose spending, base-commit 2c2700dcc…, date 2026-09-27, lane `w3-cu-0048-karda`, reviewer
`queued (a senior review is pending; you never self-accept)`. Reviewer field is correct for a
first-round artifact (ask §5: `queued` is correct; the parenthetical long form is the accepted
W2/W3 convention — CU-094:12, CU-105:12, CU-135:12 identical). Lane id matches the W3 within-wave
zero-padded convention (`w3-cu-0016/0020/0050/0051/0137-karda` on sibling artifacts). MIT is
license-hygienic (A8 — no GPL/AGPL).

## Class 6 — Parse evidence (blocking): PASS — A6 confirmed

VERIFICATION.md (:30-35) records for karda: command
`dune exec karda -- check <artifact>` (executed via `_build/install/default/bin/karda`), exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by this reviewer (exact command run, from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

Identical exit and diagnostic. Control run against the locked fixture itself:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

The artifact's rejection is the same class as the locked fixture's — the base-commit route speaks
the pre-lock surface (style guide verification note, sections/karda.md:239-252). Per rubric §5 and
the ask: a6_confirmed = true — every locked-surface form the artifact uses is authority-sanctioned
(Class 2 inventory) AND the parse failure is reproduced and logged here and in VERIFICATION.md.
Verdict therefore records as accepted-pending-route, per verdict law in the ask.

---

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact> <corpus nebula.ak>` → artifact
   `c803b02372ebc5b52728c966e59942fb0c0fede35fdf41c2e8dc75442f91211f` (matches the ask's pinned
   value); source `090b3485706847ffa842e8031dbda413bc6bfba516cbbeb1fd2f79afd20338ae` (matches the
   ask's expected value and the artifact header :6).
2. Full reads: artifact (151 lines); `nebula.ak` (57 lines, full); `types.ak`, `utils.ak`,
   `validation.ak`, `constants.ak` (full); SOURCE.md, LIMITATIONS.md, VERIFICATION.md;
   `REVIEW-RUBRIC.md`; `sections/karda.md`; locked fixture
   `test/family/locked_fc01/family_vesting_claim.karda`; Phase 8 authority Karda section
   (`PHASE8-DESIGN-ACTIONS.html:865-922` + ledger :156-158).
3. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.karda`
   → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (reproduces
   VERIFICATION.md).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` →
   exit 1, identical diagnostic (A6 control).
5. Precedent verification (reads): CU-047 karda (full — redeemer-blind owner-signer guard,
   disclosed veto, `queued`), CU-094 karda (full — seller narrowing to PubKeyHash, reviewer long
   form), CU-105 karda (body — redeemer-blind signer-guard disposition), CU-135 karda (header —
   two-constructor sum has no single-tag constrType spelling, lines 111-116), CU-016 karda
   (parameter recorded as gap, not relocated, lines 92-100), CU-020 karda (same disposition,
   lines 86-91).
6. Corpus licence + catalogue: `repositories/spacebudz/nebula/4226eae252f3/LICENSE:1` = "MIT
   License"; catalogue CC-0048 row (CSV + JSON in `catalogue/tables/`) = Nebula / Aiken /
   Marketplace / NFT / spacebudz/nebula.
7. Lane-convention census: `grep "/ lane:"` over sibling W3 karda artifacts → zero-padded
   `w3-cu-00NN-karda` on CU-016/CU-020/CU-050/CU-051/CU-137, matching `w3-cu-0048-karda`.
8. W3-selection.md:95 — row note for CU-048 names nebula.ak as the unit's main source file
   (scope claim verified).

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the prebuilt
  `_build/install/default/bin/karda` symlink resolved and executed.
- I did not execute any corpus code (read-only corpus law); Aiken semantics of
  `tx.extra_signatories` = V3 TxInfo signatories view is the campaign-pinned reading (KRD-10 /
  CU-094 precedent), not re-derived from the Aiken stdlib by me.
- I could not cross-check the lane id against `coverage.jsonl`/`units.jsonl`: those ledgers are
  not present under `lode/language-family/corpus-translation-2026-09-17/` (directory listing:
  HARNESS.md, REVIEW-RUBRIC.md, STYLE-GUIDE.md, reviews/, sections/, waves/,
  WORK-ORDER-TEMPLATE.md) and campaign law bars me from touching ledgers regardless. Within-wave
  artifact convention was used instead (check 7).
- Decode-level behavior of the controller-registered `TradeDatumV1` module (module resolution is
  controller-owned per KRD-14 and the accepted W2 pattern; flagged in the lane's own uncertainties
  and audited here as a disclosed gap, not a defect).
- Companion artifacts of the other four languages in this unit (out of scope: this review covers
  the karda artifact only).

## Findings

None. Zero findings in all six classes; verdict ACCEPT (accepted-pending-route, a6_confirmed).
