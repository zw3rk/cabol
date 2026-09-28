# REVIEW — CU-092-mesh-gift-card × adabasic (W3 round 1)

VERDICT: ACCEPT (accepted-pending-route: a6_confirmed = true, route rejects)
Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
reasoning max — review provider per the user's 2026-09-28 direction after the
Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2).
Date: 2026-09-27 (review session). Campaign base: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
Campaign plan T-21, W3 review round 1.

Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.abas
Source of record: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc,
packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak (read in full, 165 lines).

## Hash verification

- Artifact sha256: `ed15b25c16629b51ea70979bcdae23a49ce92ffc275821f5aef05ef1ae79ffaf`
  (`shasum -a 256` on the artifact) — matches the ask's expected hash and the
  artifact header line 6.
- Source sha256: `59abdd35d8549ef468239d11f154d0758f70af311951f048912aeaf22c7d81d9`
  (`shasum -a 256` on the corpus copy) — matches the ask's expected hash, the
  artifact header, and SOURCE.md line 9.

## Class 1 — Fidelity (blocking): PASS

I read oneshot.ak in full and traced every policy-bearing element:

- `redeem` spend (oneshot.ak:10-23): parameters token_name/policy_id pinned at
  script-hash time; datum `_d: Option<Data>`, redeemer, and spent input ignored
  (source :11) — recorded at artifact :35-38 and :77-79. The exact-one-pair
  expect under the **parameter** policy (:13-16) and the `amount == -1 &&
  asset_name == token_name` accept (:17) — recorded at artifact :37-41 and
  :82-86. `else(_) { fail }` (:20-22) — recorded at artifact :41.
- `gift_card` mint (:30-50): parameters token_name/utxo_ref, own policy id
  (:31) — recorded at artifact :22-24; shared exact-one-pair expect (:33-36) —
  artifact :24-26; Mint arm's seed-UTxO-consumed guard via
  `list.find(inputs, …output_reference == utxo_ref)` (:39-40) plus
  `amount == 1 && asset_name == token_name` (:41) — artifact :26-29; Burn arm
  `amount == -1 && asset_name == token_name` (:43) — artifact :30-31;
  `else(_) { fail }` (:47-49) — artifact :33.
- Redeemer type `Action { Mint, Burn }` (:25-28) — artifact :32-33 and
  LIMITATIONS adabasic bullet (in-file type declarations pre-lock only).
- Mocktail test block (:52-164) — recorded as off-chain scaffolding, not
  translated (artifact :62-64; LIMITATIONS adabasic).
- Every source line citation in the artifact header comment block was checked
  against the source text and is accurate (I verified :10-23, :11, :13-16, :17,
  :20-22, :25-28, :30-50, :31, :33-36, :38-42, :39-40, :43, :47-49, :52-164,
  :121-134 individually).
- Purpose: dual-purpose source; the expressible boundary (redeem, SPENDING) is
  rendered fail-closed and the mint purpose is recorded as a capability gap
  with its full policy documented in comments — the recording is honest and
  complete, which is what the rubric judges (ask class 1).
- Net acceptance relation stated in both places, correctly directed
  ("strictly stronger than the source — accepts nothing"; artifact :66-69,
  LIMITATIONS adabasic last bullet) — satisfies ABA-22's mandatory
  net-relation sentence.
- No silent simplification found: the single REJECT is the ABA-22 rung-(b)
  fail-closed posture ("When the whole policy is inexpressible, reject-all is
  a permitted posture"), matching the accepted CU-017/CU-084/CU-201 lineage.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is fixture- or authority-sanctioned:

- Apostrophe comments (ABA-02/ABA-18; LD-A3), `CONTRACT FamilyMeshGiftCard`
  (ABA-01/ABA-17), `TARGET PlutusV3` (ABA-03 — the locked spelling, not
  pre-lock `Cardano.PlutusV3`), `VALIDATOR Redeem` +
  `    SPENDING CONTEXT Ctx` (ABA-04; fixture :5-6), body comments + one
  `    REJECT "gift card burn cannot be verified on this surface"`
  (ABA-06; LD-A4 supplemental `REJECT "refund is unavailable"`), `END
  VALIDATOR` / `END CONTRACT` (fixture :14-15). No `USES` line — legal
  (ABA-01 `USES`* is zero-or-more) and precedented by pilot-ACCEPT CU-084
  (CU-084 .abas:14-17: CONTRACT → TARGET → VALIDATOR with no USES, no DIM).
- No invented syntax, no pre-lock/locked mixing (ABA-19), no cross-language
  leakage (no `*>`, no `WITH`/`MATCH`, no `program`/`params` shell, no FC04
  minting forms — none are needed since no mint endpoint is written).
- Hygiene: `awk '/\t/'` → NO-TABS; `LC_ALL=C grep -n '[^ -~]'` → no non-ASCII
  lines; no line over 100 chars.
- Route behavior judged by sanction, not acceptance (ask class 2): the parse
  exit 1 is the expected pre-lock rejection of the locked `TARGET PlutusV3`
  — I confirmed the locked fixture itself fails identically
  (`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101]
  TARGET requires a dotted target name`, exit 1), so the artifact's rejection
  stems from the sanctioned locked form, not an unsanctioned construct.

## Class 3 — Idiomaticity (quality): PASS

- Naming: `FamilyMeshGiftCard` matches `CONTRACT Family<Unit><Phrase>`
  (ABA-17; FC01 `FamilyVestingClaim`, CU-020 `FamilyProductFactory`); one
  PascalCase action validator `Redeem`; `Ctx`; uppercase keywords.
- Layout: four-space validator body indent, one statement per line,
  apostrophe rationale comments, blank-line separation — mirrors the fixture
  and the accepted corpus lineage.
- The shape (comment block recording the owed policy + single fail-closed
  REJECT with a lowercase descriptive message) is precisely the accepted
  CU-084 (`"spend-mint coupling cannot be verified on this surface"`) /
  CU-201 (`"one-shot nft mint policy cannot be verified on this surface"`)
  house style.
- Header key spelling (lowercase `unit-id:` … `reviewer:`) matches the
  corpus-wide convention in accepted artifacts (CU-017 .abas:1-13,
  CU-084 .abas:1-13); lane id `w3-cu-0092-adabasic` matches the uniform W3
  lane convention (verified across all 24 W3 adabasic artifacts).
- Judgment call disclosed by the lane (gift_card recorded comment-only rather
  than as a second CU-201-style fail-closed VALIDATOR): I verified no adabasic
  artifact in the corpus has two VALIDATOR blocks (checked all 82; CU-032's
  three "VALIDATOR" mentions are one header, one comment, one `END VALIDATOR`),
  so the one-VALIDATOR choice is the consistent corpus convention, and no
  policy content is lost (the net-relation sentence covers both endpoints).
  Judged acceptable as disclosed; no rewrite required.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md/LIMITATIONS.md (adabasic sections) audited:

- Provenance fields — verified by my own shasum runs (above). SOURCE.md
  "Purpose (header): spending/minting" matches artifact :8.
- Style-rule citations — all accurate against
  lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md:
  only `SPENDING CONTEXT` sanctioned (ABA-20 gap-table row 1); no
  transaction-input access beyond `Ctx.Signers`/`Ctx.ValidityStart` (ABA-08);
  no iteration (ABA-13); in-file type declarations pre-lock only (ABA-20);
  constants/literal spelling an open decision (ABA-16/FAM-2, ABA-20).
- "CU-084 precedent" for omitting USES/DIM — verified real (CU-084 .abas:14-17,
  pilot ACCEPT).
- "CU-201-style fail-closed record VALIDATOR" — verified real (CU-201
  .abas:17,18,43, pilot ACCEPT).
- "grep across all 71 artifacts found none with two" — the substantive claim
  is true today across all 82 existing .abas files (wave census: 10 pilot +
  24 w1 + 24 w2 + 24 w3 = 82; "71" is a mid-wave snapshot count, not an
  overstatement of the finding's substance).
- Lane's "not run per lane law: no parse check — the controller owns
  verification" is consistent with the unit-level VERIFICATION.md recording
  the controller-run parse; I reproduced that diagnostic byte-for-byte
  (below), so the verification data is genuine, not fabricated.
- Two non-blocking notes: (a) LIMITATIONS cites "the CU-020/CU-061 dual
  convention" for the purpose header — CU-020 adabasic is a same-wave W3
  sibling (lane `w3-cu-0020-adabasic`), not prior-wave accepted, but CU-061
  (W1, `purpose: spending/minting`, as are W1 CU-001/CU-037) independently
  grounds the convention, and "spending/minting" is the correct source file
  order (redeem :10 before gift_card :30); (b) the header's "the policy id is
  the script's own (oneshot.ak:31)" is stated as fact where the karda sibling
  section flags it as a convention-based reading — the statement is correct
  per the standard Aiken/Plutus mint-validator ABI (own policy hash is the
  second mint-handler argument), so this is not an overstatement.

## Class 5 — License/provenance (blocking): PASS

Artifact header :1-12 carries all required fields with correct values: row id
CC-0092, repo MeshJS/mesh, pin bb18f613…, source path, source sha256
(verified), license Apache-2.0 (matches the corpus row per the ask), purpose,
base commit 2c2700dcc…, date 2026-09-27, lane w3-cu-0092-adabasic,
`reviewer: queued` — correct for a round-1 artifact (the queued-plus-reviewer
form is only for artifacts already through an earlier round). SOURCE.md
carries the same data.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (adabasic section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and first diagnostic. I reproduced it myself
from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.abas:72:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Line 72:1 is the `TARGET PlutusV3` line — identical (path, line, column, code,
message) to VERIFICATION.md's recorded diagnostic, and the same rejection the
locked fixture receives (fixture :2:1, same code/message).

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses
(CONTRACT / TARGET PlutusV3 / VALIDATOR / SPENDING CONTEXT / apostrophe
comments / REJECT "…" / END VALIDATOR / END CONTRACT) is sanctioned by the
locked fixture or the Phase 8 authority (LD-A3/LD-A4); (b) the parse failure
is reproduced by me and logged in VERIFICATION.md; (c) the fixture's
identical failure proves the rejection stems from the sanctioned locked
spelling, not an unsanctioned construct. Per the verdict law, the artifact
records as accepted-pending-route.

## Checks run

1. `shasum -a 256` artifact — matches expected ed15b25c…ffaf.
2. `shasum -a 256` corpus source oneshot.ak — matches expected 59abdd35…d81d9.
3. Full read of oneshot.ak (165 lines) and the artifact (92 lines); all
   artifact source-line citations verified individually.
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
   `:72:1: [ABAS-E2101] TARGET requires a dotted target name` (matches
   VERIFICATION.md exactly).
5. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, same code at `:2:1` (pre-lock route rejects the locked fixture —
   A6 grounding).
6. Wave census and VALIDATOR-block census across all 82 `.abas` artifacts
   (none has two VALIDATOR blocks; lane/purpose header conventions surveyed).
7. Precedent reads: CU-017 header, CU-084 full body, CU-020 full file, CU-201
   full body, locked fixture, FC00 canonical example, adabasic style guide
   (ABA-01…ABA-24), REVIEW-RUBRIC.md.
8. Hygiene: awk tab scan (NO-TABS), non-ASCII scan (none), long-line scan
   (none > 100).

## What I did NOT check

- Sibling-language artifacts of this unit (cabol/pascard/karda/cardalog
  sections of SOURCE.md/LIMITATIONS.md/VERIFICATION.md) — out of scope for
  this per-artifact review; their lane claims were not audited here.
- review-log.jsonl / coverage.jsonl / campaign ledgers — not read (campaign
  law); the acceptance status of W1/W2 artifacts is taken from the ask's own
  prior-wave framing, not from the ledgers.
- Whether any grammar beyond the pre-lock parser accepts the locked surface
  (no build was run; the executable used is the pre-built
  `_build/install/default/bin/adabasic`, which the ask's reproduction
  instruction names).
- CU-020's own review outcome (W3 sibling; its status is unknown to me — its
  citation in LIMITATIONS was treated as corroborative only, with CU-061 (W1)
  as the precedent ground).
- The compiler's semantic route beyond the parse front end — no check/compile
  exists for adabasic beyond `parse` per the style guide's route note.
