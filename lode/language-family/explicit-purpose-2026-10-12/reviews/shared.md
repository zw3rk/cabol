# Shared substrate review for the explicit-purpose lanes

Read-only review at branch `integration/corpus-idiomatic-translation-20260917`, HEAD `9a1a4a52c`. Nothing was built or run.
Counts marked "heuristic" come from a line-cluster grep, not a type checker. Paths are relative to the repository root.

## 1. Purpose in the kernel and backend

Four shared purpose types exist, each with exactly six constructors:

| Type | Where | Notes |
|---|---|---|
| `Cabol_kernel.Script_context.purpose` | `src/kernel/script_context.mli:60-66` | Total functions: `script_info_tag` (`.ml:29-35`), `purpose_to_string` (`.ml:46-52`), `purpose_equal` (`.ml:68-81`) |
| `Cabol_backend.Purpose_gate.purpose` | `src/backend/purpose_gate.mli:24-30` | `guard_shape` gives tag and arity (`.ml:22-28`); `of_kernel_purpose` is total (`.ml:37-44`) |
| `Cabol_backend.Residual_sc_fragment.guard_purpose` | `src/backend/residual_sc_fragment.mli:64-70` | Mapped to the gate in `purpose_of_guard` (`.ml:6762-6768`) |
| `Cabol_common.Ast.script_purpose` (CABOL only) | `src/common/ast.mli:437-443` | Fields `script_purpose` and `script_purpose_declared : bool` (`:457-458`) |

Gate API: `gate_term ~sp ~context_var ~reject ~purpose ~body` (`src/backend/purpose_gate.mli:38-44`) and `gate_program ~reject ~purpose program` (`:48-52`). `~purpose` is required in both. A program with no parameters is returned unchanged (`.ml:117-119`).

Is the purpose mandatory?

- **Not in the compile entry point.** `Backend_input.t.purpose` is `purpose option` and "pass-through metadata only" (`src/backend/backend_input.mli:45-47`). `src/backend/compile.ml` and `backend_artifacts.ml(i)` contain the word `purpose` zero times. `Compile.compile_from_cps` never gates and never checks.
- The gate is enforced in three places only: a frontend's own call to `Purpose_gate`; `Residual_sc_pred.compile_program` (private, always Spending, `src/backend/residual_sc_pred.ml:51-59`); and `Residual_sc_fragment.term`, which raises `Invalid_argument "A4G-E-UNGATED-CONTEXT"` for a fragment that decoded a context and recorded no guard (`.ml:6781-6790`).
- **Mandatory in the fragment API:** `~purpose` is required on `with_decoded_context` (`.mli:668-669`), `dispatch_redeemer_constr` (`:649-650`), `with_redeemer_value/field/tag` (`:531-563`) and `declare_purpose` (`:365-366`).
- `Residual_c01.compile_c01 ?purpose` defaults to Spending (`src/backend/residual_c01.mli:28-33`).

How each frontend hands over a purpose today:

- **CABOL** does not use the shared gate. The parser defaults to Spending (`src/parser/parser.mly:434-437`). The CPS preamble checks the tag itself: `generate_v3_preamble ctx purpose` (`src/cps/transform.ml:5421`; purpose read at `:6288`, `:6320`). The program always has `params = ["ctx"]` (`:6415`). The backend gets `purpose = None` (`src/cabol.ml:329`, `src/batch_compile.ml:50`, `src/lsp/compile_helper.ml:854`). A second Spending default: `src/cps/transform_context.ml:176`.
- **PasCard** carries `purpose : Script_context.purpose option` (`src/pascard/ast.mli:355`). Default `None, None -> Spending` at `src/pascard/canonical_v2.ml:1746-1751` (route choice `:1721-1731`). Gate calls: `gate_program` at `output_datum.ml:804`, `validity_upper.ml:579`, `gov_boundary.ml:813`, `reward_cred.ml:804`, `value_predicates.ml:1881`; fragment guards via `script_record.ml:126-133`, `v2_teaching_core.ml:320-326`.
- **AdaBasic** has its own types (`src/adabasic/basic_core.mli:83`, `syntax_ast.mli:163`), mapped to fragment guards at `basic_core_residual.ml:48-53`, `basic_context_residual.ml:35-40`, `residual_sc_narrowing.ml:1034-1040`, `residual_sc_record.ml:74-81`. Direct `gate_term` calls: `basic_core_residual.ml:680-683`, `basic_value_residual.ml:1490`, `basic_datum_residual.ml:775`, `basic_validity_end_residual.ml:736`, `basic_rewarding_residual.ml:885`, `basic_minting_residual.ml:785`.
- **Karda** never calls `Purpose_gate` (no grep hit under `src/karda`). It gates only through the fragment API: `surface.ml:1493-1499`, `narrowing_impl.ml:2133-2150`, `script_argument_impl.ml:1081-1082`. The locked route maps its `kind` (`locked_surface.ml:482`) to the kernel purpose at `:3302-3307`.
- **CardaLog** also gates only through the fragment API: `family_ports.ml:481-493` (used at `:944`), `residual_sc_surface.ml:2098-2099`, `residual_sc_narrowing.ml:1523-1528`.

Fragment API calls outside `src/backend` (grep): `with_decoded_context` adabasic 9, cardalog 21, karda 5, pascard 7; `declare_purpose` adabasic 3, cardalog 1, karda 4, pascard 11.

## 2. What exists for "no gate"

**(a) Ignore the argument, no decode, no gate: exists at the backend, on no public source route.**

- `Cps_builder.c00_accept` is `params ["ctx"]` with body `halt unit` (`src/backend/cps_builder.ml:76-78`). The smoke modules compile it (`src/pascard/product_compile.ml:96`, `src/adabasic/smoke.ml:13`, `src/karda/smoke.ml:19`).
- `Residual_sc_fragment.unit_success` records no guard and no decoded context (`.ml:770-781`), so `term` returns the bare body (`.ml:6791`).
- Every public always-accept route calls `Residual_sc_pred.compile_accept_all` instead, which decodes the context and gates on Spending (`residual_sc_pred.ml:1142-1182`; interface `.mli:7-14`). Callers: `src/pascard/v2_teaching_core.ml:983`, `product_compile.ml:201`, `src/adabasic/residual_sc_legs.ml:1241`, `surface.ml:2415`.
- CABOL cannot do it: the preamble is unconditional (`src/cps/transform.ml:6358-6361`).

**(b) Decode the context, no purpose gate: no supported path exists.**

- With hand-built CPS a frontend can omit the `gate_program` call and `Compile` will not object. That is how the 2026-08-17 defect arose (`src/backend/purpose_gate.mli:5-7`). No shipped route does it on purpose.
- The fragment API refuses it: `with_decoded_context` always records a guard (`.ml:1513-1519`) and `term` fails closed otherwise (`.ml:6781-6790`). `test/backend/test_sc_gap_combinators.ml:232` pins that failure.
- 18 leg entry points hard-code a guard (14 `Guard_spending`, 4 `Guard_minting`: `.ml:1054`, `1102`, `1748`, `1984`, `2174`, `2230`, `2293`, `2491`, `2648`, `3191`, `3240`, `3722`, `4372`, `4790`, `5461`, `5581`, `6688`, `6751`). A body that only checks a signer through `signer_present` is Spending-gated without asking.
- I found no artifact or test that accepts under all six purposes. The FC00 ports are Spending-gated and frozen that way (section 6). CardaLog's "purpose-agnostic head" is check-route only (`src/cardalog/locked_surface.ml:991`, `test/cardalog/test_locked_route.ml:222`).

**Where a new variant or option would land** (destructuring sites that need a new arm; constructions do not break):

| Change | backend | kernel | adabasic | cardalog | karda | pascard | tests |
|---|---|---|---|---|---|---|---|
| Constructor on `guard_purpose` | 1 match (`.ml:6762`) + 1 comparison (`.ml:2655`) | 0 | 0 | 0 | 1 (`narrowing_impl.ml:2143-2150`) | 0 | 0 |
| Constructor on `Purpose_gate.purpose` | 2 (`purpose_gate.ml:22`, `:37`) | 0 | 0 | 0 | 0 | 0 | 0 |
| Constructor on kernel `purpose` | 1 | 5 or more | 2 | 1 | 2 | 4 | about 14 (heuristic) |
| New type for `Backend_input.t.purpose` | 5 literals | 0 | 24 | 26 | 39 | 14 | 47; also `src/*.ml` 2, `src/lsp` 1 |

The dev profile uses dune's default flags (`dune:1-5`), so a non-exhaustive match is a build error.

## 3. Who depends on what

- **Kernel `purpose`**, exhaustive matches with no wildcard outside `src/kernel`: `src/backend/purpose_gate.ml:37-44`; `src/adabasic/residual_sc_narrowing.ml:1034-1040`, `residual_sc_record.ml:74-81`; `src/cardalog/family_ports.ml:481-493`; `src/karda/surface.ml:1493-1499`, `syntax.ml:118-124`; `src/pascard/canonical_v2.ml:1721-1728`, `parser.mly:1452-1462`, `script_record.ml:126-133`, `v2_teaching_core.ml:320-326`. Tests (heuristic): adabasic 2, backend 1, cardalog 2, karda 3, pascard 6. **A seventh constructor breaks all four lanes.**
- **`guard_purpose`**: constructed in adabasic (30 mentions), cardalog (34), karda (26), pascard (28), test/backend (46), test/pascard (2). Destructured outside the backend in one place: `src/karda/narrowing_impl.ml:2143-2150`.
- **`Purpose_gate.purpose`**: 6 mentions outside the backend, all in `src/adabasic`, all constructions.
- **`Backend_input.t`**: 111 record literals in `src/`, 47 in `test/` (count of `field_strategy =`).
- **CABOL `Ast.script_purpose`**: `src/common` (`ast_pp.ml:704-710`, `:1609-1617`; `cip57.ml:227-241`, field reads `:255-272`); `src/cps` (5 exhaustive matches: `transform.ml:3152-3163`, `:5444-5543`; `transform_expr.ml:240-256`; `transform_v3_helpers.ml:5714-5718`, `:5756-5764`); `src/parser/parser.mly:434-441`; top-level `src/blaster_*_internal.ml` (4 exhaustive plus about 13 partial clusters, heuristic); `test/test_v3_preamble.ml:47-52`, `:98-103`, `:493-495`. **No use in `src/adabasic`, `pascard`, `karda`, `cardalog`, `kernel` or `backend`.** The `blaster_*` files are outside the CABOL lane's write list.
- **`Cabol_family_evidence.Purpose`** accepts the six lowercase names only (`src/family_evidence/cabol_family_evidence.ml:72-74`) and fixes each cell's purpose by id: `fc04` minting, all others spending (`:826-836`).

## 4. Test seams for a lane

- Evaluator: `Cabol_backend.Eval_reference.evaluate_validator_with_data` (`src/backend/eval_reference.mli:37`), `evaluate_validator` with a dummy unit (`:34`), `is_unit_success` / `is_failure` (`:40-41`). It is uncosted and does not claim full conformance (`:3-6`).
- Context builders: `Cabol_kernel.Sc_fixture.to_script_context_data` (`src/kernel/sc_fixture.mli:53-63`) for `Spending | Minting` only (`:29-35`); also `data_script_info_spending_no_datum` (`:77`) and `data_mint_value` (`:71`).
- **No shared builder** exists for a Rewarding, Certifying, Voting or Proposing `ScriptInfo`, and none for a malformed one. `Enrolled_sc_fragment.purpose_shapes` lists (purpose, tag, arity) (`src/backend/enrolled_sc_fragment.mli:20`).
- **No shared matrix helper exists; every lane writes its own.** One copy: `known_purposes`, `script_info_shape`, `script_info_of_purpose`, `context_of_purpose`, `accept`, `reject` in `test/pascard/test_gen10_context_purpose.ml:99-171`. The same names recur in `test/pascard/test_gen7_purposes.ml`, `test_ox_e01_e03_e09_route_consolidation.ml`, `test/karda/test_gen10_context_purpose.ml`, `test/cardalog/test_gen10_context_purpose.ml`, `test_governance_boundary.ml`. At least 17 test files define their own `with_script_info`.
- The closest thing to a matrix is `purpose_test` in `test/backend/test_enrolled_route_bounds.ml:270-284` (own purpose accepts, the other five reject, short and long field lists reject), with canonical fields at `:254-260`. It is local to that file.
- Shared frozen vectors: `test/family/frozen_semantic_cases.json` (54 `abi_cases`, 77 `semantic_cases`), read by tests in all four language test directories through per-lane loaders (`test/karda/dune:33-36`, `test/pascard/dune:4-9`).

## 5. Datum schemas

- `src/family_datums` is a dependency-free library (`src/family_datums/dune`) with 135 datum schemas mined from the corpus (`family_datums.mli:1-24`). The table is a checked-in file marked generated (`family_datums_data.ml:1-7`). I found no generator in `scripts/` or the `Makefile`.
- It holds real shapes, not only labels: constructor name, `ctag`, ordered fields with a `plutus_type` (`family_datums.mli:30-64`). Measured: 8 schemas have no constructors, 82 are fully typed, 45 have at least one `T_unrecorded` field (107 such fields), 18 have several constructors.
- Users: CABOL `CALL "datum-schema-*"` (`src/cps/datum_schema.ml:4-14`), AdaBasic (`src/adabasic/basic_datum_module.ml:78-117`), Karda (`src/karda/locked_surface.ml:156`, `:1238`, `:1682`). PasCard and CardaLog do not use it.
- `VestingDatumV1` is `Constr 0 [beneficiary: PubKeyHash; deadline: PosixTime]`, with six cited divergent corpus shapes (`family_datums_data.ml:1102-1107`).
- Verdict: usable as a shared source for the 82 fully typed modules. For the others a library must state the missing types itself.
- For the Plutus V3 schema the shared source is `Cabol_common.Ledger_v3` (`src/common/ledger_v3.mli:73-93`): 7 records and the `ScriptInfo`, `Extended`, `Closure` sums, with tags, indices and field types. Credential, certificate, voter and proposal fields are opaque `Element Data` (`ledger_v3.ml:152-171`).

## 6. Locked fixtures and pins

`scripts/test/family/check_locked_fc01_sources.py` extracts five `<code>` blocks from the Phase 8 HTML (`:14-17`, `:36-58`) and compares the five files and the manifest byte for byte (`:119-142`). Targets: `Makefile:232-237`.

| File | Holds | Read by a check? |
|---|---|---|
| `test/family/locked_fc01/manifest.json` | 5 fixture digests and sizes, `authority_sha256` | yes, `check_locked_fc01_sources.py` |
| `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json` | `authority_sha256` of the HTML | yes, `check_phase8_action_ledger.py:192`, `:267`; `Makefile:256-261` |
| `test/karda/test_karda_locked_route.ml:79`, `:302` | Karda fixture sha256 | yes, a dune test |
| `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` | `locked_fixture_digests`, `phase8_authority_digest` | no script reads it (grep) |
| `lode/language-family/residual-closure-2026-10-05/fixture-pins-stage0.txt` | 5 `sha256sum` lines | no script reads it (grep) |
| `lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json` | 4 fixture digests | its check reads git blobs at a pinned census commit (`check_locked_surface_migration_ledger.py:1828-1833`, `:1884-1892`); the working tree does not affect it |

- The lock file is at `corpus-idiomatic/...`, not under `examples/corpus-idiomatic/`.
- Related byte pin: `src/common/plutus_v3.ml` is pinned by `layout_sha256` in `lode/language-family/locked-surface-migration-2026-09-14/plutus-v3-abi-pin.json:111` (`scripts/test/family/check_plutus_v3_abi_pin.py:18`, `:137`, `:228`). Any edit to that file, comments included, fails `make test-plutus-v3-abi-pin`.
- `make test` runs five pin checks before `dune test` (`Makefile:204-211`).

What fails when a lane touches these:

- A locked fixture edited, or the HTML edited without regenerating: `test-locked-fc01-sources`; for the HTML also `test-phase8-action-ledger`.
- A file added next to the locked fixtures: nothing. No check lists that directory; lane tests name single files (`test/cardalog/dune:625`, `:637`; `test/pascard/dune:765`).
- A corpus source changed: `scripts/test/family/route_sweep.py` compares route results, not digests, and exits non-zero only on REGRESS rows (`:8-15`). `coverage.jsonl` holds `artifact_sha256` per row; no script checks it. Karda dune tests depend on named corpus files (`test/karda/dune:438-443`).
- A `.pascard`, `.abas`, `.karda` or `.clog` file added or changed anywhere under `examples/`: the family census compares the tracked set and every digest (`scripts/test/family/check_family_contract_coverage.py:1159-1162`, `:1249-1257`). `examples/adabasic/always_accept.abas` is row `source-000` (`test/family/family_contract_coverage.json:1066-1070`).
- UNVERIFIED (derived, not run): that census has 154 rows, while git tracks 762 such files plus 8 `CABOL.md`. `test-family-contract-coverage-audit` therefore probably fails with `SOURCE-ROWS` already. `compile-examples` compiles every `examples/**/*.cabol`, corpus included (`Makefile:451-467`).
- AdaBasic interface digests: every `src/adabasic/*.mli` is md5-pinned in `test/adabasic/test_adabasic_installed_api.ml:97-132`. Three of those pins are already recorded as stale (`lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`, INHERITED-1..3).

## 7. Recommendation

Shared changes to make once, before the lanes start:

1. **CABOL purpose in `src/common/ast.ml(i)`** (goal step 0). Prefer a wrapper over a seventh constructor, for example `No_context | Any_purpose | Named of script_purpose`. The 6-constructor matches then stay valid and only field readers change. Files: `ast.ml(i)`, `ast_pp.ml`, `cip57.ml`, `parser.mly:434-441`, `transform_context.ml:67/176`, `transform.ml:6288/6320`, `blaster_*_internal.ml`, `test_v3_preamble.ml`. About 60 to 120 lines. It needs a ruling on the CIP-57 purpose string for "any" and "none" (`cip57.ml:227-233`, `:272`).
2. **An explicit any-role finalisation in `Residual_sc_fragment`.** Add functions, not a public constructor: for example `declare_any_role` and a `with_decoded_context` variant without `~purpose`, with the guard optional internally. The existing rule "the outermost explicit guard wins" (`.mli:361-364`, `.ml:1495-1511`) then drops the legs' built-in Spending guards. About 50 to 80 lines of code, 25 of interface, 100 of tests in `test/backend`. Keep `A4G-E-UNGATED-CONTEXT` as the default. State in the interface that the frontend must refuse purpose-specific reads under any-role: only one reader checks the context purpose itself (`.ml:2655`).
3. **A ruling on the family ports and their frozen evidence.** The FC00, FC02 and FC03 ports read no datum (`examples/family/contracts/FC00-always-accept/pascard/port.pascard`, `FC02-hello-owner/pascard/port.pascard:5-6`, `FC03-multisig-threshold/pascard/port.pascard:6`), so under the work orders they become any-role. Shared files that no lane may edit say the opposite: `test/family/test_portfolio.ml:679-748` (every family source must reject a Rewarding context); the frozen vectors `src/family_evidence/cabol_family_evidence.ml:2225`, `:2284`, `:2301` and `test/family/frozen_semantic_cases.json`; `test/family/live_d123_composition_seam.ml:105`. Either the ports keep a stated purpose, or the vectors are re-frozen and the portfolio test gets an explicit any-role list (about 30 lines plus regeneration).
4. **One shared six-purpose test helper** (optional, cheap): a non-installed test library with the six canonical `ScriptInfo` values, the malformed ones, "accepts under all six" and "own purpose only". About 120 lines plus dune.

A lane can stay inside its own directory for:

- R1: build `halt unit` with `Cps_builder`, pass `purpose = None`. No shared change.
- R2 on hand-built CPS (PasCard 5 sites, AdaBasic 6 sites): skip the `gate_program` / `gate_term` call.
- Its own purpose type: AdaBasic `Basic_core.purpose`, Karda `kind` and `Decl_*` (`src/karda/script_argument.mli:44`), CardaLog `Record_*` (`src/cardalog/residual_sc_surface.ml:133`), PasCard `purpose_claim` (`src/pascard/route_capability.mli:3`).
- The six-purpose helper, if item 4 is skipped (about 60 lines copied per lane).
- Reading `Ledger_v3` and `Family_datums` for the library in source. Do not edit `src/common/plutus_v3.ml`.

Do not add a constructor to kernel `purpose`, and do not change the type of `Backend_input.t.purpose`.
