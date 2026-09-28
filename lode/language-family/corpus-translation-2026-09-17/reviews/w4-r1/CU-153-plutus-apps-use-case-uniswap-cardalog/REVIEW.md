# REVIEW — CU-153-plutus-apps-use-case-uniswap x cardalog (W4 round 1)

**VERDICT: ACCEPT** (accepted-pending-route — a6_confirmed = true and the base-commit
`check` route rejects the locked-surface forms; per the rubric §5 and the verdict law
this is a recordable acceptance, not a defect).

**a6_confirmed = true** — (a) every locked-surface form used is authority-sanctioned
(verified form by form below); (b) the parse failure was reproduced by this reviewer and
is logged in the unit's VERIFICATION.md (and re-logged here).

- Reviewed artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.clog` (431 lines)
- Source of record: `plutus-use-cases/src/Plutus/Contracts/Uniswap/OnChain.hs` @ IntersectMBO/plutus-apps dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a — read in full this session (319 lines)
- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); date 2026-09-28;
  campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W4 review round 1
  (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).

## Findings

**None blocking in any of the six classes.** Non-blocking observations follow.

- O-1 (observation, not a finding): the artifact header cites CU-150 as a
  carrier-framing precedent; CU-150's dossier is not yet present in `reviews/w4-r1/`
  (only this wave's CU-010/055/056/085/087/088/103/110/130/132/141/142/145/146 were at
  review time). The framing is nonetheless independently grounded: the same-wave
  CU-142 cardalog artifact was ACCEPTed with a6_confirmed=true using the identical
  clauseless-carrier + LD-D3-directive + tag-dispatch construction (verified this
  session, see Checks C-14/C-15), and the construction is sanctioned on its own
  merits by LD-D1/LD-D3 and CLG-08/CLG-17. No correction required.

## Six scored classes — evidence

### 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator and state transition of
OnChain.hs is either traced into the artifact or recorded as a gap. I read the
source in full and walked it against the artifact:

- Dispatch matrix (source `mkUniswapValidator` rows OnChain.hs:297-302, catch-all
  :303) maps one-to-one onto six clause heads + no-clause catch-all:
  Factory+Create → `create_validated` (clog:345-353, source row 297 → validateCreate
  104-121); Pool+Swap → `swap_validated` (clog:360-370, row 298 → validateSwap 45-84);
  Factory+Close → `factory_close_validated` (clog:376-384, row 299 →
  validateCloseFactory 140-172); Pool+Close → `factory_input_present` (clog:389-399,
  row 300 → validateClosePool 176-185); Pool+Remove → `removal_validated`
  (clog:405-415, row 301 → validateRemove 189-231); Pool+Add → `addition_validated`
  (clog:420-430, row 302 → validateAdd 235-280). Unmatched datum×action pairs and
  unknown tags match no clause and reject — the source's catch-all False (:303).
  Sharing `selected_close/1` across two clauses mirrors the source's own two Close
  rows (299-300), recorded in LIMITATIONS.md:90.
- Redeemer wire tags: `create_tag(0). close_tag(1). swap_tag(2). remove_tag(3).
  add_tag(4).` (clog:312-316) match `makeIsDataIndexed ''UniswapAction` exactly
  (Types.hs:126-133, verified by read: Create 0, Close 1, Swap 2, Remove 3, Add 4).
- Datum shape: `uniswap_factory/1` = Constr 0 with the [LiquidityPool] field;
  `uniswap_pool(liquidity_pool(CoinA,CoinB), Liquidity)` = Constr 1 whose first
  field is the LiquidityPool record Constr 0 over the two Coins — matches
  `UniswapDatum`/`LiquidityPool` (Types.hs:112-118, 136-142, verified by read and
  grep: `data LiquidityPool` at 112, `data UniswapDatum` at 136). List and coin
  fields are named ignores, never bound (clog:350, 365-367).
- Every guarded check of every leg is recorded as gapped with source line cites,
  in the header (clog:79-143) and LIMITATIONS.md:73-88: value/unity reads, mint-field
  reads and equalities, input/output scans, output-datum decodes (findPoolDatum
  OnChain.hs:283-288), the two `checkScriptContext mustPayToTheScriptWithDatumInTx`
  emissions (:106-110, :117-121, :144-150), datum-list membership/filter incl. the
  orientation-insensitive LiquidityPool Eq (Types.hs:120-124), and all Pool.hs
  arithmetic — which I verified against the pinned Pool.hs itself:
  checkSwap's four positivity guards plus the fee inequality with feeNum=3,
  feeDen=1000 and `inX = max 0 (newX - oldX)` (Pool.hs:64-90); calculateInitialLiquidity
  ceil(sqrt(x*y)) with >0 guards (19-28); calculateAdditionalLiquidity
  rsqrt(liquidity²·newProd/oldProd) − liquidity (30-48); calculateRemoval
  `x - divide (x*diff) liquidity` (50-62); lpTicker's ordered double sha2_256
  derivation (92-108). No literal fabricated anywhere (the only facts are the wire
  tag facts) — CLG-10 respected.
- Dual-purpose handling: purpose `minting+spending` is not swapped. The spending
  half (mkUniswapValidator) is the exported entry; the minting half
  (validateLiquidityMinting, OnChain.hs:306-318 — accepts iff exactly 1-or-2 inputs
  hold unity of usCoin or of the own pool-state coin) is disclosed in the header
  (clog:54-68) with its 1-or-2-input gate semantics spelled out, and in
  LIMITATIONS.md:73 as a no-attested-purpose-head capability gap. On the minting
  purpose the exported entry never runs (a Minting context fails the
  `spending_script` head as ordinary clause failure) — honestly recorded
  (clog:176-180, LIMITATIONS.md:88). Judged per the rubric: the recording is
  accurate and complete.
- Off-chain scope (OffChain.hs PAB endpoints/tx builders) recorded as not
  translated (clog:221-228) — correct scope, this row pins OnChain.hs.
- Net acceptance relation stated per CLG-17: "strictly stronger" on the spending
  purpose (clog:168-171, LIMITATIONS.md:88) — correct: all six clauses call
  no-clause carriers, so the artifact accepts nothing the source rejects and
  rejects some contexts the source accepts.

### 2. Surface legality (blocking) — PASS

Every code form is sanctioned; nothing invented; no cross-language leakage.

- `:- module(cu153_plutus_apps_use_case_uniswap, [uniswap_validator/1]).` — locked
  fixture `test/family/locked_fc01/family_vesting_claim.clog:1`; module name = the
  unit's lowercase snake identifier (CLG-02), same pattern as accepted CU-142
  (`cu142_plutus_apps_use_case_game_state_machine`).
- Directive order `module/2 → use_module(cardano_plutus_v3) → use_module(uniswap_datum_v1)
  → plutus(v3) → export_validator/1` — fixture:1-7 order (blank line included, clog:247).
  Datum module after cardano_plutus_v3, exactly as the fixture orders its imports.
- No `traversal_bound/2` — justified: the artifact uses no enumeration relation
  (no tx_signer/2 or similar); an unused bound is a located error (LD-D2/CLG-13),
  reasoned at clog:198-204. Consistent with accepted CU-142 (also no bound).
- `:- predicate/1`, `:- argument/4`, `:- determinism/2` directives — LD-D3
  authority-sanctioned supplemental forms; I extracted the LD-D3 text from
  PHASE8-DESIGN-ACTIONS.html this session: "Use Prolog-shaped directives. Do not
  import Mercury declaration syntax. in and out describe argument instantiation.
  det, semidet, multi, and nondet describe result count" with the exact
  `:- predicate(tx_signer_candidate/2). :- argument(...)` example. The artifact
  uses only `integer`/`tx_info` argument types and `semidet` determinism — the
  same tokens as accepted CU-142. Mercury syntax correctly absent (contrast the
  pre-lock FC05/FC06 `pred ... is nondet.` spelling, which the artifact avoids).
- Tag facts + `selected_*/1` over `tx_redeemer_constr/1` — the FC05/FC06 canonical
  idiom (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`,
  FC06 dispatch — both read this session), pre-lock attested and pending-route,
  noted in LIMITATIONS.md:84 per CLG-15.
- Nested clause heads `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
  just(<datum-constructor>)))` — locked fixture:10-17 shape (CLG-03/CLG-04).
- Datum module `uniswap_datum_v1` — CLG-15 final row: per-contract datum modules
  are named locked-surface imports pending resolvable schema products → A6
  applies; recorded (clog:215-219, LIMITATIONS.md:86).
- Grep for `;`, `->`, `\+`, `not(`, `!`, `count(`, `sum(`, `findall`, `once(`,
  `assert`, `retract` over the artifact: every hit is a `%` comment line; zero
  code-line hits. The header's claim "no aggregate, negation, cut, if-then-else or
  disjunction appears anywhere" (clog:237-238) is true of the code.
- Percent comments only (CLG-01) — verified by read; no `/* */`, `#`, or foreign
  markers.

### 3. Idiomaticity (quality) — PASS

Reads like the canonical family idiom composed onto the locked skeleton:
one explanatory `%` comment per clause group (clog:251-257, 289-292, 318, 339-344,
355-359, 372-375, 386-388, 401-404, 417-419) in the FC05 style; snake_case
policy-descriptive predicates (`create_validated/1`, `factory_input_present/1`)
and uppercase meaningful variables (CLG-14); named ignores `_Pools`, `_CoinA`,
`_CoinB`, `_Liquidity`, `_Redeemer`, `_TxOutRef`, each fresh within its clause
(CLG-05); tag-fact ladder + selector clauses verbatim in the FC05/FC06 shape;
clause-per-case dispatch (CLG-08/CLG-09). Purpose token `minting+spending` matches
the accepted cardalog convention (CU-113 `.clog:8`, CU-142 `.clog:8` — both
verified this session). No deviation from accepted precedent found; nothing to
rewrite.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header that I
could run came back true (see Checks). Specifics:

- Sibling-file hashes: header clog:32-33 (Types.hs) and clog:146-147 (Pool.hs)
  match my `shasum -a 256` output exactly.
- Line citations spot-checked against the corpus and all correct: Types.hs 68/76/
  93/104/112/120/126/136 (grep-verified); Pool.hs 19-28/30-48/50-62/64-90/92-108;
  OffChain.hs 105-107 (uniswapInstance/mkTypedValidator @Uniswapping), 126-128
  (liquidityPolicy/mkMintingPolicyScript), 132-133 (covIdx); OnChain.hs 45-84/
  104-121/140-172/176-185/189-231/235-280/283-288/290-303/305-318 — all consistent
  with my full read.
- The header's no-signer/no-interval grep claim (clog:198-201): I reproduced it —
  `grep -n -i -E 'signat|validity|interval|mustValidate' OnChain.hs` exits 1 (no
  matches). The `traversal_bound` omission is therefore correct, not an omission
  of policy.
- The fee constants, the 1-or-2-input minting gate, the custom-Eq orientation
  insensitivity and the catch-all-as-clause-failure account all match the source.
- No overstated fidelity: the artifact claims strictly-less expressible behavior
  (fail-closed) and says so; no fake verification data — VERIFICATION.md's
  cardalog diagnostic is byte-identical to my own run.

### 5. License/provenance (blocking) — PASS

Header block (clog:1-12) carries unit id, corpus row CC-0153, repo
IntersectMBO/plutus-apps, pin dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a, path
plutus-use-cases/src/Plutus/Contracts/Uniswap/OnChain.hs, source sha256
4a4094f84f27b44395e676acb385c078f92c37312d79d3721229e04be26df6b2 (verified by
me), license Apache-2.0 (matches corpus row; no GPL/AGPL issue), base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date 2026-09-28, lane
`w4-cu-0153-cardalog` (CLG-19.2 unit-based lane id, same shape as accepted
CU-137's `w3-cu-0137-cardalog`). Reviewer field reads `queued` — correct for a
round-1 artifact that has not been through an earlier review round (rubric class 5
note). SOURCE.md repeats the full block per language with the cardalog artifact
path and purpose; its "provenance verified by lane" is consistent with the hashes
I recomputed.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md cardalog section records command form (`cardalog check` via
_build snapshot), exit 1, mechanical state `parse-rejected-route-prelock`, and the
first diagnostic `cardalog check: CLOG-LC2-E-PARSE: <path>:244:47-244:47: invalid
character '['`. I reproduced the run myself (Checks C-2): identical exit and
byte-identical diagnostic. The rejection is at the module export-list `[`
(clog:244) — the same locked directive form the fixture itself is rejected on
(HARNESS.md baseline 2026-09-22, style-guide read-first item 1) — so it is
evidence of the locked surface, not a defect (A5/A6).

## A6 determination

a6_confirmed = **true**:
(a) every locked-surface form the artifact uses is authority-sanctioned — fixture
(module/2 export list, use_module/1 ×2, plutus(v3), export_validator/1, nested
spending_script/just head), Phase 8 LD-D3 (predicate/argument/determinism
directives), style guide CLG-08/CLG-15 (tag facts, tx_redeemer_constr/1 selectors
— pending-route, LIMITATIONS-noted; datum module import — pending-route,
LIMITATIONS-noted); no invented syntax anywhere in the code;
(b) the parse failure is reproduced (C-2) and logged in VERIFICATION.md.
Verdict recorded as ACCEPT with the route still rejecting ⇒ accepted-pending-route
per the verdict law.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

- C-1 `shasum -a 256` over the artifact and the corpus OnChain.hs — both match the
  pinned values (2215f05c… / 4a4094f8…).
- C-2 `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.clog`
  → exit 1, `cardalog check: CLOG-LC2-E-PARSE: …CU-153-plutus-apps-use-case-uniswap.clog:244:47-244:47: invalid character '['`.
- C-3 Full read of corpus OnChain.hs (319 lines) and of the artifact (431 lines).
- C-4 `shasum -a 256` over pinned siblings Types.hs (82b798da…) and Pool.hs
  (5a124a1f…) — match header clog:33/147.
- C-5 Read OffChain.hs:100-135 — uniswapInstance/liquidityPolicy/covIdx line cites verified.
- C-6 `grep -n -i -E 'signat|validity|interval|mustValidate' OnChain.hs` → exit 1
  (reproduces the header's no-signer/no-interval claim).
- C-7 Read Types.hs:60-145 + grep line numbers (68/76/93/104/112/120/126/136) —
  datum/action/newtype/isUnity/Eq claims verified.
- C-8 Read Pool.hs:15-110 — helper line ranges, fee constants (feeNum=3,
  feeDen=1000), inequality shape, lpTicker derivation verified.
- C-9 Read FC05 dispatch.clog and FC06 dispatch.clog — tag/selector idiom and
  `tx_redeemer_constr/1` attestation confirmed; Mercury decl spelling correctly avoided.
- C-10 Extracted LD-D1..LD-D4 text from PHASE8-DESIGN-ACTIONS.html — directive
  forms and "Prolog-shaped directives" mandate confirmed.
- C-11 Forbidden-forms grep over the artifact (`;`, `->`, `\+`, `not(`, `!`,
  `count(`, `sum(`, `findall`, `forall`, `once(`, `assert`, `retract`) — comment
  lines only; zero code hits.
- C-12 Purpose-token convention: grep `% purpose` over CU-113/CU-142/CU-150 `.clog`
  — `minting+spending` matches the accepted CU-113/CU-142 cardalog convention.
- C-13 Read the locked fixture `test/family/locked_fc01/family_vesting_claim.clog`
  in full — skeleton/order/head-shape comparison.
- C-14 Read accepted same-wave precedent CU-142 cardalog artifact body + its w4-r1
  REVIEW.md verdict (ACCEPT, a6_confirmed=true) — identical carrier/LD-D3/tag
  conventions.
- C-15 Read W3 precedent CU-104 cardalog (reject-all posture) and CU-137 header —
  confirmed the campaign's posture ladder and header conventions; CU-153's richer
  carrier posture is a justified, recorded extension (dispatch matrix is the
  expressible subset), not an unexplained deviation.
- C-16 Read the rubric REVIEW-RUBRIC.md, style guide sections/cardalog.md, unit
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md in full.

## What I did NOT check

- No build, `dune`, or `make` was run (per instructions); the cardalog route's
  behavior beyond the single `check` invocation (C-2) was not exercised, and no
  plan/compile product exists to run at this commit.
- The resolvability/contents of `uniswap_datum_v1` and `cardano_plutus_v3` as
  product schema libraries cannot be checked at the base commit (they are pending
  products by design — CLG-15 final row); I judged the datum-module shape only
  against the pinned Types.hs.
- Sibling-language artifacts in the same unit (.cabol/.pascard/.abas/.karda) were
  not reviewed here (separate reviews); SOURCE.md's claims about them were not
  audited beyond noting their presence.
- The OffChain.hs/Types.hs/Pool.hs reads cover the cited spans plus surrounding
  context; I did not read those siblings end-to-end (only OnChain.hs was read in
  full, as required).
- The translator's self-report was neither requested nor reconstructed; SOURCE.md
  and LIMITATIONS.md were treated as claims to audit, and none of their assertions
  was credited as proof without an independent check above.

## Bias control

Verdict formed from the artifact, the corpus source, the style authorities, the
locked fixture and the rubric only. The controller-assembled SOURCE.md /
LIMITATIONS.md were audited claim-by-claim (class 4) rather than trusted.
