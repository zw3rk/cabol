# W7 round-1 senior review — CU-226-bifrost-bridge × karda

**VERDICT: ACCEPT** (accepted-pending-route per A6; the campaign-base route rejects every
locked-surface artifact including the locked fixture itself)

- **a6_confirmed:** true — every locked-surface form the artifact uses is
  authority-sanctioned (evidence below), and the parse failure is reproduced and logged.
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.karda`
  (sha256 `069fa218950a1267311265fb5df0015055699f03b3e1cbe8fa7b2c212dd7840e`, recomputed
  this session, matches the ask and `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`).
- **Corpus source of record:** `repositories/FluidTokens/ft-bifrost-bridge/3a6f29eb7c34/onchain/validators/bitcoin/peg-in.ak`
  (sha256 `68a46ce29155f1074b12a138c65ece05b50e79533fa0c57264c82c273ee974c6`, recomputed
  this session, matches the ask) — read IN FULL (1334 lines).

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact and the corpus source — both match the ask exactly
   (values above).
2. `_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.karda`
   (from `/Users/angerman/Projects/zw3rk/cabol`) → output
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`, **exit 1**.
   Byte-identical to VERIFICATION.md's karda diagnostic; mechanical state
   `parse-rejected-route-prelock` confirmed.
3. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → same diagnostic, **exit 1**: the route rejects the locked fixture itself, so the
   artifact's rejection is route-level, not artifact-specific (A5/A6 evidence).
   Fixture sha256 also recomputed: `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`,
   matching the style guide's recorded lock.
4. ASCII purity (`LC_ALL=C grep -n '[^ -~\t]'` on the artifact) → empty; tab count → 0.
5. Complete code-surface extraction (all non-comment, non-blank lines: artifact lines
   168-275, 24 lines, 8 kernels) — every form checked against the locked fixture
   (`test/family/locked_fc01/family_vesting_claim.karda`), the style guide
   (`sections/karda.md`, KRD-01..19), the Phase 8 authority
   (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
   Karda section lines 866-995, 1266-1269), and accepted karda precedents.
6. Corpus-sibling verification reads (read-only): `onchain/lib/bifrost/authorizer.ak`
   (lines 16-95) and `onchain/lib/bifrost/types/peg-in.ak` (lines 1-120) to test the
   artifact's off-surface "cited for facts only" claims.
7. Corpus-wide grep tests over all 154 `examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda`
   files: hash/byte-string operations in code lines; `&` conjunction usage; membership
   as a binding RHS; negative integer literals; `0<` comparisons.
8. Campaign ledger reads (read-only): `coverage.jsonl`, `units.jsonl`, `review-log.jsonl`
   for CU-226 provenance/lane/reviewer/parse-state, the W7 promotion record, and the
   accepted-precedent status of every cited predecessor.
9. Accepted-precedent reads in full: `CU-229-...karda` (ACCEPT 2026-09-30), `CU-084-...karda`
   (ACCEPT 2026-09-23), `CU-089-...karda` + its LIMITATIONS (ACCEPT 2026-09-24),
   `CU-115-...karda` (found QUEUED, not accepted — see finding N-2).

## Class 1 — Fidelity (blocking): PASS

I traced every policy-bearing literal, branch, operator, and state transition of
peg-in.ak (read in full) to either a rendered kernel or a recorded gap. The artifact
registers no entry (whole-policy no-export posture, KRD-17, per the accepted
CU-084/CU-113/CU-201 disposition — all three verified ACCEPT in review-log.jsonl), so
the fidelity test is the recording's completeness, which I audited exhaustively:

- **All six MPF trie proofs** — block-header inclusion (source :154-159), Duplicate
  membership (:304-309), CompletePegIn sweep membership [CPI-9] (:384-389), NeverSwept
  exclusion [CLR-6] (:277-281), CPI insert (:458-463), pre-insert exclusion (:471-475) —
  each cited with the correct line range in the `proofRootMatches` prose (artifact
  :153-167) and rendered as the root-equality decision `rootMatches:computedRoot=trieRoot`
  (artifact :168-171). No seventh mpf use exists in the source (mpf.empty/mpf.root appear
  only in the untranslated test module :526-1333, itself recorded out of scope in
  LIMITATIONS).
- **Mint-handler conjuncts** (:198-208): peg_in_amount_positive → `pegInAmountPositive`
  (`0<pegInAmount`, matching source `> 0` at :134-136); created_pinned →
  `createdPinnedToUpperBound` (`created=validityUpperBound`, matching `==` at :196-197,
  with the Finite-expect disclosed as caller-side); correct_asset_name, output
  token/datum checks, burn-only/single-positive dispatch (:105-116, :139, :142-150)
  recorded in MINT-VALUE INSPECTION with accurate line cites; block/tx/deposit proofs
  (:152-186) recorded in BITCOIN PROOFS AND BINDING.
- **Close conjuncts** (:330-336): close_authorized → `ownerAuthSigned`; NeverSwept
  timeout → `closeTimeoutElapsed`; Duplicate membership → `proofRootMatches`;
  peg_in_nft_in_input/burnt → MINT-VALUE + `pirNftBurnExact`; [CLR-11] no-fBTC →
  MINT-VALUE with an explicit stay-contract rationale (artifact :122-127). The
  `is_entirely_after` strictness is pinned by the source's OWN boundary test, which I
  verified: `close_rejects_timeout_boundary` (:1078-1087, `fail` at
  `interval.after(created + timeout)`) vs `close_never_swept_happy` (:1065-1074, pass at
  `+1`) — strict `>` over the effective lower bound is correct, and LIMITATIONS honestly
  discloses the aiken-stdlib helper source was not read.
- **CompletePegIn conjuncts** (:483-494): NFT burn → `pirNftBurnExact` (`=-1`, matching
  `== -1` at :367/:324); sweep → `proofRootMatches`; BIP-322/digest (:400-414) →
  DEPOSITOR AUTHORIZATION gap; fBTC quantity (:419-423) + [CPI-6] total (:478-482) →
  `fbtcMintMatchesPegIn` (two equalities + conjunction, faithful to the and-block);
  insert/exclusion → `proofRootMatches`; value/address preservation (:465-469) →
  explicitly kept as contract (artifact :124-127).
- **Spend handler** (:505-518) → `withdrawalByOwnScript` (`ownScriptHash in
  withdrawalCredentials`), a faithful membership rendering of the source's
  `list.any(withdrawals, Pair(Script(h),_) -> h == own_script_hash)` conditional on the
  caller having performed the two unsanctioned fetches — both disclosed.
- **Constants:** `peg_in_close_timeout_ms = 2_592_000_000` recorded in full (artifact
  :213); `mint_tag` recorded truncated as `#"4246..."` with line cite :32 (see N-5).
- **else-reject** (:210, :521-523) subsumed by the no-export absence (artifact :277-287),
  and the net-acceptance relation is stated in both the artifact (:277-287) and
  LIMITATIONS (:77) as KRD-17 requires — I checked its logic: an unregistered artifact
  accepts nothing, so it is strictly stronger, never weaker.
- **Purpose never swapped:** the tri-purpose source (mint :99, withdraw :214, spend :499)
  keeps all three purposes in the header (`purpose: minting/spending/withdrawing`,
  artifact :8) with the no-registration decision reasoned (KRD-15(2)/(3), KRD-17) — the
  KRD-15(3) datum-fabrication argument is verified against the authority (lines 920,
  934-936: the combinator requires a Just datum cast to the supplied type, which the
  source's ignored `Option<Data>` does not state).

## Class 2 — Surface legality (blocking): PASS

The entire code surface is 24 lines in 8 kernels (artifact :168-275). Forms used and
their sanctions:

- `/ ` slash comments, one per line (KRD-02; fixture :1) — verified: every comment line
  starts `/` after optional whitespace; no `%` headers, no `plutus: v3` preamble, no
  `on Tag:` dispatch, no cross-language leakage (KRD-01 single-layer locked surface).
- `name:{[p;q] ... };` q-shaped lambdas (fixture :3-7; authority :866-868) with
  two-space-indented bindings and ` };` closers — matches the accepted CU-089/CU-229
  kernel shape exactly.
- `=` equality — accepted CU-229 `rootMatches:computedRoot=root;`.
- `0<` comparison — the Phase 8 authority's own supplemental fragment `allPositive:&/0<amounts;`
  (authority line 881); strict `>` per KRD-16 (accepted CU-041 re-spell).
- `in` membership (fixture :4; authority :867, :970-972); membership as a binding RHS is
  attested by ACCEPTED artifacts CU-061 (`signed:(datum`signers) in tx`signatories;`) and
  CU-144 (accepted 2026-09-23/24 per review-log).
- Scalar `&` conjunction — attested by ACCEPTED CU-060, CU-088, CU-162, CU-166, CU-228
  (e.g. CU-060 `active:hashMatches&lowerInside&upperInside;`).
- Integer literals `0`, `-1` — KRD-12 sanctions "arbitrary-precision integer literals";
  `-1` is the first negative literal in any karda artifact (corpus-wide grep; see N-1).
- Bound-name lambda tails (`rootMatches`, `ok`, ...) — attested by accepted CU-084
  (`mintedOrBurnt`), CU-089 (`ordered`), CU-229 (`rootMatches`).
- No entry registered / no `imports:` — the KRD-17 no-export posture, matching accepted
  CU-084 (pilot) and CU-113/CU-201 (verified ACCEPT in review-log).

No invented syntax, no pre-lock register forms, no dossier-only algebra (KRD-13), no
unsanctioned views: the kernels take every unreachable operand as a parameter.

## Class 3 — Idiomaticity (quality): PASS with notes

The artifact reads like the locked layer and like the accepted CU-229 twin —
`proofRootMatches` is named and shaped after CU-229's accepted kernel (honestly labeled
"the CU-229 twin", artifact :153). Naming is KRD-11 lowerCamelCase throughout; the
deadline arrives by parameter rather than hardcoded (KRD-09 compliant, artifact :225);
the kernels state Boolean decisions over relocated operands exactly as the campaign's
kernel convention. Non-blocking notes N-1..N-5 below.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md and the artifact header
was tested; none failed:

- Both sha256s recomputed and match (checks 1).
- ~30 source line-citations spot-verified against peg-in.ak — all accurate (e.g. :139
  asset-name equality, :194-197 created pin, :262-265 timeout, :400-414 BIP-322, :465-469
  preservation, :505-518 spend, :1076-1087 boundary test).
- `authorizer.ak` citations EXACT: lines 24-26 (create_auth CardanoSignature arm) and
  45-46 (`CardanoSignatureAuth { hash, extra_signatories } -> list.has(extra_signatories, hash)`)
  — the kernel's rendering `ownerAuthHash in extraSignatories` is faithful — and lines
  48-89 are indeed the four other AuthorizationMethod arms (SpendScript :48-60,
  WithdrawScript :62-65, MintScript :67-75, TokenOwnership :76-89), kept as contract
  exactly as disclosed.
- `types/peg-in.ak` dispatch facts TRUE: ActionType Close (:74) / CompletePegIn (:85),
  PegInWithdrawRedeemer (:113-117) (see N-3 for a line-range imprecision).
- The "CU-229 survey record" claim ("blake/sha256 and length/index/slice / append/cons
  appear only inside slash comments across all accepted karda artifacts") was tested
  corpus-wide: no hash or byte-string OPERATION appears in any karda artifact's code
  lines — claim holds.
- The "CU-089 record" claims (upper-bound view unsanctioned; integer addition outside
  the sanctioned set) verified in the accepted CU-089 LIMITATIONS ("no sanctioned
  checked view for upper bound"; "integer arithmetic, outside the sanctioned locked set").
- No fake verification: the lane honestly recorded it ran no compiler; VERIFICATION.md's
  gate is the controller's, and my independent reproduction matches byte-for-byte.
- W7 license-ruling disclosure present and verbatim (`license: unknown` = units.jsonl
  value; LIMITATIONS :76 and :79 disclose the empty corpus record and the user promotion;
  judged as disclosure per the ask).

## Class 5 — License/provenance (blocking): PASS

All 12 header keys present and ledger-consistent: unit-id CU-226-bifrost-bridge,
corpus-row CC-0226, repo FluidTokens/ft-bifrost-bridge, pin 3a6f29eb7c34..., path
onchain/validators/bitcoin/peg-in.ak, source-sha256 68a46ce2...74c6 (recomputed),
license unknown (verbatim per the 2026-09-30 user ruling), base-commit 2c2700dcc4b9...,
date 2026-09-30, lane w7-cu-0226-karda (matches coverage.jsonl and the w7-<unit>-karda
convention of accepted CU-229's `w5-cu-0229-karda`), reviewer `queued` — correct for
round 1 (review-log has no prior CU-226 row; coverage `state: authored-pending-review`,
`review: queued (W7 r1)`).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md's karda section records the command (`dune exec karda -- check`,
executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, and first diagnostic `karda syntax line 1, column 1-line
1, column 1: unexpected character` — reproduced exactly by my own run of
`_build/install/default/bin/karda check` on the artifact (check 2). The locked fixture
fails identically (check 3), confirming the rejection is the documented pre-lock-route
behavior (style-guide Verification note), not an artifact defect.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses is sanctioned
(Class 2 evidence); (b) the parse failure is reproduced (check 2) and logged in
VERIFICATION.md. The artifact is ACCEPT as accepted-pending-route.

## Non-blocking notes (recorded for the controller; none requires a revise round)

- **N-1 (first-use observation, class 2/3):** `burnt:burntQuantity=-1;` (artifact :240)
  is the first negative integer literal in any karda artifact's code (corpus-wide grep;
  CU-115, also queued, uses none). KRD-12's "arbitrary-precision integer literals"
  covers it and q spells negative int atoms exactly so; sanctioned, flagged as first use
  for the route-integration re-gate.
- **N-2 (citation precision, class 3):** the artifact cites "CU-115 quantities /
  CU-115 kernels / the CU-115 uAdaMintMatchesDiff shape" as idiom attestation
  (artifact :147, :250-252). CU-115 karda is a same-wave W7 sibling still QUEUED (not in
  the accepted set) — it is not yet an accepted precedent. The device itself is
  independently attested by ACCEPTED CU-084/CU-089/CU-229, so legality is unaffected;
  future lanes should cite accepted cells only.
- **N-3 (citation precision, class 4, claim's substance TRUE):** the redeemer-shape
  citation "types/peg-in.ak lines 70-117" (artifact :70-71) covers ActionType (:70-111)
  and PegInWithdrawRedeemer (:113-117) but not the ClosePegInProof constructors
  NeverSwept/Duplicate, which live at :46-68 (the sibling pascard LIMITATIONS cites
  :46-68 correctly). The asserted dispatch facts are accurate.
- **N-4 (documentation precision, class 1):** `fbtcMintMatchesPegIn`'s cited range
  "source lines 417-423" includes the address conjunct `fbtc_output.address == recipient`
  (:418), which the kernel does not state; unlike [CLR-11] it has no individual
  stay-contract sentence. It is covered by the arm-level unstatable entry (LIMITATIONS
  :66, mint/withdraw arms) and by the same paragraph's "the outputs view ... are
  unsanctioned" — recorded, so not a silent simplification.
- **N-5 (documentation precision, class 1):** `mint_tag` is recorded as `#"4246..."`
  (artifact :82-83) rather than the full literal `#"4246522d6d696e742d7631"` (:32) or its
  ASCII "BFR-mint-v1"; the karda LIMITATIONS, unlike the adabasic/cardalog sections,
  records no prose constant entry. Traceable to the sha-pinned source line; no
  expressible consumer exists.
- **N-6 (reconciliation item, not a per-cell defect, per the ask):** the unit's four
  languages take different postures (pascard renders the withdraw handler; adabasic and
  cardalog render fail-closed shells; karda registers nothing). Each discloses its own
  posture fully; unit-level reconciliation is controller business.

## What I did NOT check

- I did not run `dune build` or `make` (prohibited by the ask); the `karda` binary at
  `_build/install/default/bin/karda` existed and ran, so no staleness finding arises.
- I did not execute any corpus code (read-only law); the corpus sibling modules
  (authorizer.ak, types/peg-in.ak) were read, never executed.
- I did not audit the artifact's semantic behavior under the future locked route (no
  locked route exists at the base commit); A6 covers sanction + reproduced rejection only.
- I did not verify the upstream aiken-stdlib `interval.is_entirely_after` source —
  neither did the lane, and LIMITATIONS discloses exactly that, grounding strictness in
  the source's own tests instead (which I verified).
- I did not review the unit's other four language artifacts (separate reviews) beyond
  the reconciliation note N-6.
- I did not re-adjudicate the underlying license question (settled by the user on
  2026-09-30; only the disclosure was judged, per the ask).
