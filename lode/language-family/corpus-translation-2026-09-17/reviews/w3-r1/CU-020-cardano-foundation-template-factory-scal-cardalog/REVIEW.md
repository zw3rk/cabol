# REVIEW — CU-020-cardano-foundation-template-factory-scal × cardalog (W3 round 1)

**Verdict: ACCEPT** (recorded accepted-pending-route per rubric §5 / checklist A6:
a6_confirmed = true — every locked-surface form used is authority-sanctioned and
the pre-lock route's parse rejection is reproduced and logged).

- Unit: CU-020-cardano-foundation-template-factory-scal (corpus row CC-0020)
- Language: cardalog
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.clog`
- Artifact sha256: `03465f297539ddf7701db306e6f7f57105eb33aa1bc32aab7a54112570a2dd83` (verified this session, matches the ask)
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-27; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W3 review round 1 (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes)

The translator's self-report was never consulted; `SOURCE.md`/`LIMITATIONS.md`
were treated as claims under audit, none credited as proof. Every testable claim
was audited against the pinned source and the authorities.

## Class 1 — Fidelity (blocking): PASS

Pinned source read in full:
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/fullstack/scalus/Factory.scala`
(sha256 `610261602ee2859b0abaf770b2515c2dc3f4e41be63733ffed845a4bed1fe846`,
verified this session with `shasum -a 256`, matches SOURCE.md:9 and artifact:6).

The source defines two on-chain scripts — a minting policy (`validateCreate`
Factory.scala:88-127, `validateDestroy` :145-155 over `FactoryAction`
Create/Destroy, :33-35) and a spending validator (`validateSpend` :172-191) —
plus `computeTokenName` (:62-63) and `ProductDatum(tag, creator)` (:21-25).

Every policy-bearing element is either traceable in the artifact or recorded:

- **Rendered (expressible subset, CLG-17(a)):** `validateSpend`'s creator-signs
  check (:179 `tx.isSignedBy(datum.creator)`) → artifact:138
  `tx_signer(TxInfo, Creator)` with `Creator` bound from the head's
  `just(product_datum(_Tag, Creator))` (artifact:135-136). The source takes
  `datum: ProductDatum` non-optional (:173), so requiring a present decoded
  datum via `just(...)` is faithful, not strengthened; the inline-vs-checksum
  wiring question is outside the pinned file and is disclosed as an uncertainty
  (LIMITATIONS cardalog lane-uncertainty 1), not hidden.
- **Policy-bearing literals preserved:** FactoryAction constructor tags
  Create = Constr 0 / Destroy = Constr 1 (declaration order, :33-35) →
  artifact:123-124 `create_tag(0).` / `destroy_tag(1).` with the numbering
  assumption disclosed (LIMITATIONS lane-uncertainty 3; CU-018/CU-006/CU-030
  declaration-order precedent — verified in CU-018 .clog:43-45,132-151).
- **Gapped, none silenced:** seed-UTxO consumption (:96), token-name derivation
  `blake2b_256(serialiseData(seedUtxo))` (:62-63,99), exactly-one-mint with name
  and qty 1 (:102-107), product-output scan at `spendingScriptHash` with NFT
  qty 1 (:110-116), inline-datum decode + tag match (:121-124), Create-leg
  creator-signs (:125 — attested relation, unreachable operand; honestly stated
  as "untranslated as written"), Destroy exactly-one-burn qty -1 (:150-154),
  spend-leg own-input exactly-one-factory-token (:182-186) and burn qty -1
  (:189-190), validator parameters `factoryPolicyId`/`spendingScriptHash`
  (:174, :92 — no fabricated literal, CU-019 marker-policy precedent verified in
  CU-019 .clog:29-31), Create redeemer payload binding, error strings
  (:193-204). All present in LIMITATIONS.md cardalog section with correct
  source line citations — I checked each cited line against the source.
- **Purpose never swapped (A9):** the artifact header (:8) records
  `minting + spending` (true of the source); the exported entry is the spending
  validator via the attested `spending_script` constructor (fixture:14), and
  the minting policy takes the CLG-17 no-export posture with its tag facts kept
  and unselected — one of the two postures CLG-17 explicitly permits when a
  whole policy is inexpressible. The header (artifact:28-35) states this
  openly. This is the "dual-purpose source translated to its expressible
  purpose with the other recorded as a gap" case the ask sanctions; the
  recording is complete and accurate.
- **Net acceptance stated and correct (CLG-17):** spending entry weaker
  (strict superset — only creator-signs of the source's three conjuncts is
  enforced; nothing strengthened); minting absent (accepts nothing — strictly
  stronger on that script). Checked against source conjuncts :179, :182-186,
  :189-190. No validity-interval constraint in source; none added (artifact
  header:90-91).

No silent simplification found.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned:

- Directive skeleton (artifact:101-109) matches the locked fixture
  (`test/family/locked_fc01/family_vesting_claim.clog:1-7`) exactly and in
  CLG-02 order: `module/2` (snake unit identifier, CLG-14), `use_module(cardano_plutus_v3)`,
  datum module `use_module(product_datum_v1)` (sibling `<datum>_v1` convention —
  verified CU-018 `config_v1` at CU-018 .clog:126, CU-017 `escrow_datum_v1`,
  CU-019 `factory_datum_v1`), `plutus(v3)`, `export_validator/1`,
  `traversal_bound(tx_signer/2, signatories_of(1))` (fixture:7 form; the bound
  is used — `tx_signer/2` is called at artifact:138, so no LD-D2 unused-bound
  violation).
- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`,
  `:- determinism/2`, artifact:116-121): authority-sanctioned supplemental per
  CLG-12 and Phase 8 LD-D3 ("Use Prolog-shaped directives. Do not import
  Mercury declaration syntax" — extracted from PHASE8-DESIGN-ACTIONS.html this
  session); their non-fixture-attested status is disclosed in LIMITATIONS
  (cardalog bullet 14) as CLG-12 requires. Same shape as accepted CU-017
  .clog:36-50 and CU-019 .clog:64-72.
- Clause head (artifact:130-138): nested `script_context/3`,
  `spending_script/2`, `just/1`, `product_datum/2` — the fixture:10-17 shape;
  body is the imported `tx_signer/2` (fixture:18, CLG-06).
- Named ignores `_Redeemer`, `_TxOutRef`, `_Tag` each occur once, never rebound
  (CLG-05); the source genuinely never reads them in `validateSpend`
  (Factory.scala:172-191 reads only `datum.creator`).
- Tag facts `create_tag(0).`/`destroy_tag(1).` kept with no selecting clause —
  the CU-017 RecipientDeposit posture that CLG-17 itself cites as the model.
- Percent comments only (CLG-01); no cut/if-then-else/disjunction/negation/
  aggregates/foreign spellings (CLG-08/CLG-15); no pseudo-imports or embedded
  host syntax (A7); no invented accessors (CLG-04).
- W3-specific check from the ask: the artifact uses **no** FC04 minting forms
  at all, so the v3-pragma-plus-mint-forms grammar-failure composition does not
  arise; the `:- plutus(v3).` pragma accompanies only the standard locked
  spending shell, as in the fixture and all accepted cardalog precedents.

## Class 3 — Idiomaticity (quality): PASS

Reads like the locked fixture extended by accepted campaign conventions:
entry name `factory_spend/1` describes the policy (CLG-14); module id matches
the CU-017/CU-018/CU-019 `cuNNN_...` pattern; header comment discipline and
layout match CU-018/CU-019 (extensive `%` provenance + disposition block);
tag-fact + LD-D3 declaration idiom matches CU-017/CU-019 verbatim in shape.
No non-idiomatic-but-legal constructs found; no deviation from prior-wave
accepted cardalog precedent without recorded justification.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md and the LIMITATIONS cardalog section:

- All 13 cardalog limitation bullets' source-line citations verified against
  Factory.scala (:96, :62-63/99, :102-107, :110-116, :121-124, :125, :150-154,
  :182-186, :189-190, :193-204, :174/:92 parameters) — all accurate.
- "pkh/1 validates without hashing" — confirmed by Phase 8 LD-D4 ("pkh/1
  validates exactly 56 hexadecimal characters", extracted this session);
  "sha256_eq/2 is pre-lock FC06" — CLG-15 table row confirmed.
- "Datum schema modules are named-but-unbuilt products at the base commit" —
  confirmed: `find . -name '*_datum_v1*' -not -path './.git/*'` and
  `find . -name 'cardano_plutus_v3*'` return nothing; the import is the
  sanctioned A6 posture (CLG-15 product-schema-modules row), disclosed.
- "This lane ran no parser or build; the controller verifies" — consistent with
  VERIFICATION.md carrying controller-run data, which I independently
  reproduced (class 6).
- Net-acceptance sentences match the code and the source (class 1); no
  fail-closed overclaim (contrast pilot-t17's corrected CU-017 claim).
- SOURCE.md's cardalog purpose line ("minting + spending") matches artifact:8.
- No fabricated literals (no invented policy-id/script-hash hex — CLG-19.3
  DON'T avoided); no fake verification data.

No overstated fidelity, no missing limitation I could identify, no fake data.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-12) carries: unit id, corpus row CC-0020, repo
cardano-foundation/cardano-templates, pin cbc86fc5d5a25daece94666a9e6f1c48368c1c72,
path, source sha256 (verified), license MIT (matches the corpus row per the
ask), purpose, base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified:
`git cat-file -t` → commit; `git log -1` → "review(stage0): accept finite R4
exit correction"), date 2026-09-27, lane `w3-cu-0020-cardalog` (CLG-19.2
unit-based convention, matching W2's `w2-cu-018-cardalog`),
`reviewer: queued` — correct per CLG-19.1 for a first review round (this is W3
r1; no earlier review round exists for this artifact). SOURCE.md carries the
same provenance fields (:1-12) and matches the artifact. MIT — no GPL/AGPL
hygiene issue (A8).

## Class 6 — Parse evidence (blocking): PASS (A6 confirmed)

VERIFICATION.md cardalog section (:37-42) records: command
`dune exec cardalog -- check <artifact>` via `_build/install/default/bin/cardalog`,
exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic prefix
`cardalog check: CLOG-LC2-E-PARSE: .../CU-020-cardano-foundation-template-factory-scal.clog:101:59-101:59: inval`
(tail-truncated, same truncation convention as the sibling languages' entries).

Reproduced independently this session from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.clog:101:59-101:59: invalid character '['
EXIT: 1
```

Position 101:59 is the `[` of the module/2 export list (artifact:101) — the
same locked-form rejection the byte-locked fixture itself produces, reproduced
this session:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT: 1
```

**A6 determination: confirmed.** (a) Every locked-surface form the artifact
uses is sanctioned by the fixture, the Phase 8 authority, or the style guide
(class 2 itemization). (b) The parse failure is reproduced and logged in
VERIFICATION.md, and my independent run matches exit code, error class, and
span. The rejection stems from the pre-lock route's grammar (the module/2
export list), not from any unsanctioned construct. Accepted-pending-route is
the correct disposition per rubric §5.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.clog` → `03465f297539ddf7701db306e6f7f57105eb33aa1bc32aab7a54112570a2dd83` (matches ask).
2. `shasum -a 256 <corpus root>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/fullstack/scalus/Factory.scala` → `610261602ee2859b0abaf770b2515c2dc3f4e41be63733ffed845a4bed1fe846` (matches ask/SOURCE.md/artifact header).
3. Full read of Factory.scala (206 lines); line-by-line audit of all header and LIMITATIONS source citations.
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE ... :101:59-101:59: invalid character '['` (reproduces VERIFICATION.md).
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `CLOG-LC2-E-PARSE ... :1:33-1:33: invalid character '['` (baseline: route rejects the locked fixture itself).
6. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log -1 --format="%H %s"` on it → "review(stage0): accept finite R4 exit correction".
7. Read authorities: REVIEW-RUBRIC.md; sections/cardalog.md (CLG-01..19); locked fixture family_vesting_claim.clog; Phase 8 LD-D1..D4 passages extracted from PHASE8-DESIGN-ACTIONS.html.
8. Read accepted precedent artifacts in full: CU-201-nft-mint.clog (pilot r2 ACCEPT; minting-gap/no-swap disposition), CU-019-...-factory-aike.clog (pilot r2 ACCEPT; parameter-no-call-site and tag-fact precedents), CU-017-...-escrow-aiken.clog (pilot; CLG-17 tag-fact model), CU-018-...-escrow-scalu.clog (W2; sibling `<datum>_v1` and declaration-order numbering precedents).
9. `find . -name '*_datum_v1*' -not -path './.git/*'` and `find . -name 'cardano_plutus_v3*'` → no files: schema/datum modules confirmed named-but-unbuilt at this commit, as disclosed.
10. Companion audit: SOURCE.md, LIMITATIONS.md (all five language sections present; cardalog section audited line by line), VERIFICATION.md (all five language sections present; cardalog entry reproduced).

## What I did NOT check

- The other four languages' artifacts in this unit (cabol/pascard/adabasic/karda):
  out of scope for this review; their VERIFICATION.md entries were read only as
  context, not reproduced.
- FactoryExample.scala and the off-chain wiring (outside the pinned source of
  record): not read; the artifact's disclosure that datum-wiring details are
  unknowable from the pinned file is therefore accepted as correctly scoped,
  not verified independently.
- Whether the controller's datum-module products will ultimately pin
  `product_datum/2`'s byte-string field spelling as assumed: unresolvable at
  the base commit by design (CLG-15); disclosed as lane uncertainty 4.
- Scalus's Data-encoding constructor numbering: the declaration-order
  assumption (Create=0, Destroy=1) is inherited from accepted precedent
  (CU-018/CU-006/CU-030) and disclosed as lane uncertainty 3; I did not
  independently verify Scalus compiler behavior (corpus code is never executed).
- HARNESS.md's 2026-09-22 baseline entry: not read; superseded by my own
  fixture run (check 5), which is stronger evidence of the same fact.
- No builds or other test suites run (forbidden by the ask: no dune build/make).

## Reviewer identity

model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max — review provider per the user's 2026-09-24 third substitution
(CLAUDE.md); review date 2026-09-27; W3 review round 1 (campaign plan T-21).
Reviewer is not the author lane; the translator's self-report was never seen.
