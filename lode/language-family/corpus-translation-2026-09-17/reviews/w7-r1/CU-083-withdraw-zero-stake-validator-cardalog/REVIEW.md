# REVIEW — CU-083-withdraw-zero-stake-validator × cardalog

**VERDICT: ACCEPT** — record as **accepted-pending-route** (A6: every locked-surface form
the artifact uses is authority-sanctioned, and the pre-lock route's parse failure is
reproduced and logged; `a6_confirmed: true`).

Zero blocking or quality findings in all six rubric classes. Two non-blocking
observations (OBS-1, OBS-2) are routed to the controller; neither spends a revise round.

## Reviewer identity

- Model: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction after the Kimi allowance was exhausted (CLAUDE.md, 2026-09-28 entry).
- Date of record: 2026-09-30 (review session 2026-10-02); W7 review round 1
  (campaign plan T-21).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to exist:
  `git log -1 --format="%h %ci" 2c2700dcc…` → `2c2700dcc 2026-09-18 20:58:26 +0900`).
  Review run from HEAD `0851e64b7` (2026-10-02 15:00:33 +0900, the W7 authoring commit
  "campaign(w7): author 135 makeup-wave artifacts — 135/135 lanes, r1 gate clean"),
  branch `integration/corpus-idiomatic-translation-20260917`; no branch switch, git
  read-only throughout; unit files committed-clean at HEAD (`git status --porcelain`
  over the unit directory → empty).
- Reviewer ≠ author (author lane token `w7-cu-0083-cardalog`; this review is an
  independent spawn). Bias control honored: the translator's self-report is not in the
  repo and was neither requested nor reconstructed; SOURCE.md and LIMITATIONS.md were
  treated as controller-assembled claims, audited line-by-line against reality, and
  credited as proof nowhere.
- Writes this session: only this REVIEW.md and SHA256SUMS inside this dossier
  directory. No campaign ledger touched; no artifact, unit doc, src/, test/, Makefile,
  examples/, or migration-dossier file modified; no corpus code executed (corpus read +
  hashed only); no dune build / make run.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.clog`
- sha256 recomputed this session (`shasum -a 256`):
  `829c4c1ef48253e6d61ed552b7dcea0554cfc80e2e89c2745971cb8835bf1f07` — matches the ask
  and `coverage.jsonl` `artifact_sha256`.
- 147 lines, pure ASCII (`file` → `ASCII text`), no CR, no tabs (`LC_ALL=C grep -c` → 0),
  trailing newline (`tail -c 1 | xxd` → `0a`). 135 `%` comment lines; the only
  non-comment lines are the nine code forms (programmatic check
  `awk 'NR>1 && $0 !~ /^%/ && $0 !~ /^$/'`): `:- module/2`, `:- use_module/1`,
  `:- plutus(v3).`, `:- export_validator/1`, and the five-line fact clause — nothing
  else exists in the file.

## Corpus source of record

- `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/stake-validator.ak`
- sha256 recomputed this session: `964a8ce3a73e457fc600700a835ca71cbb02d2292e9f62a5354987a70f352b1a`
  — matches the ask's expected value, the artifact header line 6, and `units.jsonl`.
- Read IN FULL (77 lines). It is a design-pattern LIBRARY for the "withdraw zero trick":
  module docstring :1-10, imports :12-17, and three `pub fn` helpers —
  `validate_withdraw/4` :27-39, `validate_withdraw_with_amount/6` :44-64,
  `validate_withdraw_minimal/3` :69-77. No concrete hash, amount, signer, deadline, or
  mint logic exists in the file — `withdraw_script_hash`, `withdraw_redeemer_index`,
  `withdrawal_index`, and the `withdraw_redeemer_validator` callbacks are all caller
  parameters; the artifact's "none is fabricated here" claim (header :32-34) is
  confirmed against the full read; the artifact contains zero facts/constants.
- Row facts independently confirmed: `units.jsonl` line 51 → CC-0083, category
  "Stake validator / withdrawal", license `MIT`, source pin exactly as the header
  records; `waves/W7-makeup-selection.md:11` (user decision 2026-09-30, makeup wave)
  and `:47` (`| 83 | CU-083-withdraw-zero-stake-validator | lib/aiken-design-patterns/stake-validator.ak | MIT (fall-through) |`);
  the snapshot's `LICENSE` is MIT (Copyright (c) 2024 Anastasia Labs) — read directly.

## Checks run (all executed this session)

1. `shasum -a 256 <artifact>` → `829c4c1e…bf1f07` (matches ask and coverage.jsonl).
2. `shasum -a 256 <corpus source .ak>` → `964a8ce3…f352b1a` (matches ask/expected).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` →
   `a806be07…f3e22ff5` (matches `sections/cardalog.md:7`).
4. Parse gate reproduced from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.clog`
   → **exit 1**, `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.clog:128:48-128:48: invalid character '['`.
   Column 48 of line 128 is the `[` of the locked `module/2` export list (verified by
   character count: `:- module(` cols 1-10, 35-char module name cols 11-45, `,` 46,
   space 47, `[` 48) — the pre-lock route rejecting a locked form. VERIFICATION.md:47
   records exit 1 / `parse-rejected-route-prelock` and the same diagnostic as a strict
   prefix truncated at exactly 200 characters (recorded len 200 vs full 231; prefix
   relation verified programmatically) — see OBS-1.
5. Route baseline reproduced: `_build/install/default/bin/cardalog check
   test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
   `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['` — the byte-locked fixture
   itself fails today's route on the same form class, matching `HARNESS.md` baseline
   2026-09-22 (as cited by the artifact header :124-126) and `sections/cardalog.md:24-26`.
6. Sibling-citation audit (read in the corpus snapshot, not executed):
   `lib/aiken-design-patterns/utils.ak:18-26` — `get_withdraw_scripts_redeemer_at`,
   `expect Some(rdmr_pair) = redeemers |> list.at(redeemer_index)` at :23 and
   `expect Withdraw(Script(withdraw_script_hash)) == rdmr_pair.1st` at :24 — both
   exactly as the artifact header cites (:21-24, :59). `validators/examples/stake-validator.ak`
   read in full: `ExampleSpendRedeemer` :8-11 (fields used at :30/:32 — exactly as the
   header cites :47-48, :107-108), `validator spend` :15-48 (closing brace :48; header
   cites :15-47 — immaterial one-line undercount of the closing brace), `validator
   witdhraw` (withdraw purpose) :52-66 — all as cited (header :47-49).
7. Phase 8 authority extraction (`PHASE8-DESIGN-ACTIONS.html`, grepped directly):
   `RewardingScript = Constr 2 [Credential]`, `Constr 1 [TxOutRef, Maybe Datum]`
   (Spending), and the LD-D1 named-ignore law ("…bypasses validation of its enclosing
   schema"). Confirms the header's wire-fact citation (:40-41) and its "no attested
   purpose constructor" gap claim: only `spending_script/2` is attested as a head
   purpose constructor in the locked fixture/authority.
8. Substrate-vs-surface tension resolved: `units.jsonl` reason notes "REWARDING purpose
   and redeemer-table introspection are wired in the substrate" — that is the CABOL
   substrate (see `src/cardalog/family_ports.ml:486-487`,
   `src/cardalog/residual_sc_narrowing.ml:1525`, Rewarding wired for the pre-lock
   narrowing/residual path), not the locked cardalog surface. Repo grep:
   `spending_script` appears nowhere in `src/`; `rewarding_script`/`withdraw_script`
   appear nowhere in `src/` — confirming `sections/cardalog.md` CLG-15 ("product
   schema modules … not yet resolvable product libraries at the campaign base commit
   → A6 applies"): the locked head vocabulary is exactly what the fixture + authority
   attest, and no withdrawal/rewarding constructor exists in it. The artifact's gap
   claims #1-#2 (:54-62) are accurate for this surface.
9. Precedent verification: `reviews/w4-r1/CU-085-merkleized-validator-cardalog/REVIEW.md`
   → `**VERDICT: ACCEPT**` (accepted-pending-route, a6_confirmed true); its own check 8
   records `reviews/pilot-r1/CU-084-transaction-level-minting-cardalog/REVIEW.md` →
   ACCEPT and `reviews/w1-r1/CU-086-parameter-validation-cardalog/REVIEW.md` → ACCEPT.
   CU-084 and CU-85 artifacts read in full this session and compared form-by-form
   (module/2 export list, `use_module(cardano_plutus_v3)`, `plutus(v3)`,
   `export_validator/1`, fact clause `script_context(_TxInfo, _Redeemer,
   spending_script(_TxOutRef, _Datum))`, no datum module, no traversal_bound) — CU-083
   matches the accepted same-repo/same-commit convention exactly, and its
   `spending+withdrawal` purpose token (header :8) is byte-identical to accepted
   CU-085's (CU-085 header :8, verified). CU-055 W4 review exists
   (`reviews/w4-r1/CU-055-cardano-options-cardalog/REVIEW.md` — the cited
   sibling-citation practice).
10. Campaign-record checks (read-only): `coverage.jsonl` carries all five CU-083 lanes
    (`w7-cu-0083-{cabol,pascard,adabasic,karda,cardalog}`), all `authored-pending-review`,
    all `gate_verdict OK`; the cardalog row's `lane` matches the artifact header :11 and
    its `diagnostic` carries the same 200-char truncated prefix as VERIFICATION.md.
11. Byte-level checks on the artifact (itemized under "Artifact under review").

## Six scored classes

### 1. Fidelity — PASS

- The source is a library with no acceptance relation of its own: every gate value
  (`withdraw_script_hash`, the two indices, the callbacks) is a caller parameter —
  confirmed by the full read. The artifact's posture (CLG-17 rung (a): the spending
  half as the boundary head, header :83-96) follows the accepted same-repo
  CU-084/CU-085/CU-086 library disposition for exactly this situation; the pinned
  example grounds the spending boundary choice (`validator spend` instantiates
  `validate_withdraw_with_amount` at example :27-33, a spend validator).
- I independently enumerated every body construct of all three source functions and
  each falls in one of the header's six numbered gaps (:53-78, mirrored in LIMITATIONS
  :75-80): (1) the redeemers `Pairs<ScriptPurpose, Redeemer>` lookup via
  `list.at(withdraw_redeemer_index)` (source :33, utils.ak:23 — no attested
  relation exposes the tx-level redeemers; `tx_redeemer_constr/1` is the current
  script's own tag); (2) the `Withdraw(Script(hash))` purpose equality (:57,
  utils.ak:24 — no attested purpose constructor, check 7/8 above); (3) the
  withdrawals `Pairs<Credential, Lovelace>` field (:48/:59/:71-76 — no attested
  relation; and no `tx_output/2` surrogate substituted, which would state a rule the
  source does not); (4) `Script(withdraw_script_hash)` credential
  construction/equality (:52/:61/:76 — no accessor; hash is a caller parameter, none
  fabricated, CLG-10/FAM-2); (5) positional `list.at` with expect-Some (:54-55/:59/:74
  — no Horn spelling); (6) the higher-order callbacks (:31-32/:50 — `call/1` excluded,
  CLG-15). Nothing silently simplified (A2).
- The dual purpose is the rubric's acceptable case, honestly recorded: the coupling is
  recorded as `spending+withdrawal` (header :8, :36-50), the expressible spending leg
  carried in the head, the withdrawal half recorded as a gap with the accurate reason
  (no attested purpose constructor) — purpose never swapped (A9). The
  `spending+withdrawal` token matches the corpus row category ("Stake validator /
  withdrawal") and the accepted CU-085 precedent; the LIMITATIONS lane-uncertainties
  section itself flags the bare-`spending` alternative for the reviewer (:87) — the
  recording is honest both ways.
- CLG-17 net-relation sentence present and semantically accurate (header :87-96;
  LIMITATIONS :82): the entry accepts every well-formed spending-purpose context —
  strictly WEAKER than all three source gates (each additionally requires at least the
  purpose-equality leg at the indexed redeemer; "strictly weaker" is correct: the
  artifact's language is a strict superset). Reject-all correctly not taken, with the
  accurate reason (the source module defines no acceptance relation of its own).
- CLG-19.3 parameter treatment accurate: hash, indices, and callbacks are recorded
  parameters with no expressible call site (they feed only gapped checks), so the
  datum-relocation default has nothing to land on and no constant is fabricated —
  identical to the accepted CU-085 treatment; the header's note that the pinned example
  rides the indices in the spend redeemer payload (:106-108, example :8-11/:30/:32) is
  verified.
- Subject selection (CBL-18/CLG-18 analogue, library row): disclosed in header and
  SOURCE.md/LIMITATIONS — the entry carries the library's documented primary use
  (spending, source :19), the other two helpers carried in the header narrative
  (LIMITATIONS :81, CU-084 minimal-variant practice). Unit-level posture divergence
  across the unit's languages (adabasic reject-all, cardalog bare-accept-spending,
  karda no-entry — disclosed in the karda LIMITATIONS :71) is a controller
  reconciliation item per the ask, not a per-cell defect.

### 2. Surface legality — PASS

- All nine code lines are sanctioned: `:- module(cu083_withdraw_zero_stake_validator,
  [validate_withdraw/1]).` (fixture :1 form; module name = the unit's lowercase snake
  identifier, CLG-02, as accepted CU-084/CU-085), `:- use_module(cardano_plutus_v3).`
  (fixture :2), `:- plutus(v3).` (fixture :5), `:- export_validator(validate_withdraw/1).`
  (fixture :6), fact clause with `script_context/3` (authority: context tag 0, arity 3)
  and `spending_script/2` (authority: Spending `Constr 1 [TxOutRef, Maybe Datum]`),
  named `_`-prefixed ignores (fixture :13-14, LD-D1), final period. A bodiless fact is
  "a clause" under the authority's ordinary-Prolog form list; facts are attested in the
  canonical sources (FC03 `port.clog:8-10`, FC05 `dispatch.clog:17-21`) and in all three
  accepted precedents.
- Deviations from the fixture skeleton are both disclosed and precedented: no datum
  module (library is datum-agnostic, header :110-114; `_Datum` sits at the Maybe
  position where a bare variable matches both `just(...)` and `nothing` while the
  enclosing schema still checks the position — LD-D1; identical in accepted
  CU-084 :61-65 / CU-085 / CU-086); no `traversal_bound` (no clause enumerates
  anything — the clause has no body calls — and LD-D2 makes unused bounds located
  errors; header :114-116).
- No invented syntax, no cross-language leakage (grep for foreign markers — PIC,
  PaymentKeyHash, DIM, PERFORM, validator headers — over the file: no hits), no
  pseudo-imports, no embedded UPLC, none of the CLG-08/CLG-15 exclusions (`->`, `;`,
  `!`, `once/1`, `findall/3`, `call/1`, negation, dossier draft forms); the
  programmatic code-section check confirms the file contains nothing else.
- The route rejection is the A6 evidence pattern, not a defect: the failing character
  is the `[` of the locked `module/2` export list at 128:48 — the same form the
  byte-locked fixture itself is rejected on (reproduced at 1:33, check 5). Judged by
  sanction, not route acceptance, per the ask.

### 3. Idiomaticity — PASS

- The artifact reads exactly like the accepted same-repo idiom (CU-084/CU-085/CU-086):
  percent-only header with the A1 provenance block first, a technical analysis block
  modeled on the CLG-01 FC05 pattern with per-line source citations, the fixture's
  directive order, an entry comment in the fixture :9 style ("The head exposes the
  complete outer V3 path the spending half constrains…", artifact :134-142), and a
  policy-descriptive entry name — `validate_withdraw/1` is the source function's own
  name (CLG-14), as CU-084 kept `validate_mint/1` and CU-085 kept
  `delegated_validation/1`.
- No non-idiomatic-but-legal construct found. No rewrite suggestions required.

### 4. Honesty — PASS

- Every testable claim audited and confirmed (Checks run 1-11): both sha256s, every
  source-line and sibling-file citation (all accurate; one immaterial one-line
  undercount — spend validator closing brace at :48 vs the cited :15-47), the utils.ak
  and example citations, the wire facts, the CU-084/CU-085/CU-086/CU-055 precedent
  citations, the lane id, the license (MIT — verified against `units.jsonl`, the W7
  wave doc, and the snapshot LICENSE itself), and the parse diagnostic (exit, class,
  and location reproduced; truncation characterized in OBS-1).
- No overstated fidelity: the header and LIMITATIONS repeatedly state the entry is
  strictly weaker than all three source gates and that the withdrawal half is not
  rendered; the lane-uncertainties paragraph even volunteers the arguable
  bare-`spending` reading (:87).
- No missing limitations: the six gaps cover every body construct of all three source
  functions; the library-plumbing imports non-translation and the docstring
  non-translation are recorded (header :119-123, LIMITATIONS :81-83); the arity
  change 4/6/3→1 is recorded as nominal (header :117-120).
- No fake verification data: VERIFICATION.md's exit code, mechanical state, and
  diagnostic are what the route produces today (reproduced this session).

### 5. License/provenance — PASS

- Header lines 1-12 carry: unit id, corpus row CC-0083, repo, pinned commit, source
  path, source sha256 (verified), license MIT, base commit, date 2026-09-30, lane
  `w7-cu-0083-cardalog` (unit-based, matching coverage.jsonl exactly), reviewer
  field, purpose. SOURCE.md's cardalog section (`Purpose (header): spending+withdrawal`,
  artifact path) matches the artifact.
- License disclosure judged per the ask (the user settled the W7 promotion rulings on
  2026-09-30): the header records MIT verbatim, and for this row that also matches the
  corpus record (`units.jsonl` license `MIT`; wave doc `MIT (fall-through)`) and the
  snapshot LICENSE (MIT, 2024 Anastasia Labs) — verified independently. The
  LIMITATIONS disclosure that the lane recorded the ask's value without independent
  license verification (:85, :87) is honest and accurate.
- Reviewer field: this is round 1, so `queued` is correct per the rubric; the
  parenthetical ("a senior review is pending; you never self-accept") is the recorded
  wave convention, byte-identical to accepted CU-085 (header :12).
- OBS-2 records the one claim I could not ledger-back ("5/5 provenance_ok" in
  SOURCE.md) — its substance is independently confirmed by this review.

### 6. Parse evidence — PASS

- VERIFICATION.md :42-47 records the cardalog gate: exact command
  (`_build/install/default/bin/cardalog check`, via `dune exec cardalog -- check`
  naming), exit 1, mechanical state `parse-rejected-route-prelock`, and the first
  diagnostic line. Reproduced this session (check 4): exit 1,
  `CLOG-LC2-E-PARSE: <path>:128:48-128:48: invalid character '['` — same route, same
  error class, same line (128 = the locked `module/2` directive). The recorded string
  is a strict 200-character prefix of the reproduced 231-character line; see OBS-1.
- A6 determination: (a) every form the artifact uses is authority-sanctioned (class 2
  above); (b) the parse failure is reproduced and logged here and in VERIFICATION.md.
  `a6_confirmed: true` → **accepted-pending-route**.

## Non-blocking observations (controller; no revise round spent)

- **OBS-1 — truncated diagnostic record.** VERIFICATION.md:47 (and `coverage.jsonl`'s
  `diagnostic` field) carry the cardalog first diagnostic truncated at exactly 200
  characters (`…clog:128:4`), a strict prefix of the true line
  (`…clog:128:48-128:48: invalid character '['`, 231 chars; prefix relation and both
  lengths verified this session). The truncation drops the column span and the message
  `invalid character '['` — the part that most directly evidences the A6 story (the
  rejected character is the `[` of the locked `module/2` export list, the same form
  class as the locked fixture's own baseline rejection at 1:33). Same truncation in
  both controller records suggests a recording-convention cap, not lane error; the
  full line is now logged in this dossier (check 4). No artifact change requested.
- **OBS-2 — "5/5 provenance_ok" token not ledger-backed.** SOURCE.md:15-16 states
  "Controller pre-resolved and hash-verified provenance; each lane re-verified
  independently (5/5 provenance_ok)". No `provenance_ok` field exists in
  `coverage.jsonl` (all 12 fields enumerated per row this session) or in the W7 wave
  docs — the token appears to summarize lane attestations ("Provenance verified by
  lane: yes" per language in SOURCE.md), which under bias control are credited as
  proof nowhere. The substance is independently confirmed by this review: all five
  lanes exist in coverage.jsonl with the same correct source pin, and the source and
  artifact hashes verify (checks 1-2, 10). Recording gap only; no artifact change.

## What I did NOT check

- The four sibling artifacts of the unit (.cabol/.pascard/.abas/.karda) were not
  reviewed beyond what the per-cell record required (their SOURCE.md/LIMITATIONS
  sections read as context; their gates not re-run) — they are separate review cells
  with their own dossiers.
- The controller's VERIFICATION.md claim that the recorded gate ran at the baseline
  pin via a snapshot copy was not re-run at `2c2700dd` itself (no checkout permitted);
  I reproduced the gate against the current `_build/install/default/bin/cardalog`,
  which exhibits exactly the recorded pre-lock behavior (locked fixture rejected at
  1:33, artifact rejected at 128:48, both `invalid character '['`).
- No claim is made about whether a future `cardano_plutus_v3` product will expose a
  withdrawals relation or a withdraw-purpose constructor; I verified only that none is
  attested at the campaign base commit (check 8) and that the artifact invented
  neither.
