# Senior review — CU-027-cardano-foundation-template-price-bet-ai × pascard (W5 round 1)

- **Verdict: ACCEPT**
- **a6_confirmed: true** (every surface form authority-sanctioned; no parse
  failure existed to reproduce — the recorded clean parse was reproduced
  identically)
- Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution after the Kimi allowance was exhausted (CLAUDE.md);
  date 2026-09-29; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f;
  W5 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.pascard`
  (159 lines; sha256 `55279c9fb97af57fbfed43474d5a0a0e21fd0bdb81a7c77be0d494423b09a3a9`).
- Corpus source of record: `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/pricebet/onchain/aiken/validators/bet.ak`
  (sha256 `f51c8a737f5e40306fe3b62cdc975c00e95420431f88cb56ba0726c66731e9f3`).
  The pinned file is a 19-line thin spend entry delegating all policy to
  `lib/price_bet.ak::validate_bet`; the artifact's fidelity claims cite that
  library and `lib/oracle_datum.ak`, so both were read in full and audited
  (hashes in SHA256SUMS; the adabasic lane's independently recorded library
  hashes match my measurements exactly).

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact> <bet.ak>` — both match the ask's pins exactly
   (`55279c9f…`, `f51c8a73…`). Library hashes: `de5f7bd6…` (price_bet.ak),
   `c4156012…` (oracle_datum.ak), `5dc66163…` (price_bet_test.ak).
2. Full reads: the artifact (159 lines), `bet.ak` (19), `lib/price_bet.ak`
   (167), `lib/oracle_datum.ak` (195), `validators/price_bet_test.ak` (head +
   `grep -n '^validator\|^test '`: 3 `test` blocks — join_success:16,
   win_success:69, timeout_success:137 — and **zero** `validator`
   declarations), SOURCE.md (45), LIMITATIONS.md (84), VERIFICATION.md (42),
   the rubric, `sections/pascard.md` (style guide), the locked exemplar
   `test/family/locked_fc01/family_vesting_claim.pascard`, canonical
   `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard`
   and `FC06-htlc-hashlock/pascard/port.pascard:14-26`, and the prior-wave
   precedents CU-007/CU-008 `.pascard` in full.
3. Parse gate (the ask's exact command):
   `_build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.pascard`
   → stdout `name: CardanoFoundationTemplatePriceBet` /
   `params: [Context]` / `body: [case]`, **exit 0**. This reproduces
   VERIFICATION.md's recorded mechanical state verbatim (exit 0, parsed-clean,
   first diagnostic `name: CardanoFoundationTemplatePriceBet`). No dune/make
   was run; the prebuilt binary was present and current.
4. Phase 8 authority: `PHASE8-DESIGN-ACTIONS.html` — "The validity view
   preserves the full V3 interval and exposes its effective finite lower
   bound under each language's locked spelling. A closed lower bound `t`
   yields `t`; an open lower bound yields `t + 1` millisecond. Infinite or
   malformed lower bounds reject when that checked view i[s accessed]" —
   the exact semantics the artifact header cites for its StartsAfter analysis.
5. Precedent greps: camelCase rename (CU-031 `.pascard:66` `lovelaceAmt`;
   CU-132 `.pascard:158-160` `endAt/cancelCutoff/sellerKey`; CU-210 header:63;
   but CU-038 `.pascard:63` is `logic_hash` snake_case — see finding N-1);
   coverage.jsonl lane cell for this unit (`"lane": "w5-cu-0027-pascard"` —
   matches the artifact header exactly).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing leg of the source traced or recorded. Source = bet.ak
thin spend entry (`expect Some(datum)`, then `validate_bet`) over
price_bet.ak's three-branch `when redeemer is` (lines 49-166):

- **bet.ak:15** `expect Some(datum) = datum` → typed datum decode; "a missing
  or malformed datum rejects" (artifact header, and the FC05/FC07 route
  idiom). Traced.
- **price_bet.ak:150 / :94** signature legs → artifact `Timeout:
  require Context.Tx.SignedBy(Datum.owner);` and `Win: require
  Context.Tx.SignedBy(Datum.player);` (`.pascard:150,155`). Traced with the
  source's exact membership semantics (extra_signatories ∋ key).
- **price_bet.ak:146** `Finite(tx_lower) -> tx_lower > deadline; _ -> False`
  → `require Context.Validity.StartsAfter(Datum.deadline);` (`.pascard:154`).
  Strictness preserved (PAS-10/FC06:23 strict spelling); closed and
  non-finite arms exact, open-lower arm one tick weaker — precisely because
  the source compares the RAW bound while the surface compares the effective
  bound (Phase 8 semantics, check 4); disclosed in LIMITATIONS.md:38. This is
  a correct and honest corner analysis, not a silent simplification.
- **Join (53-84)** — every leg recorded in LIMITATIONS.md:23-27: player==None
  guard (:54, PAS-15(8)); continuing-output/inline-datum rewrite (:56-64,
  PAS-12, PAS-15(6)/(8)); joiner signature reading the CONTINUING datum
  (:66-70, CU-007 adjudication — SignedBy of the spent datum would name the
  pre-join sentinel and is not a guard); five unchanged-field checks (:71-75);
  pot ≥ 2×bet_amount (:76, PAS-15(11)/(12)); and the pre-deadline fence
  (:79-82, no upper-bound endpoint method — beyond the PAS-15 register).
  Branch fails closed via `require Context.Tx.SignedBy(nobody)` with the
  56-zero const (`.pascard:146`) — PAS-19(b) rung, identical to the accepted
  CU-007:111-114 shape; disclosed as a liveness loss (strictly stronger).
- **Win (91-138)** — expressible subset rendered (player signature);
  dropped legs each recorded in LIMITATIONS.md:28-33 with exact source line
  cites: oracle reference-input discovery by script credential (:96-106);
  inline oracle datum decode + get_oracle_price (:109-112;
  oracle_datum.ak:32-41); price ≥ target_rate (:130); freshness
  is_oracle_valid (:124-127; oracle_datum.ak:78-80); payout floor
  (:114-122); pre-deadline fence (:133-136). All line cites verified against
  the library files read in full. Net relation stated (strictly weaker,
  disclosed).
- **Timeout payout floor (:152-158)** — recorded (LIMITATIONS.md:34). Net
  relation stated (strictly weaker, disclosed).
- **Datum (price_bet.ak:19-26)** — field order preserved (owner, player,
  oracleVkh, targetRate, deadline, betAmount); the Option<VerificationKeyHash>
  flattening + 56-zero unjoined sentinel is a disclosed datum-ABI change
  (header + LIMITATIONS.md:35, PAS-15(8)/PAS-21(3)), with correct
  fail-closed behavior on the unjoined arm. ScriptHash/VerificationKeyHash →
  PaymentKeyHash coarsening disclosed (LIMITATIONS.md:36).
- **Redeemer (price_bet.ak:28-32)** — Join/Win/Timeout kept in source order,
  wire positions 0/1/2 (PAS-18, `.pascard:142`).
- **Purpose** — spending preserved (`.pascard:132`); the source project is
  correctly identified as single-purpose (bet.ak is the only validator;
  price_bet_test.ak is 3 test blocks, 0 validators — verified, check 2), so
  the "no minting leg to drop" statement is accurate.
- No silent simplification found; no policy literal, branch, or operator
  inverted. Every header line-citation checked against the source files
  matched (bet.ak, price_bet.ak:19-26/21/49-166/53-84/54/56-64/66-70/71-75/
  76/79-82/91-138/92-94/96-106/109-112/114-122/124-127/130/133-136/143-165/
  144-148/150/152-158; oracle_datum.ak:6-17/32-41/78-80/117-195).

## Class 2 — Surface legality (blocking): PASS

Judged by sanction, not route acceptance. Every form in the artifact is
route-register sanctioned:

- PAS-17 **shell 2**, exact clause order: `program N;` / `params Context` /
  `purpose spending` / `const` / `type … record … end;` / `type A = (…);` /
  `begin … end.` (`.pascard:130-143`) — same shape as the accepted CU-007:98-108
  and CU-008:151-161 and the guide's CU-019/CU-029/CU-041/CU-112 DO cites.
- PAS-02 header `(** … *)`; PAS-03 `purpose spending`; PAS-04 record with
  only PaymentKeyHash/Integer fields + action enum; PAS-06 exhaustive
  `case Context.Redeemer of` with bare labels and exact punctuation
  (non-final `end;`, final bare `end`, case `end`, program `end.` — matches
  FC05 vault.pascard character for character); PAS-07 one `require` per line,
  final bare `accept`; PAS-08 `SignedBy` against datum fields and the typed
  56-hex const; PAS-10 `Context.Validity.StartsAfter` (FC06:23 exact
  spelling); PAS-21(3) 56-zero typed const with the instantiation-placeholder
  disclosure.
- No invented syntax, no dossier-only forms, no cross-language leakage, no
  locked-register-only forms (no `uses`, no `plutus v3`, no `var … as`
  downcasts), no FC04 minting forms (spending-only artifact — the
  v3-pragma-plus-mint-forms hazard is inapplicable). No `reject`, no
  `if/then/else`, no loops, no arithmetic, no `and`/`or` (PAS-07/15).
- The clean parse (exit 0) is the expected mechanical state for a
  route-register artifact per the style guide's parse-gate note; it is
  consistent with, and not evidence against, A3 sanction.

## Class 3 — Idiomaticity (quality): PASS (one non-blocking prose note)

The artifact reads exactly like the campaign's accepted bet-family idiom:
CU-007/CU-008's shell-2 shape, FC05/FC06's dispatch punctuation, FC06's
strict-refund fence. Naming per PAS-14: PascalCase program name derived from
the unit slug (`CardanoFoundationTemplatePriceBet` — also the parse name),
lowercase const (`nobody`), camelCase multiword fields per the CU-031/CU-132/
CU-210 rename precedent (PAS-14 bans snake_case; source fields are
snake_case). Declaration of never-dereferenced fields (oracleVkh, targetRate,
betAmount) with header disclosure follows the accepted CU-007 precedent
(player1/player2). No rewrite suggestions required.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated:

- Provenance hashes verified (check 1). The header's "no vodka import in this
  project, unlike CU-007/008" is true — price_bet.ak imports aiken/*,
  cardano/*, oracle_datum only, and spells raw interval bounds.
- Every source line citation in header and LIMITATIONS verified (Class 1).
- Phase 8 validity-view citation verified verbatim (check 4).
- VERIFICATION.md pascard block reproduced exactly (check 3).
- Precedent claims verified: CU-007 Join fail-closed + SignedBy(nobody)
  (CU-007:101,111-114), CU-008 rung-(a) Timeout/AnnounceWinner with dropped
  payout floors (CU-008:162-177), CU-007 joiner-signature adjudication
  (CU-007:59-63), CU-031/CU-132/CU-210 camelCase. One prose mis-citation
  found — see N-1.
- LIMITATIONS.md:43's three flagged judgment calls are honest and correctly
  framed (Win rung-(a) vs rung-(b) is a defensible posture call consistent
  with the accepted CU-008 precedent; the raw-vs-effective bound reading is
  correct per Phase 8; the lane-id question is moot — see N-2).
- Net acceptance relations stated per branch and overall (PAS-19 requirement)
  and are consistent with the code I read.

## Class 5 — License/provenance (blocking): PASS

Artifact header (`.pascard:1-13`) carries all A1 fields: unit-id, corpus-row
CC-0027, source-repo, pinned commit, source-path, source-sha256, license MIT
(matches the corpus row), purpose spending, base-commit, date 2026-09-29,
lane, reviewer `queued` — correct for a round-1 artifact per the ask (no
earlier review round on this artifact). SOURCE.md carries the same data.
Lane id `w5-cu-0027-pascard` matches the unit's coverage.jsonl cell exactly
(check 5). No license-hygiene issue (MIT).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate for pascard: exit 0,
parsed-clean, first diagnostic `name: CardanoFoundationTemplatePriceBet`. I
reproduced it with the ask's exact command from the repo root: identical
first line and exit code (check 3). The recorded mechanical state matches
reality.

## Findings

Blocking findings: **none**.

Non-blocking observations for the controller:

- **N-1 (prose, class-3 note):** the header's camelCase-rename precedent list
  (`.pascard:111`: "CU-031/CU-038/CU-132/CU-210") mis-cites CU-038 — the
  accepted CU-038 pascard artifact itself uses snake_case `logic_hash`
  (`CU-038-…pascard:63`). The rename precedent is actually carried by
  CU-031/CU-132/CU-210 (all verified). The artifact's own naming is compliant
  and properly disclosed; no correction is required for acceptance, but the
  citation should not be reused as precedent in later waves.
- **N-2 (ledger-level, no artifact action):** lane-id padding is inconsistent
  across coverage.jsonl W5 rows (`w5-cu-028-pascard` vs `w5-cu-0027-pascard`);
  this artifact matches its own coverage row exactly, and LIMITATIONS.md:43
  already flags lane-id reconciliation as a controller matter.
- **N-3 (disclosed, no action):** the open-lower-bound corner of the Timeout
  fence (artifact accepts an open lower bound at exactly the deadline where
  the source's raw `tx_lower > deadline` rejects) is one tick weaker and is
  correctly disclosed in LIMITATIONS.md:38; PAS-16's strict mapping does not
  apply here because the source spells a raw bound, not the vodka helper —
  the header says so and the imports confirm it.

## What I did NOT check

- The other four language artifacts of CU-027 (cabol/abas/karda/clog) and
  their VERIFICATION.md blocks — out of scope for this pascard review; I read
  only the pascard-relevant and shared-audit portions of the companions.
- The wave-level "70/70 provenance_ok" claim in SOURCE.md (wave-wide
  controller statistic; not per-artifact and not reproducible from this
  artifact alone).
- The corpus catalogue row itself (taken from the ask: CC-0027, MIT, path,
  pin — all consistent with SOURCE.md and the verified file hashes).
- No builds: the prebuilt `_build/install/default/bin/pascard` was present
  and answered the parse gate; dune/make were never invoked.
- Translator self-report: not in the repo, not requested, not reconstructed
  (plan §9 bias control). SOURCE.md/LIMITATIONS.md claims were audited
  against reality and credited only where verified above.
