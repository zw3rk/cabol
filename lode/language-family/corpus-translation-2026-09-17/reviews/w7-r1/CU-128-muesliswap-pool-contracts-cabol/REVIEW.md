# REVIEW — CU-128-muesliswap-pool-contracts × cabol (W7 round 1)

- **Verdict: ACCEPT** (accepted-pending-route per rubric §5/A6: a6_confirmed = true and the pre-lock route rejects)
- **Reviewer identity:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W7 review round 1 (campaign plan T-21).
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.cabol (sha256 9373fe810fdd55c6b06da9d9167b6d6fdfd34b8af1b8ec602653098924c845e2 — re-verified this session)
- **Corpus source:** MuesliSwapTeam/muesliswap-cardano-pool-contracts @ 19f5418d385f698b5caa758b5dc9804d52e89aed, dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs (CC-0128, GPL-3.0), read IN FULL (698 lines; sha256 7879dad21ac9261398fd5c932ed511f07db67eb07037310023e5ad1aadcfcbe7 — re-verified this session), plus the helper modules the artifact cites (Types.hs, Utils/OnChainUtils.hs, ConstantProductPool/Utils.hs, ConstantProductPoolNFT/Utils.hs, ConstantProductFactory/OnChain.hs excerpt, BatchOrder/Types.hs, Types/Coin.hs, LICENSE header).

## Verdict header

ACCEPT — zero blocking findings across the six rubric classes; two non-blocking
observations recorded below (O1 companion-recording action item, O2 unit-level
reconciliation item). The artifact may be recorded accepted-pending-route.

## A6 determination

**a6_confirmed = true.**

(a) Every locked-surface form the artifact uses is authority-sanctioned —
per-form evidence in "Surface legality" below (locked fixture LOCK, FC05
canonical, formal grammar, LD-C4 builtin registry, and accepted campaign
precedents CU-110 / CU-213 / CU-005).

(b) The parse failure is reproduced by this review and logged in the unit's
VERIFICATION.md (check C2 below). First rejected form:
`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` at line 296 col 36 — the identical
form and failure signature as the locked fixture at
test/family/locked_fc01/family_vesting_claim.cabol:10:36 (style guide §A6
caveat: LOCK rejects `Error: Unknown keyword '0'` at 10:36 on the same
construct).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing literal, branch, operator and state transition of the
source traced or recorded. Verified against the full source read:

- **Redeemer dispatch/tags** — PoolRedeemer is `makeIsDataIndexed
  [('ApplyPool, 0), ('DirectSwap, 1)]` (Types.hs, verified); artifact dispatches
  `WHEN CONSTR 0 (AP-BATCHER-ADDR, AP-LICENSE-IDX)` / `WHEN CONSTR 1
  (DS-LICENSE-IDX)` with `WHEN OTHER → REJECT` (artifact:352-365), matching the
  source's case + `error ()` else-arm (OnChain.hs:112-119). Undecodable redeemer
  (source `unsafeFromBuiltinData` error, :122) maps to WHEN OTHER reject.
- **checkSwap arithmetic (OnChain.hs:207-227)** — exact: positivity of all four
  reserves (artifact:539-544 = source :209); inA/inB = max(0, new−old) inlined
  twice via IF/ELSE (artifact:554-563 = source :219-220, the no-parameterized-
  subroutine CBL-25 constraint honestly cited); LHS (newA·feeDen − inA·feeNum)·
  (newB·feeDen − inB·feeNum) (artifact:564-570 = source :210); RHS
  feeDen²·oldA·oldB with WS-FEE-DEN = 10000 (:224) and WS-FEE-DEN-SQ = 100000000
  (= 10000², arithmetically correct) (artifact:571 = source :211); direction
  preserved — source demands `>=`, artifact rejects `IS LESS THAN`
  (artifact:572-573), equality accepted in both. feeNum = the datum swapFee
  (artifact:565,568 MOVE SWAP-FEE OF POOL-DATUM) = source :223.
- **Custody legs 2-6 (OnChain.hs:230-234)** — NFT unity both sides (artifact:
  428-439), factory ==1 both sides (artifact:440-451 = :231-232), LP conserved
  (artifact:458-466 = :233; no-LP pools pass 0==0 exactly as the source's
  assertPoolValue count-4/5 arms permit — verified in OnChainUtils.hs:29-43),
  LP name = NFT name (one WS-NFT-NAME serving both = source :195
  `lpCoin = (ppLiquiditySymbol, tokenNameOf nftCoinInInput)`, verified).
- **Continuity leg 8 (OnChain.hs:236)** — rendered field-by-field (data-equals
  on the coin pairs, integer equality on totalLiquidity) with swapFee
  deliberately NOT read, faithfully preserving the hand-written Eq instance
  that excludes pdSwapFee (Types.hs, verified directly: `x == y = pdCoinA …
  && pdCoinB … && pdTotalLiquidity …`). A source-faithful re-fee right, not an
  omission — correctly recorded in banner and LIMITATIONS.
- **Leg 6 mint==mempty (:234)** — partial restate (mint==0 on LP/NFT/factory
  via value-of-mint-asset) with the fail-open residue recorded in both banner
  (lines 128-130) and LIMITATIONS. Honest direction statement.
- **Dropped legs all recorded with direction** — license-deadline (DirectSwap
  :237, ApplyPool :384; licenseDeadline verified in OnChainUtils.hs:88-97 —
  single-token-name lookup + base-256 bsToInteger :79-86; strict `after`
  verified at OnChain.hs:237/384 with the CBL-27 strict-after mapping pinned
  for any future spelling) fail-open; hasNoInputFromBatcher (:238; Utils.hs:
  76-86, odScriptVersion == scriptVersion == "MuesliSwap_AMM" — both verified
  in BatchOrder/Types.hs) fail-open; assertPoolValue leg 1 (OnChainUtils.hs:
  29-43 — distinct non-zero entry census 4/5/6, verified) fail-open; NFT
  discovery corner (poolNFTOf, NFT/Utils.hs:14-20 — errors on missing/non-unity,
  verified) fail-open; own input/output keying by script-credential census==1
  instead of purpose-TxOutRef + NFT filter (findOwnInputV2 Utils.hs:94-102,
  ownOutput :180-186, both verified) — stronger, recorded; inline-only datum
  reads vs mustFindScriptDatum's hash-witness resolution (OnChainUtils.hs:56-63,
  verified) — fail-closed, recorded; decode-arity corner; S9(18) COMP-5 width
  vs unbounded Integer; ADA-side-pool corner (V2 adaCoin ('', 'lovelace') vs
  V3 ('','') — adaCoin verified in Types/Coin.hs; the probes' empty-literal
  lovelace special-case verified at transform.ml:2662-2666).
- **ApplyPool arm (OnChain.hs:254-390)** — fails closed at dispatch (CBL-28(b))
  with the full leg inventory (batcher signature :383, batcher license :384,
  factory/NFT custodies :385-386, mint-delta :388, untamperedDatum :378-380 —
  all line-verified) recorded in the banner, not silenced. The posture call is
  sound: without the applyOrders walk (:359-376, applyStep :392-427), leg 7's
  mint==totalLiquidity-delta tie binds only to the batcher-controlled
  continuation datum, so accepting would authorize unverified LP issuance. The
  lane itself flagged this as a judgment call a reviewer could weigh otherwise
  (LIMITATIONS "Lane uncertainties") — the full inventory is recorded either
  way. Net consequence (LP mint/burn impossible under this artifact alone;
  DirectSwap stays live) correctly derived and recorded.
- **PoolParams (Types.hs:53-62; OnChain.hs:97-103)** — NFT/LP/factory policies
  as disclosed VALUE SPACES placeholders (CBL-30(3), the CU-084/CU-110
  spelling); factory token name carried as the true source literal
  "MuesliSwap_AMM" (Factory/OnChain.hs mkFactoryTokenName decodeHex
  "4d7565736c69537761705f414d4d" — verified; 14 chars = PIC X(14) exactly);
  license policies not instantiated, correctly derived from the dropped
  deadline legs and recorded.
- **Purpose** — spending, never swapped: mkPoolScript is a V2.Validator
  (OnChain.hs:89-103, read directly). Dual-purpose/multi-validator subject
  selection is not at issue for this source.

## Class 2 — Surface legality (blocking): PASS

Per-form sanction evidence (route rejection is NOT the legality test; judged
by sanction per the ask):

- `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` /
  16 `03 FILLER USAGE DATA. *> …` slots in TxInfo field order / `02 REDEEMER
  USAGE DATA.` / `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF
  USAGE DATA TAG 0.` + `04 TX-ID PIC X(32) USAGE BYTE-STRING.` + `04 TX-INDEX
  USAGE INTEGER.` / `03 POOL-DATUM USAGE DATA TAG 0 OPTIONAL.` with typed
  children — all LOCK:10-43 forms verbatim (CBL-09); the artifact's TxInfo
  FILLER comment tails name the same 16 V3 fields in the same order as
  LOCK:12-29.
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + named paragraphs (CBL-06,
  LOCK:45-46); every path ACCEPT-or-REJECT BECAUSE with distinct reason
  literals (CBL-07; seven distinct messages); `ACCEPT.` last after
  END-EVALUATE (FC05:88-89 shape).
- `EVALUATE MATCHING REDEEMER … WHEN CONSTR n (binds) … WHEN OTHER …
  END-EVALUATE` (CBL-15; FC05:68-88; MATCHING on the REDEEMER sub-record is
  exercised across accepted precedents — CU-005, CU-045, CU-213, CU-146 et al.
  by grep). Per-arm bind targets declared in WORKING-STORAGE (`01 WS-BIND-
  APPLY-POOL.` / `WS-BIND-DIRECT-SWAP.`) — the FC05 `WS-BIND-TL` idiom
  (FC05:56-66).
- All nine CALL spellings exist in the LD-C4 exact-value builtin registry at
  src/cps/transform.ml:3608-3644: `count-tx-inputs-at-script` (:3616),
  `count-tx-outputs-at-script` (:3618), `sum-input-value-at-script` (:3617),
  `sum-output-value-at-script` (:3625), `read-output-datum-field-int` (:3626),
  `read-output-datum-field-data` (:3628), `value-of-mint-asset` (:3610),
  `data-constr-field-bytes` (:3642), `data-equals` (:3643). Operand orders
  match the implementation (`sum-*-at-script [hash; policy; name]`,
  transform.ml:1503-1545; `data-constr-field-bytes USING <qualified field>
  <literal index> RETURNING <X(28)/X(32) var>` — the CU-110:301-313 accepted
  shapes).
- `COMPUTE … = a * b` / `-` (GRAMMAR §143 `<compute-statement>`; accepted
  precedent CU-110:488-522); combined `IF … OR …` conditions (GRAMMAR §168);
  word relationals only in code (`IS NOT EQUAL TO`, `IS LESS THAN`, `IS
  GREATER THAN`, `IS NOT GREATER THAN` — CBL-13; `IS OMITTED` guard =
  LOCK:47).
- PIC conventions (CBL-22): X(28) hashes/policies, X(32) token names,
  S9(18) USAGE COMP-5 amounts, X(14) exact-literal factory name; `PIC X(28)
  VALUE SPACES` placeholders (CBL-30(3), CU-084/CU-110 precedent, disclosed in
  banner).
- No SCRIPT-PURPOSE paragraph — correct on the locked tagged LINKAGE (CBL-04/
  LD-C3; purpose stated in the banner `* purpose: spending` exactly as the
  rule directs). No invented syntax, no pseudo-imports, no embedded UPLC, no
  host-language spellings in code (mechanical scans clean; `==` appears only
  inside comment prose quoting the Haskell source, as in accepted CU-110).
- Fixed columns (CBL-02): mechanical scan — `*` at col 7 on all 312 comment
  lines, no code line starting before col 8, no tabs, `*>` tails always
  space-prefixed.

## Class 3 — Idiomaticity (quality): PASS, one observation (O1)

Reads like the canonical set and the accepted pool-validator precedent: the
WS-FEE/WS-CLASSES/WS-CENSUS/WS-CUSTODY declaration layout, census-then-probe
structure, numbered banner legs and `*` step comments mirror CU-110 (accepted
W4 r1) and FC03/FC04/FC05 conventions. Banner documents datum/redeemer shapes
with tags and field lists per CBL-03/FC05 long-form. Naming is verb-noun
paragraphs + WS- scratch (CBL-20/CBL-21). CONTRACT-ID derived from the unit id
per CBL-20.

**O1 (non-blocking, class-3 recording idiom; controller action item).** The
cabol section of LIMITATIONS.md lacks the explicit net-acceptance-relation
sentence that CBL-28 requires per language section ("Every LIMITATIONS
language section must state the net acceptance relation … weaker / stronger /
neither") and that accepted precedent carries (CU-110 LIMITATIONS.md:20 "Net
acceptance relation (CBL-28, stated in banner): … neither uniformly weaker
nor stronger") — as do all four sibling sections of this very unit (pascard:
"strictly stronger — accepts nothing"; adabasic: "net relation: strictly
stronger"; karda: "net acceptance relation strictly stronger"; cardalog: "net
acceptance strictly stronger"). The substance is present — the artifact banner
itself carries the full CBL-28 net-relation paragraph (artifact lines
166-180, "Neither uniformly weaker nor stronger than the source") and every
per-leg direction is explicit in the section — so this is a recording-formality
gap in a controller-assembled companion (LIMITATIONS.md's own header says the
controller assembles it from lane self-reports), not an artifact defect and
not a honesty violation. Calibration follows the accepted W4-r1 CU-110 review,
which recorded companion-wording nits as non-blocking observations. Suggested
sentence for the controller's next assembly pass: "Net acceptance relation
(CBL-28, stated in the artifact banner): with WS-POOL-HASH and the placeholder
parameters resolved, exact on the rendered DirectSwap legs; weaker on the
dropped license-deadline, hasNoInputFromBatcher, entry-census and global-mint
legs and the NFT-discovery corner; stronger on the census==1 pinnings,
inline-only datum reads and the total (reject) ApplyPool posture; while any
placeholder is unresolved every invocation rejects — neither uniformly weaker
nor stronger than the source."

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited
against reality; none overstated, none fabricated:

- Hashes: artifact 9373fe81… and source 7879dad2… re-verified by shasum this
  session (match the ask's pins and SOURCE.md).
- Line citations spot-verified against the source read: ApplyPool 254-390,
  applyOrders 359-376, applyStep 392-427, untamperedDatum 378-380, batcher
  signature 383, batcher license 384, mint-delta 388, checkSwap 207-227, legs
  229-238, lpCoin 195, ownOutput 180-186, ownInput 171-174, datum decode
  121-123, dispatch 112-119 — all accurate.
- Helper citations verified in the helper modules: assertPoolValue
  (OnChainUtils.hs:29-43, census 4/5/6 semantics as described),
  mustFindScriptDatum (:56-63, inline + hash-witness as described),
  licenseDeadline (:88-97) + bsToInteger (:79-86, base-256 as described),
  hasNoInputFromBatcher (Utils.hs:76-86), findOwnInputV2 (Utils.hs:94-102),
  poolNFTOf (NFT/Utils.hs:14-20, unity-scan semantics as described),
  calSqrt/calculateSwapAmount (Utils.hs:33-46/106-115), PoolDatum Eq
  swapFee exclusion (Types.hs), factory token-name hex and license-policy
  constants (Factory/OnChain.hs, verified incl. the b686e45c…/f94fd008…
  ids cited by the adabasic sibling).
- Substrate citations verified: transform.ml:2662-2666 (empty-literal lovelace
  special-case — the ADA-corner basis is real), transform.ml:2683-2716
  (value-of-input-asset requires an integer LITERAL index — the
  no-runtime-index claim is real), the read-input-datum-field-* first-at-hash
  walk (transform_v3_helpers.ml bounded scan, transform.ml:2826-2844).
- Disclosure quality: the lane flagged its own uncertainties unprompted — the
  second-hand CU-213 citation (verified accurate this session: CU-213 uses the
  census idiom and is accepted W3 r2 FINAL per coverage.jsonl), the un-run
  parse gate (forbidden by the ask; controller owns it — and the controller's
  gate then ran and matches my reproduction), and the CBL-28(b) judgment call
  with its alternative reading. This is the opposite of self-acceptance.
- VERIFICATION.md's diagnostic is byte-identical to my own reproduction
  (check C2) — not fabricated.

## Class 5 — License / provenance (blocking): PASS

- Artifact header carries all twelve keys in the accepted CU-110 shape:
  unit-id, corpus-row CC-0128, source-repo, source-commit 19f5418…, source-path,
  source-sha256, license GPL-3.0, purpose spending, base-commit 2c2700dcc…,
  date 2026-09-30, lane w7-cu-0128-cabol, reviewer queued (artifact:1-12).
  `reviewer: queued` is correct for a first-round artifact (rubric class 5;
  the queued-plus-reviewer-id form is only for artifacts already through an
  earlier round).
- SOURCE.md carries row id, repo, pin, path, sha256, license, base commit,
  date, per-language artifact paths and purposes; provenance re-verified by
  me independently (hashes above).
- Lane id matches the campaign's coverage record (coverage.jsonl CU-128 cabol
  row: lane "w7-cu-0128-cabol" — read-only check, not credited as proof).
- GPL-3.0: judged as DISCLOSURE per the ask (W7 user-ruling promotion settled
  by the user 2026-09-30). The header records the ruled license verbatim, and
  the LIMITATIONS uncertainties disclose the promotion. Independent
  corroboration this session: the pinned checkout's LICENSE opens "GNU GENERAL
  PUBLIC LICENSE Version 3, 29 June 2007" — consistent.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the command form (`dune exec cabol -- parse`,
executed via the _build snapshot binary), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line — all matching
my own reproduction (C2). The rejected form is LOCK-sanctioned (A6(a)) and
the failure is reproduced and logged (A6(b)). The mechanical-state law
preamble is stated in the file itself. The rejection is evidence, not a
defect, per the ask.

## Non-blocking observations

- **O1** — see Class 3: add the CBL-28 net-relation pointer sentence to the
  cabol section of LIMITATIONS.md (controller assembly action item; suggested
  wording provided above).
- **O2 (reconciliation item per the ask, not a per-cell defect).** Unit-level
  posture divergence: this cabol cell renders DirectSwap live with ApplyPool
  fail-closed (mixed posture, "neither uniformly weaker nor stronger"), while
  the unit's four sibling languages are whole-policy reject-all ("strictly
  stronger"). Each cell individually discloses its posture; the divergence is
  a unit-level reconciliation question for the controller (the ask directs it
  be judged as such). Noted for the record; no change requested to this cell —
  rendering the expressible DirectSwap subset faithfully is the CBL-28(a)
  default rung and is what the accepted CU-110/CU-213 precedents did on the
  same row family.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

- C1 `shasum -a 256` on the artifact and the pinned OnChain.hs — both match
  the ask's expected values (9373fe81…, 7879dad2…).
- C2 `_build/install/default/bin/cabol parse <artifact>` → exit 1; first
  diagnostic line `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/
  zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-
  pool-contracts/CU-128-muesliswap-pool-contracts.cabol:296:36` (`Error:
  Unknown keyword '0'` at the `USAGE DATA TAG 0` column) — identical to
  VERIFICATION.md's record.
- C3 Read the corpus source OnChain.hs in full (698 lines); read Types.hs,
  Utils/OnChainUtils.hs, ConstantProductPool/Utils.hs,
  ConstantProductPoolNFT/Utils.hs, ConstantProductFactory/OnChain.hs (params
  region), BatchOrder/Types.hs, Types/Coin.hs, LICENSE header; verified every
  helper/literal/line citation listed under Class 4.
- C4 Read the rubric, the cabol style guide (CBL-01..CBL-30), LOCK in full,
  FC05 ref.cabol in full; grammar-doc greps for COMPUTE (§143) and OR
  conditions (§168); LD-C4 ledger entry read.
- C5 Verified all nine CALL spellings in src/cps/transform.ml:3608-3644 and
  the probe semantics the banner leans on (lovelace special-case :2662-2666;
  value-of-input-asset literal-index requirement :2683-2716;
  read-input-datum-field first-at-hash walk, transform.ml:2826ff /
  transform_v3_helpers.ml:2335ff; sum-*-at-script operand order :1503-1545).
- C6 Mechanical artifact scans: tabs (none), col-7 comment discipline (312/312
  clean), Area A/B starts (clean), inline `*>` tails (clean), foreign tokens
  in code (none — `==`/`--` only inside comment prose), PIC inventory (all
  CBL-22-conformant).
- C7 Precedent checks: CU-110 header/declarations/CALL shapes/LIMITATIONS
  net-relation sentence + coverage state (accepted-pending-route, ACCEPT W4
  r1); CU-213 coverage state (accepted-pending-route, ACCEPT W3 r2 FINAL);
  CU-116 LIMITATIONS net-relation sentences; grep for `EVALUATE MATCHING
  REDEEMER` across accepted corpus artifacts; coverage.jsonl (read-only) CU-128
  rows for lane/parse-state consistency.

## What I did NOT check

- Did not run dune or make (forbidden by the ask); the parse gate used the
  prebuilt `_build/install/default/bin/cabol` binary exactly as the ask
  instructed. No compile/codegen/UPLC execution gate exists for this review
  round and none was run.
- Did not read or reconstruct the translator's self-report (bias control,
  plan §9); LIMITATIONS.md's controller-assembled claims were audited only
  against the artifact, the corpus tree and the substrate source.
- Did not audit the four sibling language cells of this unit (separate
  reviews); the posture divergence is recorded as a reconciliation item only.
- Did not re-verify the user's 2026-09-30 license ruling itself — the ask
  directs the disclosure be judged, not the underlying license question.
- Did not verify Types.hs citation line-spans to the exact line number
  (24-32/41-51/53-59); the cited shapes, tags and instances themselves were
  verified directly from the file.
- Did not weigh deployed on-chain behavior (execution semantics of the
  probes under real transactions) — out of scope for a surface review at this
  gate; no runtime harness exists for it in this campaign.

## Result

ACCEPT — recorded for the controller as accepted-pending-route (a6_confirmed
= true, route rejects on a LOCK-sanctioned form, failure reproduced and
logged). One controller action item (O1) and one reconciliation item (O2)
recorded; neither blocks acceptance.
