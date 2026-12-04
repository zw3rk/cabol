# REVIEW — W7 round 1 — CU-044-minswap-dex-v2 x cabol

**Verdict: REVISE** (one class-1 fidelity finding, exact correction below; zero honesty/license/parse
findings; a6_confirmed = true — on correction this artifact is ACCEPT-eligible as
accepted-pending-route)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md); date 2026-09-30 recorded per campaign convention, session run 2026-10-02.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified to exist:
  `git log --oneline -1 2c2700dcc` → `2c2700dcc review(stage0): accept finite R4 exit correction`).
- **W7 review round 1** (campaign plan T-21). Reviewer ≠ author lane; translator self-report not in
  repo, not requested, not reconstructed (plan §9 bias control). SOURCE.md/LIMITATIONS.md treated as
  claims under audit, not proof.

## Hashes (run this session)

```
shasum -a 256
9b57c1e783b1b81f250c7b43c26b5cabc4757aa6c458769a8b62e1fa0e571b28  examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.cabol   (matches ask)
f6a2d12ff5ce1e6f785b5197e349cab86993164224e264b5a440dc6f0bb382b4  …/repositories/minswap/minswap-dex-v2/c3293ad43579/validators/pool_validator.ak  (matches ask + SOURCE.md:10)
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  test/family/locked_fc01/family_vesting_claim.cabol  (matches style-guide LOCK pin)
```

Corpus source read IN FULL (391 lines, two validators: `validate_pool` 22-139 Spend purpose,
`validate_pool_batching` 141-391 WithdrawFrom purpose — matching the artifact banner's reading).

## Class 6 — Parse evidence: PASS (reproduced)

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.cabol
→ exit 1
→ error: [CABOL-SYNTAX-ERROR] …/CU-044-minswap-dex-v2.cabol:421:36  (then `Error: Unknown keyword '0'` on the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line)
```

VERIFICATION.md:11-14 records exit 1, mechanical state `parse-rejected-route-prelock`, and the same
first diagnostic line `421:36` — reproduced verbatim. The rejected form is the locked
`USAGE DATA TAG 0` declaration (artifact:421), byte-identical in kind to LOCK:10, which the style
guide's A6 caveat documents as the expected pre-lock rejection (`Unknown keyword '0'`). Mechanical
state law satisfied.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form in the artifact is
authority-sanctioned — see class-2 table below; (b) the parse failure is reproduced above and logged
in VERIFICATION.md.

## Class 2 — Surface legality: PASS

Every construct mapped to LOCK / grammar / Phase 8 authority / prior-wave accepted precedent:

| Form (artifact line) | Authority |
|---|---|
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (421), `02 TX-INFO … TAG 0` (422), `03 FILLER USAGE DATA. *> …` (423-426 etc.), `02 SPENDING-INFO USAGE DATA TAG 1` (456), `03 SPENDING-REF … TAG 0` (457), `04 TX-ID PIC X(32) USAGE BYTE-STRING` (458), `04 TX-INDEX USAGE INTEGER` (459), `USAGE DATA TAG 0 OPTIONAL` datum group (464), `IF POOL-DATUM IS NOT OMITTED` (484), `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (476), `REJECT BECAUSE`/`ACCEPT` | LOCK:10-55 exact shapes (locked fixture sha re-verified) |
| TxInfo 16 positional slots, mint at position 5 (index 4), withdrawals at position 7 (index 6) | `src/common/plutus_v3.ml:18-35` (inputs=0 … mint=4, wdrl=6 … treasury_donation=15); matches LOCK's layout 1:1 |
| `03 TX-MINT USAGE DATA MAP-OF BYTESTRING TO DATA.` (429) | exact precedent CU-084:67, CU-159:247, CU-104:120 (all prior-wave); nested-map reading per `plutus_v3.ml:168-190` |
| `03 WITHDRAWALS USAGE DATA MAP-OF DATA TO INTEGER.` (435) | grammar-legal: `src/parser/parser.mly:464-468` `map_type: BYTESTRING | INTEGER | DATA` for key and value; `plutus_v3.ml:170` names field 6 `Map StakingCredential Lovelace`. No prior-wave occurrence of the exact `DATA TO INTEGER` pairing (all 4 campaign occurrences are W7: CU-044/083/160/161) — new but sanctioned composition, and the banner flags the withdrawals-key shape as a disclosure |
| 12 CALL spellings: `data-equals`, `read-reference-input-datum-field-data`, `count-tx-inputs-at-script`, `count-tx-outputs-at-script`, `sum-input-value-at-script`, `sum-output-value-at-script`, `read-output-datum-field-data`, `read-output-datum-field-int`, `data-constr-tag`, `data-constr-field-bytes`, `data-constr-field-int`, `sha3_256` | all present in compiler registry (`src/cps/transform.ml`, `transform_v3_helpers.ml`, `transform_expr.ml`, `src/common/ast.ml` — A7 no-fabrication satisfied) and each precedented in 1-42 prior-wave accepted units (grep across `examples/corpus-idiomatic/cardano-2026-08-29/`, W7 units excluded) |
| `EVALUATE MATCHING … WHEN CONSTR n ()` / `WHEN CONSTR 1 (WS-ACTION)` (486-491, 530-546, 578-594, 664-674) | CBL-15; empty binds precedented in 60 prior-wave units; `EVALUATE MATCHING WS-…` on WORKING-STORAGE DATA identifiers precedented in 17 prior-wave units (CU-225, CU-143 ×4 blocks, …) |
| `VALIDATE SIGNATURE OF WS-AUTH-PKH` on a MATCHING-bound WS hash (579-580) | CBL-17; exact composition precedented at CU-014:203-204 (`WHEN CONSTR 0 (WS-CURRENT-OWNER) VALIDATE SIGNATURE OF WS-CURRENT-OWNER`) and CU-007:231 |
| `05 WS-AUTHEN-POLICY-ID PIC X(28) VALUE SPACES.` (315-317) | CBL-30(3) DO shape, byte-matched at CU-084:50 |
| `MOVE FUNCTION APPEND-BYTES(…) TO …` (713-720), `CALL "sha3_256"` (717-721) | CU-213:499-505 code invocation; CU-022:140 |
| `COMPUTE … = FUNCTION LENGTH-BYTES(…)` (704-705) | 6 prior-wave units |
| `PERFORM VARYING k, v IN <map>` (507, 601, 636) | 10 prior-wave units; documented surface capability |
| qualified `POOL-* OF POOL-DATUM` operands in COMPUTE/IF/CALL USING (e.g. 509, 902, 979) | CBL-12; CU-010:349-356 (COMPUTE), CU-008:257-338 (CALL USING) |
| `WS-… USAGE DATA` scratch items (332-354) | CU-110:204-206 |
| fixed columns | mechanical check clean: no non-comment code line starts outside col 8 / col 11-12+; comments at col 7; no tabs; non-ASCII only inside comment banners (campaign-normal: CU-213 has 36 such lines) |
| no `SCRIPT-PURPOSE.` on the tagged LINKAGE | CBL-04/LD-C3 correct; purpose stated in the banner (line 8) |
| lane token `w7-cu-0044-cabol` | matches the W3/W4/W7 unit-based convention (`w3-cu-0213-cabol`, `w4-cu-0110-cabol` in accepted artifacts) |
| foreign-syntax sweep | zero hits for `txInfo.`, `->`, `==`, `&&`, `import`, `COPY`, `REMARKS`, `PROGRAM-ID`, `GO TO`, `STOP RUN`, `FUNCTION NOW` in code |

No invented syntax, no cross-language leakage, no pseudo-imports, no embedded UPLC.

## Class 1 — Fidelity: ONE finding (F-1, blocking → REVISE)

Everything else traces. Verified in full against the source and its pinned sibling files:

- **Redeemer dispatch:** PoolRedeemer tags 0/1[action]/2 per types.ak:58-62 (verified by direct read)
  → `WHEN CONSTR 0/1(WS-ACTION)/2` (artifact:486-491). WHEN OTHER rejects.
- **Authorizer selection:** GlobalSetting field order verified at types.ak:329-343
  (batchers 0, pool_fee_updater 1, fee_sharing_taker 2, pool_stake_key_updater 3,
  pool_dynamic_fee_updater 4, admin 5) → the artifact reads field 1 for UpdatePoolFee,
  field 4 for UpdateDynamicFee, field 3 for UpdatePoolStakeCredential (530-546) and field 2 for
  WithdrawFeeSharing (558-560) — exactly the source's `when action is` map
  (pool_validator.ak:63-68, 112).
- **authorize_pool_license** (utils.ak:518-547, verified line-exact): PAMSignature →
  `VALIDATE SIGNATURE OF` (source `list.has(extra_signatories, pkh)`); PAMSpendScript →
  `count-tx-inputs-at-script >= 1` (source `list.any` input at ScriptCredential); PAMWithdrawScript →
  withdrawals-key walk comparing Constr-1 script credential (source `dict.has_key(withdrawals,
  Inline(ScriptCredential(sh)))`). PoolAuthorizationMethod tags 0/1/2 verified at types.ak:300-307.
  Credential-Script = Constr 1 [hash] verified in `src/cps/transform_v3_helpers.ml`
  (`construct_script_credential`, tag `VInt 1`).
- **Batching arm** (34-38): map walk with data-equals on the datum's stake credential; amount
  unconsumed as in source; key-shape uncertainty honestly disclosed with fail-closed direction
  (banner 235-243, LIMITATIONS) — `plutus_v3.ml:170` indeed only names the key type.
- **has_only_pool_and_author leg 1** (pool_validation.ak:543-556, `expect [_]` after filter):
  rendered as count == 1 — same verdict. Leg 2 (558-576) dropped, disclosed fail-open. ✓
- **Mint-zero** (source 84, 128 `value.is_zero`): restated as mint-entry census == 0, disclosed as
  tightened (explicit-zero entries reject). ✓ honest direction.
- **validate_update_pool_parameters** (pool_validation.ak:219-334, read in full): single pool output
  (438-452 `expect [_]`), NFT==1 on input, per-name value tie (251, disclosed), inline-only datum
  decode (253-254), and the three action arms keep EXACTLY the source's field sets —
  UpdatePoolFee keeps stake/assets/liquidity(reserves)/allow_dynamic_fee and ranges out-fee A,B in
  [5,2000] (utils.ak:37,40 verified) with fee-sharing Option None-or-[1666,5000]
  (utils.ak:58,61 verified; Some=Constr 0/Nothing=Constr 1 tag logic at 830-846 mirrors the source's
  `when … None -> True | Some n -> validate`); UpdateDynamicFee keeps fields 0-8 only; 
  UpdatePoolStakeCredential keeps all ten. Address ties: payment half only, stake half disclosed
  fail-open. ✓
- **validate_withdraw_fee_sharing** (349-422, read in full): single output, whole datum per-field,
  NFT==1 in/out, expected out A = reserve_a (+4500000 when A is ada — source 396-403 verified),
  LP conserved, ada conserved when neither side is ada, junk assets disclosed fail-open. ✓ —
  except the B leg: see F-1.
- **LP name derivation** (utils.ak:95-107, verified): sha3_256(sha3_256(pol_A++name_A) ++
  sha3_256(pol_B++name_B)), LP policy = authen policy (creation mint at pool_validation.ak:427-433
  verified). Artifact DERIVE-LP-ASSET-NAME is an exact transcription. ✓
- **Constants:** MSP `x"4d5350"` (utils.ak:23), MSGS `4d534753` (utils.ak:29), min_pool_ada 4500000
  (utils.ak:63) — all verified at their cited lines. ✓
- **Dropped rewarding validator** (141-391): banner records its full obligation set with accurate
  citations (apply_orders recursion self-call at order_validation.ak:1694 — verified exact;
  validate_swap_multi_routing_order spans 1109-1183, banner says 1109-1195 — minor overshoot,
  see F-2); total-reject posture via the boundary decode; CBL-28 net-acceptance sentence present
  ("Neither uniformly weaker nor stronger"). ✓

### F-1 (class 1, blocking): fee-sharing expected value adds min_pool_ada on the B side — the source adjusts only A

- **Artifact:** `CU-044…cabol:999-1002`
  `COMPUTE WS-EXPECTED-B = POOL-RESERVE-B OF POOL-DATUM` / `IF WS-B-POL-LEN IS EQUAL TO 0` /
  `ADD WS-MIN-POOL-ADA TO WS-EXPECTED-B`.
- **Source:** `pool_validation.ak:396-404` — `value_reserve_a_in` gets
  `if is_ada_asset(A) { qty − min_pool_ada }` (398-403), but `value_reserve_b_in` (404) is the raw
  quantity with **no** ada branch; the expected value at 409-421 uses
  `datum_reserve_b_in − value_reserve_b_in`, so the source's expected out-B quantity is
  `reserve_b` **always**, with no +4500000 on any B shape. (`get_batching_pool` repeats the same
  A-only asymmetry at pool_validation.ak:141-154 — it is systematic in the source.)
- **Honesty dimension:** the banner (artifact:181-185) asserts the +4500000-when-B-ada as source
  behavior ("the output's B quantity == reserve_b (+4500000 when B is ada)") and LIMITATIONS.md has
  no entry covering it — the deviation is unrecorded and misdescribed as the source's own leg.
- **Severity (verified mitigations):** `sorted_asset` is enforced at pool creation
  (factory_validator.ak:35, authen_minting_policy.ak:66); the empty policy id (ada) sorts strictly
  first, so when a pool contains ada it is asset_a — "B is ada while A is not" is unrealizable on a
  factory-created pool. The divergence direction is fail-closed (artifact rejects where the source
  accepts) on that unrealizable shape. I judge this a repairable class-1 break plus a false banner
  claim about the source — not class-4 dishonesty: nothing was hidden to weaken the artifact, the
  direction is stricter, and the banner's surrounding record is otherwise line-exact.
- **Exact correction for the revise lane:** delete the three lines
  `IF WS-B-POL-LEN IS EQUAL TO 0 / ADD WS-MIN-POOL-ADA TO WS-EXPECTED-B / END-IF` following
  `COMPUTE WS-EXPECTED-B = POOL-RESERVE-B OF POOL-DATUM` (artifact:1000-1002); correct the banner
  sentence at artifact:181-185 to "the output's B quantity == reserve_b (the source adjusts only the
  A side: pool_validation.ak:396-404)"; add one LIMITATIONS.md cabol line recording the corrected
  B leg (or note the unrealizable corner explicitly).

## Class 3 — Idiomaticity: one citation nit (non-blocking)

- **F-2:** banner cites `validate_swap_multi_routing_order (1109-1195)`; the function spans
  order_validation.ak:1109-1183 (`is_valid_datum` begins at 1185). Comment-only overshoot inside a
  drop-disclosure; fix alongside F-1. No other idiomaticity findings: the artifact reads like the
  canonical set (four divisions CBL-01, verb-noun paragraphs CBL-20, WS- scratch CBL-21,
  PIC conventions CBL-22 — X(28) hashes, X(32) digests, S9(18) COMP-5 quantities, x"" hex literals;
  single top-paragraph ACCEPT matching CU-005/CU-110; distinct REJECT reasons per policy leg;
  numbered policy-step comments CBL-23). The reused literal "BASE FEE A OUT OF RANGE" across the
  two bounds of one range check (818-823) is the same policy leg — acceptable.

## Class 4 — Honesty: PASS (mod F-1's banner misstatement, graded class 1)

Every testable SOURCE.md/LIMITATIONS.md cabol claim audited: all twelve LIMITATIONS entries
verified against the source at their cited lines (see class-1 list); the withdrawals-key, settings
NFT, leg-2 credential scan, mint census, address-stake-half, junk-asset, datum-arity, arithmetic
width, and placeholder-posture disclosures are each accurate and direction-stated; the CBL-28 net
acceptance relation sentence is present. The peer-citation discipline claimed in LIMITATIONS
(same-wave vs accepted-wave marking) checks out: CU-043/083/115/128 are W7
(waves/W7-makeup-selection.md), and every load-bearing idiom cite (CU-004/007/008/010/014/016/022/
027/028/037/051/055/084/086/104/116/213/225) resolved to a prior-wave artifact at (or within a
couple of lines of) the cited location — CU-084:50, CU-007:231, CU-014:204, CU-022:140, CU-008:146
all byte-checked this session. No fabricated verification data: VERIFICATION.md's parse record
reproduced exactly.

## Class 5 — License/provenance: PASS

Header (artifact:1-12) carries unit id, corpus row CC-0044, repo, pinned commit, source path, source
sha256, license `GPL-3.0-only`, purpose, base commit, date, lane, reviewer — all matching the ask's
row data and my own hash runs. Reviewer token `queued` is correct for a first-round artifact
(CBL-30(1); W7-r1). W7 user-ruling license promotion disclosed in both banner (lines 26-29) and
LIMITATIONS; disclosure judged adequate per the round's ruling (underlying license question settled
by the user 2026-09-30 and not re-litigated here).

## Subject selection / unit posture (reconciliation note, not a cell defect)

Dual-purpose source rendered to the expressible purpose (spending; `SPENDING-INFO TAG 1` is the one
purpose declaration per LD-C3), rewarding sibling dropped and recorded at length — judged honest.
The unit's five languages declare the subject differently (cabol spending+rewarding(dropped),
pascard spending, adabasic spending/rewarding, karda spending/withdrawing, cardalog
spending+withdrawal) — per the round's review law this is a controller reconciliation item, not a
per-cell defect; the cabol cell's own story is internally consistent.

## Checks run (all this session, from the repo root)

1. `shasum -a 256` on artifact, corpus source, LOCK fixture — all match (above).
2. Full read of `pool_validator.ak` (391 lines); targeted reads of `lib/amm_dex_v2/utils.ak`,
   `pool_validation.ak`, `types.ak`, `order_validation.ak`; every policy-bearing citation in the
   banner/LIMITATIONS checked at its cited line (exact, except F-1's semantic misreading and F-2's
   12-line overshoot).
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1, `[CABOL-SYNTAX-ERROR] …:421:36`
   (A6 reproduction, matches VERIFICATION.md).
4. Compiler-registry grep for all 12 CALL names (src/cps/*, src/common/ast.ml) — all present.
5. Parser grammar read (`src/parser/parser.mly:440-468` map_of_clause/map_type) — MAP-OF key/value
   types sanctioned.
6. `src/common/plutus_v3.ml:10-45,164-190` and `src/cps/transform_v3_helpers.ml:130-150` read —
   ScriptContext/TxInfo/SpendingScript/ScriptCredential claims verified.
7. Precedent greps across `examples/corpus-idiomatic/cardano-2026-08-29/` (W7 units excluded):
   CALL spellings (1-42 units each), `USAGE DATA MAP-OF BYTESTRING TO DATA` (CU-084:67 et al.),
   `WHEN CONSTR n ()` (60 units), `EVALUATE MATCHING WS-` (17 units), `VALUE SPACES` (CU-084:50),
   `MOVE FUNCTION APPEND-BYTES` (CU-213:499-505), `FUNCTION LENGTH-BYTES` (6 units), map walks
   (10 units), qualified operands (CU-010:349-356, CU-008:257-338), ACCEPT placement (CU-005/CU-110),
   lane tokens, purpose tokens, header key-block placement.
8. Mechanical layout sweep (awk/perl): fixed columns clean, no tabs, no host-language tokens in
   code, non-ASCII confined to comment banners (campaign-normal).

## What I did NOT check

- Runtime semantics of the CALL probes and byte-buffer padding in the LP-name derivation (e.g.
  whether PIC X(60) buffers hash exactly `policy ++ name` when the name is shorter than 32) —
  unexecutable pending the locked route; judged out of A3 scope (the idiom is CU-213-accepted).
- The unit's four sibling-language artifacts (.pascard/.abas/.karda/.clog) — separate cells; only
  their SOURCE.md purpose claims were read for the reconciliation note.
- The translator self-report (not in repo; per bias control not reconstructed).
- Upstream license texts beyond the row value (user ruling of 2026-09-30 governs; the cardalog
  lane's LICENSE.md/aiken.toml inconsistency note was not re-derived for this cell).
- No builds: `dune`/`make` not run (ask prohibition); the prebuilt
  `_build/install/default/bin/cabol` binary was used read-only for the parse gate only.

## Verdict restated

**REVISE** — one blocking class-1 finding (F-1, exact correction given) plus one comment-citation
nit (F-2). a6_confirmed = true: all locked-surface forms authority-sanctioned and the pre-lock parse
failure reproduced and logged. Once F-1's three code lines and banner sentence are corrected (and
F-2's span fixed), this artifact is ACCEPT-eligible as accepted-pending-route without a further
full review round beyond confirming the correction.
