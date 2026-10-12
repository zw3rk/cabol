# CABOL frontend review: explicit purpose and a library in source

HEAD `9a1a4a52c`, 2026-10-12. Read only; nothing built. Paths are relative to the repository; `src/` is implied for compiler files.
**CLI results** use `_build/default/src/cabol.exe`, modified 2026-10-08 05:38:29 +0900. It prints the diagnostic that `0e64e62fd` added, and `git diff --stat 0e64e62fd HEAD -- src/` lists only adabasic (14 files), cardalog (3), karda (1), pascard (21). I treat it as current for CABOL. Outputs and scratch copies are in `lang-review/cabol-out/`.
"Estimate" marks a regular-expression count or a result on an edited scratch copy.

## 1. Surfaces and routes

- **One grammar, one route.** The locked spellings are additive productions of 2026-10-03/04 that desugar to the older AST: integer levels 02..06 map to the older family's `Level05/10/15` (`parser/parser.mly:134-183`), tagged Data (`:667-676`, `:938-954`), typed USAGEs (`:905-920`), `PROCEDURE DIVISION USING` (`:1922-1938`), `IS [NOT] OMITTED` (`:2640-2664`). There is no separate locked module as in Karda or CardaLog.
- **The recorded route is `cabol parse`** (`scripts/test/family/route_sweep.py:32-36`). It checks only the contract-id match and that a paragraph exists (`parser/parse.ml:457-477`). `cabol compile` also runs the validator and the type checker (`cabol.ml:366-379`).
- **The locked fixture does not compile.** `parse` exits 0. `compile` exits 1: `36:19 [TARGET007] OCTET-VECTOR usage requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1.` (CLI). `USAGE BYTE-STRING` maps to `OctetVector` (`parser/parser.mly:920`), which the Cardano validator refuses (`validation/validator.ml:472-474`). Recorded in `lode/language-family/residual-closure-2026-10-05/lanes/C1-REPORT.md:168-171`. The test pins the parse only (`test/test_qr_route_landing.ml:110-122`); its compile helper calls the transform directly and skips the validator (`:430-466`).
- With that one usage removed in a scratch copy, the fixture compiles to 42,363 bytes of UPLC (CLI).
- **Tags are dropped.** `TAG n` is checked for the word `TAG`; the number is discarded (`parser/parser.mly:674-676`, `:946-951`). `OPTIONAL` likewise (`:949-954`). `data_description` has no field for either (`common/ast.mli:152-163`). Changing `TAG 1` to `TAG 5` on `SPENDING-INFO` and `TAG 0 OPTIONAL` to `TAG 9` on the datum gives byte-identical UPLC (CLI, scratch).
- The `USING` record name is discarded unchecked (`parser/parser.mly:1928`).
- **Corpus: 154 parse, 7 compile** (CLI). First diagnostic of the other 147: 128 `TARGET007`, 17 `CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING.`, 1 `BE-CODEGEN`, 1 `Unsupported pattern`.
- **Six of the seven are compiled with the wrong purpose.** They declare `MINTING-INFO` (2), `REWARDING-INFO`, `PROPOSING-INFO`, `CERTIFYING-INFO`, `VOTING-INFO` and get the spending check. CU-167 (`02 VOTING-INFO USAGE DATA TAG 4.`) compiles to `equalsInteger v3_si_tag (con integer 1)` over `unConstrData VOTING_INFO` (CLI). Only CU-033 compiles with its declared purpose.
- Estimate with ` USAGE BYTE-STRING` stripped in scratch copies: 119 compile; 33 fail (17 purpose, 8 `[BE-CPS-WF] Free variable` of which 6 are `SIGNATORY`, 3 `BE-CODEGEN`, 4 PIC/VALUE width, 1 field not found); 1 failure is an artifact of my edit; CU-229 hit my 120 s limit.

## 2. Lowering

Confirmed general: parse, validate, type-check, `Transform.transform_program`, `Compile.compile_from_cps` (`cabol.ml:366-407`). Statements lower structurally (`common/ast.mli:177-250`). There is no program-shape matcher. Fixed or name-keyed parts:

1. **The preamble is always emitted**, with `params = ["ctx"]` (`cps/transform.ml:6358-6361`, `:6415`). `test/contracts/tiny.cabol` (no LINKAGE, body `REJECT.`) compiles to 18,368 bytes with the spending check (CLI).
2. **Roles are positional, not by suffix.** The single 01 is the context; its children 0, 1, 2 are TxInfo, Redeemer, ScriptInfo; "Names do not claim roles" (`common/linkage_role.ml:15-22`, `:67-91`). Under ScriptInfo, one named child is the payload; with two, the second is (`:60-65`).
3. **The ScriptInfo shape is fixed per purpose** in `with_scriptinfo` (`cps/transform.ml:5444-5570`). Spending requires `Just` and rejects `Nothing` before the body (`:5458-5465`). So `IF <datum> IS NOT OMITTED` is the constant true (`cps/transform_expr.ml:2628-2632`), and the fixture's `ELSE REJECT BECAUSE …` cannot run.
4. **Declared children are bound only for the spending datum.** For the other purposes the compiler binds fixed names: 8 `CURRENT-*` names (`cps/transform_expr.ml:260-268`; bound at `cps/transform.ml:5456`, `:5487`, `:5503`, `:5514`, `:5528`, `:5541`, `:5556`, `:5567`). All 21 minting corpus files declare `03 POLICY-SYMBOL` and read `CURRENT-POLICY-ID` (CU-201 `:90-91`, `:128`).
5. **One suffix match:** value-map bounds look for field names ending in `-VALUE-POLICIES`, `-ASSET-TOKENS` and similar (`cps/transform_v3_helpers.ml:360-438`).
6. **Name tables:** 16 `FIELD-INDEX` names (`common/plutus_v3.ml:39-60`); data names `TIME-RANGE` and `TX-INPUT` (`parser/parser.mly:686-694`); the `datum-schema-<module>` CALL family, resolved against the OCaml table in `src/family_datums` (`cps/transform.ml:4236-4262`).
7. **Statement-sequence fusions**, matched by shape for cost (`cps/transform.ml:1270`, `:1625`, `:1711`, `:1786`; applied at `:4310-4350`).
8. **The Blaster model**, not the compiler, finds records by the suffixes `-DATUM` and `-REDEEMER` and by name (`blaster_theorem_model_internal.ml:198-205`, `:253-262`, `:317-351`).

No agreement check exists: `SCRIPT-PURPOSE. MINTING.` over the fixture's spending linkage gives `[BE-CPS-WF] Free variable in CPS (compiler bug): VESTING-DATUM` (CLI, scratch).

## 3. Library

- **COPY exists.** The preprocessor expands `COPY name [REPLACING ==a== BY ==b==] [SUPPRESSING …]` and `REPLACE`, and keeps source origins (`preprocessor/preprocessor.mli:1-60`). CLI: `-I`, `--copy-path`, `preprocess`. It includes text; it defines nothing callable.
- **The search order contradicts the approved design.** Today: the working directory, then `-I` directories (`preprocessor/preprocessor.ml:47-63`). Phase 8 LD-C7: the containing file's directory first, the working directory never (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html:631-638`). `test/fixtures/source_origin/collision.cabol` has its copybook beside it and fails from the repository root with `CABOL-COPY-NOT-FOUND` (CLI).
- **13 copybooks exist** under `copybooks/` (522 lines, written 2025-06). They hold data layouts. One file uses one: `test/contracts/blockchain_types_test.cabol:13`. `copybooks/common/script_context.cpy:14-18` describes a pre-V3 shape and uses `SCRIPT-PURPOSE` as a data name, which is a reserved token (`parser/lexer.mll:345`). UNVERIFIED whether it still parses.
- **Nothing is callable in source.** A paragraph is `{ name; sentences }` (`common/ast.mli:386`); PERFORM takes a name (`:359-361`). `CALL "x"` resolves only against the builtin table and refuses an unknown name (`cps/transform.ml:4227-4268`). `CALL ident` is a run-time string dispatch over the same table (`:4269-4288`). An unknown `FUNCTION` becomes a `VBuiltin` and fails in codegen (`cps/transform_expr.ml:1864-1869`).

| Hard-coded | Where | Count | Primitive / ledger probe |
|---|---|---|---|
| `CALL "name"` | `cps/transform.ml:4078-4226` | 99 | about 50 / 49 |
| `FUNCTION NAME` | `cps/transform_expr.ml:1297-1864` | 84 arms, 245 spellings | 68 / 16 (from `:1581`) |
| `CURRENT-*` | `cps/transform_expr.ml:260-268` | 8 | preamble |
| VALIDATE, ASSERT | `common/ast.mli:315-352` | 5 + about 12 forms | language verbs |

- **Could move to source: only the 65 ledger probes.** They are folds over TxInfo that `PERFORM VARYING`, `EVALUATE MATCHING` and the `data-constr-*` primitives can express. It needs a new language feature (a subprogram with `USING` and `RETURNING`) and gives up the fused lowerings of item 2.7. The corpus leans on them: `sum-output-value-at-script` 143 uses, `count-tx-outputs-at-script` 130, `sum-input-value-at-script` 123 (grep of non-comment lines).
- **Must stay:** the UPLC builtin wrappers (hashes, signatures, BLS, bytes, integers, Data), `data-constr-*`, the verbs, the preamble.
- **The schema needs no library file.** LD-C3 puts it inline in LINKAGE and says "The contract has no copybook lookup" (`PHASE8-DESIGN-ACTIONS.html:496-503`). Register rule CBL-24 bans COPY in corpus artifacts (`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md:249-253`). CABOL's equivalent of CardaLog's `:- constructor` is the tagged LINKAGE record. The defect is that the compiler ignores it (sections 1 and 2).

## 4. Script purpose

- **Type** (`common/ast.mli:437-443`): six constructors. The header holds `script_purpose : script_purpose` and `script_purpose_declared : bool` (`:457-459`). Blaster theorems hold `theorem_purpose : script_purpose option` (`:488`).
- **Determined by one thing:** the optional paragraph, last in a fixed paragraph order (`parser/parser.mly:425-433`, `:466-472`). Missing means `Spending` (`:434-437`). Two more spending defaults: `empty_context` (`cps/transform_context.ml:176`) and the pretty-printer, which omits an undeclared spending purpose (`common/ast_pp.ml:1609`).
- **Not used:** tags (dropped), names, and `MINTING-POLICY-OF` (no reader in `src/cps` or `src/validation`; 21 corpus files have it and no paragraph). Midnight refuses a declared paragraph, `TARGET009` (`validation/validator.ml:507-509`).
- **Readers in CABOL code:** `cps/transform.ml:6288`, `:6320`, `:5445-5569` (exhaustive), `:3152-3163`, `:3286-3288`; `cps/transform_expr.ml:239-286`; `cps/transform_v3_helpers.ml:5714-5718`, `:5756-5764`.
- **Matches outside the CABOL directories: only the Blaster library**, five files at the top of `src/`: `blaster_model_internal.ml:152-158`, `:161-162`, `:203-216`, `:1274-1290`; `blaster_theorem_internal.ml:17-19`, `:859`, `:1088-1091`; `blaster_theorem_model_internal.ml:198`, `:253`, `:270`, `:317`, `:327`, `:341`, `:351` (exhaustive arms); `blaster_scaffold_internal.ml:52`, `:520-527`, `:685`, `:733-754`; `blaster_validation_internal.ml:492`.
- **Inside `src/common`:** `ast_pp.ml:704-710`, `:1609-1617`; `cip57.ml:227-237`, `:255-272`.
- **No match** in `src/pascard`, `adabasic`, `karda`, `cardalog`, `backend`, `kernel`, `lsp`, `midnight*` (grep for `Ast.<Purpose>`, `.script_purpose`, `script_purpose_declared`: no hit). They use `Cabol_kernel.Script_context.purpose` (`kernel/script_context.mli:60-66`) or `Purpose_gate.purpose` (`backend/purpose_gate.mli:24-30`). `karda/script_argument_impl.ml:1089` is a local function of the same name.
- **Consequence.** The type change touches no other language. It does not fit the work order's write list: it needs 4 files in `src/common`, the 5 Blaster files, and the tests `test/test_v3_preamble.ml:11-29`, `test/test_validation.ml`, `test/test_blaster_theorem.ml`. The goal file already makes it controller step 0 (`lode/language-family/EXPLICIT-PURPOSE-2026-10-12.goal`, "Shared type first").

**`WO-EP-CABOL.md` against HEAD**

| Claim | Verdict |
|---|---|
| Anchors `parser.mly:432-437`, `:466-472`, `:667-676`, `:938-952`; `ast.mli:437-443`; `transform.ml:5421`, `:6288`, `:6320`, `:3147-3163` | Correct. Missing: the `CURRENT-*` gate `transform_expr.ml:260-286`, which item 3 must change. |
| 187 files without a paragraph | Low. 215 live Cardano files (section 5). Missed: 26 under `test/golden/sourcemaps`, 2 under `test/fixtures/source_origin`. |
| 25 corpus files non-spending by tag | 26: 21 minting, 2 rewarding, 1 certifying (CU-166 `:175`), 1 voting, 1 proposing. Also CU-161 has an untagged `02 SCRIPT-INFO` (`:309`): an R2 program. |
| CU-201 fails with "SPENDING ScriptInfo carries no policy id" | Correct (CLI). |
| Write list: `src/lsp` "pattern matches on the purpose type" | Wrong. `src/lsp` has no match; `lsp/compile_helper.ml:854` only sets `purpose = None`. |
| Write list | Missing the 5 Blaster files, `src/common/ast_pp.ml`, `src/common/cip57.ml`. |
| "The compiler must now keep the script-info tag" | Needs a carrier in `data_description` (`common/ast.mli:152-163`), also outside the write list. |
| `always_accept.cabol`, `c00_always_accept.cabol` "become R1 if they read nothing" | Both declare a LINKAGE context (`test/contracts/always_accept.cabol:11-21`). They need the paragraph, or lose the LINKAGE and change their golden output. |
| Embedded test programs | Not mentioned. See section 5. |

## 5. Blast radius

**Tracked `.cabol` files without a paragraph: 244** (`git grep -L` on non-comment `SCRIPT-PURPOSE.`).

| Directory | Files | No paragraph | Notes |
|---|---|---|---|
| `examples/corpus-idiomatic` | 154 | 154 | all Cardano, all `USING`; groups: 127 spending, 21 minting, 2 rewarding, 1 certifying, 1 voting, 1 proposing, 1 untagged |
| `test/contracts` | 356 | 26 | 24 with LINKAGE; `tiny`, `test_goto_def` without |
| `test/golden/sourcemaps` | 43 | 26 | copies of the above; 4 without LINKAGE |
| `test/family` | 9 | 7 | 6 in `test/family/cabol`, plus the locked fixture |
| `test/fixtures/source_origin` | 2 | 2 | origin-mapping fixtures |
| other `examples/*`, `test/lsp` | 93 | 0 | |
| Midnight (`examples/midnight` 6, `test/golden/midnight` 18, `test/midnight_product` 2) | 26 | 26 | must not gain one (`TARGET009`) |
| `lode/critical-review`, `lode/language-family` | 102 | 3 | historical evidence, leave |

Live Cardano total: 154 + 26 + 26 + 7 + 2 = **215**.

**What moves with a source file**

- **Golden UPLC, `test/golden/<name>.uplc`:** 26 of 115 belong to paragraph-less sources (`scripts/check_golden_uplc.sh:41-53`, `:90`). Adding `SCRIPT-PURPOSE. SPENDING.` leaves the UPLC byte-identical (4 samples, CLI). So 24 stay. `tiny` and `test_goto_def` become R1 and change.
- **Sourcemap goldens:** each directory holds its own source copy and four goldens (`scripts/test_golden_sourcemaps.sh:40-48`). One added line changes `mappings` (CLI, `vesting`). So both map goldens change in all 26 directories; the UPLC goldens stay in the 22 with LINKAGE.
- **Corpus:** `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` holds `artifact_sha256` per row. 24 of the 154 CABOL rows already differ from the tree. The sweep compares the parse result, not the digest (`scripts/test/family/route_sweep.py:5-15`), so it stays 154 HOLD while the files parse. `campaign.lock.json` holds no per-artifact digest.
- **Locked fixture:** `test/family/locked_fc01/manifest.json:12-15` (bytes, lines, sha256), `campaign.lock.json` key `locked_fixture_digests`, `lode/language-family/residual-closure-2026-10-05/fixture-pins-stage0.txt:2`. The authority HTML digest is pinned too: `manifest.json:3`, `campaign.lock.json` key `phase8_authority_digest`, and **a fourth place the decision record does not list:** `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json:341`, checked by `scripts/test/family/check_phase8_action_ledger.py:192`, `:267`.
- **`test/family/cabol`:** digests appear only as `old_sha256` of blobs at census commit `e6827f7ef` in `locked-surface-migration-2026-09-14/migration-ledger.json`. UNVERIFIED whether that check reads the working tree.
- **Blaster:** the 24 fixtures carry the paragraph (22 spending, 2 minting); `cabolHash` equals the tree; every result is `stale` (`lode/BLASTER_STATUS.json`). 237 files under `test/contracts` have a BLASTER SECTION; none lacks the paragraph.
- **Programs embedded in tests (estimate, split on `IDENTIFICATION DIVISION`):** 51 Cardano programs with LINKAGE and no paragraph; 141 with neither; 635 Midnight; 544 already carry it; 78 files. Largest, as with-LINKAGE + without: `test/test_qr_route_landing.ml` (16 + 2), `test/test_features.ml` (4 + 4), `test/integration/*` (5 + 7), `test/lsp/*` (6 + 0), and the generator `test/property/generated_renderer.ml`. Eight `test/contracts/*.desc` files embed sources. Fixed `line:col` assertions shift (`test/test_qr_route_landing.ml:902`, `:924`).
- **Tagged script-info groups outside `.cabol`:** 18, in `test/test_call_cps.ml` (2), `test/test_features.ml` (4), `test/test_qr_route_landing.ml` (12).
- **When output changes** (R1 programs; corpus files that gain a non-spending purpose): the golden UPLC and all four sourcemap goldens of that file. For the corpus nothing is pinned on output.

## 6. Shared substrate

- **CABOL does not use the backend gate.** It builds its own check in the preamble and passes `purpose = None` (`cabol.ml:329`, `batch_compile.ml:50`, `lsp/compile_helper.ml:854`). `compile_from_cps` does not read the field (`backend/backend_input.mli:45-47`; `backend/compile.ml` has no `purpose`).
- **The gate is opt-in:** `Purpose_gate.gate_term` and `gate_program` (`backend/purpose_gate.mli:38-57`), named in 17 files (AdaBasic 6, PasCard 5, CardaLog 2, backend 4), never in `src/cps`. A program without a parameter passes unchanged (`backend/purpose_gate.ml:117-123`).
- **An unused context is a valid script:** codegen wraps one lambda per parameter (`uplc/codegen_textual.ml:529-549`).
- **So nothing in `src/kernel` or `src/backend` must change for CABOL R1 or R2.** Both purpose types have six values and no "any" (`kernel/script_context.mli:60-66`, `backend/purpose_gate.mli:24-30`); `purpose = None` cannot tell R1 from R2. That matters only if an artifact should record its role.
- **Test seam:** `Eval_reference.evaluate_validator_with_data` (`backend/eval_reference.mli:36-37`); contexts for six purposes in `test/test_v3_preamble.ml:11-29`, `:462-506`; a compile-and-evaluate helper in `test/test_qr_route_landing.ml:430-466` (it skips the validator, so it did not see `TARGET007`).

## 7. Recommendation

**Controller step first:** the type change in `src/common` (purpose optional, an any-purpose value, and carriers for `TAG` and `OPTIONAL` in `data_description`), with the Blaster, `ast_pp` and `cip57` matches fixed.

**M1. Named purpose on the locked text, through the CLI seam.**
- Delivers: default removed; paragraph required with a context; `TAG <PURPOSE>` kept and checked against the paragraph; a number there refused; the `USING` name must be the LINKAGE 01; `USAGE BYTE-STRING` legal in a Cardano LINKAGE.
- Proof: the new fixture text (paragraph, `TAG SPENDING`) in a test-owned copy, compiled by the same steps as `compile_command`. Accept: signed, at or after the deadline. Reject: unsigned, early, `Nothing` datum, each of the five other purposes, a malformed ScriptInfo. Same verdicts as `examples/family/contracts/FC01-vesting/cabol/ref.cabol`. Then CU-201 with `MINTING`: accepts a mint of quantity 1, rejects under spending.
- Risk: `OctetVector` is Midnight's carrier. Give `BYTE-STRING` a Cardano meaning in the parser; do not relax `TARGET007`.

**M2. R1 and R2.**
- R1: no paragraph and no context gives `lam ctx. body` with no preamble. One choke point refuses ledger reads: `find_txinfo_var` (`cps/transform_v3_helpers.ml:78-81`, 66 uses), plus the `CURRENT-*` gate.
- R2: `SCRIPT-PURPOSE. ANY.`; the preamble checks the context and TxInfo and binds the script-info item raw. `EVALUATE MATCHING <item> WHEN CONSTR n (…)` narrows it (`common/ast.mli:188-196`). Today `MOVE SCRIPT-INFO TO …` fails in codegen (CU-161, estimate).
- Proof: always-accept and the decision record's time lock on all six purposes; R1 also on a non-Constr argument. CU-161 (`data-constr-tag` check at `:339-342`) compiles and its TransferAct arm accepts only a rewarding context.
- Risk: R1 changes the output of every program with neither paragraph nor LINKAGE: 2 files, 4 golden directories, about 141 embedded programs (estimate).

**M3. Migration.**
- Delivers: the paragraph in 214 files (215 minus the locked fixture), purpose taken from the tag, CU-161 as `ANY`; the tag word on every script-info group; embedded test programs. One commit per directory. The 26 Midnight files stay.
- Proof: `cabol parse` exits 0 on all 154 corpus files; the golden UPLC diff is empty for the 24; the report lists each changed map golden. CU-167, CU-166, CU-162 and CU-115 each reject a spending context and reach their body under their own purpose. Today it is the reverse.
- Risk: volume and line shifts, not semantics.

**M4. The declared LINKAGE is the schema.** This is CABOL's form of "library, not compiler".
- Delivers: one walker over the declared record replaces the six `with_scriptinfo` arms. `TAG n` becomes a constructor check, `OPTIONAL` a real Maybe with a real `IS OMITTED` test, FILLER a skipped position. Declared children are bound by position for every purpose, so `POLICY-SYMBOL` works; `CURRENT-*` stay as aliases.
- Proof: the fixture on a `Nothing` datum reaches `ELSE` and rejects with "SPENDING DATUM IS REQUIRED"; a wrong datum constructor index rejects; a minting program that reads `POLICY-SYMBOL` gives the verdicts of its `CURRENT-POLICY-ID` twin.
- Risk: cost. Measure CPU and memory units on FC01 and FC04 before and after. Few goldens move, because only 7 corpus files compile today.

**M5, small and separable. COPY as LD-C7 says:** search beside the containing file, never the working directory; delete or rewrite `copybooks/common/script_context.cpy`. Proof: `test/fixtures/source_origin/collision.cabol` parses from the repository root with no `-I`.

**Not worth doing**

- **A procedure library in CABOL source** for the 65 ledger probes. It needs subprogram syntax the user has not chosen, the registers fix the CALL spellings, the corpus may not use COPY, and it gives up the fused lowerings.
- **Moving the UPLC wrappers.** They are the primitives.
- **A schema copybook for the locked surface.** LD-C3 rules it out.
- **Merging the CALL and FUNCTION tables.** Backlog.
- **Chasing the corpus files that still fail after M1 and M3** (about 16 by the estimate). Separate work.
