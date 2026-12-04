# Senior review — CU-092-mesh-gift-card × pascard (W3 round 1)

- **Verdict: ACCEPT**
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fallback law: CLAUDE.md, DEFECT-REMEDIATION-PACKET §2).
- **Date:** 2026-09-27 (review executed 2026-09-28 session).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.pascard`
  (sha256 `67955db7e081023eae9bf36d2e36baf795d8a5455d35cebf92c8a99932470733` — verified).
- **Source of record:** `repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak`
  (sha256 `59abdd35d8549ef468239d11f154d0758f70af311951f048912aeaf22c7d81d9` — verified;
  read in full, 165 lines).
- **a6_confirmed: true** (all forms authority-sanctioned; no parse failure exists —
  the route accepts the artifact, clean parse logged in VERIFICATION.md and reproduced here).

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the corpus source — both match the pinned
   values in the ask and the artifact header (artifact `67955db7…`, source `59abdd35…`).
2. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.pascard`
   → output `name: MeshGiftCard` / `params: [Context]` / `body: [case]`, **exit 0**.
   Exactly reproduces VERIFICATION.md's pascard record (exit 0, parsed-clean, first
   diagnostic line `name: MeshGiftCard`).
3. Read `src/backend/residual_sc_fragment.mli:136-173` — verifies both cited semantic
   claims (see Class 1 below). No build run (forbidden by the ask); the prebuilt
   `_build/install/default/bin/pascard` binary was present and current enough to run.
4. Register grep `grep -rn "Mints\|TokenName\|AssetName\|OwnPolicy" examples/family/contracts/*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard`
   → the only mint accessor in either register is `Context.Tx.MintsExactlyOne()`
   (FC04:6); no token-name/asset-name/own-policy accessor exists anywhere.
5. Read style authorities: `sections/pascard.md` (PAS-01..PAS-21 in full),
   `test/family/locked_fc01/family_vesting_claim.pascard`, FC04, FC05-vault, FC06
   canonical examples; Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` grepped for the
   PasCard sections (locked fixture normative; route register sanctioned by the style
   guide as register 2).
6. Read precedents: CU-052 (same-wave shell-2 minting case dispatch), CU-019 (shell 2 +
   zero-const), CU-005 (dead-branch bare accepts, r1 ACCEPT per PAS-16), CU-201/CU-203
   (AuthoritySpent zero-64 inline literal), CU-137/CU-227 (accepted W3 minting shells).
7. `grep waves/W3-selection.md` → row 9 confirms CU-092 / Mesh gift card / Apache-2.0 /
   the exact repo+path; rows 105/106/108 place CU-092 in W3 as a mint-spend bundle.
8. Leakage scan on the artifact (foreign tokens, tabs): code body (lines 85-100) is
   clean; Aiken tokens appear only as verbatim source quotations inside the sanctioned
   `(** *)` provenance header (lines 35, 39-40), the FC06/CU-203 header convention.
   `file` reports ASCII text, 100 lines, no tabs.

## Class 1 — Fidelity (blocking): PASS

The source file holds two validators plus a mocktail test suite. The artifact
translates the `gift_card` minting policy (oneshot.ak:30-50) — the row's expressible
purpose — and records the rest:

- **Mint branch, conjunct 1** — one-shot input test
  `expect Some(_input) = list.find(inputs, fn(input) { input.output_reference == utxo_ref })`
  (oneshot.ak:39-40) → `require Context.Tx.AuthoritySpent("0000…0", 0);` (.pascard:92).
  `src/backend/residual_sc_fragment.mli:162-168` confirms the header's semantics claim:
  accept iff the frozen authority reference occurs among TxInfo.inputs exactly once
  (second occurrence rejects). At-least-once (list.find + expect Some) vs exactly-once
  is equivalent over valid transactions (a TxOutRef cannot be spent twice in one tx),
  so this is a faithful mapping, not a simplification. The 64-zero tx id is a disclosed
  instantiation placeholder for the `utxo_ref` validator parameter (header lines 48-54;
  LIMITATIONS bullet 3) — CU-019 zero-const precedent, and the identical inline zero-64
  literal appears in accepted CU-203:64 and CU-137:49.
- **Mint branch, conjunct 2** — `expect [Pair(asset_name, amount)] = mint |> assets.tokens(policy_id) |> dict.to_pairs()`
  with `amount == 1` (oneshot.ak:33-36,41) → `require Context.Tx.MintsExactlyOne();`
  (.pascard:93). Verified in `src/backend/residual_sc_fragment.mli:136-152`: exactly one
  TokenName under the script's own CurrencySymbol at quantity exactly one; unrelated
  policies skipped; a second own-policy entry rejected — the singleton-expectation and
  the `amount == 1` pin are both carried. The own-policy projection vs the source's
  `policy_id` parameter coincides with every deployed instantiation (Aiken mint handlers
  receive the own policy id); the degenerate mismatched instantiation is recorded as
  unrepresentable (LIMITATIONS bullet 5). Honest.
- **Token-name pin** `asset_name == token_name` (oneshot.ak:17,41,43) — dropped,
  recorded in header (lines 52-58) and LIMITATIONS bullet 2 with the correct ground:
  no ByteArray/AssetName type in evidence (PAS-04) and no mint-name accessor in either
  register (verified by my grep, check 4; PAS-11). Recorded gap, not a silence.
- **Burn branch** `amount == -1 && asset_name == token_name` (oneshot.ak:43) → dead
  branch `Burn: begin accept end` (.pascard:96-98), recorded fail-open with the
  CU-005/CU-052 dead-branch pattern (PAS-18 DO form; CU-005 Bid/Withdraw branches are
  the accepted r1-ACCEPT precedent). The direction and the "MintsExactlyOne would
  twist, not translate" reasoning are recorded (header lines 60-67; LIMITATIONS bullet 4).
- **Redeemer ABI** — `type GiftCardAction = (Mint, Burn);` preserves the source
  declaration order (oneshot.ak:25-28): Mint=Constr 0, Burn=Constr 1 (PAS-18). The type
  rename Action→GiftCardAction carries no ABI weight (order, not spelling).
- **Dual purpose** — the `redeem` spending validator (oneshot.ak:10-23) is unmapped:
  a second purpose would be a second program (PAS-01), and its every conjunct (mint
  field read, exact -1 named burn) is below the surface (PAS-11, PAS-15(12)). Recorded
  in header lines 20-31 and LIMITATIONS bullet 1. Per the review ask, a dual-purpose
  source translated to its expressible purpose with the other honestly recorded is
  acceptable — the recording here is thorough, including the lost redemption-burn
  coupling in the net-relation statement.
- **else(_) { fail }** arms (oneshot.ak:20-22,47-49) — recorded as the purpose pinning
  (header lines 29-31). The mocktail tests (oneshot.ak:52-164) are excluded and
  recorded as off-chain scaffolding. Nothing policy-bearing is silently dropped.
- **Net acceptance relation** (header lines 72-82, LIMITATIONS bullet 6): Mint strictly
  weaker by the token-name conjunct after substituting a real authority reference;
  Burn strictly weaker (accept-all); redeem unmapped. I re-derived this independently
  and it is accurate.

## Class 2 — Surface legality (blocking): PASS

- Shell: `program MeshGiftCard;` / `params Context` / `purpose minting` /
  `type GiftCardAction = (Mint, Burn);` / `begin … end.` (.pascard:85-100) — exactly
  PAS-17 shell 2 (params before purpose, no era clause; optional `type` in that slot),
  matching accepted CU-019:37-44 and same-wave CU-052:94-98.
- No `plutus v3` pragma — the W3-sanctioned composition (pragma-plus-mint-forms is the
  known grammar failure; accepted CU-020/CU-137/CU-203/CU-051/CU-227 all use the
  pragma-less minting shell, verified for CU-020:82-86, CU-137:45-49, CU-227:63-68,
  CU-203:56-64).
- Mint forms: `Context.Tx.AuthoritySpent("64-hex", 0)` and `Context.Tx.MintsExactlyOne()`
  are the FC04:5-6 forms verbatim (PAS-11); the literal is exactly 64 hex zeros
  (counted). Case dispatch over `Context.Redeemer` with bare constructor labels and
  `begin…end` branches is the PAS-06/FC05:15-26 form, punctuation exact (non-final
  `end;` at :95, final bare `end` at :98, case-closing bare `end` at :99, program
  `end.` at :100). Guard style `require …;` + final bare `accept` per PAS-07.
- No invented syntax, no cross-language leakage: the only Aiken tokens are verbatim
  source quotations inside the `(** *)` header (sanctioned by PAS-02's FC06 form).
  No `reject(`, no `if/then`, no loops, no `uses`, no typed params, no `var` section —
  nothing from the dossier-only list (PAS-15) and nothing from the locked register
  spliced in (no shell hybridization, the PAS-17 systematic failure mode).

## Class 3 — Idiomaticity (quality): PASS

Reads like FC04's mint guards composed into FC05/FC06's enum+case dispatch — the same
composition as CU-052 and the accepted campaign minting convention. Naming per PAS-14:
`MeshGiftCard` derived from the unit slug (cf. `NftMint`, `NftMultisig`), PascalCase
type `GiftCardAction`, bare labels `Mint`/`Burn` matching the source constructors.
Zero-64 inline placeholder matches CU-203/CU-137. No non-idiomatic-but-legal constructs
found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the header, SOURCE.md (pascard section) and LIMITATIONS.md
(pascard section) audited:

- Both `residual_sc_fragment.mli` citations verify (140-152 → own-policy projection /
  second-entry rejection at 140-143; 162-168 → exactly-once authority).
- "No mint-name accessor exists" — verified by register grep (check 4).
- "A spending purpose would be a second program, which no fixture allows" — PAS-01
  (FC01/FC05 split validators into sibling files).
- W3 selection row 9 confirms the row data SOURCE.md repeats.
- Lane uncertainties honestly disclose that the lane did not run the parse gate and
  that MintsExactlyOne semantics rest on the mli text and CU-201's accepted mapping,
  not on route execution; the decoder requirement is noted as unexercised.
- VERIFICATION.md's pascard record (exit 0, parsed-clean, first diagnostic
  `name: MeshGiftCard`) reproduced exactly by my own run — not fabricated.
- The net acceptance relation is accurate in both directions (weaker on both legs;
  no overstatement anywhere — the header repeatedly flags strict weakness).

## Class 5 — License/provenance (blocking): PASS

Header (.pascard:1-13) carries all A1 fields: unit-id CU-092-mesh-gift-card, corpus-row
CC-0092, repo MeshJS/mesh, pin bb18f613…, path, source sha256 (verified by me),
license Apache-2.0 (matches corpus row and W3-selection row 9 — no GPL/AGPL concern),
purpose minting, base commit 2c2700dc…, date 2026-09-27, lane `w3-cu-0092-pascard`
(W3 unit-based convention, matching sibling CU-052's `w3-cu-0052-pascard`;
coverage.jsonl not read — campaign ledger, hard law). `reviewer: queued` is correct:
this is round 1, the artifact has not been through an earlier review round (PAS-21(1)).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard section) records command via `_build/install/default/bin/pascard`,
exit 0, mechanical state parsed-clean, first diagnostic `name: MeshGiftCard`. I ran the
gate myself (check 2): exit 0, output `name: MeshGiftCard` / `params: [Context]` /
`body: [case]` — exact match. The clean parse is expected and legal here: the artifact
is a route-register artifact (PAS-17 shell 2 + FC00–FC07 forms), which the style guide's
parse-gate note says parses on today's route; per the review ask I judged A3 by
sanction rather than by route acceptance, and every form is sanctioned (Class 2).

## A6 determination

a6_confirmed = **true**: every form in the artifact is sanctioned by the route register
(FC04/FC05/FC06 + PAS-17(2)/PAS-06/PAS-07/PAS-11) and the campaign's accepted minting
conventions, and there is no parse failure to reproduce — the route accepts the
artifact and the clean parse is logged and was reproduced. Per the verdict law, ACCEPT
here is plain acceptance (not accepted-pending-route; that posture applies only when
the route rejects).

## What I did NOT check

- The unit's four sibling-language artifacts (.cabol/.abas/.karda/.clog) and their
  LIMITATIONS/VERIFICATION sections — out of scope for this per-artifact pascard review.
- Any dune/make build (forbidden by the ask); the parse gate used the prebuilt
  `_build/install/default/bin/pascard` binary as directed.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — hard law; lane-id consistency was
  asserted only against the sibling W3 artifact's header, not coverage.jsonl.
- SOURCE.md's controller-level "120/120 provenance_ok" prelude — not per-artifact
  auditable; this unit's own sha256 chain was verified independently instead.
- Whether CU-052 itself is accepted (same wave, possibly unreviewed) — irrelevant to
  this verdict: every form CU-092 shares with CU-052 is independently sanctioned by
  FC04/FC05/FC06, PAS-17(2), PAS-06 and the accepted CU-019/CU-005/CU-137/CU-203
  precedents.
- No corpus code was executed; the corpus root was read only.
