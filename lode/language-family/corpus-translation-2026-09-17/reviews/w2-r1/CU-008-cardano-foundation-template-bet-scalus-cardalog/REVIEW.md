# REVIEW — CU-008-cardano-foundation-template-bet-scalus × cardalog (W2, round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6: locked-surface forms authority-sanctioned; parse rejection reproduced and logged; a6_confirmed = true)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.clog`
- Corpus row: CC-0008 (Cardano Foundation template — Bet (Scalus)), category Bet / wager, license MIT
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review date recorded for the campaign: 2026-09-22 window, W2 review round 1 (plan T-21). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
- Bias control: the translator's self-report was not consulted (not in repo, not requested). SOURCE.md / LIMITATIONS.md were treated as claims under audit, not proof.

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 examples/.../CU-008-cardano-foundation-template-bet-scalus.clog` → `13feb0985413d3dc797ad3f10aa1475735e50eb0bbf6b875eff2436bad229546` — matches the ask's pinned digest. PASS.
2. `shasum -a 256 …/cardano-templates/cbc86fc5d5a2/bet/fullstack/scalus/BettingValidator.scala` → `1f4d9ab4aeea1f81ed396387c3e5d4b33804d01bbe1bfa01df6b5228c50a7322` — matches header line 6 and SOURCE.md line 9. PASS.
3. Source read in full (306 lines): `BettingValidator.scala:1-306`. PASS (basis for the fidelity audit below).
4. Style authorities read: `sections/cardalog.md` (CLG-01..CLG-19); locked fixture `test/family/locked_fc01/family_vesting_claim.clog` (sha256 `a806be07…22ff5` recomputed, matches style-guide line 7); `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`; `examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog`; Phase 8 authority LD-D1/LD-D2/LD-D3/LD-D4 sections (`PHASE8-DESIGN-ACTIONS.html`, text-extracted). PASS.
5. Parse evidence reproduced: `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.clog` → exit 1, output `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.clog:122:57-122:57: invalid character '['` — byte-identical to VERIFICATION.md line 28. PASS.
6. Route baseline reproduced: `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `…:1:33-1:33: invalid character '['`. The byte-locked fixture itself fails the pre-lock route at the same character class (the `module/2` export list `[`), so the artifact's rejection at 122:57 (column 57 is exactly the `[` of `[bet_spend/1]` in artifact line 122, confirmed by hand-count: `:- module(` = cols 1-10, `cu008_cardano_foundation_template_bet_scalus` = cols 11-54, `,` 55, space 56, `[` 57) is route-prelock evidence, not a defect (A6). PASS.
7. Foreign-construct sweep: `grep -nE '\->|;|!|once|findall|forall|not\(|\\\+|assert|retract|sha256_eq|count\(|sum\(|pkh\(' <artifact>` — all hits are inside `%` comment lines (18, 27, 36, 43, 59, 61, 69, 103, 110, 114, 159); no code line (122-173) contains an unsanctioned form. PASS.
8. Cross-reference audit of header/limitations citations (each independently opened):
   - Aiken sibling sentinel: `…/bet/onchain/aiken/validators/bet.ak:20-27` — "Empty bytes ("") = no opponent yet. Flat sentinel instead of Option" — confirms header lines 21-23. bet.ak:29-32 `pub type Action { JOIN, ANNOUNCE_WINNER { winner } }` has no Timeout constructor — confirms header lines 108-111. PASS.
   - CU-006 strict-helper precedent: `CU-006-…-auction-scal.clog:61-62` "validRange.isEntirelyAfter(auctionEndTime) … is the strict family and becomes tx_validity_strict_after/1 (pending-…"; `:105` `use_module(auction_datum_v1)` — confirms header lines 69 and 104 (auction_datum pattern). PASS.
   - CU-040 strict-helper + fail-closed Cancel precedent: `CU-040-…-vault-scalus.clog:58-60` (three legs fail-closed), `:67-69` (isEntirelyAfter → tx_validity_strict_after, pending-route, FC06), `:122-123` (tag facts kept, no clause) — confirms header lines 69 and 76-77. PASS.
   - CU-041 strict spelling: `CU-041-…-vesting-aike.clog:92-93` `tx_validity_start(TxInfo, From), From > LockUntil.` — the CLG-16 DO form. PASS.
   - CU-201 spending-only attestation: `CU-201-nft-mint.clog:25-26` "the locked head schema attests only spending_script (fixture family_vesting_claim.clog:14)" — confirms header line 26-27. PASS.
   - FC05 tag dispatch: `dispatch.clog:17-21` (`claim_tag(0).`, `selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).`) — the artifact's `selected_announce_winner/1` (lines 150-152) is this pattern verbatim. PASS.
   - FC06 strict view: `dispatch.clog:24` `tx_validity_strict_after(Deadline)` — confirms header line 68-69. PASS.
   - Lane-id convention: `% lane: w2-cu-0008-cardalog` is uniform across the W2 cardalog wave (`grep '% lane'` over `examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` → w2-cu-0006/0007/0008/0011/0012/0018/0023/0024/0033/0047…). PASS.
   - License: `…/cardano-templates/cbc86fc5d5a2/LICENSE` — "MIT License, Copyright (c) 2025 Cardano Foundation". PASS.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source was traced to the artifact or to a recorded limitation:

- **Datum Config** (source :30-36): four fields in source order in the clause head (artifact :166-169, `bet_config(_Player1, _Player2, Oracle, Expiration)`), riding `just(...)` (fixture-sanctioned V3 spending datum path; source's "must be inline" :89 recorded in header lines 17-20). Field order and the empty-bytes player2 sentinel (source :110, :173, :226) recorded in header lines 14-23; sentinel inexpressibility recorded in LIMITATIONS cardalog §line 49.
- **Redeemer Action** (source :40-56): Join=0 / AnnounceWinner=1 / Timeout=2 tag facts (artifact :144-146), Scalus declaration order — same convention as CU-006/CU-040 Scalus enums (verified). Payload fields winner/payoutOutputIdx recorded unreachable (header lines 42-44; LIMITATIONS line 48) — only `tx_redeemer_constr/1` tag decode is attested (FC05 dispatch:20-21, pre-lock).
- **Join leg** (source :92-158): fail-closed, tag fact kept, no selecting clause — the CLG-17 rung-(b) posture, with all eleven check groups itemized by line range in header lines 46-63 and LIMITATIONS line 46 (continuing output :93-108, sentinel :109-112, token in/out :113-121 V002, full address :122-126 V016, joiner signature read from the OUTPUT datum :127-130 — a subtle source detail correctly caught, field preservation :131-138/:151-154, negated exclusions :139-146, pot doubling :147-150, upper-bound fence :155-158). Fail-closed rationale stated and sound: accepting on the empty subset would authorize an unverified state transition (header lines 60-63).
- **AnnounceWinner leg** (source :160-199): expressible subset carried — oracle signature :185-188 → `tx_signer(TxInfo, Oracle)` (artifact :173, fixture:18 form); `validRange.isEntirelyAfter(expiration)` :189-192 → `tx_validity_strict_after(Expiration)` (artifact :172, FC06 dispatch:24 form; strict reading consistent with CU-006/CU-040 mappings of the same Scalus helper, verified above); tag selection via `selected_announce_winner/1` (artifact :150-152). Seven dropped checks itemized with line numbers (header lines 71-75; LIMITATIONS line 48): idx≥0 :162-165, winner membership :168-171, joined check :172-175, indexed payout :166-167/:176-179, payout≥bet :180-184 V005, NFT burn :193-199. Net weaker on this leg — disclosed (header lines 92-99; LIMITATIONS line 54).
- **Timeout leg** (source :201-242): fail-closed, tag fact kept — CLG-17 rung (b) with stated reasoning (header lines 76-90): the signers are the adversarial parties to the pot, so bare authorization would let a signer drain it. Itemized gaps: one-bet-input :212-218, burn :219-225, player2-empty branch :226, refund floors :227-242 via `totalPaidTo` :250-255. The expressible subset (either-player signature :207-211, strict-after :203-206) is deliberately NOT expressed; the choice and its direction are recorded (LIMITATIONS line 47, 54).
- **Mint purpose** (source :261-305): recorded as a whole-purpose capability gap with the full policy described (header lines 25-37: one-token rule :266-280 V003/V011, unconditional −1 burn :272-278, single inline-config script output :281-289, player1 signature :290-293, empty player2 :294-297, oracle≠player1 :298-301, entirely-before-expiration :302-305; LIMITATIONS line 45). Purpose never swapped: header token `minting+spending` (line 8) names the source's declared purposes and the immediately following header block states the artifact covers spending only — the honest-recording case the ask's class-1 law admits.
- **Helpers** `betTokenName` (:244-248) and `totalPaidTo` (:250-255): no surface counterpart; their policy effect is folded into the leg-level gap entries (header line 85; LIMITATIONS lines 47-48, 50).
- **Net acceptance relation** stated per CLG-17: neither weaker nor stronger overall — Join/Timeout strictly stronger (reject-all), AnnounceWinner strictly weaker (superset) — header lines 92-99, LIMITATIONS line 54. The sentence is present and accurate.

No silent simplification found. Non-blocking observations (not findings): (i) header line 16-17 cites "datum doc, source lines 18-29" for reclaimability — the reclaim behavior is actually documented in the Timeout case doc (:52-55); citation imprecision only, substance correct; (ii) header line 16's prose "an unjoined or expired bet is reclaimable" is loose — the source permits reclaim only after expiration (:203-206) whether joined or not; the header's own Timeout-leg description (lines 76-90) states the expiration fence correctly.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned:

- Module skeleton `module/2` → `use_module(cardano_plutus_v3)` → `use_module(bet_datum_v1)` → `plutus(v3)` → `export_validator/1` → `traversal_bound(tx_signer/2, signatories_of(1))` (artifact :122-128) — the locked fixture skeleton (fixture:1-7) in the locked order (CLG-02); `tx_signer/2` is used in the body, so the bound is not an unused-bound error (LD-D2).
- Per-contract datum module import: the CLG-15 table row names `*_datum_v1` modules as locked-surface imports not yet resolvable at the base commit → A6 accepted-pending-route; disclosed in header lines 112-113 and LIMITATIONS line 53.
- LD-D3 directive declarations for local helpers (artifact :131-142) — Prolog-shaped `predicate/argument/determinism` directives, the authority-sanctioned supplemental forms (CLG-12; Phase 8 LD-D3 examples verbatim-shaped: signer tests `in`/`semidet`); disclosed as not fixture-attested (LIMITATIONS line 52; header lines 115-117).
- Tag facts + `tx_redeemer_constr/1` dispatch (artifact :144-152) — FC05 dispatch:17-21 pattern, pre-lock attested, pending-route, disclosed (header lines 42-43; CLG-08/CLG-09).
- `tx_validity_strict_after/1` (artifact :172) — pre-lock attested FC06 dispatch:24, pending-route, disclosed (header lines 68-70; CLG-07/CLG-15: only `tx_validity_start/2` is locked-fixture-attested).
- `tx_signer/2` (artifact :173) — fixture:18 imported-relation form (CLG-06).
- Nested head with named underscores `_Redeemer`, `_TxOutRef`, `_Player1`, `_Player2`, each used exactly once, none rebound (artifact :161-169) — fixture:10-17 / LD-D1 / CLG-04/CLG-05; ignored positions remain schema-checked.
- Entry via `export_validator(bet_spend/1)` with the spending purpose structural in the head (`spending_script/2`, artifact :165) — CLG-03; no invented `:- purpose/1`.
- No cut, if-then-else, disjunction, negation, aggregates, `pkh/1`, hashlock, or dossier-draft forms (grep check 7 above); no cross-language leakage (no q brackets, no COBOL/BASIC/PasCard spellings in code).

Route behavior is exactly the A6 case: the artifact rejects at 122:57 on the `module/2` export list `[`, the same failure the byte-locked fixture itself produces at 1:33 on the same route (both reproduced, checks 5-6).

## Class 3 — Idiomaticity (quality): PASS

- Skeleton order, blank-line separation, and directive placement mirror the fixture (CLG-02).
- Naming: lowercase snake_case predicates (`bet_spend`, `selected_announce_winner`, `join_tag`, `announce_winner_tag`, `timeout_tag`), uppercase meaning-carrying variables (`TxInfo`, `Oracle`, `Expiration`, `Action`), unit-slug module name (CLG-14). Constructor prefix `bet_config/4` follows the CU-006 `auction_datum` pattern for a generic source type name (verified at CU-006 .clog:148).
- Dispatch idiom: tag facts + `selected_*` marker clauses is precisely the FC05 dispatch pattern (CLG-08); payload-bearing redeemer handled per CLG-15/CLG-09 by tag-only dispatch with the payload gap recorded (separate programs impossible — no payload decode attested).
- Fail-closed legs keep bare tag facts with no selecting clause — the CU-017 RecipientDeposit pattern codified in CLG-17 ("tag fact kept, no clause selects it"), with a comment cross-referencing the header rationale (artifact :148-149).
- Percent-only comments; provenance block first; the technical header block follows the FC05 dispatch:1-3 model at campaign scale (CLG-01).
- No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md and LIMITATIONS.md (cardalog section) against reality:

- Provenance claims (row id, repo, pin, path, sha256, license, base commit): all verified by recomputation/read (checks 1-2, 8-license). SOURCE.md lines 3-11 accurate.
- Source line citations: ~30 citations across header and LIMITATIONS spot-checked against the source read in full — all accurate, including the subtle ones (joiner signature read from the OUTPUT datum :127-130; V002/V005/V016 fix annotations :117, :161, :122; `totalPaidTo` :250-255; unconditional −1 burn :272-278).
- Precedent citations (CU-006, CU-040, CU-041, CU-201, CU-017 pattern via CLG-17, FC05/FC06 line pins, fixture:14): all opened and confirmed (check 8).
- Aiken sibling claims (field-compatible datum, flat sentinel, missing Timeout constructor): confirmed at bet.ak:20-27 and :29-32.
- Verification data: VERIFICATION.md cardalog block (exit 1, exact diagnostic) reproduced byte-identical (check 5). No fabricated data.
- LIMITATIONS.md exists, is complete per leg, and carries the CLG-17 net-relation sentence (line 54). The lane-uncertainty paragraph (line 56) discloses judgment calls (Constr-index convention, `bet_config/4` naming, Timeout rung-(b) choice) honestly rather than burying them.
- "Provenance verified by lane: yes" (SOURCE.md line 33) is a self-report claim; I did not credit it — provenance was verified independently (check 2).

No overstated fidelity, no missing limitation, no fake verification data found.

## Class 5 — License/provenance (blocking): PASS

Header carries the complete A1 block: unit-id (:1), corpus-row CC-0008 (:2), source-repo (:3), source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` (:4), source-path (:5), source-sha256 (:6, verified), license MIT (:7, verified against the corpus checkout LICENSE), purpose (:8), base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (:9), date (:10), lane `w2-cu-0008-cardalog` (:11, uniform with the wave convention — check 8), reviewer `queued` (:12 — correct for a first-round review per CLG-19.1 and the ask; this artifact has no earlier review round). MIT is license-hygienic (A8; no GPL/AGPL issue). Cosmetic observation, not a finding: header date 2026-09-24 (work-order-pinned wave date, uniform across W2 — CU-007 sibling carries the same) vs SOURCE.md "Translation date: 2026-09-26" (controller-assembled gate date); both inside the wave window, no fabrication.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md cardalog section (lines 23-28) records the command (`dune exec cardalog -- check <artifact>`, executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state `parse-rejected-route-prelock`, and the first diagnostic line. Reproduced in this session byte-identical (check 5), and the locked-fixture baseline rejection was also reproduced (check 6), establishing the rejection is the pre-lock route's treatment of locked-surface forms. The mechanical state law header (VERIFICATION.md lines 5-7) is present.

## A6 determination — a6_confirmed: true

(a) Every locked-surface form the artifact uses is authority-sanctioned: module skeleton and entry (fixture:1-7), imported signer relation (fixture:18), LD-D3 directive declarations (Phase 8 LD-D3; CLG-12 supplemental, disclosed), tag-fact dispatch over `tx_redeemer_constr/1` (FC05 dispatch:20-21 pre-lock, disclosed pending-route), `tx_validity_strict_after/1` (FC06 dispatch:24 pre-lock, disclosed pending-route), per-contract datum module import (CLG-15 table pending-route row, disclosed). (b) The parse failure is reproduced and logged in VERIFICATION.md (check 5) and matches the fixture's own baseline rejection (check 6). Accepted-pending-route applies; the artifact must NOT be weakened to the pre-lock surface (rubric §5).

## What I did NOT check

- I did not execute or compile the Scala source (corpus is read-only; never executed).
- I did not verify the Scalus prelude's own `isEntirelyAfter`/`isEntirelyBefore` definitions (not vendored in the corpus checkout — also disclosed by the karda lane, LIMITATIONS line 72); the strict reading rests on the helper name, the CU-006/CU-040 mappings of the same helper (verified in those artifacts), and CLG-16's strict-family pin for the sibling Aiken helper. If the Scalus helper were inclusive at the boundary, the fence would be off by one tick on the reject side (stronger, never fail-open) — a recorded-uncertainty item, not a finding.
- I did not run `cardalog plan`/`compile` (route speaks the pre-lock surface at the base commit; the `check` reproduction is the gate the ask names). No dune build or make was run; none was needed — the installed `_build/install/default/bin/cardalog` executable was present and current enough to reproduce the recorded diagnostic exactly.
- Cross-language posture divergence inside the unit (adabasic took rung (a) for Timeout; cabol tightened Timeout to player1-only; karda stated expressible guards; cardalog fails Timeout closed) is recorded in each lane's LIMITATIONS as a reviewer/controller uncertainty. Per-artifact review scope: the cardalog artifact's own posture is internally consistent, disclosed, and net-relation-stated. Reconciliation across lanes is controller-owned (KRD-18 note, LIMITATIONS line 72); flagged here for the controller, not scored against this artifact.
- Sibling artifacts in the unit directory (`.abas`, `.cabol`, `.karda`, `.pascard`) were not reviewed (out of scope: this review covers the `.clog` only).

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh-context senior reviewer, reasoning max — dispatched per the user's 2026-09-24 third review-provider substitution (CLAUDE.md). Reviewer is not the author lane (`w2-cu-0008-cardalog`). Dossier date: 2026-09-26 (W2 review round 1, campaign plan T-21).
