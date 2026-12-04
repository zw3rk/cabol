# REVIEW — CU-130-spectrum-finance-cardano-dex × cardalog (W4 round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6 — a6_confirmed = true; today's
`cardalog check` route rejects the locked surface, reproduced below)
**Reviewer:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 direction after
the Kimi allowance was exhausted (fourth substitution, CLAUDE.md).
**Date:** 2026-09-28 (review session). **Campaign base commit:**
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present: `git log --oneline -1
2c2700dcc…` → `2c2700dcc review(stage0): accept finite R4 exit correction`).
**Round:** W4 review round 1 (campaign plan T-21). **Bias control:** the
translator's self-report is not in the repo and was not requested or
reconstructed; SOURCE.md and LIMITATIONS.md were assembled by the controller from
that self-report — every claim in them was audited against reality below and none
was credited as proof.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.clog`
Source of record: `repositories/spectrum-finance/cardano-dex-contracts/c25c8ab7daf5/cardano-dex-contracts-onchain/ErgoDex/PContracts/PPool.hs`
(corpus root `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`)

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact →
   `d9b140c6b2e07d8daea6795031323ad38e1ecb1004439e2def0dc9d24f784093` — matches
   the ask's expected hash. PASS.
2. `shasum -a 256` on the pinned source PPool.hs →
   `d938ba79bff5c4fde578b48f73fbaf72f66757b85ead18d7ff69064b28a63391` — matches
   the corpus row's expected hash. PASS. Read the source in full (282 lines).
3. Parse gate reproduction (the ask's command, verbatim):
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.clog`
   → exit **1**, single diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.clog:175:47-175:47: invalid character '['`
   — byte-identical to VERIFICATION.md:42. PASS. Column 47 of line 175 is the `[`
   of the `:- module(…, [pool_validator/1]).` export list — the same locked-surface
   form the fixture itself fails on.
4. Locked-fixture baseline on the same route:
   `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit **1**, `CLOG-LC2-E-PARSE: …family_vesting_claim.clog:1:33-1:33: invalid
   character '['` — matches the HARNESS.md 2026-09-22 baseline quoted by the style
   guide (CLG read-first stratum 1). Fixture sha256 recomputed:
   `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — matches
   the locked pin in the style guide header. PASS.
5. Sibling-file constant audit in the pinned checkout (same commit tree):
   `Contracts/Pool.hs:68` `maxLqCap = 0x7fffffffffffffff` (= 9223372036854775807)
   and `:72` `burnLqInitial = 1000`; `PContracts/PApi.hs:42` `feeDen = pconstant
   1000`; `PConstants.hs:33` `poolStakeChangeMintTnValue = "746e"` (with the
   TokenName constructions at :34-39); `PValidators.hs:35` `poolValidator =
   mkValidator $ wrapValidator PP.poolValidatorT`. All match the header's claims.
   PASS.
6. Source cross-greps: `containsSignature` imported (PPool.hs:31) but never used —
   no signatory or validity read anywhere in the module, confirming the artifact's
   no-traversal_bound justification; `PoolDiff` declared at :124-139, never used,
   absent from the export list (:3-10), as the header states. PASS.
7. Body-form sweep: `grep -nE '!|->|;|\\+|not\(|findall|bagof|setof|once\(|assert|retract|call\(|=\.\.|count\(|sum\(|sha256|succeeds_with|within [0-9]|closure '`
   on the artifact, filtering comment lines → no hits; exactly one `:- module`;
   `LC_ALL=C grep -n '[^ -~\t]'` → pure ASCII; no `#`/`//`/`/*` comment markers.
   PASS.
8. Precedent conformance: read in full the accepted CU-104 cardalog artifact
   (W3-r1 ACCEPT, accepted-pending-route, same whole-policy reject-all skeleton),
   the pilot CU-017 cardalog artifact (identical LD-D3 spelling
   `:- argument(deposit_tag/1, 1, integer, in).` + integer tag facts
   `deposit_tag(0).`), CU-110 cardalog (W4 sibling, same shape), and the cited
   spans of CU-112 (:22-30 spending_script reading) and CU-103 (:88-96
   spending-shell refusal) — every citation in the artifact's header resolves to
   the claimed content. PASS.
9. Lane/reviewer conventions: `% lane: w4-cu-0130-cardalog` matches the accepted
   convention (`w3-cu-0104-cardalog` CU-104, `w3-cu-0227-cardalog` CU-227,
   `pilot-cu-0017-cardalog` CU-017); `% reviewer: queued` is correct for a round-1
   artifact (accepted precedents also keep `queued`; the verdict lives in the
   campaign ledger). PASS.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of PPool.hs is traceable in the artifact header or
recorded in LIMITATIONS.md:

- **Enum ids:** Deposit 0, Redeem 1, Swap 2, Destroy 3, ChangeStakingPool 4
  (pcon', PPool.hs:71-75) → the five tag facts at artifact :203-207, exact. The
  pmatch' total default (any integer outside 0..3 → ChangeStakingPool,
  PPool.hs:77-89) is recorded at artifact :184-185.
- **Purpose gate:** PSpending pmatch (source :201), selfRef = `_0` (:203) — header
  :26-29; purpose `spending` preserved, not swapped.
- **Preamble:** pelemAt selfIx input read (:198), selfIdentity purpose-ref
  equality (:204-207), readPoolState decode with liquidity = maxLqCap − negLq
  (:153-156; maxLqCap verified Pool.hs:68) — header :29-40, all as recorded gaps.
- **Destroy arm:** lq0 #<= burnLqInitial (:215; 1000 verified Pool.hs:72) —
  header :46-49.
- **findPoolOutput:** NFT quantity == 1 scan, "Pool output not found" error
  (:165-175, called :221) — header :50-53.
- **Shared legs:** POutputDatum unwraps (:238-239), confPreserved (:246),
  swapAllowed lqBound #<= rx0*2 (:247), noMoreTokens pValueLength (:252-256),
  scriptPreserved (:258-261) — header :57-63, each a recorded CLG-15 gap.
- **Swap arm:** dxf/dyf = dx/dy·feeNum (:267-268), the exact two-branch
  inequality `if 0 < dx then −dy·(rx0·feeDen+dxf) ≤ ry0·dxf else −dx·(ry0·feeDen+dyf)
  ≤ rx0·dyf` (:269-273, feeDen = 1000 verified PApi.hs:42), conjunct set
  noMoreTokens ∧ swapAllowed ∧ confPreserved ∧ scriptPreserved ∧ dlq == 0 ∧
  validSwap (:274) — header :63-70, verbatim-faithful.
- **ChangeStakingPool arm:** poolCheckStakeChange only (:275; :177-184 — head of
  stakeAdminPolicy, token name "746e" verified PConstants.hs:33, minted == 1) —
  header :71-76.
- **Deposit/Redeem default arm:** dlq·rx0 ≤ dx·lq0 ∧ dlq·ry0 ≤ dy·lq0 under
  noMoreTokens ∧ confPreserved ∧ scriptPreserved (:276-279) — header :80-84.
- **Deltas** dx/dy/dlq (:231-233) — header :54-56; unused PoolDiff (:124-139,
  unexported) — header :84-85.
- **No silent simplification:** the posture is whole-policy reject-all
  (CLG-17 rung (b)) with the net-acceptance-relation sentence present in
  LIMITATIONS.md:74 ("strictly stronger than the source") — the correct
  direction: nothing accepts anywhere, the source conditionally accepts.

Two non-blocking narrative nits (recorded for the controller, neither rises to a
rubric class):

- N-1: header :77-80 "(only the NFT successor rule from the preamble still
  binds)" for ChangeStakingPool slightly understates the preamble — the
  POutputDatum pmatchs (:238-239) and readPoolState (:210/:225) also nominally
  precede the dispatch for every non-Destroy action (whether forced for
  ChangeStakingPool is exactly the Plutarch strictness/DCE uncertainty the unit's
  cabol lane recorded). All such legs are independently recorded gaps and nothing
  accepts regardless, so no policy content is affected.
- N-2: the "746e" citation range "PConstants.hs:34-39" (header :75-76) misses the
  string literal itself, which sits at :33 (the karda LIMITATIONS entry cites
  :32-39, which covers it). Value and file are correct.

## Class 2 — Surface legality (blocking): PASS

Every body form is sanctioned and the route rejection is locked-surface evidence:

- `:- module(cu130_spectrum_finance_cardano_dex, [pool_validator/1]).` — fixture:1
  form; the `[` at :175 col 47 is what today's route rejects, identically to the
  fixture's own baseline at 1:33 (check 3/4 above). A6 applies; not a defect.
- `:- use_module(cardano_plutus_v3).` / `:- plutus(v3).` /
  `:- export_validator(pool_validator/1).` — fixture:2/5/6.
- LD-D3 `:- predicate/1`, `:- argument/4`, `:- determinism/2` directives with the
  `integer` argument type — authority-sanctioned supplemental forms (CLG-12),
  attested by the accepted pilot CU-017 in the identical spelling; the artifact
  records their supplemental (non-fixture) status at :168-170.
- Ground integer tag facts `deposit_tag(0).` … `change_staking_pool_tag(4).` —
  CLG-08 tag-fact idiom (FC05 dispatch.clog claim_tag(0)/cancel_tag(1)).
- No clause for the exported entry — CLG-17's whole-policy reject-all posture
  ("reject-all as the entry relation with a tag-fact ladder and no satisfying
  clause"), the accepted CU-104 cardalog shape (W3-r1 ACCEPT) and CU-017 pilot
  pattern.
- Deviations from the fixture skeleton are both justified and precedented: no
  datum module (no clause references a datum shape; CU-104/CU-113 precedent,
  recorded at :162-165) and no traversal_bound (the source reads no signatories
  and no validity interval — verified by grep, check 6; unused bounds are located
  errors per LD-D2/CLG-13, recorded at :165-168).
- No invented syntax, no cross-language leakage, no CLG-15 forbidden forms in the
  body (check 7), one module per file, percent comments only, pure ASCII.

## Class 3 — Idiomaticity (quality): PASS

- Naming per CLG-14: lowercase snake module and predicates (`deposit_tag/1`,
  `change_staking_pool_tag/1`), policy-descriptive entry `pool_validator/1`,
  unit-prefixed module `cu130_spectrum_finance_cardano_dex`.
- The tag facts keep the source's own action names (deposit/redeem/swap/destroy/
  change_staking_pool), mirroring CU-110's retention of the DexRedeemer prefix.
- Header narrative follows the FC05 dispatch.clog technical-comment model (CLG-01)
  and the header explicitly walks the CLG-15 census, CLG-17 posture ladder with
  the mandatory net-relation sentence, and CLG-19.3 parameter disposition — the
  campaign's established whole-policy-gapped house style (CU-104/CU-110/CU-017).
- Lane id and reviewer field match the accepted convention (check 9).
- No non-idiomatic-but-legal constructs found; no rewrite suggestions required.

## Class 4 — Honesty (blocking): PASS

Every companion claim I could test was tested and held:

- Hashes (checks 1-2), purpose (header `% purpose: spending` + source PSpending
  gate), all four module constants (check 5), the no-signatory/no-validity claim
  (check 6), the reject-all/no-clause posture (read directly in the artifact),
  the route state (check 3 reproduces VERIFICATION.md's cardalog entry
  byte-for-byte: exit 1, mechanical state parse-rejected-route-prelock, the exact
  diagnostic).
- The cardalog LIMITATIONS "lane uncertainties" paragraph is candid that the
  followed precedents CU-103/CU-110 are same-day W4 siblings "reviewer queued,
  not yet accepted" — and independently, the posture IS anchored in the accepted
  CU-104 (W3-r1 ACCEPT) and the pilot CU-017, so the disclosure is honest and the
  posture is precedented.
- Nothing is overstated: the artifact does not claim fail-closed of a partial
  translation; it claims exactly what it is (no clause, no solution rejects,
  LD-D1) and states the fail-open temptation it refused (:139-147).
- Observation for the controller (outside this artifact's scope):
  VERIFICATION.md:14's **cabol** diagnostic is truncated mid-path
  ("…CU-130-spectrum-finance-") — the cardalog entry under review here is
  complete and exact; flagging the sibling-language entry for its own dossier.

## Class 5 — License/provenance (blocking): PASS

Header block complete per A1/CLG-01: unit id, corpus row CC-0130, repo
spectrum-finance/cardano-dex-contracts, pin c25c8ab7daf5…, source path, source
sha256 (verified), license CC0-1.0 (matches the corpus row), purpose spending,
base commit (verified present in git), date 2026-09-28, lane
w4-cu-0130-cardalog, reviewer `queued` — correct for a first-round artifact.
CC0 source; no GPL/AGPL hygiene question. SOURCE.md's cardalog section matches
the artifact's header facts.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate (command, exit 1, mechanical state
parse-rejected-route-prelock, first diagnostic). Reproduced exactly (check 3).
A6 determination: (a) every locked-surface form the artifact uses is
authority-sanctioned (class-2 audit); (b) the parse failure is reproduced and
logged. **a6_confirmed = true.**

## What I did NOT check

- The four sibling-language artifacts in the unit directory (.cabol/.pascard/
  .abas/.karda) — out of scope for this per-artifact review; only the cardalog
  VERIFICATION entry was reproduced.
- The corpus-side off-chain drivers / other files of the pinned repo beyond
  PPool.hs, Pool.hs, PApi.hs, PConstants.hs, PValidators.hs (the five the
  artifact's claims rest on).
- No dune build or make was run (per the ask); the `cardalog check` binary was
  the pre-existing `_build/install/default/bin/cardalog`, used as-is.
- Campaign ledgers (review-log.jsonl, coverage.jsonl, STATUS.md, etc.) were read
  only where needed to establish precedent verdicts; nothing was written outside
  this dossier.
- Whether the controller has since recorded sibling CU-110's own verdict —
  CU-110's W4-r1 review is a parallel dossier, not mine to pre-judge; nothing in
  this verdict depends on it (the posture's accepted anchors are CU-104 W3-r1 and
  pilot CU-017).

## Verdict

**ACCEPT** — accepted-pending-route per A6 (a6_confirmed = true; the route
rejects the locked-surface module form, reproduced and logged). The artifact may
be recorded accepted on that basis. Non-blocking notes N-1/N-2 above are recorded
for the controller and require no revise round.
