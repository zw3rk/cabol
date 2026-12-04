# W7 round-1 senior review — CU-059-charli3-pull-oracle-contracts x adabasic

**VERDICT: ACCEPT** — record as **accepted-pending-route** (A6 confirmed; the
pre-lock route rejects the locked surface, reproduced and logged below).

- Unit: CU-059-charli3-pull-oracle-contracts (corpus row CC-0059, Oracle /
  data feed, Aiken, repo Charli3-Official/charli3-pull-oracle-contracts,
  pin b5e1ecdefc6e3aae324d59898884bcab7d6e0335, path validators/oracle.ak)
- Language: adabasic; artifact
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.abas`
  (sha256 `f49ea5808c7187851d0a8e5e1d035b38a86d3bf02573fb82a78679e897a30e56`,
  verified by me with `shasum -a 256`)
- Reviewer identity: model **GLM-5.3**
  (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth-substitution
  direction (CLAUDE.md) after the Kimi allowance was exhausted; date of
  review 2026-10-02 (artifact header date 2026-09-30, pinned by the ask —
  the date/authored-date divergence is disclosed in LIMITATIONS.md:65);
  campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review
  round 1 (plan T-21).
- a6_confirmed: **true** (every locked-surface form used is
  fixture/Phase-8-authority sanctioned; the parse failure is reproduced and
  logged — evidence under class 6).

Per class 1–6 of
`lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`:

zero blocking findings, zero quality findings requiring rewrite. Three
non-blocking observations are recorded at the end (none rises to a scored
class; none requires a revise round).

The translator's self-report was not requested, not reconstructed, and not
seen; SOURCE.md/LIMITATIONS.md (controller-assembled from that self-report)
were audited claim-by-claim against reality and credited as proof of
nothing — every credited fact below was verified independently in this
session.

---

## Class 1 — Fidelity (blocking): PASS

The pinned source `validators/oracle.ak` (542 lines, read in full; sha256
`4fe95cace59ca26e733ada3aa3b5fb5db01efe8c6abb7bef8f6b2425b8985470` matches
the corpus record — my own `shasum -a 256`) holds two parameterized
validators: the minting policy `oracle_nfts` (oracle.ak:51-207) and the
spending validator `oracle_manager` (oracle.ak:209-541). The artifact is a
fail-closed spending translation: `SELECT CASE REDEEMER` with six `CASE`
arms plus `CASE ELSE`, every arm a `REJECT` with a distinct per-leg message
(artifact :204-243).

**Every leg of both validators is traced in the artifact header, and every
unexpressible element is recorded in LIMITATIONS.md:**

- Redeemer census is exact. `lib/core/redeemer.ak:35-42` declares
  `OracleRedeemer` with exactly six constructors — OdvAggregate(msg),
  OdvAggregateMsg, RedeemRewards{collector, corresponding_out_ix},
  ManageSettings(SettingsRedeemer), ScaleDown, DismissRewards (my read of
  the pinned file). The artifact's six CASE arms match one-to-one; the CASE
  ELSE comment "the typed redeemer has no further variants
  (core/redeemer.ak:35-42)" (artifact :240-241) is true.
- Spending legs, header prose vs source, all verified line-exact:
  OdvAggregateMsg/AggState refresh (:252-265 — one aggstate-NFT output,
  `spends_one_account_utxo_for_aggregation` checks.ak:79, whole-range
  expiry `is_aggstate_expired` checks.ak:349-361, strict conservation
  :263); OdvAggregate/RewardAccount (:266-353 — reference settings
  :267-268, ordering count with `fail @"E5"` checks.ak:557-583, median
  consensus.ak:10-22, price-map pins Pair(0/1/2) :287-305, fee floor
  :317-321, multisig :322-328, safety buffer :329-332, IQR/divergency
  reward distribution :333-343 via consensus.ak:31-61, paired aggstate
  spend :344-350); RedeemRewards (:354-397 — in-to-out mapping
  checks.ak:261, `list.at` :373, PlatformCollect vs NodeCollect
  :375-396); ManageSettings (:399-473 — RemoveOracle :401-418 with
  `is_entirely_after(pause_started + pause_period_length)` :402-411; the
  five other actions :419-472 with per-action pins; `_ -> fail` :470);
  ScaleDown both datum variants (:476-501); DismissRewards (:503-532);
  mispairing `fail @"E3"` :534; non-spend `fail @"E2"` :538-540. Quantity
  pins are recorded: "exactly one core-settings NFT" (source `expect
  Some(1)` :66), positive deltas :84-86, "exactly -1 core NFT" (`expect
  Some(-1)` :190).
- Minting legs (the recorded purpose gap) are fully enumerated in header
  prose (:119-135): MintToken :65-107 (utxo_ref input :72-76, one
  CoreSettings output :77-82, empty account/aggstate outputs :87-99, NFT
  auth :100-104, validate_settings_form :105), ScaleToken :108-188 (never
  touches core NFT :109; per-token positive arm vs negative
  burn-via-ScaleDown arm via `spends_protocol_nft_inputs` checks.ak:32-58),
  BurnToken :189-200, non-mint `fail @"E1"` :204-206.
- Posture is ABA-22 rung (b) fail-closed, and the net acceptance relation
  is stated in both the header (:189-196) and LIMITATIONS.md:51 — "the
  artifact accepts nothing — strictly stronger than the source on any
  shared spending input; must not be deployed in the source's place." I
  verified the direction myself: every source leg ends in an `and {…}`
  conjunction (all checks must hold), so the source conditionally accepts;
  the artifact's every-path `REJECT` accepts nothing, so it is strictly
  stronger on the spending boundary and has no minting boundary (recorded
  gap). A reject-all validator cannot accept anything the source rejects —
  never weaker.
- No silent simplification found: every source capability the surface lacks
  (inputs/outputs/reference-inputs/mint enumeration, value/NFT predicates,
  datum-variant discrimination, redeemer payloads, node-list multisig
  threshold, exists-over-nodes_to_rewards signer lookup, whole-range time
  fences, rational median/IQR math, parameters, own-hash derivation) is
  recorded in the header's expressibility analysis (:137-187) and mirrored
  in LIMITATIONS.md:50-63. The no-weaker-signer-gate reasoning (header
  :156-163) checks out against multisig.ak:4-52 (allowed-node ∩ signer ∩
  distinct ∩ ≥ required count) and checks.ak:634-642 (lead signatory must
  be a nodes_to_rewards key).
- Purpose is not swapped: the source is dual-purpose; the artifact builds
  the expressible purpose (SPENDING — the only sanctioned boundary,
  ABA-20) and records the minting policy as a purpose gap in the header
  (:8, :119-135) and LIMITATIONS.md:50. Per the review task's W7 rule this
  is judged on the recording, which is complete and honest.

## Class 2 — Surface legality (blocking): PASS

Mechanical census of every non-comment token in the artifact (grep sweep,
output below): `CONTRACT FamilyCharli3PullOracle` / `TARGET PlutusV3` /
`VALIDATOR OracleManager` / `    SPENDING CONTEXT Ctx` /
`    SELECT CASE REDEEMER` / six `CASE <Constructor>` + `CASE ELSE`, each
with one `REJECT "<message>"` / `    END SELECT` / `END VALIDATOR` /
`END CONTRACT`; comments are apostrophe-form only. Every one of these
forms is sanctioned:

- `TARGET PlutusV3`, `CONTRACT`/`END CONTRACT`, apostrophe comments,
  `VALIDATOR` + `SPENDING CONTEXT`, `END VALIDATOR`: locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas:1-15` and LD-A3
  (Phase 8 authority HTML, grep-verified this session: "AdaBasic LOCKED
  CONTRACT FamilyVestingClaim TARGET PlutusV3 …", "AdaBasic comments start
  with apostrophe or REM; the CABOL `*>` marker is rejected").
- `SELECT CASE REDEEMER` / `CASE X` / `CASE ELSE` / `END SELECT` with
  `REJECT "…"`: the LD-A4 supplemental control-flow example, grep-verified
  verbatim in the Phase 8 authority ("SELECT CASE REDEEMER / CASE Claim /
  ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE /
  REJECT "unsupported redeemer" / END SELECT"); ABA-12.
- No `USES`/`DIM`: ABA-01 makes `USES` optional (`USES*`); the no-USES/no-
  datum fail-closed shell is the accepted CU-060/CU-142 adabasic posture
  (review-log.jsonl: CU-142 adabasic ACCEPT w4-r1, CU-060 adabasic ACCEPT
  w5-r1; CU-060's artifact shell inspected: `CONTRACT`/`TARGET`/
  `VALIDATOR`/`SPENDING`/single `REJECT`, no USES).
- Forbidden/pre-lock token sweep over the artifact returned **none** for
  `*>`, `MATCH`/`WHEN`, `WITH`, `MINTING|CERTIFYING|REWARDING|VOTING|
  PROPOSING` context lines, `CONST`, `DIM`, `FUNCTION`, `PARAMETER`,
  `LET`, `RANGE`, `FOR EACH`, `WHILE`, `TRANSACTION_*`,
  `Cardano.PlutusV3`, `GOTO`. No cross-language leakage, no invented
  syntax (A7), no embedded UPLC.
- Route behavior is not the legality test, and correctly so: the parse
  rejection (below) is the expected pre-lock-route/locked-surface
  divergence on `TARGET PlutusV3` (ABA-03: the dotted pre-lock spelling is
  `TARGET Cardano.PlutusV3`) — evidence, not a defect (A6).

## Class 3 — Idiomaticity (quality): PASS

- Naming: `CONTRACT Family<Unit><Phrase>` = `FamilyCharli3PullOracle`,
  PascalCase validator `OracleManager`, short `Ctx` — ABA-17, matches the
  fixture's shapes.
- Layout: four-space indent per level (SPENDING/SELECT at 4, CASE at 8,
  comments+REJECT at 12), one statement per line, apostrophe rationale
  comments per arm citing source line ranges — ABA-18, matches the fixture
  and the accepted CU-017 ladder (inspected: identical
  comment+`REJECT "…"` per-arm shape, `CASE ELSE "unsupported redeemer"`
  close).
- Idiom: one `REJECT` message per inexpressible leg, distinct
  human-readable messages, final `"unsupported redeemer"` — exactly
  ABA-22's DO example (CU-017 `.abas:48,57,63,65`), which the review log
  confirms ACCEPT (pilot r2, accepted-pending-route).
- Header key convention (lowercase `unit-id:` … `reviewer:`) matches the
  accepted campaign convention (CU-017 artifact header inspected,
  identical key set and order); the 119-char `purpose:` line matches the
  accepted W7 sibling convention (CU-043: 155 chars, CU-044: 123 chars,
  same dual-purpose disclosure pattern).

## Class 4 — Honesty (blocking): PASS

Every companion claim I could test was tested and held. No overstated
fidelity, no missing limitation, no fabricated verification data.

- Provenance: artifact and source sha256 both re-verified by me (values
  above). Header's source-repo/pin/path/license/base-commit/lane/date all
  match the corpus record and the review task's row data (catalogue
  `contract_catalogue.jsonl` row CC-0059: Aiken, Oracle / data feed,
  Charli3 pull-oracle contracts — read this session).
- Header line citations: ~30 spot-verified against the pinned files, all
  exact (oracle.ak:1-4, 51-207, 65-107, 66, 72-76, 77-82, 84-86, 87-99,
  100-104, 105, 108-188, 109, 189-200, 190, 204-206, 209-541, 216, 228-
  230, 234-241, 250, 252-265, 266-353, 267-268, 270-276, 284-305, 287,
  302-303, 316-321, 322-328, 329-332, 333-343, 344-350, 354-397, 373,
  375-396, 384-395, 399-473, 401-418, 402-411, 419-472, 426-434, 435-
  444, 445-459, 460-469, 470, 476-501, 503-532, 534, 538-540; redeemer.ak
  7-11, 26-33, 35-42; datum.ak 55-59, 66-73, 81-90, 152-154; checks.ak 32,
  79, 193, 235, 261, 349-361, 363, 405, 557-583, 585, 598, 625, 634-642,
  752, 826-837; consensus.ak 10-22, 31-61; multisig.ak 4-52; time.ak
  11-25; nft_based_auth.ak 7-34; protocol_token.ak 11-28). Helper
  characterizations verified against bodies, not just signatures:
  `is_aggstate_expired` is the whole-range `is_entirely_after` over
  price-map index 2 with `or_else(True)`; `validate_dismissing_period` is
  `is_entirely_after(last_update_time + period)`; `get_current_time` is
  the bounded midpoint `(end+start)/2`; `auth_by_nft` is the
  same-address same-token-quantity round trip; `median` is the 1/2
  quantile with round_even; `check_nodes_multisig` is the
  allowed∩signed∩distinct∩≥threshold walk; `find_node_by_signature`
  requires the first signatory among nodes_to_rewards keys.
- LIMITATIONS adabasic section (:50-65): every gap entry corresponds to a
  real surface limitation (checked against ABA-08/13/14/16/20/24 and the
  authority), the net-relation sentence is present and true, and the lane
  uncertainties are candid (license recorded as directed without
  independent verification; header date pinned by the ask vs authored
  2026-10-02; parse route not run in-lane; sibling modules read but not
  separately hashed). Nothing in the audited claims is contradicted by the
  artifact's bytes or the pinned source.
- Precedent citations are honest: CU-017, CU-142 and CU-060 adabasic are
  all recorded ACCEPT in `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
  with the postures the header cites them for (fail-closed ladder;
  no-USES posture; parameters recorded not relocated).

## Class 5 — License/provenance (blocking): PASS

- All twelve A1 header keys present and correct (artifact :1-12): unit-id,
  corpus-row CC-0059, source-repo, source-commit
  b5e1ecdefc6e3aae324d59898884bcab7d6e0335, source-path validators/
  oracle.ak, source-sha256 (verified), license AGPL-3.0-only, purpose
  (dual-purpose disclosure), base-commit 2c2700dcc…, date 2026-09-30,
  lane w7-cu-0059-adabasic, reviewer queued.
- Reviewer field: `queued` (+ a "senior review pending; you never
  self-accept" parenthetical). This is round 1 — coverage.jsonl shows the
  cell `authored-pending-review`, review `queued (W7 r1)` — so plain
  `queued` is the correct value; the parenthetical claims no reviewer id
  and matches the accepted CU-142 precedent and the W7 siblings (CU-043,
  CU-058), so no self-acceptance is implied. Compliant.
- License disclosure (W7 user-ruling promotion, settled by the user
  2026-09-30 — disclosure judged, not the ruling): header records
  AGPL-3.0-only verbatim as directed. I verified the underlying tension
  the unit discloses: the repo's LICENSE is AGPL-3 ("GNU AFFERO GENERAL
  PUBLIC LICENSE Version 3"), the corpus `licenses/Charli3-Official/`
  record carries the same, while `aiken.toml:5` declares
  `license = "Apache-2.0"`; the conflict is disclosed in LIMITATIONS.md
  (cabol/pascard/cardalog uncertainty paragraphs) and the adabasic
  section discloses recording-as-directed without independent
  verification. Honest and complete.

## Class 6 — Parse evidence (blocking): PASS — A6 confirmed

VERIFICATION.md (adabasic section) records: command
`dune exec adabasic -- parse <artifact>` (executed via
`_build/install/default/bin/adabasic`, snapshot copy), exit 1, mechanical
state `parse-rejected-route-prelock`, first diagnostic line
`…/CU-059-charli3-pull-oracle-contracts.abas:199:1: [ABAS-E2101] TARGET
requires a d…`.

My own reproduction, run this session from `/Users/angerman/Projects/zw3rk/cabol`
(no dune build/make; the prebuilt binary was present):

```
$ _build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.abas
/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.abas:199:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT:1
```

Exit 1 and the diagnostic line match the recorded evidence exactly (the
record's truncated tail "requires a d…" continues "dotted target name").
The failing form is `TARGET PlutusV3` at artifact :199 — the locked
fixture's own spelling (`family_vesting_claim.abas:2`), sanctioned by
LD-A3; the route demands the pre-lock dotted spelling. Both A6 conditions
hold: (a) every form is authority-sanctioned (class 2), (b) the failure is
reproduced and logged. `a6_confirmed = true` → accepted-pending-route.

---

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact and the pinned source — both match the
   task/corpus records.
2. Full read of `validators/oracle.ak` (542 lines) and the artifact (245
   lines); ~30 header line-citations verified by sed/grep against the
   pinned files.
3. Companion audit: SOURCE.md, LIMITATIONS.md, VERIFICATION.md read in
   full; adabasic-section claims checked one by one (see classes 1, 4, 5).
4. Sibling-module verification in the pinned snapshot: redeemer.ak,
   datum.ak (:50-95, :150-156), checks.ak (function-location grep of 19
   cited helpers + full reads of :349-361, :557-583, :634-646, :826-837),
   consensus.ak (:10-22), multisig.ak (:4-52), time.ak (:1-30),
   nft_based_auth.ak (:1-34), protocol_token.ak (:11-28).
5. Parse-gate reproduction (command and output above).
6. Style authorities: `sections/adabasic.md` (all 24 rules), locked
   fixture `test/family/locked_fc01/family_vesting_claim.abas` (full
   read), Phase 8 authority HTML grepped for the LD-A3/LD-A4 sanctions.
7. Surface-legality sweep of the artifact: grep for pre-lock/forbidden
   tokens (none), non-comment statement census, file-end/byte check
   (clean `END CONTRACT\n` terminator).
8. Precedents: CU-017 adabasic ladder and header (read), CU-060 adabasic
   shell (read), CU-142 reviewer line; review-log.jsonl verdict lookups
   (CU-017 pilot r2 ACCEPT, CU-142 w4-r1 ACCEPT, CU-060 w5-r1 ACCEPT);
   W7 sibling purpose-line convention (CU-043/044/058).
9. Corpus catalogue row CC-0059 (category/purpose match); repo LICENSE,
   corpus licenses record, `aiken.toml` license field.
10. coverage.jsonl CU-059 x adabasic row: state `authored-pending-review`,
    review `queued (W7 r1)`, reviewer `queued`, parse_exit 1,
    gate_verdict OK — consistent with everything above.

## What I did NOT check

- No `dune build`/`make` (forbidden by the task); the prebuilt
  `_build/install/default/bin/adabasic` existed and ran, and its output
  matches the recorded gate, so no staleness finding arises.
- The other four language routes/artifacts of this unit (out of scope for
  this cell); in particular the cardalog purpose-line divergence is noted
  below as a controller reconciliation item, not re-adjudicated here.
- Claims in the cabol/pascard/karda/cardalog LIMITATIONS sections were
  read but not independently re-verified (only their unit-shared facts —
  provenance, license tension, redeemer/datum shapes — were checked).
- The user's 2026-09-30 license ruling itself (settled by the user; I
  judged the disclosure only, per the task).
- FC00–FC07 example files were not opened directly; the style guide's
  verbatim citations of them were used for the pre-lock DON'T list, and
  the token sweep confirms the artifact contains none of those forms.
- Aiken stdlib v2/v3 `interval.is_entirely_after` semantics were not
  independently derived (no fence is enforced by this artifact, so the
  karda-noted stdlib pin question has no bearing on this cell).
- Sibling modules were read but not separately sha256-hashed (the same
  convention the lane disclosed; only validators/oracle.ak is
  hash-pinned by the corpus).
- Other reviewers' w7-r1 dossiers were not read (bias hygiene).

## Non-blocking observations (no revise round required)

1. **Citation-path shorthand (header :140-142).** "… and compares output
   addresses, :29" — under the header's own convention ("(:N)" is the
   pinned file unless another path is given) `:29` reads as oracle.ak:29,
   which is an import-list line. The intended referent is
   `lib/services/nft_based_auth.ak:29`
   (`let must_pay_nft_back = input.output.address == output.address` —
   verified), i.e. the claim is true and line-exact in the auth module the
   same header cites with full path elsewhere (:84; LIMITATIONS.md:58).
   A one-token fix ("services/nft_based_auth.ak:29") if any future revise
   round touches this artifact; not a scored-class finding because the
   asserted fact is true and the header block data (class 5) is complete
   and correct.
2. **Unit-level posture reconciliation (controller item, per the task's
   W7 rule).** Four languages of this unit render the spending subject;
   the cardalog SOURCE.md purpose line reads "minting+spending". The task
   directs this be treated as a unit reconciliation item, not a per-cell
   defect; this cell's own subject disclosure is consistent with the
   majority posture.
3. **Reviewer-field parenthetical.** `queued (a senior review is pending;
   you never self-accept)` rather than bare `queued`: compliant in
   substance (no reviewer id claimed, no self-acceptance), matching the
   accepted CU-142 artifact and W7 siblings; noting only for convention
   tracking.
