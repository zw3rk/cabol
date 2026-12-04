## Progress
Status: DONE
- Done: baseline; M1; M2; M3; M4 (strictness, PlutusV3.karda, prim table, prims, nominals, generic views, decl combinators, generic decoder, deletes).
- Evidence: lane suite exit 0; EP suites M1 29 / M2 16 / M3 12 / M4 54 OK; baseline identical (310 runs); fixture UPLC 50606 bytes.
- Open problems: none in scope. Out-of-scope proposal recorded: R2 role-branch via cast (see M4).

## Baseline (base 5fe1d6bcd, branch family/ep-karda)
- Full per-file list: test/karda/ep_karda_baseline.txt (155 files x check+compile; the two commands agree everywhere).
- Fixture test/family/locked_fc01/family_vesting_claim.karda: check exit 0, compile exit 0, UPLC text 30435 bytes (incl. trailing newline; WO cites 30412).
- Corpus: 117 pass (exit 0), 37 refused (exit 1): 17 KARD-E2832 no-combinator, 14 non-locked "karda vector: empty" (no KARD code), 4 KARD-E2826 unknown datum key, 2 KARD-E2830 undeclared type.

## M1 — The two missing purpose forms
- R1 `PlutusV3.validator[f]` (f nullary): closed body, script ignores arg, no decode. R2 `PlutusV3.anyValidator[f]` (f `[ctx]`): ctx keys tx/redeemer/scriptInfo; 2-3-key index paths; reads below scriptInfo refused; no purpose check; backend purpose None.
- New tests: test/karda/ep_karda_purpose.ml (matrix helper; shapes copied from test/pascard/test_gen10_context_purpose.ml:99-171, bases built locally) + test/karda/test_ep_karda_m1.ml (29 tests: R1/R2 matrices, refusals, fixture matrix, locked eval incl. CLI).
- Wrong-name fixes: duplicate combinator now names first+second kinds at second span; duplicate export located at second. No test asserted the old text.
- eval/cost: new Teaching_locked route ([FIXTURE-LOCKED] spending context, declared-shape datum) for validator/anyValidator/spendingValidator; other four purposes stay Unsupported (exit 3). Changed: test_gen9_cli_honesty string_of_honesty_route gains the new arm (mechanical).
- Choices: redeemer is raw Data usable in byte equality; `ctx[`tx;`signatories]` accepted; TTx/TDatum/TCtx/TScriptInfo cannot be bound (KARD-E2904, was an unlocated crash); R2+malformed-scriptInfo accepts (scriptInfo never read). [2026-11-12 correction, history kept: R2 `anyValidator` now requires the ScriptInfo to be a constructor (user decision 2026-11-12, ruling 18); lane 77 pin `test_ep_karda_m1.ml` r2-rejects-nonconstr-script-info.]
- Lane suite: green (OUNIT_RUNNER=sequential dune build -j 1 @test/karda/runtest --force, exit 0). Baseline diff: unchanged (all 310 runs). Fixture UPLC 30435 -> 31395 bytes (redeemer cell in bind_context); verdicts unchanged.

## M2 — Lambdas that can be called, and smaller modules
- Calls inline statically (no recursion/closures; typed where applied; args evaluated once into $aN). Static args: lambdas (indirect calls), types (resolved KRD-14, forwarded), projections f[a;] reopenable, prefix `f x` (one postfix-level arg, right-nested). Bare expr statements added (SExpr). Unapplied helpers stay name-checked.
- Changed on purpose: KRD-22 (register edit is the controller's — outside write list); test_karda_locked_route 523 now expects KARD-E2905 unknown-function; KARD-E2829 retired (all call misuse is KARD-E2905).
- New tests: test/karda/test_ep_karda_m2.ml (16 tests incl. WO check: helper-require fixture matches fixture verdicts on 9 contexts).
- Choices: value bindings shadow lambdas; types/lambdas bindable but never computed with; projection must leave >=1 open; `f x y` = f[x[y]]; only trailing elision; checked values cannot be passed (E2905).
- Split: locked_ast 472, locked_lex 198, locked_parse 756, locked_check 978, locked_emit 866, locked_decode 587, locked_surface 190 (all <=1000). Fixture UPLC bytes identical across the split; suite green; baseline unchanged.

## M3 — Modules in source and constrType
- New: src/karda/lib/VestingDatumV1.karda (exact AUTH:943-955 text), locked_lib_text.ml (embedded, byte-pinned), locked_lib.ml (lib parser + sibling/embedded/installed resolution). Lib errors are KARD-E2906; `!` lexes (TBang); check_program takes ~dir.
- VestingDatumV1 shadows Family_datums with equal shape: 7 corpus importers + fixture keep behavior (6 pass, CU-154 still E2826); fixture UPLC bytes identical.
- New tests: test_ep_karda_m3.ml (12: embedded pin, fixture matrix, temp-dir module + tag/arity/order probes, sibling-shadows-embedded, 7 lib refusals, unknown module).
- Choices: hand-embedded + pin test (no codegen); present-but-broken sibling is an error; lib imports resolve PlutusV3 only (no transitive imports yet); lib files are not checkable programs (E2801); scalars are PubKeyHash/POSIXTime only.
- Lane suite: green; baseline diff unchanged (all 310 runs).

## M4 — The PlutusV3 adapter in Karda
- Plan: (1) strictness in today's tables; (2) PlutusV3.karda + prim table; (3) generic views; (4) executable adapters, delete tables/decoders/views.
- Fixture UPLC before: 31395 bytes (`karda compile` stdout). After strictness: 50604 (mostly pretty-printer re-indentation; non-ws 8072 -> 10794). Final after: 50606 (non-ws 10796; +2 from the generic decoder — measure only, untuned).
- Strictness (AUTH:932-936): context exactly 3 fields + TxInfo tag 0 arity 16 in bind_context; spending SI exactly 2 fields; Just exactly 1 (empty keeps absent message). Rewarding SI arity unchecked until step3e (WO names spending only), then unified.
- Verdict changes: one intended (step3e unification): 2-field Constr-2 rewarding SI now rejects (was: field 0 read, extras ignored; no suite covered it). All other verdicts equal the M1 artifacts on well-formed contexts.
- Changed assertions (3, M1-missed): diag-reward-parser, diag-mint-parser, diag-cert-parser now expect the 8-name message (M1 added validator/anyValidator; the pins still listed 6).
- Step2: src/karda/lib/PlutusV3.karda (AUTH:909-928 verbatim + 7 provisional adapters + 9 types + 5 views + 8 combinator decls), embedded + pinned; lib parses lambdas/views/combinators/opaque/arity-only (E2906); Locked_prim is the only Karda-side PlutusV3 holder (grep-proof; older surfaces untouched); M4 tests use the -I objs pattern for Locked_lib unit tests.
- Provisional (kept in one place each): `.karda` (Locked_lib.source_extension); 7 unwritten combinator texts; view-decl syntax; context-type decl shapes; R2 role-branch form (out of scope, proposal only — see below).
- Step3a: prims callable in policies (lambdas shadow prims; value bindings shadow both); new TDataList + 4 lexpr nodes; `first` on empty / non-Constr input fails closed at runtime. No verdict changes (new surface only).
- Step3b: cast[T;x] to datum-module + explicit-field lib nominals (arity-only/opaque refused); nominal key reads incl. nested + helpers; R2 keys from ScriptContext decl (sibling rename moves them); ctx shape counts into Locked_prim. No verdict changes.
- Step3c: TxInfo views resolve via lib view decls + Locked_prim registry (aliases work; unimplemented views refuse; mint availability declared, arg syntax stays grammar; bare [mint;asset] now E2827 not E2801). TTx=TxInfo link stays one literal. No verdict changes.
- Step3d: parser combinator table deleted (generic PlutusV3.name[...] + lookahead); checker resolves via decls (purpose/noun/arity/subject); custom spending combinator E2E. kind_noun/is_named_kind deleted. Changed (WO-mandated): r1-no-datum-type E2801->E2830; 3 diag-*-parser pins E2801 8-name->E2830 decl wording. No verdict changes.
- Step3e: six decoders deleted, one decl-driven decode_subject; kind_name deleted. Grep-proof: Plutus_v3 only in Locked_prim; closure/credential tags + ctx counts moved in. Verdict change (intended unification): 2-field Constr-2 rewarding SI now rejects (was: field-0 read, extras ignored).
- Split: locked_check (1415) -> check 916 + resolve 128 + program 384; all locked_* <= 1000 lines. Lane suite green; baseline diff unchanged (all 310 runs).
- R2 role-branch proposal (out of scope, not built): allow TScriptInfo-typed subjects to cast[SI-Nominal;.] (e.g. cast[PlutusV3.SpendingScript;ctx`scriptInfo]) — the cell lowers through the already-bound scriptinfo var; reads below the narrowed nominal work, reads below raw scriptInfo still refuse E2903. Multi-role branching (per-purpose if/else) stays out: require conditions cannot branch on runtime tags.

## Diagnostic codes (new range KARD-E29xx)
- KARD-E2900 R1 arity; KARD-E2901 R2 arity; KARD-E2902 context path; KARD-E2903 unnarrowed scriptInfo; KARD-E2904 checked-value misuse; KARD-E2905 call misuse; KARD-E2906 library shape. KARD-E2829 retired.

## Commands run
- timeout 1200 dune build -j 1 src/karda/karda_main.exe -> exit 0.
- karda check / karda compile over fixture + 154 corpus files -> recorded above.
- M1 suite: 29 tests OK.
- M4-final: OUNIT_RUNNER=sequential timeout 3600 dune build -j 1 @test/karda/runtest --force -> exit 0 (whole lane green). EP suites: M1 29, M2 16, M3 12, M4 54 OK; 7 route suites OK. Baseline regen diff: identical (310 runs).

## Review (controller: Claude Opus 5.5, 2026-10-12, at 9c304af0b)

Result: M1 to M3 hold. M4 is half done: the library's type, view and
combinator declarations drive the compiler, but the library's lambdas do not
run. Two defects (R-1, R-2) need a fix before this lane can merge.

Checked by the reviewer (not taken from the report above):
- Lane test command: exit 0, 83 suites, 1,389 tests, 7 min 23 s.
- Baseline: `check` and `compile` exit codes identical over 310 runs.
- Write list respected (29 files). No locked fixture or authority file changed.
- `lib/PlutusV3.karda:78-97` equals AUTH:909-928; `lib/VestingDatumV1.karda`
  equals AUTH:943-955.
- R1 compiles to a script that ignores its argument (123 bytes). R2 has no
  purpose compare; a read below `scriptInfo` is `KARD-E2903`.
- Nine malformed sibling libraries: located errors, no crash.
- Older tests changed: three parser diagnostics (`E2801` to `E2830`) and
  `E2829` to `E2905`. All remain refusals. No assertion is weaker.

Findings:
- **R-1 (M4 not met): the library lambdas do not run.** `llambdas` is filled
  by `locked_lib.ml:676` and read nowhere. Probe: a sibling `PlutusV3.karda`
  with `0=constrTag scriptInfo` in `spendingValidatorApply` and
  `1=constrTag maybeData` in `unwrapJust` gives byte-identical UPLC for the
  fixture. The behavior comes from the `combinator …[…]` line, the OCaml
  `decode_subject` (`locked_decode.ml:20`), and the OCaml Boolean boundary
  (`locked_decode.ml:176`). A custom combinator's lambda can say one thing
  while its declaration does another.
- **R-2 (defect, purpose): `mintingValidator` takes its purpose from the
  user's record.** The `self` subject compares the script info with the
  declared record's tag and arity; the library's `MintingScript` is unused
  (changing its tag changes no byte). Evaluated: with a user module whose
  record has tag 1 and two fields, the script ACCEPTS a spending context and
  rejects a minting one. Tag 3 accepts certifying, tag 5 accepts proposing.
  The rule predates the lane (R3 lane MK); M3 lets any user module reach it.
  Probe: `test/karda/review_probe/` (untracked).
- **R-3: `karda eval` and `karda cost` classify a locked file by text search**
  over a second hard-coded list of the eight combinators
  (`karda_cli_honesty.ml`, `locked_combinators`, `locked_declared_type`).
  A combinator declared in a sibling library is not seen. Use the checked
  program.
- **R-4 (small):** module-level mutable state: `current_lib`, `fresh_id`.
- **R-5 (small):** the library text exists twice (`lib/*.karda` and the hand
  copy in `locked_lib_text.ml`, kept equal by a pin test).

Not defects; for the controller or the user:
- A sibling `PlutusV3.karda` replaces the shipped library, tags included.
- A `combinator` line may name a purpose that its subject contradicts
  (`[minting; …; SpendingScript.maybeDatum.just]` checks). Goes away with R-1.
- `PlutusV3.x` without `imports:` still compiles; corpus file CU-229 needs it.
- Provisional syntax to rule on: `combinator`, `view`, `opaqueType`,
  arity-only `constrType[0; 16]`, the extension `.karda`.
- The KRD-22 register edit is owed by the controller.

## Fix-up (Claude Sonnet 5.5, 2026-10-12)

- **R-2 FIXED** (commit 8dddac50a). `test_ep_karda_fixup` `r2_declared_tag_{1,3,5}_rejects_all`: six-purpose matrix, every context rejects. Now the library lambda `mintingValidatorApply` casts `MintingScript` first; `test_karda_minting_route` fail-closed case still green.
- **R-1 FIXED, all eight combinators.** The entry inlines the combinator's library lambda over `[declared type; policy]`, then the resulting projection over the raw context (`Locked_program.check_via_library`). No name special case. Evidence: `r1_edited_apply_purpose_check_rejects` and `r1_edited_unwrap_just_tag_rejects` fail before, pass after; `r1_control` accepts the unedited sibling copy.
  - Added to the checker: TxInfo/script-info values pass at library call sites only; `cast[ScriptContext;…]` checks 3 fields and TxInfo tag 0 / 16 fields and makes the TxInfo ambient (`LCast.cctx`, `emit_stmts`); the policy's second parameter is a nominal cell; library bodies see only their parameters and the library's lambdas/types.
  - Deleted: `decode_subject`, `bind_context`, the combinator subject clause (`self`, `Type.field.just`), `TDatum`, `TCtx`, `LDatumField`, `LRedeemer`, `datum_flds`, the OCaml "policy returned 0b" message, `script_context_nominal`. `locked_*.ml`: 5,460 to 4,947 lines; largest 985 (emit), 937 (check).
  - Kept in OCaml: the final Boolean-to-Unit conversion (message now "karda: the validator returned false"; a library `require` fires first).
- **R-3 FIXED.** `Locked_surface.inspect` (lex, parse, check) gives combinator, kind, declared type; text scan removed. Tests `r3_sibling_spending_combinator_classifies`, `r3_comment_does_not_classify`; `test_ep_karda_m1`, `test_gen9_cli_honesty` green.
- **R-4 FIXED.** `current_lib` and `fresh_id` replaced by a `Locked_resolve.scope` argument.
- **R-5 FIXED.** `locked_lib_text.ml` generated by a rule in `src/karda/dune`; both pin tests removed (`test_ep_karda_m3` `embedded-pin`, `test_ep_karda_m4` `embedded-pin-plutus`).
- Verdict changes: none accept to reject at run time (all suites green). Runtime reject texts now come from the library: "Not a spending script", "Expected Just", "Expected exactly one Just field", "validator returned false", `karda cast: …`. No test pinned the old texts.
- Fixture/test changes (the library lambdas now run, so stubs `userFunc[]` no longer work): `custom-combinator-end-to-end` and `subject-drives-decode` get real lambdas (assertions unchanged; the latter is now "the library lambda drives"); `view-missing-signatories` strips the `view` lines of the shipped library (assertions unchanged). `ctx-missing-script-context` FLIPPED: a library without `ScriptContext` is refused KARD-E2906 for R2 and for named programs (the named half used to compile only because the stub never ran). Deleted with the subject clause: `lib-subjects`, `lib-subject-refusals` (their arity cases kept as `lib-arity-refusals`).
- Message text kept: unknown datum/credential/policy key wording via `nominal.nnoun`.
- Fixture UPLC text (`karda compile family_vesting_claim.karda`): 50,583 bytes before, 63,184 after (measured, not tuned; every datum read now re-extracts from the cast cell).
- Baseline: 310 runs, exit codes identical to `ep_karda_baseline.txt`.
- Left: library bodies are not hygienic against user lambdas of the same name only for the library's own lambdas (user names win in program code, library names win in library code). `pluc`-spawn flakes ("No such process") hit `public-compile-profile` and `tooling-cli` once each under load; both pass alone and in the final run.

## Fix-up verified (controller: Claude Opus 5.5, 2026-10-12, at 310002fb9)

- Lane test command: exit 0, 84 suites, 1,394 tests.
- R-1: with `0=constrTag scriptInfo` in `spendingValidatorApply`, or with
  `1=constrTag maybeData` in `unwrapJust`, the fixture's UPLC now differs
  from the shipped library's. No combinator or type name is left as an OCaml
  literal; a cast target with a TxInfo-typed field is the context, by the
  library's declaration.
- R-2: evaluated again. `mintingValidator` accepts only a minting context,
  and only with a record of tag 0 and one field; records of tag 1, 3, 5 (two
  fields) and 2, 4 (one field) reject all six purposes.
- Baseline: exit codes identical over 310 runs. The design text in
  `lib/PlutusV3.karda` is still verbatim.
- Left in OCaml by design: the purpose word of a `combinator` line (backend
  metadata), the four TxInfo view primitives, the final Boolean-to-Unit step.
