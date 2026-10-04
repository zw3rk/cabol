# REVIEW — CU-082-wingriders-parsing-comparison x cardalog (W7 round 1)

**Verdict: ACCEPT** (record as accepted-pending-route: a6_confirmed = true and the
pre-lock route rejects the artifact at a locked-surface-sanctioned form).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-30.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.clog`
  — sha256 `6c8846d6a7e613820bf5a40c6a7807cc46ff467eb29431033e55bee5f53025fe`,
  recomputed this session (matches the ask).
- Corpus source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/WingRiders/parsing-education/017b4c25a9dd/aiken/validators/pool.ak`
  — sha256 `a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd`,
  recomputed this session (matches the ask); read IN FULL (239 lines).

## A6 determination

**a6_confirmed = true.**

(a) *Every locked-surface form used is authority-sanctioned.* The code body is eight
lines (all non-comment code, listed by
`grep -nvE '^\s*%|^\s*$' <artifact>` → lines 190, 191, 193, 194, 201, 202, 203, 205):

| Line | Form | Sanction |
|---|---|---|
| 190 | `:- module(cu082_wingriders_parsing_comparison, [pool_evolve/1]).` | locked fixture `test/family/locked_fc01/family_vesting_claim.clog:1` (CLG-02; name = unit snake id) |
| 191 | `:- use_module(cardano_plutus_v3).` | fixture:2 (CLG-02) |
| 193 | `:- plutus(v3).` | fixture:5 (CLG-02) |
| 194 | `:- export_validator(pool_evolve/1).` | fixture:6 (CLG-03) |
| 201-203 | `:- predicate/argument/determinism` for `evolve_tag/1` | LD-D3 authority-sanctioned supplemental directives (CLG-12); exact spelling attested in `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (grep found `predicate(tx_signer_candidate/2)`, `argument(tx_signer_candidate/2, 1, tx_info, in)`, 10 `determinism` hits) and in accepted precedent `CU-017-…-aiken.clog:36-44`; non-fixture-attested status disclosed in LIMITATIONS.md cardalog section (CLG-12 requirement) |
| 205 | `evolve_tag(0).` | tag-fact idiom, FC05 `dispatch.clog` `claim_tag(0).` / CU-017:52 (CLG-08) |

No clause exists for the exported entry — the CLG-17 whole-policy reject-all
posture, explicitly permitted ("reject-all as the entry relation with a tag-fact
ladder and no satisfying clause"), matching the W4-accepted precedent
`CU-110-…-pool-validator.clog` (zero `pool_validator(` clause occurrences,
verified by grep; facts `swap_tag(0).` etc. at :148-150 unused, same shape) and
W4 CU-103. No datum module import follows the CU-103/CU-110 skeleton precedent,
disclosed in the header (:170-172). No `traversal_bound` — correct, no clause
enumerates anything and unused bounds are located errors (LD-D2, CLG-13). No
cut, negation, if-then-else, disjunction, aggregate, Mercury syntax, accessor,
or foreign-family spelling anywhere (full read; artifact is ASCII-clean,
`LC_ALL=C grep -c $'[\x80-\xff]'` → 0).

(b) *The parse failure is reproduced and logged.* See check C6 below: exit 1,
`CLOG-LC2-E-PARSE … :190:48-190:48: invalid character '['` — the `[` of the
module export list, i.e. the identical form class on which today's route rejects
the locked fixture itself (`HARNESS.md:74`: "cardalog `check` — exit 1,
`CLOG-LC2-E-PARSE … 1:33 invalid character '['`"). The rejection therefore stems
from a sanctioned form, not an unsanctioned construct.

## Six rubric classes

### 1. Fidelity (blocking) — PASS

Full source read this session. Every policy-bearing literal, branch, operator and
state transition of `pool.ak` is censused in the artifact header with accurate
line cites; spot-verified against the source (all match):

- validator shell `pool(config)` spend :19-37; diagnostic trace :26; `else(_)` arm
  :34-36; datum/redeemer expects :27-30; `Evolve { request_indices }` :30.
- `validate_pool_evolve` :42-94: `share_policy_id` :48; `share_asset_name` :49-55;
  `finite_tx_validity_range_timestamps` :57-58 (both bounds Finite-or-fail,
  utils.ak:135-148 verified); `!contains_duplicate` :60 (utils.ak:119-133
  accumulator walk verified); `ordered_inputs` list.map/list.at with expect-Some
  :62-69; `tail_list` outputs :70-71; the final `and { no_request_duplicated?,
  list.length(parsed_requests) > 0 }` :88-93.
- per-(input,output) legs :110-194: `unsafe_request_datum` :113/:222-238
  (Inline/DatumHash-dict/NoDatum-fail, verified);
  `flat_assets_from_value` with `request_oil_ada + agent_fee_ada` vs
  `request_oil_ada` :114-135 (utils.ak:15-63 oil check verified);
  `script_hash_from_address` :137 (utils.ak:65-68); `expected_out_datum_hash`
  :139-146; action dispatch :148-163 (ExtractTreasury→treasury hash :150-152,
  AddStakingRewards :153-161, `_ -> True` :162); the nine-conjunct gate
  :165-184 — I counted the conjuncts at :167/:169/:171/:173/:175/:177/:179/:181/:183,
  exactly nine; `fail` else-arm :190-192.
- `is_authorized_to_add_staking_rewards` :197-220 (ADA-pool + quantity-1 in both
  values, verified).
- Sibling contracts verified against the pinned snapshot:
  `aiken/lib/types.ak` — PoolRedeemer single constructor
  `Evolve { request_indices: List<Int> }` :17-20; PoolConfig four fields :5-15;
  PoolDatum five fields :22-36; RequestAction five constructors :57-68;
  RequestDatum :70-89. `aiken/lib/constants.ak` — `request_oil_ada = 2_000_000`
  (:2), `agent_fee_ada = 2_000_000` (:5). `aiken/lib/utils.ak` — zip
  fail-on-short/leftover-tolerant :80-91; `share_class_asset_name` sha3_256
  construction :150-171; `is_script_address` :70-75.
- Root `README.md` (pinned snapshot, validation listing read this session)
  independently corroborates the census: finite bounds, no duplicate indices,
  ≥1 request, per-index input existence, request datum, request script-hash
  address, "the upper range limit of the transaction must be before the request
  deadline", same assets, reward-token and treasury legs, compensation
  output/address/datum legs.

No silent simplification: the header's eleven-point expressibility census
(:89-126) and LIMITATIONS.md cardalog section record every dropped leg. Purpose
is spending and is preserved (header `% purpose: spending`; source's only
script-purpose arm is `spend` :20-25). Constants are recorded at face value with
no fabricated facts (CLG-10/CU-116 convention); PoolConfig parameters are
declined-relocation with the CU-128/CU-150/CU-142 trust-model reasoning stated
and no policy-id/asset-name/hash literal invented (CLG-19.3).

### 2. Surface legality (blocking) — PASS

See the A6 table above: every code-line form is fixture-attested or
authority-sanctioned-supplemental (and the supplemental status is disclosed per
CLG-12). No invented syntax, no cross-language leakage, no old-register forms.
Route rejection is at the sanctioned module/2 bracket, matching the fixture's own
baseline rejection — evidence, not a defect (rubric §5).

### 3. Idiomaticity (quality) — PASS

Reads exactly like the canonical family idiom and the accepted W4 precedent:
identical directive order and spacing to `CU-110-…-pool-validator.clog:125-151`
and CU-017:14-57; percent-comments only, provenance block first with all 12 keys
(CLG-01); snake_case policy-descriptive names `pool_evolve`, `evolve_tag`
(CLG-14); tag fact carrying the source constructor id (CLG-08); exhaustive
header leg census in the CU-128/CU-110 house style; net-relation and posture
sections in the CLG-17 required form. No deviation from accepted precedent.

### 4. Honesty (blocking) — PASS

Every testable SOURCE.md / LIMITATIONS.md claim audited true (see checks C1-C9):
hashes, sole-constructor Evolve, plutus.json raw-Data $ref schemas and the
four-validator list, constants values, utils.ak helper semantics, README
corroboration, license value (corroborated by `aiken/aiken.toml:5`
`license = "Apache-2.0"`), the lane's no-parser-run disclosure (the mechanical
gate in VERIFICATION.md is the controller's, and I reproduced it exactly). The
derived tag id (Evolve = 0) is disclosed as an inference with its basis
(sole-constructor declaration-order Data indexing; blueprint pins no indices) —
I verified both halves. The required CLG-17 net-acceptance-relation sentence is
present and correct ("strictly stronger than the source": reject-everything
loses liveness only; nothing is accepted where the source rejects). No
overstated fidelity, no missing material limitation, no fake verification data.

### 5. License/provenance (blocking) — PASS

Header carries row id CC-0082, repo, pin 017b4c25…, path, source sha256
(verified), license Apache-2.0, base commit 2c2700dcc…, date 2026-09-30, lane
`w7-cu-0082-cardalog` (matches the campaign's actual `wN-cu-NNNN-cardalog`
convention seen in CU-103/CU-110/CU-128), reviewer `queued` — correct for a
round-1 artifact never through an earlier review round. SOURCE.md agrees and
discloses the W7 user-ruling promotion ("in-repo Apache-2.0 — user promotion
2026-09-30"); per the ask I judged the disclosure, not the settled license
question, and independently corroborated the value via aiken.toml.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md cardalog section records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced the
gate (check C6): exit 1, same error class/file/line. See finding F1 for the
truncation note — the recorded line is a true prefix of the reproduced
diagnostic, so the evidence is reproducible and honestly logged.

## Findings (all non-blocking observations; none require a revise round)

- **F1 (class 6, non-blocking):** VERIFICATION.md's recorded cardalog diagnostic
  ends at `…clog:190:4` while my reproduction reads
  `…clog:190:48-190:48: invalid character '['`. Both the recorded CU-082 line and
  the sibling CU-128 record (`…clog:218:44-218:44`) measure exactly 200
  characters — a fixed-width truncation convention applied unit-wide (the
  pascard/adabasic entries in the same file are likewise cut mid-word). Exit,
  error class, file and line all match my run; the truncation loses only the
  column span and message text. No correction required for acceptance; if the
  controller wants full-span diagnostics, that is a unit-wide recording-policy
  change, not this lane's defect.
- **F2 (class 4/1, non-blocking):** the cardalog section of LIMITATIONS.md, unlike
  the four sibling language sections, carries no explicit "trace @"Pool run"
  (pool.ak:26) dropped" entry. The artifact header itself records the trace as
  diagnostic-only at :26-27, and an Aiken trace has no acceptance effect, so no
  policy-bearing omission results. Cosmetic inconsistency only.
- **F3 (controller reconciliation item, per the ask's W7 wave rule — not a
  per-cell defect):** the unit's languages diverge in posture (pascard
  documented fail-open bare-accept under PAS-19(c) vs cardalog/cabol/adabasic
  fail-closed reject-all vs karda reject-all-with-datum-module). The cabol
  section already flags "controller should reconcile the unit-level posture
  story". This cardalog cell's rung-(b) choice is correctly justified in its own
  style authority (CLG-17: accepting head+tag alone would authorize unverified
  pool-fund movement; rung (c) is reserved for no-op-ish accepts, which evolve
  is not).
- **F4 (nano-note):** the header cites CU-128 as a posture precedent; CU-128 is a
  same-wave (W7) sibling rather than an accepted prior-wave artifact. The
  posture independently rests on the W4 precedents CU-110/CU-103 (lane ids
  `w4-cu-0110-cardalog`, `w4-cu-0103-cardalog`), which I verified carry the
  identical clauseless-entry tag-fact-ladder shape, so nothing turns on this.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

- C1 `shasum -a 256` on the artifact → `6c8846d6a7e613820bf5a40c6a7807cc46ff467eb29431033e55bee5f53025fe` (matches ask).
- C2 `shasum -a 256` on the pinned source `pool.ak` → `a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd` (matches ask); read the file in full (239 lines).
- C3 Full reads of `aiken/lib/types.ak`, `aiken/lib/constants.ak`, `aiken/lib/utils.ak` from the pinned snapshot — every sibling claim in the header/LIMITATIONS verified (constructor sets, field lists, constants 2_000_000/2_000_000, zip/duplicate/finite/sha3/oil/credential helper semantics and line spans).
- C4 `python3` over `aiken/plutus.json` → four validators `pool.pool.spend/.else`, `request.request.spend/.else`; `pool.pool.spend` datum and redeemer both `{"$ref": "#/definitions/Data"}` (raw-Data, no explicit constructor indices) — the LIMITATIONS uncertainty-1 claim verified. `grep -n license aiken/aiken.toml` → line 5 `license = "Apache-2.0"`. No root LICENSE file in the pinned snapshot (`ls LICENSE*` → no match), matching the sibling lanes' disclosures.
- C5 Root `README.md` validation listing (sed :60-80) → corroborates the deadline (upper range limit before request deadline) and all other census legs.
- C6 Parse gate, exactly as the ask names it: `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.clog` → exit 1, `cardalog check: CLOG-LC2-E-PARSE: …CU-082-wingriders-parsing-comparison.clog:190:48-190:48: invalid character '['`. VERIFICATION.md's exit/class/file/line match; see F1 for the truncation.
- C7 Fixed-width truncation test: `python3` length measurement — recorded CU-082 line = 200 chars, recorded CU-128 line = 200 chars, my reproduced CU-082 line = 231 chars.
- C8 Precedent shape greps: CU-110 code body (`grep -n -vE '^%'`) → module/use_module/plutus/export_validator + three tag facts, zero entry clauses; CU-017:36-44 LD-D3 `integer`-typed tag declarations; CU-128 body identical shape; fixture `family_vesting_claim.clog` read in full (fixture:13 `_Redeemer,` confirms the header's redeemer-unreachability premise).
- C9 Canon gap sweep: `grep -rn 'tx_' examples/family/contracts/FC0*/cardalog/*.clog` (+ fixture) → only tx_signatory/tx_signer, tx_redeemer_constr/_message/_sha256, tx_validity_lower/_strict_after, and pre-lock `tx_output(PaymentKeyHash, integer)` — no tx-input relation, no output-list scan, no value/quantity forms, no address-credential read, no datums dict, no hash construction, no list machinery. The artifact's eleven-point gap census is accurate; FC06 `dispatch.clog:24` confirms `tx_validity_strict_after/1` is the lower-bound strict view, as the header states.
- C10 Legality/ASCII sweep on the artifact: `grep -nvE '^\s*%|^\s*$'` → exactly the eight code lines of the A6 table; `LC_ALL=C grep -c $'[\x80-\xff]'` → 0.
- C11 Phase 8 authority spot-check: `grep -o 'predicate(…)'/'argument(…)'`, `grep -c determinism` over PHASE8-DESIGN-ACTIONS.html → the LD-D3 directive forms are present as the style guide quotes them.

## What I did NOT check

- No dune build / make was run (forbidden by the ask); the cardalog binary at
  `_build/install/default/bin/cardalog` already existed and ran — no missing or
  stale executable was encountered.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) were not read; the
  accepted-precedent status of W1-W6 units is taken from the ask's own statement,
  with lane-id/date evidence inside the cited artifacts (CU-103/CU-110 are `w4-`
  lanes) as corroboration. The SOURCE.md "5/5 provenance_ok" controller claim is
  likewise unverified (controller ledger).
- Cross-unit record citations (the CU-026/CU-097/CU-083/CU-113/CU-018/CU-050/
  CU-108/CU-116/CU-104/CU-117 records) were not opened; I verified the
  underlying surface facts directly instead (check C9).
- The four sibling-language artifacts of this unit (.cabol/.pascard/.abas/.karda)
  were not reviewed — out of scope for this cell; their LIMITATIONS sections were
  read only where they bear on the unit-level reconciliation item F3.
- The Phase 8 authority HTML was spot-checked for the LD-D3 forms only (check
  C11), not read end to end; LD-D1/D2/D4 citations were taken through the style
  guide's distillation (the campaign's designated rule-id authority per the ask).
- No claim is made about the underlying license ruling (settled by the user
  2026-09-30 per the ask); I judged the disclosure only, and corroborated the
  recorded value independently.
