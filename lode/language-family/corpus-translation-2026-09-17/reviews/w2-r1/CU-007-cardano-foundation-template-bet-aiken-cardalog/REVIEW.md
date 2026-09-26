# REVIEW — CU-007-cardano-foundation-template-bet-aiken × cardalog (W2 round 1)

**Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.clog`
- Corpus row: CC-0007 (Cardano Foundation template — Bet (Aiken)), category Bet / wager, license MIT
- Source of record: `cardano-foundation/cardano-templates@cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `bet/onchain/aiken/validators/bet.ak`
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review date 2026-09-26. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W2 review round 1 (campaign plan T-21).
- Bias control: no translator self-report was consulted or reconstructed. The unit's SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims under audit, not proof; every testable claim was re-derived below.

## Checks run (all in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → `4798083ab6a999969a097015c9f4569500e5471e2b49da53e8723e65cdfa55dd` — matches the ask's pinned digest.
2. `shasum -a 256 <corpus bet.ak>` → `fd1bacc7435ee5063eb8ab3930349ce2d4b9d85093561c0bea8261754da24998` — matches the expected source sha256 in the ask, the artifact header (`.clog:6`), and SOURCE.md:9.
3. Read the corpus source `bet.ak` IN FULL (313 lines: validator at 34-152, tests at 154-312).
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.clog:87:56-87:56: invalid character '['` — byte-identical to VERIFICATION.md:28 and the ask's expected first diagnostic line. Line 87 is `:- module(cu007_cardano_foundation_template_bet_aiken, [bet_spend/1]).`; column 56 is the `[` of the export list.
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `…:1:33-1:33: invalid character '['` — the locked fixture itself fails today's pre-lock route, confirming the HARNESS.md baseline (HARNESS.md:74) that the artifact header:84-85 and LIMITATIONS:47 cite.
6. `cat …/bet/onchain/aiken/aiken.toml` → `[[dependencies]] name = "sidan-lab/vodka" version = "0.1.23"` — the CLG-16 pin that makes `valid_after` STRICT is present, confirming LIMITATIONS:50's claim.
7. Repo-wide `.clog` grep (locked fixture + FC00–FC07 cardalog + all corpus `.clog`) for validity relations other than `tx_validity_start`/`tx_validity_lower`/`tx_validity_strict_after` → zero hits — confirming LIMITATIONS:44's "no upper-bound validity relation — repo-wide .clog grep: none exists".
8. Grep for any minting-purpose constructor in the locked fixture, FC00–FC07 cardalog sources, and sections/cardalog.md → none (only a prose comment in FC04 port.clog:1) — confirming the CREATE-arm unrepresentability claim (LIMITATIONS:41).
9. Precedent verification in accepted campaign artifacts: CU-041 `.clog:92-93` carries `tx_validity_start(TxInfo, From), From > LockUntil.` (the exact strict spelling this artifact uses); CU-021 `.clog:91-106` carries the identical fail-closed structure (LD-D3 `:- predicate/argument/determinism` directives, `guess_tag(0).`/`withdraw_tag(1).`, `selected_withdraw/1` out+semidet, tag fact kept with no selecting clause); CU-005 imports `auction_datum_v1`, CU-021 `htlc_datum_v1`, CU-041 `vesting_datum_v1` (the `bet_datum_v1` convention); CU-005's accepted header carries `% purpose: minting+spending` for the same dual-handler repo shape; module names `cuNNN_<slug>` with policy-named entries (`auction_spend/1`, `htlc_redeem/1`, `vesting_unlock/1`) match this artifact's `cu007_cardano_foundation_template_bet_aiken` / `bet_spend/1`.
10. `grep -h "^% lane:" …/*/*.clog | sort | uniq -c` → all 24 W2 cardalog artifacts carry the `w2-cu-XXXX-cardalog` form (W1 accepted artifacts carry the analogous `w1-cu-*` form) — the artifact's `w2-cu-0007-cardalog` is wave-uniform, not an artifact-level deviation from CLG-19.2.
11. `grep -h "^% date:" …/CU-*/CU-*.clog | sort | uniq -c` → all 24 W2 cardalog artifacts carry `2026-09-24` — wave-pinned header date.
12. License: corpus repo `LICENSE` head reads "MIT License / Copyright (c) 2025 Cardano Foundation"; `.corpus-provenance.json` pins commit `cbc86fc5d5a2…` with `license_files: ["LICENSE"]`. Catalogue row CC-0007 = "Cardano Foundation template — Bet (Aiken)", use case "Bet / wager".
13. Foreign-form scan of the artifact (non-comment lines containing `/*`, `#`, `;`, `->`, `!`) → none; all 94 comment lines are `%` comments (CLG-01).
14. Read the style authorities: sections/cardalog.md (CLG-01..CLG-19), the locked fixture `test/family/locked_fc01/family_vesting_claim.clog`, FC05 `dispatch.clog`, FC06 `dispatch.clog`, and spot-checked PHASE8-DESIGN-ACTIONS.html (LD-D1 at line 771, LD-D3 at 815, LD-D4 at 845, `export_validator`/`traversal_bound` quoted at 375-376).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `bet.ak:15-151` was traced:

- **Datum** (`bet.ak:20-27`): `bet_datum/4` in source field order player1/player2/oracle/expiration (`.clog:126`, header:21-22). The empty-bytes `player2` sentinel (`bet.ak:22-24`) is recorded inexpressible (header:23-26; LIMITATIONS:44) — FAM-2/LD-D4 give no bytestring-literal spelling in a key-hash position.
- **Redeemer** (`bet.ak:29-32`): `join_tag(0).` / `announce_tag(1).` in declaration order (`.clog:110-111`), the standard Aiken constructor-tag encoding; LIMITATIONS:50 honestly flags the tag numbering as assumed-from-declaration-order (same treatment as accepted CU-005/CU-017/CU-021). The `winner` payload is a recorded CLG-15 redeemer-payload gap (header:67-69; LIMITATIONS:45).
- **CREATE mint arm** (`bet.ak:38-61`): unrepresentable (no minting-purpose constructor on the locked surface — check 8 above); all six sub-checks recorded by source line (header:33-40; LIMITATIONS:42): one script output (41-47), inline-datum decode (51-52), player1 signature (55), `player2 == ""` (56), `oracle != player1` (58), `valid_before` (59).
- **JOIN** (`bet.ak:79-119`): CLG-17(b) fail-closed — `join_tag/1` kept, no clause selects it (`.clog:97-99` comment, `.clog:110` fact; structure identical to accepted CU-021). Each carried condition is recorded inexpressible with source lines (header:42-56; LIMITATIONS:44): sentinel (106), bet-token identity (82-86), joining-player signature from the new datum (101-108), unchanged oracle/player1/expiration (109-110,116), conflict-of-interest disequalities (112-113), exact doubling (115), `valid_before` (117). The fail-closed reasoning (a tag-only JOIN would authorize an unverified fund transfer, header:52-56) is sound.
- **ANNOUNCE_WINNER** (`bet.ak:125-145`): expressible subset rendered — `just(bet_datum/4)` head matches `expect Some` (126); `tx_signer(TxInfo, Oracle)` is `key_signed(extra_signatories, oracle)` (140) via the imported CLG-06 relation; `tx_validity_start(TxInfo, From), From > Expiration` is `valid_after(validity_range, expiration)` (143) under the STRICT vodka-0.1.23 reading (CLG-16; pin verified, check 6) — and the source's own comment (`bet.ak:141-142`: "valid_after(range, point) <=> range.lower_bound > point") independently confirms the strict reading. Dropped legs all recorded (header:66-71; LIMITATIONS:45): one-output census (130), winner ∈ {player1, player2} (133-136), `player2 != ""` (137), payout NoDatum (138), payout address (139).
- **`else(_) -> fail`** (`bet.ak:149-151`): mapped to ordinary clause failure of the `spending_script` head (header:17-19; LD-D1) — purpose never swapped; the spending purpose is expressed, the mint purpose is a recorded gap (rubric: acceptable IF honestly recorded — it is).
- **Net acceptance relation** (CLG-17): stated in artifact (`.clog:73-78`) and LIMITATIONS:46 — "neither weaker nor stronger" (ANNOUNCE strictly wider; JOIN/CREATE strictly narrower). I independently traced the same relation; the claim is accurate and non-evasive.

No silent simplification found.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned:

- Directive skeleton `module/2` → `use_module(cardano_plutus_v3)` → `use_module(bet_datum_v1)` → `plutus(v3)` → `export_validator(bet_spend/1)` → `traversal_bound(tx_signer/2, signatories_of(1))` (`.clog:87-93`) matches the locked fixture:1-7 exactly (CLG-02/CLG-03/CLG-13).
- LD-D3 supplemental directives `:- predicate/argument/determinism` (`.clog:100-108`) are authority-sanctioned (CLG-12) and precedent-accepted (CU-021:91-99); their pending-route status is disclosed (header:30-31; LIMITATIONS:47).
- Tag facts + `selected_announce/1` over `tx_redeemer_constr/1` (`.clog:110-115`) are the FC05/FC06 dispatch idiom (CLG-08; dispatch.clog:17-21).
- Nested schema head with named ignores `_Redeemer`, `_TxOutRef`, `_Player1`, `_Player2` (`.clog:121-127`) is the fixture form (CLG-04/CLG-05; fixture:10-17).
- `tx_signer/2`, `tx_validity_start/2` used as imported relations without local redeclaration (CLG-06/LD-D3); `From > Expiration` compared after grounding (CLG-07).
- No cut, if-then-else, disjunction, negation, aggregates, Mercury declarations, foreign comments, or cross-language spellings (check 13). Route behavior was not used as the legality test; sanction was judged per form.

## Class 3 — Idiomaticity (quality): PASS

Reads like the locked fixture extended by the canonical dispatch idiom: snake_case policy-descriptive names (CLG-14), once-used `Action` in the entry body exactly as FC05 `fc05_claim` uses `selected_claim(Action)` (dispatch.clog:22), fixture-style explanatory comments, provenance block first (CLG-01). No non-idiomatic-but-legal constructs found; no rule ids to cite against it.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md against reality (checks 1-14): source sha256, license MIT, vodka 0.1.23 pin, repo-wide absence of an upper-bound validity relation, absence of a minting-purpose constructor, datum-module and fail-closed precedents, strict-spelling precedent (CU-041), HARNESS.md baseline, and the recorded parse diagnostic — all confirmed. Fidelity is not overstated (the artifact claims only an expressible subset plus a strictly-wider ANNOUNCE leg, disclosed in both directions); limitations are comprehensive; verification data reproduced byte-for-byte. Lane uncertainties (LIMITATIONS:50) are disclosed, not hidden.

## Class 5 — License/provenance (blocking): PASS

Header carries all A1 fields (`.clog:1-12`): unit id, corpus row, repo, pinned commit, path, source sha256 (verified), license MIT (verified), purpose `minting+spending` (source purpose; matches accepted CU-005 convention for the same repo shape), base commit, date, lane, reviewer. `% reviewer: queued` is correct — this artifact has not been through an earlier review round. Lane id and header date are wave-uniform work-order-pinned values (checks 10-11), not artifact-level defects.

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed = true

VERIFICATION.md:25-28 records command, exit 1, mechanical state `parse-rejected-route-prelock`, and the exact first diagnostic line; I reproduced both (check 4: exit 1, `CLOG-LC2-E-PARSE …:87:56-87:56: invalid character '['`). A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned (fixture skeleton + LD-D3 supplemental directives + FC05 dispatch idiom + CLG-16 strict validity spelling — class 2 above), and (b) the parse failure is reproduced and logged, and matches the locked fixture's own baseline rejection (check 5). Accepted-pending-route is the correct disposition.

## Non-blocking observations (no correction required)

1. The cardalog LIMITATIONS section does not note that the source's Aiken test blocks (`bet.ak:154-312`, mocktail/virgin harness) are untranslated host-side test code; the cabol (:35), karda (:61), and pascard (:81) sections record this explicitly. Tests carry no on-chain policy, so there is no fidelity consequence — noted for controller awareness only.
2. The JOIN continuing-output census (`bet.ak:94`) and inline decode (`bet.ak:101`) are covered by the general "no output-shape relation reaches it" statement rather than by individual line citation; JOIN is fail-closed, so there is no acceptance-relation consequence.
3. Header `% date: 2026-09-24` vs SOURCE.md "Translation date: 2026-09-26": the header date is uniform across all 24 W2 cardalog artifacts (work-order-pinned; the sibling adabasic lane uncertainty note states "verbatim from the work order"); SOURCE.md is controller-assembled. Wave-level reconciliation matter, not an artifact finding.

## What I did NOT check

- I did not execute or compile the corpus repository (read/hash only, per law); the vodka `valid_after` semantics are credited from the CLG-16 pin, the style guide's recorded adjudication, and the source's own comment at `bet.ak:141-142` — not from running vodka.
- I did not verify the existence or shape of the product schema modules `cardano_plutus_v3`/`bet_datum_v1` (unresolvable at base by design — CLG-15's product-schema row; pending-route regardless).
- I did not run any build (`dune build`/`make` prohibited); the prebuilt `_build/install/default/bin/cardalog` was used as found.
- I did not review the four sibling-language artifacts of this unit except as cross-check evidence for shared conventions (SOURCE.md per-language sections, precedent units).

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max. Review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review date 2026-09-26. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W2 review round 1 (plan T-21).
