# W7 r1 senior review — CU-129-muesliswap-myield-contracts x karda

**Verdict: ACCEPT** (a6_confirmed: true — accepted-pending-route conferment basis holds: the
route rejects, every surface form used is authority-sanctioned, and the parse failure is
reproduced and logged)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md); date of review session 2026-10-02; artifact/wave date 2026-09-30.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (matches artifact header
  line 9 and coverage.jsonl `baseline_pin`).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.karda`
  (sha256 6d07921f0c088dac4d868c55f4975cebab9bd5268a911b319a2b595d94bfe3de, verified this session).
- Corpus source of record: `repositories/MuesliSwapTeam/muesliswap-myield-contracts/ece98ab609a9/src/MuesliSwapMYield/Minting.hs`
  (sha256 0a376b4734648c28fef54aa2e7fe9eda7c03786ed4506735570801974f3cf616, verified this
  session — matches the pin in the ask, the artifact header line 6, and SOURCE.md line 10),
  read in full (105 lines).

## Disposition summary

The artifact is a comments-only no-entry artifact: 91 lines of slash comments plus one blank
separator line (line 13), zero bindings, zero combinators, no `exportValidator` registration.
`grep -cv '^/'` returns 1 and `grep -nv '^/'` shows that single line is `13:$` (blank). This
is the campaign's established disposition for minting-endpoint logic on the locked Karda
surface, sanctioned verbatim by style rule KRD-17 ("no-export as withholding the
`exportValidator` registration — DO (CU-084/CU-201 karda): no minting combinator exists
(KRD-15(2)), so the artifact records the gap and registers no entry",
`sections/karda.md:299-303`) and identical in shape to the accepted precedents CU-201 karda
(pilot r1 ACCEPT; comment-only, blank line 13) and CU-108 karda (W3 r1 ACCEPT; comment-only,
blank lines 13 and 27) — verdicts read from `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
(`pilot-r1-CU-201-nft-mint-karda` ACCEPT, `w3-r1-CU-108-opshin-example-nft-minting-policy-karda`
ACCEPT, `pilot-r1-CU-084-transaction-level-minting-karda` ACCEPT).

## Six rubric classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing element of `Minting.hs` is traced in the artifact with accurate line
citations, and every inexpressible leg is recorded in `LIMITATIONS.md` (karda section, lines
44-54). No silent simplification; no weaker surrogate written.

- **MINT-SHAPE gate** (source lines 97-102): artifact lines 53-58 state "the mint value's
  entry for the own symbol must exist and equal exactly the singleton map {MYIELD -> n}; an
  absent symbol, a second token name under it, or a different single name errors" — exactly
  the source's `Map.lookup ownSymbol (getValue mintValue) == Just (Map.fromList
  [(mpTokenName, n)])` with `n = valueOf mintValue ownSymbol mpTokenName`. All three error
  cases verified against the source: absent symbol → `Nothing ≠ Just _`; second token name →
  `Just {MYIELD:n, OTHER:m} ≠ Just {MYIELD:n}`; different single name → map mismatch.
- **BURN arm** (source line 86): artifact lines 59-60 — `n < 0` valid iff owner signed, no
  time condition. Matches `| nOfMYield < 0 = if signedByOwner then () else error ()`.
- **MINT arm** (source lines 87-90): artifact lines 61-74 — `n >= 0` (correctly including
  the zero-quantity singleton case, which the source routes through the `otherwise` arm)
  valid iff owner signed AND the deadline fence. Matches
  `if signedByOwner && after mpDeadline (txInfoValidRange info)`.
- **SIGNER** (source line 105): artifact lines 75-79 — `txSignedBy info mpOwnerPkh`,
  correctly noting signatory membership is surface-expressible but its subject literal is not.
- **Literals**: token name hex `4d5949454c44` decodes to ASCII `MYIELD` (verified:
  `python3 -c "print(bytes.fromhex('4d5949454c44').decode('ascii'))"` → `MYIELD`);
  owner hash `a3f48e41…274` is 28 bytes (verified); deadline `1661612400000` ms →
  `2022-08-27T15:00:00 GMT` (verified via `datetime.fromtimestamp(1661612400, utc)`).
  Header line 22-25 carries all three with correct source lines (59, 79, 80).
- **Fence direction — independently verified exact**: the artifact's reading
  ("`after h (Interval _ t) = upperBound h > t`, a point-vs-end comparison, so the whole
  validity range must lie strictly before mpDeadline") was verified two ways this session:
  (a) WebFetch of
  `https://raw.githubusercontent.com/input-output-hk/plutus/cc72a56eafb02333c96f662581b57504f8f8992f/plutus-ledger-api/src/Plutus/V1/Ledger/Interval.hs`
  (the repo's own pin, `cabal.project` line 110 — verified by `grep -n 'cc72a56e'` →
  `110:  tag: cc72a56eafb02333c96f662581b57504f8f8992f`) returns the verbatim definition
  `after h (Interval _ t) = upperBound h > t` with doc "Check if a value is later than the
  end of an 'Interval'" and `upperBound a = UpperBound (Finite a) True`; (b) the
  corpus-vendored copy
  `repositories/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs:429-431`
  carries the identical definition. The reading is independently corroborated by the repo's
  own README ("Minting must happen before the deadline (set to August 27, 2022, 15:00:00
  GMT)… exactly one mint of 100,000,000 MYIELD has taken place before the deadline" — read
  this session; the artifact's line-3 citation and 100M reference are accurate).
- **No expressible subset omitted**: the only locked-surface-expressible atom of this policy
  is signatory membership (`tx`signatories`, fixture line 4), and its subject (the 28-byte
  owner PKH) has no sanctioned literal spelling — KRD-12 forbids embedding one, KRD-19(3)
  forbids placeholders and unresolved symbols ("don't embed a fabricated key hash and don't
  leave the parameter an unresolved symbol", `sections/karda.md:335-337`). The deadline fence
  needs the range's upper end; the only documented validity view is the effective finite
  LOWER bound (`tx[`validity;`from]`, KRD-06/authority lines 977-981) — a lower-bound
  surrogate would state a different (wrong) fence, and none is written. Writing nothing is
  the fidelity-preserving choice.
- **Purpose preserved (A9)**: header `purpose: minting` (line 8) matches the source
  (`mkPolicy :: MintingPolicy`, `Plutonomy.mkMintingPolicyScript`); no entry is registered
  precisely because the only available combinator (`spendingValidator`) would swap the
  purpose — the artifact says so explicitly (lines 30-38).

### 2. Surface legality (blocking) — PASS

- The only surface forms present are slash comments in the fixture's exact shape
  (`/ text` at line start — `test/family/locked_fc01/family_vesting_claim.karda:1`, KRD-02)
  plus one blank separator line; fixture blank lines are attested (fixture lines 8, 14).
  No invented syntax, no cross-language leakage, no combinators, no pseudo-imports, no
  embedded UPLC (A7 trivially satisfied).
- The no-export posture is sanctioned by KRD-15(2) (only `spendingValidator` has a locked
  contract; the frozen extension list is exactly module/`imports:`/`constrType`/`cast`/
  `spendingValidator`/`exportValidator`) and KRD-17. The artifact's claim about the frozen
  extension list (`karda` lines 31-33) matches `sections/karda.md:208-212`; its
  `spendingValidatorApply` / "Not a spending script" quote is present in the Phase 8
  authority (grep of `PHASE8-DESIGN-ACTIONS.html`: "Not a spending script" FOUND,
  `spendingValidatorApply` 2 occurrences).
- Route behavior is not the legality test (per the ask): the pre-lock route exits nonzero,
  reproduced below — evidence, not a defect.

### 3. Idiomaticity (quality) — PASS

- The artifact follows the accepted minting-endpoint template nearly verbatim (CU-201
  `.karda:24-32` and CU-108 `.karda:29-40` carry the same mapping paragraph structure —
  "the locked surface sanctions only the spendingValidator combinator… so no entry is
  stated and nothing is exported"), so it deviates from no accepted precedent. The header
  cites the chosen layer explicitly (KRD-01: "translated onto the locked Karda surface
  (locked FC01 fixture layer: slash comments and q-shaped bindings)", lines 16-18).
- Leg-labeled contract prose (MINT-SHAPE / BURN / MINT / SIGNER) mirrors CU-108's
  PURPOSE / MINT-SHAPE / NAME-DERIVATION / ONE-SHOT convention.
- KRD-17's mandatory net-acceptance-relation statement is present in both the artifact
  ("admits no transaction at all — strictly stronger than the source…", lines 84-90) and
  LIMITATIONS ("net relation strictly stronger than the source (admits nothing)", line 46)
  — and the relation is correct: admits-nothing accepts a strict subset of the source's
  accepted class.

### 4. Honesty (blocking) — PASS

Every testable claim in the artifact, SOURCE.md and LIMITATIONS.md (karda section) was
audited against reality; none overstated, none fabricated:

- All source line citations verified: mkPolicy 62-63, validateMint 84-105 (signature line
  84, body to 105), MintingParams 49-55 + lifted params 76-81, mkTokenName 59, mpOwnerPkh
  79, mpDeadline 80, redeemer discarded 85 (`validateMint MintingParams {..} _ rawContext`),
  BURN 86, MINT 87-90, gate 97-102, signer 105 — all accurate against the file read in full.
- The `Interval.after` quote and its cabal pin citation (line 110) verified verbatim (above).
- The README citations (line 3; the single 100,000,000 MYIELD mint) verified.
- LIMITATIONS karda's "the artifact is comment-only (no bindings, no entry)" verified
  mechanically (grep non-comment count). Its five recorded gaps each cite the correct rule
  ids (KRD-15(2)/(5)-(6)/(1), KRD-12, KRD-19(3), KRD-16) — all verified against
  `sections/karda.md`.
- The lane's uncertainty flag that the sibling CU-128 karda reads the same helper inverted
  is an honest cross-artifact disclosure for the controller (out of scope here; my own
  verification at CU-129's pin supports this artifact's direction).
- VERIFICATION.md's karda record matches my own reproduced run exactly (below) — no fake
  verification data.

### 5. License/provenance (blocking) — PASS

- Header carries all twelve A1 keys (artifact lines 1-12): unit-id, corpus-row CC-0129,
  source-repo, source-commit ece98ab…, source-path, source-sha256 (verified), license,
  purpose, base-commit, date 2026-09-30, lane w7-cu-0129-karda, reviewer queued.
- `license: unknown` is the verbatim recording of the empty corpus license record
  (verified: `catalogue/tables/contract_catalogue.csv` row CC-0129 has an empty license
  field; `waves/W7-makeup-selection.md` line 53 lists CC-0129 "empty record — promoted",
  user ruling 2026-09-30). The promotion is disclosed in SOURCE.md ("empty corpus record —
  user promotion 2026-09-30") and LIMITATIONS — disclosure judged per the ask, not the
  underlying license question the user settled.
- Lane id `w7-cu-0129-karda` matches the coverage.jsonl lane field and the post-pilot
  convention (same shape as accepted W3 `w3-cu-0108-karda`; pilot cc-based ids retired,
  KRD-19(2)).
- `reviewer: queued` is correct for a first-round artifact (KRD-19(1)); the parenthetical
  matches all sibling W7 karda artifacts checked (CU-127, CU-043, CU-134).
- Subject selection: unambiguous — `src/MuesliSwapMYield/MuesliSwapMYield.hs` is an
  off-chain script serializer (`module Main`, `writePlutusScript`), so Minting.hs is the
  repo's sole on-chain source; no KRD-18 disclosure burden arises.

### 6. Parse evidence (blocking) — PASS

- VERIFICATION.md (karda section, lines 35-40) records the mechanical gate: command
  `dune exec karda -- check <artifact>` via the `_build/install/default/bin/karda` snapshot,
  exit 1, mechanical state parse-rejected-route-prelock, diagnostic `karda vector: empty`.
- **Reproduced by me this session**, exact command from the repo root:
  `_build/install/default/bin/karda check
  /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.karda`
  → **exit=1**, stdout empty, stderr exactly `karda vector: empty`. Matches the recorded
  gate and the coverage.jsonl row verbatim.
- `check` (not `parse`) is the correct karda subcommand per the style guide's verification
  note (post stage0 F-2 correction).
- The identical gate record exists in both accepted precedents (CU-201 and CU-108
  VERIFICATION.md karda sections: exit 1, `karda vector: empty`) — the convention for
  comment-only no-entry artifacts is established.

### A6 determination

a6_confirmed = **true**: every locked-surface form the artifact uses (slash comments, one
blank line — nothing else) is authority-sanctioned (KRD-02, fixture line 1), and the parse
failure is both reproduced (this session, logged above) and logged (VERIFICATION.md +
coverage.jsonl). The rejection stems from the sanctioned no-export posture (empty program
vector), not from any unsanctioned construct.

## Findings (all non-blocking observations; zero blocking findings)

1. **Unit-level posture divergence (reconciliation item, not a per-cell defect — per the
   ask):** the unit's five languages take different postures over the same source (cabol
   fail-closed code-bearing; pascard fail-open signer-only; adabasic spending stand-in;
   cardalog purpose-widened stand-in; karda no-entry fail-closed). For this cell the
   posture is the KRD-17-sanctioned one; the controller owns cross-language reconciliation.
2. **Minor citation nuance:** the artifact's parenthetical "(the CU-128 posture)" for the
   KRD-19(3) set-aside cites a queued W7 sibling rather than an accepted precedent; the
   substantive authority cited (KRD-19(3) itself) is correct, and CU-128's artifact does
   carry the matching posture text (verified by grep). No action required.
3. **Label nuance on the mechanical state:** for a comments-only artifact the
   `parse-rejected-route-prelock` label reflects an empty program vector (`karda vector:
   empty`) rather than rejection of locked forms — inherent to the no-entry disposition,
   disclosed by the diagnostic itself, and identical to both accepted precedents. Recorded
   for completeness; no action required.

## Checks run (this session)

1. `shasum -a 256` on the artifact → `6d07921f0c088dac4d868c55f4975cebab9bd5268a911b319a2b595d94bfe3de` (matches ask and coverage.jsonl).
2. `shasum -a 256` on the corpus source `Minting.hs` → `0a376b4734648c28fef54aa2e7fe9eda7c03786ed4506735570801974f3cf616` (matches expected pin).
3. Full read of `Minting.hs` (105 lines) + line-by-line audit of every artifact citation.
4. Read of SOURCE.md, LIMITATIONS.md, VERIFICATION.md (unit companions; none credited as proof — every claim re-tested).
5. Read of `sections/karda.md` (all cited rule ids checked), locked fixture `test/family/locked_fc01/family_vesting_claim.karda` (sha256 `ad279f33…6153` re-verified against the guide's pin), and greps of `PHASE8-DESIGN-ACTIONS.html`.
6. Read of precedent artifacts CU-084/CU-201/CU-108 `.karda` + their review-log verdicts (all karda ACCEPT) + CU-108/CU-201 VERIFICATION.md karda gates.
7. `grep -n 'cc72a56e' cabal.project` → line 110; WebFetch of `Interval.hs` at the pinned tag cc72a56e → `after` definition verbatim; read of the corpus-vendored `PlutusLedgerApi/V1/Interval.hs:429-431`.
8. Epoch/hex/byte-length verifications (deadline → 2022-08-27T15:00:00 GMT; `4d5949454c44` → `MYIELD`; owner hash → 28 bytes).
9. `grep -nv '^/'` on the artifact and precedents (comment-only + blank line confirmed).
10. The karda parse gate reproduced (exit 1, `karda vector: empty`) — exact command above.
11. Read-only reads of `coverage.jsonl` (CU-129 karda row: state authored-pending-review, review "queued (W7 r1)", lane and sha match) and `review-log.jsonl` (precedent verdicts).
12. `waves/W7-makeup-selection.md` + `catalogue/tables/contract_catalogue.csv` (CC-0129 license record empty, promotion disclosed) and repo audit (`MuesliSwapMYield.hs` is off-chain; Minting.hs sole on-chain source).

## What I did NOT check

- The other four languages' parse gates and artifacts (out of scope for this cell; only
  read for posture-reconciliation context).
- The lane's original 2026-09-30 network session (its curl provenance) — instead re-fetched
  the identical pinned file myself this session.
- CU-128's artifact beyond the posture grep (its fence-direction flag is a controller
  reconciliation item out of this cell's scope).
- The underlying license question for CC-0129 (settled by user ruling 2026-09-30 per the
  ask; only the disclosure was judged).
- `dune build` / `make` (prohibited by the ask); the `_build/install/default/bin/karda`
  binary existed and ran.
- Verification of the source's sha against the upstream GitHub remote (the corpus checkout
  is the source of record; its hash matches the pin).
