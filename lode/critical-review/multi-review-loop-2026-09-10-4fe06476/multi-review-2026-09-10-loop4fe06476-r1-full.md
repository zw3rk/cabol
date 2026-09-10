# Multi-review aggregate

- **Scope**: FULL CODEBASE @ 712c500711f076067d08a312044360edd7ab81f8 (PasCard, AdaBasic, Karda, CardaLog)
- **Sources**: grok ✓ (4 language subagents + orchestrator verification) | claude-opus skip | codex-sol skip
- **Models**: grok-4.6 only (`--skip-claude --skip-codex`)
- **Diff**: product tree review; 651 tracked FE files; vs master 206 files +21380/-4549
- **Artifacts**: `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/grok-501/multi-review-loop-4fe06476/round-01/`
- **Round**: 1 / 10
- **HEAD before**: 712c500711f076067d08a312044360edd7ab81f8
- **HEAD after**: 45a19ea0f
- **Severity counts (actionable this round)**: C=3 H=6 M=0 L=0
- **Implement**: done (isolated worktrees; T8 narrowed after teaching-atom lane red)
- **Queued later**: additional highs/mediums (surface-retirement, eval fixture, CMI sealing) — see below

## Status — round 1 FIXED

| T# | Status | Notes |
|----|--------|-------|
| T1 | FIXED | Name-sensitive FC05/FC06 datum indices. Tests: `test_family_datum_field_names.exe` 4/4. |
| T2 | FIXED | Enrolled S=8 on compile-contract FC03/FC05/FC06. |
| T3 | FIXED | Paid fold from require conjunct; scan continues. `test_family_policy.exe` 19/19. |
| T4 | FIXED | Checker `ABAS-E2248`. A3c fixture now a single DIM assign per path. |
| T5 | FIXED | Vector hex decode. |
| T6 | FIXED | `karda check` prints located KARD-E1008. |
| T7 | FIXED | Flagship uses `Enrolled.bounds`. C8 site counts refreshed. |
| T8 | FIXED (narrowed) | Teaching labels remain UTF-8 atoms. Hex-alphabet idents length 54–58 refuse. Unquoted 56-hex in OX-E11 tests now quoted. |
| T9 | FIXED | Standalone FC05/FC06 hex PKH facts decode. |

Focused post-merge commands (all OK): `test_ox_e11_nongoal_negatives`, `test_threshold_v2`, `test_family_datum_field_names`, `test_tooling_cli`, `test_flagship_enrolled_bounds`, `test_adabasic -only-test adabasic:3`, `test_second_dim_assignment`, `test_family_policy`.

Pre-existing reds (reproduced on 712c50071 or documented as unrelated): Karda `audit-plan` FC05 JSON map size 8795 vs 8789; AdaBasic `test_typed_immutable_const` REQUIRE line pin; Karda installed-client CMI mismatch without fresh `@install`.

Loop halt: round 1 of 10. Not starting round 2 in this session — remaining full-lane reds are pre-existing or install-tree, and queued surface-retirement todos need their own −/+ matrix.

## Executive summary

Four independent Grok reviews found live correctness holes after the 2026-09-08 integration. Orchestrator confirmed: PasCard family FC05/FC06 discards `Datum.field` spellings and always reads fixed Constr indices; AdaBasic compile-contract FC03 walks signatories with `max_signatories:None`; Karda `paid_to_leg` bakes the first env paid-fold and aborts on an earlier `>=`. Round 1 implements those three criticals plus six local highs (DIM reassignment, vector hex decode, silent `karda check`, flagship unbounded walks, undeclared PasCard PKH atoms, CardaLog teaching-atom PKHs). Larger public-route retirement (PROGRAM/PLUTUS scanners, V2_teaching CMI, pascard eval fixture) is queued for later rounds so each fix ships with −/+ tests rather than a mixed API break.

## Todo list (fix in order)

### T1 — critical Bind PasCard family FC05/FC06 Datum fields to Constr indices
- **Sources**: grok (PasCard F1, orchestrator confirmed)
- **Where**: src/pascard/canonical_v2.ml:871, src/pascard/family_fc_residual.ml:74, src/pascard/surface_resolve.ml:1051
- **Defect**: Shape match on `Bytes_datum _` / `Int_datum _`; fragment hardcodes claim 0/2/3 and cancel 1. `SignedBy(Datum.custodian)` on Claim still checks beneficiary (index 0).
- **How to fix**:
  1. Keep `Bytes_datum field` / `Int_datum field` names.
  2. Map frozen ABI: beneficiary=0, custodian=1, deadline=2, minimum=3 (FC05); refuse unknown names with a located family error.
  3. Pass resolved indices into `family_fc_residual` instead of constants.
  4. Do not key arms only by body shape when constructor identity is available.
- **Tests**: − Claim arm `SignedBy(Datum.custodian)` must not bake index 0 (refuse or index 1). + `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard` still compiles. Prefer `test/pascard/test_family_fc05_dispatch.ml` or `test_family_public_blockers.ml`.
- **Done when**: mismatch uses field name; vault/FC06 ports still green.

### T2 — critical Cap AdaBasic compile-contract FC03/FC05/FC06 at enrolled 8/8/64/64
- **Sources**: grok (AdaBasic F1, orchestrator confirmed)
- **Where**: src/adabasic/basic_fc03_residual.ml:319; src/adabasic/basic_fc05_residual.ml:394,425; src/adabasic/basic_fc06_residual.ml:245,278
- **Defect**: `?max_signatories:None` and unbounded `Fragment.signer_present` accept a 9th signer after an early match. Family CONTEXT already uses `Enrolled.bounds`.
- **How to fix**:
  1. `module Enrolled = Cabol_backend.Enrolled_sc_fragment` in those units.
  2. Replace FC03 call with `Enrolled.bounded_authorized_signer_count_at_least ~bounds:Enrolled.bounds` (see `basic_core_residual.ml:229`).
  3. Replace FC05/FC06 `Fragment.signer_present*` with `Enrolled.signer_present*` / `signer_present_in_context`.
  4. Delete `?max_signatories:None`.
- **Tests**: − compile-contract Authorize/Claim/Cancel/FC06 with 9 signatories (authorized keys present) must overflow-reject. + 8 still accepts. Mirror `test_purpose_overflow_p0.ml` / `test_a4g_fc03_live` on the compile-contract path.
- **Done when**: overflow site is live on compile-contract UPLC; family CONTEXT tests still pass.

### T3 — critical Bind Karda paid fold to the require conjunct
- **Sources**: grok (Karda F1, orchestrator confirmed)
- **Where**: src/karda/family_policy_impl.ml:298-347, :452-456, :529
- **Defect**: First complete paid-fold in env wins. Inner `| _ -> None` on the first non-paid `>=` drops `signer_ok` before `paid_ok`.
- **How to fix**:
  1. On incomplete `Greater_equal`, continue `find_paid rest` (never abort the scan).
  2. Resolve `(addr, need)` from the require/dispatch conjunct that is the paid threshold, not from a whole-env scan.
  3. If two complete paid folds are selected, refuse (`other := true`) rather than picking the first.
- **Tests**: Add to `test/karda/test_family_policy.ml`:
  - − decoy `>= 1` then required `>= 40` — legs.paid must be `("ben", 40)` (not 1); compiled artifact must not accept 1 lovelace to the decoy.
  - + `signer_ok` before `paid_ok` still recognises `(ben, 40)` (today: None).
- **Done when**: both tests green; existing `fc05_claim_port` still recognises `(ben, 40)`.

### T4 — high Reject second DIM assignment in AdaBasic checker
- **Sources**: grok (AdaBasic F4, orchestrator confirmed)
- **Where**: src/adabasic/basic_check.ml:956-987; src/adabasic/basic_eval.ml:668
- **Defect**: Checker never tests `String_set.mem … assigned`. Eval raises `ABAS-EVAL-SECOND-ASSIGNMENT`. No source-level sequential − test.
- **How to fix**:
  1. Before adding to `assigned`, if already present, error (new `ABAS-E22xx` or reuse the eval law with a check-phase code).
  2. Keep `test_abas_id_04_branch_merge_flow` (both IF branches assign) green — that is one assign per path.
  3. Outer DIM assignment inside `FOR EACH` is a second-assign (loop repeats).
- **Tests**: − `DIM X AS INTEGER` / `X = 1` / `X = 2` / `ACCEPT` fails `Basic_check` and `adabasic check`. + single assign then `REQUIRE X = 1`. Keep branch-merge +.
- **Done when**: checker and eval agree; existing branch-merge test still passes.

### T5 — high Decode 56-hex PKH / 64-hex TxId on Karda vector compile
- **Sources**: grok (Karda F2)
- **Where**: src/karda/surface.ml:1651-1655 (and minting/redeemer vector impls ~1048, ~1093)
- **Defect**: Vector path passes raw strings; 56-hex compares as 56 UTF-8 bytes against 28-byte ledger hashes.
- **How to fix**: Run `Hex_literal.decode_payment_key_hash` / `decode_txid` on SIGNER, SIGNER-COUNT authorized members, and AUTHORITY TxId before residual compile. Teaching short labels unchanged.
- **Tests**: − `SIGNER "<56-hex>"` vs 28-byte signatory of that hash accepts. − 55/57-hex → KARD-E2501. + `"ben"` unchanged.
- **Done when**: vector and family hex decode agree on 56-hex.

### T6 — high Print located KARD-E1008 from `karda check`
- **Sources**: grok (Karda F3, orchestrator confirmed)
- **Where**: src/karda/karda_main.ml:790-800
- **Defect**: Default check prints nothing on TABLE; family-diagnostic span is 1:1.
- **How to fix**: Always print `Migration.located ~path hit`. Use `hit.line` / `hit.column` for the machine primary.
- **Tests**: − `karda check` on `TABLE t\n` — non-zero, stderr contains `KARD-E1008` and `path:1:1:`. Add `check` to `test_karda_migration.ml` CLI matrix.
- **Done when**: check matches compile diagnostic presence.

### T7 — high Honour CardaLog --flagship output/signer bounds
- **Sources**: grok (CardaLog F3, orchestrator confirmed)
- **Where**: src/cardalog/fc01_live_cps.ml:128-131; src/cardalog/fc05_claim_cps.ml:105-124
- **Defect**: `?max_outputs:None`; unbounded `signer_present_in_context`. Enrolled `--source` rejects O9/S9.
- **How to fix**: Use `Enrolled.bounds` (and plan.max_outputs when it fits and is ≤ enrolled 8). Replace unbounded constructors with Enrolled variants.
- **Tests**: − `--flagship fc01` / `fc05` with 9 outputs or 9 signatories overflow-rejects. + O8/S8 accept. Follow `test_rb01_installed.ml` style.
- **Done when**: flagship UPLC contains overflow reject; enrolled public tests still pass.

### T8 — high Refuse undeclared PasCard PaymentKeyHash atoms
- **Sources**: grok (PasCard F4)
- **Where**: src/pascard/surface_resolve.ml:1046; test/pascard/test_scalar_pkh_const.ml (teaching-fallback pin)
- **Defect**: Bare `SignedBy(bne)` without const compiles as UTF-8 `"bne"`.
- **How to fix**: Unknown ident in PKH position → located error (`PASC-P5-E005` or existing undeclared-name code), no artifact. Invert `test_residual_undeclared_bare_name_still_teaching`.
- **Tests**: − `SignedBy(bne)` without const errors. + `const bne: PaymentKeyHash = "<56-hex>"` accepts decoded 28 bytes.
- **Done when**: fallback pin is gone; quoted/const paths still work.

### T9 — high Decode CardaLog standalone FC05/FC06 payment_key_hash facts
- **Sources**: grok (CardaLog F4)
- **Where**: src/cardalog/family_ports.ml:96 and claim/cancel/refund exact matchers using `Bytes.of_string` on atoms
- **Defect**: `pkh_atoms` keeps Atom names; quoted 56-hex does not match; `ben` is 3 UTF-8 bytes.
- **How to fix**: Use existing `key_bytes` / `authorized_signer_values` for unary `payment_key_hash::in` facts. Keep teaching atoms only if a test still requires them; prefer 56-hex decode on family ports.
- **Tests**: − `beneficiary("<56-hex>").` plus FC05 claim rule compiles to 28-byte compare. Do not break FC03 hex facts.
- **Done when**: hex facts compile; FC03 tests green.

## Queued for later rounds (not T# this round)

These are real Grok findings. They are public-route / CMI retirement, not a single residual bug. Each needs its own −/+ matrix.

- AdaBasic `Residual_sc_surface` on ordinary `compile` of PLUTUS/CONTEXT
- AdaBasic `Surface.parse_and_compile` still compiles retired PROGRAM
- PasCard public `V2_teaching.compile_legs` unbounded / hardcoded Spending
- `pascard eval` always teaching Spending fixture
- CardaLog `public_narrowing_compile` line scanner vs checked AST
- CardaLog `Surface.compile` unbounded FC04 mint/authority
- Mediums: GROUP BY SCHEMA wording; `karda cost` exit 0; ByteString CONST UTF-8; FC06 AFTER vs AT_OR_AFTER; PasCard `plutus vN` owner steal; publish TOCTOU/newline; CardaLog CMI seal; assert false

## Source-only notes (not merged)
### Grok
- Historical table-dialect / v1-fallback / publish-rollback items re-checked and mostly fixed.
- Giant files (`product_compile.ml` 3842, `residual_sc_surface.ml` 3679, `array_core.ml` 3159) remain maintainability debt; not this round’s correctness todos.

### Claude Opus
- skipped (`--skip-claude`)

### Codex GPT sol
- skipped (`--skip-codex`)

## Explicit non-issues
- PasCard compile_source no longer falls back to v1/RD/recovery-vault.
- Karda table retirement on compile/eval/cost/flagship/plan/audit-normalize; hex-digit ASSERT and `row:` bindings have tests.
- Karda `Public_compile_publish` new-file rollback is implemented and tested.
- Array IR Boolean/lookup refusal is fail-closed.
- CardaLog unrecognized typed port is `CLOG-LC2-E-SHAPE`.
- OX-H11 Prolog nongoals remain refusals.

## Sidequest — regression vs residual (round 1)

1. **Are we regressing?** No prior loop round. All findings are pre-existing residual on `integration/four-language-completion-20260908`, not fix-induced.
2. **Why critical/high remain?** Deep residual honesty / sister-surface parity: enrolled CONTEXT/`--source` paths got `Enrolled.bounds` and hex decode; compile-contract, vector, flagship, and family shape-matchers did not. Incomplete call-graph: tests pin family CONTEXT overflow and family hex, not the sibling tails.
3. **Test honesty audit:** N/A (no previous implement round in this loop). Several tests *pin* the bug (PasCard undeclared PKH teaching fallback; Karda paid-first fixtures only; AdaBasic eval-only second-assign). Those are test-gap class, not missing tests entirely.
4. **Trend line:**

| k | C | H | M | L | HEAD |
|---|---|---|---|---|------|
| 1 | 3 | 6 | 0* | 0 | 712c50071 |

\*Mediums recorded but queued, not counted in this round’s implement list.


## Integration

- Merged octopus at `6bc2d3326` from isolated lane commits `2028eb7ce` (PasCard), `2c60946ef` (AdaBasic), `08adc213f` (Karda), `70fc54f3a` (CardaLog).
