# Senior review (W7 round 1) — CU-082-wingriders-parsing-comparison × karda

**VERDICT: ACCEPT** (accepted-pending-route per A6 — a6_confirmed = true and the route
rejects the locked surface). One non-blocking accuracy finding (F-1) with the exact
correction recorded below; two controller-owned reconciliation notes (F-2/F-3). No
blocking finding in any of the six rubric classes.

- unit_id: CU-082-wingriders-parsing-comparison
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.karda
- artifact sha256 (verified this session): e3f4b5232b85602bf780a72e05fdbf96f6e1f5406e4ec4886a39ad16e266d002 (matches the ask and coverage.jsonl line 684)
- corpus source: /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/WingRiders/parsing-education/017b4c25a9dd/aiken/validators/pool.ak; sha256 verified this session: a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd (matches the ask, SOURCE.md:10, artifact :6); read IN FULL (239 lines). Sibling modules read IN FULL for claim audits: aiken/lib/types.ak (104 lines), aiken/lib/utils.ak (172 lines), aiken/lib/constants.ak (6 lines).
- reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-30 (as directed by the review ask); campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified real this session: `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f); W7 review round 1 (campaign plan T-21).
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes, verdict law, §5 surface-baseline caveat)
- style authorities: sections/karda.md (KRD-01..KRD-19, read IN FULL), test/family/locked_fc01/family_vesting_claim.karda (read IN FULL; sha256 verified = ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153, the style-guide pin), PHASE8-DESIGN-ACTIONS.html (sha256 verified = 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4, the style-guide pin; its Karda-actions/LD-K1/K2/K3 content is quoted verbatim in the style guide, which was read IN FULL)
- precedent read (read-only): reviews/w4-r2/CU-110-opshin-example-pool-validator-karda/REVIEW.md (ACCEPT accepted-pending-route, FINAL — adjudicates the named-but-unbuilt PoolDatumV1 module convention, the constant-0b reject-all posture per KRD-17 rung (b), and the parse-gate methodology); same-round calibration reviews/w7-r1/CU-059-charli3-pull-oracle-contracts-karda/REVIEW.md (ACCEPT; non-blocking accuracy-findings standard)
- bias control: the translator self-report was neither requested nor seen; SOURCE.md/LIMITATIONS.md claims audited against reality and none credited as proof

## Verdict rationale, class by class

### 1. Fidelity (blocking) — PASS (one non-blocking accuracy note, F-1)

Full trace performed against pool.ak read IN FULL, with types.ak/utils.ak/constants.ak for
every helper claim. Every policy-bearing element of the source is either traceable in the
artifact or recorded as a gap in LIMITATIONS.md karda (lines 70-89); none silently
simplified, none inverted:

- Single spend entry (pool.ak:20-32) + else(_) { fail } (:34-36) → spending purpose stated
  by the `spendingValidator` call site (artifact :206-209), matching KRD-03/LD-K3; purpose
  never swapped. Required-Just datum decode via the combinator matches the source's
  `expect Some` + `PoolDatum` cast (:27-28); trace @"Pool run" (:26) dropped as diagnostic
  — recorded (LIMITATIONS karda, "trace ... dropped — diagnostic with no policy effect").
- Redeemer `Evolve { request_indices }` (pool.ak:29-30, types.ak:18-20): boundary-invisible
  on the locked `[tx;datum]` signature (fixture :3), so the leg is unreachable — recorded
  (LIMITATIONS karda first bullet, KRD-15(4)/(6)). Verified against the fixture's lambda
  signature this session.
- validate_pool_evolve obligations (pool.ak:42-94): share_policy_id = config.validity_policy_id
  (:48) ✓ (artifact :46-47); tx validity end = raw finite upper bound with inclusivity flag
  ignored (:57-58 = utils.ak:135-148, `Finite(t) -> t`, `_ -> fail` — read this session) ✓
  (artifact :51-53); no-duplicate-index guard (:60 = utils.ak:119-133) ✓; index→input
  extraction with absent-index failure (:62-69 `list.at` + `expect Some`; utils.ak:105-108) ✓;
  output tail = `tail_list(transaction.outputs)` with the source's own comment "the first
  output is the pool, the rest are compensations" (:70-71) ✓; at-least-one-request
  (`list.length(parsed_requests) > 0`, :92) ✓ — all recorded as gaps (LIMITATIONS karda).
- parse_requests_and_validate_metadata (pool.ak:96-195): zip fail-on-missing/leftover-tolerant
  (:111 = utils.ak:80-91 — the doc comment and code read this session say exactly this) ✓;
  request datum inline-or-dict, NoDatum failing, then cast (:113 = :222-238) ✓; r_assets oil
  floor `request_oil_ada + agent_fee_ada`, c_assets floor `request_oil_ada` (:114-135) with
  both constants 2_000_000 (constants.ak:2,5 — read this session) ✓; ada-side = lovelace minus
  floor and must stay >= 0, non-ada side requires exactly 0 oil ada (utils.ak:36-63, read
  this session) ✓; actual validator hash = input's script payment credential
  (`expect Script`, :137 = utils.ak:65-68) ✓; expected datum = DatumHash(enforced hash) for
  script beneficiaries / NoDatum for key beneficiaries (:139-146 = utils.ak:70-75) ✓.
- Action gate (:148-163, types.ak:57-68 — all five constructors verified in types.ak read
  this session): ExtractTreasury → beneficiary script hash == config.treasury_holder_script_hash
  (:152) ✓; AddStakingRewards → ada-sided pool (`ada_policy_id == a_policy_id`, :216) + exactly
  1 reward token named by the share asset name on request and compensation (:211, :213, pool_id
  = share_asset_name :209, reward_policy_id = config.staking_rewards_policy_id :208) ✓;
  `_ -> True` for Swap/AddLiquidity/WithdrawLiquidity (:162) ✓ — with the wildcard's
  trading-invariant omission "faithfully reported, not repaired" (LIMITATIONS karda) ✓.
- Nine conjuncts (:165-184 — counted this session, exactly nine): output address ==
  beneficiary (:167) ✓; `tx_validity_end < request_datum.deadline` STRICTLY-BEFORE (:169) ✓;
  input script hash == stored request_hash (:171) ✓; A/B policy-id and asset-name equalities
  (:173-179) ✓; output datum == expected (:181) ✓; action allowed (:183) ✓; else fail
  (:190-192) ✓.
- PoolDatum five fields in source order request_hash/a_policy_id/a_asset_name/b_policy_id/
  b_asset_name (types.ak:23-36 — read this session) → module record claim (artifact :131-142)
  ✓; "A may be ada, B may not" (types.ak:28-35 comments) ✓.
- PoolConfig four parameters (types.ak:6-15 — read this session, names and roles exact) →
  recorded gap, not relocated/instantiated (artifact :144-157, LIMITATIONS karda) — the
  KRD-19(3) posture this surface forces (no sanctioned identity literal, KRD-12): relocation
  would reshape the five-field datum while every consumer (:48, :142, :152, :208 — all four
  verified) sits in inexpressible legs. Consistent with the CU-010/CU-128 posture cited.
- Posture: KRD-17 rung (b) fail-closed, constant `0b`, no surrogate rule — soundness argument
  re-verified: no signer check exists anywhere in pool.ak (its import list :1-17 has no
  tx_signed_by; the helper exists in utils.ak:98-103 but is not used by pool.ak), the redeemer
  is boundary-invisible, and no expressible `[tx;datum]` leg states any source rule, so a
  stated rule would be a surrogate the source does not make. Net acceptance relation recorded
  in the correct direction — "strictly stronger than the source — the artifact admits no
  spend" (artifact :123-129, LIMITATIONS karda :86) — verified true this session: a constant
  `0b` has an empty acceptance set, a subset of every source acceptance set (the CU-110 r1 F1
  lesson, applied).
- **F-1 (accuracy, non-blocking — the one defect found):** the banner's inline expansion of
  `share_class_asset_name` (artifact :47-50) reads
  `sha3_256(sha3_256(sha3_256(a_policy_id) <> sha3_256(a_asset_name)) <> sha3_256(sha3_256(b_policy_id) <> sha3_256(b_asset_name)))`
  — two extra `sha3_256` wrappings. The code (utils.ak:161-170, read this session) computes
  `sha3_256( (sha3_256(a_policy_id) <> sha3_256(a_asset_name)) <> (sha3_256(b_policy_id) <> sha3_256(b_asset_name)) )`
  — `asset_class_hash` is the plain concat of two hashes (utils.ak:161-164), NOT re-hashed,
  and only the outer concat is hashed (:165-170). The artifact's spelling tracks the source's
  own loose doc comment (utils.ak:152 `sha3_256(sha3_256(token a) <> sha3_256(token b))`)
  rather than the code it cites (utils.ak:155-171). Why non-blocking per this campaign's bar
  (same-round calibration CU-059 w7-r1: prose imprecision with the substantive claim correct
  is a non-blocking accuracy finding): the substantive claims — the derivation is
  sha3_256+bytearray-concat over the four datum fields per utils.ak:155-171, it is
  inexpressible on the locked surface (KRD-15(5)), and the whole leg is a recorded gap — are
  all correct; the artifact states no rule resting on the formula (0b policy), so no
  acceptance semantics are affected. **Exact correction** for the controller/revise lane, at
  artifact :48-50: replace
  `sha3_256(sha3_256(sha3_256(a_policy_id) <> sha3_256(a_asset_name)) <> sha3_256(sha3_256(b_policy_id) <> sha3_256(b_asset_name)))`
  with
  `sha3_256(sha3_256(a_policy_id) <> sha3_256(a_asset_name) <> sha3_256(b_policy_id) <> sha3_256(b_asset_name))`
  (drop the inner `sha3_256(` openers around each half-concat and their closers). No other
  occurrence exists — the in-body policy comments (:172-174, :183-184) do not restate the
  formula.

### 2. Surface legality (blocking) — PASS

Every form is sanctioned by the locked fixture (byte-shapes compared this session against
test/family/locked_fc01/family_vesting_claim.karda, sha256-verified):

- Slash comments, one `/` per line, including the 12-key provenance block (artifact :1-12) —
  fixture :1, KRD-02.
- `imports:`PlutusV3`PoolDatumV1;` (artifact :159) — byte-shape of fixture :2; KRD-03(1)/
  KRD-14; the named-but-unbuilt module is the adjudicated CU-019 convention (CU-110 w4-r2
  ACCEPT, "out of scope for artifact review").
- `poolLogic:{[tx;datum] … 0b };` (artifact :165-200) — fixture :3-7 shape; `0b` is the
  sanctioned reject atom (authority quoted in style guide KRD-07: "0b rejects, 1b becomes
  the V3 Unit success"); the constant-`0b` body is KRD-17's sanctioned reject-all posture
  ("reject-all as a policy lambda that never admits"), adjudicated accepted in CU-110 w4-r2
  (KRD-15(8)'s "confirm with review" is hereby confirmed for this artifact too).
- Multi-line `compiledValidator:PlutusV3.spendingValidator[PoolDatumV1.PoolDatum; poolLogic];`
  (artifact :206-209) — byte-shape of fixture :10-13; KRD-03(3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (artifact :212) —
  fixture :16; KRD-05.
- One layer only (KRD-01): no percent comments, no `plutus: v3` preamble, no `on Tag:`
  dispatch, no dossier algebra (KRD-13), no dot paths or nested-lookup guesses (KRD-06), no
  cross-language leakage. `LC_ALL=C grep -c '[^ -~]'` → 0 non-ASCII lines; tab count 0
  (checks 5/6). Nothing outside the frozen module/`imports:`/`constrType`/`cast`/
  `spendingValidator`/`exportValidator` extension list (KRD-14, authority via style guide).
- Route behavior is not the legality test: the artifact uses only locked-surface forms and
  the pre-lock route's rejection is A6 evidence (see class 6 and the A6 determination).

### 3. Idiomaticity (quality) — PASS

The file reads like the locked fixture and the accepted same-posture artifacts: lowerCamelCase
`poolLogic`/`compiledValidator` (KRD-11); the four-part skeleton in fixture order with the
fixture's own three sentinel comments reproduced in kind (KRD-03; artifact :161, :202-205,
:211); datum fields in true source order; the datum-module banner with "declared for
datum-shape fidelity only" matching the adjudicated CU-019/CU-103/CU-144 convention
(artifact :131-142); obligations-in-prose inside the lambda matching the accepted
CU-110/CU-128 shapes; lane id `w7-cu-0082-karda` (KRD-19(2) unit-based form, matches
coverage.jsonl line 684) and reviewer `queued (…)` — correct for a first-round artifact per
KRD-19(1) and the ask. No non-idiomatic-but-legal constructs found. F-1 is an accuracy slip
inside an otherwise idiomatic banner, not an idiom break.

### 4. Honesty (blocking) — PASS

Every testable claim audited this session; nothing overstated, nothing missing, nothing
fabricated:

- Both sha256 pins re-verified (check 1). Parse-gate data reproduced byte-identically
  (check 7) and independently corroborated by the controller's coverage row (parse_exit 1,
  same diagnostic, gate_verdict OK).
- LIMITATIONS karda (:70-89) gap entries verified one-for-one against the source and helper
  modules (see class 1); the lane-uncertainty claims corroborated: `.corpus-provenance.json`
  really has `"license_files": []` and the same pinned commit_sha (read this session);
  aiken.toml:5 declares `license = "Apache-2.0"` (in-repo corroboration of the ruled value);
  the purpose claim "read directly from pool.ak:20 (spend arm; the file has no other
  purpose)" — true (pool.ak has exactly one validator, one spend arm, one else arm);
  "the source helper returns the raw Finite t with the inclusivity flag ignored
  (utils.ak:135-148)" — true (only `bound_type` is matched); "no KRD-16 strictness choice
  arises" — true (KRD-16 pins helper→comparison mappings; with no upper-bound view at all,
  there is no spelling to choose, and the CU-006 End-fence precedent was verified in that
  unit's LIMITATIONS karda section: "needs a finite upper-bound validity projection; only
  tx[`validity;`from] is a documented checked view").
- Net acceptance relation stated in the correct direction and true (empty acceptance set ⊆
  source's set; liveness loss only).
- "No signer check exists anywhere in the source" (artifact :115-117) — verified true.
- The W7 license disclosure is honest and complete: header records Apache-2.0; LIMITATIONS
  karda discloses the empty corpus license record, the user-ruling promotion of 2026-09-30,
  and that the value is recorded as given, not independently verified upstream by the lane;
  W7-makeup-selection.md:46 confirms the row's ruled situation "in-repo Apache-2.0";
  aiken.toml independently corroborates the value. Judged as disclosure per the ask.
- F-1 is a prose-formula imprecision whose substantive claims are correct — under this
  campaign's calibrated bar (CU-059 w7-r1) it is not an overstated fidelity claim, a missing
  limitation, or fake verification data, so it does not trigger the class-4 REJECT path.

### 5. License/provenance (blocking) — PASS

The artifact header carries all twelve fields with verified values (artifact :1-12):
unit-id CU-082-wingriders-parsing-comparison; corpus-row CC-0082 (catalogue
contract_catalogue.csv:83 "WingRiders parsing comparison", category "Data parsing /
cross-language benchmark" — matches the ask's row); repo WingRiders/parsing-education; pin
017b4c25a9ddf97cc21518fe96fd2b0b5b694a6f (matches .corpus-provenance.json commit_sha); path
aiken/validators/pool.ak; source sha256 a3e4fc3d…353dd (verified); license Apache-2.0 (user
ruling 2026-09-30, disclosed; corroborated by aiken.toml:5); purpose spending; base commit
2c2700dcc… (verified real); date 2026-09-30 (the wave date, as the ask directs); lane
w7-cu-0082-karda (matches coverage.jsonl:684); reviewer `queued (a senior review is pending;
you never self-accept)` — correct for a first-round artifact per the ask (queued-plus-
reviewer-id is only for artifacts already through an earlier round). SOURCE.md karda section
matches the artifact (path, purpose, provenance verified). No GPL/AGPL source involved
(Apache-2.0 ruling recorded verbatim).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md karda entry (:35-40) records the mechanical gate: command `dune exec karda --
check <artifact>` executed via `_build/install/default/bin/karda`, exit 1, mechanical state
parse-rejected-route-prelock, first diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`. Reproduced this session with the exact command the ask
names (check 7): same single diagnostic line, exit 1. The locked fixture itself rejects
identically under the same binary (check 8), confirming the failure is the pre-lock route
rejecting the sanctioned locked surface (line 1 column 1 is the `/` comment) — A6 evidence,
not a defect. Coverage row 684 records the controller gate (parse_exit 1, same diagnostic,
gate_verdict OK, date 2026-09-30).

## A6 determination

**a6_confirmed: true.** (a) Every locked-surface form the artifact uses is sanctioned by the
locked fixture (byte-shapes compared this session), the style guide (KRD-01..KRD-19), and
the Phase 8 authority as quoted in the style guide (LD-K3 combinator contract, frozen
extension list, 0b/1b semantics); the constant-`0b` reject-all is the KRD-17 rung-(b)
posture adjudicated accepted in CU-110 w4-r2, and the named-but-unbuilt PoolDatumV1 module
is the adjudicated CU-019 convention. (b) The parse failure is reproduced and logged
(VERIFICATION.md + checks 7-8). The route must not be pleased by rewriting into pre-lock
spelling (HARNESS.md §Surface-baseline caveat; style-guide verification note).

## Findings

All findings are non-blocking accuracy/reconciliation notes; none triggers REVISE or REJECT.

- **F-1 (accuracy, non-blocking):** artifact :47-50 misstates the share_class_asset_name
  formula — two extra `sha3_256` wrappings vs the code at utils.ak:161-170 (asset_class_hash
  is the plain hash concat, only the outer concat is hashed). The cited region, the
  inexpressibility gap, and the no-rule-stated posture are all correct; no acceptance
  semantics affected. Exact correction spelled in class-1 rationale above; single occurrence.
- **F-2 (reconciliation, controller-owned):** the module name `PoolDatumV1` is now used for a
  third distinct datum shape across the corpus (CU-110: six fields tokenA…swapFee; CU-128:
  four fields coinA…swapFee; CU-082: five fields requestHash…bAssetName). The artifact
  discloses "the CU-110 sibling unit, same datum name" (:140-141); CU-006's karda lane
  avoided exactly this collision by choosing AuctionStateV1 over reusing a differently-shaped
  module name and flagged naming reconciliation to the controller. Named-but-unbuilt modules
  are the adjudicated convention (CU-110 w4-r2: eventual existence out of scope), so this is
  a controller naming-reconciliation item across units, not a per-cell defect.
- **F-3 (reconciliation, controller-owned per the ask):** unit-level posture divergence — the
  unit's pascard cell is documented fail-open (bare accept, PAS-19(c)) while karda (this
  cell), cabol, adabasic and cardalog fail closed. The cabol section of LIMITATIONS already
  flags this for controller reconciliation. Not a per-cell defect per the ask.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact> <corpus source>` → artifact
   e3f4b5232b85602bf780a72e05fdbf96f6e1f5406e4ec4886a39ad16e266d002 (matches ask and
   coverage.jsonl:684), source a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd
   (matches ask). PASS.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → ad279f33bf5d…
   (matches style-guide pin). PASS.
3. `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   → 454ed2ab…f9bf4 (matches style-guide pin); `git rev-parse --verify
   2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. PASS.
4. Read IN FULL: pool.ak (239 lines), types.ak (104), utils.ak (172), constants.ak (6),
   the artifact (213), the locked fixture (16), sections/karda.md (338), the unit's
   SOURCE.md/LIMITATIONS.md/VERIFICATION.md, CU-110 and CU-128 karda artifacts (precedent
   shapes), CU-110 w4-r2 review, CU-059 w7-r1 review (calibration), CU-006 LIMITATIONS
   karda section (End-fence precedent). Every source-line citation in the artifact header and
   LIMITATIONS karda was checked against these reads; all exact except F-1. PASS.
5. `LC_ALL=C grep -c '[^ -~]' <artifact>` → 0 (ASCII-clean; KRD-13). PASS.
6. Tab count via `grep -c "$(printf '\t')" <artifact>` → 0. PASS.
7. `_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.karda`
   → stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character`, **exit 1**
   — matches VERIFICATION.md karda byte-for-byte (exit, state, first diagnostic). PASS.
8. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → identical diagnostic, exit 1 — route baseline rejects the locked fixture the same way;
   the artifact's rejection is the sanctioned-surface rejection (A6). PASS.
9. License/provenance corroboration: `.corpus-provenance.json` (repo GH-0106, same commit
   pin, `"license_files": []`), `aiken.toml:5` `license = "Apache-2.0"`, catalogue row
   CC-0082 at contract_catalogue.csv:83, W7-makeup-selection.md:46 ("in-repo Apache-2.0").
   PASS.
10. Coverage row (read-only): coverage.jsonl line 684 — CU-082 karda, same sha256, lane
    w7-cu-0082-karda, parse_exit 1, parse_state parse-rejected-route-prelock, same
    diagnostic, review "queued (W7 r1)", state authored-pending-review. Consistent with
    everything I reproduced. PASS.

## What I did NOT check

- No dune build / make was run (forbidden by the ask); the karda binary pre-existed at
  `_build/install/default/bin/karda`. I did not verify the binary was built at the campaign
  base commit — only that its behavior matches the recorded baseline on both the artifact and
  the locked fixture (checks 7-8).
- The other four languages of this unit (cabol/pascard/adabasic/cardalog) — out of scope;
  cross-language posture reconciliation is the controller's (F-3). The pascard controller
  r1-gate note in VERIFICATION.md concerns the pascard artifact only.
- The four sibling .clog/.abas artifacts' internal claims — only the karda cell is under
  review; the unit-level companions were read for the karda section's claims.
- README.md:70 (deadline corroboration cited by the cabol/pascard LIMITATIONS sections) —
  the karda section makes no README claim, so there was nothing to audit for this cell.
- Whether the PoolDatumV1 module will eventually exist in the installed module set, and the
  PoolDatumV1 same-name/different-shape situation across CU-110/CU-128/CU-082 — adjudicated
  convention / controller reconciliation (F-2).
- No static type-check of the policy — impossible at the base commit (adapter modules
  unauthored; route pre-lock); rests on the LD-K3 type contract per the CU-110 w4-r2
  adjudication.
- The W7 wave-level license-ruling process itself — the ask directs the reviewer to judge
  the disclosure, not the underlying license question (settled by the user on 2026-09-30).
- Aiken's compiled CBOR encoding of PoolDatum (record vs constructor encoding) — the
  artifact claims datum-shape fidelity only, with spellings module-owned and gaps recorded;
  no stronger claim to audit.
- SOURCE.md's wave-level "5/5 provenance_ok" framing — controller-assembled; I verified only
  the karda slice (hashes, header fields, purpose, license, catalogue row, coverage row).
