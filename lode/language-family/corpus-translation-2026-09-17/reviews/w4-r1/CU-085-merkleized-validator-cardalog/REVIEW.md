# REVIEW — CU-085-merkleized-validator × cardalog

**VERDICT: ACCEPT** — record as **accepted-pending-route** (A6: every locked-surface form
the artifact uses is authority-sanctioned, and the pre-lock route's parse failure is
reproduced and logged; `a6_confirmed: true`).

Zero blocking or quality findings in all six rubric classes. One non-blocking
observation (OBS-1) is routed to the controller; it spends no revise round.

## Reviewer identity

- Model: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction after the Kimi allowance was exhausted (CLAUDE.md, 2026-09-28 entry).
- Date: 2026-09-28; W4 review round 1 (campaign plan T-21).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to exist:
  `git log -1 --format="%h %ci" 2c2700dcc…` → `2c2700dcc 2026-09-18 20:58:26 +0900`).
  Review run from HEAD `7d4a1a0eedadd3c476945d047f3411ad75abdfea` (the W4 authoring
  commit), branch `integration/corpus-idiomatic-translation-20260917`; no branch
  switch, git read-only throughout.
- Reviewer ≠ author (author lane token `w4-cu-0085-cardalog`; this review is an
  independent spawn). Bias control honored: the translator's self-report is not in the
  repo and was neither requested nor reconstructed; SOURCE.md and LIMITATIONS.md were
  treated as controller-assembled claims, audited line-by-line against reality, and
  credited as proof nowhere.
- Writes this session: only this REVIEW.md and SHA256SUMS inside this dossier
  directory. No campaign ledger touched; no artifact, unit doc, src/, test/, Makefile,
  examples/, or migration-dossier file modified; no corpus code executed (corpus read +
  hashed only); no dune build / make run.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.clog`
- sha256 recomputed this session (`shasum -a 256`):
  `e8af975b73e7b3c0069c6c1f94db1cb6a62fff57283cd84e42004bb4b8c75a54` — matches the ask.
- 145 lines, pure ASCII (`file` → `ASCII text`), no CR, no tabs, trailing newline
  (verified: `LC_ALL=C grep -n $'\r\|\t'` → no matches; `tail -c 1 | xxd` → `0a`).
  Programmatic check (`awk 'NR>125 && $0 !~ /^%/ && $0 !~ /^$/'`): the only
  non-comment lines are the eight code forms `:- module/2`, `:- use_module/1`,
  `:- plutus(v3).`, `:- export_validator/1`, and the five-line fact clause — nothing
  else exists in the file.

## Corpus source of record

- `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/merkelized-validator.ak`
- sha256 recomputed this session: `249ba161d14bf0645c5589e0b206d45331c5198868b78c05d1946d0c23d3b2e4`
  — matches the ask's expected value and the artifact header line 6.
- Read IN FULL (122 lines). It is a design-pattern library: two generic redeemer
  records (`ComputationRedeemer<a,b>{input_arg, result}` :37-40,
  `ValidationRedeemer<a>{input_arg}` :45-47), two delegating-side functions
  (`delegated_compute` :53-77, `delegated_validation` :81-99) and two withdrawal-side
  wrappers (`computation_withdrawal_wrapper` :104-111,
  `validation_withdrawal_wrapper` :116-121). No hash/merkle, amount, signer, deadline,
  or mint logic exists in the file — the artifact's "none is added" claim (header :34-35)
  is confirmed against the full read; nothing merkle-like is fabricated.
- Row facts independently confirmed: `waves/W4-selection.md:68` →
  `| 85 | CU-085-merkleized-validator | CC-0085 merkleized validation | MIT |`; the
  snapshot's `LICENSE` is MIT (Copyright 2024 Anastasia Labs).

## Checks run (all executed this session)

1. `shasum -a 256 <artifact>` → `e8af975b…8c75a54` (matches ask).
2. `shasum -a 256 <corpus source .ak>` → `249ba161…3d3b2e4` (matches ask/expected).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` →
   `a806be07…f3e22ff5` (matches `sections/cardalog.md:7`).
4. Parse gate reproduced from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.clog`
   → **exit 1**, `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.clog:126:39-126:39: invalid character '['`
   — bit-for-bit identical to VERIFICATION.md:42. Column 39 of line 126 is the `[` of
   the locked `module/2` export list: the pre-lock route rejecting a locked form.
5. Route baseline reproduced: `_build/install/default/bin/cardalog check
   test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
   `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['` — the byte-locked fixture
   itself fails today's route on the same form class, matching `HARNESS.md:74` and the
   artifact header's citation (:122-124).
6. Sibling-citation audit (read in the corpus snapshot, not executed):
   `lib/aiken-design-patterns/utils.ak:18-26` — `get_withdraw_scripts_redeemer_at`,
   `expect Some(...) = redeemers |> list.at(redeemer_index)` at :23 and
   `expect Withdraw(Script(withdraw_script_hash)) == rdmr_pair.1st` at :24 — both
   exactly as the artifact header cites (:23-24). `validators/examples/merkelized-validator.ak`
   read in full: `ExampleSpendRedeemer` :12-15 (used via `r.withdraw_redeemer_index`
   at :45), delegating side as `spend/4` at :23 inside `validator spending_example`
   :19, withdrawal side as two staking scripts with `withdraw/3` at :62 and :79 — all
   as cited in the header (:42-45, :101-103).
7. Phase 8 authority extraction (PHASE8-DESIGN-ACTIONS.html, sections fc01-cardalog,
   ld-d1, ld-d2, cardalog, coverage): locked ordinary-Prolog form list
   ("module/2, use_module/1, predicate indicators, directives, compound terms,
   underscore-prefixed ignored variables, a clause, conjunction, and the final
   period"); LD-D1 named-ignore law ("None of these forms bypasses validation of its
   enclosing schema"); LD-D2 "Unknown, duplicate, unused, or contradictory bounds are
   located errors"; wire facts `Constr 1 [TxOutRef, Maybe Datum]` (Spending) and
   `RewardingScript = Constr 2 [Credential]` — the last confirming the artifact
   header's wire-fact citation (:40-41). Only `spending_script/2` is attested as a
   head purpose constructor in the locked fixture/authority — confirming the
   withdrawal-purpose gap claim.
8. Precedent verification: `reviews/pilot-r1/CU-084-transaction-level-minting-cardalog/REVIEW.md`
   → `**VERDICT: ACCEPT**` (accepted-pending-route); `reviews/w1-r1/CU-086-parameter-validation-cardalog/REVIEW.md`
   → `**VERDICT: ACCEPT**` (accepted-pending-route). Both artifacts read in full and
   compared form-by-form (module/2 export list, `use_module(cardano_plutus_v3)`,
   `plutus(v3)`, `export_validator/1`, fact clause `script_context(_TxInfo, _Redeemer,
   spending_script(_TxOutRef, _Datum))`, no datum module, no traversal_bound) — CU-085
   matches the accepted same-repo/same-commit convention exactly.
9. Wave-convention check: `% reviewer: queued (a senior review is pending; you never
   self-accept)` and `% lane: w4-cu-NNNN-cardalog` are byte-identical across all four
   W4 cardalog artifacts (CU-010, CU-055, CU-056, CU-085 — grepped).
10. Byte-level checks on the artifact (itemized under "Artifact under review").

## Six scored classes

### 1. Fidelity — PASS

- The source is a library with no acceptance relation of its own: every gate value
  (`staking_validator`, `function_input`, the coercers, `redeemer_index`,
  `function`/`validation`) is a caller parameter — confirmed by the full read. The
  artifact's posture (expressible-subset rung (a): the delegating half as the
  spending-purpose boundary head, header :71-89) follows the accepted same-repo
  CU-084/CU-086 disposition for exactly this situation; the pinned example confirms
  the delegating side is instantiated as a spending validator (`spend/4` at example
  :23), grounding the spending boundary choice.
- Every policy-bearing construct of the delegating gate is gapped with an accurate
  LIMITATIONS entry: the redeemers `list.at` lookup at `redeemer_index` (utils.ak:23 —
  verified), the `Withdraw(Script(hash))` purpose equality (utils.ak:24 — verified),
  the higher-order coercer/computation callbacks (CLG-15 excludes `call/1` — verified
  in the style-guide table), the redeemer payload binding (CLG-15 row "redeemer-pattern
  clause heads" — verified), and `delegated_compute`'s result return (dropped as
  non-policy with the boolean-Horn reason, LIMITATIONS :78).
- The withdrawal (wrapper) half is not rendered, with the accurate reason (no attested
  purpose constructor; bodies are callback applications) — LIMITATIONS :77.
- The purpose is not swapped: the coupling is recorded as `spending+withdrawal`
  (header :8), the expressible spending leg carried, the withdrawal leg recorded as a
  gap — the rubric's acceptable dual-purpose case, honestly recorded.
- CLG-17 net-relation sentence present and semantically accurate (LIMITATIONS :79):
  the entry accepts every well-formed spending-purpose context — strictly WEAKER than
  the source's delegating gate (which additionally required the Withdraw-purpose
  redeemer at the index with `input_arg` identity). "Strictly weaker" is correct: the
  artifact's language is a strict superset.
- No silent simplification: every deviation I could find in a line-by-line comparison
  has a LIMITATIONS entry; no literal, signer, deadline, or mint policy is fabricated
  (the file contains zero facts/constants).

### 2. Surface legality — PASS

- All eight code forms are sanctioned: `:- module(Name, [Exports]).` (fixture :1),
  `:- use_module(cardano_plutus_v3).` (fixture :2), `:- plutus(v3).` (fixture :5),
  `:- export_validator(delegated_validation/1).` (fixture :6), fact clause with
  `script_context/3` (authority: "context tag 0 and arity 3") and `spending_script/2`
  (authority: "Spending tag 1 and arity 2"; wire `Constr 1 [TxOutRef, Maybe Datum]`),
  named `_`-prefixed ignores (fixture :13-14, LD-D1), final period. A fact is "a
  clause" under the authority's ordinary-Prolog form list; facts are attested in the
  canonical sources (FC03 `port.clog:8-10`, FC05 `dispatch.clog:17-21`) and in both
  accepted precedents (CU-084 :73-77, CU-086 :88-92 are facts).
- Deviations from the fixture skeleton are both disclosed and precedented: no datum
  module (library is datum-agnostic; `_Datum` sits at the Maybe position where a bare
  variable matches both `just(...)` and `nothing` while the schema still checks the
  position — LD-D1; accepted identically in CU-084 :50-54 and CU-086 :65-69); no
  `traversal_bound` (no clause enumerates signers, and LD-D2 makes unused bounds
  located errors — the fixture declares one only because its body calls `tx_signer/2`).
- No invented syntax, no cross-language leakage, no pseudo-imports, no embedded UPLC,
  none of the CLG-08/CLG-15 exclusions (`->`, `;`, `!`, `once/1`, `findall/3`,
  `call/1`, negation, dossier draft forms) — programmatic check (item under "Artifact
  under review") confirms the code section contains nothing else.
- The route rejection is the A6 evidence pattern, not a defect: the failing character
  is the `[` of the locked `module/2` export list at 126:39 — the same form the
  byte-locked fixture itself is rejected on (reproduced at 1:33; HARNESS.md:74
  baseline). Judged by sanction, not route acceptance, per the ask.

### 3. Idiomaticity — PASS

- The artifact reads exactly like the accepted same-repo idiom (CU-084/CU-086):
  percent-only header with the A1 provenance block first, a technical analysis block
  modeled on the CLG-01 FC05 pattern with per-line source citations, the fixture's
  directive order, an entry comment in the fixture :9 style ("The head exposes the
  complete outer V3 path…"), and a policy-descriptive entry name (`delegated_validation/1`
  — the source function's own name, CLG-14, as CU-084 kept `validate_mint/1`).
- No non-idiomatic-but-legal construct found. No rewrite suggestions required.

### 4. Honesty — PASS

- Every testable claim audited and confirmed (see Checks run 1-9): both sha256s, every
  source-line citation (all accurate), the sibling-file citations, the wire facts, the
  license, the W4 row, and the parse diagnostic (reproduced bit-for-bit).
- No overstated fidelity: the header/LIMITATIONS repeatedly state the entry is
  strictly weaker than the source gate and that the withdrawal half is not rendered.
- No missing limitations: the expressibility gaps cover every body construct of all
  four source functions; the docstring-summation non-translation is even recorded
  (LIMITATIONS :81, source :26-36 verified as doc comment).
- No fake verification data: VERIFICATION.md's exit code, mechanical state, and full
  diagnostic are exactly what the route produces today.

### 5. License/provenance — PASS

- Header lines 1-12 carry: unit id, corpus row CC-0085, repo, pinned commit, source
  path, source sha256 (verified), license MIT (verified against the snapshot LICENSE),
  base commit, date 2026-09-28, lane `w4-cu-0085-cardalog` (unit-based, matching the
  accepted W1/W4 lane convention), reviewer field, purpose. SOURCE.md's cardalog
  section (`Purpose (header): spending+withdrawal`) matches the artifact header.
- Reviewer field: this is round 1, so `queued` is correct per the rubric — see OBS-1
  for the parenthetical note.

### 6. Parse evidence — PASS

- VERIFICATION.md:37-42 records the cardalog gate: command
  (`dune exec cardalog -- check <artifact>`, executed via
  `_build/install/default/bin/cardalog`, snapshot copy), exit 1, mechanical state
  `parse-rejected-route-prelock`, and the full first diagnostic line. I reproduced the
  run from the repo root with the installed binary and got the identical exit and
  diagnostic (Check 4).

## A6 determination

`a6_confirmed: true` — (a) every locked-surface form in the artifact is sanctioned by
the locked fixture / Phase 8 authority / style guide (itemized in class 2), and (b)
the parse failure is reproduced (Check 4) and logged in VERIFICATION.md:37-42. The
artifact is recorded **accepted-pending-route**.

## Observations (non-blocking, no revise round)

- **OBS-1 (controller note, wave-wide):** the reviewer field reads
  `queued (a senior review is pending; you never self-accept)` where the pilot and W1
  precedents wrote bare `queued` (CU-084 :12, CU-086 :12). The parenthetical is
  accurate, self-accepts nothing, and is byte-identical across all four W4 cardalog
  artifacts (CU-010/055/056/085), so it is a wave-template convention, not a unit
  defect; the field's value still leads with `queued`, which is correct for a round-1
  artifact. Routed to the controller for the wave template; no artifact change needed.

## What I did NOT check

- The other four language artifacts of CU-085 (cabol/pascard/adabasic/karda) and their
  routes — out of scope for this per-artifact review (their divergent purpose tokens
  are flagged for controller reconciliation in LIMITATIONS itself; the cardalog token
  is internally consistent with its artifact).
- The campaign ledgers (catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl) — not present at the campaign directory path I inspected
  (`lode/language-family/corpus-translation-2026-09-17/` holds only HARNESS.md,
  REVIEW-RUBRIC.md, STYLE-GUIDE.md, WORK-ORDER-TEMPLATE.md, sections/, reviews/,
  waves/); row facts were instead confirmed via the corpus snapshot and
  `waves/W4-selection.md:68`. No ledger was written.
- The process attestation that the authoring lane itself never ran the route (not
  independently derivable from the repo); the substantive requirement — that the
  recorded diagnostic is genuine — is satisfied by my bit-for-bit reproduction.
- CU-089's cardalog artifact was not read in full; the header's CU-089 citations are
  idiom context only, and the artifact's own no-tag-fact reasoning stands on the
  source's single-constructor record types, which I verified directly (:37-40, :45-47).
- No corpus code was executed (law); no dune build / make was run; the cardalog binary
  used was the pre-existing `_build/install/default/bin/cardalog`.
