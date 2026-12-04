# AdaBasic frontend review (read-only) — 2026-10-12

Repo `/Users/angerman/Projects/zw3rk/cabol`, HEAD `9a1a4a52c`. Paths are repo-relative. Nothing was built; no repository file was written.
CLI results come from `_build/default/src/adabasic/adabasic_main.exe`, mtime **2026-10-08 08:02:16 +0900**. Every `src/adabasic/*.ml(i)` is byte-identical to its `_build/default` copy, and no commit touched `src/adabasic`, `src/kernel`, `src/backend`, `src/common` or `src/cps` after that time, so the binary matches HEAD for this frontend. Probe inputs and outputs: `scratchpad/lang-review/adabasic-out/`.

## 1. Surfaces and routes

| Surface | First token | Modules (lines) | Public CLI |
|---|---|---|---|
| Canonical `CONTRACT … END CONTRACT` | `CONTRACT` | `syntax_parser.ml` (1727) → `basic_check.ml` (2026) → `basic_core.mli` | all commands |
| Narrowing / record / legs text | `PLUTUS`, `CONTEXT` | `residual_sc_{legs,record,narrowing}.ml` (1349, 1017, 1286) | `compile`, `eval`, `cost`; `check` by compiling |
| Legacy `PROGRAM` (the BASIC IR stratum) | `PROGRAM` | `surface.ml` (2684), `basic_ir.ml` (1931), `residual.ml` (1342) | refused, `ABAS-CLI-LEGACY-RETIRE` |
| `contract …` identity ports with policy flags | `CONTRACT` | `adabasic_contract_cli.ml` (1456), `basic_fc0{1,3,5,6}_residual.ml` | `contract compile/check/eval/cost/format/explain` |

- Routing: `adabasic_canonical_cli.ml:75-111`. Refusal of `PROGRAM` and non-AdaBasic text in every command: `adabasic_main.ml:272-281`. Dispatch: `adabasic_main.ml:977-1042`.
- `parse`, `format`, `explain` call `Syntax_parser` only (`adabasic_main.ml:283-326`). `check` is parse + `Basic_check.check` for canonical sources and a full compile for narrowing sources (`:632-683`). `compile`, `eval`, `cost` use `compile_source_for_output` (`adabasic_canonical_cli.ml:1609-1631`).
- **The locked Phase-8 surface is not a separate surface.** Lane QR-A added spellings to the canonical parser: undotted `TARGET PlutusV3` (`syntax_parser.ml:1176-1188`), `USES` (`:1507-1536`), the two-token header plus purpose line (`:1467-1499`, `:1317-1360`), `DIM … = expr`. They build the same AST as the pre-lock header + `CONTEXT Ctx AS SCRIPTCONTEXT`.
- **Locked fixture today** (`test/family/locked_fc01/family_vesting_claim.abas`): `parse` exit 0. `check`, `compile`, `explain`, `eval`, `contract check`, `contract compile` exit 1 with `10:43 [ABAS-E2218] unknown ScriptContext field "Signers"`. **The checker refuses it, not the lowering:** `basic_check.ml:301-330` knows three context fields (`Script`, `Redeemer`, `ValidityEnd`). Pinned in `test/adabasic/test_qr_route_landing.ml:152`.
- Past the checker, lowering would refuse too: `basic_context_residual.ml:81-101` accepts one body shape (`WITH … [WITH … AS <record> …]`) and reports `ABAS-CTX-CORE` at the contract span (1:1).
- Re-verified: `VALIDATOR Main SPENDING` + `ACCEPT` compiles (19,051 chars of UPLC text; it decodes the whole context, `adabasic_canonical_cli.ml:1029-1052`). `VALIDATOR Main` + `SPENDING CONTEXT Ctx` + `ACCEPT` checks; `compile` fails `[ABAS-LOWER] [ABAS-CTX-CORE]`.
- `format` drops comments and **rewrites the locked form into the pre-lock form** (`VALIDATOR Claim SPENDING` / `CONTEXT Ctx AS SCRIPTCONTEXT`): `syntax_format.ml:284`, `:298`.

## 2. Lowering: shape-matched

A typed IR exists (`basic_core.mli:147-324`, with spans). **No general lowering exists.** `compile_checked_contract` (`adabasic_canonical_cli.ml:1460-1575`) refuses more than one validator (`:1466-1472`), then tries a fixed cascade. Each module matches a whole validator body and returns `Not_applicable` otherwise.

| # | Module (lines) | Body shape it owns |
|---|---|---|
| 1 | `basic_core_residual.ml` (1071) | REQUIRE lists with literal operands, one IF, empty ACCEPT for four purposes (`:162-191`, `:298-313`, `:1040-1071`) |
| 2 | `basic_value_residual.ml` (1593) | SPENDING + `WITH DATUM` + value predicates only |
| 3 | `basic_datum_residual.ml` (878) | SPENDING + `WITH DATUM` + continuation-datum legs only |
| 4 | `basic_validity_end_residual.ml` (851) | SPENDING + `WITH DATUM` + at least one `Ctx.ValidityEnd` fence, with signer legs |
| 5 | `basic_rewarding_residual.ml` (993) | `REWARDING CONTEXT` + `WITH PAYLOAD` + `REWARD_*` legs |
| 6 | `basic_minting_residual.ml` (904) | `MINTING CONTEXT` + `WITH PAYLOAD` + `MINTS_OWN_*` legs |
| 7 | `basic_context_residual.ml` (526) | the pre-lock double `WITH` nest (`:81-101`) |
| 8 | `compile_structural_validator` (`adabasic_canonical_cli.ml:1006-1174`) | no context: ACCEPT, one or two REQUIREs, parameter plans |

- **The locked surface has no owner.** `basic_datum_module.ml:408-460` rewrites `DIM x AS T = Ctx.Datum` into `WITH DATUM AS T`; the program then compiles only if it lands on shape 2, 3 or 4. Probe: DIM + `TRANSACTION_SIGNED_BY` + `Ctx.ValidityEnd <=` compiles (67,115 chars); with the signer leg alone it fails `ABAS-CTX-CORE`.
- Trivial programs do not compile: a lone `REJECT "no"` (`ABAS-E2401` pre-lock, `ABAS-CTX-CORE` locked); `IF 1 < 2 THEN ACCEPT ELSE REJECT` (`ABAS-E2401`); `REQUIRE Positive(3)` with a user FUNCTION (`ABAS-E2401`); a literal-signer REQUIRE under the purpose line (`ABAS-CTX-CORE`).
- The lane modules copy their CPS helpers: `list_field`, `exact_list`, `lambda`, `fix` are defined in 6 files; `decode_script_context`, `decode_txinfo`, `constr_tagged` in 5 (`grep '^let <name>'`).
- Shape-matching lowering code: 9,540 lines in 12 modules (`wc -l`), plus the cascade.

## 3. Library

- **There is no `USES PlutusV3`.** The platform is `TARGET PlutusV3`: a string compare that yields the one-constructor type `target = PlutusV3` (`basic_check.ml:1957-1968`, `basic_core.mli:91`). It selects nothing. The fixture and all 154 corpus files spell it this way.
- **`USES <module>` names a datum module in an OCaml table,** `src/family_datums/family_datums_data.ml` (1162 lines, marked generated; 135 schemas, 8 with no constructor, 18 with more than one, no redeemer schema). CABOL (`src/cps/dune:4`) and Karda (`src/karda/dune:8`) link the same library.
- A `USES` line is read only when the validator's first item is an initialized DIM (`basic_datum_module.ml:408-411`); the form is hard-wired to SPENDING (`:422`). Probe: `USES NoSuchModuleXyz` with no DIM checks and compiles. Four field types decode: Integer, ByteString, PaymentKeyHash, PosixTime (`:76-83`); constructor tag 0 only (`:170`).
- Hard-coded knowledge in the checker:
  - 10 builtin types under 14 spellings (`basic_type_check.ml:24-44`, `basic_core.mli:8-18`).
  - Context fields `Script`, `Redeemer`, `ValidityEnd` (`basic_check.ml:301-330`); `TxOutput.Lovelace` (`:289-300`).
  - `WITH` paths `DATUM`, `PAYLOAD`, `….SCRIPT`; bare `REDEEMER`; six narrowing names (`:631-665`, `:1028`, `:1198-1208`).
  - 28 reserved intrinsic names (`basic_check_intrinsic.ml:12-49`, `:251-271`), each with its own typing function and error codes; 31 intrinsic nodes in the IR (`basic_core.mli:166-247`).
- A shared schema exists, `src/common/ledger_v3.mli` (ScriptContext, 16-field TxInfo, six ScriptInfo variants). Only the narrowing text surface uses it (`grep Ledger_v3 src/adabasic` hits `residual_sc_narrowing.ml` alone).
- **No module system.** One flat unit per file (`examples/adabasic/README.md:54`); a CONTRACT needs a VALIDATOR (`syntax_parser.ml:1585-1588`); nothing resolves a name to a file.
- **User definitions in source today:** `TYPE … AS ENUM | RECORD | CONSTR <tag> (…) | LIST OF T MAX n` (`syntax_type_parser.ml:94-340`) and `FUNCTION f(a AS T) AS T` / `RETURN <one expression>` / `END FUNCTION` (`syntax_function_parser.ml`; recursion refused, `basic_check.ml:1942`). The constructor index is already written in source. There is no SUB (probe: `ABAS-E2101`), sum type, Maybe, Data, map type or multi-statement function.
- **Do they compile?** A FUNCTION is inlined (`basic_core_residual.ml:1002-1009`) and compiles only if the inlined body lands on a shape: `Signed(Owner)` yes, `Positive(3)` no. A RECORD compiles as a datum inside the shapes of §2.

## 4. Script purpose

- Pre-lock: the third header token (`syntax_parser.ml:1457-1466`, `:1196-1210`). Locked: the purpose line (`:1317-1360`), SPENDING, MINTING, REWARDING only (`:1310-1315`); the others are `ABAS-E2280`. The purpose is mandatory in both ASTs (`syntax_ast.mli:163-170`, `:193-200`; `basic_core.mli:83-89`, `:308-315`).
- Each lowering module applies the gate itself, e.g. `Purpose_gate.gate_term` (`basic_validity_end_residual.ml:736`) or `Fragment.with_decoded_context ~purpose`.
- **Spending default 1 (in the work order):** `basic_ir.ml:1298`, also `:1391` and `surface.ml:2120`. Legacy `PROGRAM` only. Not reachable from the CLI (`adabasic_canonical_cli.ml:1611`). Reachable through the installed library module `Surface`, which tests under `test/adabasic` and `test/family` call.
- **Spending default 2 (not in the work order, reachable from public `check`):** `check_items`, `check_item`, `check_statement` take `?(validator_purpose = Basic_core.Spending)` (`basic_check.ml:716`, `:759`, `:1388`). The calls for FOR bodies (`:1532`), IF arms (`:1573`, `:1579`) and SELECT arms (`:1652`, `:1769`) omit the argument. Probes: in a MINTING validator, `WITH Ctx.SCRIPT AS SPENDING` inside an IF arm **passes `check`** (at top level: `ABAS-E-NARROW`); `WITH PAYLOAD` inside an IF arm of a `MINTING CONTEXT` validator is wrongly refused.
- **Purpose-specific reads are not checked against the purpose.** Intrinsics are "purpose-agnostic at check" (`basic_check_intrinsic.ml:1019`, `:1103`); `check_expr` has no purpose parameter. Probes: `REWARD_WITHDRAWN_PRESENT()` and `MINTS_OWN_ASSETS_EXACTLY(1)` check in a SPENDING validator.
- **`WO-EP-ADABASIC.md` at HEAD.** Correct: `syntax_parser.ml:1310-1315`; `basic_ir.ml:1298`; the `ABAS-E2402` and `ABAS-E2218` claims. `:1479` is the end-of-file twin; the branch that fires for the R1 sample is `:1485-1492` (same code and text). Corrections:
  - `family/xa-res01` deletes `purpose_context_purpose` and `ABAS-E2280` and rewrites `syntax_parser.ml:1292-1360`.
  - The list of context reads names `TRANSACTION_*`, which is 6 of 28 intrinsics. The other 22 also read the context. So does `PARAMETER` (`adabasic_canonical_cli.ml:548-728`).
  - "Compiles for a transaction-only body" has no lowering to reuse: no transaction read compiles under a purpose line without a WITH nest (probe: literal signer → `ABAS-CTX-CORE`). The order is larger than "add two forms".
  - The pinned rejection of the R1 form is `test/adabasic/test_qr_route_landing.ml:332-336`.
  - Migrating `examples/adabasic/always_accept.abas` breaks a digest pin outside the write list: `test/family/family_contract_coverage.json:1068-1070` (size 104 and sha256). `examples/adabasic/README.md:10` also calls the sample spending-gated.
  - A narrowing construct exists: `WITH <ctx>.SCRIPT AS <PURPOSE>` is checked at `basic_check.ml:1026-1046`. It is nearer to role branching than `SELECT CASE`. Style rule ABA-04 bans WITH on the locked surface.
- **R1 needs:** an optional purpose in both ASTs; the header branch `syntax_parser.ml:1472-1499`; one table that classes every read (28 intrinsics, context fields, WITH paths, datum DIM, PARAMETER, bare REDEEMER); a program with no decode and no gate (the shape of `Cps_builder.c00_accept`, `src/backend/cps_builder.mli:93`); `format` and `explain` output for the new form.
- **R2 needs:** `ANY CONTEXT`; the same table, with the purpose threaded into `check_expr` and every nested block; an **ungated** context decode. `Residual_sc_fragment` cannot supply one: `guard_purpose` has six values (`src/backend/residual_sc_fragment.mli:64-70`), `with_decoded_context` requires it (`:668-677`), and an ungated decode raises `A4G-E-UNGATED-CONTEXT` (`residual_sc_fragment.ml:6781-6790`). Frontend-owned decoders with a separate gate exist in `basic_validity_end_residual.ml:172-452` (context, TxInfo, signer membership, upper bound). No frontend-owned **lower-bound** decode exists; today that read means `Fragment.validity_starts_at_or_after*`, which is always gated.

## 5. Corpus status

- 154 `.abas` files under `examples/corpus-idiomatic/`, one validator each, all `SPENDING CONTEXT`.
- **The route sweep runs `adabasic parse`, not `check` or `compile`** (`scripts/test/family/route_sweep.py:33-39`). Newest AdaBasic ledgers, `sweep-r3-ma-merge.jsonl` and `sweep-r3w1-final.jsonl` (2026-10-08): 154 of 154 exit 0, all HOLD. `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` records parse state only.
- **Measured with the binary of 2026-10-08: `check` 36 pass, 118 fail; `compile` 0 pass, 154 fail.**
  - The 36 that check: 35 bodies are a single `REJECT "…"`; one is DIM + REJECT.
  - First `check` refusal per file: `ABAS-E2204` undefined name `REDEEMER` 48; `ABAS-E2288` field type outside the decode surface 28; `ABAS-E2287` type not declared by the USES modules 19; `ABAS-E2218` 16 (10 `Ctx.Signers`, 6 unknown datum field); `ABAS-E2286` module without a recorded shape 6; `ABAS-E2279` 1.
  - `compile` gives the same 118 and adds `ABAS-LOWER`/`ABAS-CTX-CORE` for the 36 that check.
- The corpus vocabulary is small (non-comment lines): `Ctx.Datum` 90, `Ctx.Signers` 66, `Ctx.ValidityStart` 36, `SELECT CASE REDEEMER` 98, `REQUIRE` 100, `REJECT` 372, `IF` 3, no call. 90 files have one `USES` line; 65 distinct modules.
- Redeemer labels (`CASE Claim`) are declared nowhere. The checker wants a source `TYPE Claim AS CONSTR n (…)` (`basic_check.ml:1184-1215`); without it the scrutinee is an undefined name.

## 6. Shared substrate

- **(a) Purpose rules: `src/adabasic` alone.** `Compile.compile_from_cps` does not read the purpose (`src/backend/backend_input.mli:44-46`; `src/backend/compile.ml` has no occurrence of "purpose"). A frontend that builds CPS with `Cps_builder` omits `Purpose_gate.gate_term` for R1 and R2. The price is a second copy of the lower-bound interval decode in the frontend, because the shared one is gated. The cleaner fix is an ungated mode in `src/backend/residual_sc_fragment`; the decision record forbids that to a lane (`DECISION.md:519-520`).
- **(b) Library in source: `src/adabasic` alone for the mechanics** (module files, a library unit form, resolution). Two shared items stay outside. `src/family_datums` is the datum table for three languages: AdaBasic can stop reading it but cannot delete it. `src/common/ledger_v3` would become a second statement of the schema beside an AdaBasic `PlutusV3` source file, with nothing keeping the two in step.
- `Sc_fixture` builds Spending and Minting contexts only (`src/kernel/sc_fixture.mli:29-31`). Tests build the other four by hand (`test/adabasic/test_gen7_purposes.ml:137-155`). No change is required.

## 7. Recommendation: one work order, four milestones

Base it on the tree **after `family/xa-res01` merges.** That lane touches the same lines: 21 files, +2791/−90 in `src/adabasic` and `test/adabasic`; a seventh shape module `basic_governance_residual.ml` (1159 lines); `syntax_parser.ml` (63 lines changed), `basic_check.ml`, `basic_core.ml(i)`, the cascade, `test_qr_route_landing.ml`. Before any code, record the §5 list; no file that checks or compiles may stop doing so.

**M1 — Purpose as a checked property (R1–R4).** Optional purpose in both ASTs; `VALIDATOR Main` with no line; `ANY CONTEXT Ctx`; the read-classification table; the purpose threaded into every nested block and into `check_expr`; the defaults of §4 removed. R1 compiles to a program with no decode. This replaces `WO-EP-ADABASIC.md` items 1 to 4.
- *Proof:* the migrated `examples/adabasic/always_accept.abas` compiles and accepts under all six purposes and under a malformed ScriptInfo; each kind of read is refused with its location; the two probes of §4 flip.
- *Risk:* pinned installed-API digests (`test/adabasic/installed_api_baseline`), the E2101 pin, and the coverage digest pin, which the controller owns.

**M2 — One general lowering; the locked fixture compiles.** New modules of at most 1,000 lines: `Basic_core` → CPS for literals, CONST/LET/COMPUTE, arithmetic, comparisons, AND/OR/NOT, IF, SELECT CASE, REQUIRE, ACCEPT, REJECT, inlined FUNCTION, record and CONSTR decode, `IN`, and the context reads `Datum`, `Signers`, `ValidityStart`, `ValidityEnd`. One helper module replaces the copied decoders. The gate is applied once, from the purpose. The checker learns `Signers` and `ValidityStart`. Wire it as the fallback where the cascade ends today, so existing artifacts do not change.
- *Proof:* `test/family/locked_fc01/family_vesting_claim.abas` compiles through `adabasic compile`. On concrete V3 contexts: accept when signed and at or after the deadline; reject unsigned, early, datum absent, wrong constructor index, wrong arity, infinite lower bound, malformed ScriptInfo, and each of the five other purposes. Compare every verdict with the artifact of the pre-lock port `examples/family/contracts/FC01-vesting/adabasic/claim.abas` (compiles today, 151,894 chars). The R2 time lock of `DECISION.md:114-121` accepts under all six purposes. `Basic_eval` (`src/adabasic/basic_eval.mli`, test-only) is a second oracle for context-free logic.
- *Risk:* the lower-bound decode must match the shared one exactly (closure, infinite bound).

**M3 — Modules as files; datum and redeemer schemas in AdaBasic source.** A library unit with TYPE and FUNCTION declarations and no VALIDATOR. `USES name` finds `name.abas` beside the importer, then in a library embedded in the binary. Ship `VestingDatumV1.abas`. An unresolved USES keeps today's `check` and is a located `compile` error. Redeemer labels come from CONSTR declarations in a module.
- *Proof:* the fixture takes `VestingDatum` from the file and keeps M2's verdicts; one corpus file with `SELECT CASE REDEEMER` compiles and is evaluated per arm.
- *Risk:* the unit form is new public syntax and needs the user's decision. `VestingDatumV1` has at least three recorded shapes (`family_datums_data.ml:1107`). 28 corpus files need field types the language cannot declare (Option, pair, nested list, script hash).

**M4 — `PlutusV3` as a source module: signatures only.** A shipped `PlutusV3.abas` declares the context fields and the 28 intrinsics, each bound to a compiler primitive and to the purpose it requires. The compiler keeps one primitive table. `TARGET PlutusV3` imports the module.
- *Proof:* the lists at `basic_check.ml:301-330` and `basic_check_intrinsic.ml:251-271` are gone, and the fixture artifact is byte-identical to M3's.
- *Risk:* relocation with no new capability, against per-intrinsic pinned codes (`ABAS-E2231` to `ABAS-E2292`).

**Already done:** named purposes; a typed IR with spans; data declarations with a written constructor index; inlined FUNCTION helpers; a reference evaluator for the IR; an oracle port for the fixture.
**Not worth doing in this order:** writing intrinsic *bodies* in AdaBasic. The language has no sum type, Maybe, Data, map or pattern-matching function, so `ValidityStart` or a value lookup cannot be stated in source. The record leaves that language question open (`DECISION.md:439-440`).
**Minimum useful result:** M1 + M2. They take the corpus from 0 compiling files to at least 35 (the REJECT-only bodies).
