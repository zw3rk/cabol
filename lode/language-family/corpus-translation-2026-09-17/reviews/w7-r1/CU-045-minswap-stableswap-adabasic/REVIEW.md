# Senior review — CU-045-minswap-stableswap × adabasic (W7 r1)

- **Verdict: ACCEPT** (accepted-pending-route — a6_confirmed true and the route rejects, per rubric §2 / A6)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  date of review 2026-09-30 recorded on the W7 wave's own clock (session date 2026-10-02).
- **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present in repo:
  `git log -1 2c2700dcc…` → "review(stage0): accept finite R4 exit correction").
- **Round:** W7 review round 1 (campaign plan T-21). First review round for this artifact —
  header `reviewer: queued` is therefore the correct spelling (ask, class 5).

## Artifact and hashes (verified this review)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.abas`
  - `shasum -a 256` → `8897e6df610661fda533008f5cbed7881accf3c1428f5db6709e08813903806b` — matches the ask exactly.
- Corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/minswap/minswap-stableswap/0f093d57f158/validators/pool_validator.ak`
  - `shasum -a 256` → `3ca2f971829a569cf4a938fb8ea999433083ba910cbfd957d1c1979a127715dc` — matches the expected pin; read in full (1198 lines).
  - Sibling `lib/stableswap/types.ak` and `lib/stableswap/pool_utils.ak` of the same pinned checkout were read to audit banner claims (not sha-pinned; used as citation ground only).

## Checks run (all executed in this review session)

1. `shasum -a 256` on artifact and source — both match (above).
2. Full read of `pool_validator.ak` (1198 lines) and full read of the artifact (185 lines).
3. Style authorities read: `sections/adabasic.md` (ABA-01..ABA-24),
   `test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matches style guide §evidence tier 1),
   `examples/family/contracts/FC01-vesting/adabasic/port.abas` (pre-lock contrast), accepted precedents
   CU-017 (`.abas`, pilot r2 ACCEPT) and CU-110 (`.abas`, W4 accepted — the PoolDatumV1/PoolState precedent
   the LIMITATIONS cites).
4. Parse gate reproduced from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.abas`
   → stdout `/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.abas:141:1: [ABAS-E2101] TARGET requires a dotted target name`,
   **exit=1** — byte-identical to the diagnostic recorded in `VERIFICATION.md` (§ adabasic) and in the
   controller's coverage entry. Line 141 of the artifact is `TARGET PlutusV3`.
5. A6 control: the same route on the locked fixture
   `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`, **exit=1** —
   the fixture itself fails identically at its own `TARGET PlutusV3` line, proving the artifact's
   rejection is the sanctioned-spelling/pre-lock-route mismatch, not an artifact defect.
6. Byte hygiene on the artifact: tab-count 0; CR bytes 0; trailing-whitespace lines 0; non-apostrophe
   comment markers (`*>`, `REM`, `{`, `//`, `%`) 0; max line 81 chars (line 6, the 64-hex sha256 header
   line — same shape as accepted precedents). Code-line inventory (lines 140–185, comments stripped)
   is exactly the 16 sanctioned statements listed under class 2 below.
7. Corpus row cross-check (read-only): `corpus-idiomatic/cardano-2026-08-29/units.jsonl` CC-0045 row —
   category "DeFi / exchange", license "GPL-3.0-only", source pin `validators/pool_validator.ak` @
   `0f093d57f158…` sha `3ca2f971…`, wave W7, note "user license ruling 2026-09-30 promotes this row".
   All header values match the row verbatim.
8. Ledger status cross-check (read-only): coverage entry for this cell — state `authored-pending-review`,
   review `queued (W7 r1)`, controller diagnostic identical to my reproduction. No ledger was written.

## Class 1 — Fidelity (blocking): PASS

The source (`pool_validator.ak`) is one parameterized validator: a `Spend(pool_ref)` purpose assertion
(:27), a `find_input` resolution (:28), and a total three-variant `PoolRedeemer` dispatch (:29-58) into
`validate_apply_pool` (:63-256), `validate_withdraw_admin_fee` (:259-352) and
`validate_update_amp_or_update_stake_credential` (:355-452), with the `apply_orders` engine (:454-616)
and the five order-step validators (:618-1161) over the `get_d/get_y/get_y_d` Newton math of
`pool_utils.ak` (verified: `pub fn get_d` :29 calling `do_d_converging(255, …)` :36).

The expressible shell is translated faithfully and nothing expressible was dropped:

- Purpose: `SPENDING CONTEXT Ctx` carries the `Spend` assertion (:27) — ABA-04/LD-A3 (wrong purpose
  rejects at the boundary). Header `purpose: spending` and SOURCE.md agree; single-purpose source,
  nothing swapped.
- Entry datum: `DIM PoolState AS PoolDatum = Ctx.Datum` mirrors the typed `datum: PoolDatum` entry
  (:21) — ABA-07/LD-A3 (missing/malformed datum rejects at the DIM). Schema note discloses the four
  fields Balances/TotalLiquidity/Amp/OrderHash, verified against `types.ak:45-50`.
- Redeemer dispatch: `SELECT CASE REDEEMER` with the three exact constructor names
  `ApplyPool`/`WithdrawAdminFee`/`UpdateAmpOrStakeCredential` (source :30/:41/:50; `types.ak:52-56`)
  plus `CASE ELSE` for the typed-decode failure shape.
- Every inexpressible leg is recorded in `LIMITATIONS.md` (§ adabasic) with source line citations I
  checked one by one: pool in/out continuity (:95-102, :107-116), datum decode inline-or-map
  (:118-128, :280-284, :386-390, :487-491), NFT quantity-1 (:140-143, :312-313, :414-415),
  check_pool_value (:1171-1189), amp/order_hash unchanged (:148-149, :420-422), license window with
  both bounds (:156-165 — banner directions `deadline >= end_valid_time_range` and
  `deadline <= start_valid_time_range + maximum_deadline_range` match :163-164 exactly), order-input
  credential filter (:166-178), index reordering/length/uniqueness (:184-209), mint equality
  (:240-255), dict.size==1 (:310, :412), admin-fee diff and exact withdrawal (:324-340), admin asset
  (:341-348, :442-448), no-mint (:350, :450), value balances unchanged (:441).
- No silent simplification and no fabricated literal: the artifact embeds no numbers, hashes or
  identities at all (ABA-16-conform), and the reject-all posture means no policy branch is inverted.
- PoolParams non-carriage is a recorded gap, not a drop: exactly the 10 fields of `types.ak:58-69`
  (verified: nft_asset, lp_asset, license_symbol, admin_asset, maximum_deadline_range, assets,
  multiples, fee, admin_fee, fee_denominator), with the ABA-24(3) datum-relocation trust-model
  reasoning stated (deploy-time constants must not move into the per-spend mutable datum).
- Stake-credential-change allowance (payment-only output filter :374-382) is covered by the recorded
  "no address/credential projection or comparison" gap citing :374-382; the case comment's
  "only amp may change" tracks the source's own datum comment :418-422.

## Class 2 — Surface legality (blocking): PASS

The complete code surface (comments stripped, lines 140–185) is exactly:

`CONTRACT FamilyMinswapStableSwap` / `TARGET PlutusV3` / `USES PoolDatumV1` / `VALIDATOR Pool` /
`    SPENDING CONTEXT Ctx` / `    DIM PoolState AS PoolDatum = Ctx.Datum` / `    SELECT CASE REDEEMER` /
`        CASE ApplyPool|WithdrawAdminFee|UpdateAmpOrStakeCredential|ELSE` each with one
`            REJECT "<message>"` / `    END SELECT` / `END VALIDATOR` / `END CONTRACT`.

Every form is sanctioned: CONTRACT/TARGET/USES/VALIDATOR/SPENDING CONTEXT/DIM…AS…=/END pairs are the
fixture's own spelling (`family_vesting_claim.abas:1-15`); `SELECT CASE REDEEMER`/`CASE`/`CASE ELSE`/
`REJECT "…"` is the LD-A4 supplemental form (style guide ABA-12, ABA-06). No invented syntax and no
cross-language or pre-lock leakage — zero occurrences of `WITH`, `MATCH`/`WHEN`, `CONTEXT … AS
SCRIPTCONTEXT`, `TRANSACTION_*`, `CONST`, `FOR EACH`, `TYPE … AS RECORD`, `*>` comments (check 6).
Route behavior was not used as the legality test; the E2101 rejection at `TARGET PlutusV3` (line 141)
is the locked spelling (fixture line 2), reproduced and logged (checks 4-5).

## Class 3 — Idiomaticity (quality): PASS

Naming `Family<Unit><Phrase>` = `FamilyMinswapStableSwap`, one-word validator `Pool`, context `Ctx`,
PascalCase local `PoolState`, uppercase keywords, apostrophe rationale comments citing source lines
and rule ids — all per ABA-17/ABA-18 and byte-consistent with the accepted CU-017/CU-110 precedents
(CU-110 uses the identical `VALIDATOR Pool` + `DIM PoolState AS PoolDatum = Ctx.Datum` shape, which
the LIMITATIONS correctly cites as its precedent). One `REJECT "<leg> cannot be verified"` message per
inexpressible leg plus the totality arm is exactly the ABA-22 DO pattern (CU-017 ladder). Layout
4/8/12-space indentation, one statement per line, no tabs. No non-idiomatic-but-legal construct found;
no rewrite suggestions required.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md was audited against reality; none overstated:

- "PoolParams (10 config fields)" — verified exactly 10 (`types.ak:58-69`).
- PoolRedeemer variants and payload field names (input_indexes, license_index / admin_index,
  fee_to_index / admin_index) — verified (`types.ak:52-56`); "redeemer access is bare SELECT CASE
  selection" matches ABA-20's table row for redeemer binding.
- "only the effective lower bound (Ctx.ValidityStart) is exposed" — matches ABA-08 and the ABA-20
  "full validity-interval access … gap until spelled" row; the window genuinely needs the upper bound
  too (:163), so no partial REQUIRE was honestly available.
- "no dict/redeemer-map size (:310, :412)", "no byte-array-to-integer (find_license_deadline
  :1191-1198)", "no list ops/recursion (ABA-13)", "no integer arithmetic" — all consistent with the
  locked exposure (Signers/ValidityStart only) and the style guide's gap table; the cited lines exist.
- "USES PoolDatumV1 is a campaign datum-module stand-in … no schema product resolves at campaign base"
  — consistent with the accepted CU-110 precedent's identical disclosure (see "not checked" below for
  the limit of my verification).
- Net-relation sentence present and true: "accepts nothing, strictly stronger than source" — verified
  against the bytes: 4 REJECT statements, 0 ACCEPT, 0 REQUIRE; every dispatch arm terminates in REJECT
  (ABA-05). The "must not be deployed in the source's place" warning is present in both banner and
  LIMITATIONS.
- Date honesty: LIMITATIONS discloses "date 2026-09-30 recorded as the ask pinned … today is
  2026-10-02"; the ledger row confirms 2026-09-30 for all five W7 siblings.
- License disclosure honesty: the lane records GPL-3.0-only verbatim as ruled, states it did not read
  or amend any corpus license record, and the controller's promotion note is in units.jsonl. Per the
  ask I judged the disclosure only — it is complete and accurate.

## Class 5 — License/provenance (blocking): PASS

The 12-key apostrophe header (`unit-id`, `corpus-row`, `source-repo`, `source-commit`, `source-path`,
`source-sha256`, `license`, `purpose`, `base-commit`, `date`, `lane`, `reviewer`) is present, ordered
exactly like the accepted CU-110/CU-017 headers (campaign convention; the style guide ABA-02 block's
key casing is superseded by the campaign-wide accepted spelling, with which this artifact is
byte-consistent). Every value matches the units.jsonl CC-0045 row verbatim (check 7). GPL-3.0-only is
carried verbatim per the user's 2026-09-30 license ruling, with the promotion disclosed in SOURCE.md
("user license exception 2026-09-30") — the A8 recorded-user-decision requirement is met. Lane id
`w7-cu-045-adabasic` follows the accepted wave-lane convention (cf. `w4-cu-0110-adabasic`).
`reviewer: queued` is correct for a first-round artifact (ask, class 5).

## Class 6 — Parse evidence (blocking): PASS

`VERIFICATION.md` records command (`dune exec adabasic -- parse <artifact>` via
`_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, and
the first diagnostic line — all of which I reproduced exactly (check 4), including the same file:line
and error id (`141:1 [ABAS-E2101] TARGET requires a dotted target name`). Date 2026-09-30 and the
baseline pin are recorded in the file. The mechanical-state law paragraph is present and correctly
states that a locked-surface nonzero exit is evidence, not a defect.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned
(class 2; fixture + LD-A4, no invented forms). (b) The parse failure is reproduced and logged
(checks 4-5; VERIFICATION.md records it identically). The rejection stems from the sanctioned
`TARGET PlutusV3` spelling, which the pre-lock route refuses (it demands a dotted name) — the locked
fixture fails the same way on the same route. Per the rubric's verdict law the artifact is
**ACCEPT (accepted-pending-route)**; nothing may be weakened to satisfy the pre-lock route.

## Non-blocking observations for the controller (not per-cell defects)

1. **Unit-level posture divergence (reconciliation item per the ask):** the unit's cabol artifact
   renders a partial leg set and records fail-open on the order engine (LIMITATIONS § cabol, line
   "fail-open on order correctness"), while adabasic (this cell) is reject-all. Per the W7 review
   instructions this is a unit-level reconciliation item between the unit's languages, not a defect
   of this cell.
2. **PoolDatumV1 stand-in name shared with CU-110:** CU-110's accepted stand-in spells six fields
   (TokenA…SwapFee) while this artifact's schema note spells four (Balances/TotalLiquidity/Amp/
   OrderHash). Inherent to the accepted stand-in convention while no schema registry resolves at the
   base; both disclosures are explicit. Resolves with the schema-product work; nothing to change in
   this artifact.

## What I did NOT check

- I did not build anything (`dune`/`make` forbidden by the ask). The parse reproduction used the
  existing `_build/install/default/bin/adabasic` binary (symlink to `src/adabasic/adabasic_main.exe`,
  Mach-O arm64, present and runnable). I did not verify at which commit that binary was built; its
  vintage relative to the base pin is unverified.
- The claim "no schema product resolves at campaign base 2c2700dcc" was verified only for consistency
  with the accepted CU-110 precedent and the style guide's stand-in law; the route aborts at `TARGET`
  before any module resolution, so no route evidence exists either way.
- I did not execute any corpus code (forbidden); corpus checkout files were read only.
- I did not read, request, or reconstruct the translator's self-report (bias control, plan §9); only
  the controller-assembled SOURCE.md / LIMITATIONS.md were audited, and none of their claims was
  credited as proof — each was re-derived from the artifact bytes, the pinned source, the style
  authorities, or a command I ran.
- The four sibling-language artifacts of CU-045 (cabol/pascard/karda/cardalog) are outside this ask;
  I read only their LIMITATIONS sections for the unit-level posture observation.
- No campaign ledger was written; ledger reads were read-only.

## Verdict

**ACCEPT — accepted-pending-route (a6_confirmed = true).** Zero findings across all six rubric
classes; the two observations above are controller reconciliation items, not corrections.
