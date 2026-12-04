# Senior review (W4 round 1) — CU-130-spectrum-finance-cardano-dex × karda

**VERDICT: ACCEPT** — coverage record: **accepted-pending-route** (rubric §5 /
plan A6: (a) every locked-surface form the artifact uses is fixture /
Phase-8-authority / style-guide sanctioned; (b) the pre-lock route rejection is
reproduced by this reviewer and logged in `VERIFICATION.md`). The artifact is a
fail-closed (KRD-17(b)) spending validator whose policy body `0b` rejects every
spend; every policy-bearing element of the Plutarch source is either owned by
the locked combinator's boundary or recorded in `LIMITATIONS.md` under the
correct rule ids, and every cross-file constant the header asserts was
verified by this reviewer at the pinned checkout. Three non-blocking
documentation observations (O-1, O-2, O-3) are recorded in §8; none meets any
rubric class's blocking trigger (reasoning in §8).

**a6_confirmed: true.**

## Reviewer identity

- Model: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution after the Kimi allowance was exhausted (CLAUDE.md); provenance
  recorded as GLM-5.3, never misstated. Reviewer ≠ author (authoring lane
  `w4-cu-0130-karda`; this reviewer is a fresh W4-r1 spawn, campaign plan
  T-21).
- Date: 2026-09-28. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Review round: W4 round 1 (first round for this cell; the artifact's reviewer
  field correctly reads `queued` — §5).

## Inputs reviewed (hashes in SHA256SUMS)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.karda`
  — sha256 `783424994e71f079209638bfecc05b9d97b1df2f4aebf80509378a9a7b52985a`
  (recomputed by this reviewer; matches the ask).
- Source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/spectrum-finance/cardano-dex-contracts/c25c8ab7daf5/cardano-dex-contracts-onchain/ErgoDex/PContracts/PPool.hs`
  — sha256 `d938ba79bff5c4fde578b48f73fbaf72f66757b85ead18d7ff69064b28a63391`
  (recomputed; matches the ask and the artifact header :6). Read **in full**
  (282 lines).
- Companions (audited, none credited as proof): `SOURCE.md`, `LIMITATIONS.md`,
  `VERIFICATION.md` in the unit directory.
- Authorities: rubric (`REVIEW-RUBRIC.md`), style guide
  (`sections/karda.md`, sha256 `5a09e1ed…`, rule ids KRD-01..KRD-19), locked
  fixture `test/family/locked_fc01/family_vesting_claim.karda` (sha256
  `ad279f33…` — matches the style guide's pinned value), Phase 8 authority
  `PHASE8-DESIGN-ACTIONS.html` (via the style guide's citations).

## §1 Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator, and state transition of
`PPool.hs` traced to the artifact or to a `LIMITATIONS.md` entry:

| Source element (PPool.hs) | Disposition | Evidence |
|---|---|---|
| PoolConfig datum, 7 fields in source order (34-48) | PoolConfigV1 module stand-in, constrType tag 0, fields declared for datum-shape fidelity only | artifact :114-125, :127; LIMITATIONS karda :67 (module stand-in, KRD-14/KRD-19(3)) |
| PoolAction enum Deposit=0, Redeem=1, Swap=2, Destroy=3, ChangeStakingPool=4 (60-75) | Header states all five values and encodings exactly | artifact :20-21; source :71-75 |
| PoolRedeemer {action, selfIx} (91-100), selfIx via pelemAt (198) | Boundary-invisible redeemer — recorded gap | artifact :20-23, :84-89; LIMITATIONS karda :57 (KRD-15(4)/(6)) |
| readPoolState: reserves = assetClassValueOf, liquidity = maxLqCap − negLq (141-162) | Contract comment; maxLqCap value verified | artifact :23-28, :134-136; LIMITATIONS karda :59; **maxLqCap = 0x7fffffffffffffff verified at Contracts/Pool.hs:68** (grep at the pin) |
| findPoolOutput: first output holding exactly 1 poolNft; "Pool output not found" (164-175) | Contract comment | artifact :47-50, :136-138; LIMITATIONS karda :60 |
| poolCheckStakeChange: mint holds exactly 1 of [head stakeAdminPolicy, token name] (177-184, 275) | Contract comment; token name verified | artifact :67-71, :143-145; LIMITATIONS karda :63; **"746e" verified at PConstants.hs:32-33, TokenNameP at :38-39** (grep at the pin) |
| selfIdentity: input at selfIx, outRef == purpose's own ref (198-206) | Recorded gap (purpose-ref check deliberately outside the boundary's SpendingScript cast) | artifact :37-40, :87-92; LIMITATIONS karda :58 |
| Destroy: lq0 ≤ burnLqInitial, no successor check (215) | Contract comment; constant verified; "no successor output is checked" is faithful to the source arm | artifact :41-46, :134-136; **burnLqInitial = 1000 verified at Contracts/Pool.hs:72** |
| Shared preamble: dx/dy/dlq (231-233), confPreserved (246), noMoreTokens (253-256), scriptPreserved (261), swapAllowed = lqBound ≤ rx0*2 (247) | All four conjuncts + deltas in header and policy comments | artifact :51-57, :138-140; LIMITATIONS karda :65 |
| Swap: dxf = dx*feeNum, dyf = dy*feeNum (267-268); 0 < dx ⇒ −dy*(rx0*feeDen+dxf) ≤ ry0*dxf else −dx*(ry0*feeDen+dyf) ≤ rx0*dyf (269-273); conjuncts noMoreTokens ∧ swapAllowed ∧ confPreserved ∧ scriptPreserved ∧ dlq=0 ∧ leg (274) | Header reproduces the two legs and the branch direction **exactly**; conjunct list exact | artifact :59-65, :140-143; **feeDen = pconstant 1000 verified at PApi.hs:42** |
| ChangeStakingPool: only the mint check — shared conjuncts computed but not applied (275) | Header states this nuance explicitly | artifact :69-71, :143-145 |
| Deposit/Redeem: dlq*rx0 ≤ dx*lq0 ∧ dlq*ry0 ≤ dy*lq0 plus noMoreTokens ∧ confPreserved ∧ scriptPreserved, **no swapAllowed** (276-279) | Header paragraph enumerates exactly the three conjuncts | artifact :73-76, :145-147 (see O-2 on the policy-comment shorthand) |
| No signer check (containsSignature imported :31, never used), no validity-range read | Header states both | artifact :76-78; **grep confirms containsSignature appears only at PPool.hs:31** |
| Purpose: PSpending (201), wrapped datum-first via wrapValidator | purpose: spending preserved; wrap verified | artifact :8, :29-35, :80-83; **PValidators.hs:28-35** (poolValidator = mkValidator $ wrapValidator PP.poolValidatorT — see O-1 on the citation drift) |

No silent simplification found: every unenforced leg carries a `LIMITATIONS.md`
karda entry with a rule id, and the net acceptance relation is stated in both
the artifact header (:109-112) and LIMITATIONS karda :66 ("strictly weaker
than the source — the artifact admits no spend"), which is true (empty
acceptance set ⊊ source's acceptance set).

The KRD-17 rung is correct: with the redeemer boundary-invisible (KRD-15(4),
(6)) any in-policy rule would apply uniformly to all five arms, and the five
arms have no common acceptance conjunct (Destroy: liquidity bound only;
ChangeStakingPool: mint check only; Swap/Deposit/Redeem: ledger conjuncts with
disjoint sets — the artifact argues this at :96-107 and it checks out against
the source). A datum-only surrogate would state a rule the source does not
make (KRD-10 surrogate prohibition; FC00 warning). Fail-closed reject-all is
expressly permitted (KRD-17(b) + reject-all clause) and is the accepted
CU-019 pilot / CU-013 W3 posture for this situation. No purpose swap: the
source's only entry is the spending validator (dual-purpose N/A).

## §2 Surface legality (blocking) — PASS

Form inventory of the artifact (grep): slash `/` comments (KRD-02, fixture :1),
`imports:`PlutusV3`PoolConfigV1;` (fixture :2 shape, KRD-03/KRD-14),
`poolLogic:{[tx;datum] … 0b };` (fixture :3-7 shape; `0b` is the sanctioned
false atom — authority lines 936-940 "0b rejects"; reject-all body permitted
by KRD-17), `compiledValidator:PlutusV3.spendingValidator[PoolConfigV1.PoolConfig; poolLogic];`
(fixture :10-13), `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
(fixture :16, KRD-05). No pre-lock vocabulary: no `plutus: v3` preamble, no
percent comments, no `on Tag:` dispatch, no if/then/else, no dot paths, no
dossier algebra, no minting forms (so the FC04 mint-form/pragma composition
hazard is moot). No cross-language leakage. All comments sit at line start or
after whitespace (KRD-02). Naming lowerCamelCase `poolLogic`,
`compiledValidator` (KRD-11). The `PoolConfigV1` module reference is the
adjudicated installed-module-set stand-in convention (fixture's own
`VestingDatumV1` is likewise not in the repo; accepted precedents CU-019
`FactoryDatumV1`, CU-011 `CrowdfundDatumV1`, CU-144 `MultiSigDatumV1` —
verified by grep), not a pseudo-import.

A3 judged by sanction, not route acceptance: every form above is
fixture/authority/style-guide sanctioned.

## §3 Idiomaticity (quality) — PASS (no rewrite owed)

Reads as the fixture with a campaign mapping banner: same four-part skeleton,
same ordering, per-claim source-line cites in the header comments (CU-005
house style), per-arm obligation comments inside the policy body mirroring
CU-019/CU-103. No non-idiomatic-but-legal constructs found. The two precision
blemishes are recorded as O-1/O-2 below; they are citation/clarity slips, not
construct choices.

## §4 Honesty (blocking) — PASS

Audited every testable SOURCE.md / LIMITATIONS.md / header claim:

- All cross-file constants true at the pin (§1 table: Pool.hs:68, Pool.hs:72,
  PApi.hs:42, PConstants.hs:32-39 — each verified by grep -n this session).
- "containsSignature is imported at 31 but never used in this file" — verified
  true.
- "Only PubKeyHash and POSIXTime field spellings are attested on the locked
  contract" — true (KRD-14's constrType example is exactly those two).
- Lane honestly reports the syntax route was NOT run by the lane (ask forbids
  it); the controller's `VERIFICATION.md` separately records the run, and this
  reviewer reproduced the identical exit + diagnostic (§6), so the recorded
  verification data is genuine, not fabricated.
- "shasum -a 256 on the source (matched d938ba79…a63391)" — matches this
  reviewer's own recomputation.
- ASCII purity claim — verified: `LC_ALL=C grep -n '[^ -~\t]'` on the artifact
  returns no lines (no non-ASCII, no tabs).
- The one imprecise statement found (PValidators.hs :38-39 pointer, O-1)
  asserts a true fact at a drifted line number; it is not an overstated
  fidelity claim, a missing limitation, or fake verification data, so class 4's
  REJECT trigger is not met. Distinguished from the CU-016 W3-r1 REVISE case,
  where a header claim about the source was **inverted** — here nothing is
  inverted.

## §5 License/provenance (blocking) — PASS

Header (artifact :1-12) carries the complete A1 block: unit-id, corpus-row
CC-0130, source-repo, pinned commit, source-path, source-sha256 (recomputed —
match), license CC0-1.0 (matches the corpus row; permissive — no GPL/AGPL
hygiene issue), base-commit `2c2700dc…` (matches the campaign pin), date
2026-09-28, lane `w4-cu-0130-karda` (KRD-19(2) unit-based id), reviewer
`queued (a senior review is pending; you never self-accept)` — **correct for a
first-round artifact** (queued-plus-reviewer-id is only for artifacts already
through an earlier round). SOURCE.md carries the same block plus per-language
artifact paths and purposes, consistent with the karda header.

## §6 Parse evidence (blocking) — PASS

`VERIFICATION.md` karda section records: command `dune exec karda -- check
<artifact>` (via `_build/install/default/bin/karda`, snapshot copy), exit 1,
mechanical state `parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by this reviewer from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Exit and diagnostic are byte-identical to `VERIFICATION.md:33-35`. Baseline
control: the same command on the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` (sha256 `ad279f33…`,
matching the style guide pin) also exits 1 with the byte-identical diagnostic
— the route speaks the pre-lock surface at this base commit, so the
artifact's rejection is the expected locked-surface evidence (A6), not a
defect. No stale/missing executable issue: the binary ran.

## §7 A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses is
authority-sanctioned (§2); (b) the parse failure is reproduced by this
reviewer (§6) and logged in `VERIFICATION.md`. The artifact is eligible for
**accepted-pending-route**, re-verified at the wave integration gate.

## §8 Findings and non-blocking observations

No blocking findings in any of the six classes. Three non-blocking
observations, each following the CU-013 W3-r1 §8 precedent (line-cite slip
ruled non-blocking where the prose identifies the content unambiguously and
nothing is missing/altered/inverted):

- **O-1 (class-1-adjacent citation slip).** Artifact :31 cites
  "(PValidators.hs:25-31, 38-39)" and artifact :157-158 cites
  "(PValidators.hs:38-39)" for the wrap of `poolValidatorT`. Actual: the
  `wrapValidator` signature+body span PValidators.hs:24-32, and
  `poolValidator = mkValidator $ wrapValidator PP.poolValidatorT` is at
  **:34-35**; :38-39 is `swapValidator`. The asserted fact (poolValidatorT
  wrapped as a datum-first (datum, redeemer, ctx) V2 validator, so the config
  travels as the on-chain datum) is **true and verified** at the named file;
  the file is correctly named, the prose is unambiguous, and no policy element
  is missing/altered/inverted — the class-1 trigger is not met. Suggested
  cleanup if a future revise lane touches the file anyway: cite 24-32, 34-35.
- **O-2 (comment shorthand precision).** Policy comment :145-147 says
  DEPOSIT/REDEEM get "the shared conjuncts plus dlq*rx0 ≤ dx*lq0 and
  dlq*ry0 ≤ dy*lq0", while the header (:51-57) defines "the shared conjuncts"
  as four items including swapAllowed. The header's own Deposit/Redeem
  paragraph (:73-76) enumerates exactly the three the source applies at :279
  (no swapAllowed), and the comment cites 276-279, so the ground truth is
  one lookup away; if read as including swapAllowed the comment would make
  that arm's described set narrower (never wider), and under a `0b` policy
  there is no acceptance consequence. Non-blocking clarity observation.
- **O-3 (cross-section documentation consistency).** The source's action-decode
  fallback — every integer outside 0..3 dispatches to ChangeStakingPool
  (PPool.hs:77-89) — is recorded in this unit's pascard LIMITATIONS (:31) but
  not in the karda section. No consequence: the karda section already records
  the whole five-arm dispatch as a KRD-15(4)/(6) gap (:57) and the artifact
  rejects every redeemer, so the fallback cannot change behavior or the net
  relation. Noted for the controller's unit-level reconciliation.

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the artifact → `783424994e71f079209638bfecc05b9d97b1df2f4aebf80509378a9a7b52985a` (matches ask).
2. `shasum -a 256` on the source PPool.hs → `d938ba79bff5c4fde578b48f73fbaf72f66757b85ead18d7ff69064b28a63391` (matches ask and header :6).
3. Read PPool.hs in full (282 lines); traced every policy element (§1 table).
4. `grep -n` at the pinned checkout for maxLqCap/burnLqInitial (Contracts/Pool.hs:68/:72), feeDen (PApi.hs:42), poolStakeChangeMintTnValue/…TokenNameP (PConstants.hs:32-33/:38-39), wrapValidator/poolValidator (PValidators.hs:24-35), containsSignature (PPool.hs:31 only).
5. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic byte-identical to VERIFICATION.md:35.
6. Same command on the locked fixture → exit 1, byte-identical diagnostic; fixture sha256 matches the style-guide pin.
7. Structural form inventory (`grep -n 'imports:\|Logic:{\|spendingValidator\[\|exportValidator\|^  0b\|plutus\|%'`) → exactly the four locked parts; no pragma/percent forms.
8. ASCII purity: `LC_ALL=C grep -n '[^ -~\t]' <artifact>` → no output (no non-ASCII, no tabs).
9. Precedent reads: locked fixture; accepted CU-019 pilot (module stand-in + `0b` posture, same reviewer-queued header); CU-011/CU-144 module-stand-in imports (grep); W3-r1 CU-013 ACCEPT (citation-slip observation precedent) and CU-016 REVISE (inverted-claim precedent, distinguished); W4 sibling CU-103 karda (same posture, cited by the artifact as sibling, not claimed accepted).

## What I did NOT check

- Did not run `dune build` / `make` (forbidden by the ask); no executable was
  missing — `karda` ran.
- Did not execute any corpus code (forbidden); all Plutarch/Haskell semantics
  above are from reading the pinned sources.
- Did not verify the corpus catalogue's CC-0130 license field against the
  catalogue file itself — the ask's statement (CC0-1.0) was taken, and header
  and SOURCE.md carry it consistently.
- Did not review the unit's other four language artifacts (.cabol/.pascard/
  .abas/.clog) — out of scope for this karda cell; their LIMITATIONS sections
  were read only where they bear on the karda claims (pascard :31 in O-3).
- Did not verify files of the pinned checkout other than the five named above
  (PPool.hs, Contracts/Pool.hs, PContracts/PApi.hs, PConstants.hs,
  PValidators.hs).
- Did not reconstruct or request the translator's self-report (bias control,
  plan §9); SOURCE.md/LIMITATIONS.md claims were audited against reality only.
