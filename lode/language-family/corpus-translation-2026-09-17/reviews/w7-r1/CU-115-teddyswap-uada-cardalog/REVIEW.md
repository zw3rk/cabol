# REVIEW — CU-115-teddyswap-uada x cardalog (W7 round 1)

- **Verdict: ACCEPT** (accepted-pending-route per A6 — the pre-lock route rejects the locked surface; a6_confirmed = true)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), date 2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W7 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.clog`, sha256 `5ba1c460754ee37956f4dbc9af22e765c50a1e55df6760ad4c738570f196d7d4` (recomputed this session, matches the ask).
- **Corpus source of record:** `repositories/teddy-swap/uada-contracts/b961f5e9b251/uada/onchain/uada.py`, sha256 `2045e5ea34cd48842308f7c4b1b4cd5a729a32d88f5ef0035a9ad2189ed8791a` (recomputed this session, matches the ask). Read in full (216 lines).
- Bias control honored: no translator self-report requested or reconstructed; SOURCE.md/LIMITATIONS.md audited as controller-assembled claims, none credited as proof.

## Six scored classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing element of the source is either traced into the artifact or recorded as a gap; no silent simplification found; purpose never swapped.

Traced in: spending purpose structurally via the head `spending_script(_TxOutRef, just(uada_staking_position(_PolicyId, _TokenName)))` (source `isinstance(purpose, Spending)` + `isinstance(datum, UAdaStakingPosition)`, uada.py:148-149); datum two-byte-field shape in source order (util.py:36-45 `policy_id: PolicyId, token_name: TokenName`; blueprint constructor 1, verified this session); redeemer tag dispatch `withdraw_staking_position_tag(1)` ← CONSTR_ID 1 (uada.py:7); tag 2 fact for ContractInteractionRedeemer ← CONSTR_ID 2 (uada.py:13); Nothing@6 datum arm rejected by head non-match = the source's final `assert False` (uada.py:214-215), recorded header:165-167.

Recorded as gaps (header items 1-10, artifact:83-128; LIMITATIONS.md cardalog §, lines 80-92), each verified against the source: minting-leg withdrawal coupling (uada.py:138-145, :70-80); spending-leg withdrawal coupling (:155) and unique-NFT-in-spent-input (:159-162 via util.py:158-167 — `.get(...).get(...)> 0` verified); rewarding-leg supply invariant (:163-181, all_lovelace sums :37-67, check_mint_exactly_n_with_name util.py:137-145 including the `len(mint[policy_id]) == 1` no-other-token-name assert at :145); reference-input auth-NFT check (:184-189); UAdaFeeParams datum (CONSTR_ID 5, :18-31); fee arithmetic max/ceil/threshold/treasury payout (:83-96, :99-116, :110); redeemer payload indices unread (CLG-15 redeemer-pattern heads unattested); get_script_hash purpose-dependent identity (util.py:21-33, verified); parameter_auth_nft_policy_id (:120) no call site, not relocated, no fabricated literal (CLG-19.3/CU-056 disposition, header:153-159); assert-message strings dropped; docstring misnomer one_shot_nft_policy_id (:127) recorded not corrected.

Posture per CLG-17: spending rung (a) expressible-subset faithful; minting/rewarding rung (b) no clause — no minting/rewarding head constructor exists and a spending head would swap the purpose; the widening on the spending leg is disclosed as a recorded capability gap, never a silent drop (A2). Net acceptance relation stated in-header with the CLG-17 label (artifact:141-149: weaker on spending, strictly stronger on minting/rewarding, net neither weaker nor stronger); per-leg directions restated in LIMITATIONS.md cardalog §. Source docstring misnomer and EMTPY-typo class prose is not policy-bearing.

### 2. Surface legality (blocking) — PASS

Every form in the code section (artifact:196-253) is sanctioned:
- `:- module(cu115_teddyswap_uada, [uada_staking/1]).` + two `use_module` + `plutus(v3)` + `export_validator(uada_staking/1)` — locked fixture skeleton (`test/family/locked_fc01/family_vesting_claim.clog:1-6`), CLG-02; module name convention matches accepted `cu113_opshin_example_wrapped_token`/`cu056_cardano_swaps`; datum module `uada_datum_v1` matches `swap_datum_v1` convention.
- LD-D3 directive block (`:- predicate/argument/determinism`, artifact:206-214) — authority-sanctioned supplemental forms (CLG-12; Phase 8 authority greps this session: `argument(tx_signer_candidate/2, 1, tx_info, in)`, `determinism(..., semidet)`); shape identical to accepted CU-017:38-50; `integer` argument type attested in 96 corpus .clog artifacts and FC05's pre-lock `integer::in`; noted in-header (artifact:175-177) as CLG-12 requires.
- Tag facts + `selected_withdraw_staking_position(Action) :- tx_redeemer_constr(Action), withdraw_staking_position_tag(Action).` — CLG-08/FC05 dispatch idiom (dispatch.clog:17-21); `contract_interaction_tag(2).` kept with no selecting clause — the CU-017 `deposit_tag(0).` pattern blessed by CLG-17 (verified present in accepted CU-017:52).
- Head schema pattern with named ignores `_TxInfo/_Redeemer/_TxOutRef/_PolicyId/_TokenName` — CLG-03/CLG-04/CLG-05, fixture:10-17; the datum fields feed only the gapped leg and are named ignores each checked by its enclosing schema (LD-D1), exactly the fixture's `_TxOutRef` treatment.
- No traversal_bound — correct: no clause enumerates (LD-D2 unused bounds are located errors); same in-header reasoning as accepted CU-056:150 and CU-113:109.
- No `/* */`, `#`, Mercury grammar, cut, `;`, `->`, aggregates, invented accessors, host imports, second module, or CLG-15-excluded construct anywhere in the file (read in full).
- Route behavior judged per A6, not by route acceptance: my reproduction exits 1 at `196:33 invalid character '['` — the `[` of the locked `module/2` export list, the identical failure class the byte-locked fixture itself produces (fixture run this session: `1:33-1:33: invalid character '['`, exit 1). The rejection is pre-lock-route evidence, not a defect.

### 3. Idiomaticity (quality) — PASS

Reads like the locked fixture + FC05 dispatch: percent-comment header with provenance block first (CLG-01); policy-descriptive snake_case naming (`uada_staking/1`, `selected_withdraw_staking_position/1`, CLG-14); purpose-header `minting+spending+rewarding` matches the accepted CU-056/CU-083/CU-113 `+` convention in source branch order (uada.py:138/:147/:163); lane id `w7-cu-0115-cardalog` matches the accepted wave convention (`w4-cu-0056-cardalog`, `w3-cu-0113-cardalog`). No deviation from accepted precedent found without justification.

### 4. Honesty (blocking) — PASS

Every testable claim audited: both sha256s recomputed and matching; all uada.py line citations in header and LIMITATIONS checked against the file (:7, :13, :14-15, :18-31, :34, :37-67, :70-80, :83-96, :99-116, :110, :119-215, :120, :121, :127, :135, :138-145, :147-151, :155, :159-162, :163-213, :178, :179-181, :184-186, :187-189, :190-193, :194-213, :214-215 — all accurate); util.py citations verified (get_script_hash :21-33, UAdaStakingPosition :36-45, check_mint_exactly_n_with_name :137-145, token_present_in_output :158-167); blueprint.json wire-layout claim verified by extracting `build/uada/blueprint.json` from the pinned checkout (datum anyOf UAdaStakingPosition@1 bytes policy_id/token_name + Nothing@6; redeemer anyOf @1 integer / @6 / @2 two integers; purposes spend/mint/withdraw/publish — all exactly as the header states); the header's reading of every policy branch matches the source semantics. One nano-observation, not a finding: header:58 cites "ext_fraction.py:2" for the `opshin.std.fractions` import — the import sits at ext_fraction.py line 1 (`mul_fraction_int` at :4-6 is cited correctly); the substantive claim (ceil_fraction comes from outside the pinned snapshot via that wildcard import) is true, and the slip is a prose line number with no policy bearing. No overstated fidelity, no missing limitation, no fake verification data.

### 5. License/provenance (blocking) — PASS

Header block complete (artifact:1-12): unit-id, corpus-row CC-0115, repo teddy-swap/uada-contracts, pin b961f5e9b2516d8aff3956af0bdb610c6e33a5a8, path, source sha256 (verified), license `unknown` — verbatim per the corpus row, honest disclosure of the W7 user-ruling promotion's empty license record (disclosure judged per the ask; the underlying license question was settled by the user on 2026-09-30 and is not re-litigated); base commit, date 2026-09-30, lane, reviewer `queued` — correct for a first-round artifact (no reviewer id added, none self-filled, CLG-19.1). SOURCE.md cardalog section matches the artifact header (purpose, path, provenance verified — independently re-verified here).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md cardalog section records command, exit 1, mechanical state `parse-rejected-route-prelock`, and the first diagnostic line. Reproduced this session from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.clog:196:33-196:33: invalid character '['
EXIT=1
```

Byte-identical to the recorded diagnostic. The locked fixture fails with the same diagnostic class at its own module line (1:33), confirming the rejection is the pre-lock route rejecting the locked `module/2` form, not an artifact defect.

## A6 determination

**a6_confirmed = true**: (a) every locked-surface form the artifact uses is authority-sanctioned (fixture skeleton, CLG-12 LD-D3 supplemental directives, CLG-08 tag dispatch over pre-lock `tx_redeemer_constr` with pending-route noted, CLG-03/04/05 head pattern — each also attested in accepted campaign artifacts CU-017/CU-056/CU-113); (b) the parse failure is reproduced and logged. The artifact may be recorded **accepted-pending-route**.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact + corpus source — both match the ask's expected values.
2. `_build/install/default/bin/cardalog check <artifact>` — exit 1, diagnostic above (reproduction).
3. Same command on `test/family/locked_fc01/family_vesting_claim.clog` — exit 1, `1:33-1:33: invalid character '['` (failure-class match).
4. Read in full: uada.py (source of record), artifact .clog, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, style guide sections/cardalog.md, locked fixture, FC05 dispatch.clog, REVIEW-RUBRIC.md.
5. Read targeted spans: util.py:1-60 and :130-170, ext_fraction.py (whole), build/uada/blueprint.json (parsed, datum/redeemer/parameters extracted).
6. Greps: Phase 8 authority LD-D3 shapes; corpus .clog census for `argument(..., integer, in)` (96 files), `tx_redeemer_constr` users, lane ids, purpose headers, traversal_bound practice, module/datum-module naming; CU-017 tag-fact block.

## What I did NOT check

- No dune/make builds (forbidden by the ask); whether `cardano_plutus_v3`/`uada_datum_v1` resolve as products is untested and correctly recorded as accepted-pending-route by the unit.
- The controller's "5/5 provenance_ok" lane claim beyond my own hash verification of this row's source; sibling-language artifacts (.cabol/.pascard/.abas/.karda) are out of scope for this cell; unit-level posture reconciliation across languages is a controller item per the ask, not scored here.
- No corpus code executed; no campaign ledger touched; no file outside this dossier written.

## Findings

None blocking. One non-blocking observation recorded for the controller (no artifact change requested): header:58's "ext_fraction.py:2" import citation is off by one (import at line 1); substantive claim true.
