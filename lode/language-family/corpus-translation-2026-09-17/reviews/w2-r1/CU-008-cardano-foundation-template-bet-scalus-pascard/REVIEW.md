# REVIEW — CU-008-cardano-foundation-template-bet-scalus × pascard (W2 round 1)

**Verdict: ACCEPT**

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.pascard`
- Unit: CU-008-cardano-foundation-template-bet-scalus (corpus row CC-0008, Cardano Foundation template — Bet (Scalus), category Bet / wager, license MIT)
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-22 per ask header; W2 review round 1 (campaign plan T-21)
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present: `git cat-file -t` → `commit`)
- Bias control: the translator's self-report was not consulted (it is not in the repo); SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as claims under audit, none credited as proof.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source (`BettingValidator.scala`, 306 lines, sha256 verified — see Checks) is either rendered exactly in the artifact or recorded in LIMITATIONS.md with accurate line citations. No silent simplification found.

Rendered exactly:
- Oracle signature `txInfo.isSignedBy(oracle)` (source:185-188) → `require Context.Tx.SignedBy(Datum.oracle);` (artifact:169).
- Strict post-expiry fence `txInfo.validRange.isEntirelyAfter(expiration)` on AnnounceWinner (source:189-192) and Timeout (source:203-206) → `require Context.Validity.StartsAfter(Datum.expiration);` (artifact:170,174). Strictness verified against the vendored corpus-pinned Scalus library: `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:253-259` — finite-closed from `t` → `time < t`; finite-open `t` → `time <= t` (i.e. `t+1ms > time`); non-finite → `false`; every finite arm reduces to effective-lower-bound > expiration, exactly as the artifact header (lines 36-41) claims. v3 `TxInfo.validRange` uses this v1 definition via the re-exports at v3 `Contexts.scala:30-32`. The header's companion claim that the surface validity view fails closed on infinite lower bounds matches the Phase 8 authority ("Infinite or malformed lower bounds reject when that checked view is evaluated"). `StartsAfter` is the sanctioned strict spelling (PAS-10, FC06 `port.pascard:23`).
- Timeout authorization `isSignedBy(player1) || isSignedBy(player2)` (source:208-211) → `require Context.Tx.SignedBy(Datum.player1);` (artifact:175): player1 arm kept, player2-solo arm dropped fail-closed. This is a real source deviation (no disjunction on this surface, PAS-15(11)) and it is recorded with sound reasoning (header lines 100-107; LIMITATIONS pascard bullet 18): the CU-017-style both-signers spelling would require the pre-join empty-hash sentinel's signature and vacuously kill the source-valid unjoined player1 full-refund path (source:226-231). Keeping the player1 arm preserves the one always-authorized reclaim; direction (stronger on authorization) disclosed.
- Redeemer ABI: source declaration order Join, AnnounceWinner, Timeout (source:42,50,56) → `type BetAction = (Join, AnnounceWinner, Timeout);` (artifact:161), wire positions 0/1/2 preserved per PAS-18; all three branches present, exhaustive case, no default (PAS-06). The dropped `AnnounceWinner(winner, payoutOutputIdx)` payload (source:50) follows the sanctioned FC06 bare-enum form and is recorded (LIMITATIONS bullet 12).
- Datum schema: `Config` field order player1, player2, oracle, expiration (source:30-34) preserved (artifact:155-160); `PubKeyHash` → `PaymentKeyHash` and `PosixTime` → `Integer` coarsenings recorded (PAS-15(10): PaymentKeyHash and Integer are the only evidenced field types; precedent CU-029 verified by direct read).
- `Option[Data]` datum + inline-datum requirement (source:71-89, `fail("Initial bet datum must be inline")` at :89) absorbed into the typed `Datum` binding; inline-vs-hashed indistinguishability recorded (LIMITATIONS bullet 25; CU-040 record cited).
- `require(<msg>)` error strings dropped — recorded (LIMITATIONS bullet 26; PAS-07: no reject channel exists).

Recorded gaps (all present in LIMITATIONS.md pascard section; every line citation spot-verified against the source):
- Join branch (source:92-158) fails closed via `SignedBy(nobody)` (artifact:154,165) with the PAS-19(b) rationale — load-bearing policy (pot-doubling datum rewrite) bars documented fail-open. All thirteen check groups recorded: single continuing output with inline new config (97-108), player2-empty sentinel (109-112), input/output bet-token checks (113-121, V002), full-address equality incl. staking credential (123-126, V016), joiner signature read from the CONTINUING datum (127-130 — the header correctly explains why `SignedBy(Datum.player2)` would name the pre-join sentinel and fail open on already-joined bets), unchanged-field equalities (131-138, 151-154), conflict-of-interest inequalities (139-146), exact pot doubling (147-150), and the `isEntirelyBefore(newExpiration)` upper-bound fence (155-158 — upper-bound helper verified at v1 Contexts.scala:264-270; the claimed capability gap is real: my grep census of the locked fixture and all 12 FC00–FC07 examples found only lower-bound spellings `StartsAfter`/`StartsAtOrAfter` — see Checks).
- AnnounceWinner dropped legs (source:160-199): `payoutOutputIdx >= 0` (162-165), indexed payout lookup (166-167, V005), winner membership (168-171), joined-state guard (172-175), payout routing to `Address.fromPubKeyHash(winner)` (176-179), payout floor ≥ pot (180-184), one-shot NFT burn (194-199) plus `betTokenName`'s exactly-one-token sub-check (244-248). Net strictly weaker on this branch — disclosed in header (lines 60-64) and LIMITATIONS.
- Timeout dropped legs (source:201-242): exactly-one-bet-input rule (215-218), NFT burn (219-225), refund if/else split on the sentinel (226-242), `totalPaidTo` fold (251-255), refund floors (229, 234-242). Net relation neither weaker nor stronger on this branch — accurate: stronger on authorization (player2-solo and unsigned reclaims rejected), weaker on refund/single-input/burn accounting.
- Mint entry (source:261-305) unrendered: single-purpose artifact under the one-artifact lane law (I-6, verified at plan line 114) with the mint checks enumerated — exactly-one-token-type (268-270), open burn branch (272-278), quantity === 1 (280), single inline-config script output (281-289), player1 signature (290-293), player2-empty (294-297), oracle !== player1 (298-301), `isEntirelyBefore(expiration)` fence (302-305). Dual-purpose handling judged by the recording: complete and accurate (header lines 22-28, 139-147; LIMITATIONS bullet 1).
- Helpers `betTokenName` (244-248) / `totalPaidTo` (251-255) unrendered (no function declarations, PAS-15(7)) — recorded; their policy legs are the dropped legs above.
- `player2` datum field declared but never dereferenced — recorded and correct: its only source uses are the inexpressible sentinel checks (source:110, 173, 226, 295); keeping the field preserves the datum ABI.

Whole-entry net relation (header lines 121-122: "neither weaker nor stronger than the source") matches my independent trace: Join strictly stronger, AnnounceWinner strictly weaker, Timeout neither — incomparable overall. Posture adjudications requested by the lane (LIMITATIONS "Lane uncertainties"): (1) Timeout one-arm choice — ENDORSED, alternatives are strictly worse (both-signers kills the source-valid unjoined refund; player2-only is absurd); (2) Join fail-closed rung (b) — ENDORSED, zero expressible legs + load-bearing policy; (3) AnnounceWinner rung (a) expressible subset — ENDORSED, PAS-19 default with the source's own authorization anchor kept and the weaker direction disclosed exactly.

## Class 2 — Surface legality (blocking): PASS

The artifact is exactly PAS-17 shell 2 (params-before-purpose, no era clause): `program` (:151) / `params Context` (:152) / `purpose spending` (:153) / `const` (:154) / `type` record + enum (:155-161) / `begin … end.` (:162-179). No hybrid splicing; no era clause, so the pre-lock `has_plutus` routing concern does not arise. The arrangement — shell 2 with `const nobody` + record + enum + `case` including a `SignedBy(nobody)` fail-closed branch — is identical to accepted W1 artifact CU-037 (`CU-037-…-upgradable-p.pascard`, body verified by direct read) and the CU-007 W2 sibling; shell-2 constituents are the accepted CU-019 (const) and CU-029/CU-041/CU-112 (record) set.

Every form is from the two sanctioned registers:
- `case Context.Redeemer of` with bare labels, `begin…end` branches, non-final `end;`, final bare `end`, case `end`, program `end.` — PAS-06, FC05 vault form; punctuation verified exact against `FC05-vault-claim-cancel/pascard/vault.pascard:15-26`.
- `require Context.Tx.SignedBy(…)` — PAS-08 route register (FC01-claim:8); against datum fields (`Datum.oracle`, `Datum.player1`) and the typed const (`nobody`).
- `const nobody: PaymentKeyHash = "<56 hex zeros>"` — PAS-21(3) instantiation-placeholder form (verified exactly 56 chars, all zeros — see Checks); Phase 8 authority sanctions PasCard `PaymentKeyHash('56 hexadecimal digits')`; header line 69-70 discloses it is a placeholder, not a source value.
- `require Context.Validity.StartsAfter(Datum.expiration);` — PAS-10/FC06:23 strict form.
- `type BetDatum record … end;` (multi-line, lowercase fields) — PAS-04, FC01-claim:3-6.
- `type BetAction = (Join, AnnounceWinner, Timeout);` — PAS-04, FC05:13/FC06:14; three-constructor form sanctioned by accepted CU-005 (`type AuctionAction = (Bid, Withdraw, Settle);` per PAS-17 DO citation).
- `purpose spending` — PAS-03 (FC04:3/FC07:3) + PAS-17 shell 2.
- `(** … *)` header with the A1 field block — PAS-02.
- No `reject`, no `if/then/else`, no loops, no `and`/`or`, no constructor payloads, no invented modules, no pseudo-imports, no embedded UPLC, no cross-language forms (A7 clean by inspection of the full 179-line file; PAS-15 register untouched — every hit is recorded, not written).

Route behavior noted but not credited as the legality test: the artifact parses clean on today's pre-lock route (Class 6); legality above rests on register sanction. The locked fixture itself fails the same route with `[PASC-E2001]` at 2:5 (reproduced — see Checks), consistent with the HARNESS.md baseline; shell 2 is a route-register shell, so a clean parse is the expected outcome, and I verified no locked-register-only or unsanctioned forms are used.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical examples and accepted W1 corpus artifacts: PascalCase program name derived from the unit slug (`CardanoFoundationTemplateBetScalus`, PAS-14; the ask's parse-gate expectation pins this exact name), PascalCase types (`BetDatum`, `BetAction`), lowercase record fields, lowercase typed const (`nobody`, per PAS-14's `owner`/`cust` convention), lowercase keywords, two-space layout matching FC05/FC06, one `require` per line with final bare `accept` (PAS-07), `(** … *)` provenance header (PAS-02). Branch order follows source constructor order (PAS-18). Guard ordering within branches follows source relative order (AnnounceWinner: signature then fence, as FC01-claim; Timeout: fence then signature, as FC06 Refund). No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header was audited against reality:
- Source sha256 in header/SOURCE.md matches my own shasum of the pinned corpus file (see Checks); artifact sha256 matches the ask's expected value.
- All source line citations spot-checked (~30 sites across header and LIMITATIONS: 30-34, 71-89, 92-158 every sub-range, 160-199 every sub-range, 201-242 every sub-range, 244-248, 251-255, 261-305): accurate.
- Scalus helper grounding: header's arm-by-arm reduction of `isEntirelyAfter` verified verbatim at vendored `scalus3/scalus/ea3f939bdc3b` v1 Contexts.scala:253-259; `isEntirelyBefore` at :264-270; v3 re-export at v3 Contexts.scala:30-32. The claim "the same reduction CU-040 pinned for this helper" verified — CU-040 pascard header pins `isEntirelyAfter` → `StartsAfter` with the identical strict reading.
- "No upper-bound validity endpoint method on this surface" — verified by grep census across the locked fixture and all 12 FC00–FC07 examples: only `StartsAtOrAfter` (fixture:18, FC01×2, FC05×2) and `StartsAfter` (FC06:23) exist (see Checks).
- Precedent citations verified by direct read: CU-019 (shell 2 + 56-zero `const owner`), CU-029/CU-041/CU-112 (shell 2 + record), CU-037 (shell 2 + `const nobody` + record + enum + case + `SignedBy(nobody)` fail-closed branch — the identical arrangement), CU-208 (one-arm idiom: header records the dropped owner-before-lock arm fail-closed), CU-017 (both-signers idiom: both branches require `SignedBy(initiator)` AND `SignedBy(recipient)`), CU-005 (shell-1 ABI preservation, PAS-17/PAS-18 DO citation).
- License MIT verified against the pinned repo `LICENSE` file ("MIT License, Copyright (c) 2025 Cardano Foundation") and catalogue-map.jsonl CC-0008 (row matches header on repo/commit/path/sha256/license/category/wave).
- VERIFICATION.md contains no fake data: its pascard section matches my reproduction exactly (Class 6).
- Lane uncertainties are disclosed for review adjudication rather than silently chosen; all three postures endorsed (Class 1). The "Provenance verified by lane: yes" claim in SOURCE.md is corroborated by my independent hash match.
- Header `purpose: spending/minting` records the source's purpose pair while the program clause `purpose spending` states the expressed purpose and the header prose (lines 22-28) makes the single-purpose rendering unambiguous — honest recording, consistent with the CU-007 sibling.

Two wave-wide systematic observations, neither authored by this lane and neither blocking (identical to the CU-007 sibling dossier's findings): (a) header `lane: w2-cu-0008-pascard` (4-digit, work-order-pinned) vs coverage.jsonl `w2-cu-008-pascard` (3-digit) — the same spelling gap exists on accepted W1 artifacts (CU-037: header `w1-cu-0037-pascard` vs ledger `w1-cu-037-pascard`; CU-208 header `w1-cu-0208-pascard` vs ledger `w1-cu-208-pascard`), the campaign's accepted convention, for controller reconciliation; (b) header `date: 2026-09-24` (work-order pin, matching the CU-007 sibling header) vs SOURCE.md "Translation date: 2026-09-26" (controller assembly date) — consistent wave convention.

## Class 5 — License/provenance (blocking): PASS

Header block (artifact:2-13) carries all A1 fields: unit-id, corpus-row CC-0008, source-repo cardano-foundation/cardano-templates, source-commit cbc86fc5d5a25daece94666a9e6f1c48368c1c72, source-path bet/fullstack/scalus/BettingValidator.scala, source-sha256 (verified), license MIT (verified), purpose, base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present in git), date, lane, reviewer. `reviewer: queued (a senior review is pending; you never self-accept)` is correct for a first-round review (PAS-21(1)): review-log.jsonl contains zero entries for CU-008 (verified by grep), so this artifact has been through no earlier review round. SOURCE.md's pascard section matches the header on every field.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md pascard section records: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), exit 0, mechanical state parsed-clean, diagnostic `name: CardanoFoundationTemplateBetScalus | params: [Context] | body: [case]`.

Reproduced by me from /Users/angerman/Projects/zw3rk/cabol:
```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.pascard
name: CardanoFoundationTemplateBetScalus
params: [Context]
body: [case]
EXIT: 0
```
Exact match: exit 0, first diagnostic line `name: CardanoFoundationTemplateBetScalus`, mechanical state parsed-clean.

**A6 determination: confirmed.** Every form the artifact uses is authority-sanctioned (PAS-17 shell 2 route register + PAS-21(3) placeholder const, per Class 2 — no locked-register forms are used), and the parse result (a success, not a failure) is reproduced and logged in VERIFICATION.md. The artifact is parsed-clean, so the accepted-pending-route caveat is not needed; acceptance is unconditional on route grounds.

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the artifact → `c1b7764951219067cc866d389e1443a5f066ade8ec6ab4b83d9f62ad709c6564` — matches the expected hash from the ask.
2. `shasum -a 256` on the corpus source `…/cardano-templates/cbc86fc5d5a2/bet/fullstack/scalus/BettingValidator.scala` → `1f4d9ab4aeea1f81ed396387c3e5d4b33804d01bbe1bfa01df6b5228c50a7322` — matches header/SOURCE.md/ask/catalogue row.
3. `_build/install/default/bin/pascard parse <artifact>` from repo root → exit 0, diagnostic as above (exact VERIFICATION.md match).
4. `_build/install/default/bin/pascard parse test/family/locked_fc01/family_vesting_claim.pascard` → exit 1, `[PASC-E2001]` at 2:5 (pre-lock baseline confirmed; context for A6).
5. Grep census `StartsAfter|StartsAtOrAfter|EndsBefore|EndsAtOrBefore|EndsAt|ValidUntil` across the locked fixture and `examples/family/contracts/*/pascard/*.pascard` → only lower-bound spellings exist (fixture:18; FC01×2; FC05×2 `StartsAtOrAfter`; FC06:23 `StartsAfter`). Confirms the recorded upper-bound (`isEntirelyBefore`) capability gap.
6. Full-file reads: artifact (179 lines), BettingValidator.scala (306 lines), rubric, pascard.md style guide, locked fixture, FC00/FC01-claim/FC05-vault/FC06/FC07 exemplars; body extraction of CU-037/CU-019/CU-029/CU-041/CU-112/CU-208/CU-017 pascard precedents; full read of the CU-007 sibling pascard artifact.
7. Scalus vendored library reads: v1 Contexts.scala:238-282 (`isEntirelyAfter` 253-259, `isEntirelyBefore` 264-270 verified); v3 Contexts.scala:30-32 (v1 re-export) and :881 (`validRange: Interval`).
8. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, text-extracted): LD-P2/LD-P3 (PasCard type section, PaymentKeyHash typed constructor), validity-view paragraph ("closed lower bound t yields t; open yields t+1ms; infinite or malformed lower bounds reject"), locked PasCard fixture block.
9. Corpus provenance: repo `LICENSE` → MIT; corpus manifest `contracts.jsonl` CC-0008 row (title/category/purpose); campaign `catalogue-map.jsonl` CC-0008 row (repo/commit/path/sha256/license/category/wave all match header).
10. Campaign ledgers (read-only): coverage.jsonl lane `w2-cu-008-pascard` present; review-log.jsonl zero CU-008 entries (round 1; `queued` correct); W1 lane-id convention sample (`w1-cu-037-pascard`, `w1-cu-208-pascard` 3-digit ledger spellings).
11. `python3` length check: `nobody` literal is exactly 56 hex chars, all zeros (PAS-14/PAS-21(3) form).
12. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit` (base commit exists); plan I-6 verified at `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:114`.

## Not checked

- Compiler/backend semantics of the `case` dispatch and `SignedBy`/`StartsAfter` runtime behavior (not surface-reviewable; the forms are register-sanctioned and the route accepts them).
- The other four languages' artifacts or their companion sections (out of scope: this review covers the pascard artifact only; companions were audited only for claims bearing on it — the pascard sections of SOURCE.md/LIMITATIONS.md and the pascard row of VERIFICATION.md).
- No builds were run (`dune build`/`make` prohibited); the prebuilt `_build/install/default/bin/pascard` executed cleanly, so no stale-executable finding arises.
- Corpus code was read and hashed only, never executed.
