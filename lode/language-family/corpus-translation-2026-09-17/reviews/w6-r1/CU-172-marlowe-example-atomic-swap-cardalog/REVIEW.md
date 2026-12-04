# Senior review — CU-172-marlowe-example-atomic-swap × cardalog (W6 round 1)

- **Verdict: ACCEPT** — a6_confirmed = true; record as **accepted-pending-route**
  (the base-commit `cardalog check` route rejects the locked surface, reproduced below).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-30. **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
  **Round:** W6 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.clog`
  (sha256 `7c25a0720e25471303d4d784d6486cf5ec089c70255942620111f3bb1ec5449e`, recomputed
  this session — matches the ask).
- **Corpus row:** CC-0172, Marlowe example — Atomic swap, Peer-to-peer swap, Apache-2.0.
- **Source of record:** `marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml`
  @ marlowe-lang/marlowe-cardano 99f432d8ef9dbd1b52b7fa089254de15913b490f — read in full
  (186 lines); sha256 recomputed `01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b`,
  matches the expected value. Note: the corpus checkout stores the pin under the short
  directory name `99f432d8ef9d`, not the full hash; the file and hash are the pinned ones.

## Zero blocking findings across the six rubric classes

No class-1/2/4/5/6 finding; no class-3 finding. Evidence per class below.

### 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator and state transition of the source's
on-chain subject (the Initialize source block, yaml :35-89) is traceable in the artifact
or recorded in LIMITATIONS.md; no silent simplification found; purpose not swapped.

- **Subject selection (CLG-18):** the yaml's only on-chain policy is the embedded Marlowe
  contract (`Initialize … source:`, :31-89); the remaining ops are marlowe-cli driver
  choreography (wallets :5-19, mint :21-27, prepares :111-151, withdrawals :165-177,
  balance checks). The artifact translates the embedded contract and discloses the
  dropped driver in BOTH the header (:40-55) and LIMITATIONS.md — the CU-145
  off-chain-scope convention (CU-145 review w4-r1: ACCEPT). The W6 model-translation
  framing matches `waves/W6-selection.md:23-25` ("Marlowe contract definition, not raw
  Plutus" — verified verbatim in the campaign file this session).
- **Stage structure:** the two reachable pre-close stages map to datum constructors in
  evaluation order — `swap_state_awaiting_ada_deposit = Constr 0` (outer when, yaml :36-89)
  and `swap_state_awaiting_other_deposit = Constr 1` (inner when, :49-87) — artifact
  :70-72, :314, :333. No close constructor is invented, matching the CU-169 convention
  and the source (close ends the contract; the state datum ceases to exist).
- **Timeout literals:** stage-1 (outer) `1929587625000` (yaml :88) spelled as the fence
  `From < 1929587625000` (artifact :318); stage-2 (inner) `1961123625000` (yaml :86) as
  `From < 1961123625000` (artifact :337). Both constants verified against the yaml; both
  timeout continuations are `close` (:87, :89), recorded as fail-closed with no invented
  accepting clause (artifact :193-198).
- **Deposit legs:** amounts 30000000 (= 1000000×30, yaml :40-42; driver :115) and
  25000000 (= 1000000×25, yaml :53-55; driver :142), parties (role tokens "Ada provider"
  :38-39, "Other provider" :51-52), own-role accounts (:46-47, :59-60) — all cited with
  correct source lines in the header (:158-177) and carried on the no-clause carriers,
  with the inexpressibility of the EQUAL-match recorded in LIMITATIONS.md (the
  Semantics.hs:684-685 citation verified below).
- **Cross-pays + close:** pay 30000000 Ada provider→Other provider party (yaml :62-72)
  and 25000000 Other provider→Ada provider party (:74-84), then close (:85) — recorded
  verbatim in the header (:178-191) and carried by `swap_pays_paid_and_closed/1`.
- **Dual purpose honestly handled:** the driver's Mint op (:21-27) mints role tokens via
  the CLI's one-time mint; the yaml defines no minting-policy logic, so no minting leg is
  translated and purpose stays spending (A9) — artifact :50-52, :57-61. The payout-script
  withdrawals (:165, :177) are recorded as not policy content of this row (:53-55) —
  correct: they run on Marlowe's separate payout script, whose checks this yaml does not
  define.
- **Redeemer model:** the two-tag Constr alphabet (ada deposit = 0, other deposit = 1,
  source-appearance order :37 before :50, the same order the driver applies them :111/:138)
  is a disclosed model encoding with the multi-input ABI deviation disclosed
  (artifact :86-111) — judged per the W6 ask against the pinned Marlowe V1 semantics, not
  against a direct-Plutus-port expectation.

### 2. Surface legality (blocking) — PASS

Every form in the code (artifact :248-339) is sanctioned by the locked fixture, the Phase
8 authority, or the style guide; no invented syntax; no cross-language leakage.

- Directive skeleton `:- module/2` + `:- use_module(cardano_plutus_v3)` + datum module +
  `:- plutus(v3)` + `:- export_validator/1` — locked fixture `test/family/locked_fc01/family_vesting_claim.clog:1-6`
  (CLG-02). Module name `cu172_marlowe_example_atomic_swap` follows the accepted
  unit-prefixed convention (CU-145 `cu145_plutus_apps_use_case_multisig_state_mach`,
  CU-056 `cu056_cardano_swaps`, CU-212 `cu212_pebble_two_party_escrow` — verified by grep
  this session).
- `:- predicate/argument/determinism` directives with `integer` and `tx_info` argument
  types — LD-D3 authority-sanctioned supplemental forms (PHASE8-DESIGN-ACTIONS.html
  §ld-d3, read this session); identical `integer` usage in the ACCEPTED CU-145 artifact
  (:200-212 region, verified by read).
- Tag facts + `selected_*` dispatch over `tx_redeemer_constr/1` — FC05 dispatch idiom
  (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`),
  CLG-08/CLG-09; identical pattern in accepted CU-145 (:229-249).
- Nested head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(...)))`
  — fixture :10-17 (CLG-04); 0-ary datum stage atoms as in accepted CU-145
  (`multisig_state_holding`, CU-145 :262).
- `tx_validity_start(TxInfo, From), From < <literal>` — CLG-07 (relation then one
  comparison, both sides ground); a raw numeric literal in the comparison is attested at
  `examples/family/contracts/FC06-htlc-hashlock/cardalog/refund.clog:12` (`Lower >= 2000`);
  the strict `From <` spelling is the accepted CU-204 precedent (CU-204-vesting.clog:113-114,
  verified by grep).
- Named ignores `_Redeemer`/`_TxOutRef`, one use per clause, never rebound (CLG-05);
  repetition across clauses is per-clause scoping, identical to accepted CU-145.
- No cut, if-then-else, disjunction, negation, aggregates, Mercury syntax, invented
  accessors, or foreign spellings — grep over the artifact matched such tokens only
  inside `%` prose comments, never in code (command in checks below).
- `traversal_bound/2` omitted with recorded justification (no reachable `tx_signer/2`
  goal; an unused bound is a located error, LD-D2) — the accepted CU-145 precedent omits
  it with the same reasoning (CU-145 :142, verified by read).
- Datum module `swap_state_v1` is a lane-declared import — exactly the CLG-15 final-row
  case ("product schema modules … not yet resolvable product libraries … → A6
  accepted-pending-route applies"), as in accepted CU-145's `multisig_state_v1`.

### 3. Idiomaticity (quality) — PASS

Reads like the accepted CU-145/CU-169 cardalog line: provenance banner → subject
selection → gap register → posture → net relation → skeleton notes → directives → tag
facts → dispatch → two head clauses. Naming is policy-descriptive snake_case throughout
(CLG-14); layout matches the fixture's directive order; conventions match accepted
precedents (module naming CU-145/CU-056/CU-212; lane id `w6-cu-172-cardalog` matches the
accepted non-padded CU-212 form `w2-cu-212-cardalog`; fence spelling CU-204; carrier
framing CU-145). No non-idiomatic-but-legal construct found that needs a rewrite
suggestion.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header was audited; none
overstated, none fabricated.

- Source sha256 recomputed independently: matches (see checks).
- All source line citations spot-checked exhaustively against the yaml read in full —
  :1, :5-19, :21-27, :26-27, :29, :31-35, :36-49, :40-47, :50-60, :53-60, :61-85,
  :62-72, :74-84, :85-89, :93-107, :95-99, :103-107, :111-124, :112-120, :115, :126,
  :128-134, :130-134, :138-151, :139-147, :142, :148-151, :153, :157-161, :163, :165,
  :169-173, :175, :177, :181-185 — all correct (parties, amounts, timeouts, balances,
  withdrawals as cited).
- All six pinned-Semantics.hs citations verified by direct read of
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs` at the pinned commit:
  :606-612 `paidAmount = min balance amountToPay` / `ReducePartialPay`;
  :620-624 `When … if endTime < timeout then NotReduced`;
  :627-628 `if timeout <= startTime then Reduced … cont`;
  :630 `AmbiguousTimeIntervalReductionError`;
  :684-685 `applyAction (IDeposit …) (Deposit …) = if accId1 == accId2 && party1 == party2
  && tok1 == tok2 && amount == evalValue …`;
  :737-738 `applyInput … (When cases _ _) = applyCases env state input cases`.
- Net acceptance relation ("stronger than the source — rejects every context, including
  every context the source accepts", header :216-224; LIMITATIONS cardalog bullet 5)
  verified TRUE from the code: both entry clauses call carrier predicates
  (`ada_deposit_honoured/1`, `other_deposit_stage_relocked/1`,
  `other_deposit_honoured/1`, `swap_pays_paid_and_closed/1`) that are declared
  (:272-283) with no defining clauses anywhere in the artifact — no clause can succeed.
- `tx_output/2` is pkh-keyed (FC05 `dispatch.clog:11` `tx_output(payment_key_hash::out,
  integer::out)`) — the declined-partial-pay reasoning is factually grounded.
- Datum-module distinctness claims verified: CU-056 `swap_datum_v1`, CU-169 `zcb_state_v1`,
  CU-170 `escrow_state_v1`, CU-171 `cfd_state_v1` (grep this session) — CU-172's
  `swap_state_v1` is distinct from all four, as claimed.
- The 27-ADA decomposition (25 proceeds + 2 ADA creation deposit) is labelled an inference
  from the narrated balances (16+27=43) in LIMITATIONS cardalog uncertainty 1 — honest
  labelling of an interpretation, not an overstated fact; the arithmetic is coherent with
  the yaml's narrated balances (:128-134, :163-173) and minLovelace 2000000 (:32).
- The lane/controller division is coherent: the lane discloses it ran no parsers
  (header :245-246; LIMITATIONS uncertainty 4) and VERIFICATION.md records the
  controller's mechanical gate — whose data I reproduced exactly (below), so the recorded
  evidence is genuine, not fabricated.
- Bias control honoured: the translator's self-report was not in the repo and was neither
  requested nor reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against
  reality, none credited as proof.

### 5. License / provenance (blocking) — PASS

Header (:1-13) carries unit id, corpus row CC-0172, repo, full pin, source path, source
sha256 (with an accurate recomputation note — I recomputed it too), license Apache-2.0,
purpose `spending`, base commit 2c2700dcc…, date 2026-09-30, lane `w6-cu-172-cardalog`,
reviewer `queued (a senior review is pending; you never self-accept)` — correct for a
round-1 artifact per the rubric (queued-plus-reviewer-id is only for artifacts already
through an earlier round). SOURCE.md mirrors every field. Apache-2.0 needs no recorded
user decision (no GPL/AGPL involvement).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cardalog section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line ending `:248:46-24` — the
exact form the campaign's record convention specifies. I reproduced the gate myself:

```
$ _build/install/default/bin/cardalog check \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.clog:248:46-248:46: invalid character '['
exit=1
```

(Run from `/Users/angerman/Projects/zw3rk/cabol`; the binary is a symlink to
`_build/default/src/cardalog/cardalog_main.exe`, pre-existing — no build was run.)
Line 248 col 46 is the `[` of the module export list — the same locked-surface bracket
class that rejects the byte-locked fixture itself (style guide read-first item 1,
HARNESS.md baseline 2026-09-22). This is evidence, not a defect (A6).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (class-2 evidence above: fixture forms, LD-D3 directives, CLG-08/09
dispatch, CLG-07 fence, accepted CU-145/CU-204 precedent for every convention); and
(b) the parse failure is reproduced and logged (class-6 evidence above). The artifact
qualifies for **accepted-pending-route** recording.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `7c25a072…ec5449e` (matches the ask).
2. `shasum -a 256` on the corpus source (short-pin path) → `01153ef6…2095b` (matches
   the expected row hash); full read of the 186-line yaml.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic above
   (reproduces VERIFICATION.md).
4. Full read of the artifact (339 lines), the locked fixture, FC05 dispatch.clog, the
   style guide `sections/cardalog.md`, the rubric, and the Phase 8 authority sections
   fc01-cardalog / LD-D1–LD-D4 (grep + sed of the HTML).
5. Direct reads of `Semantics.hs` at the pinned commit for all six cited line ranges.
6. Greps for forbidden forms in the artifact; for module/lane/datum-module naming across
   CU-005-lineage accepted artifacts (CU-145, CU-056, CU-204, CU-212) and the W6
   siblings (CU-169/170/171); for `traversal_bound` handling in accepted artifacts;
   verification of the `waves/W6-selection.md` quote.
7. Read of CU-145's w4-r1 REVIEW.md verdict line (ACCEPT, a6_confirmed=true,
   accepted-pending-route) to confirm the precedent's standing.

## What I did NOT check

- `units.jsonl` row 172 ("W6 model-translation track" reason) — campaign ledger, no-touch
  law. The model-translation framing is independently confirmed by W6-selection.md and
  the ask itself, so nothing rests on the ledger.
- The translator's self-report — not in the repo; per bias control it was not sought.
- The unit's four sibling-language artifacts (cabol/pascard/adabasic/karda) — out of
  scope for this per-artifact cardalog review; SOURCE.md's summaries of them were not
  audited beyond noting they exist with matching provenance fields.
- The W6 sibling cardalog artifacts CU-169/170/171 are themselves unreviewed (queued);
  I used them only to confirm that CU-172's citations of their conventions are real, and
  grounded every convention judgment on accepted precedents (pilot CU-005/017/041/112
  lineage via the style guide's own citations; W1-W5 CU-056/CU-145/CU-204/CU-212).
- No dune/make invocation of any kind (forbidden); the pre-existing `_build` binary was
  used via the exact command the ask named.
- Claimed line numbers inside `W6-selection.md` beyond the quoted sentence; Run.hs /
  Transaction.hs citations that appear only in OTHER languages' LIMITATIONS sections
  (out of scope for this cell; the cardalog-section citations were all verified).
