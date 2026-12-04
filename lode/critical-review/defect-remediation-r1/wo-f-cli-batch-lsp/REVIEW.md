# WO-F defect-remediation r1 review — CLI / batch / LSP (substrate)

**VERDICT: REVISE**

- Reviewed range: `457b9f6eb..2c8ecd641`, scope-limited to the WO's paths
  (`src/ test/ scripts/ examples/ Makefile` minus `examples/corpus-idiomatic/`,
  plus `lode/ROADMAP.md` for the D-4 entry). WO-F commits: `02dd2dc4e`
  (DEF-F-01/03/04/05), `2f81e1c48` (DEF-F-02/07/08/09/10/11), `c421900d0`
  (DEF-F-06 / decision D-4 + batch CLI regression tests), `2c8ecd641`
  (DEF-F-12/13/14). Interleaved midnight/corpus commits in the range are out
  of scope and were not reviewed.
- Audit pin for all citations: `4bb9e39c4e750112415365345b379ce2a02b9e9f`
  (packet §1), checked via `git show <pin>:<path>`.
- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  reasoning max, fresh context — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fourth substitution,
  CLAUDE.md); date 2026-09-28; defect-remediation r1 per-WO review
  (packet §2 rule 1). Reviewer is not the worker (workers were GLM-5.3-Flash
  per the dispatch record, `lode/DEFECT-REMEDIATION-DECISIONS-2026-09-27.md`).
- Scope: DEF-F-01..F-14, all 14 fixed. DEF-F-15 (family driver) is not in
  this WO's assignment and is not reviewed here. No NOT-REPRODUCED or
  withdrawn items were declared for WO-F — none to adjudicate.

## Why REVISE (summary)

12 of 14 DEFs are fully verified (real citation at the pin, fix implements
the packet Fix/decision, regression test present with a conclusive
fail-before mechanism). Three exact corrections remain for a fresh lane:

1. **DEF-F-05 has no regression test** and no recorded justification for its
   absence (packet §4 requires fix + fails-before test per DEF).
2. **DEF-F-07 has no regression test** and no recorded justification either.
3. **DEF-F-06's packet Fix explicitly includes removing "the USAGE mention";
   `USAGE.md:87` and `USAGE.md:137` still document `--parallel`**, which the
   CLI now rejects — a user following USAGE.md gets
   `unknown option '--parallel'`.

No fabrication or dishonesty was found: every citation checked out at the
pin, the worker's commit-message claims match the diff, and the worker did
not claim tests for F-05/F-07. This is incompleteness, not dishonesty —
hence REVISE, not REJECT.

## Per-DEF verification

### DEF-F-01 [HIGH] `cabol batch` crashes on its default invocation — verified-fix+test
- Citation at pin: `src/batch_compile.ml:184-185` — glob patterns skip the
  `(not glob) && not (Sys.file_exists pattern)` guard (short-circuit on
  `not glob = false`), then `Sys.is_directory "*.cabol"` raises `Sys_error`
  on the nonexistent literal path; the `if pattern = "*.cabol" then "."`
  fallback at :189 is therefore unreachable; `src/cli_args.ml:392` installs
  `input_file := "*.cabol"` as the batch default; pin `src/cabol.ml` `main`
  (checked, ~:774-790) catches only `Failure`/`Arg.Bad`/`Arg.Help`, so the
  Sys_error escapes as `Fatal error: exception Sys_error` (exit 2). All
  citations real; the worker's "reproduced: exit 2" claim is consistent with
  the pin code path.
- Fix (diff `02dd2dc4e`, `src/batch_compile.ml`): globs are resolved before
  any existence test (`String.contains pattern '*'` branch first, matching
  basenames via the new `glob_matcher`), and the directory test is guarded
  exactly as the packet prescribes: `Sys.file_exists pattern &&
  Sys.is_directory pattern`. Matches the packet Fix.
- Test: `test/test_batch_cli.ml` `test_batch_default_pattern_compiles_cwd`
  runs the real `cabol.exe` with cwd = fixture dir and `batch
  --output-dir out` (no pattern), asserts exit 0 and `out/good.uplc`.
  Fail-before at pin: Sys_error crash (exit 2), so both assertions fail.

### DEF-F-02 [HIGH] watch forwards nonexistent `--copy-dir` — verified-fix+test
- Citation at pin: `src/cabol.ml:429-432` — watch re-run builds
  `" --copy-dir "` into the batch command line; `src/cli_args.ml:181-184`
  registers only `-I` and `--copy-path` (verified: `-I` at :181-182,
  `--copy-path` at :183-184). Real.
- Fix (diff `2f81e1c48`): emits `--copy-path`. Exactly the packet Fix.
- Test: `test_watch_forwards_copy_path` — the strongest test in the suite:
  a stub `entr` (drain stdin, eval its command), a `cabol` shim on PATH
  (watch re-runs the literal `cabol batch …`), a COPYing contract, and
  `-I inc` for the copybook. Asserts exit 0 and `out/good.uplc`. Fail-before
  at pin: the re-run child dies in `Arg.parse` ("unknown option --copy-dir"),
  so no output file exists and the test fails.

### DEF-F-03 [MEDIUM] glob basename never matched; non-`.cabol` arg compiles directory — verified-fix+test
- Citation at pin: `src/batch_compile.ml:183-190` — only `Filename.dirname`
  is used; no basename matching; a non-glob existing non-directory
  non-`.cabol` path falls to `find_files (dirname pattern)`, compiling the
  whole directory. Real. (Narrative nuance: at the pin a *glob* argument
  also crashed via the DEF-F-01 path rather than compiling everything; the
  whole-directory behavior is the non-glob `README.txt` case. The citation
  text itself is accurate.)
- Fix: new `glob_matcher` (split on `*`, anchored prefix/suffix + ordered
  middle segments; reviewed the matcher logic on `*.cabol`, `bank*.cabol`,
  `*b*`, `a*b*b`, `a*a`-vs-`a` cases — sound), applied to `Filename.basename`
  of each discovered file; an existing non-directory non-`.cabol` path is a
  located usage error `[BATCH-PATTERN-001]` + exit 1. Matches the packet Fix.
- Tests: `test_batch_glob_matches_basename` (`bank*.cabol` must NOT compile
  `other.cabol` — asserts the negative, good) and
  `test_batch_non_cabol_path_rejected` (exit 1 + `BATCH-PATTERN-001`).
  Fail-before at pin: glob case crashes (exit 2); README.txt case exits 0
  (whole-directory compile), so both tests fail before.

### DEF-F-04 [MEDIUM] duplicate basenames silently overwrite — verified-fix+test
- Citation at pin: `src/batch_compile.ml:234-235` — output path computed per
  file from the basename with no collision detection; both files report Ok,
  second overwrites first. Real.
- Fix: all output paths computed up front (`output_path`), grouped, any
  group with >1 input refuses the batch (`[BATCH-COLLISION-001]`, exit 1)
  before any compilation. Matches the packet Fix ("detect collisions up
  front and error").
- Test: `test_batch_duplicate_basenames_rejected` (`sub_a/good.cabol` +
  `sub_b/good.cabol`; asserts exit 1, collision code, and that the error
  names `good.cabol`). Fail-before at pin: exit 0 with silent overwrite.

### DEF-F-05 [MEDIUM] `find_files` cycles / O(n²) / silent Sys_error — fix verified, NO regression test
- Citation at pin: `src/batch_compile.ml:169-181` — no visited tracking
  (symlink cycle = infinite recursion), `acc @ find_files path` quadratic,
  `with Sys_error _ -> []` silently drops unreadable directories. Real.
- Fix (read in full): `find_files visited dir` keys directories by
  `(Unix.stat st_dev, st_ino)` (stat follows symlinks, so a cycle revisits
  the same key and terminates — traced the a→symlink→a case by hand);
  accumulates by cons with one `List.rev` per level and `List.rev_append`
  (linear); unreadable directories (stat/readdir `Sys_error`/`Unix_error`)
  emit `warning: [BATCH-DIR-UNREADABLE]` instead of vanishing. Recursion is
  additionally guarded by `Sys.file_exists path && Sys.is_directory path`.
  The fix is correct by inspection.
- **Finding 1:** no regression test exercises cycle termination, the
  unreadable-directory warning, or the linear accumulation, and the worker's
  only report (the commit messages) neither claims one nor records a
  justification. Packet §4: "Each DEF ships with: the code fix **and** a
  regression test that fails before and passes after." A CLI-level test is
  cheap with the harness this WO itself added (`with_temp_tree` + `run_cli`
  + `Unix.symlink`; the repo already has the platform-skip pattern at
  `test/adabasic/test_generic_atomic_publish_p0.ml:339,355`).

### DEF-F-06 [MEDIUM] `--parallel` accepted but unimplemented (decision D-4) — verified per D-4, USAGE leftover
- Citation at pin: `src/cli_args.ml:191-192` registers `--parallel`;
  `git grep -n parallel <pin> -- src/` shows no reader of
  `batch_options.parallel` anywhere outside `cli_args.ml`. Real.
- Decided text (D-4): "**Remove the flag now**; record a ROADMAP entry."
  Both verified: `c421900d0` removes the Arg spec, the `parallel` ref, and
  the record field in `src/cli_args.ml` **and** `src/cli_args.mli`
  (nothing else in the tree references it — `git grep -- '--parallel'` at
  tip finds only docs); `lode/ROADMAP.md` gains a deferred-todo entry
  (checked in the diff: "Batch `--parallel` (decision D-4, DEF-F-06)" with
  honest re-entry conditions). The D-4 decision is implemented.
- Test: `test_parallel_flag_removed` asserts `--parallel` is rejected
  (`code <> 0` + output contains `unknown option '--parallel'`).
  Fail-before at pin: the flag was accepted (exit 0), so the test fails.
- **Finding 3:** the packet's Fix line reads "remove the flag **(and the
  USAGE mention)** and note it in `lode/ROADMAP.md`". `USAGE.md:87` ("#
  --parallel enables concurrent compilation.") and `USAGE.md:137`
  ("--parallel               Run batch compilations in parallel") still
  advertise the flag at `2c8ecd641` (`git grep -n -- '--parallel' 2c8ecd641`
  output inspected). USAGE.md is hand-maintained (no generator references
  it). The decided text does not name USAGE, so this does not invalidate
  D-4 conformance — but the WO's own packet Fix element is unfinished and
  the doc now actively misleads.

### DEF-F-07 [LOW] blueprint skips structural UPLC validation — fix verified, NO regression test
- Citation at pin: `src/cabol.ml:578-598` — blueprint_command runs
  CPS→codegen→optimize→emit with no `validate_program_structure`, vs
  run_command's pre/post checks (~:494-527, verified at pin). Real.
- Fix (diff `2f81e1c48`): `validate_program_structure` called before and
  after optimization in blueprint_command, `exit 1` with the same message
  shapes as run_command. Exactly the packet Fix ("mirror both checks").
- **Finding 2:** no regression test and no recorded justification. A direct
  CLI test is genuinely hard (it needs an optimizer bug to inject a
  structural defect through a legal source), but packet §4 still requires
  either a test or an honest recorded justification (NOT-REPRODUCED-style);
  neither exists. A unit-level test calling blueprint's validation path on
  a hand-built invalid UPLC program, or a recorded justification, would
  close it.

### DEF-F-08 [LOW] single-level mkdir + uncaught Sys_error/Unix_error — verified-fix+test
- Citation at pin: `src/cabol.ml:60-62` (`Sys.mkdir dir 0o755` single-level
  in `write_output`) and `src/batch_compile.ml:208-209` (`Unix.mkdir`
  single-level), with `main` catching neither Sys_error nor Unix_error.
  Real.
- Fix: recursive `Cli_support.ensure_dir` (new, exported in
  `cli_support.mli`) used by both `write_output` and `run_batch`; `main`
  gains `Sys_error` and `Unix.Unix_error` handlers with clean messages +
  exit 1. Deviation note: the packet suggested reusing `ensure_dir` from
  `blaster_model_internal.ml:4-12`; that module is in `(private_modules …)`
  of the `cabol_blaster` library (`src/dune:16-17`, verified), unreachable
  from the `cabol` executable — a shared copy in `Cli_support` is the
  correct way to honor the intent, and the diff comment says so. Accepted.
- Tests: `test_batch_nested_output_dir` (`--output-dir deep/nested/out`)
  and `test_compile_nested_output_file` (`compile -o x/y/good.uplc`).
  Fail-before at pin: single-level mkdir raises Sys_error → uncaught →
  exit 2.

### DEF-F-09 [LOW] compile/run drop source locations — verified-fix+test
- Citation at pin: hand-rolled printers in compile_command (~:316-333) and
  run_command (~:458-470) print `"%s: [%s] %s\n"` (severity, code, message —
  no location), vs `Cli_support.print_validation_errors`
  (`src/cli_support.ml:21-36`) printing `"%s:%d:%d: %s: [%s] %s\n"`. Real.
- Fix: both sites now call the shared printer (which returns `has_errors`
  used for the exit-1 decision). Exactly the packet Fix.
- Test: `test_compile_validation_error_keeps_location` compiles a contract
  that trips validator STMT001 (MOVE to a literal) and asserts the output
  matches `stmt001\.cabol:[0-9]+:[0-9]+: error: \[STMT001\]`. Fail-before at
  pin: the printed line carried no `file:line:col`, so the regexp fails.

### DEF-F-10 [LOW] `pluc_flat_encode` empty bytes with rc=0 — verified-fix+test
- Citation at pin: `src/cabol.ml:~101-118` — `rc = 0 && Sys.file_exists
  tmp_out` reads the (possibly zero-length) file; `Bytes.empty` is returned
  on rc=0 with no output and later CBOR-wrapped. Real.
- Fix: after the rc check, `Bytes.length bytes = 0` → `failwith "pluc
  --output-format flat produced no output (exit 0, empty file)…"`. Exactly
  the packet Fix ("treat empty output as failure").
- Test: `test_blueprint_rejects_empty_pluc_output` — stub `pluc` on PATH
  that exits 0 writing nothing; asserts blueprint exit 1 and output
  contains "produced no output". Fail-before at pin: rc=0 + empty file
  succeeded (exit 0). Good use of the PATH-stub technique.

### DEF-F-11 [LOW] `normalize_source_url` can emit a non-URL — verified-fix+test
- Citation at pin: `src/cabol.ml:667-685` — git@-prefix rewrite then
  `strip_suffix ".git"` with no shape validation; a plain word passes
  through into the CIP-0171 manifest. Real.
- Fix: after normalization the value must start `https://` or `http://`,
  else `failwith "CIP-0171 sourceUrl %S is not an http(s) URL after
  normalization…"` (caught by main's Failure handler → clean exit 1).
  The packet said "https?:// (or host/path) shape"; the implemented check
  is the stricter https?://-only form — satisfies the intent (non-URLs
  rejected; acceptance "plain word rejected" met); noted, not a finding.
- Test: `test_cip171_source_url_validation` — `git@github.com:zw3rk/cabol`
  normalizes to `https://github.com/zw3rk/cabol` (exit 0, manifest contains
  it) and `not-a-url` is rejected (exit 1 + "not an http(s) URL").
  Fail-before at pin: the rejection half exited 0.

### DEF-F-12 [MEDIUM] LSP `dummy_loc` leaks as line −1 — verified-fix+test
- Citation at pin: `src/lsp/lsp_utils.ml:42-52` — every select-statement
  symbol registered via `add_symbol name SymbolKind.Variable (dummy_loc)`;
  `src/common/ast.ml:13` `dummy_loc = { line_start = 0; … }`;
  `src/lsp/lsp_protocol.ml:11-16` `range_of_loc` computes
  `line_start - 1 = -1`. Real.
- Fix (both packet options implemented): select-statement symbols are
  omitted at the source (`let extract_select_stmt _ = ()` — the select AST
  carries no location, stated in the comment), **and** the "at minimum"
  backstop: `Lsp_state.find_definition` returns `None` for any symbol whose
  range start line is negative. Matches the packet Fix.
- Tests: `test_select_symbols_not_fabricated` (no symbol carries a negative
  line; `REGISTRY-SCRIPT` absent from the symbol table) and
  `test_state_find_definition_rejects_dummy` (a planted dummy-loc symbol
  comes back null at state level). Fail-before at pin: REGISTRY-SCRIPT was
  registered at line −1 → both assertions fail.
- Acceptance ("LSP probe on a V3 contract with REFERENCE-SCRIPT: definition
  returns a valid range or null"): the worker reports the live probe
  (examples/complex/name_registry.cabol, REFERENCE-SCRIPT at :56-57 — file
  verified to exist) returned null for REGISTRY-SCRIPT and a valid range
  for NAME-REGISTRY. I could not run the live probe (needs a build; see
  not_checked); the unit tests cover the same semantics.

### DEF-F-13 [MEDIUM] ranged didChange corrupts/drops content — verified-fix+test
- Citation at pin: `src/lsp/document_manager.ml:12-46` — `apply_one_change`
  validates nothing: offsets drift for a line beyond EOF (traced: the
  offset accumulates to end-of-content, silently mis-placing the edit),
  `Buffer.add_substring` raises `Invalid_argument` for a character beyond
  EOL (linol swallows → change dropped), and `character` is treated as
  bytes. Real. (Packet says beyond-EOF "prepends at 0"; the actual pin
  behavior I traced appends at EOF — same defect class, silent
  mis-application; the citation stands.)
- Fix: `apply_one_change` returns `string option`; `valid_pos` checks
  0 ≤ line < line_count and 0 ≤ character ≤ line length for both
  endpoints; inverted ranges (end_offset < start_offset) are rejected;
  `apply_content_changes` propagates `None` (one bad change rejects the
  batch); `on_document_change` keeps the previous content and logs via
  Lsp_logger — reject + no-op + log, never silent divergence. Exactly the
  packet's "clamp/reject … (error + no-op, never silent divergence)".
  UTF-16 column conversion is not added — correct per the packet's
  conditional ("if ranged sync is kept"): `TextDocumentSyncKind.Full` is
  still the advertised mode (`src/lsp/cabol_lsp_server.ml:400` at tip,
  verified), and the diff comment records that reasoning.
- Tests: `test/lsp/test_document_sync.ml` — full update applies; in-range
  insert and replace apply (exact expected strings); beyond-EOF rejected;
  beyond-EOL rejected **without raising** (the try/with turns the pin's
  Invalid_argument into an assert_failure — a correct fail-before probe);
  inverted range rejected; a batch containing one bad range rejected
  wholesale. Fail-before at pin: the option return type alone breaks
  compilation against the pin; behaviorally, beyond-EOF returned a
  mis-applied string and beyond-EOL raised.
- `test/reg_M17_M19_lsp_sync_logging.ml` adapted to the option return
  (three assertions become `Some …`) — consistent, not a weakening: the
  M19 in-range sequences still assert exact final content.

### DEF-F-14 [LOW] LSP hygiene — verified-fix+test
- Citations at pin, all real:
  (a) `src/lsp/lsp_utils.ml:335-341` — the range→loc inverse added +1 to
  columns while `range_of_loc` (`src/lsp/lsp_protocol.ml:11-16`) never
  subtracts 1 from columns ("CABOL uses 1-based lines but 0-based
  columns") — asymmetric round trip, columns drift +1.
  (b) `src/lsp/lsp_workspace.ml:79` — `DocumentUri.t_of_yojson
  (\`String ("file://" ^ path))` raw concat.
  (c) `src/lsp/lsp_state.ml:38-40` — `set_initialization_options` returns
  a new record (`{ state with … }`) against a mutable-state API;
  `git grep set_initialization_options <pin> -- src/ test/` shows zero
  callers (definition + mli only).
- Fixes: (a) inverse adds 1 to lines only, columns pass through, with a
  comment stating the invariant; (b) `DocumentUri.of_path path`; (c)
  deleted from ml and mli. All three match the packet.
- Tests: `test_find_definition_column_round_trip` computes the actual
  0-based column of `MAIN.` in the fixture source and asserts
  `find_definition` returns exactly it (fail-before at pin: col+1);
  `test_workspace_uri_encoding` writes `probe file.cabol` (with a space),
  asserts the emitted URI percent-encodes (contains `%`, no raw space) and
  round-trips to the same path (fail-before at pin: raw concat left the
  space unencoded). (c) needs no test (dead-code deletion, zero callers
  verified at the pin).

## Gate-claim consistency (worker claims vs diff)

- Worker claims (commit `c421900d0`): "Suite result: 15/15 OK
  (OUNIT_RUNNER=sequential)" for `test/test_batch_cli.ml` — the suite list
  I read contains exactly 15 cases, matching the claim's inventory
  (F-01, F-03×2, F-04, F-08×2, F-02, F-06, F-09, F-10, F-11 + 4 pre-existing
  S7/exit-code cases). Consistent.
- Worker claims (commit `2c8ecd641`): new suites wired into the full
  `test/lsp` lane — verified in `test/lsp/dune`: both
  `test_document_sync` and `test_symbol_locations` added to the `(tests
  …)` stanza that runs under `@runtest` (build-and-run, not build-only).
  Consistent.
- Worker claims (commit `2f81e1c48`): "No golden deltas: no codegen
  changes" — verified: `git diff --stat 457b9f6eb 2c8ecd641 -- examples/
  test/golden/` (excluding corpus-idiomatic) is empty, and none of the four
  WO commits touches `examples/`. Consistent.
- Worker claims DEF-F-01 reproduction "exit 2" — consistent with the pin
  code path (Sys_error uncaught; pin `main` catches only
  Failure/Arg.Bad/Arg.Help, verified).
- The tests are CLI-level against the real `cabol.exe` via `CABOL_BATCH_CLI`
  (dune-provided path with an ad-hoc fallback), fixtures under the test's
  cwd — the packet's WO-F gate note ("existing test_batch_cli.ml only
  passes directories — extend it") is satisfied.
- I did **not** execute any build or test (read-only review law); the gate
  results are the worker's recorded claims, and my consistency check is
  diff-level only.

## Findings (exact corrections for the correction lane)

1. **[Medium] DEF-F-05: no regression test, no recorded justification.**
   Evidence: `git grep -n 'DEF-F-05\|DEF-F-07' 2c8ecd641 -- test/` returns
   no test hits (only src comments `src/batch_compile.ml:233` /
   `src/cabol.ml:587`); the `test/test_batch_cli.ml` suite (15 cases,
   listed at its end) has no symlink-cycle or unreadable-dir case; the
   commit messages claim tests only for F-01/02/03/04/06/08/09/10/11.
   Correction: add a CLI case using the WO's own `with_temp_tree` +
   `run_cli` harness — e.g. `Unix.symlink "." cycle` inside the fixture
   then `batch . --output-dir out` must terminate (exit 0/1, not hang) and
   not duplicate outputs; plus a `chmod 000` unreadable subdir asserting
   the `[BATCH-DIR-UNREADABLE]` warning (guard with the repo's
   platform/root skip pattern), or record an honest justification in the
   WO report.
2. **[Medium] DEF-F-07: no regression test, no recorded justification.**
   Evidence: same grep as above; blueprint's new validation path
   (`src/cabol.ml:587-606` at tip) is untested. Correction: a unit-level
   test that drives blueprint_command's (or an extracted helper's)
   validation on a hand-built structurally-invalid UPLC program, or an
   honestly recorded justification for why it is not testable at this
   layer.
3. **[Low] DEF-F-06: stale USAGE mention.** Evidence: `USAGE.md:87` and
   `USAGE.md:137` at `2c8ecd641` still document `--parallel`
   (`git grep -n -- '--parallel' 2c8ecd641`); the packet Fix says "remove
   the flag (and the USAGE mention)". Correction: delete/adjust those two
   USAGE.md lines (e.g. note parallel batch is a ROADMAP-deferred item).

Non-findings recorded for honesty:
- DEF-F-08 reuses a copy of `ensure_dir` in `Cli_support` instead of the
  packet-named `blaster_model_internal.ml` — justified: that module is
  `(private_modules …)` of `cabol_blaster` (`src/dune:16-17`), not
  referenceable from the `cabol` executable.
- DEF-F-11 implements the https?://-only shape (stricter than the packet's
  "or host/path" alternative) — satisfies the Fix's intent and the
  acceptance criterion.
- find_files' new `List.rev_append` ordering scrambles file order relative
  to readdir order — order was never a documented guarantee and nothing in
  batch depends on it (collision check and per-file compile are
  order-insensitive).

## Not checked

- `dune build -j 1` and `dune runtest` (packet WO-F gate) — not executed
  per this review's read-only law. Exact commands the worker claims green:
  `dune build -j 1 && dune runtest` (plus the targeted suites:
  `dune exec test/test_batch_cli.exe` with `CABOL_BATCH_CLI` set by the
  dune stanza, `OUNIT_RUNNER=sequential`, and the `test/lsp` lane).
- Live LSP probe for DEF-F-12 acceptance:
  `bash scripts/lsp_probe.sh examples/complex/name_registry.cabol` after a
  build — worker-reported result (definition on REGISTRY-SCRIPT → null,
  NAME-REGISTRY → valid range) not independently executed; semantics
  verified at unit level in `test/lsp/test_symbol_locations.ml`.
- Actual fail-before executions of the new tests against the pin tree
  (would need a build at `4bb9e39c…`); fail-before was assessed by reading
  the pin code paths, which are conclusive (Sys_error crash for F-01/F-08,
  exit-0 acceptance for F-04/F-06/F-11, missing file:line:col for F-09,
  exit-0 empty artifact for F-10, dummy_loc symbols for F-12,
  Invalid_argument/mis-offset for F-13, +1 column for F-14).
- `test/lsp` legacy build-only executables — not re-reviewed (unchanged by
  this WO except the dune additions).

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), reasoning
max, fresh context. Review provider per the user's 2026-09-28 direction
(fourth substitution, CLAUDE.md — GLM-5.3 for the defect-remediation
per-WO reviews after the Kimi allowance was exhausted; packet §2 names
GLM-5.3 as the fallback). Date 2026-09-28. Reviewer is not the author of
any WO-F commit (workers: GLM-5.3-Flash per the dispatch record).
