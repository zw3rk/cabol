# Senior review (W7 round 2 — FINAL) — CU-128-muesliswap-pool-contracts × karda

**VERDICT: ACCEPT** (recorded accepted-pending-route: a6_confirmed true and the
pre-lock route rejects the sanctioned locked surface, reproduced below) — **FINAL
at this round per L-5.**

- unit_id: CU-128-muesliswap-pool-contracts
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.karda
- artifact sha256 (verified this session, check 1): 58927cf414ecfe0a2e0e0e27db8d0f60c5451e681e49c2ebec9d81959b590c6b (matches the ask; differs from round 1's fc59b951… — the file was revised as directed)
- corpus source: repositories/MuesliSwapTeam/muesliswap-cardano-pool-contracts/19f5418d385f/dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs under the corpus checkout; sha256 verified this session (check 1): 7879dad21ac9261398fd5c932ed511f07db67eb07037310023e5ad1aadcfcbe7 (matches the ask, SOURCE.md:10, artifact :6); read IN FULL this session (697 newline-terminated lines, 698 display lines — final line unterminated). Sibling modules read for citation audit: ConstantProductPool/Types.hs (all 83 lines), ConstantProductPool/Utils.hs (all 130), Utils/OnChainUtils.hs (all 103), BatchOrder/Types.hs (all 70), ConstantProductPoolNFT/Utils.hs (all 20), ConstantProductFactory/OnChain.hs (:95-130, the license conjunct corroborator)
- reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); date 2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified real, check 2); W7 review round 2 (campaign plan T-21/L-5)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes, verdict law, A6 §5)
- style authorities: sections/karda.md (KRD-01..KRD-19, read in full), test/family/locked_fc01/family_vesting_claim.karda (read in full; sha256 verified = ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153, the style-guide pin), PHASE8-DESIGN-ACTIONS.html (sha256 verified = 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4, the style-guide pin), examples/family/contracts/ FC00–FC07 (present, listed; pre-lock per KRD-01)
- bias control: the translator's/reviser's/controller's notes were not credited as proof; SOURCE.md/LIMITATIONS.md are controller-assembled and every testable claim in the karda slice was audited against reality this session

## Round-1 corrections — verification on the current bytes

- **F1 (license-deadline fence direction, 4 occurrences) — applied-exactly.**
  All four places now state the corrected relation. Header DirectSwap (artifact
  :54-61): "the swapper-license deadline (after 237; the deadline is
  bsToInteger, OnChainUtils.hs:79-86, of the token name of the single token
  under the swapper-license symbol on the input at redeemer index licenseIndex,
  licenseDeadline OnChainUtils.hs:88-97) is strictly later than the end of the
  validity range -- the whole validity window lies strictly before the deadline,
  so the license is unexpired throughout". Header ApplyPool (:71-74): same
  relation, "(same licenseDeadline scheme)". Policy comment DirectSwap
  (:190-198): same relation with the full derivation and "(the source's `after`
  fence is strict -- PlutusLedgerApi/V1/Interval.hs:429-431)". Policy comment
  ApplyPool (:203-206): same relation, "(same scheme)". I re-derived the ground
  truth myself: corpus checkout
  repositories/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs:429-431
  reads `after h (Interval _ t) = upperBound h > t` (read this session), so with
  h = deadline and the interval = the validity range, the conjunct (OnChain.hs:237,
  batcher twin :384) holds iff the deadline is strictly later than the window
  end — exactly what the artifact now records; corroborated by the source's own
  doc comments "not be expired" (:136) / "The license of batcher is not expired"
  (:245) and the factory twin documented "non-expired creator license"
  (ConstantProductFactory/OnChain.hs item 10, conjunct read at :119 region).
  Deviation note (an improvement, not a defect): the policy-comment occurrence
  also replaced round-1's O-1 loose `KRD-16` tail-citation with the
  Interval.hs helper-definition citation — round-1's own O-1 suggestion. The
  karda LIMITATIONS entry (:77) states no direction, as round 1 predicted.
- **F2 ("no common conjunct" false claim, 2 occurrences) — applied-exactly.**
  Both occurrences replaced with the true statement. Header (:114-117): "The two
  legs share the value-shape, NFT-continuity and factory-1/1 conjuncts, and
  every such shared conjunct needs the unsanctioned input/output/value-traversal
  views (KRD-15(5)); beyond them the legs' obligations are disjoint, and every
  leg needs unsanctioned views end to end: …" (the correction's "no expressible
  [tx;datum] leg … so no rule is stated and every spend rejects" tail appears at
  :129-132). Policy comment (:171-176): near-verbatim the round-1 suggested
  wording. Verified true against the source: DirectSwap (:229-238) and ApplyPool
  (:382-390) share exactly `validPoolValue` (:229/:382, :313), nft-in==nft-out
  (:230/:385), factory-in==1 (:231/:386), factory-out==1 (:232/:387) — the
  artifact's three-part list matches; LP-continuity (:233) is DirectSwap-only
  (ApplyPool instead ties LP mint to the delta at :388), correctly not claimed
  shared. `grep -n "no common conjunct" <artifact>` → no hits (check 7).
  The statement now also matches the accepted CU-110 precedent's accurate
  phrasing ("disjoint obligations with no common conjunct beyond the shared
  prefix", CU-110 .karda:79-80, read this session).

## Class-by-class result (scored afresh)

1. **Fidelity — PASS.** All ten DirectSwap conjuncts (OnChain.hs:229-238) and
   all nine ApplyPool conjuncts (:382-390) are recorded in implemented order
   with correct citations (artifact :39-65, :67-104 header; :178-214 policy
   comment). Spot-verified this session, among others: the PoolParams lift
   (:97-103, five fields exact); PoolDatum tag 0 / four fields in source order
   (Types.hs:24-29, index at :32); redeemer tags ApplyPool 0 / DirectSwap 1
   (Types.hs:41-51); dispatch (:112-119); assertPoolValue 4/5/6 census
   (OnChainUtils.hs:29-43); poolNFTOf unique-quantity-1 (NFT/Utils.hs:14-20);
   LP coin = (liquidity symbol, NFT token name) (:195); no-mint (:234);
   checkSwap recorded exactly — all four reserves positive,
   ((newA·feeDen − inA·feeNum)·(newB·feeDen − inB·feeNum)) ≥ feeDen²·oldA·oldB,
   inA/inB = max 0 (new−old), feeNum = swapFee, feeDen = 10000, Uniswap Eq (11)
   (:207-224); own-output NFT-filtered scan (:181-186) and mustFindScriptDatum
   inline-or-hash resolution (OnChainUtils.hs:56-63); license legs (F1 above);
   hasNoInputFromBatcher inline-OrderDatum "MuesliSwap_AMM" scan (:238;
   Utils.hs:76-86; BatchOrder/Types.hs:60-62 — inline-only, correct);
   batcher key-hash signer gate (:334-336, :383); totalDeltaLiquidity mint tie
   (:317, :326, :388); applyOrders pairing/fold/base-case/unequal-length error
   (:328-376, :341-355) with the exact initial/final 4-tuples; applyStep guards
   and OrderStep tags 0/1/2 (:393-427; BatchOrder/Types.hs:39-44);
   Deposit/Withdraw/OneSideDeposit economics incl. calculateDepositAmount
   (Utils.hs:57-74), pro-rata divides (:583-584), calculateSwapAmount sqrt
   (Utils.hs:106-115), getAmountOut (Utils.hs:117-124), the deltaLiquidity
   formula (:680), validOutDatum (Utils.hs:126-130); findOwnInputV2
   (Utils.hs:94-102) and the :121 datum decode as boundary work. Purpose never
   swapped: the file's only entry is a Validator (:89-103); the row-level
   "Spending + minting" divergence is disclosed in the header (:33-37) with the
   subject selection (NFT/LP/factory/license are separate scripts imported as
   parameters; no minting combinator exists, KRD-15(2)) — judged as disclosure,
   correct. PoolParams recorded as a gap, not relocated/instantiated
   (KRD-19(3); CU-010 posture) — relocation would reshape the four-field datum
   the continuity legs carry. Net acceptance relation stated with the correct
   direction (:136-140: strictly stronger, admits no spend). No silent
   simplification found; every gap has a LIMITATIONS karda entry (:73-84).
2. **Surface legality — PASS.** The 9 code lines (168, 177, 233, 234, 241-244,
   247; enumerated by check 6) are exactly the locked skeleton, byte-shaped on
   the fixture: ``imports:`PlutusV3`PoolDatumV1;`` (fixture:2; KRD-03(1);
   named-but-unbuilt datum module = adjudicated CU-019 convention, applied by
   accepted CU-110), ``poolLogic:{[tx;datum]`` … ``0b`` … `` };`` (fixture:3-7;
   KRD-03(2)/KRD-07; constant-0b = KRD-17 rung (b), the CU-019/CU-103/CU-110
   pool posture; unused [tx;datum] params adjudicated CU-019 C-3), the
   four-line ``compiledValidator:PlutusV3.spendingValidator[PoolDatumV1.PoolDatum; poolLogic];``
   (fixture:10-13; KRD-03(3)) and
   ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];``
   (fixture:16; KRD-05). 233 slash-comment lines, 0 percent comments, 0
   non-ASCII bytes, 0 tabs (checks 4-6); one layer only (KRD-01); no pre-lock
   vocabulary, no dossier algebra, no cross-language leakage, nothing outside
   the frozen extension list. The route's nonzero exit is the pre-lock baseline
   rejecting the sanctioned surface — identical rejection on the fixture itself
   (check 3b) — A6 evidence, not a defect.
3. **Idiomaticity — PASS.** Reads like the locked fixture and the accepted
   same-posture artifacts: lowerCamelCase poolLogic/compiledValidator (KRD-11),
   skeleton in fixture order (KRD-03), comments-inside-lambda matching accepted
   CU-110 (same 9-line skeleton verified this session, check 11), datum-module
   banner with the CU-019/CU-103/CU-144/CU-110 convention, datum fields in true
   source order, unit-based lane id w7-cu-0128-karda and reviewer `queued`
   (KRD-19(1)/(2)), net acceptance sentence present (KRD-17). No style-rule
   violation found.
4. **Honesty — PASS.** Every testable claim audited true: both sha256 pins
   re-verified (check 1); every sibling-module line-range citation opened and
   confirmed (class 1 list); the unattested-arithmetic claim (artifact :124-127)
   verified by a fresh sweep over all corpus karda code lines — zero operation
   occurrences of scalar `*`, binary `-`, `divide`, `max`, `sqrt`; the only
   pattern hits are the identifier substrings `sqrtInRange` (CU-043 .karda:44)
   and `maxValueHolds` (CU-162 .karda:11), lambda-parameter names, not
   operations (check 8); "Not run: the karda syntax route" (LIMITATIONS.md:84)
   honest and consistent with the controller-owned gate; the W7 user-ruling
   license promotion disclosed (LIMITATIONS.md:86) with GPL-3.0 corroborated
   against the pinned tree's LICENSE ("GNU GENERAL PUBLIC LICENSE Version 3,
   29 June 2007", check 9) and the catalogue row's empty license column
   (check 10) — disclosure judged, correct; the CU-115 no-karda-artifact note
   (:86) was true when written (a CU-115 karda artifact exists now, same wave
   later lane — time-qualified statement, round-1 O-4, no action). No
   overstated fidelity, no missing material limitation, no fabricated
   verification datum.
5. **License/provenance — PASS.** The header carries all required fields —
   unit-id (:1), corpus-row CC-0128 (:2), repo (:3), pin 19f5418d… (:4), path
   (:5), source sha256 (:6, verified), license GPL-3.0 (:7, ruled license
   recorded verbatim, corroborated), purpose spending (:8), base commit (:9,
   verified real), date 2026-09-30 (:10), lane w7-cu-0128-karda (:11), reviewer
   `queued` + never-self-accept prose (:12) — correct for an unaccepted
   artifact at round 2 (KRD-19(1)). Catalogue row CC-0128
   (catalogue/tables/contract_catalogue.csv:129, corpus checkout) confirms
   identity, AMM / DEX, repo URL, purposes "Spending + minting" (the disclosed
   row-level divergence). SOURCE.md's karda section (:36-40) matches the
   artifact (path, purpose spending, provenance verified — the slice I
   verified myself). All five languages state purpose spending — consistent
   unit posture.
6. **Parse evidence — PASS.** VERIFICATION.md's karda entry (:35-40) records
   command/exit 1/mechanical state parse-rejected-route-prelock/first
   diagnostic "karda syntax line 1, column 1-line 1, column 1: unexpected
   character" — reproduced this session byte-identically on the current bytes
   (check 3), and the locked fixture rejects identically (check 3b),
   confirming the failure is the pre-lock route rejecting the sanctioned
   locked surface (line 1 column 1 is the `/` comment opener; the
   comment-heavy revision cannot shift it).

## A6 determination

**a6_confirmed: true.** (a) Every locked-surface form the artifact uses is
sanctioned: the 9 code lines are byte-shaped on the locked fixture (compared
this session), the forms are inside the frozen extension list
(module/imports:/constrType/cast/spendingValidator/exportValidator) and
KRD-01..KRD-19, and the constant-0b posture is the adjudicated reject-all
convention (KRD-17(b); CU-019/CU-103/CU-110, and CU-056 per round 1). (b) The
parse failure is reproduced and logged (VERIFICATION.md + checks 3/3b). The
route must not be pleased by rewriting into pre-lock spelling.

## Non-blocking observations (no correction required; for the record)

- O-3 residual (round-1 O-3, explicitly no-correction-required): the karda
  LIMITATIONS section (:73-84) still lacks the PoolDatum-Eq-omits-pdSwapFee
  entry the four sibling sections carry (cabol :17, pascard :37, adabasic :55,
  cardalog :101), and the DirectSwap gloss says "equals the input datum
  unchanged" (:53-54, :189) without the fee caveat. Immaterial: the leg is
  gapped as inexpressible (KRD-15(5) output-datum reads), no enforcement is
  claimed anywhere, and Types.hs:34-39 does omit pdSwapFee (verified this
  session). Likewise LIMITATIONS.md:77 still carries the loose "(KRD-16)" pin
  for the Plutus `after` strictness — round 1 explicitly ruled that entry needs
  no change (no direction stated); the strictness itself is true and the
  artifact now grounds it in Interval.hs:429-431.
- O-2 residual (controller reconciliation, out of scope for this cell per the
  ask): the pascard (:31) and cardalog (:94) LIMITATIONS glosses still read the
  license fence the expired way ("StartsAfter", "strict-after … validity legs")
  while the cabol (:10) and the revised karda records now read it correctly.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → 58927cf414ecfe0a2e0e0e27db8d0f60c5451e681e49c2ebec9d81959b590c6b (matches ask); on the corpus OnChain.hs → 7879dad21ac9261398fd5c932ed511f07db67eb07037310023e5ad1aadcfcbe7 (matches ask/SOURCE.md:10/artifact :6); on the locked fixture → ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153 and on PHASE8-DESIGN-ACTIONS.html → 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4 (both match the style-guide pins). PASS.
2. `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. PASS.
3. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.karda` → stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character`, **exit 1** — matches VERIFICATION.md's karda entry byte-identically. PASS.
3b. Same command on test/family/locked_fc01/family_vesting_claim.karda → identical diagnostic, exit 1 (pre-lock baseline). PASS.
4. Read OnChain.hs IN FULL (697/698 lines) and the six sibling modules (Types.hs, ConstantProductPool/Utils.hs, OnChainUtils.hs, BatchOrder/Types.hs, PoolNFT/Utils.hs in full; Factory/OnChain.hs :95-130); every artifact line-range citation audited true (class-1 list). PASS.
5. Plutus `Interval.after` read from the corpus's own Plutus checkout (Interval.hs:429-431) + doc-comment corroborations (OnChain.hs:136/:245; Factory item 10). Grounds the F1 verification. PASS.
6. Surface scans on the artifact: `LC_ALL=C grep -c '[^ -~]'` → 0; tab count (literal-tab grep) → 0; percent-comment lines → 0; slash-comment lines → 233; blank → 5; code lines enumerated → exactly the 9-line locked skeleton (:168, :177, :233, :234, :241-244, :247); total 247 lines. PASS.
7. `grep -n "KRD-16" <artifact>` → no hits (O-1 addressed; the strictness now cites Interval.hs:429-431); `grep -n "no common conjunct" <artifact>` → no hits (F2 fully applied). PASS.
8. Arithmetic-attestation sweep: `for f in examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda; do sed -n '/^[[:space:]]*\//d;p' "$f" | grep -nE '\*|[a-zA-Z0-9_] - |divide|max|sqrt' …` over all corpus karda code lines → only CU-043:44 `sqrtInRange:{[…` and CU-162:11 `maxValueHolds:{[…` (identifier substrings), zero operation occurrences. Supports artifact :124-127. PASS.
9. `head -3` pinned repo LICENSE → "GNU GENERAL PUBLIC LICENSE / Version 3, 29 June 2007". Corroborates GPL-3.0. PASS.
10. Catalogue row: `grep -n CC-0128 catalogue/tables/contract_catalogue.csv` (corpus checkout) → line 129, MuesliSwap pool contracts, AMM / DEX, Spending + minting, repo URL, empty license column. Confirms identity + the disclosed divergences. PASS.
11. Precedent reads (read-only): CU-110 karda artifact (:75-84 wording, 9-line skeleton — identical posture, accurate shared-prefix phrasing); CU-115 unit listing (karda artifact present; LIMITATIONS note time-qualified). PASS.
12. VERIFICATION.md/SOURCE.md/LIMITATIONS.md karda slices audited (claims listed under classes 4-5). PASS.

## What I did NOT check

- No dune build / make was run (forbidden by the ask); `_build/install/default/bin/karda` pre-existed. I did not verify the binary was built at the campaign base commit — only that its behavior matches the recorded baseline on the locked fixture (check 3b).
- Whether `PoolDatumV1` resolves in the checker's installed module set — unverifiable at this commit (the pre-lock route rejects at line 1 before module resolution; no in-repo module file exists for the fixture's VestingDatumV1 either); rests on the adjudicated CU-019 module convention applied identically by accepted CU-110.
- The other four languages of this unit — out of scope; their direction glosses noted only as O-2 context for controller reconciliation.
- The muesliswap off-chain license minting code (the expiry reading is established from the on-chain doc comments, the Interval.after definition and the factory twin).
- SOURCE.md's whole-wave "5/5 provenance_ok" — controller-assembled; I verified only the karda slice.
- No static type-check of the policy — impossible on the pre-lock route; rests on the LD-K3 type contract per the CU-019 adjudication.
- The campaign ledgers were not read or touched; precedent verdicts were taken from the review dossiers and artifacts themselves, cited above.

## Verdict law application

Zero findings in all six blocking classes; both round-1 corrections applied
exactly; the revision introduced no new defect (comment-only revision; the 9
code lines are unchanged sanctioned skeleton; every new sentence I could test
verified true, including the corrected fence direction and the corrected
shared-conjunct statement). Per the verdict law and A6 (a6_confirmed true, route
rejects the sanctioned surface with reproduced diagnostics): **ACCEPT, recorded
accepted-pending-route — FINAL at round 2.**
