# REVIEW — CU-007-cardano-foundation-template-bet-aiken × pascard (W2 round 1)

**Verdict: ACCEPT**

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.pascard`
- Unit: CU-007-cardano-foundation-template-bet-aiken (corpus row CC-0007, Cardano Foundation template — Bet (Aiken), category Bet / wager, license MIT)
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-22 per ask header; W2 review round 1 (campaign plan T-21)
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- Bias control: the translator's self-report was not consulted (it is not in the repo); SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as claims under audit, none credited as proof.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source (`bet.ak`, sha256 verified, see Checks) is either rendered exactly in the artifact or recorded in LIMITATIONS.md with accurate line citations. No silent simplification found.

Rendered exactly:
- Oracle signature `key_signed(extra_signatories, oracle)` (bet.ak:140) → `require Context.Tx.SignedBy(Datum.oracle);` (artifact:116).
- Strict post-expiry fence `valid_after(validity_range, expiration)` (bet.ak:143) → `require Context.Validity.StartsAfter(Datum.expiration);` (artifact:117). Strictness correct: source comment bet.ak:141-142 states `valid_after(range, point) <=> range.lower_bound > point`; vodka pin 0.1.23 verified in `bet/onchain/aiken/aiken.toml` and `aiken.lock` of the pinned corpus tree; PAS-16 maps this helper to `StartsAfter`. FC06 strict-refund precedent (`examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard:23`) confirms the spelling.
- Redeemer ABI: source declaration order JOIN, ANNOUNCE_WINNER (bet.ak:29-32) → `type BetAction = (Join, AnnounceWinner);` (artifact:108), wire positions 0/1 preserved per PAS-18; both branches present, exhaustive case, no default (PAS-06). Dropped constructor payload `winner` (bet.ak:125) follows the sanctioned FC06 bare-enum form (`type HashlockAction = (Claim, Refund)` against a payload-carrying Claim) and is recorded (LIMITATIONS pascard bullet 9).
- Datum schema: BetDatum field order player1, player2, oracle, expiration (bet.ak:20-27) preserved (artifact:102-107); `VerificationKeyHash` → `PaymentKeyHash` coarsening recorded (PAS-15(10): PaymentKeyHash and Integer are the only evidenced field types).
- `expect Some(input_datum)` (bet.ak:99, 126) → the surface's typed datum decode; header lines 81-82 state the missing/malformed-datum rejection, consistent with the FC01-claim implicit-datum semantics.
- `else(_) { fail }` (bet.ak:149-151) subsumed by `purpose spending` + exhaustive case; recorded at header lines 83-85.

Recorded gaps (all present in LIMITATIONS.md pascard section, citations spot-verified against bet.ak): mint CREATE leg unrendered with all five checks listed (bet.ak:38-61; valid_before at :59 covered by the Join/CREATE bullet); Join fail-closed via `SignedBy(nobody)` (artifact:101,112) with the PAS-19(b) rationale — load-bearing policy bars documented fail-open; Join's continuing-output rewrite (88-102), joining-player signature read from the NEW datum (103,108 — the header correctly explains why `SignedBy(Datum.player2)` would name the pre-join sentinel and fail open on already-joined bets), unchanged-field checks (109-110,116), conflict-of-interest inequalities (112-113), exact pot doubling (115), bet-token identity (82-86), `valid_before` (117); AnnounceWinner's winner membership (133-136), joined-state guard (137), payout routing (130-131,138-139). The header's claim that no upper-bound validity endpoint method exists on this surface was verified by grep: only `StartsAfter`/`StartsAtOrAfter` appear across the locked fixture and all 12 FC00–FC07 examples (see Checks). Net acceptance relation stated in both header (lines 85-92) and LIMITATIONS (line 82) per PAS-19: Join strictly stronger (rejects all — liveness loss disclosed), AnnounceWinner strictly weaker, overall neither weaker nor stronger; mint unrendered. My independent trace of the source confirms that statement exactly.

Dual-purpose handling: source is one validator with mint + spend handlers; the artifact renders spending only and records the mint leg as the disclosed alternative (header lines 24-30, LIMITATIONS bullet 1), citing the one-artifact lane law I-6 (verified: plan line 114) and same-repo dual-purpose precedents CU-005/CU-037 (verified: both are cardano-foundation/cardano-templates mint+spend validators). Judged the recording, not the gap: recording is complete and accurate.

Minor imprecision, non-blocking: header line 70-71 cites `valid_before(validity_range, expiration) (bet.ak:117)` where the source reads `valid_before(validity_range, new_datum.expiration)` — semantically equivalent given the unchanged-expiration check at bet.ak:116; the LIMITATIONS entry (:59, :117) is accurate. Not a fidelity break.

## Class 2 — Surface legality (blocking): PASS

The artifact is exactly PAS-17 shell 2 (params-before-purpose, no era clause): `program` (:98) / `params Context` (:99) / `purpose spending` (:100) / `const` (:101) / `type` record + enum (:102-108) / `begin … end.` (:109-121). No hybrid splicing. The cited shape precedents were verified: CU-037 (`program/params/purpose/const nobody/type record/type enum/begin case`) and CU-039 same shape; CU-037 additionally sanctions const+two-types together in shell 2, and CU-037 is an accepted W1 artifact (review-log.jsonl: REVISE then ACCEPT).

Every form is from the two sanctioned registers:
- `case Context.Redeemer of` with bare labels, `begin…end` branches, `end;` / bare `end` punctuation — PAS-06, FC05 vault form; verified exact.
- `require Context.Tx.SignedBy(...)` — PAS-08 route register (FC01-claim:8); against datum field (`Datum.oracle`) and typed const (`nobody`).
- `const nobody: PaymentKeyHash = "<56 hex zeros>"` — PAS-21(3) instantiation-placeholder form (verified 56 chars, all zero — see Checks); Phase 8 authority (PHASE8-DESIGN-ACTIONS.html ~line 187) sanctions PasCard `PaymentKeyHash('56 hexadecimal digits')`. Header line 54-55 discloses it is a placeholder, not a source value.
- `require Context.Validity.StartsAfter(Datum.expiration);` — PAS-10/FC06:23 strict form.
- `type BetAction = (Join, AnnounceWinner);` — PAS-04/FC05:13/FC06:14 enum form.
- Record with lowercase fields — PAS-04/FC01-claim:3-6.
- No `reject`, no `if/then/else`, no loops, no `and`/`or`, no invented modules, no pseudo-imports, no embedded UPLC, no cross-language forms (A7 clean by inspection of the full 121-line file).

Route behavior noted but not credited as the legality test: the artifact parses clean on today's pre-lock route (see Class 6); legality above rests on register sanction. The locked fixture itself fails the same route with `[PASC-E2001]` at 2:5 (reproduced, see Checks), consistent with the HARNESS.md baseline — shell 2 is a route-register shell, so a clean parse is the expected outcome, and I verified no old-register-only or unsanctioned forms are used.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical examples and the accepted W1 corpus artifacts: PascalCase program name derived from the unit slug (`CardanoFoundationTemplateBet`, PAS-14), PascalCase types, lowercase record fields, lowercase typed const (PAS-14's `owner`/`cust` convention), lowercase keywords, one `require` per line with final bare `accept` (PAS-07), `(** … *)` provenance header (PAS-02). Branch order follows source constructor order (PAS-18). The fail-closed placeholder branch mirrors CU-037/CU-061 verbatim. No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header was audited against reality:
- Source sha256 in header/SOURCE.md matches my own shasum of the pinned corpus file (see Checks).
- vodka 0.1.23 pin: verified in `aiken.toml` ([[dependencies]] sidan-lab/vodka 0.1.23) and `aiken.lock`.
- All bet.ak line citations spot-checked (15-18, 20-27, 38-61, 59, 79-118, 82-86, 88-102, 99, 106, 108, 109-113, 115, 116, 117, 125, 126, 130-131, 133-135, 137, 138-139, 140, 143, 149-151): accurate (one equivalence-only imprecision noted in Class 1).
- "Surface evidences only lower-bound validity spellings" — verified by grep across fixture + all 12 examples (see Checks); the "new capability gap beyond the PAS-15 register" framing is honest, and "PAS-16 pins only the StartsAfter family" is loosely worded (PAS-16 also pins opshin `contains` → `StartsAtOrAfter`) but its substance — no upper-bound spelling is pinned or evidenced — is true.
- Net acceptance relation claims match my independent analysis exactly (Class 1).
- Lane uncertainties (purpose token `spending/minting` vs CU-005's bare `spending`; AnnounceWinner rung-(a) vs rung-(b)) are disclosed for review rather than silently chosen. On (1): the `purpose: spending/minting` recording follows the accepted CU-037 header exactly (`purpose: spending/minting` with a spending-only artifact), and the program clause `purpose spending` plus the header prose make the artifact's actual purpose unambiguous — honest recording, no per-unit consistency defect introduced by this artifact. On (2): rung (a) expressible-subset for AnnounceWinner is the PAS-19 default and matches the accepted CU-005 Settle / CU-041 precedents; the weaker direction is disclosed with the exact dropped conditions. Both postures stand.
- "Three Aiken test blocks … not translated" — verified: bet.ak has exactly three test blocks (lines 157, 194, 259), host-language code (A7).
- VERIFICATION.md contains no fake data: its pascard section matches my reproduction byte-for-byte in substance (see Class 6).

## Class 5 — License/provenance (blocking): PASS

Header block (artifact:2-13) carries all A1 fields: unit-id, corpus-row CC-0007, source-repo, source-commit cbc86fc5d5a25daece94666a9e6f1c48368c1c72, source-path bet/onchain/aiken/validators/bet.ak, source-sha256 (verified), license MIT (verified against the corpus row in catalogue-map.jsonl and the repo's `LICENSE` file: "MIT License, Copyright (c) 2025 Cardano Foundation"), purpose, base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date, lane, reviewer.
- `reviewer: queued (a senior review is pending; you never self-accept)` — correct for a first-round review (PAS-21(1)); wording matches accepted CU-037/CU-039.
- Two wave-wide systematic observations, neither authored by this lane and neither blocking: (a) header `lane: w2-cu-0007-pascard` (4-digit, work-order-pinned per the sibling lane notes) vs coverage.jsonl `w2-cu-007-pascard` (3-digit) — the identical discrepancy exists on accepted W1 artifact CU-037 (header `w1-cu-0037-pascard` vs ledger `w1-cu-037-pascard`), so this is the campaign's accepted spelling-gap convention, for controller reconciliation, not an artifact defect; (b) header `date: 2026-09-24` (work-order date, matching W2 siblings CU-008/CU-023 headers) vs SOURCE.md "Translation date: 2026-09-26" (controller assembly date, matching the W2 authoring commit 908fdbacc dated 2026-09-26 and siblings' SOURCE.md files) — consistent wave convention.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md pascard section records: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), exit 0, mechanical state parsed-clean, diagnostic `name: CardanoFoundationTemplateBet | params: [Context] | body: [case]`.

Reproduced by me from /Users/angerman/Projects/zw3rk/cabol:
```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.pascard
name: CardanoFoundationTemplateBet
params: [Context]
body: [case]
EXIT: 0
```
Exact match: exit 0, first diagnostic line `name: CardanoFoundationTemplateBet`, mechanical state parsed-clean.

**A6 determination: confirmed.** Every form the artifact uses is authority-sanctioned (PAS-17 shell 2 route register + PAS-21(3) placeholder const, per Class 2), and the parse result (a success, not a failure) is reproduced and logged in VERIFICATION.md. The artifact is parsed-clean, so the accepted-pending-route caveat is not needed; acceptance is unconditional on route grounds.

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the artifact → `258717137be82d1d4b21f58fa5cbb451a3ba4417904be662574ce231f1d8fb9e` — matches the expected hash from the ask.
2. `shasum -a 256` on the corpus source `…/cardano-templates/cbc86fc5d5a2/bet/onchain/aiken/validators/bet.ak` → `fd1bacc7435ee5063eb8ab3930349ce2d4b9d85093561c0bea8261754da24998` — matches header/SOURCE.md/ask.
3. `_build/install/default/bin/pascard parse <artifact>` from repo root → exit 0, diagnostic as above.
4. `_build/install/default/bin/pascard parse test/family/locked_fc01/family_vesting_claim.pascard` → exit 1, `[PASC-E2001]` at 2:5 (baseline confirmed).
5. `grep` for `StartsAfter|StartsAtOrAfter|EndsBefore|EndsAtOrBefore|ValidUntil|EndsAt` across the locked fixture and `examples/family/contracts/**/pascard/*.pascard` → only lower-bound spellings exist (FC01×3, FC05×2 StartsAtOrAfter; FC06 StartsAfter; fixture StartsAtOrAfter). Confirms the recorded upper-bound capability gap.
6. Full-file reads: artifact (121 lines), bet.ak (313 lines), rubric, pascard.md style guide, locked fixture; body extraction of CU-037/CU-039/CU-005/CU-061 pascard precedents; header field blocks of CU-005/CU-037.
7. Corpus repo `aiken.toml`/`aiken.lock` → sidan-lab/vodka 0.1.23 (PAS-16 pin verified); repo `LICENSE` → MIT.
8. Ledger reads (read-only): catalogue-map.jsonl CC-0007 row (repo/commit/path/sha256/license/category all match header); coverage.jsonl CU-007 pascard lane `w2-cu-007-pascard`; review-log.jsonl CU-037 pascard REVISE→ACCEPT.
9. `python3` length check: `nobody` literal is exactly 56 hex chars, all zeros (PAS-14/PAS-21(3) form).
10. W2 sibling spot-checks: CU-008/CU-023 header dates 2026-09-24 with SOURCE.md 2026-09-26 (wave convention); CU-041 `.pascard:52` = `require Context.Validity.StartsAfter(Datum.lockUntil);` (PAS-16 citation exact).
11. Plan I-6 verified at `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:114`.
12. W2-selection.md row for CU-007 verified (row id, repo, path, license, category).

## Not checked

- Compiler semantics of decoding a payload-carrying `ANNOUNCE_WINNER` constr against the bare enum label (not surface-reviewable; the bare-enum-with-dropped-payload form is the sanctioned FC06 precedent and the gap is recorded).
- The other four languages' artifacts or their VERIFICATION.md/SOURCE.md/LIMITATIONS.md sections (out of scope: this review covers the pascard artifact only; companions were audited only for claims bearing on it).
- No builds were run (`dune build`/`make` prohibited); the prebuilt `_build/install/default/bin/pascard` executed cleanly, so no stale-executable finding arises.
- Corpus code was read and hashed only, never executed.
