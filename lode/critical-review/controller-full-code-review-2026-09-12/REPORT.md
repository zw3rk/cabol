# Full-Codebase Review — 2026-09-12

> **REMEDIATED at commit `2a52e488c` (2026-09-13).** Every actionable item in
> this report is resolved or explicitly deferred in
> `CHECKLIST.md` (ticked) + `lode/GAPS.md`; the campaign program, per-item
> commits, and the +/−/R regression-test law are recorded in
> `lode/GOAL-DEFECT-REMEDIATION-2026-09-12.md` and
> `REMEDIATION-LOG.md`. Phase 5 re-verified all 91 archived invocations
> (84 exact, 7 campaign-predicted deltas, 0 unexplained); Phase 6 audited
> regression coverage at 128/128 with 5/5 revert spot-checks.
> Design actions (LD-*/FAM-*) are deferred pending user sign-off (§8).


> **Actionable checklist:** every finding below is tracked as a checkbox item in
> [`CHECKLIST.md`](./CHECKLIST.md) (merged with the language-idiomaticity review's
> design actions; mirrored into `lode/GAPS.md`).

Controller-run review of the whole CABOL repository at `fa9ca8e22`
(branch `integration/four-language-completion-20260908`), executed per the
user's instruction: multi-subagent review pass → multi-subagent validation
pass → grounding pass pinning every finding to source → escalation of the one
disputed item to a dedicated adjudication subagent. All subagents ran on the
session model (GLM-5.3), as directed for this task.

## Method

1. **Review (10 parallel read-only agents)** over scoped slices:
   core pipeline (parser/preprocessor/common/validation/tools/CLI), CPS,
   backend+UPLC, kernel/LSP/family_driver/family_evidence, PasCard, AdaBasic,
   Karda, CardaLog, Midnight+property tests, and a cross-cutting sweep
   (markers, error swallowing, duplication, repo hygiene, CI/test wiring,
   docs-vs-code spot checks). ~287k LOC in `src/`, ~347k in `test/`.
2. **Validation (10 parallel agents)** — every one of the 145 raw findings
   re-checked against source by an agent independent of the finder.
   Result: **0 INVALID**, 16 PARTIAL (severity or detail corrections), rest
   VALID. Cross-slice duplicates merged (dynamic-CALL VString, golden corpus
   wiring, PasCard token-fold catch-all, Midnight serializer boundary,
   LSP diagnostics swallow).
3. **Grounding (3 agents)** — all findings re-pinned to exact file:line
   anchors with verified quotes and one-line fix directions. 5 line ranges
   corrected; 1 sub-claim refuted (see Corrections log).
4. **Adjudication (1 escalation agent, GLM-5.3)** — resolved the
   division-semantics dispute (below) and surfaced a **new critical finding**
   in the UPLC optimizer.

Totals after merge/validation: **3 CRITICAL, 12 HIGH, 62 MEDIUM, 62 LOW
(139 findings)**. Items already tracked in `lode/GAPS.md` / ROADMAP are
marked **[known]**.

---

## Executive summary

The codebase is in unusually good health for its size: zero TODO/FIXME
markers in `src/`, honest fail-closed status reporting throughout the
Midnight chain, a real CPS well-formedness gate in the backend, source-map
re-validation before artifact release, and per-frontend test corpora that
assert behavior (exit codes, artifact bytes, located diagnostics, on-chain
accept/reject vectors) rather than "compiles without exception". The four
frontends are genuine dialect adapters over shared substrate, not copy-paste
forks; extractable duplication is modest.

The defects that remain cluster into five themes:

1. **Semantic bugs in the REDEFINES/condition/CALL lowering paths** (C2, H1–H4):
   a dangling fresh variable, wrong offsets, and two writer/reader
   constant-representation mismatches (`VString` vs `VByteString`) that
   fault at runtime — each in a feature the surface advertises.
2. **Semantics-changing constant folding** (C3): the UPLC optimizer folds
   `divideInteger` with truncating `Z.div` while the chain (correctly) uses
   floor semantics — negative literals fold to the wrong constant.
3. **Diagnostics laundering** (C1, M28, M40, M46, M55): exceptions
   converted into comments / generic codes / EOF-pinned parse errors /
   "could not be started" instead of actionable located errors — the single
   largest violation class of the project's own error-quality law.
4. **Gates that don't run**: the devshell build itself is red at HEAD (H14),
   the 114-file Cardano golden corpus, the three family_driver suites, and
   the census/parity/identity gates are all outside every default gate
   (H6, H9, H10; also M44, M60).
5. **Dead/duplicated surface**: ~300 dead LSP lines, dead structural-validator
   checks, duplicated printers/preprocessors/hex-decoders/harnesses
   (M13–M18, M20, M26, M56, M61, L11, L15, L56, L61).

---

## CRITICAL

### C1. Preprocessor swallows COPY/REPLACE expansion failures as in-source comments
- **Where:** `src/preprocessor/preprocessor.ml:264-269` and `534-538`
  (both pipelines); dead handlers `preprocessor.ml:568-580`,
  `src/parser/parse.ml:244-253`, `src/cabol.ml:402-414`.
- **Evidence:** `try expand_copy ~copy_dirs ~seen stmt with exn -> sprintf "* COPY expansion failed: %s" ...`
- **Impact:** `*` at column 0 lexes as a comment, so a missing copybook or a
  circular COPY produces **exit 0** from `cabol preprocess` and a compile that
  continues without the copybook, failing later with unrelated errors. Every
  dedicated `CopyFileNotFound`/`CircularCopy` handler is unreachable.
- **Fix:** raise a typed `Preprocessor_error` from the expansion functions
  instead of embedding comment text.

### C2. CPS numeric REDEFINES extraction emits a dangling free variable
- **Where:** `src/cps/transform_expr.ml:129-138` (grounded 133-135).
- **Evidence:** `TLetCont (k_sub, [fresh_var "mod_result"], TVar (fresh_var "mod_result"), …)`
  — binder and use each call `fresh_var`, producing different names.
- **Impact:** any REDEFINES extraction with `offset = 0 && length < 8`
  (e.g. `01 Y REDEFINES FULL PIC 9(4)`) emits a free variable; the backend's
  always-on CPS validator hard-fails the compile ("Free variable in CPS"),
  so the textbook REDEFINES program does not compile. `test_redefines.ml`
  never runs the validator, which is why it survives.
- **Fix:** `let v = fresh_var "mod_result" in` and reuse.

### C3. UPLC optimizer folds `divideInteger` with truncation instead of floor *(new — found by adjudication)*
- **Where:** `src/uplc/optimize.ml:417-419`.
- **Evidence:** `| DivideInteger, Constant (Integer a), Constant (Integer b) when not (Z.equal b Z.zero) -> folded left right (Integer (Z.div a b))`
- **Impact:** the evaluator implements `divideInteger` as **floor** division
  (`Z.fdiv`, `src/backend/eval_reference.ml:628-631`), matching Plutus
  (`divideInteger = coerce (div @Integer)`) and the pinned tests
  (`test/backend/test_backend.ml:1693-1715`: `divide (-7) 2 = -4`). The
  optimizer folds `(-7) / 2` to **-3** (truncating) — an O≥1 compile
  disagrees with an O0 compile of the same program for negative or
  mixed-sign constant operands. `DEBT-ABAS-SUB1` (lode/DEBT.md:709-742)
  fixed the evaluator but missed the optimizer. Existing fold tests
  (`test/backend/test_constant_provenance.ml:103-125`) only exercise `6/2`
  and divide-by-zero.
- **Fix:** fold with `Z.fdiv a b`; add negative-operand fold pins.

---

## HIGH

| ID | Finding | Anchor | Fix |
|----|---------|--------|-----|
| H1 | REDEFINES relative offset = base length, not 0 → full-width REDEFINES extracts `n/10^8` (wrong digits, silently) | `src/cps/redefines_utils.ml:71-76,115` | stamp redefining entry at the base's offset |
| H2 | `SET <88> TO TRUE` writes `VString`; condition reader matches only `VInt`/`VByteString` → guaranteed runtime fault | `src/cps/transform.ml:2439-2441` vs `src/cps/transform_expr.ml:1798-1806` | emit `VByteString`/`VInt` per reader |
| H3 | Dynamic CALL dispatch compares bytestring target with `PEqualsByteString` against `VString` (UPLC `String`) → every dispatch faults; GAP-M8 feature cannot work end-to-end | `src/cps/transform.ml:3547-3548` | compare against `VByteString` |
| H4 | `PERFORM UNTIL` mutation threading misses EVALUATE/SEARCH/SET/STRING/INSPECT bodies (`| _ -> acc`) → updates lost per iteration, non-termination possible | `src/cps/transform_perform.ml:189-210,416` | recurse through those containers in `collect_body_mutations` |
| H5 | Seven UPLC builtins unreachable from any CABOL surface (AppendString, EqualsString, EncodeUtf8, DecodeUtf8, ChooseData, ChooseUnit, MkNilPairData) — violates the "expose every builtin" rule | `src/uplc/uplc_ast.ml:112-148`; `src/cps/cps_ast.ml:43-46`; `src/uplc/codegen_textual.ml:109-195` | add primops/CALL names or document carve-out |
| H6 | 114-file `test/golden/*.uplc` corpus never recompiled+diffed in any gate; `scripts/regression_test.sh` referenced only by USAGE.md; only the 7 sourcemap goldens are wired | `scripts/regression_test.sh`; `test/backend/dune:16-23`; ci.yml | wire a Makefile/CI/dune diff gate |
| H7 | LSP `textDocument/references` returns dummy-loc junk (URI `""`, LSP line -1) for most occurrences while the capability is advertised and README says DONE | `src/lsp/lsp_utils.ml:91`; `lsp_protocol.ml:14`; `cabol_lsp_server.ml:370` | stop advertising or thread real locations |
| H8 | `analyze_document` outer `with _ -> (None, [])` wipes all diagnostics (incl. earlier stages) on any internal exception; inner `type_diags` `with _ -> []` same class | `src/lsp/diagnostics.ml:183-187,221` | per-stage catch, keep accumulated diagnostics |
| H9 | family_driver D1/D2/D3 OUnit suites have no `(test)` stanzas → never run in `dune runtest`; manual Makefile targets only; absent from CI | `test/family_driver/dune:16-37`; Makefile:264-288 | wrap in `(test)` stanzas or add to CI |
| H10 | CI never runs `make test` census/parity/identity gates; `test-equivalence` and `bench-check` are `continue-on-error: true` | `.github/workflows/ci.yml:22-52`; Makefile:28-46 | add gates; justify or drop continue-on-error |
| H11 | **[known]** Official .zkir serializer unimplemented, fail-closed (`officialSerializerImplemented=false`; `official-direct-zkir` CLI-unreachable) — tracked in GAPS MZK rows | `src/midnight/direct_zkir_emit.ml:12049-12051`; `src/midnight/backend.ml:239-242` | none (tracked boundary) |
| H14 | Dev-profile build broken at HEAD: warning 50 (ambiguous docstring) promoted to error at `qualification_candidate_bundle.mli:13-14` and `:19`; `nix develop -c dune build -j1` fails (reproduced this review) | `test/family/qualification_candidate_bundle.mli:13-14,19` | downgrade the two comments to `(* … *)` or reposition; re-run devshell build |

---

## MEDIUM (62)

Core pipeline / validation:
- **M1** `type_checker.ml:76-80` — `if subordinates <> [] then Group else Group` contradicts its comment; PIC-less elementary items misclassified. Fix: return `Alphanumeric`.
- **M2** `validator.ml:60-113,490-492` — DATA001-008 never recurse into nested 05/10 entries. Fix: drive via `iter_data_entry`.
- **M3** `cli_args.ml:191-192` + `batch_compile.ml:207-299` — `--parallel` advertised, never read. Fix: remove or implement.
- **M4** `type_checker.ml:6-8` vs `cabol.ml:10-17` — header claims warnings-only; `require_type_safe` exits 1 on compile/run/blueprint/cps routes. Fix: correct the comment.
- **M5** `validator.ml:130-184` — `validate_statement` catch-all skips STMT checks inside EVALUATE/PERFORM-MAP/etc. Fix: recurse like `iter_statement`.
- **M6** `cli_args.ml:313`, `cabol.ml:332` — bare `Filename.chop_extension` crashes on extension-less input (uncaught `Invalid_argument`). Fix: use `chop_extension_or_identity`.
- **M7** `lexer.mll:18-71,545-557`; `type_checker.ml:153,255` — module-global lexer/checker state; `warnings` sits outside the parse lock. Fix: per-parse context record.
- **M8** `parser.mly:22-23,360` (~41 failwith sites) — semantic-action failures produce uncoded diagnostics at lookahead positions. Fix: located typed errors.
- **M9** `preprocessor.ml:90-283` vs `427-552` — plain-string pipeline duplicated alongside located pipeline (5 function pairs), both live. Fix: derive or delete.
- **M10** `cabol.ml:156-238` vs `batch_compile.ml:5-71` — byte-identical CLI helpers, already diverging. Fix: shared `Cli_support`.
- **M55** `preprocessor.ml:130-143,149-162,167` — COPY REPLACING/SUPPRESSING clause parse failures silently degrade (`with _ -> clause`). Fix: raise located error.
- **M62** `eval_reference.ml:212-217` — stale "ALL FOUR builtins truncate toward zero" comment; code (628-648) is correct floor div/mod; also `basic_eval.mli:81-82` says `Z.div` where the code uses `Z.fdiv`. Fix: rewrite both comments (see Adjudication).

CPS / UPLC:
- **M11** `optimize.ml:687-705` — O3 dead-binding drop treats only `TError` as an effect; unused fallible primop RHS (e.g. `PDiv` by 0) can be dropped, deleting a deliberate fault. Fix: treat may-fail primops as effects.
- **M12** `test/sourcemaps/` stale orphan (self-references `test_sourcemaps/`, UPLC 1.0.0 at `if_else.desc:23`; no consumer). Fix: regenerate or delete.
- **M13** `uplc/optimize.ml:280-310` — multi-use inlining duplicates lambda binder uniques → latent post-opt `BE-UPLC-STRUCT` hard failure. Fix: alpha-freshen spliced copies.
- **M14** `source_map_v3_writer.ml:108-110,209-210,230` — `input_file` discarded; `Not_found -> 0` misattributes sources; unused `mappings_to_segments` hardcodes index 0. Fix: thread input_file, fail on unknown.
- **M15** `span_final_complete.ml:256-470,494` — second UPLC printer duplicates `Uplc_pp`, hardcodes `(program 1.1.0`. Fix: derive from `Uplc_pp`/`prog.version`.
- **M16** `structural_validator.ml:166-188,258-273,299-306` — `validate_scott_booleans` always `[]`; issue constructors never built; `IfThenElse` case unmatchable post-codegen. Fix: delete or implement.

LSP / platform:
- **M17** `lsp_logger.ml:2-36`; `cabol_lsp_server.ml:674` — always-on logging to unbounded `~/.cabol-lsp.log`; advertised `CABOL_LSP_LOG` knob read by no code. Fix: wire knob, default off, rotate.
- **M18** `lsp_state.ml:40-88,120-153`; `lsp_protocol.ml:36-92`; `cabol_lsp_server.ml:343,363-388,410` — ~300 lines dead capability/protocol machinery; server never consults client capabilities. Fix: delete or consult.
- **M19** `document_manager.ml:6-46` — didChange applies only the first change; `\n`-only offsets. Latent (Full sync advertised). Fix: full change list or reject incremental.
- **M20** `driver_d{1,2,3}_core.ml` — infra (protect/error/identity/read-verify) triplicated and already drifting (d2 added `normalized_exit`). Fix: shared functor.
- **M21** `cabol_lsp_server.ml:447-681` — 235-line hover handler; subordinate-items renderer duplicated (544-565 vs 627-648); full hover JSON logged per call. Fix: extract renderer, drop log.
- **M22** `driver_d1.ml:116-118`; `driver_d1_core.ml:547,884,1076-1078`; `driver_d3_core.ml:232-233,508-511` — `Option.get`/`assert false` in otherwise fully-typed driver paths. Fix: typed internal errors.
- **M23** `lsp/compile_helper.ml:70-741`; `cabol_lsp_server.ml:1069-1204` — ~670 lines hand-mirrored Midnight preview JSON vocabulary (sync hazard). Fix: derive from Backend serialization.

PasCard:
- **M24** `product_compile.ml:809,814` — route-preflight token fold `try … with _ -> init` swallows everything; `st @ [tok]` quadratic. Fix: narrow exceptions; cons+rev.
- **M25** `product_compile.ml:3651-3657,3788-3792` — pluc via raw `Sys.command`, no timeout, stderr discarded, while a bounded 20 s runner exists in the same library. Fix: use `Flagship_process`.
- **M26** `v2_teaching.ml:11-19`, `v2_teaching_core.ml:29-37`, `canonical_v2.ml:1122-1130` + `dune:61-70` — `hex_bytes` ×3, inlined to 4 compiled copies. Fix: one helper.
- **M27** `product_compile.ml` (3,842 lines; fixture builders 1569-3510; public CMI `pascard.mli:931-968`) — product route mixed with teaching-fixture library. Fix: split module.
- **M28** `surface_bridge.ml:819-820` — escaping `Failure`/`Invalid_argument` become EOF-pinned `PASC-P5-E010` parse errors. Fix: distinct internal-error code.

AdaBasic:
- **M29** `adabasic_canonical_cli.ml:1195-1197`; `adabasic_main.ml:764-773` — `cost` discards diagnostics and compiles the source twice. Fix: print diagnostics; reuse outcome.
- **M30** `adabasic_main.ml:721,680-684` — eval legacy-refusal exits 2, colliding with the documented reject-verdict code; other commands use 1. Fix: exit 1.
- **M31** `residual_sc_surface.ml` (3,679 lines; 701/607/410-line functions; `ci_equal` ×4). Fix: split per sub-surface.
- **M32** `adabasic.mli:1-5`; `examples/adabasic/README.md:42-73`; `LANGUAGE-READINESS.md:298` — docs still describe the retired legacy PROGRAM route as product. Fix: update.
- **M33** `basic_eval.ml` (952) + `basic_eval_validation.ml` (~871) — test-only oracle shipped in public `cabol.adabasic`; retirement policy D-A not executed for `Basic_signer_runtime`. Fix: move to test support or execute.
- **M34** **[known]** legacy ACCEPT-only fixtures documented. `examples/adabasic/legacy/README.md:13-16`.
- **M35** **[known]** `json_escape` ×6 modules; per-FE smoke/residual copies (ADV-S5/DEBT-SURF1/SURF2). `adabasic/smoke.ml:56-73`; GAPS.md:7566.

Karda:
- **M36** `typed.ml:363-372`; `array_ir.ml:64-111` — parseable-but-unlowerable surface: Scan, Alignment, Generic_each, All/Any reductions, FC03-plan lookup refused (`KARD-E2213` etc.); Sum/`&`/`|`/sha256' do lower. Fix: stop parsing unlowerable forms or mark in docs.
- **M37** `surface.ml:2012-2031,2624-2636` — `canonical_array_staged` global ref + `assert false` read; second global in `compile_stage_probe`. Fix: thread explicitly.
- **M38** `array_core.ml:2853-2928` — pluc via raw `Sys.command`, no timeout, `--arg '%s'` single-quote hazard (currently latent). Fix: `Pluc_process.run_contained`.
- **M39** `karda_tooling.ml:541-641` — third hand-rolled process harness family-wide. Fix: standardize on `Pluc_process`.
- **M40** `karda_tooling.ml:678,693,711-730` — specific failure causes collapsed to one generic message + blanket `with _`. Fix: propagate cause.
- **M41** `narrowing_impl.ml:1885-2147` vs `script_argument_impl.ml:967-1114` — leg-recognition skeleton verbatim-duplicated (family_policy related, not identical). Fix: shared parameterized recogniser.
- **M42** `surface.ml:2704-2773,2925-2952,3000-3066` — MODE-conflict block ×3 + `compile_located`/`_for_output` ~30-line dup. Fix: hoist helper.
- **M43** **[known]** E2216 composition holes (datum-validity legs, threshold+validity). `surface.ml:2439-2453,2548-2562`.

CardaLog:
- **M44** `test_cardalog.ml:2960-2962`; `lode/ARCHITECTURE.md:163` — L5 pluc-cost tests skip unconditionally without pluc; `CABOL_REQUIRE_PLUC` honored only in pascard/adabasic, contradicting ARCHITECTURE.md. Fix: add override (also karda).
- **M45** `fc03_live_cps.ml:62-93`; `fc05_dispatch_cps.ml:237-255`; `relcore.ml:2245-2258` — shell pluc (GNU `timeout` or none, stderr discarded) vs `run_contained` in `cardalog_main.ml`. Fix: standardize.
- **M46** `cardalog_public_private.ml:189-192,246-250` — fragment errors pinned at line 1; `signer_line` discarded. Fix: thread the line.

Midnight / property tests:
- **M47** `backend.ml:32-160` (sha256_hex at 85); `test_midnight.ml:46137-46147` — private SHA-256 duplicate with only circular test coverage while the NIST-tested `Cabol_common.Sha256` is linked. Fix: delegate.
- **M48** `test_generated_properties.ml:373-385,23303-23310` — ~250 temp dirs leaked per default run (no cleanup in 26.8k lines). Fix: `at_exit` cleanup.
- **M49** `backend.ml:4023-4040,14833-14846` — no wall-clock timeout on user-configured official-tool invocations (`Sys.command`, `open_process_in`). Fix: bounded runner.
- **M50** **[partially known]** property harness = fixed 119-scenario catalog, `shrink_limit=0`, no randomness. `test_generated_properties.ml:261-271,2890-2891`. (PBT-H/J tracked.)
- **M51** `backend.mli:573-670,911-972` — fake-tool lifecycle exported from public `cabol.midnight` API. Fix: test-support sublibrary.
- **M52** `test_midnight.ml` (63,813 lines; fake scripts at 3874, 4417) + property harness (625-636) — overlapping monoliths with duplicated fake-tool scripts. Fix: shared constants.
- **M53** `backend.ml:10241-10343` — replay-bundle expansion `with _ -> single … []` silently degrades any exception to single-input. Fix: narrow catch, report others.
- **M54** **[known]** direct-vs-managed ZKIR promotion gate advisory-only. `backend.ml:1474-1476` (GAPS MZK-L).

Cross-cutting:
- **M56** Hex-decode helper ~6 real copies with divergent edge cases (empty input accepted/rejected; odd-length guard placement): `backend/residual_line_dsl.ml:12`, `karda/surface.ml:346`, `cardalog/surface.ml:1496`, `adabasic/surface.ml:2364`, `kernel/plutus_data_cbor.ml:246`. Fix: one canonical decoder in `cabol.common`.
- **M57** `.gitignore` misses `_build_final/`, `_build_iso*/`. Fix: add `_build_*/`.
- **M58** 13 stale files still tracked under `SCRATCH/` despite the ignore rule. Fix: `git rm -r --cached SCRATCH/`.
- **M59** 66 `assert false` in `src/` (transform_expr 20, blaster_spec_internal 14, narrowing_impl 11, …) — failure paths crash without diagnostics. Fix: typed errors on failure-path sites.
- **M60** `Makefile:226-228` — `make test-unit` runs `test/unit`, which has no `(test)` stanza: always green, runs nothing. Fix: retarget or wire.
- **M61** `flagship_envelope.ml` pascard (533 L) vs karda (618 L) drifting fork (diff touches ~1001/1151 lines); smoke fork karda/cardalog. Fix: parameterized shared module.

---

## LOW (62)

Pipeline/tools: **L1** dead parser helpers (`syntax_helper.ml:12-122,184-212`, `error_report.ml:79-103`; sole consumer is a test) · **L2** `sourcemap_viz.ml:292-299,170,487` dead debug block/color map/mappings · **L3** `batch_compile.ml:224,238` Sys_error → "No .cabol files found" · **L4** `common/ast_printer.ml` all-stubs, no consumers (only a findlib link-script reference) · **L5** `lexer.mll:121-126` `*`-comment iff col<20 — formatting is load-bearing; surface in MULTIPLY error text · **L62** validator/type_checker dense `| _ -> ()` warning-pass style (intentional; noted).

CPS/UPLC: **L6** `transform_expr.ml:1886-1889` CondQualified arm unreachable + unmapped `hasCondition` + VString · **L7** 20 guarded `assert false` arms in FUNCTION dispatch (`transform_expr.ml:970-1273,1683,1691`) · **L8** `optimize.ml:719,246` cont rewriting by name, `tail_%d_k` not fresh (latent-only) · **L9** `src/cps/test_cps.ml:22-24` manual smoke binary with cwd-relative path inside library · **L10** dead `ctx.cont` (`transform_context.ml:63`); `build_enhanced_loc_map` exported, unused (`add_locations_enhanced.ml:363-406`) · **L11** `bind_primop` ×5+canonical, `level_to_int` ×2 duplicated · **L12** `redefines_utils.ml:15-30` pic_length `with _ -> 1`, `max nines exes` miscounts mixed PICs · **L13** `transform.ml:3531-3534` unknown static CALL → runtime `TError` · **L14** `optimize.ml:455-459,771-790` eprintf stats from library; `:326` PDiv fold lacks min_int/−1 guard · **L15** `position_tracker.ml:22-101` dead runtime (only types used); dead `add_mapping` reads files · **L16** **[known]** `backend_config.ml:35-40` emit_blueprint/emit_manifest/deterministic_seed unread (38 FE sites set them) · **L17** **[known]** `backend_input.mli:39-47` purpose pass-through · **L18** `family_diagnostic_emit.ml:17-21` empty_stdout branch is `print_string ""` · **L19** `residual_list_rec.ml:49-51` mangled doc comment · **L20** `codegen_textual.ml:13-18` sanitize_name comment overpromises · **L21** `span_tree_enhanced.ml:207` per-span getenv debug lookups (`span_flatten_stack.ml:46-48,85-87` call sites).

LSP/driver: **L22** `lsp_folding.ml:133-139` re-parses doc with AST in hand · **L23** `lsp/README.md:13,15,20` capability table stale both directions · **L24** `driver_d3.ml:177-180` stringly-typed dispositions matched by spelling (`d3_core.ml:752,758,1562-1567`) · **L25** `document_manager.ml:54-80` + `lsp_state.ml:52-76` two parallel symbol stores · **L26** `kernel/purpose_view.ml:30-35` non-Spending views `is_stub=true` (documented; not in GAPS).

PasCard: **L27** `parse_type_meta.ml:56-61` ambient parser refs (lock+reset mitigations verified) · **L28** `host_eval.ml:59` `not` on int = logical (Pascal bitwise divergence, host-only) · **L29** `surface_ast.mli:1-5` header falsely claims unconsumed · **L30** `test_installed_elements_client.ml:70-86` compiles tracked example sources in place (artifacts gitignored; hygiene) · **L31** `parser.mly:2845-2860` legacy LOVELACE_LEQ/REQUIRE_VALUE_LEQ unconditional-accept productions still shipped (fenced) · **L32** 35 `skip_if` sites in test/pascard can go green instead of red (e.g. `test_purpose_leg_truth.ml:662`) · **L33** **[known]** FC05 map-size pin re-pinned 5× in 2 weeks (latest 45709) — `test_recovery_vault_v2.ml:276-311`.

AdaBasic: **L34** `surface.ml:965-972` vacuous `String.index ul 'M'` guard · **L35** `adabasic_contract_cli.ml:1363,1382` `""` fallback for missing map; unreachable `invalid_arg` arms (1435-1436, 583) · **L36** `surface.ml:2483-2510` legacy branch double-parse (now test-only; stale claim at `adabasic_main.ml:672`) · **L37** `basic_types.ml:105-111` failwith on impossible fixture case.

Karda: **L38** `surface.ml:341-344,1968` `let () = ignore raise_parse`; unused test value pins (`test_karda.ml:94,121`) · **L39** `single_route_internal_test.ml` 546 env-gated lines compiled into `cabol.karda` (private module) · **L40** `karda_cli_honesty.ml:170-203` classifier Error arms collapse to Teaching_vector (post-compile-only today) · **L41** `smoke.ml` karda/cardalog near-copies (name strings) · **L42** `array_core.ml:2861-2876` pluc cost via `int_of_string` (uncaught Failure on overflow; provisional model) · **L43** **[known]** open family-qualification census (40/29/11) tempers FC-port vectors (GAPS.md:1-11).

CardaLog: **L44** `cardalog_main.ml:569-575` compile `--flagship` validated-then-ignored (documented GEN-8; plan validates strictly) · **L45** narrowing example exists only under `examples/family/`; line route has none · **L46** `cardalog.ml:5-10` facade aliases not exported by `.mli` (dead) · **L47** `cardalog_tooling.ml:1089` failwith + `let () = exit (main ())` with no top-level handler (`cardalog_main.ml:860`) · **L48** 6 guarded `Error _ -> assert false` refutation matches (`residual_sc_surface.ml:478,712,788,1379`; `residual_sc_narrowing.ml:478`; `cardalog_main.ml:767`) · **L49** `cardalog_main.ml:786-789` `check --family-diagnostic FILE` order-sensitive, undocumented · **L50** legacy refusal code differs by entry: `CLOG-LC2-E-LEGACY` (`tooling.ml:1615-1624`) vs `CLOG-LC2-E-SHAPE` (`tooling.ml:1892-1895`) · **L51** 4 near-identical fc0X cps skeletons + plan-module preludes + 3 line-sniffers · **L52** `test_tooling_cli.ml:244` vacuous `>= 0` assertion · **L53** `cardalog_main.ml:697-740` general-route plan prints only a stamp.

Midnight/property/equivalence: **L54** `test_compiler_properties.ml:119-126` prop_totality discards the exception · **L55** `test_equivalence.ml:44-50` dual-Error counted as agreement (the "aiken not pre-checked" half of the original claim was refuted — see Corrections) · **L56** `string_list_json` ×14 + `unique_strings` ×7 across midnight modules · **L57** `test_generated_properties.ml:26353-26360` run loops exit on first failure.

Repo/process: **L58** dead mutation scripts `scripts/fix_reserved_words.sh`, `scripts/fix_validate_paragraphs.sh` · **L59** `Makefile:12-15` stale `setup` target (`dune init project cabol || true`) · **L60** AGENTS.md:124 "24/24" blurb is a dated-snapshot pointer vs STATE.md:48 "0/24 currently product-closed" · **L61** `test/integration/dune:9-12`, `test/unit/dune:1-4` build-only executables unlabeled (unlike test/lsp).

---

## Adjudication record (division semantics)

Dispute: STATE.md ("Haskell div/mod, floor + sign-of-divisor, matching UPLC")
vs the in-code comment at `eval_reference.ml:212-217` ("ALL FOUR builtins
truncate toward zero"). Verdict:

- **Code is correct**: `divideInteger` → `Z.fdiv` (floor), `modInteger` →
  derived sign-of-divisor remainder, `quotientInteger`/`remainderInteger` →
  `Z.div`/`Z.rem` (truncation, sign-of-dividend) — `eval_reference.ml:622-648`,
  pinned by `test/backend/test_backend.ml:1693-1715` and consistent with
  PlutusTx `coerce (div/quot/rem/mod @Integer)`.
- **STATE.md is correct**; the 212-217 comment is the stale remnant of
  DEBT-ABAS-SUB1 (resolved 2026-08-22). Fix the comment (M62).
- **New critical found during adjudication**: optimizer folds
  `DivideInteger` with `Z.div` → C3 above.

## Corrections log (validation + grounding)

- Severity downgrades: R1-F2 CRITICAL→M1 (narrower impact); R1-F4 HIGH→M3;
  R1-F11 MEDIUM→LOW; R2-F7/F8/F9/F11/F12/F13 MEDIUM→LOW (dead/latent/style);
  R6-F1 HIGH→M29 (deliberate, test-pinned envelope; asymmetry real);
  R8-F2 MEDIUM→L44 (documented intentional); R8-F4 MEDIUM→L45;
  R3-F8/F11/F12/F13 MEDIUM→LOW; R2-F14's `S9(3)V99`→5 example was actually
  correct behavior (S/V occupy no storage).
- Factual corrections: R7-F1 — `&`/`|`, Sum, and sha256' DO lower (only
  Scan/Alignment/Generic_each/All/Any/FC03-lookup are refused); R7-F8 —
  N-of-M alone lowers (only N-of-M+validity is refused); R7-F13 — overflow
  raises, does not return None; R10-F4 — contradiction inverted (STATE.md
  correct, comment stale → M62 + C3); R5-F9 — `.gitignore` already covers
  `*.cmi/*.cmx/*.o`; R6-F5 — affected README range is 42-73; R9-F1/R3-F2 —
  sourcemap goldens ARE diffed in CI; only the main `.uplc` corpus is not;
  R10-F13 — no `src/pascard/smoke.ml` exists (fork is karda/cardalog);
  G-M56 — `src/common/sha256.ml:3` is a hash-to-hex helper, not a decoder copy.
- Refuted sub-claim: `test_equivalence.ml:721-747` DOES verify aiken
  artifacts and pluc exist (L55 keeps only the dual-Error-agreement issue).
- Line drift fixed in grounding: `parser.mly` 1598-1601→1600-1603;
  `add_locations_enhanced.ml` 363-441→363-406; `if_else.desc` 1.0.0 line →23;
  `legacy/README.md` 14-19→13-16; `array_core.ml` cost parse →2861-2876;
  `cardalog_tooling.ml` code sites →1615-1624/1892-1895.

## Build check

`nix develop -c dune build -j1` was run to completion under controller
supervision: it **fails at HEAD** (exit 1) with `Error (warning 50
[unexpected-docstring])` at `test/family/qualification_candidate_bundle.mli`
lines 13-14 and 19 → recorded as **H14** above. This review introduced no
code changes.

## What is done well

- Zero TODO/FIXME/XXX/HACK in `src/`; every "unimplemented" string is a
  deliberate fail-closed audit status with a GAPS row.
- Test corpora assert behavior, not compilation: located diagnostics with
  exact codes/spans, exit-code honesty, artifact-byte pins, determinism
  proofs, accept/reject boundary vectors, anti-theater checks.
- The backend pipeline is disciplined: BE-006 (no artifacts with errors),
  always-on CPS well-formedness validation, source maps re-decoded and
  bounds-checked before release, bounded+EINTR-safe pluc process handling.
- The four frontends are thin dialect adapters over real shared substrate —
  the feared copy-paste fork problem is mostly confined to `smoke.ml`,
  `flagship_envelope.ml`, hex decoders, and per-FE pluc harnesses.
- `family_driver`/`family_evidence` are genuinely defensive systems code
  (no-follow opens, identity re-verification, staging+renameat, fsync
  discipline, fault-injection test hooks).
- Optimizer soundness engineering in both CPS and UPLC is unusually careful
  (capture guards, strictness analysis, overflow-guarded folding, Z-combinator
  eta-protection) — which is exactly why C3 stands out as the exception.

## Recommended order of attack

0. H14 — unbreak the devshell build (two doc comments); everything else
   assumes a compiling tree.
1. C3 (one-line `Z.fdiv` fix + negative-operand fold pins) and C2 (one-line
   fresh-var fix) — smallest diffs, highest semantic stakes.
2. H1–H4 (REDEFINES offset, SET-88/dynamic-CALL VByteString, PERFORM
   threading) + tests that execute the lowered code, not just its structure.
3. C1 (preprocessor error propagation) — restores the entire COPY error UX.
4. Gate wiring: H6 (golden corpus), H9 (family_driver suites), H10 (CI
   census/parity/identity) — cheap, prevents silent rot.
5. Diagnostics-laundering class (M28, M40, M46, M55, M53) — one sweep.
6. Dead-code/dedup sweep (M13-M18, M20, M26, M56, M61, L-block) — mechanical.
7. Doc-rot fixes (M32, M4, L23, L29, L60, M62's comment half).
