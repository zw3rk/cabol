# W4 round-1 senior review — CU-056-cardano-swaps × cardalog

**Verdict: ACCEPT** (accepted-pending-route per A6: `a6_confirmed = true`, route rejects on a locked-surface form)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.clog`
- Artifact sha256 (recomputed this session): `cee839860323c30efc5a6d0199f8d553826df5f8886995c963ba42c420d21a06` — matches the ask and the `CU-056-cardano-swaps` × cardalog coverage row (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, lane `w4-cu-0056-cardalog`, state `authored-pending-review`).
- Reviewer identity: GLM-5.3, `account:zai-individual-coding-plan/GLM-5.3`, fresh context,
  reasoning max, 2026-09-28 — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md "Fourth review-provider substitution — 2026-09-28 (GLM-5.3 for the W3-r1
  remainder)"), extended to the W4 r1 round. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4 review round 1 (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
  Style authority: `sections/cardalog.md` (CLG-01..CLG-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog`, FC00–FC07 canonical examples.
- Bias control: the translator's self-report was not in the repo and was not requested or
  reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md claims were audited against
  reality and credited only where independently reproduced.

## Source of record — verified

- Local source: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/fallen-icarus/cardano-swaps/5657d09c2f85/aiken/validators/two_way_swap.ak` — read in full (303 lines).
- sha256 recomputed: `f3e6965eb4817d44d2ba2055c4f5d5c4e7c5344f9fa22f5374b1edcbf553c9f8` — matches the ask, the artifact header line 6, and SOURCE.md line 9.
- Licence verified: `…/5657d09c2f85/LICENSE.md` head is "Apache License / Version 2.0" — matches header line 7. Permissive; no GPL/AGPL hygiene issue (A8).
- Catalogue row verified: `…/catalogue/tables/contract_catalogue.csv` line 57 — `CC-0056, … Cardano Swaps, … DeFi / exchange …`; the pinned file's own purposes (spend + publish/mint/withdraw) are strictly more precise than the row's coarse "Spending + minting" summary — the header's `spending+certifying+minting+rewarding` is the correct file-level reading.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `two_way_swap.ak` is either traced in the artifact or
recorded as a gap with exact citations; I verified every citation against the corpus files.

Traced and correct:

- Purpose: source carries `swap_script` spend (two_way_swap.ak:18) and
  `beacon_script(dapp_hash)` with publish (certifying, :201-209), mint (:212-253), withdraw
  (rewarding, :256-302). Artifact purpose `spending+certifying+minting+rewarding`
  (artifact:8) — no purpose swapped; the spending boundary is narrowed exactly by the
  `spending_script/2` head (artifact:226, CLG-03/LD-D1).
- Four-branch redeemer dispatch: `SpendWithMint/SpendWithStake/TakeAsset1/TakeAsset2` in
  Aiken declaration order = tags 0/1/2/3, verified against
  `lib/cardano_swaps/two_way_swap/types.ak:22-27`; artifact tag facts at :199-202 match.
- Datum gate: `expect Some(SwapDatum{…})` at two_way_swap.ak:28,50,94-107,160-173 →
  `just(swap_datum(…))` in every clause head; the 12 fields are in the exact source order
  (types.ak:5-20): beacon_id, pair_beacon, asset1_id, asset1_name, asset1_beacon, asset2_id,
  asset2_name, asset2_beacon, asset1_price, asset2_price, prev_input, expiration
  (artifact:227-231). Nothing/malformed datum = ordinary clause failure — the source's
  `expect` failure path.
- The `taking_asset2` `False`/`True` flags (two_way_swap.ak:127/193) are distinguished per
  leg in comments (artifact:251, 269-271) with the offer/ask split cited at utils.ak:525-530
  — verified exact.

Gaps — every one recorded in both the header (artifact:74-108) and LIMITATIONS.md
cardalog §76-93, with citations I verified line-exact against
`lib/cardano_swaps/common/utils.ak` and `lib/cardano_swaps/two_way_swap/utils.ak`:

- staking_credential_approves (common/utils.ak:36-59 — exact span; None→True :45,
  VerificationKey→extra_signatories :50, Script→withdrawals key :53, Pointer→False :57):
  recorded, both Spend arms.
- has_beacon_script_minting_execution (:71-76) and has_beacon_script_staking_execution
  (:78-86): recorded.
- valid_swap (utils.ak:480-592 — exact span): expiration backing (:517-522 exact),
  offer/ask split (:525-530 exact), extract_ask_and_offer_quantity (:79-212 exact),
  swap_output_value continuing-output discovery (:401-477 exact), ada-deposit rule
  (:569-577 exact), price bound (:582-585 exact), ask guard (:588-591 exact): all recorded.
- beacon_destination_check (utils.ak:322-396 exact) + valid_swap_output (:215-317 exact),
  inline-datum requirement (parse_datum :28-36 exact), generate_pair_beacon (:54-66 exact,
  empty-id→`00` substitution at :58-59), generate_asset_beacon (:70-74 exact), 1-min
  granularity (:256-262 exact), compare_asset_config (common/utils.ak:61-69 exact): all
  recorded.
- dapp_hash parameter: recorded only, not relocated, no hex literal fabricated
  (artifact:131-137; LIMITATIONS:88) — CLG-19.3 compliant.
- beacon_script three legs: no clause, header-carried reject-all. Matches the accepted
  CU-051 two-validator disposition (`CU-051-encoins-core-aiken.clog:142-143` "The minting
  policy (validator 1) has no clause here; see the header") — verified precedent.
- Net acceptance relation (CLG-17): "weaker than the source on all four spending branches …
  strictly stronger on the three beacon_script purposes" (artifact:119-129; LIMITATIONS:87).
  Independently re-derived: the artifact accepts any Constr-tag∈{0..3} spend over a present,
  12-field datum — a strict superset of each source branch's accept set (source = tag ∧
  datum ∧ gapped conditions) → weaker, correct; no clause matches a certifying/minting/
  rewarding purpose → accepts nothing there while the source conditionally accepts →
  strictly stronger, correct. The sentence is present and accurate.

The source contains no key-hash/txid literals; the only numeric policy literal (60000,
utils.ak:260) sits inside the gapped mint leg and is recorded. No silent simplification
found.

## Class 2 — Surface legality (blocking): PASS

Complete program surface enumerated by stripping comments/directives (command below): 4 tag
facts, 4 `selected_*` clauses, 4 `swap_spend/1` clauses. Every form sanctioned:

- `:- module/2`, `:- use_module(cardano_plutus_v3).`, `:- use_module(swap_datum_v1).`,
  `:- plutus(v3).`, `:- export_validator(swap_spend/1).` — the locked fixture skeleton
  (fixture:1-6; CLG-02).
- `:- predicate/1`, `:- argument/3`, `:- determinism/2` — LD-D3 authority-sanctioned
  supplemental forms (CLG-12), pending-route status noted in LIMITATIONS:90. The `integer`
  type token for tag relations is the mass campaign convention (50+ accepted artifacts,
  grep below).
- Tag facts + `selected_*(Action) :- tx_redeemer_constr(Action), *_tag(Action).` — the
  FC05/FC06 dispatch idiom (FC05 `dispatch.clog:17-21`; CLG-08), pending-route noted
  (LIMITATIONS:89).
- Head `script_context/3` + `spending_script/2` + `just/1` + `swap_datum/12` — the fixture
  head shape (fixture:10-17; CLG-03/CLG-04).
- Named underscore ignores, each name occurring exactly once per clause (CLG-05) — no
  `_Foo` reuse.
- Percent comments only; ASCII-only; banned-form sweep clean (no `!`, `;`, `->`, `/* */`,
  `#`, `not`, `\+`, `findall/forall/bagof/setof/once`, `assert/retract/call/=/..`, Mercury
  `pred … is`, `:- import/include/purpose`, no second module).
- No `traversal_bound` declared — correct: no clause enumerates (only semidet tests);
  unused bounds are located errors (LD-D2, CLG-13).
- The route-rejected construct is `[` in the module export list (artifact:164 col 32) — a
  byte-identical class of form to fixture:1's `[claim/1]`, i.e. the documented HARNESS.md
  baseline rejection of the locked surface. Not an unsanctioned construct (A6).
- The wave-relevant minting-composition hazard (FC04 forms under a v3 pragma) does not
  arise: the artifact contains no minting forms at all — the beacon mint leg has no clause,
  which is the sanctioned disposition.

## Class 3 — Idiomaticity (quality): PASS

- Reads as the locked fixture skeleton + FC05 dispatch + corpus house style: module
  `cu056_cardano_swaps` follows the campaign `cu<NNN>_<slug>` convention (grep below);
  entry `swap_spend/1` is policy-descriptive snake_case (CLG-14); datum module
  `swap_datum_v1` follows `vesting_datum_v1` (fixture:3).
- One clause per case with identical heads differing only in `selected_*` — CU-097's
  accepted two-clause entry shape (`CU-097-mesh-swap.clog:104-122`), generalized to four.
- All-twelve-underscore datum binding for legs where every field feeds only gapped checks
  is CU-097:108's exact pattern (`just(swap_datum(_Initiator, _ToProvide, …))`).
- Header structure (provenance → source summary → CLG-15 gap inventory → CLG-17 posture →
  CLG-19 parameters → CLG-02 skeleton notes) matches CU-051/CU-201 accepted house style.
- No non-idiomatic-but-legal constructs found; no rewrite suggestions required.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated, none fabricated:

- Artifact sha256 and source sha256 recomputed — match (commands below).
- Parse gate reproduced byte-exactly (Class 6 below) — VERIFICATION.md:39-42 is faithful.
- All helper-file line citations checked against the pinned corpus files — exact, with one
  trivial exception recorded as observation O-1 (comment-only, non-policy-bearing).
- "no attested relation reads tx inputs" / address-credential sweeps — corroborated by the
  CU-113 header (`CU-113-…clog:56-60` "no attested relation reads inputs at all …
  addresses/credentials … unexposed") and CU-089 ("No upper-bound validity relation exists
  on the locked surface", :58-61).
- "a would-be minting_script/1 … unattested in every canonical .clog" — verified by grep
  across all corpus `.clog`, the locked fixture, and FC00–FC07: only `spending_script(`
  (144×) and `validate_script(` (3×) exist as purpose constructors.
- Net-relation sentence independently re-derived — accurate (Class 1).
- Lane claim "this lane ran no builds, parsers, or compilers" (artifact:159-162) is
  consistent with VERIFICATION.md recording the controller-executed gate; nothing in the
  unit contradicts it.

## Class 5 — License/provenance (blocking): PASS

Header (artifact:1-12) carries all required fields, each verified: unit id, corpus row
CC-0056 (catalogue match), repo/pin/path, source sha256 (recomputed), Apache-2.0 (verified
in the pinned repo's LICENSE.md), purpose (file-level accurate), base commit (matches
campaign pin), date 2026-09-28, lane `w4-cu-0056-cardalog` (W4 convention — 18 `w4-`
cardalog lanes in the corpus), reviewer `queued (a senior review is pending; you never
self-accept)` — the majority campaign form (55/100 artifacts) and correct for a round-1
artifact (coverage row `review: queued (W4 round 1)`). SOURCE.md mirrors all fields.
SOURCE.md's "Category / wave: … W2" is reconciled by `waves/W4-selection.md:32-35`, which
records CU-056's W2 tag and its slide to W4 — both statements are true, no inconsistency.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md cardalog section records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the full diagnostic. Reproduced this session from the
repo root:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.clog:164:32-164:32: invalid character '['
$ echo $?
1
```

Exit 1, diagnostic identical to VERIFICATION.md:42 and to the coverage row's `diagnostic`.
Line 164 col 32 is the `[` of the module export list — a locked-fixture form (fixture:1),
the documented pre-lock route rejection class (style guide stratum-1 note; HARNESS.md
baseline). This is A6 evidence, not a defect.

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (Class 2 inventory). (b) The parse failure is reproduced and logged
(above; VERIFICATION.md).

## Checks run (all executed this session, repo root unless noted)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.clog` → `cee83986…d21a06` (match).
2. `shasum -a 256 …/repositories/fallen-icarus/cardano-swaps/5657d09c2f85/aiken/validators/two_way_swap.ak` → `f3e6965e…5c9f8` (match).
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE: …:164:32-164:32: invalid character '['` (reproduction above).
4. Read in full: the artifact (291 lines), two_way_swap.ak (303), lib two_way_swap/types.ak (31), lib two_way_swap/utils.ak (593), lib common/utils.ak (87), lib common/types.ak (15), locked fixture, FC05 dispatch.clog, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. `grep -vE '^[[:space:]]*%|^[[:space:]]*:-|^[[:space:]]*$' <artifact>` — full program-line inventory (4 facts + 4 dispatch clauses + 4 entry clauses).
6. Banned-form sweep (`!`, `;`, `->`, `/*`, `#`, `not(`, `\+`, findall/forall/bagof/setof/once, assert/retract/call/`=/..`, `pred `, `is nondet`, `:- import/include/purpose`) over non-comment lines → CLEAN; non-ASCII sweep → CLEAN.
7. `grep -rhoE '[a-z_]+_script\('` over all corpus `.clog` + fixture + FC00–FC07 → only `spending_script(` 144×, `validate_script(` 3× (no minting/certifying/rewarding constructor exists).
8. Convention greps: `^:- module(` (campaign module naming), `^% lane:` (18 `w4-…-cardalog` lanes incl. this one), `^% reviewer:` (55× the exact `queued (a senior review is pending…)` form), `^:- argument(` (`integer` in/out tag-declaration convention), `tx_redeemer_constr` precedent set.
9. Licence: `head LICENSE.md` at the pinned repo → Apache 2.0; catalogue row CC-0056 read (`contract_catalogue.csv:57`).
10. Coverage row cross-check: `grep '"CU-056-cardano-swaps"' corpus-idiomatic/cardano-2026-08-29/coverage.jsonl | grep cardalog` → hash/lane/state/review-queued all consistent.
11. `waves/W4-selection.md:32-35,67` — CU-056 W2→W4 slide record.

## What I did NOT check

- The four sibling-language artifacts of this unit (cabol/pascard/adabasic/karda) and their
  VERIFICATION.md entries — out of scope for this cardalog review; their parse-gate lines
  were not reproduced.
- The controller's "90/90 provenance_ok" claim (SOURCE.md:15) beyond this unit's own
  provenance, which I did verify.
- Cross-language unit consistency of the row-subject choice (CLG-18): the cardalog artifact
  renders the expressible spending boundary and header-carries the beacon legs — internally
  consistent and CU-051-precedented; whether the sibling languages made the same subject
  split is the controller's per-unit reconciliation, not scoreable from this artifact alone
  (the pascard LIMITATIONS:41 self-discloses the same two-validator split for that lane).
- No builds, `dune`, or `make` were run (prohibited); the route binary
  `_build/install/default/bin/cardalog` existed and executed (symlink to
  `src/cardalog/cardalog_main.exe`, snapshot 2026-09-28 17:33).
- Runtime Aiken constructor indices for SwapRedeemer (no execution permitted); tag order
  0-3 rests on Aiken declaration-order semantics and types.ak:22-27, the recorded CU-005/
  CU-089/CU-095 campaign convention.

## Non-blocking observations (no revise required)

- **O-1 (citation nit):** header artifact:23 and :171-172 cite the beacon-redeemer
  backward-compat comment as "types.ak:29-32"; the comment occupies
  `lib/cardano_swaps/two_way_swap/types.ak:29-31` (file is 31 lines). Off by one trailing
  line on a non-policy-bearing comment; claim content itself accurate.
- **O-2 (reconciliation note):** SOURCE.md:5 "Category / wave: DeFi / exchange / W2" vs
  :14 "Wave W4" — both true per waves/W4-selection.md:32-35 (W2 tag, slid to W4). No action.

## Verdict rationale

Zero findings in all six rubric classes. Fidelity gaps are exhaustively recorded with
line-exact citations; the surface is entirely authority-sanctioned; the idiom matches the
locked fixture, FC05, and the accepted CU-005/CU-009-adjacent/CU-051/CU-097 precedents; the
honesty audit found every testable claim true (one trivial off-by-one comment citation);
provenance is complete and verified; the parse gate is recorded and reproduced exactly.
`a6_confirmed = true` with the route rejecting on the locked module-export-list form —
ACCEPT, recordable as accepted-pending-route (A6).
