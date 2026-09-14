# Defect & Action Checklist — 2026-09-12 full review

Consolidated, actionable checklist merging every defect and design action from:

1. **Implementation review** — `REPORT.md` in this directory (139 findings: 3 CRITICAL,
   12 HIGH, 62 MEDIUM, 62 LOW; all validated and source-grounded; report IDs reused
   verbatim below).
2. **Language-idiomaticity review** —
   `lode/critical-review/language-idiomaticity-review-2026-09-12/REPORT.html`
   (runtime-verified surface defects + 20 adjudicated design actions, IDs prefixed
   `RT-` / `LD-` / `FAM-` here).

Conventions: `- [ ]` open, `- [x]` done. Each item names its anchor(s) and the fix
direction. IDs are stable across the reports, this checklist, and the verification
logs. When work starts, triage the affected items into `lode/GAPS.md` per repo
convention and tick them here; record landings in the commit messages.

> **Execution campaign:** the /goal prompt and full program for fixing these items
> (per-language worker subagents, separate validation/verification/regression
> phases, and the mandatory `+`/`−`/`R` test law) is
> [`lode/GOAL-DEFECT-REMEDIATION-2026-09-12.md`](../../GOAL-DEFECT-REMEDIATION-2026-09-12.md).

Counts: 4 P0 · 12 HIGH · 63 MEDIUM · 62 LOW · 22 language-design actions ·
7 runtime-verified surface defects (some overlap with the above; cross-referenced).

---

## P0 — fix first (build + criticals)

- [x] **H14** Dev-profile build broken at HEAD: warning 50 (ambiguous docstring) is an
  error at `test/family/qualification_candidate_bundle.mli:13-14` and `:19`;
  `nix develop -c dune build -j1` fails (reproduced). Fix: downgrade the two comments
  to `(* … *)` or reposition; re-run devshell build.
- [x] **C1** Preprocessor swallows COPY/REPLACE expansion exceptions as
  `* COPY expansion failed:` comment text (col 0 → lexer comment), so
  `cabol preprocess` exits 0 and the dedicated `CopyFileNotFound`/`CircularCopy`
  handlers are dead. Anchors: `src/preprocessor/preprocessor.ml:264-269,534-538`;
  dead handlers `:568-580`, `src/parser/parse.ml:244-253`, `src/cabol.ml:402-414`.
  Fix: raise a typed `Preprocessor_error` instead of embedding comment text.
- [x] **C2** CPS numeric REDEFINES emits a dangling free variable (`fresh_var
  "mod_result"` called twice: binder ≠ use) → backend BE-CPS-WF hard-fails any
  REDEFINES with offset 0 and length < 8. Anchor: `src/cps/transform_expr.ml:133-135`.
  Fix: bind once, reuse (`let v = fresh_var "mod_result" in`).
- [x] **C3** UPLC optimizer constant-folds `divideInteger` with truncating `Z.div`
  while the chain (correctly, per Plutus `div`) uses floor `Z.fdiv` → O≥1 compiles
  disagree with O0 on negative/mixed-sign constant operands. Anchor:
  `src/uplc/optimize.ml:417-419`. Fix: `Z.fdiv a b` + negative-operand fold pins
  (`test/backend/test_constant_provenance.ml` covers only 6/2 and div-by-zero).

## HIGH (12)

- [x] **H1** REDEFINES relative offset = base length, not 0 → full-width REDEFINES
  extracts `n/10^8` (silently wrong digits). `src/cps/redefines_utils.ml:71-76,115`.
  Fix: stamp redefining entries at the base field's offset.
- [x] **H2** `SET <88> TO TRUE` writes `VString`; condition reader matches only
  `VInt`/`VByteString` → guaranteed runtime fault. `src/cps/transform.ml:2439-2441`
  vs `src/cps/transform_expr.ml:1798-1806`. Fix: emit `VByteString`/`VInt` per reader.
- [x] **H3** Dynamic CALL dispatch compares a bytestring target via
  `PEqualsByteString` against `VString` (UPLC `String`) → every dispatch faults;
  GAP-M8 cannot work end-to-end. `src/cps/transform.ml:3547-3548`. Fix:
  `VByteString` literal (finish the VByteString-everywhere purge).
- [x] **H4** `PERFORM UNTIL` mutation threading misses EVALUATE/SEARCH/SET/STRING/
  INSPECT bodies (`| _ -> acc`) → updates lost per iteration, non-termination
  possible. `src/cps/transform_perform.ml:189-210,416`. Fix: recurse through those
  containers in `collect_body_mutations`.
- [x] **H5** Seven UPLC builtins unreachable from any CABOL surface (AppendString,
  EqualsString, EncodeUtf8, DecodeUtf8, ChooseData, ChooseUnit, MkNilPairData) —
  violates the "expose every builtin" rule. `src/uplc/uplc_ast.ml:112-148`;
  `src/cps/cps_ast.ml:43-46`; `src/uplc/codegen_textual.ml:109-195`. Fix: add
  primops/CALL names or document the carve-out.
- [x] **H6** The 114-file `test/golden/*.uplc` corpus is never recompiled+diffed in
  any gate; `scripts/regression_test.sh` referenced only by USAGE.md; only the 7
  sourcemap goldens are wired. Fix: Makefile/CI/dune diff gate over the corpus.
- [x] **H7** LSP `textDocument/references` returns dummy-loc junk (URI `""`, LSP
  line −1) for most occurrences while the capability is advertised and README says
  DONE. `src/lsp/lsp_utils.ml:91`; `src/lsp/lsp_protocol.ml:14`;
  `src/lsp/cabol_lsp_server.ml:370`. Fix: stop advertising or thread real locations.
- [x] **H8** `analyze_document` outer `with _ -> (None, [])` wipes all diagnostics
  (incl. earlier stages) on any internal exception; inner `type_diags … with _ -> []`
  same class. `src/lsp/diagnostics.ml:183-187,221`. Fix: per-stage catch, keep
  accumulated diagnostics, internal-error diagnostic on unexpected exn.
- [x] **H9** family_driver D1/D2/D3 OUnit suites have no `(test)` stanzas → never run
  in `dune runtest`; manual Makefile targets only; absent from CI.
  `test/family_driver/dune:16-37`; `Makefile:264-288`. Fix: `(test)` stanzas or CI.
- [x] **H10** CI never runs the `make test` census/parity/identity gates
  (test-family-contract-coverage-audit, test-language-sample-parity-audit,
  test-family-native-identity); `test-equivalence` and `bench-check` are
  `continue-on-error: true`. `.github/workflows/ci.yml:22-52`; `Makefile:28-46`.
- [x] **H11** [known] Official .zkir serializer unimplemented, fail-closed — tracked
  in GAPS MZK rows; listed for completeness, no action here.
  `src/midnight/direct_zkir_emit.ml:12049-12051`; `src/midnight/backend.ml:239-242`.
- [x] **H12** Golden sourcemap fixture coverage is only 7 files (folded into H6
  wiring work). `test/backend/dune:16-23`.

## MEDIUM (63)

### Core pipeline, validation, CLI
- [x] **M1** `type_checker.ml:76-80` — `if subordinates <> [] then Group else Group`
  contradicts comment; PIC-less elementary items misclassified. Fix: `Alphanumeric`.
- [x] **M2** `validator.ml:60-113,490-492` — DATA001-008 never recurse into nested
  05/10 entries. Fix: drive via `iter_data_entry`.
- [x] **M3** `--parallel` parsed+advertised, never read. `src/cli_args.ml:191-192`;
  `src/batch_compile.ml:207-299`. Fix: remove or implement.
- [x] **M4** `type_checker.ml:6-8` header says warnings-only; `require_type_safe`
  exits 1 on compile/run/blueprint/cps. Fix: correct the comment.
- [x] **M5** `validator.ml:130-184` — `validate_statement` catch-all skips STMT
  checks inside EVALUATE/PERFORM-MAP/etc. Fix: recurse like `iter_statement`.
- [x] **M6** `Filename.chop_extension` crashes on extension-less input.
  `src/cli_args.ml:313`; also `src/cabol.ml:332`. Fix: `chop_extension_or_identity`.
- [x] **M7** Lexer/checker module-global state; `type_checker.warnings` outside the
  parse lock. `src/parser/lexer.mll:18-71,545-557`; `src/validation/type_checker.ml:153,255`.
  Fix: per-parse context record.
- [x] **M8** ~41 grammar `failwith`s → uncoded diagnostics at lookahead positions.
  `src/parser/parser.mly:22-23,360`; `src/parser/parse.ml:41-58,100,174-176`. Fix:
  located typed errors.
- [x] **M9** Plain-string preprocessor pipeline duplicated alongside located pipeline
  (5 function pairs, both live). `src/preprocessor/preprocessor.ml:90-283` vs
  `427-552`. Fix: derive or delete.
- [x] **M10** `cabol.ml:156-238` vs `src/batch_compile.ml:5-71` — byte-identical CLI
  helpers already diverging. Fix: shared `Cli_support`.
- [x] **M55** COPY REPLACING/SUPPRESSING clause parse failures silently degrade
  (`with _ -> clause`; `Not_found -> (None,None)`). `preprocessor.ml:130-143,149-162,167`.
  Fix: raise located error.
- [x] **M62** `eval_reference.ml:212-217` stale "ALL FOUR truncate" comment (code is
  correct floor div/mod); `basic_eval.mli:81-82` says `Z.div`, code uses `Z.fdiv`.
  Fix: rewrite both comments.

### CPS / UPLC
- [x] **M11** O3 dead-binding drop treats only `TError` as effect; drops unused
  fallible-primop RHS. `src/cps/optimize.ml:687-705`. Fix: may-fail primops are effects.
- [x] **M12** `test/sourcemaps/` stale orphan (self-references `test_sourcemaps/`,
  UPLC 1.0.0). Fix: regenerate or delete.
- [x] **M13** UPLC optimize multi-use inlining duplicates lambda binder uniques →
  latent post-opt `BE-UPLC-STRUCT` failure. `src/uplc/optimize.ml:280-310`. Fix:
  alpha-freshen spliced copies.
- [x] **M14** `Source_map_v3_writer.generate` drops `input_file`; `Not_found -> 0`
  misattributes sources; unused `mappings_to_segments` hardcodes idx 0.
  `src/uplc/source_map_v3_writer.ml:108-110,209-210,230`. Fix: thread input_file; fail
  on unknown source.
- [x] **M15** `span_final_complete.ml` re-implements `Uplc_pp`, hardcodes
  `(program 1.1.0` (`:256-470,494`). Fix: derive from `Uplc_pp`/`prog.version`.
- [x] **M16** structural_validator dead machinery (Scott check always `[]`; issue
  constructors never built; `IfThenElse` case unmatchable). `:166-188,258-273,299-306`.
  Fix: delete or implement.

### LSP & platform
- [x] **M17** LSP always-on debug logger; unbounded `~/.cabol-lsp.log`; advertised
  `CABOL_LSP_LOG` knob read by no code. `src/lsp/lsp_logger.ml:2-36`;
  `cabol_lsp_server.ml:674`; README:85-88. Fix: wire knob, default off, rotate.
- [x] **M18** ~300 lines dead LSP capability/protocol machinery; server never
  consults client capabilities. `lsp_state.ml:40-88,120-153`; `lsp_protocol.ml:36-92`;
  `cabol_lsp_server.ml:343,363-388,410`. Fix: delete or consult.
- [x] **M19** didChange applies only the first change; `\n`-only offsets (latent,
  Full sync advertised). `src/lsp/document_manager.ml:6-46`. Fix: full change list or
  reject incremental sync.
- [x] **M20** driver_d1/d2/d3_core triplicated infra, already drifting.
  `driver_d1_core.ml:63-79`; `driver_d2_core.ml:163-256`; `driver_d3_core.ml:125-233`.
  Fix: shared functor.
- [x] **M21** 235-line hover handler; subordinate-items renderer duplicated
  (544-565 vs 627-648); full hover JSON logged per call. `cabol_lsp_server.ml:447-681`.
- [x] **M22** `Option.get`/`assert false` in otherwise-typed driver paths.
  `driver_d1.ml:116-118`; `driver_d1_core.ml:547,884,1076-1078`; `driver_d3_core.ml:232-233,508-511`.
  Fix: typed internal errors.
- [x] **M23** LSP compile_helper hand-mirrors ~670 lines of Midnight preview JSON
  vocabulary. `src/lsp/compile_helper.ml:70-741`; `cabol_lsp_server.ml:1069-1204`.
  Fix: derive from Backend serialization.

### PasCard
- [x] **M24** Route-preflight token fold `try … with _ -> init` swallows everything;
  `st @ [tok]` quadratic. `src/pascard/product_compile.ml:809,814`.
- [x] **M25** pluc cost/flat via raw `Sys.command`, no timeout, duplicates cost
  parser (bounded runner exists in same library). `product_compile.ml:3651-3657,3788-3792`.
  Fix: use `Flagship_process`.
- [x] **M26** `hex_bytes` ×3 + dune preprocess inlining → 4 compiled copies.
  `v2_teaching.ml:11-19`; `v2_teaching_core.ml:29-37`; `canonical_v2.ml:1122-1130`;
  `src/pascard/dune:61-70`.
- [x] **M27** `product_compile.ml` 3,842-line monolith; ~1,500 lines of fixture
  builders in the public CMI (`pascard.mli:931-968`). Fix: split fixtures out.
- [x] **M28** `surface_bridge.ml:819-820` — escaping `Failure`/`Invalid_argument`
  become EOF-pinned `PASC-P5-E010` parse errors. Fix: distinct internal-error code.

### AdaBasic
- [x] **M29** `adabasic cost` discards diagnostics and compiles the source twice.
  `adabasic_canonical_cli.ml:1195-1197`; `adabasic_main.ml:764-773`.
- [x] **M30** `adabasic eval` legacy-refusal exits 2 (= documented reject verdict);
  other commands use 1. `adabasic_main.ml:721,680-684`. (Runtime-verified: A6.)
- [x] **M31** `residual_sc_surface.ml` 3,679 lines; 701/607/410-line functions;
  `ci_equal` ×4. Fix: split per sub-surface.
- [x] **M32** Doc rot: `adabasic.mli:1-5` "prototype"; `examples/adabasic/README.md:42-73`
  retired-grammar cheat-sheet; `LANGUAGE-READINESS.md:298` says legacy route is
  product. Fix: update all three.
- [x] **M33** `Basic_eval`/`Basic_eval_validation` (~1.8k LOC) ship public but are
  test-only; retirement policy D-A not executed for `Basic_signer_runtime`.
  Fix: move to test support or execute.
- [x] **MENV** `compatibility_check_envelope` rewrites precise `ABAS-E*` codes to
  generic `ABAS-CHECK` on compile/eval while `contract compile`/`check` keep exact
  codes (runtime-verified: A15 shows `[ABAS-E2101]` surviving only inside message
  text). `adabasic_canonical_cli.ml:1136-1155`; `adabasic_main.ml:362-368`. Fix:
  retire the envelope or apply uniformly. [impl R6-F1, validator MEDIUM]

### Karda
- [x] **M36** Parseable-but-unlowerable surface: Scan, Alignment, Generic_each,
  All/Any reductions, FC03-plan lookup refused (`KARD-E2213` etc.); Sum/`&`/`|`/
  sha256' do lower. `src/karda/typed.ml:363-372`; `src/karda/array_ir.ml:64-111`.
  Fix: stop parsing unlowerable forms or mark in docs.
- [x] **M37** `canonical_array_staged` global ref + `assert false` read; second
  global in `compile_stage_probe`. `src/karda/surface.ml:2012-2031,2624-2636`. Fix:
  thread explicitly.
- [x] **M38** Karda cost pluc via raw `Sys.command`, no timeout, `--arg '%s'` quoting
  hazard (latent). `src/karda/array_core.ml:2853-2928`. Fix: `Pluc_process.run_contained`.
- [x] **M39** Three process/pluc harnesses family-wide. `src/karda/karda_tooling.ml:541-641`.
  Fix: standardize on `Pluc_process`.
- [x] **M40** karda_tooling collapses flat validator/serializer failure causes to one
  generic message + blanket `with _`. `karda_tooling.ml:678,693,711-730`. Fix:
  propagate cause.
- [x] **M41** Leg-recognition skeleton duplicated narrowing_impl/script_argument_impl
  (family_policy related). `narrowing_impl.ml:1885-2147`; `script_argument_impl.ml:967-1114`.
  Fix: shared parameterised recogniser.
- [x] **M42** Karda MODE-conflict block ×3 + `compile_located`/`_for_output` dup.
  `surface.ml:2704-2773,2925-2952,3000-3066`. Fix: hoist helper.
- [x] **M43** [known] E2216 composition holes (datum-validity, threshold+validity).
  `surface.ml:2439-2453,2548-2562`.

### CardaLog
- [x] **M44** L5 pluc-cost tests skip unconditionally without pluc;
  `CABOL_REQUIRE_PLUC` honored only in pascard/adabasic (not cardalog/karda) despite
  ARCHITECTURE.md claim. `test/cardalog/test_cardalog.ml:2960-2962`. Fix: add override
  in cardalog + karda; align the doc.
- [x] **M45** fc03/fc05/relcore shell pluc (GNU `timeout` or none; stderr discarded)
  vs `run_contained` in cardalog_main. `fc03_live_cps.ml:62-93`; `relcore.ml:2245-2258`.
  Fix: standardize.
- [x] **M46** Line-route fragment errors pinned at line 1; `signer_line` discarded.
  `cardalog_public_private.ml:189-192,246-250`. Fix: thread the line.

### Midnight / property tests
- [x] **M47** Midnight backend private SHA-256 duplicate; only circular test
  coverage. `backend.ml:32-160`; `test/test_midnight.ml:46137-46147`. Fix: delegate to
  `Cabol_common.Sha256`.
- [x] **M48** Property harness leaks ~250 temp dirs/run (no cleanup in 26.8k lines).
  `test/property/test_generated_properties.ml:373-385,23303-23310`. Fix: `at_exit`.
- [x] **M49** No wall-clock timeout on user-configured official-tool invocations.
  `backend.ml:4023-4040,14833-14846`. Fix: bounded runner.
- [x] **M50** [partially known] Property harness = fixed 119-scenario catalog,
  shrink disabled (PBT-H/J tracked). `test_generated_properties.ml:261-271,2890-2891`.
- [x] **M51** Fake-tool lifecycle exported from public `cabol.midnight` API.
  `backend.mli:573-670,911-972`. Fix: test-support sublibrary.
- [x] **M52** Two overlapping Midnight test monoliths; fake scripts re-defined
  (test_midnight.ml 63,813 lines; scripts at :3874,:4417; property harness :625-636).
- [x] **M53** `official_replay_input_expansion` `with _ -> single … []` silently
  degrades any exception. `backend.ml:10241-10343`. Fix: narrow catch, report others.
- [x] **M54** [known] Direct-vs-managed ZKIR promotion gate advisory-only.
  `backend.ml:1474-1476` (GAPS MZK-L).

### Cross-cutting
- [x] **M56** Hex-decode helper ~6 real copies with divergent empty/odd-length edge
  cases. `backend/residual_line_dsl.ml:12`; `karda/surface.ml:346`;
  `cardalog/surface.ml:1496`; `adabasic/surface.ml:2364`; `kernel/plutus_data_cbor.ml:246`.
  Fix: one canonical decoder in `cabol.common`.
- [x] **M57** `.gitignore` misses `_build_final/`, `_build_iso*/`. Fix: `_build_*/`.
- [x] **M58** 13 stale tracked files under `SCRATCH/` despite ignore rule. Fix:
  `git rm -r --cached SCRATCH/`.
- [x] **M59** 66 `assert false` in `src/` (transform_expr 20, blaster_spec_internal 14,
  narrowing_impl 11, …). Fix: typed errors on failure-path sites.
- [x] **M60** `make test-unit` runs `test/unit` (no `(test)` stanza) — always green,
  runs nothing. `Makefile:226-228`; `test/unit/dune:1-4`. Fix: retarget or wire.
- [x] **M61** `flagship_envelope.ml` pascard(533L)/karda(618L) drifting fork; smoke
  fork karda/cardalog. Fix: parameterised shared module. Landed as
  `Cabol_backend.Flagship_envelope_core` + both lane facades (mli
  byte-identical); Karda's lenient smap decode kept lane-side as a recorded
  divergence (REMEDIATION-LOG M61); smoke fork verified deliberate, cardalog
  out of PAS/KAR scope.

## LOW (62)

Pipeline/tools: **L1** dead parser helpers (`syntax_helper.ml:12-122,184-212`;
`error_report.ml:79-103`) · **L2** `sourcemap_viz.ml:292-299,170,487` dead debug
block/color map · **L3** `batch_compile.ml:224,238` Sys_error → "No .cabol files
found" · **L4** `common/ast_printer.ml` all-stubs, no consumers · **L5** lexer
`*`-comment col<20 rule should be surfaced in MULTIPLY error text · **L62**
validator/type_checker `| _ -> ()` style (noted).

CPS/UPLC: **L6** `transform_expr.ml:1886-1889` unreachable CondQualified arm ·
**L7** 20 guarded `assert false` in FUNCTION dispatch (`:970-1273,1683,1691`) ·
**L8** `optimize.ml:719,246` cont rewrite by name, non-fresh `tail_%d_k` (latent) ·
**L9** `src/cps/test_cps.ml` manual smoke binary with cwd-relative path · **L10**
dead `ctx.cont` (`transform_context.ml:63`); `build_enhanced_loc_map` unused
(`add_locations_enhanced.ml:363-406`) · **L11** `bind_primop` ×6, `level_to_int` ×2 ·
**L12** `redefines_utils.ml:15-30` pic_length `with _ -> 1`, max(nines,exes) ·
**L13** `transform.ml:3531-3534` unknown static CALL → runtime `TError` · **L14**
`optimize.ml` eprintf stats; PDiv fold lacks min_int/−1 guard (`:326,455-459,771-790`) ·
**L15** `position_tracker.ml:22-101` dead runtime · **L16** [known] unread
backend_config fields (38 sites set them) · **L17** [known] `Backend_input.purpose`
pass-through · **L18** `family_diagnostic_emit.ml:17-21` no-op branch · **L19**
`residual_list_rec.ml:49-51` mangled comment · **L20** `codegen_textual.ml:13-18`
sanitize_name comment overpromises · **L21** per-span getenv debug lookups
(`span_tree_enhanced.ml:207`).

LSP/driver: **L22** `lsp_folding.ml:133-139` re-parses doc with AST in hand ·
**L23** `lsp/README.md:13,15,20` capability table stale · **L24** `driver_d3.ml:177-180`
stringly-typed dispositions · **L25** two parallel LSP symbol stores · **L26**
kernel non-Spending purpose views `is_stub=true` (documented; not in GAPS).

PasCard: **L27** ambient parser refs (lock+reset verified) · **L28** `host_eval.ml:59`
`not`-on-int divergence (host-only) · **L29** `surface_ast.mli:1-5` header falsely
claims unconsumed · **L30** client tests compile in `examples/pascard/` in place ·
**L31** legacy LOVELACE_LEQ/REQUIRE_VALUE_LEQ unconditional-accept productions
shipped (fenced) · **L32** 35 `skip_if` sites can go green instead of red ·
**L33** [known] FC05 map-size pin churn (latest 45709).

AdaBasic: **L34** `surface.ml:965-972` vacuous `String.index 'M'` guard · **L35**
`adabasic_contract_cli.ml:1363,1382` `""` fallback for missing map; unreachable
`invalid_arg` arms · **L36** `surface.ml:2483-2510` legacy double-parse (test-only
now; stale claim at `adabasic_main.ml:672`) · **L37** `basic_types.ml:105-111`
failwith on impossible fixture case.

Karda: **L38** `let () = ignore raise_parse` (`surface.ml:341-344,1968`); unused test
value pins · **L39** 546-line env-gated self-test compiled into `cabol.karda` ·
**L40** `karda_cli_honesty.ml:170-203` classifier Error arms collapse to
Teaching_vector · **L41** `smoke.ml` karda/cardalog near-copies · **L42**
`array_core.ml:2861-2876` pluc cost via `int_of_string` (uncaught Failure on
overflow) · **L43** [known] open family-qualification census tempers FC-port vectors.

CardaLog: **L44** compile `--flagship` validated-then-ignored (documented GEN-8;
warn when ignored) · **L45** line route has no compiled example · **L46** `cardalog.ml:5-10`
facade aliases not exported · **L47** `cardalog_tooling.ml:1089` failwith + no
top-level handler (`cardalog_main.ml:860`) · **L48** 6 guarded `Error _ -> assert
false` refutation matches · **L49** `check --family-diagnostic FILE` order-sensitive,
undocumented · **L50** legacy refusal code differs by entry (`CLOG-LC2-E-LEGACY` vs
`-E-SHAPE`; `tooling.ml:1615-1624,1892-1895`) · **L51** 4 near-identical fc0X cps
skeletons + plan preludes + 3 line-sniffers · **L52** `test_tooling_cli.ml:244`
vacuous `>= 0` assertion · **L53** general-route plan prints only a stamp.

Midnight/property/equivalence: **L54** `test_compiler_properties.ml:119-126`
prop_totality discards the exception · **L55** `test_equivalence.ml:44-50` dual-Error
counted as agreement (aiken pre-check claim was refuted — prerequisites DO verify) ·
**L56** `string_list_json` ×14 + `unique_strings` ×7 across midnight modules ·
**L57** property run loops exit on first failure (`:26353-26360`).

Repo/process: **L58** dead mutation scripts `scripts/fix_reserved_words.sh`,
`scripts/fix_validate_paragraphs.sh` · **L59** stale `make setup` target
(`Makefile:12-15`) · **L60** AGENTS.md "24/24" dated blurb vs STATE.md 0/24 ·
**L61** unlabeled build-only executables (`test/integration/dune:9-12`;
`test/unit/dune:1-4`).

### Phase 4 VALIDATION verdicts (2026-09-13)

- **CAR lane**: 19/19 VALID (independent auditor; live-source test
  evidence for the E2772 addendum; no weakened assertions).
- **ABA lane**: 17/17 VALID (exhaustive removed-assertion diff
  accounted for; only skip is the honest M29 pluc gate).
- **PAS lane**: ALL VALID (one tally nit fixed: L32 is 21 hardened /
  14 justified).
- **KAR lane**: PASS with repairs — all applied controller-side
  (fafdc9b31): M56 hex switch executed, L38 dead pins removed.
  M36: controller ACCEPTS 3-of-5 per-form reg coverage (scan,
  boolean-reduction, lookup have reg_M36_* carriers; alignment and
  generic-each are covered by the named negative tests in test_kar_m36
  without the reg_ prefix) — recorded as accepted coverage, not a gap.
  RT-K2 doc blemishes (stale header paragraph) noted, non-blocking.
- **Substrate validator**: in flight.

### LOW remediation dispositions — fourth pass (2026-09-13, late)

- **L9** [x] resolved — test_cps smoke default path is workspace-rooted (works from any cwd); build-level.
- **L13** [x] b01cd99ab — unknown static CALL refuses at compile with typed located InvalidCallUsage instead of a runtime TError artifact; goldens 96/96.
- **L21** [x] resolved — span_tree_enhanced resolves CABOL_DEBUG_SOURCEMAP once at module init instead of per call; build-level.
- **L24** [x] verified-adequate — the stringly layer exists only at the serialization boundary (Driver_d3 renders the typed Driver_d2 variants via an exhaustive match); typed variants are the internal currency, so no untyped dispositions flow internally. No code change needed; build-level.
- **L26** [x] GAPS note added (kernel non-Spending purpose views report is_stub=true — documented behavior, tracked for the purpose-completeness roadmap item).
- **L7** [x] CLOSED by M59 (c2303a46e) — all 20 guarded FUNCTION-dispatch asserts converted to typed `Transform_error.Internal_invariant` with the FUNCTION named.
- **L16/L17** [x] verified-known — both are documented pass-throughs (unread backend_config fields; Backend_input.purpose), tracked in their GAPS rows. R: n/a (known).
- **L25** deferred→tracked: two parallel LSP symbol stores dedup is bundled with the LSP work that M18 started; recorded as tracked cleanup, not forgotten.
- **L62** [x] verified-n/a — the `| _ -> ()` note is a style observation in validator/type_checker where the catches are deliberate; no action. R: n/a (style).

### LOW remediation dispositions — third pass (2026-09-13, late)

- **L54** [x] b321ff7cd — totality violations name the corpus file + exception on stderr before failing.
- **L55** [x] b321ff7cd — dual-Error agrees only on identical messages. Immediate honest consequence, recorded not re-hidden: two vesting property scenarios surface as real CABOL/Aiken disagreements (previously collapsed); the equivalence gate remains CI-advisory per its documented caveat.
- **M48** [x] e7c9cfd4d / **M53** [x] e7c9cfd4d / **M49** [x] 5b0c0ab0d — see HIGH/MEDIUM rows above.
- **L56** deferred→GAPS-eligible: string_list_json ×14 + unique_strings ×7 dedup spans the midnight modules being reorganized by M51/M52; dedup lands with that reorganization (tracked).
- **L57** deferred→GAPS-eligible: property run loops exiting on first failure — bounded follow-up with the M51/M52 test-lib work (tracked).

### LOW remediation dispositions — controller substrate (2026-09-13, second pass)

- **L3** [x] 639d07ecd — batch distinguishes a missing path (names it) from an existing path without .cabol files, and no longer dies on the uncaught Sys_error from Sys.is_directory. +both messages through the real CLI (reg_M6_L3_cli_edges).
- **L6** [x] 91a3dbd0b — verified-unreachable CondQualified arm retained for match exhaustiveness with the analysis recorded in-code; build-level assertion.
- **L10** [x] 91a3dbd0b — dead context cont field removed from type/mli/construction site; build-level; full @runtest green.

### LOW remediation dispositions — Karda lane (2026-09-13)

- **L38** [x] 1c0838316 — dead `ignore raise_parse` effect removed; build-level (warning-clean).
- **L39** [x] 712fd1707 — 546-line self-test out of cabol.karda (private CMIs de-installed, verified by clean @install scan); now a plain lane member running all ten checks unconditionally. Mechanism deviation accepted: dune forbids installed→non-installed deps, so the lane used the PAS -I private-objs precedent instead of a support library; obsolete -linkall handshake exe dissolved, assertion carried verbatim. 66/66 green.
- **L40** [x] 1b512ef1f — distinct Unsupported verdict; collapse gone; reg within rt_ld_k.
- **L41** [x] 444fee4f2 — sync note for the accepted near-copy. R: n/a (doc).
- **L42** [x] adf227103 — typed no-match contract; reg_L42_overflow_digit_run.
- **L43** [x] verified current — matches the GAPS census exactly. R: n/a (known).

## Language-design actions (2026-09-13)

PasCard (branch family/pascard-defects, merged):
- **L27** [x] dff403270 — parse-lock invariant documented; ordering-independence pinned (reg_L27).
- **L28** [x] bd402bdb7 — host/chain folds verified already identical; documented + pinned (reg_L28).
- **L29** [x] 4e4a43c62 — header names real consumers. R: n/a (doc).
- **L30** [x] ba0ff208f+86c0ab8d6 — client probes compile temp-dir copies; clean-tree pin (reg_L30).
- **L31** [x] 7a3c8fbfb — in-code fence invariant + product-route retire refusal; two-sided fence test (reg_L31). parser.mly is verbatim-copied into the sealed legacy lib, so productions are not deletable there.
- **L32** [x] 2409d55df — 35 skips audited: 21 hardened, 14 justified (install/pluc gates with escape) — tally corrected per the Phase 4 validator's count; reg_L32.
- **L33** [x] no change — R: n/a (known, pinned at 45709).

AdaBasic (branch family/adabasic-defects, merged):
- **L34** [x] 62c19f2c1 — guard tests what it claims; reg_L34.
- **L35** [x] 710532bb1 — honest map fallback, typed refusal; reg_L35.
- **L36** [x] 677a6bf9e — legacy double-parse removed; R: n/a (dead code) + reg_L36.
- **L37** [x] 5c287f678 — fixture table total by construction; reg_L37.

CardaLog (branch family/cardalog-defects, merging after addenda):
- **L44** [x] f7479fb66 — --flagship ignore is loud; reg_L44.
- **L45** [x] 7f6b3ba8c — line-route example added + wired; reg_L45.
- **L46** [x] 1fed6abdd — facade aliases exported; reg_L46.
- **L47** [x] 439959bcb — typed Manifest_internal_error + CLOG-E-INTERNAL; reg_L47.
- **L48** [x] 4b3973553 — typed Internal_invariant with payload; reg_L48.
- **L49** [x] ba5aae520 — --family-diagnostic order-insensitive + documented; reg_L49.
- **L50** [x] bb972aa34 — one legacy refusal code class; reg_L50.
- **L51** [x] 7474561e9 — Fc_live_common shared skeleton; parity pins reg_L51.
- **L52** [x] 9dae519e4 — exact counts replace vacuous >=0.
- **L53** [x] ad39c673d — plan renders what compile lowers (LD-D2 bounded); fabricated bounds.signatories omitted; reg_L53.

## Language-design actions (controller Phase 7, 2026-09-13)

- **L1** [x] dd427af0d — dead syntax_helper functions removed; get_error_help verified LIVE (test consumer) and kept.
- **L4** [x] dd427af0d — stub ast_printer removed; build-level assertion (no consumers).
- **L15** [x] 71a78627d — dead Position_tracker runtime removed, types kept; test_source_map_v3 40/40.
- **L18** [x] 2ba9add8f — no-op empty-print branch removed (build-level).
- **L19** [x] 2ba9add8f — mangled comment unglued (build-level).
- **L20** [x] 2ba9add8f — sanitize_name comment corrected (build-level).
- **L23** [x] 59e15020c — lsp/README capability table reflects H7/H8 reality.
- **L58** [x] 639d07ecd — dead mutation scripts removed.
- **L59** [x] 639d07ecd — stale setup target replaced with honest instructions.
- **L60** [x] 59e15020c — AGENTS.md 24/24 blurb marked historical (STATE.md 0/24 authoritative).
- **L2** [x] verified-n/a — the flagged debug/color block does not exist in current cps_pp.ml (166 lines); stale anchors.
- **M3** [x→DEFERRED] moved to GAPS.md (2026-09-13 substrate deferral section): removal/implement decision is a CLI-surface change or performance work — both outside campaign scope. Explicit deferral, not silently dropped.

## Language-design actions (adjudicated 2026-09-12)

### Family-level
- [x→DEFERRED] **FAM-1** Adopt a hard one-canonical-surface rule per language; promote the
  auxiliary surfaces' good ideas into the canonical surface (Karda purpose-from-type
  + constr-casing; AdaBasic ledger paths + thresholds; PasCard subranges; CardaLog
  narrowing clause); keep route ownership only as migration telemetry.
  [synthesis; LD-K2, LD-A3, LD-P2/P4, LD-D1]
- [x→DEFERRED] **FAM-2** Shared identity-literal discipline: a validated `pkh("hex")`
  constructor everywhere; free identifiers/atoms never denote key hashes. Closes
  PasCard bare-identifier PKHs, CardaLog teaching atoms, and the teaching-atom
  examples across Karda/AdaBasic. [LD-P3, LD-D4]

### CABOL
- [x→DEFERRED] **LD-C1** Column cliff: statement-anchored level/comment recognition + loud
  diagnostic when the fixed-form reading fails (REFINE: naive removal creates a
  grammar ambiguity). [runtime evidence: anti_column refusal is generic]
- [x→DEFERRED] **LD-C2** Retire `SET id TO operand`; keep `SET id TO TRUE/FALSE` as the sole
  88-level writer; make `docs/MOVE-vs-SET.md` match the grammar.
- [x→DEFERRED] **LD-C3** Bind LINKAGE roles by recognized names with position fallback; the
  fallback must diagnose, never silently bind.
- [x→DEFERRED] **LD-C4** One canonical spelling per builtin; keep CALL/FUNCTION positional
  forms; refuse alias spellings like `PLUTUS-UPLC-V3` is refused today.
- [x→DEFERRED] **LD-C5** Make `EXIT PERFORM` a compile error until it actually exits (it
  currently compiles as a documented no-op — runtime-verified).
- [x] **LD-C6** Spec-doc drift: `PROGRAM-ID` vs `CONTRACT-ID`, FILE SECTION/FD
  (never built), fixed linkage names, three-lam 1.0.0 examples in
  `docs/example_contracts.md`; the two spec docs contradict each other.
- [x→DEFERRED] **LD-C7** `cabol preprocess` COPYBOOK resolution is cwd-relative
  (runtime-verified V8); resolve against the contract's directory or explicit
  `--copy-dirs`.

### Karda
- [x→DEFERRED] **LD-K1** Commit to real k semantics or rename the honest fragment; full
  grammar + partial algebra + loud refusals is the worst contract for real k users.
- [x→DEFERRED] **LD-K2** Canonical-array as the only forward surface; demote
  narrowing/constr-case/script-argument/vector to migration-only; put the
  "which surface when" table in the reference manual.
- [x→DEFERRED] **LD-K3** Purpose-from-type is the endpoint; keep `purpose:` headers only as
  migration cross-checks (refuse mismatch loudly), then retire.
- [x] **LD-K4** Eval: substitute the teaching fixture from the source's own literals
  (printed) or refuse with the existing exit-3 machinery.
- [x] **RT-K1** `karda eval` faults with `Failure("error term")` (exit 1) on
  canonical programs — fixture fidelity gap (runtime-verified K19/K20). feeds LD-K4.
- [x] **RT-K2** `--flagship` accepted-and-ignored by `karda compile` (runtime-verified
  K22). Fix: refuse like `plan` does, or document loudly.

### PasCard
- [x] **LD-P1** Docs promise a recognizer, not a Pascal — state the closed-world
  scope prominently.
- [x→DEFERRED] **LD-P2** Merge the type sections (subranges + sets + consts + actions) into
  one grammar; move route selection from token sniffing to semantics.
- [x→DEFERRED] **LD-P3** Deprecate bare-label atoms (silent identity forgery; anti-Pascal).
- [x→DEFERRED] **LD-P4** Promote OX-E10 subranges to the canonical surface (same work as P2).
- [x] **RT-P1** Legacy-surface compile fails as generic `PASC-P5-E010 "expected ';'"`
  — give it a dedicated retirement diagnostic naming the migration path
  (runtime-verified P11; contrast AdaBasic's ABAS-CLI-LEGACY-RETIRE).

### AdaBasic
- [x] **LD-A1** Docs enumerate the missing Ada pillars (ranges/subtypes, mod/rem,
  packages, generics) next to the Ada name.
- [x→DEFERRED] **LD-A2** Move `ABAS-E2401`-class "no supported lowering" refusals to check
  time with a span (runtime-verified A14: enum-dispatch body checks clean, fails
  lowering).
- [x→DEFERRED] **LD-A3** Port narrowing's ideas (ledger paths, thresholds) into canonical;
  keep route_source as migration telemetry; retire the third surface.
- [x→DEFERRED] **LD-A4** Drop mandatory ELSE on IF (keep MATCH `WHEN OTHER`/REJECT
  totality) — it manufactures `ELSE REQUIRE TRUE` fillers in the flagship.
- [x] **RT-A1** Classifier conflates non-AdaBasic garbage with the retired legacy
  surface (`%%% nope` → legacy-retire narrative; runtime-verified A16). Fix: an
  explicit "not AdaBasic" verdict before the legacy check.

### CardaLog
- [x→DEFERRED] **LD-D1** Brand honestly as bounded typed policy Horn now; make narrowing
  promotion the explicit roadmap endpoint — contingent on **RT-D1**.
- [x->PARTIAL-DEFERRED] **LD-D2** One canonical-plan builder shared by plan and compile ("plan prints
  exactly what compile will lower, plus evidence"); replace or omit the not-real
  `bounds.signatories` plan field.
- [x→DEFERRED] **LD-D3** Wire Mercury modes to the planner output visibly, or cut to the two
  that matter (`out` for external relations, `semidet` for validators).
- [x→DEFERRED] **LD-D4** `pkh("…")` constructor validated at parse time; free atoms denoting
  key hashes become parse errors (FC05 `beneficiary(ben).`, FC06 `buyer(buyer).`).
- [x] **RT-D1** Narrowing surface unreachable from `cardalog compile` — bounded-auth
  claims `:- context(Ctx).` files and refuses with `CLOG-LC2-E-SHAPE`, mis-describing
  the prelude as a "source query" (runtime-verified C13/C14). Either route them or
  archive the ports with an honest note.

## Tracking

- Triage items into `lode/GAPS.md` as work starts (repo convention: GAPS is the
  living severity-ordered tracker; this file is the working checklist with stable IDs).
- Suggested landing order: P0 → HIGH (H1-H4 semantics, then H6/H9/H10 gate wiring) →
  diagnostics-laundering sweep (M28, M40, M46, M53, M55, MENV) → dead-code/dedup
  (M12-M18, M20, M26, M56, M61, L-block) → doc rot (M32, M4, M62, L23, L29, L60,
  LD-C6, LD-A1, LD-P1) → language-design actions per FAM-1/FAM-2.
 → REMEDIATED: 4da9135cc — comments are ordinary `(* *)`; devshell `dune build -j1` green at campaign start.
  (tick: campaign start 2026-09-13) → REMEDIATED: 48b420577 — typed `CopyFileNotFound`/`CircularCopy`; +`test_preprocess_copy_fail` real-copybook-expands, −missing/circular refuse with located diagnostic; R `test/reg_C1_copy_expansion_fail.ml` (5f38e188a).
  (tick: campaign start 2026-09-13) → REMEDIATED: f9b7816ce — single `mod_result` binder; +CPS validates + CLI compiles REDEFINES repro, −`Cps_validator` reports free var if binder dangled; R `test/reg_C2_redefines_free_var.ml` (5f38e188a).
  (tick: campaign start 2026-09-13) → REMEDIATED: 2070c9994 — `Z.fdiv` fold; +(-7)/2→-4 O0/O2/O3, 7/(-2)→-4, −no truncating -3 pin; R `test/backend/reg_C3_divide_floor_fold.ml` incl. fold/eval agreement (5f38e188a). Pins live in reg_C3 rather than test_constant_provenance (noted deviation, same coverage).
  (tick: campaign start 2026-09-13) → REMEDIATED: f9b7816ce — redefining entries stamped at base offset; +YEAR/DATE-COPY offset 0 map pin, −(offset≠0 fails assertion); R `test/reg_H1_redefines_base_offset.ml` (5f38e188a).
  (tick: campaign start 2026-09-13) → REMEDIATED: f9b7816ce — SET 88 writes VByteString/VInt; +walk asserts VByteString present, −VString absence asserted; R `test/reg_H2_set88_writes_bytestring.ml` (5f38e188a).
  (tick: campaign start 2026-09-13) → REMEDIATED: f9b7816ce — dynamic CALL compares VByteString; +VByteString present, −`PEqualsByteString`-vs-VString absence; R `test/reg_H3_dynamic_call_bytestring.ml` (5f38e188a).
  (tick: campaign start 2026-09-13) → REMEDIATED: f9b7816ce — `collect_body_mutations` recurses into EVALUATE/SEARCH/SET/STRING/INSPECT; +PERFORM UNTIL EVALUATE ADD validates + SET-88 threads WS-FLAG and eval terminates, −unit-only recursion refused; R `test/reg_H4_perform_until_mutations.ml` (5f38e188a).
  (tick: campaign start 2026-09-13) → REMEDIATED: 4da9135cc — `make test-golden-uplc` (scripts/check_golden_uplc.sh) recompiles+diffs the 114-file corpus, wired into `make test` and CI; 96 sourced goldens re-pinned to 1.1.0 (rationale in commit).
  (tick: campaign start 2026-09-13) → REMEDIATED: 4da9135cc — family_driver D1/D2/D3 are `(test)` stanzas; run in `dune runtest` and CI.
  (tick: campaign start 2026-09-13) → REMEDIATED: 4da9135cc — CI runs identity/census/parity/coverage-audit/golden gates as blocking steps; `test-equivalence`/`bench-check` remain `continue-on-error` with documented rationale (advisory, claims no semantic gate).
  (tick: campaign start 2026-09-13) → REMEDIATED: attribution corrected per Phase 4 validator — the 44-fixture corpus and gate predate the campaign (0787a4001); 4da9135cc kept them wired, and the in-window work is ceaf3ae09's auditable re-pin of 86 goldens after the pre-campaign CPS drift (gate 86/86 green).
  (tick: campaign start 2026-09-13) → REMEDIATED: 9e42c204c — PIC-less elementary classifies Alphanumeric; + classifier pin (reg_M1_M2_validator).
 → REMEDIATED: 9e42c204c — DATA001-008 recurse via iter_data_division_entries; +nested DATA006/DATA007 pins, −nested-group DATA005 false positive excluded (reg_M1_M2_validator).
 → REMEDIATED: 9e42c204c — validate_statement recurses into EVALUATE/EVALUATE MATCHING/PERFORM(map)/SEARCH/ADD/SUBTRACT handlers; +STMT001 found inside each container, −clean stays clean (reg_M5_statement_recursion).
 → REMEDIATED (re-annotated per Phase 4 validator): the cps-anchor behavior was ALREADY correct pre-campaign (totality gating landed in 1fb75e46a, 2026-06-17 — the checklist anchor was byte-identical at campaign start). d25a9acfb verified that with the reg_M11_may_fail_effects pin (3 cases: dead div-by-zero survives, dead total binding still dropped, no conditional repositioning) and extended the equivalent totality gating to the UPLC optimizer. Validator initially flagged this as miscredit; re-annotation is the honest record.
 → REMEDIATED: 38705b06c — stale test/sourcemaps orphan + dead add_linkage_section.sh removed; build-level assertion (grep: no consumers).
 → REMEDIATED: d25a9acfb — multi-use inline splices per-site alpha-freshened copies; +binder uniques distinct (reg_M13_alpha_freshened_inline); goldens 96/96.
 → REMEDIATED: fca650b0b — input_file fallback, loud unknown-source invariant, dead mappings_to_segments removed; +provenance/attribution pins (reg_M14_sourcemap_provenance); test_source_map_v3 40/40.
 → REMEDIATED: 6dc4c4437 — program version derives from Codegen_textual.plutus_v3_uplc_version.
 → REMEDIATED: 6dc4c4437 — always-[] Scott check deleted; unmatchable unforced IfThenElse arm fixed to match Force (Builtin IfThenElse).
 → REMEDIATED: 59e15020c — type_checker header corrected (type-safe routes exit 1). R: n/a (doc).
 → REMEDIATED: 639d07ecd — chop_extension falls back to input path; +extension-less compile pin (reg_M6_L3_cli_edges).
 → REMEDIATED: 639d07ecd — .gitignore covers _build_*/.
 → REMEDIATED: 639d07ecd — 13 stale SCRATCH/ files untracked.
 → REMEDIATED: 639d07ecd — make test-unit now runs real parser/validation suites (was always-green no-op).
 → REMEDIATED: substrate half 59e15020c (eval_reference comment rewritten, code already correct); adabasic half c6f1ea8a4 (ABA lane). R: n/a (doc).
 → REMEDIATED: 59e15020c — example_contracts shows real 1.1.0 V3 outputs; v1.0 spec gets a correction banner (CONTRACT-ID; FILE SECTION/FD never built) + inline markers.
 → REMEDIATED: DEFERRED→GAPS/ROADMAP candidate: --parallel removal touches the public CLI surface; recorded for the Phase-7 CLI sub-batch.
 → REMEDIATED: bd6175b41 — CABOL_LSP_LOG knob wired (debug/1/true), logging defaults OFF, 5 MiB single-generation rotation; +pure parse_knob mapping pinned (reg_M17_M19_lsp_sync_logging).
 → REMEDIATED: bd6175b41 — didChange applies all contentChanges left to right (was first-only); +multi-change/incremental+full/identity pins (reg_M17_M19_lsp_sync_logging).
 → REMEDIATED: e13b58fdf — midnight SHA-256 delegates to Cabol_common.Sha256; hand-rolled internals (previously PUBLIC in backend.mli!) removed from the installed interface; sha256_hex retained for replay_file consumers. Verified via standard vector + midnight digest pins in @runtest.
 → REMEDIATED: 63728214a (PAS) — blanket preflight catch narrowed to Lexer.Error, cons+rev; +pos routes, −census pins blanket catch gone, R reg_M24_preflight_fold. Deviation noted: fault class unreachable from real inputs, census assertion used.
 → REMEDIATED: ab0e08e8b + ef6acafff (PAS) — cost/flat via Flagship_process/Measurement_tools (20s timeout, stderr captured); +bounded-run pin, −hung-pluc bounded, R reg_M25_bounded_pluc.
 → REMEDIATED: 0013cfe61 (PAS) — 3 hex_bytes copies → Cabol_common.Hex.decode alias; −empty/odd refuse; R reg_M26_canonical_hex_call_site.
 → REMEDIATED: 79aba0f25 (PAS) — ~2,400 lines of fixtures → non-installed pascard_fixture_support; public CMI −35 values; +fixtures exercised, −removed names refuse, R reg_M27_public_surface. Carve-out: 3 SC-fixture helpers stay public (test/family consumer — controller-owned test).
 → REMEDIATED: d4b6b73b2 (PAS) — internal faults report PASC-INTERNAL-E900 with original message; +E010 stays at true location, −laundering arm gone (census), R reg_M28_internal_errors.
 → REMEDIATED: 17c869d4a (PAS) — PASC-CLI-LEGACY-RETIRE migration diagnostic on compile/check/parse; +legacy gets retire diagnostic, −generic E010 gone for legacy, R reg_RT_P1_expected_semicolon_gone.
 → REMEDIATED: 6e08e0e3e (PAS) — closed-world recognizer scope stated in examples README + package header. R: n/a (doc).
 → REMEDIATED: 24c179d27 (CAR) — CABOL_REQUIRE_PLUC enforced in cardalog; +runs with pluc, −fails-not-skips when required (reg_M44). ARCHITECTURE.md sentence verified already-true; no edit needed.
 → REMEDIATED: f07592255 (CAR) — fc03/fc05/relcore pluc via contained runner; +routed-results, −bounded+stderr (reg_M45).
 → REMEDIATED: 0571708de (CAR) — fragment errors carry the signer line; +signer line reported, −line-1 pinning gone (reg_M46).
 → REMEDIATED: 884df9d05 (CAR) — dedicated CLOG-SC-NARROW-ROUTE diagnostic naming the route; narrowing still not lowered (bounded choice); R reg_RT_D1 C13/C14 verbatim.
 → REMEDIATED: substrate 25579727c (Cabol_common.Hex.decode + backend alias, reg_M56_canonical_hex_decode) + lane switches: PAS 0013cfe61, CAR d5ce691a3, KAR in flight.
 → REMEDIATED: e5f0eff0e (ABA) — cost keeps diagnostics, compiles once; R reg_M29.
 → REMEDIATED: 42f20de2f (ABA) — legacy refusal exits 1, reject verdict keeps 2; R reg_M30 (A6 repro).
 → REMEDIATED: 1ce3d5ff7 (ABA) — 3,679-line monolith → 3 private sub-modules + 77-line facade; ci_equal 4→1; R reg_M31 census.
 → REMEDIATED: 30fecf8c4 (ABA) — prototype/legacy-grammar doc rot fixed (adabasic.mli + examples README); LANGUAGE-READINESS.md sentence pending controller application. R: n/a (doc).
 → REMEDIATED: 6c6ed9515 (ABA) — test-only Basic_eval/Basic_eval_validation out of the shipped library (CMI 29→27); R reg_M33 census.
 → REMEDIATED: 3d9fc65dd (ABA) — envelope retired in both files; precise ABAS-E* codes win on every route; R reg_MENV A15 repro.
 → REMEDIATED: 92e6438ac (ABA) — explicit not-AdaBasic verdict ([ABAS-CLI-NOT-ADABASIC]) before legacy check; R reg_RT_A1 (%%% nope).
 → REMEDIATED: c4d3a3a4f (ABA) — missing Ada pillars enumerated next to the Ada name. R: n/a (doc).
 → REMEDIATED: 344efa0ef + 87c2cbba0 (KAR) — unlowerable forms refuse at parse with precise diagnostics (E2213; new E2219 for boolean reductions/lookup); +lowering forms still lower, −end-to-end refusals, R reg_M36_scan/boolean_reduction/lookup (K13/K14 seeds). Plus drift-repair restoring GEN-9-broken tooling_cli refusal pins.
 → REMEDIATED: 74751b8e9 (KAR) — staged global deleted, explicit state; assert → typed KARD-E2019; R reg_M37_no_staged_leak.
 → REMEDIATED: 0f7925df2 (KAR) — cost via Pluc_process.run_contained; +argv-quoting pin (reg_M38_quote_survives_to_pluc), −bounded failure with pluc's diagnostic.
 → REMEDIATED: 16402332d (KAR) — single harness (run_contained); R reg_M39_single_harness_run.
 → REMEDIATED: 8d7b20617 (KAR) — causes propagate; R reg_M40_cause_in_reason.
 → REMEDIATED: f74243843 (KAR) — shared Leg_recogniser; +parity pins (reg_M41_shared_terminal_require).
 → REMEDIATED: 5d07b4611 (KAR) — hoisted MODE-conflict helpers, 3-entry parity (reg_M42_mode_conflict_parity, K11 repro).
 → REMEDIATED: 22291032b (KAR) — three holes (not two) each refuse naming its composition; implemented neighbours still lower; R reg_M43_threshold_composition.
 → REMEDIATED: 1b512ef1f (KAR) — residual error under fixture → exit-3 fidelity refusal, never bare Failure; R reg_RT_K1 (K19/K20).
 → REMEDIATED: 1b512ef1f (KAR) — deviation accepted: documented-loudly (KARD-E2400 stderr warning) because GEN-8 pins exit-0 for the K22 shape; R reg_RT_K2_flagship_honored.
 → REMEDIATED: 1b512ef1f (KAR) — fixture from the source's own literals (K19 prints fixture=[FIXTURE-FROM-SOURCE], exit 0); mismatch → exit-3; R reg_RT_K1_LD_K4_fixture_literals.
 → REMEDIATED: 8ef525cad — EXPOSED (no carve-out): all seven previously-unreachable builtins have CALL surface (append-string, equals-string, encode-utf8, decode-utf8, choose-data 7-operand eager dispatch with codegen branch-lambda wrapping, choose-unit compiler-supplied unit, mk-nil-pair-data nullary). Evaluator bugs surfaced and fixed to Plutus semantics (chooseUnit arity 3→2, chooseData 6→7 with the missing string branch, branch thunk now applied to unit). +O0 structural pins for all seven + choose-unit value-passthrough REJECT-guarded semantic eval, −7 wrong-usage refusals naming the op, R all-seven repro (reg_H5_seven_builtins_exposed, 16 cases). Documented residuals: Data model has no String variant (string branch accepted but unreachable); chooseList latent convention recorded, not changed.
 → REMEDIATED: 8ef525cad — check_operand threads the enclosing node's real location; dummy-loc operand results gone; capability stays advertised. +real lines / multi-statement spread, −no dummy locations survive (reg_H7_lsp_references_real_locs, 3 cases). README table refreshed under L23.
 → REMEDIATED: 8ef525cad — analyze_document catches per stage, accumulates, skips downstream after internal failure, converts unexpected exns into visible cabol-internal diagnostics; the outer (None, []) wipe is gone. +multi-stage accumulation, −CPS refusal keeps its source / parse failures never wiped, R reg_H8_diagnostics_never_wiped (4 cases). Caveat recorded in file header: unhandled-exn arm not end-to-end triggerable without injecting a production bug.
 → REMEDIATED: e7c9cfd4d — at_exit registered once in the property harness; make_temp_dir registers every dir; removal is recursive. Build-level assertion per test law (cleanup observable only at process exit); suite runs leave zero cabol_generated_* dirs.
 → REMEDIATED: backend change landed in 5b0c0ab0d (narrowed to Yojson.Json_error + Sys_error; e7c9cfd4d carried the M48 half of that commit) (the two legitimate 'not a readable bundle' causes); internal bugs propagate instead of degrading to single-replay-input. Build-level + noted.
 → REMEDIATED: verified-known (no change) — fixed 119-scenario catalog with shrink disabled is tracked as PBT-H/J; R: n/a (known).
 → REMEDIATED: verified-known (no change) — advisory promotion gate tracked in GAPS MZK-L; R: n/a (known).
 → REMEDIATED: 5b0c0ab0d — run_shell_command_bounded (default 900s, CABOL_MIDNIGHT_TOOL_TIMEOUT_SECONDS override, SIGKILL→124) wired into run_captured_shell_command, version probes, and both compact/compactc invocations; +fast capture, −hung sleep-600 killed at a 2s deadline, R contract (reg_M49_bounded_tool_invocations, 3 cases).
 → REMEDIATED: acb523dea — Driver_internal_error replaces assert false/Option.get at every anchor-listed site (d1_core 547/884/1076-1078, d3_core 232-233/508-511, d1.ml 116-118). Test disposition: the sites are structurally unreachable after the preceding validation (rationale in-code + commit), so reg test = n/a; the Phase 4 substrate validator verified all anchors converted (remaining Option.get sites were outside the stated anchors).
 → REMEDIATED: 824fa01c1 — triplicated infra extracted to sealed Driver_common (Make_error_kit functor per error record, bounded protect/protect_all, let* bind, Secure_os wrappers); genuine per-driver drift preserved deliberately. family_driver runtest 58+50+27 OK; installed-API boundary PASS files=26. Sealed via dune preprocessor copy so the installed package is unchanged.
 → REMEDIATED: 500f6d8ee — subordinate-items renderer deduplicated into one helper (hover output unchanged); per-call full-hover-JSON serialization now behind the opt-in debug gate. lsp runtest stanzas all OK.
 → REMEDIATED: 801680bc4 — partial derivation, seam documented in-code: status/mode vocabulary bound once (33 literals); artifact key/path pairs derived from Cli_summary.artifact_navigation (26 hand-copied names collapsed). Remaining seam (12 officialArtifacts entries + all-preview block shapes) needs new preview-mode serializers in src/midnight — a design decision recorded for the M51/M52 follow-on; output byte-identical, test_compile_helper 8/8.
 → REMEDIATED: 8c3b5b0fb — fake lifecycle constructors (make_official_fake_tool_lifecycle / make_official_fake_serializer_lifecycle) moved verbatim into the new workspace-private unwrapped midnight_test_support library (adabasic_test_support pattern); fake classification/JSON machinery (fake_output_state_name, official_fake_output_state_for_path, fake_artifact_status_json, fake_serializer_artifact_status_json, official_fake_{tool,serializer}_lifecycle_result, official_fake_{tool,serializer}_lifecycle_json, disabled-json variants) unexported from the installed interface. The three lifecycle record types stay: the production config records embed them and the compile-path fake lifecycle JSON is pinned by seven test_midnight assertions (env parsers hard-code fake_lifecycle = None). Dependency direction verified: only test stanzas link the support library. +midnight suites 576/576 and property suite green, −no assertion weakened.
 → REMEDIATED: ea7fdbacf — shared fake serializer/proof-tool scripts and the three verified-official pin fixtures defined once in midnight_test_support; test_midnight (:3874/:3887/:4417 + local pins) and the property harness (:580-686) now alias the single definition. Script values hash-verified byte-identical to all five replaced definitions; pin values resolve identically (selected_* constants equal the previously hard-coded names). Suite files NOT merged; per-circuit runner scripts untouched; 576/576 before and after (assertions byte-identical). L56/L57 stay tracked separately.
 → REMEDIATED: c2303a46e — typed-error sweep of the assert-false inventory (46 sites at HEAD; the checklist's 66 predates earlier lane conversions):
  30 converted with typed errors carrying site+value context (transform_expr ×20 via the new
  `Transform_error.Internal_invariant` at the existing CLI boundary; karda narrowing_impl ×8 as
  KARD-E2019 following the M37 precedent; residual_sc_pred ×1 BE-REDEEMER-LEGS; cardalog_main ×1
  shared Internal_invariant), 1 kept-defensive (uplc_pp TLocated arm, unreachable by construction,
  annotated), 15 deferred-with-reason (blaster_spec_internal/blaster_validation_internal: the Lean
  theorem generator's output is hash-pinned by CABOL_BLASTER_PROVENANCE_V1 — conversion risks the
  Blaster corpus; recorded per the sweep's stop rule). Full `dune build -j1 @runtest` exit 0.
  Test disposition per law: internal-invariant sites unreachable from user input — suite-green +
  build-level assertion; the sweep itself is the deliverable.

---

## Phase 6 REGRESSION COVERAGE AUDIT (2026-09-13) — 128/128 ticked IDs covered

Nominal coverage **128/128 (100%)**: 68 IDs carry a named `reg_<ID>_*` test
wired into a dune `(test)` stanza consumed by `dune runtest` / `make test` /
CI (or a Makefile+CI script gate for the gate-type fixes); 60 carry explicit
n/a/known/build-level dispositions recorded in their ticks (above).
Post-audit validated coverage: **127/128** — the L13 spot-check invalidated
the old pin and the repaired contract (typed `InvalidCallUsage` at compile
time) is now its canary (see REMEDIATION-LOG Phase 6 entry).

Revert spot-checks (scratch worktrees at 6948ac7c5, never pushed): C3, H2,
H3, M19, M1 — **5/5 failed-as-expected** with the fix reverted and passed
again on restore.

Full per-ID table (ID | reg test / n-a note | gate | Phase 4 verdict):
lode/critical-review/controller-full-code-review-2026-09-12/REMEDIATION-LOG.md
§ Phase 6 (2026-09-13). Summary counts: P0 4/4 · HIGH 11/11 · MEDIUM 52/52 ·
LOW 52/52 · LD/RT 9/9.

Gate shorthand: G1 test/dune · G2 test/backend/dune · G3 test/pascard/dune ·
G4 test/adabasic/dune · G5 test/karda/dune · G6 test/cardalog/dune ·
G7 Makefile/CI · G8 test/family_driver/dune · G9 CI build step.
 -> REMEDIATED: ce2a816e4 - deleted the unconsulted capability plumbing (stored client_capabilities + set_client_capabilities + never-called client_supports) and slimmed Lsp_protocol to its only live export (~300 lines dead). Behavior-neutral. Phase 4 substrate validator confirmed.
 -> DISPOSITION: known, fail-closed, tracked in GAPS MZK rows (per the item's own text). R: n/a (known). No action this campaign.
  -> IN PROGRESS: per-parse context record - dispatched to the substrate batch.
  -> IN PROGRESS: located typed grammar errors - dispatched to the substrate batch.
  -> IN PROGRESS: preprocessor pipeline dedup - dispatched to the substrate batch.
  -> IN PROGRESS: shared Cli_support - dispatched to the substrate batch.
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 → DEFERRED to GAPS (design action, breaking change, user sign-off required per GOAL §8; recorded in lode/GAPS.md 2026-09-13 section).
 -> FIRST STEP LANDED (CAR lane ad39c673d: single canonical general_plan_of_artifact builder; fabricated bounds.signatories omitted, reg_L53 golden pair); FULL promotion (evidence-backed plan fields) deferred to GAPS with LD-D1.
 -> REMEDIATED: 22289e586 - a COPY whose REPLACING/SUPPRESSING clause parses to zero pairs now raises the typed InvalidReplacingClause naming the COPY instead of silently expanding with no replacements. +valid clause applies, -malformed clause raises InvalidReplacingClause, R repro (test/reg_M55_replacing_clause.ml, wired in test/dune).
 -> REMEDIATED: b6e0b4200 - type_checker.warnings became a per-call check_context (public signature unchanged, callers untouched); lexer state bounds documented in-code (Parse.parse_* holds the parse mutex and Lexer.from_* resets all globals). reg_M7_parse_state_isolation 4/4 (+interleaved parses, -concurrent Domains observe isolated results, R repro).
 -> REMEDIATED: 76ceb999c - all 41 grammar failwiths now raise located Semantic_error with stable codes (PARSE-001..037; the 4 pre-coded diagnostics keep theirs); parse_* map positions through physical origins. reg_M8_located_semantic_errors 7/7 (+valid forms parse, -located line+column+code vs the old raw lookahead position, R human messages preserved). Parser conflict baseline unchanged.
 -> REMEDIATED: fa5bb55b3 - the five duplicated plain-string preprocessor bodies deleted; one-liners over the authoritative located pipeline. n/a tests per law (pure dedup); gates test_replacing_fix 6/6, reg_M55 2/2, reg_C1 4/4, test_error_ranges 3/3.
 -> REMEDIATED: b8b2ee569 - shared Cli_support substrate module; cabol.ml + batch_compile.ml consume it; deliberately divergent wrappers stay local over shared cores. n/a tests (pure extraction); reg_M6_L3_cli_edges 3/3, test_batch_cli 4/4.
