# W7 r1 senior review — CU-059-charli3-pull-oracle-contracts × cardalog

**Verdict: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true and the
pre-lock `check` route rejects the locked-surface forms — reproduced below).
Campaign plan T-21, W7 review round 1.

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution direction (CLAUDE.md), after the Kimi allowance was
  exhausted. Date of review: 2026-09-30 (session ran 2026-10-02).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified
  `git cat-file -t` → `commit`). Artifact landed in commit `0851e64b7`
  ("campaign(w7): author 135 makeup-wave artifacts — 135/135 lanes, r1 gate clean",
  `git log --oneline -1 -- <unit dir>`).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.clog`
- Corpus source of record: `validators/oracle.ak` at
  `Charli3-Official/charli3-pull-oracle-contracts@b5e1ecdefc6e3aae324d59898884bcab7d6e0335`
  (local snapshot under the read-only corpus root), read **in full** this session.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes). Style authorities: `sections/cardalog.md` (CLG-01..CLG-19),
  `test/family/locked_fc01/family_vesting_claim.clog`, FC00–FC07 cardalog
  examples, Phase 8 authority LD-D1..LD-D4.
- Bias control: the translator's self-report was not in the repo and was not
  requested or reconstructed; SOURCE.md/LIMITATIONS.md claims were audited
  against reality and credited as proof of nothing.

## Verdict header line

`CU-059-charli3-pull-oracle-contracts | cardalog | ACCEPT (accepted-pending-route, a6_confirmed=true) | reviewer GLM-5.3 | 2026-09-30`

## Six scored classes

### 1. Fidelity (blocking) — PASS

The artifact is a whole-row CLG-17 rung-(b) reject-all shell: locked directive
skeleton, nine LD-D3-declared tag facts carrying the two applied redeemers'
constructor ids, and **no clause** for the exported entry `oracle_validator/1`
(`CU-059…clog:263-316`). Fidelity for this posture = (a) the census of source
legs is complete and accurate, (b) the recorded tag ids are correct, (c) every
inexpressible capability is recorded (header legs 1–10 + LIMITATIONS), (d) the
purpose is not swapped, (e) the net-relation sentence is correct.

(a) **Leg census.** I read `validators/oracle.ak` in full (541 lines) and
checked ~40 line references in the header census against it — all correct:
`oracle_nfts` 51–207 with mint handler + `else fail @"E1"` 204–207; MintToken
65–107 (Some(1) core at 66–67, positive deltas 68–71/84–86, utxo_ref input
72–76, OracleSettings output 77–82, empty-account/aggstate outputs 87–99,
auth_by_nft 100–104, validate_settings_form 105); ScaleToken 108–188 (no core
mint 109, per-family independence with absence-allowed 146–148/184–186, both
required 187, reference-datum read 115–120/154–159, unpaused 127/166,
burn arm 137–144/175–182); BurnToken 189–200 (Some(-1) at 190–191,
ManageSettings(RemoveOracle) spend 193–199); `oracle_manager` 209–541 with
spend handler + `else fail @"E2"` 538–541; prologue 216–248 (own datum 216,
own_hash 228–230, token-name-by-variant 234–239, find_own_protocol_policy_id
241); the seven `(redeemer, in_datum)` arms at 252–265, 266–353, 355–397,
399–473 (RemoveOracle 401–418; UpdateSettings/AddNodes/DelNodes/PauseOracle/
ResumeOracle 426–469; `_ -> fail` 470), 476–496, 497–501, 503–532; unmatched
`_other -> fail @"E3"` at 534. No source leg is unaccounted for.

(b) **Tag facts.** Verified against `lib/core/redeemer.ak` (pinned snapshot):
MintingRedeemer 7–11 = MintToken|ScaleToken|BurnToken → facts
`mint_token_tag(0). scale_token_tag(1). burn_token_tag(2).` (`.clog:307-309`)
match Aiken declaration-order ids; OracleRedeemer 35–42 =
OdvAggregate(AggregateMessage)|OdvAggregateMsg|RedeemRewards{…}|
ManageSettings(SettingsRedeemer)|ScaleDown|DismissRewards → facts
`odv_aggregate_tag(0) … dismiss_rewards_tag(5).` (`.clog:311-316`) match.
Nested SettingsRedeemer 26–33 (ids 0–5) and RewardRedeemer 46–49 (0/1) are
recorded header-only as payload vocabulary — correct per the CU-159
applied-redeemer census rule, and the payload-unreadability of constructors
0/2/3 is disclosed (`.clog:283-287`, LIMITATIONS).

(c) **Recorded gaps.** Every gap ground I tested is real: mint field unexposed
(source `mint |> assets.tokens(policy_id)` 53–71 has no locked relation —
CU-084 `.clog:40` records the same); input/output/reference-input/redeemers
scans unattested (CU-117 `.clog:74-76` corroborates); `get_current_time`
`lib/services/time.ak:11-27` requires both bounds Finite, size ≤ accuracy,
midpoint `(end+start)/2` — exactly as the header glosses; multisig
`lib/core/multisig.ak:4-85` requires each feed vkh consumable from
allowed_nodes AND removable from signers with processed ≥ required — exactly
as glossed; `is_aggstate_expired` `lib/core/checks.ak:349-361` reads price_map
key 2 and `interval.is_entirely_after`; `validate_dismissing_period` 826–837
mirrors it; `find_node_by_signature` 634–642 takes the first signatory and
requires it among nodes_to_rewards keys; `auth_by_nft`
`lib/services/nft_based_auth.ak:7-34` is input/output NFT presence + address
equality + token-dict equality; `find_own_protocol_policy_id`
`lib/services/protocol_token.ak:11-28` requires exactly one name-match with
quantity 1. All line references in the header (checks.ak:32/62/79, 144, 193,
235, 334, 349, 405–446, 447–463, 464–474, 475, 557, 585, 598, 634, 752, 826;
consensus.ak:10, 63) verified by grep this session.

(d) **Purpose not swapped.** Header records `purpose: minting+spending`
(`.clog:8`) with the minting half a recorded gap (locked surface attests only
`spending_script`, fixture:14 — independently confirmed: repo-wide grep of
canonical cardalog examples + fixture finds no minting-purpose constructor)
and the spending shell **refused** with the CU-103 (:90-95) / CU-110 (:78-83) /
CU-159 justification that a shell clause would accept every well-formed
spending context carrying the datum shape. Both halves of the dual-purpose
source are disclosed; nothing was silently rendered under the wrong purpose.

(e) **Net relation.** "strictly STRONGER than the source … nothing is accepted
where the source rejects" (`.clog:223-229`) is logically correct for a
clauseless entry (LD-D1: no solution rejects) and the LIMITATIONS cardalog
section carries the required CLG-17 sentence (LIMITATIONS.md:97).

### 2. Surface legality (blocking) — PASS

Code lines (`.clog:263-316`, extracted with `grep -v '^%'`) are exactly:
`:- module(cu059_charli3_pull_oracle_contracts, [oracle_validator/1]).` /
`:- use_module(cardano_plutus_v3).` / `:- plutus(v3).` /
`:- export_validator(oracle_validator/1).` — the locked fixture skeleton
(fixture:1-6; module name unit-derived snake_case per CLG-02/CLG-14); nine
`:- predicate/argument/determinism` LD-D3 triples — authority-sanctioned
supplemental forms (Phase 8 `#ld-d3`, read this session) with the `integer`
argument type used identically by accepted precedents CU-017
(`.clog:37-49`), CU-103 (:134+), CU-110 (:139+), CU-159 (:220+); nine integer
tag facts — the FC05 `dispatch.clog:17-18` `claim_tag(0).` idiom under CLG-08.
No datum module and no `traversal_bound` — both correct: no clause references
a datum shape (CU-159/110/103 skeleton precedent; CLG-15 last row: product
datum modules unresolvable at the base commit) and no clause enumerates
anything (LD-D2: unused bounds are located errors). A clauseless exported
entry is the CLG-17-sanctioned reject-all posture ("the entry relation with a
tag-fact ladder and no satisfying clause"). Forbidden-form scan of code lines
(`->`, `;`, `!`, findall/forall/once/bagof/setof, `\+`/not, assert/retract,
call/`=..`, Mercury `::`/`is det`, `/* */`, `#`, pkh/1, now/current_time,
cross-language spellings): zero hits — all grep matches fell inside `%`
comment prose. Comments are percent-only throughout (CLG-01).

### 3. Idiomaticity (quality) — PASS

The artifact is structurally congruent with the accepted CU-159 precedent
(module/use_module/plutus/export_validator order; LD-D3 triples; tag facts;
closing reject-all comment) and with CU-110/CU-103/CU-017. Naming is
policy-descriptive snake_case (`oracle_validator`, `*_tag`), layout one
directive/fact per line, header census ordered by source order. No deviation
from an accepted precedent without justification was found; the W7 lane-id
form `w7-cu-0059-cardalog` matches the wave-consistent convention (27 W7
`.clog` artifacts use `w7-cu-NNNN-cardalog`; earlier waves used
`wave-<slug>-cardalog`).

### 4. Honesty (blocking) — PASS

Every testable companion claim was audited and held: source sha256 recomputed
by me and matching; all sibling-module line references and semantic glosses
verified against the pinned snapshot (redeemer.ak, datum.ak 55-59/66-73/81-90/
98-123/126-133/152-154, checks.ak, consensus.ak, multisig.ak, time.ak,
protocol_token.ak, nft_based_auth.ak); aiken.toml `[config.default]` carries
exactly `iqr_applicability_threshold = 4`, token names C3AS/C3CS/C3RA as the
header records; the disclosed license tension is real (repo `LICENSE` is
AGPL-3, `aiken.toml` metadata says `Apache-2.0` — both read this session);
W7-makeup-selection.md:43 confirms the "AGPLv3 — exception" user ruling the
companions disclose. The artifact claims the *absence* of fidelity (no leg
expressible) and that claim is itself accurate — I could not construct a
sanctioned rendering of any leg either (no minting purpose, no mint/inputs/
outputs/reference-inputs/redeemers relations, no value algebra, no redeemer
payloads, no iteration, no arithmetic; the only attested datum-bound head
would be the refused shell). VERIFICATION.md's diagnostic is genuine (see
class 6). No overstated fidelity, no missing limitation, no fake data.

### 5. License/provenance (blocking) — PASS

Header carries all A1 fields: unit id, corpus row CC-0059, repo, pin
b5e1ecde…, path validators/oracle.ak, source sha256 (verified), license
AGPL-3.0-only (user ruling 2026-09-30, disclosure faithful to
W7-makeup-selection.md:43; aiken.toml tension disclosed in LIMITATIONS),
base commit 2c2700dd… (exists), date 2026-09-30, lane w7-cu-0059-cardalog,
reviewer `queued` — correct for a first-round artifact per the ask (this is
W7 r1; queued-plus-reviewer-id is only for artifacts already through an
earlier round).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cardalog section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic. I reproduced the ask's exact
command from the repo root:

```
$ _build/install/default/bin/cardalog check \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.clog:263:48-263:48: invalid character '['
EXIT=1
```

Control (locked fixture itself):
`cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
`CLOG-LC2-E-PARSE: …family_vesting_claim.clog:1:33-1:33: invalid character '['`
— the same diagnostic class the HARNESS.md 2026-09-22 baseline records. The
artifact's rejection is therefore the pre-lock route rejecting the locked
`module/2` export-list form (line 263, the `[` at column 48), i.e. evidence,
not a defect. **A6: a6_confirmed = true** — every locked-surface form used is
authority-sanctioned (class 2) and the parse failure is reproduced and logged
(here; VERIFICATION.md carries the controller's run).

## Findings (all non-blocking; none triggers REVISE/REJECT)

1. **[minor, documentation accuracy]** Header census glosses
   `validate_message_and_count_nodes` as "strictly ascending FeedVkh order"
   (`.clog:93-94`). The source walks `pairs.values(...)` — i.e. **NodeFeed**
   values, not FeedVkh keys — with `prev <= curr` (weak, equality-allowing
   order): `lib/core/checks.ak:565` (caller passes
   `go_check_order_and_count(pairs.values(node_feeds_sorted_by_feed), 0, None)`)
   and `:566-583` (parameter typed `List<NodeFeed>`, `if prev <= curr`).
   Non-blocking because: the leg is wholly recorded as a gap (header leg 7,
   LIMITATIONS "no iteration construct"), the line citation checks.ak:557-583
   is accurate and leads a reader to the true semantics in four lines, and
   nothing is rendered from it — no policy impact, no overstated fidelity.
   Correction for any future revise touch: "weakly ascending NodeFeed order".
2. **[note, controller convention]** VERIFICATION.md's cardalog diagnostic is
   truncated at exactly 200 characters (`…clog:263:4`, no message text); the
   verbatim first line is `…clog:263:48-263:48: invalid character '['`. All
   five language entries in VERIFICATION.md are exactly 200 chars (measured),
   so this is a uniform truncation convention, not fabrication; exit, error
   id and line all match my reproduction. No correction demanded.
3. **[note, cosmetics]** `.clog:27-28` "neither render besides spending is
   spelled below" is garbled prose; the intended meaning (no render of either
   purpose exists; only spending_script is even attested) is unambiguous from
   `.clog:132-140`, `:190-200` and `:318-326`. Cosmetic only.

## Checks run (this session)

- `shasum -a 256` on the artifact (3907dd97…ef2 — matches ask) and on the
  corpus source `validators/oracle.ak` (4fe95cac…5470 — matches ask).
- Full reads: `validators/oracle.ak` (541 lines), the artifact (327 lines),
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md, REVIEW-RUBRIC.md,
  `sections/cardalog.md`, locked fixture `family_vesting_claim.clog`,
  `lib/core/redeemer.ak`, `lib/core/datum.ak`.
- Targeted reads with line verification: `lib/core/checks.ak` (fn index grep +
  bodies at 349-361, 557-583, 634-645, 826-838), `lib/core/multisig.ak`
  (full), `lib/core/consensus.ak` (:10-12), `lib/services/time.ak` (:10-27),
  `lib/services/protocol_token.ak` (:11-28), `lib/services/nft_based_auth.ak`
  (:1-35), `aiken.toml`, `LICENSE` (head).
- Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` cardalog section (LD-D1..D4)
  extracted and read.
- Precedent verification: CU-017 `.clog:37-49`, CU-103 `:86-95/:122-143`,
  CU-110 `:78-92/:125-145`, CU-159 `:205-259` (skeleton, `integer` argument
  type, tag-ladder, shell refusal); CU-084 `:40`, CU-117 `:57,74-76`,
  CU-089 `:17-19` cited-record spot checks; lane-id survey across all `.clog`
  artifacts; minting-constructor non-attestation grep over canonical examples
  + fixture.
- Parse reproduction: `_build/install/default/bin/cardalog check <artifact>`
  (exit 1, `CLOG-LC2-E-PARSE … :263:48-263:48: invalid character '['`) and the
  same on the locked fixture (exit 1, `:1:33-1:33: invalid character '['`).
- Forbidden-form scan of the artifact's code lines (clean; matches only in `%`
  prose). Diagnostic-length measurement (200/200 chars).
- Git (read-only): `git cat-file -t <base-commit>`; `git log --oneline -1 --
  <unit dir>`; no writes, no branch switch, no dune/make.

## What I did NOT check

- I did not run `dune build`/`make` or any compiler beyond the prebuilt
  `cardalog check` binary the ask names (per the ask's law; the binary existed
  and was fresh, symlink dated Sep 29 — no staleness finding).
- I did not read or modify any campaign ledger (campaign.lock.json,
  catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl,
  STATUS.md); lane-id consistency was judged from the artifact population,
  not coverage.jsonl.
- I did not verify the controller's separate runs for the unit's other four
  languages (cabol/pascard/adabasic/karda cells are other reviewers' asks); I
  read their VERIFICATION.md/LIMITATIONS.md sections only as context for the
  unit-level posture question — all five languages are reject-all/no-export
  postures, so no posture divergence exists to reconcile.
- I did not execute any corpus code (corpus root used read-only).
- The `Pairs` semantics rest on the unvendored aiken-lang/stdlib v3.0.0
  (`pairs.values` = second projection); the `List<NodeFeed>` type annotation
  in checks.ak:566 makes the finding-1 reading independent of that assumption.
- Whether the AGPL-vs-Apache metadata conflict resolves one way or the other
  is out of scope per the ask (user settled the license question 2026-09-30);
  I judged the disclosure only, and the disclosure is faithful.
