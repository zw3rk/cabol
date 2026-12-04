# Grok adversarial review — four language frontends

- Scope: FULL CODEBASE @ 712c500711f076067d08a312044360edd7ab81f8
- Sources: four independent Grok reviewers (PasCard, AdaBasic, Karda, CardaLog) plus orchestrator verification of critical/high claims
- Claude: skipped
- Codex: skipped

## Summary

Public enrolled routes are grammar-first on several flagship paths, and table-dialect / v1-fallback holes called out in 2026-09-08 are largely closed. The remaining defects are live: family residual lowerers that ignore source names or enrolled bounds, a Karda paid-fold scanner that can bake a weaker decoy, AdaBasic checker/eval disagreement on DIM reassignment, vector/hex compare using UTF-8 spellings, and CLI honesty gaps (`karda check` silent KARD-E1008). Orchestrator independently confirmed the three criticals and the AdaBasic DIM split in source.

## Findings

### F1 — severity: critical — confidence: high
- File: src/pascard/family_fc_residual.ml:74
- Title: Bind family FC05/FC06 datum legs to source field names
- Problem: `canonical_v2.ml:871` matches `Bytes_datum _` / `Int_datum _` by shape. The fragment always reads claim indices 0/2/3 and cancel index 1. `surface_resolve.ml:1051` stores the spelling; the lowerer discards it. `SignedBy(Datum.custodian)` on Claim still checks Constr field 0 (beneficiary).
- Fix: Map `Datum.<field>` through the frozen ABI `{beneficiary=0, custodian=1, deadline=2, minimum=3}` (or the declared record order). Refuse unknown names. Keep constructor tags from constructor identity.
- Tests: − Claim `SignedBy(Datum.custodian)` must use index 1 or refuse. + `vault.pascard` still matches 0/1/2/3.

### F2 — severity: critical — confidence: high
- File: src/adabasic/basic_fc03_residual.ml:319
- Title: Cap compile-contract FC03/FC05/FC06 at enrolled bounds
- Problem: `?max_signatories:None` makes overflow dead. A 9-signer tx with 2-of-3 authorized keys accepts. Same unbounded `Fragment.signer_present` on FC05 Cancel/Claim and FC06 claim/refund. Family CONTEXT compile uses `Enrolled.bounds`.
- Fix: `Enrolled.bounded_authorized_signer_count_at_least ~bounds:Enrolled.bounds` and `Enrolled.signer_present*`.
- Tests: − compile-contract Authorize/Claim/Cancel/FC06 with 9 signatories must overflow-reject. + MAX 8 still accepts.

### F3 — severity: critical — confidence: high
- File: src/karda/family_policy_impl.ml:298
- Title: Bind the paid fold to the require conjunct
- Problem: `paid_to_leg` returns the first complete paid-fold in env. A decoy `paid_lovelace >= 1` before `paid_ok: … >= 40` bakes the 1-lovelace check. First non-paid `>=` returns `None` (`:344`), so `signer_ok` before `paid_ok` drops a valid program.
- Fix: Continue the scan on incomplete `>=`. Resolve `(addr, need)` from the selected require/dispatch conjunct. Refuse two complete unpaid-selected folds.
- Tests: − two folds, require the second — must not accept 1 lovelace to the decoy. + `signer_ok` declared before `paid_ok` still recognises `(ben, 40)`.

### F4 — severity: high — confidence: high
- File: src/adabasic/basic_check.ml:956
- Title: Reject a second DIM assignment in the checker
- Problem: Assign adds the name to `assigned` without testing membership. `Basic_eval` rejects `ABAS-EVAL-SECOND-ASSIGNMENT`. No source-level sequential − test.
- Fix: If already in `assigned`, error. Keep both-branches-assign (test_abas_id_04) green. Outer DIM assign inside FOR EACH is a second-assign.
- Tests: − `X = 1` then `X = 2` fails `Basic_check`. + single assign then REQUIRE.

### F5 — severity: high — confidence: high
- File: src/karda/surface.ml:1654
- Title: Decode 56-hex PKHs and 64-hex TxIds on vector compile
- Problem: `compile_vector_sc_legs_impl` passes raw strings into residual compare. 56-hex becomes 56-byte ASCII vs 28-byte ledger hashes.
- Fix: `Hex_literal.decode_payment_key_hash` / `decode_txid` before residual compile (same as family path).
- Tests: − `SIGNER "<56-hex>"` vs decoded 28-byte signatory must accept. − 55/57-hex refuse KARD-E2501. + teaching `"ben"` unchanged.

### F6 — severity: high — confidence: high
- File: src/karda/karda_main.ml:790
- Title: Print located KARD-E1008 from `karda check`
- Problem: Default `karda check FILE` on `TABLE t` exits 1 with empty stderr. Family-diagnostic primary is hardcoded 1:1.
- Fix: Always print `Migration.located ~path hit`; use `hit.line`/`hit.column`.
- Tests: − `karda check` on `TABLE t\n` — stderr contains `KARD-E1008` and `path:1:1:`.

### F7 — severity: high — confidence: high
- File: src/cardalog/fc01_live_cps.ml:128
- Title: Honour plan.max_outputs and enrolled signer bounds on --flagship
- Problem: Live CPS passes `?max_outputs:None`; FC05 claim uses unbounded `signer_present_in_context`. Enrolled `--source` rejects O9/S9.
- Fix: Pass enrolled/plan bounds; `Enrolled.signer_present_in_context` / `Enrolled.bounded_value_paid_to*`.
- Tests: − `--flagship fc05` / fc01 with 9 outputs or 9 signatories overflow-rejects. + O8/S8 accept.

### F8 — severity: high — confidence: high
- File: src/pascard/surface_resolve.ml:1046
- Title: Refuse undeclared PaymentKeyHash atoms
- Problem: Bare `SignedBy(bne)` without const compiles as UTF-8 `"bne"`. `test_scalar_pkh_const.ml` pins the fallback.
- Fix: Unknown ident in PKH position → located error, no artifact. Invert the teaching-fallback pin.
- Tests: − `SignedBy(bne)` without const errors. + named 56-hex const still accepts decoded 28 bytes.

### F9 — severity: high — confidence: high
- File: src/cardalog/family_ports.ml:96
- Title: Decode payment_key_hash facts on standalone FC05/FC06 ports
- Problem: `pkh_atoms` keeps Atom names; `Bytes.of_string` teaching `ben`. Quoted 56-hex does not match `pkh_atoms`.
- Fix: Use `key_bytes` / `authorized_signer_values` for unary `payment_key_hash::in` facts.
- Tests: − `beneficiary("<56-hex>").` compiles to 28-byte compare.

### F10 — severity: high — confidence: high
- File: src/adabasic/adabasic_canonical_cli.ml:1093
- Title: Stop compiling PLUTUS/CONTEXT through Residual_sc_surface
- Problem: Ordinary `adabasic compile` still residual-scans PLUTUS/CONTEXT with no Basic_check. Documented as later-round surface-retirement if too large for r1; listed here as residual honesty.
- Fix: Fail closed unless CONTRACT CONTEXT / Syntax_parser+Basic_check.
- Tests: − `PLUTUS V3\nREQUIRE HAS_SIGNER …` must not produce artifacts.

### F11 — severity: high — confidence: high
- File: src/adabasic/surface.ml:2483
- Title: Surface.parse_and_compile must refuse retired PROGRAM
- Problem: Installed library still compiles Legacy_program via the line scanner while CLI retires it.
- Fix: Same `ABAS-CLI-LEGACY-RETIRE` as CLI.
- Tests: − PROGRAM via Surface.parse_and_compile has artifacts=None.

### F12 — severity: high — confidence: high
- File: src/pascard/v2_teaching.ml:92
- Title: Bound or seal installed V2_teaching.compile_legs
- Problem: Public CMI, no bounds, hardcoded Spending, empty legs → accept-all.
- Fix: private_modules or require source+bounds+purpose.
- Tests: − installed compile_legs with 9 signatories rejects.

### F13 — severity: high — confidence: high
- File: src/pascard/pascard_main.ml:487
- Title: Stop evaluating every script against a teaching Spending fixture
- Problem: `pascard eval` always Spending/`["ben"]`.
- Fix: Drive from declared purpose / caller context; refuse unrepresentable scripts.
- Tests: − eval on FC04 must not be a Spending reject presented as script failure.

### F14 — severity: high — confidence: high
- File: src/cardalog/cardalog_tooling.ml:1801
- Title: Lower public FC01 from checked AST, not Residual_sc_narrowing
- Problem: `public_narrowing_compile` re-parses numbered lines after check.
- Fix: Drive from checked query or refuse narrowing as non-product.
- Tests: − Horn-valid extra constraint the scanner ignores must not emit UPLC.

### F15 — severity: high — confidence: high
- File: src/cardalog/surface.ml:1524
- Title: Stop compiling FC04 through unbounded mint/authority walks
- Problem: `compile_cardano_policy` omits max_policies/max_inputs.
- Fix: Enrolled minting constructors only on product FC04.
- Tests: − Surface.compile of FC04 with 65 inputs must reject.

### F16 — severity: medium — confidence: high
- File: src/karda/surface.ml:707
- Title: GROUP BY diagnostic must not recommend SCHEMA
- Problem: User-facing rewrite target is the retired dialect.
- Fix: Point at array / PAID-TO only.

### F17 — severity: medium — confidence: high
- File: src/karda/karda_main.ml:901
- Title: `karda cost` without pluc must not exit 0
- Fix: Exit 3 or 1.

### F18 — severity: medium — confidence: high
- File: src/adabasic/basic_check.ml:637
- Title: Decode ByteString CONST hex like PaymentKeyHash
- Problem: Untyped/ByteString CONST uses `Bytes.of_string` UTF-8.

### F19 — severity: medium — confidence: high
- File: src/adabasic/basic_fc06_residual.ml:156
- Title: One FC06 refund deadline law
- Problem: Port uses STARTS_AFTER; compile-contract uses AT_OR_AFTER.

### F20 — severity: medium — confidence: high
- File: src/pascard/product_compile.ml:819
- Title: Do not select Menhir owner from a lone `plutus vN` token

### F21 — severity: medium — confidence: high
- File: src/pascard/cli_support/cli_atomic_publish.ml:319
- Title: Publish TOCTOU between exists-check and rename; forced newline

### F22 — severity: medium — confidence: high
- File: src/cardalog/dune:9
- Title: Seal residual scanners from installed CMI

### F23 — severity: medium — confidence: high
- File: src/cardalog/residual_sc_surface.ml:478
- Title: Replace assert false / failwith on compile-adjacent paths

## Explicit non-issues
- PasCard v1/RD/recovery-vault fallback on compile_source: singular owner, error is final.
- Karda table-source retirement on compile/eval/cost/flagship/plan/audit-normalize; `row:`/`constraint:` and `ASSERT 0011ff IN SIGNERS` have tests.
- Karda Public_compile_publish rollback: `published` + `had_original` restore; tests cover injected rename failures.
- Array IR `&/` `|/ ` lookup fail closed KARD-E2213.
- Enrolled bounds profile 8/8/64/64 exists and is used on several family CONTEXT / public `--source` paths (the holes are the *other* tails).
- CardaLog public typed unrecognized port is CLOG-LC2-E-SHAPE, not a later residual template.
- OX-H11 Prolog nongoals remain refusals on default compile.
- Canonical AdaBasic non-Spending without minting body is ABAS-E2402; PosixTime not fitting int is ABAS-E2403.
