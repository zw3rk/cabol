# REVIEW (W7 round 1) — CU-059-charli3-pull-oracle-contracts x pascard

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings across all six
rubric classes. The artifact is the accepted CU-103 line applied to this source:
PAS-17 shell 2, source-order six-constructor redeemer enum (PAS-18), FC05-exact case
punctuation, per-branch fail-closed `require Context.Tx.SignedBy(nobody)` (PAS-19(b),
PAS-21(3) disclosed 56-zero placeholder). Every source policy leg is below the locked
surface's expressible subset and every one is recorded in header + LIMITATIONS — I
verified ~25 of the header's source/dependency citations against the pinned corpus tree
and all held (one non-blocking citation slip, F-A below). The parse gate reproduces
exactly (exit 0, first diagnostic `name: Charli3PullOracleContracts`), so this is a
plain ACCEPT (route accepts; not merely accepted-pending-route).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.pascard`
  (217 lines) — sha256 `d991f767045911e8cfe2bbafa88fb9a57bbf555556336e36708ed6c0202d0a0f`,
  verified this session with `shasum -a 256`, matches the ask's pin and the coverage
  row's `artifact_sha256`.
- Corpus source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/Charli3-Official/charli3-pull-oracle-contracts/b5e1ecdefc6e/validators/oracle.ak`
  — sha256 `4fe95cace59ca26e733ada3aa3b5fb5db01efe8c6abb7bef8f6b2425b8985470`,
  verified this session, matches header/SOURCE.md/units.jsonl; **read in full (541 lines)**.
- Corpus row: CC-0059, Oracle / data feed, AGPL-3.0-only — verified against
  `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (row `CU-059-charli3-pull-oracle-contracts`).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 direction after the Kimi allowance was
exhausted (fourth substitution, CLAUDE.md); date 2026-09-30; campaign plan T-21, W7
review round 1. Reviewer is not the author lane; the translator's self-report was never
seen, requested, or reconstructed (bias control, plan §9). SOURCE.md / LIMITATIONS.md /
VERIFICATION.md (controller-assembled from that self-report) were audited claim by claim
and credited as proof of nothing — every credited fact below was re-established by me
this session.

## Six scored classes

### 1. Fidelity (blocking) — PASS

Source read in full. The pinned file holds two validators: `oracle_nfts`
(oracle.ak:51-207, mint policy over MintToken/ScaleToken/BurnToken) and `oracle_manager`
(oracle.ak:209-541, the spend entry the file's own header at oracle.ak:4 calls the "main
oracle validator"). The artifact renders the spend entry; the mint half is disclosed as
the dropped alternative in the header purpose field (artifact :9), the subject-choice
paragraph (:29-35), the net-relation paragraph (:175-176), LIMITATIONS pascard bullet 1,
and SOURCE.md — dual-purpose recording judged honest, purpose never swapped (A9).

Redeemer ABI: the artifact's `type OracleRedeemer = (OdvAggregate, OdvAggregateMsg,
RedeemRewards, ManageSettings, ScaleDown, DismissRewards);` (artifact :189) preserves the
source declaration order exactly — verified against `lib/core/redeemer.ak:35-42`
(OdvAggregate(AggregateMessage), OdvAggregateMsg, RedeemRewards{collector,
corresponding_out_ix}, ManageSettings(SettingsRedeemer), ScaleDown, DismissRewards).
No constructor dropped or shifted (PAS-18); sub-enum wire positions claimed in the header
(SettingsRedeemer 0-5 at redeemer.ak:26-33, RewardRedeemer NodeCollect=0/PlatformCollect=1
at :46-49) verified against the same file.

Every policy leg of every source arm is recorded as a capability gap, and the recorded
gap is real — I verified the cited helpers exist at the cited lines with the claimed
semantics (all under the pinned checkout):

- `spends_one_account_utxo_for_aggregation` — checks.ak:79 ✓ (input+redeemer scan)
- `is_aggstate_expired` — checks.ak:349-360 ✓, body read: `get_price_data(price_data, 2)
  |> option.map(… interval.is_entirely_after …) |> option.or_else(True)` — the header's
  "Option with or_else(True) default" claim is exact, and its recorded decision not to
  flatten this fence into a guard is sound (the missing-key default True would
  authenticate nothing).
- `conserves_utxo_value_strict` — checks.ak:447 ✓
- `find_referenced_datum` — checks.ak:193 ✓; `find_out_datum_and_value` — :144 ✓
- `check_nodes_multisig` — multisig.ak:4-52 ✓, body read: genuine recursion
  (`go_check_nodes_multisig`) with `consume_allowed`/`remove_signer` list surgery against
  the datum-configured nodes list — the header's PAS-15(6)/(7)/(9) bar and its note that
  FC03 `CountUnique` is barred (node hashes live in a reference-input datum, not const
  sets) are both correct.
- `get_current_time` — services/time.ak:11-26 ✓, body read: `( end + start ) / 2` under
  `expect validity_range_size <= time_accuracy` — the header's "validity midpoint
  (end + start) / 2 under a bounded-size expect" is exact.
- `auth_by_nft` — services/nft_based_auth.ak:7-31 ✓, body read: input/output scans with
  dict lookup and address equality, as claimed.
- `median` — consensus.ak:10 ✓, body read: rational quantile + round_even.
- `validate_dismissing_period` — checks.ak:826-838 ✓, body read:
  `interval.is_entirely_after(tx_validity_range, last_update_time +
  reward_dismissing_period_length)` — the "t+period arithmetic" claim is exact.
- Remaining line cites verified by definition-position grep: `returns_empty_account_outputs`
  :96, `count_dismissed_reward_accounts` :235, `check_reward_accounts_in_to_out_mapping`
  :261, `does_not_produce_own_nft_outputs` :334, `calculate_minimum_fee_amount` :405,
  `check_reward_distribution` :475, `validate_message_and_count_nodes` :557,
  `check_settings_sanity` :585, `check_pause_does_not_change_settings` :625,
  `find_node_by_signature` :634, `check_node_received_reward` :663,
  `check_platform_received_reward` :706, `check_nodes_update` :752 — all match the
  header's citations. Datum module: `OracleDatum` 3-variant at datum.ak:55-59 ✓ (body
  read), `OracleConfiguration` at :81-90 ✓ (platform_auth_nft: PolicyId,
  pause/dismissing PosixTimeDiff, fee_token: Option<Asset> — exactly as the header's
  parameter-drop paragraph states), `AggregateMessage` at :94-95 ✓, `PriceData` with
  `GenericData { price_map }` variant at :23-27 ✓ (grounds the oracle.ak:287
  construction-match claim), `is_oracle_paused` at :152-154 ✓.

Source arm line ranges in the header all match my full read: OdvAggregateMsg arm
oracle.ak:252-265, OdvAggregate arm :266-353, RedeemRewards :355-397, ManageSettings
:399-473, ScaleDown :476-501, DismissRewards :503-532, `_other -> fail @"E3"` :534,
`else fail @"E2"` :538-540, mint-policy legs :84-106/:108-188/:189-200, datum-presence
expect :216, pair dispatch :250, token-name derivation :234-239, `list.at` :373,
RemoveOracle pause window :402-412. The datum-presence-expect drop, the
(redeemer, datum)→redeemer-only dispatch reduction, the parameter drop, the config
constants (C3AS/C3CS/C3RA, iqr_applicability_threshold 4 — all verified in the pinned
aiken.toml `[config.default]`), and the E1/E2/E3 label drops are each explicitly recorded.

No policy-bearing literal exists in the source that the artifact altered or inverted:
the source's authorizers are platform-NFT possession and datum-configured node key lists
(no signature literal anywhere); the artifact's only literal is the disclosed 56-zero
placeholder, explicitly labeled non-source (artifact :154-158, PAS-21(3) DO form of
CU-019). Posture: each branch fails closed; the 28-zero-byte key hash is satisfiable by
no real verification key, so the artifact accepts nothing — the claimed net relation
"strictly stronger" (header :164-176, LIMITATIONS pascard) is correct, and the
PAS-19(b)-over-PAS-19(c) choice is the same judgment CU-103's accepted review endorsed
for this exact situation (`reviews/w4-r2/CU-103-…-pascard/REVIEW.md`: "Posture judgment
(fail-closed PAS-19(b) over documented fail-open PAS-19(c)) endorsed").

### 2. Surface legality (blocking) — PASS (A3/A7)

The file is exactly PAS-17 shell 2 in clause order: `program Charli3PullOracleContracts;`
/ `params Context` / `purpose spending` / `const nobody: PaymentKeyHash = "…56 hex…";` /
`type OracleRedeemer = (…);` / `begin … end.` (artifact :185-190) — the same arrangement
as accepted CU-019 (:37-44, verified) and accepted CU-103 (:135-158, verified). Every
form is register-sanctioned: leading `(** … *)` header (PAS-02, FC05:1-4/FC06 form);
`params Context` (FC02:2); `purpose spending` (FC07:3); typed 56-hex const (FC02:3,
PAS-21(3)); action enum (FC05:13, FC06:14); `case Context.Redeemer of` with bare labels
and FC05-exact punctuation — every non-final branch `end;`, final branch bare `end`,
case bare `end`, program `end.` (artifact :191-217 vs FC05 vault.pascard:15-26,
compared line by line); `require Context.Tx.SignedBy(nobody);` + final bare `accept`
(PAS-07/08). The const literal is exactly 56 hex chars (checked with awk this session).
Grep of the code section (:184-217) for foreign forms (`--`, `#`, `///`, `/**`, `when`,
`match`, `switch`, `if`, `reject`, `for`, `while`, `function`, `data variant/record`,
`uses`, `plutus`, `:=`, `->`, snake_case) returns nothing — all grep hits fall inside
the :1-183 header comment prose. No invented syntax, no cross-language leakage, no
fabricated accessors. Route behavior noted per the ask: this route-register artifact
parses clean (exit 0), which is evidence, not a defect — legality judged by sanction.

### 3. Idiomaticity (quality) — PASS

Reads like the canonical FC05/FC02 examples applied to this source: PascalCase program
name derived from the unit slug, PascalCase source-named `OracleRedeemer` type,
lowercase `nobody` const, one `require` per line, route register consistent throughout
(no locked-register `require(…)` mixing — PAS-07 consistency rule respected). The
six-branch shape is the CU-103/CU-106 accepted idiom for a fully-gapped policy surface.
No non-idiomatic-but-legal constructs found; no rewrite suggestions.

### 4. Honesty (blocking) — PASS

Every testable claim audited; none overstated, none fabricated:
- Both sha256 pins re-verified by me (commands below).
- All 12 header values cross-checked against `units.jsonl` of record — exact match,
  including license `AGPL-3.0-only` and the W7 makeup provenance note.
- The disclosed license tension is real and correctly stated both ways: the pinned repo's
  LICENSE opens "GNU AFFERO GENERAL PUBLIC LICENSE Version 3" and README:148 says
  AGPL-3.0, while aiken.toml declares `license = "Apache-2.0"` — the LIMITATIONS
  uncertainty records exactly this; the header value stays the ruled row value verbatim
  (disclosure judged, per the ask; the license question itself was settled by the user's
  2026-09-30 ruling).
- Parse-gate honesty: LIMITATIONS pascard records "Parse gate not run — prohibited for
  this lane (controller verifies)"; VERIFICATION.md records the controller's run (exit 0,
  parsed-clean, `name: Charli3PullOracleContracts`) — and I reproduced it exactly (see
  class 6). No fake verification data.
- Net-relation sentence present and correct (PAS-19 requirement).
- One citation slip found (F-A below); substance true — not an honesty breach.

### 5. License/provenance (blocking) — PASS (A1/A8)

All 12 plan §8-A1 fields present at the file top in canonical order (unit-id, corpus-row,
source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit,
date, lane, reviewer — artifact :2-13), identical in order to the gate-fixed W7 sibling
CU-062 (:1-14, compared this session) and consistent with the accepted CU-103 block.
Values verified against units.jsonl and my own hashes. Lane id `w7-cu-0059-pascard`
follows the PAS-21(2) unit-based convention. Reviewer field reads `queued (a senior
review is pending; you never self-accept)` — correct for a first-round artifact (the
queued-plus-reviewer-id form is only for artifacts already through an earlier round).
AGPL source carries the recorded user decision (units.jsonl note: "user license ruling
2026-09-30 promotes this row"), satisfying A8.

### 6. Parse evidence (blocking) — PASS (A5/A6)

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.pascard
→ name: Charli3PullOracleContracts
  params: [Context]
  body: [case]
  EXIT=0
```

Matches VERIFICATION.md's pascard record verbatim (exit 0; mechanical state parsed-clean;
first diagnostic line `name: Charli3PullOracleContracts`). No parse failure exists to
reproduce — this is a route-register artifact and the route accepts it (the same
gate behavior as accepted CU-103, whose W4-r2 review recorded exit 0 /
`name: OpshinExampleLiquidityPool`). A6: every form the artifact uses is
authority-sanctioned (class 2) and the gate is reproduced and logged → a6_confirmed true;
since the route accepts, the verdict is plain ACCEPT, not accepted-pending-route.

## Controller gate-fix audit (final bytes, independent)

The disclosed fix (header key block moved to file top, terminator relocated to prose end)
is verified on disk, not on the controller's word:
- The 12-key block sits at :2-13, comment opens `(**)` at :1, and there is exactly ONE
  `*)` in the file, at :183 after the License paragraph (grep-counted this session) —
  no early termination, well-formed (parse exit 0 confirms).
- Key order matches the CU-062 gate-fixed sibling exactly; values match units.jsonl
  exactly (verified field by field).
- The coverage row's `controller_fix` field (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`,
  read-only) describes precisely what is on disk, and its `artifact_sha256` matches the
  file I hashed.
- No finding introduced or masked: the prose banner (:15-182) is intact and coherent,
  carries all disclosures (subject choice, branch-by-branch gaps, posture, license), and
  nothing in it depends on the block's former position. The fix is comment-position only,
  as claimed.

## Findings

- **F-A (non-blocking advisory, class 4/1 citation precision):** header :104 cites
  "convert_reward_prices :357"; the function is at `lib/core/checks.ak:363` (:357 falls
  inside `is_aggstate_expired`). The substantive claim (reference-input rate-NFT fee
  conversion, unrendered) is true — I read the body (rational mul + ceil over a
  value-keyed reference find). Same class of advisory as the one carried by the accepted
  CU-103 r2 review ("loose rule-number citation … whose substance I verified true").
  No action required for acceptance; a future revise lane may correct the number.
- **F-B (observation, no action):** the pascard section does not separately name the
  `own_hash` derivation drop (oracle.ak:228-230) the way the cabol/cardalog sections do;
  it is subsumed by the recorded drops of every consumer of `own_hash`
  (`find_out_datum_and_value`, `find_referenced_datum`, the `spends_*` scans) and by the
  recorded token-name/POLICY-id derivation paragraph (header :59-65). No policy-bearing
  leg is left untraced; recorded adequately.
- **F-C (observation, no action):** SOURCE.md's "5/5 provenance_ok" spans all five
  languages; I independently re-verified provenance only for the pascard artifact (the
  other four lanes belong to their own review cells).

## Checks run this session

1. `shasum -a 256` on artifact and pinned source → both match (values above).
2. Full read of `validators/oracle.ak` (541 lines) and of the artifact (217 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
3. Parse gate: `_build/install/default/bin/pascard parse <artifact>` from repo root →
   exit 0, `name: Charli3PullOracleContracts` (full output above).
4. Full or section reads of `lib/core/redeemer.ak`, `lib/core/datum.ak` (OracleDatum /
   OracleConfiguration / AggregateMessage / PriceData / is_oracle_paused),
   `lib/core/checks.ak` (is_aggstate_expired, validate_dismissing_period,
   convert_reward_prices), `lib/core/multisig.ak:1-52`, `lib/services/time.ak:1-26`,
   `lib/services/nft_based_auth.ak:1-31`, `lib/core/consensus.ak:10-27`, plus a
   definition-position grep of all helpers cited in the header.
5. `aiken.toml` read: license = "Apache-2.0"; `[config.default]` C3AS/C3CS/C3RA,
   iqr_applicability_threshold = 4. `LICENSE` head read (AGPL-3); README:148 grep
   (AGPL-3.0).
6. `units.jsonl` CU-059 row extracted and compared field-by-field with the 12 header
   keys; `coverage.jsonl` pascard row's `controller_fix` / `artifact_sha256` / `review`
   read and compared with disk.
7. Const literal length check (56 hex chars); grep sweeps of the code section for
   foreign/forbidden forms and snake_case; `*)` occurrence count (exactly one, :183).
8. Precedent comparison: locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`
   (read in full), FC02/FC05 examples (read in full), accepted CU-019 and CU-103
   artifacts (header + shell read), W7 sibling CU-062 header (read), CU-114/CU-043/CU-062
   `SignedBy(nobody)` counts (6/2/4), CU-103 W4-r2 REVIEW.md verdict/endorsement lines.
9. `find` for review dossiers: CU-062-pascard has no w7-r1 dossier yet — the header's
   "sibling shape" citations are same-wave shape conventions, each independently
   sanctioned by the style guide and the prior-wave accepted CU-103 line, so no
   dependency on an unreviewed precedent is load-bearing here.

## What I did NOT check

- The four sibling-language artifacts of this unit (.cabol/.abas/.karda/.clog) and their
  parse gates — separate review cells; unit-level posture divergence between languages
  is a controller reconciliation item per the ask, and I note only that all five lanes
  record the same fail-closed/strictly-stronger spending posture with the mint half
  disclosed (SOURCE.md), so no divergence story is apparent from the records.
- `5/5 provenance_ok` for the non-pascard lanes (see F-C).
- No dune build or make was run (per instructions); the prebuilt
  `_build/install/default/bin/pascard` was present and used as the ask names.
- Runtime/on-chain behavior of the compiled artifact (no execution of corpus code, no
  chain simulation); the "accepts nothing" conclusion rests on the 56-zero hash property
  and the CU-103-endorsed reading of this surface's `require` semantics, not on an
  executed script.
- Phase 8 authority HTML (`PHASE8-DESIGN-ACTIONS.html`) was not re-read this session;
  the artifact uses no form whose sanction rests on Phase 8 beyond what the locked
  fixture and the style guide's two registers already sanction.
