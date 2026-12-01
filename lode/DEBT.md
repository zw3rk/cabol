# CABOL Technical Debt

> Last updated: 2026-06-17 (deep code audit appended a "## Code
> Audit (2026-06-17)" section below; correctness findings are in
> GAPS.md as AUDIT-C1/C2/C3/C5).

**2026-05 cleanup:** `src/lsp/analysis_engine.ml` and four stale test
files (`debug_parse.ml`, `trace_parser.ml`, `test_paren_lexer.ml`,
`test_parser_fix.ml`) were deleted. The dead-code section below
reflects the pre-cleanup state for historical context.

## Code Audit (2026-06-17)

Structural / dead-code / maintainability findings from the
whole-codebase audit. Correctness findings live in
`GAPS.md` ("## Code Audit (2026-06-17)").

### AUDIT-C4 (structural) — optimized UPLC is never re-validated — **RESOLVED**

`cabol.ml` ran `cps_validator` (pre-codegen) and `structural_validator`
on the **pre-optimization** UPLC, then optimized and wrote output with
no further validation, so a structural defect from an optimizer bug
(see GAPS AUDIT-C2/C3) could ship silently. **Fixed:** both `compile`
paths now re-run `Structural_validator.validate_program_structure` on
the post-optimization term and abort with a "compiler bug" diagnostic
if it reports errors. (The `run`/`batch`/LSP paths still validate only
pre-optimization; the deploy-artifact `compile` path is the one that
matters and is now covered.)

### AUDIT-D1 (dead code) — unreachable paths in the CPS/codegen layer — **RESOLVED**

After the AUDIT-C1 rewrite, value-`EVALUATE` desugars to `if`-chains and
nothing constructs `TCase` or `TRecord` from source any more, so the whole
pattern-matching/record family was dead. **Removed 2026-06-17:**

- The `TCase` AST node, the `pattern` type (`PVar`/`PValue`/`PWildcard`),
  and the `TRecord` node — dropped from `cps_ast.ml`/`.mli` and from every
  handler across `cps_pp`, `cps_validator`, `field_analysis`,
  `transform_perform`, `transform_utils`, `optimize`, and
  `codegen_textual` (plus the test-side term walkers). This also removed
  the `PVar` always-true arm and the `VBool → EqualsByteString`
  placeholder (was GAPS AUDIT-C5).
- `codegen_textual`'s `fresh_var` (with the never-hit `"x_0"/"y_1"/"z_2"`
  magic prefixes), `codegen_counter`, and `reset_codegen_counter` — the
  sole caller was the now-removed `TCase` codegen; the counter-reset call
  sites in `cabol.ml`, `compile_helper.ml`, and two tests were dropped.
- `Env.lookup_var` (never called) plus the now-inert `Env.vars` field and
  `Env.bind_var` — the textual codegen reads names directly, so the
  five `bind_var` call sites collapsed to plain `env` threading.

Verified output-neutral: the `evaluate_range_test` golden UPLC and source
map are byte-identical before/after (only the map's `file` field varies
with the `-o` path); build + `@runtest` green.

Not removed (separate concern): the `ChurchEncoded` branch of the live
`TSelect` codegen and its `value_encoding`/`var_encodings` plumbing. It is
a dead *branch* within live field-access code (WS field access uses
qualified flat bindings, not `TSelect` on church pairs), but removing it
means collapsing the two-variant `value_encoding` type — tracked as a
smaller follow-up.

### AUDIT-D2 (quality) — `failwith` for user-reachable errors drops location — **RESOLVED**

`transform.ml` hex/UTXO helpers and the unsupported selected-reference
comparison raised plain `Failure`, surfacing as `"Error: <msg>"` with
no line/col. **Fixed:** added a `Located of loc option * string`
variant to `Transform_error` (+ `raise_located`) that formats as
`file:line:col: msg`, and routed the four sites through it using
`!Transform_utils.current_stmt_loc`. The selected-reference comparison
already ran under the preamble's `with_stmt_loc`; SELECT-clause lowering
(`wrap_select_stmts`) is now wrapped in `with_stmt_loc
prog.environment.loc` so SELECT hex/UTXO errors carry a location too.
Verified: an odd-length `SELECT … UTXO-REFERENCE` now reports
`<file>:<line>:<col>: Invalid hex string (odd length): …` instead of a
bare `Failure`. (`select_stmt` carries no per-clause loc, so the anchor
is the ENVIRONMENT DIVISION; the offending hex string in the message
pins the exact clause. Per-clause column precision would need
node-wrapping `select_stmt` in the parser — a future refinement.)

### AUDIT-M1 (maintainability) — Blaster generator split; public API narrowing pending approval

The generator had grown to 15,756 lines in one installed module. On
2026-08-23 it was split at one-way dependency seams into eight private
modules: model/support, operand lowering, theorem model, validation, spec
emission, predicate lowering, theorem emission, and scaffold/manifest
emission. `blaster_gen.ml` is now a three-line compatibility facade, so
existing `Cabol_blaster.Blaster_gen` clients keep the same inferred API.

The split is mechanical and output-preserving. A dedicated identity gate
generates all 24 CTF/bank proof projects and checks a length-prefixed SHA-256
of every relative path and file byte; all 24 match the pre-split baseline.
The 473 focused generator tests, install build, manifest validator, status
validator, and all 234 shell-generation/manifest checks also pass. A cold
bounded `make test-blaster` run reached Lean target 248/302 before its
1,200-second outer limit; it reported no CABOL or generated-project error.

One item remains: add a small explicit `.mli` for the installed facade.
That would intentionally remove hundreds of currently inferred exports and
is therefore a breaking public API change. It needs user approval. Until
then the private implementation split is complete, but the compatibility
facade deliberately preserves the old surface.

### AUDIT-M2 (docs) — `lode/STATE.md` had degenerated (3,341 lines) — **RESOLVED** (relapsed once; re-trimmed 2026-08-22)

It had become an append-only Blaster changelog (~3,100 lines) with the
status snapshot and feature matrix buried. **Trimmed 2026-06-17** to 218
lines: the snapshot and the structured Feature Status matrix are kept; the
per-operand changelog narrative was removed with a pointer to `git log`,
the `SESSION-*` handoff docs, `ROADMAP.md`, `GAPS.md`, and `DEBT.md` for
detail/open-items. STATE.md is once again a readable status doc.

**Relapse and re-trim (2026-08-22, adversarial review S8):** the file
regrew to 10,069 lines of dated Blaster/Midnight narrative before the
2026-08-21 review. Re-trimmed to a 340-line living snapshot (header
conventions, current state, Blaster registry pointer, recently shipped
incl. the 2026-08-21/22 fix wave, condensed Midnight status, feature
matrix; corpus counts refreshed). The header now states the trim
conventions explicitly so the next relapse is visible against them.

### AUDIT-M3 (testing) — aggressive optimizer passes lacked a semantic safety net — **RESOLVED**

The pluc accept/reject suite ran only at O1 (`test_o3_correctness.sh`
smoke-compiled at O3 but then ran the O1 suite, so it never actually
exercised O3 accept/reject). **Fixed:** the pluc integration's compile
opt level is now parameterized via `OPT_LEVEL` (default 1), and
`scripts/test_opt_differential.sh` (`make test-opt-differential`) reruns
the SAME labelled valid/invalid ScriptContext fixtures at two opt levels
and asserts the per-test accept/reject outcome is identical between them.
Default is **O1-vs-O3**: O1 runs none of the aggressive passes, so the
O1↔O3 delta is exactly those passes (GAPS AUDIT-C2/C3 — beta, CSE,
float-inward, forced-builtin hoist), and O1 UPLC stays small enough to
evaluate quickly; `LO=0` selects a full (much slower) O0-vs-O3 run. The
script reverts the golden/example artifacts the suite regenerates at each
level. A pure generic-input differential was tried first and rejected: on
inputs that are not valid ScriptContexts, O0 eagerly destructures and
faults while O3 dead-code-eliminates the unused destructuring, producing
benign `O0=err / O3=ok` divergences — so a sound differential must use the
shared fixtures, as M3 specified.

## Dead Code

### Stale Test Files (Resolved)

The 4 unreferenced `.ml` files (`debug_parse.ml`, `test_paren_lexer.ml`,
`test_parser_fix.ml`, `trace_parser.ml`) were deleted in the 2026-05 cleanup.

The 6 manual-only `(executable)` debug targets in `test/dune`
(`debug_lexer`, `test_lexer_debug`, `test_parser_debug`,
`test_parser_raw`, `test_with_all_divisions`, `test_level88_debug`) —
which compiled but never ran in any `(test)` stanza — were **deleted
2026-06-17** along with their `.ml` files. `test/dune` now contains only
`(test)` stanzas; the parser/lexer behavior those tools spot-checked is
covered by the real `(test)` suite (`test_pic_parsing`, `test_parser`,
`test_features`, …). Build + `@runtest` green afterwards.

### LSP Analysis Engine Dead Code (Resolved)

`src/lsp/analysis_engine.ml` was deleted in the 2026-05 cleanup
(confirmed absent 2026-06-17).

---

## Resolved Dead Code

Previously identified dead code has been cleaned up:

| Item | Resolution |
|------|-----------|
| Abandoned CPS variants (transform_fixed/refactored/loc, cps_ast_loc) ~1,384 lines | Deleted |
| Sourcemap viz proliferation (6 variants → 1) ~1,853 lines | Consolidated to single `sourcemap_viz.ml` |
| Parser dead files (parse_enhanced.ml, error_report_enhanced.mli) | Deleted |

---

## Global Mutable State

### Counter State (CPS/UPLC Name Generation) — accepted by design

Currently LIVE in the compiled library set (per `src/cps/dune` and `src/uplc/dune`):

| Location | Variable | Type | Purpose |
|----------|----------|------|---------|
| `transform_utils.ml` | `var_counter` | `ref int` | Source of every fresh CPS variable / continuation name; consumed by `fresh_var` and `fresh_cont` |
| `transform_utils.ml` | `current_stmt_loc` | `loc option ref` | Holds the loc of the statement currently being transformed so freshly-minted names can be associated with it in `fresh_var_locs` |
| `transform_utils.ml` | `fresh_var_locs` | `(string, loc) Hashtbl.t` | Per-name table of synthesized-name → use-site loc, consumed by the source-map layer |
| `transform_utils.ml` | `data_bound_names` | `(string, unit) Hashtbl.t` | Names bound to raw Data by data-constr CALLs; consulted by the operand lifter |
| `span_tree_enhanced.ml` | `span_counter` | `ref int` | Span ID generation for the source-map layer |
| `uplc_ast.ml` | (name counter via `reset_names`) | internal | UPLC name interning |

**Reset surface (shrank 2026-06-17):** `Cabol.reset_all_counters` (CLI compile /
LSP-server initialize) and `Compile_helper.compile_to_uplc` (LSP
`cabol.compileToUplc`) both call `Transform_utils.reset_var_counter` (clears
`var_counter`, `current_stmt_loc`, `fresh_var_locs`, `data_bound_names`),
`Span_tree_enhanced.reset_span_counter`, and `Uplc_ast.reset_names`. The
`codegen_textual.ml` `codegen_counter` and its `reset_codegen_counter` were
**removed** in the AUDIT-D1 cleanup (their sole consumer, the `TCase` codegen,
is gone), so the reset surface is now three calls instead of four.

Historic counters in `cps_ast.ml` (`fresh_var_counter`, `loop_counter`,
`fresh_cont_counter`) and `statement_locations.ml` were removed when those modules
were retired during the 2026-05-17/18 dead-code sweep.

**Decision: keep the reset approach (WONTFIX the state-monad refactor).** Threading
a counter through every CPS/codegen function (or a state monad) would touch the
entire pipeline for marginal benefit. Correctness is already guaranteed by the
`determinism` property test (`test/property/`), which compiles each corpus contract
twice in one process and asserts byte-identical output — any missed reset or
iteration-order leak fails it immediately. The residual risk ("a new compile entry
point forgets to reset") is mitigated by there being exactly two entry points, both
documented here, and by that same property test. Not worth a pipeline-wide refactor.

### Acceptable Mutable State

- **CLI Arguments** (`cli_args.ml`) — 16 `ref` variables, standard OCaml `Arg` pattern
- **LSP Server State** (`cabol_lsp_server.ml`, `lsp_state.ml`) — inherent to LSP protocol
- **Optimization Statistics** (`cps/optimize.ml`) — diagnostic counters, intentional
- **Source Map Builders** (`source_map_v3.ml`, `position_tracker.ml`, `span_final_complete.ml`) —
  performance-justified incremental building

---

## Design Issues

### DEBT-D1: Monolithic CPS Transform (decomposed; core still large — accepted)

The original ~1,492-line `transform.ml` has been decomposed into seven
focused sub-modules, each well under the guideline:
- `transform_expr.ml` — expression/condition transformations
- `transform_validate.ml` — VALIDATE/ASSERT/INSPECT transformations
- `transform_context.ml` — V3 ScriptContext role assignment
- `transform_perform.ml` — PERFORM stmt + paragraph markers + loop helpers
- `transform_evaluate.ml` — EVALUATE / WHEN dispatch
- `transform_v3_helpers.ml` — V3 field/destructuring primitives (`bind_primop`, …)
- `transform_utils.ml` — fresh names, sequencing, list-update helpers
- `desugar.ml` (2026-06-17) — pre-CPS AST normalization (NNF)

**Status (corrected 2026-06-17 — the prior "1,025 lines" figure was
stale):** `transform.ml` itself is **~2,705 lines** and remains over the
1,000-line soft guideline. Its remaining responsibilities are the core
mutually-recursive statement/expression transform plus DATA-division
processing, the V3 preamble assembly, SELECT / reference-input lowering,
CALL dispatch, and STRING/UNSTRING/SET/SEARCH/MOVE-CORRESPONDING.

**Decision: accept the current decomposition; treat a further split as an
opportunistic, dedicated refactor (not rushed).** The natural next chunk —
SELECT / reference-input lowering (`hex_to_bytes`,
`bind_reference_input_lookup`, `wrap_select_stmts`, ~580 lines) — is
cohesive but back-references transform-core helpers (`assign_linkage_roles`,
`apply_filters`, `bind_byte_string`), so a clean extraction needs the same
callback plumbing the existing sub-modules use and full pluc/Blaster
re-verification. That is correctness-critical, slow-to-verify work best
done as its own reviewed change rather than bundled into an unrelated
session. The file is large but organized (every top-level `let` is a single
focused transform), so the maintainability cost is bounded.

### DEBT-D2: Missing Desugaring Stage (Resolved 2026-06-17)

The pipeline previously had no explicit desugaring pass between parsing and CPS
transformation — the CPS transform handled every lowering directly.

**Resolved:** added `src/cps/desugar.ml`, an explicit AST→AST stage, and wired
`Desugar.desugar_program` into `Transform.transform_program` (the single
chokepoint every compile path shares, so CLI / batch / LSP all get it). The
stage currently rewrites conditions to negation-normal form (push `NOT` to the
atoms via De Morgan + comparison-operator negation; fold double negations and
negated boolean literals). It is behavior-preserving (CABOL conditions are total
booleans) and loc-preserving (rewritten nodes keep their source locs and leaf
operands are untouched), so source maps are unaffected. Verified by the property
suite and pluc accept/reject on the two contracts it actually rewrites
(`hello_validator`, `hello_pluts`).

The broader migrations the original entry imagined (VALIDATE SIGNATURE loop
expansion, SEARCH expansion, complex statement lowering) can now move into this
stage incrementally; the architectural gap — "no desugaring stage exists" — is
closed.

### DEBT-D3: cps_ast.ml Mixed Concerns (Resolved 2026-05-18)

The original concern was "types + counters + constructors +
utilities all in one module". The audit revealed the
non-types content was largely DEAD:

- `fresh_var` / `fresh_cont` + counters + `var_names` /
  `loop_var_names` pools — never called externally (every fresh
  name in the pipeline flows through `Transform_utils.fresh_var`).
- `is_value`, `free_vars`, `bound_vars_pattern`, `subst` — zero
  callers anywhere in the source tree.
- `reset_fresh_vars` / `reset_fresh_conts` — called by
  `cabol.ml`'s `reset_all_counters` and `transform.ml`'s
  `transform_program`, but reset counters that were never
  incremented (the dead fresh-name pool).

Removed ~140 lines of dead code from `cps_ast.ml` and the
corresponding declarations from the `.mli`. `cps_ast.ml` now
holds only types and smart constructors — its intended
responsibility. No new modules created; the "split into
cps_names.ml / cps_builders.ml" recommendation became moot
once the dead-code chain was removed.

### DEBT-D5: Inter-Stage Validation (Resolved — 2026-05-19)

Three stages of validation now run between the major compilation
phases:

- Post-parse semantic validation (`validator.ml`).
- **CPS well-formedness (`cps_validator.ml`)** — runs after CPS
  transform + optimize, before UPLC codegen. Reports both free
  TVars (with the original CABOL identifier still in scope) AND
  free continuations. Lambda-builtin pattern (`TApp (TValue
  (VBuiltin "lambda"), [TVar param; body])`) is handled
  correctly so the lambda parameter binds the body.
- Structural validation against UPLC before UPLC-level
  optimization (`structural_validator.ml`).

Free continuations were historically skipped because the
CondCompare / CondContains / CondIn / CondIdentifier / PERFORM
VARYING transforms emitted unbound conts and relied on a
defensive codegen TPrimApp fallback. As of 2026-05-19 all six
transforms wrap their primops in identity continuations, the
codegen fallback is tightened to a hard lookup, and the
free-cont check runs unconditionally — any future report is a
real compiler bug.

Resolved 2026-05-19 (re-audit). The previously-flagged
"field-analysis coverage check" turns out to be redundant: the
existing failure surfaces already cover every name-resolution
gap end-to-end:

- An unresolved CABOL identifier in an expression / condition
  surfaces as a free `TVar` in the CPS IR and trips the
  cps_validator's free-vars check (with the original CABOL
  identifier still in scope for the diagnostic).
- A TSelect path that field_analysis can't resolve raises a
  loud `failwith` at `codegen_textual.ml`:314-318 with the
  record name + field path — not silent.
- A free Var that survives into UPLC trips the
  structural_validator before UPLC-level optimization can mask
  it via dead-binding elimination.

The primop-desugaring check is moot — PGt / PGte / PNeq were
removed from the constructor list, so a leftover is impossible
at the type level. Nothing actionable remains on this debt entry.

### DEBT-D6: Menhir Parser Conflicts (Audited 2026-05-19)

**Superseded audit 2026-06-04.** Fresh `dune build @check`
reports 3 shift/reduce conflict states and 6 reduce/reduce
conflict states (162 reduce/reduce conflicts total). The current
`src/parser/parser.conflicts` file emits 8 representative explained
blocks. They are documented in `docs/PARSER-CONFLICTS.md`:
NOT inside nested `ON SIZE ERROR` handlers, condition atom vs
operand ambiguity for TRUE/FALSE/IDENTIFIER, and boolean `SET`
vs operand `SET`. Current tests do not surface ambiguous behavior.
Re-audit when grammar work touches those areas.

Historical 2026-05 audit:

`menhir --explain` reports four distinct conflicts in
`parser.mly`. All four are benign and intentional under the
default resolution; the audit walks each one with the
`parser.conflicts` excerpt in `_build/default/src/parser/`.

**Conflicts 1, 2, 4 — shift/reduce on NOT after ADD/SUBTRACT/
COMPUTE in `ON SIZE ERROR` clauses (3 conflicts, 1 token each):**
After parsing `<arith-stmt> ON SIZE ERROR <inner-stmt>`, the
parser sees `NOT` and could either:
- reduce the inner statement (so NOT belongs to the outer
  context — wrong, because we're still inside the arith-stmt's
  size-error block), or
- shift `NOT` into a `NOT ON SIZE ERROR` clause for the inner
  statement (correct for nested arith).
Menhir's default is to shift, which matches the COBOL author's
intent: the NOT pairs with the innermost open `ON SIZE ERROR`
context. No grammar change needed.

**Conflict 3 — reduce/reduce in state 357 (1 conflict, 22
lookahead tokens):** After reading `IF LPAREN IDENTIFIER`, two
reduction rules could fire:
- `condition_term -> IDENTIFIER` (the identifier IS a
  boolean condition like a level-88 flag), or
- `operand -> IDENTIFIER` (the identifier is part of an
  arithmetic-expression-with-comparison inside the parens).
The 22 tokens are every lookahead that could follow either
production (RPAREN closing the paren, plus every statement-
starting keyword that could begin the next IF-body statement
after the implicit close). Menhir picks the first-declared
production (`condition_term`). For `IF (FOO)` with FOO a
condition-name, this is right; for `IF (FOO < 1)` the operand
path wins via the subsequent comparison operator, so the
first-declared default doesn't cause practical breakage.

**Conclusion:** All 4 conflicts have correct default
resolutions. No grammar refactor needed. `--explain` stays on
in `src/parser/dune` so the conflicts report is regenerated
on every build for future audits.

### DEBT-D9: PERFORM compiles by exponential body inlining (CU-229 does not finish)

`transform_procedure` (`src/cps/transform.ml`, stage 2–3) resolves
each `PERFORM <paragraph>` marker by splicing the target paragraph's
full CPS body at the site (`substitute_paragraph_markers`,
transitively through a fixed-point over all bodies). Term size —
and transform/optimizer time — grow exponentially in PERFORM call
depth times per-level fanout. CU-229 (17 paragraphs, 105 PERFORM
sites, call depth ~7 through the FOLD-SPARSE-16/8/4 chain) never
finishes: `cabol cps` sits in the transform phase past a 600 s cap
(9m44s CPU; controller baseline: over 40 minutes for `compile`).

Measured 2026-10-15 with `CABOL_PHASE_TIMINGS=1` (`cabol cps` =
transform + CPS-opt-O1, 600 s cap each; depth variants stub
successive FOLD-SPARSE levels with `CONTINUE`):

| variant | transform | cps-optimize | total | CPS bytes |
|---|---|---|---|---|
| D3 (fold-16/8/4 stubbed) | 1.28 s | 13.7 s | 15.2 s | 4.7 MB |
| D2 (+fold-16 live) | 15.4 s | 108 s | 124.5 s | 36.9 MB |
| D1 (+fold-8 live) | 75.8 s | >524 s (cap) | >600 s | — |
| full CU-229 | >600 s (cap) | — | >600 s | — |

Each restored level multiplies time/size ~5–12x. Parse is 0.16 s;
the backend (UPLC opt/emit) is never reached.

Superseded for cycles (lane 86 r23): paragraphs in a PERFORM cycle
now compile to shared call/return through one fixpoint per cycle
(WORKING-STORAGE threaded as state, depth bounded by the on-chain
budget), so cyclic expansion no longer hangs or refuses unlocated.
Mitigation history: the `compile-examples` target carries a
per-file timeout (`COMPILE_EXAMPLES_TIMEOUT_SECONDS`, default 300)
so a hang reports as a named failure instead of blocking `make
test`.

Fixed 2026-10-18: hybrid PERFORM (user decision 2026-10-18; branch
`family/perform-calls`, commits `5aee02115`, `3d8257d0f`,
`a78255fdc`).

Measurement first, via a default-off diagnostic
(`CABOL_DEBUG_PERFORM_SIZES=1` prints one stderr line per paragraph;
output unchanged): for every paragraph of every `examples/**/*.cabol`
program using PERFORM (111 files, 460 paragraphs, all DAGs — no
cycles), (a) the number of PERFORM sites reaching it and (b) its
fully pasted CPS size (own body plus transitive callees).

Budget S = 7000 CPS nodes: 35% above the largest multi-site pasted
paragraph of any program that compiles today (CU-044
`VALIDATE-POOL-UPDATE`, 5185 nodes, 3 sites) and 26% below the
smallest paragraph CU-229 must share (`FOLD-SPARSE-16`, 9413 nodes,
42 sites). The open interval (5185, 9413) holds no multi-site
paragraph (5 in-gap paragraphs all have exactly 1 site), so no
compiling program changes form.

Rule: a paragraph becomes ONE shared function iff it is reached from
>= 2 PERFORM sites AND its fully pasted size exceeds S; every other
paragraph is pasted exactly as before through the same code path, so
programs under the budget keep byte-identical UPLC. A function
paragraph takes every WORKING-STORAGE/LINKAGE variable it reads or
writes (transitively, whether callees are pasted or functions) as
value parameters and returns every variable it writes (transitively)
through its continuation, rebound at the call site to the same names;
a closure never reads a WS variable from its definition site.
Functions are defined once, callees before callers, keeping the CPS
continuation-binding invariant. Test-only override
`CABOL_DEBUG_PERFORM_CALL_BUDGET=<n>` replaces S (`n=0`: every
paragraph reached from >= 2 sites becomes a function); default-off,
default output unchanged. The budget S governs non-cyclic sharing
only: paragraphs in a PERFORM cycle always take the shared
call/return path regardless of S (lane 86 r23).

CU-229 now compiles: `-O 1` transform 0.9 s, ~7.5 s CPU, 5.2 MB;
`-O 3` transform 0.7 s, uplc-opt 13.7 s, 3.4 MB; both pass
`pluc --parse-only`. Checks: 246/246 corpus UPLC byte-identical,
66/66 cost-manifest identical, forced-budget (`=0`) suites match
default pass/fail, 4 new regression tests in
`test/reg_D9_perform_calls.ml`.

Still pasted, by design: single-site paragraphs (a call would add
overhead with no sharing); multi-site paragraphs at or under S
(output must stay byte-identical); bodies that cannot be functions —
non-terminal-VUnit exits (DEF-B-01 loop-application/THalt forms),
mixed-case parameter collisions, and single
statements whose pasted expansion exceeds one body chunk for a
paragraph that cannot become a function — each reported with a
`cabol-perform-punt` stderr line only behind
`CABOL_DEBUG_PERFORM_PUNTS=1` (successful compiles stay silent).

Round-1 independent review (REVISE, findings F1-F10) addressed
2026-10-19 on `family/perform-calls` (`3eaf551b`, `11b706ff`,
`686ae64d`, `9b8d403e`, `eb2cc30f`, docs `3f22bf9d`; review dossier
`9baa9eef`). Per finding (mechanism; regression in
`test/reg_D9_perform_calls.ml` unless noted): F1 transitive reads
through pasted and selected callees (`transitive_reads`; forced
A(14)/R(15)/R(0) with default parity). F2 located markers, THRU,
pasted callers, loop-tail calls (hole threading in
`resolve_function_markers`; forced A(8)/R(9) THRU, A(2)/R(3)
main-plus-caller, A(4)/R(5) loop tails). Two further defects found
while verifying: a compound marker term in `TLet` value position
kept the nested hole and the sibling, running the rest twice with
the stale copy winning — the sibling is now dropped when the hole is
embedded (`hole_used`); a single `PERFORM` statement pasting more
than one 1500-node chunk is promoted to a function, else its caller
is punted (fixpoint in `select_functions`). F3 caller rejection
after a loop-ending function runs (forced A(1)/R(2),
A(8)/R(9)). F4 zero-result functions delay the caller continuation
(error order preserved: both modes `Encountered error term`). F5
halting paragraphs stay pasted (byte-identical; never
`(con integer 37)`). F6 generated names use `__cabol_perf_*`
prefixes, unspellable under `identifier = letter alphanumeric*`
(structural binder test plus old-prefix parity). F7 (contract
clarified by the controller 2026-10-19): the function form is a size
optimization of the pasted form, so its behaviour equals the pasted
form's for every program, including LINKAGE. In the pasted form (and
the reference compiler) a MOVE to a LINKAGE item is not seen by later
reads — they read the script-context field chain again — so LINKAGE
reads arrive as unwrapped value parameters while directly-written
leaves keep field chains in both forms, and LINKAGE-writing
paragraphs are shared, not punted, with identical verdicts. Audited:
no code exists solely to make LINKAGE writes visible that changes
behaviour — returned/rebound LINKAGE leaves are structurally uniform
but observably a no-op, since no read resolves through the rebound
names. LINKAGE write visibility itself is a pre-existing language
question outside this change. Regressions pin forced == default ==
reference on the f7-observe programs (two calls, transitive
OUTER/CHANGE, VARYING loop: 666 for input 6, 866 for input 9) on a
verified function path (forced artifacts contain
`__cabol_perf_fn_` bindings). F8 every
`cabol-perform-*` stderr line is gated behind
`CABOL_DEBUG_PERFORM_PUNTS=1` / `CABOL_DEBUG_PERFORM_CALLS=1`
(silent otherwise). F9 each PERFORM's source location rides its
markers into every call and continuation (both call sites map to
their PERFORM lines, the shared body keeps the callee line). F10
statement-level chunking plus callee promotion: `large_nested_read`
went from 637,538 B failing `Term nesting too deep` to a parseable
artifact accepting 14 and rejecting 15.
Evidence (fixed `pluc`): forced/default parity on every reviewer
probe; `IDENTITY SUMMARY 48 48 48`; `EXTENDED SUMMARY 18 18 18`;
`MANIFEST programs 66: identical 66`; census 682/658/32 (one fewer
than round-1: CU-166's halting paragraph is now correctly punted by
the F5 guard instead of wrongly shared); CU-229 at -O 1 (647,322 B)
and -O 3 (428,468 B), both `pluc --parse-only` clean.
`test/reg_D9_perform_calls.ml`: 21 tests green
(`OUNIT_RUNNER=sequential`, real `pluc`); also green:
`reg_WOB_perform_rest` (2), `reg_WOB_optimizer_parity` (5),
`reg_M14_sourcemap_provenance` (3),
`reg_H4_perform_until_mutations` (2, 1 skip), `test_call_cps`
(286). Every new regression fails on the round-1 binary
(`311a4477a` worktree build) at the documented point — except, per
the REVIEW-R2 discrimination check, the read-only F7 assertions,
which also pass the retained round-1 artifacts (they pin parity, not
a bug capture).
Left as-is (pre-existing pasted-form defects, recorded not fixed):
EXIT PERFORM as a loop-body tail, non-terminal paragraphs losing
writes, and `if_loop_reject_rest` bypass (forced behavior matches the
round-1 table; pinned by `left-exit` / `left-tail-loop`
characterizations); VARYING/UNTIL pasted loop tails in default mode.

Round-2 independent review (REVISE; F5, F7, F10 remain open —
dossier `lode/critical-review/perform-calls/REVIEW-R2.md`) addressed
2026-10-19 (`6ea46c579`, `42e0101f8`, `e374060f2`, `caf3e1e6f`). F5:
the THalt guard now applies through the source-level callee closure —
a paragraph whose resolved body can reach THalt through pasted
callees stays pasted — closing the transitive mutating-GOBACK bypass
in forced and default (shipping-budget) modes; regressions pin
byte-identity plus reject/no-37 for the transitive and 1,200-ADD
shipping shapes. F10: candidates whose largest single top-level
statement alone exceeds the body-chunk budget (pro-rata own-size by
leaf count) or nests past the parser-safe depth stay pasted,
cascading to their callers; generated binders are minted only for the
final selection, so fully-punted programs are byte-exact pasted
output (`nested_if_1600`, both F5-transitive probes byte-identical to
the reference in all modes at both levels). F7: contract clarified —
the function form equals the pasted form including LINKAGE (writes
invisible; reference agrees 666); regressions pin 666/866 on
verified function paths; write visibility is a pre-existing language
question outside this change (see the F7 note above).
Evidence (fixed `pluc`): reviewer round-1 table 56 rows, 168/168
compiles, 168/168 parse-only, default == reference verdicts
everywhere, forced differing only on the 14 known left-as-is rows,
52/56 default == reference bytes (the 2 intentionally-shared large
programs); round-2 F5-transitive, F5-shipping, F7-observe and large
probes all match the reference (flat_3200 and cascade_halt_1600
verdicts kept); corpus 246/246 byte-identical UPLC at -O 3 with
CU-229 the sole candidate-only file; cost manifest 66/66 identical.
CU-229 compiles at -O 1 (2,788,243 B, 5.3 s) and -O 3 (1,822,463 B,
22.4 s), both `pluc --parse-only` clean — an A/B against `bb6f2f8d7`
gives identical sizes on both trees, superseding the round-1 sizes,
which reproduce on neither. `test/reg_D9_perform_calls.ml`: 27 green
(`OUNIT_RUNNER=sequential`, real `pluc`); also green:
`reg_WOB_perform_rest` (2), `reg_WOB_optimizer_parity` (5),
`reg_M14_sourcemap_provenance` (3),
`reg_H4_perform_until_mutations` (2, 1 skip), `test_call_cps`
(286). The new F5-transitive (forced, shipping) and F10-nested
regressions fail on `bb6f2f8d7` at the documented point (forced
`(con integer 37)`; 645,697 B `Term nesting too deep`, both recorded
against pre-fix binaries); the F7-observe parity pins pass before
and after by design. USAGE unchanged (no flags or commands changed).

Amendment (2026-10-24) — LINKAGE write visibility DECIDED by the user:
a write to a LINKAGE item is a located compile error (CBL-57, Cardano
target only). LINKAGE items are read-only transaction inputs; a program
that needs a changed value copies it into WORKING-STORAGE first. The
F7-observe and rebound-sharing pins above are converted from
forced == default == reference parity pins to refusal pins (the old
666/866 and rebound verdicts are recorded in the converting commits);
the seven incidentally-writing `test/contracts` fixtures are rewritten
to the WORKING-STORAGE copy pattern with regenerated goldens, and the
pre-rewrite `loop_test.cabol` text stays pinned as refused. Under
MIDNIGHT-ZKIR-V1 LINKAGE holds ENTRY-POINT USING arguments and GOBACK
RETURNING outputs and writing them stays legitimate (CBL-57 is gated
on `compiler_target = CardanoUplcV3`; the Midnight toolchain is not
needed to show this — the gate is in `validate_program`). Commits
`ffd3f3749` (refusal + per-write-form regressions), `5e58cbd77`
(F7/rebound refusal pins), `6ed0a8368` (Cardano-only gate + Midnight
Valid pins), `3fc4c9f9f` (Midnight/computed/original-text pins),
`e93dbf881` (fixture rewrite + goldens). Register: CBL-57 (one code;
lane 12 owns CBL-58+).

---

## Resolved Design Issues

| Issue | Resolution |
|-------|-----------|
| DEBT-D4: Hardcoded TSelect fallback (specific field-name → index) | Replaced with a compilation error when field analysis can't resolve a path; commit `a0aa34d` (2026-02). DEBT.md tracker was stale; cleaned up 2026-05-17. |
| DEBT-D6: Suppressed OCaml warnings (-w -32-27-26-33-36) | All warnings re-enabled and fixed |
| DEBT-D7: Scattered test files | Consolidated to test/ with dune integration |
| DEBT-D8: Bare `$startpos`/`$endpos` in parser.mly | Audited 2026-05-18 — all 70 bare uses span the full rule and correspond to the resulting AST node's extent. Productions that needed a sub-token span (move source, add source, perform from_val/by_val, etc.) ALREADY use `$startpos(name)`. No mechanical replacement is warranted; the bare form is the correct idiom for whole-rule node locations in this grammar. |

---

## Duplication

### Location Tracking (Resolved 2026-05-17)

Five modules used to coexist for location tracking. An audit showed
the chain was dead end-to-end except for the live
`Add_locations_enhanced` consumer used by `cabol.ml`,
`batch_compile.ml`, and `span_final_complete.ml`:

- `loc_wrapper.ml` (17 lines) — only referenced by `cps_loc_ast.ml`.
- `cps_loc_ast.ml` + `.mli` (103 lines) — only referenced by
  `add_locations.ml`.
- `add_locations.ml` + `.mli` (203 lines) — only referenced by
  `statement_locations.ml`.
- `statement_locations.ml` + `.mli` (186 lines) — neither
  `collect_statement_locations` nor `collect_all_locations` had
  external callers; the only external touchpoint was
  `Statement_locations.reset_statement_counter ()` in
  `cabol.ml`'s `reset_all_counters`, which reset a counter
  consumed only by the dead `fresh_stmt_id`.

Net: ~509 lines of dead OCaml deleted, plus 4 module entries
removed from `src/cps/dune` and one stale counter-reset call
removed from `cabol.ml`. `Add_locations_enhanced` is now the
sole location-tracking module, with `build_enhanced_loc_map`
and `build_split_loc_map` covering both legacy callers and the
GAP-L10 use-site/decl split.

### Pretty Printer (Resolved 2026-05-18)

`uplc_pp_compact.ml` reimplemented the entire builtin-type / data /
constant / term / program walk on a [Buffer]-only path to avoid the
[Format] machinery's wrap behaviour. Replaced with a single
`Uplc_pp.string_of_program_compact` entry point that reuses the
existing [Format]-based printer with margin and max_indent both
pegged to ~10^9 — every `@[<hv N>]` box stays horizontal regardless
of nesting depth.

Output differs slightly from the old form (multi-arg `[f x y z]`
applications instead of binary `[[[f x] y] z]` nesting), which is
equivalent in UPLC semantics and accepted by pluc; net byte count
is marginally smaller. All integration / O3 / sourcemap-golden /
blueprint / bench-check tests pass unchanged.

Deleted `src/uplc/uplc_pp_compact.ml` (154 lines) and its `dune`
entry. Net: ~154 lines removed; no `.mli` to drop (none ever
existed).

## Adversarial-review fixes, substrate lane (2026-08-21)

Deferrals recorded by the `fix/adv0821-substrate` lane while fixing the
Substrate findings of `critical-review/adversarial-deep-review-2026-08-21.md`.

### DEBT-SUB1: Codegen binder discipline — RESOLVED 2026-08-23

`src/uplc/named_debruijn.mli` was an interface with no implementation and
no references — the abandoned start of a binder-uniques fix. Deleted
(commit 77d48632). The underlying gap is now closed by `dd4b001c`:
`codegen_textual.ml` assigns fresh uniques and resolves occurrences through
an exact source-name environment; copied continuations alpha-freshen their
binders; list helpers, optimizer-generated prelude bindings, and CSE all use
the same fresh supply; substitution, free-variable analysis, structural
comparison, and validation compare full names rather than display strings.
Textual UPLC retains the unique suffix, so distinct internal binders cannot
collapse when serialized. Semantic and structural validation reject free
unique mismatches and reused binder uniques, and semantic validation pins
builtin over-application.

The focused Phase 6 suite covers shadowing, identity/beta capture boundaries,
CSE free-name separation and bound alpha-equivalence, recursive helpers,
printing, duplicate uniques, and builtin arity. The regenerated artifacts are
in `7ab4c4d9` and `7ab0d8a5`. Verification passed the full backend gate, 83
example pairs, 86 compact/pretty source-map goldens, 169 `pluc --parse-only`
artifacts, 686 PluC integration cases, 52 O3 cases, the O1/O3 686-case
differential, and all 15 CABOL/Aiken equivalence cases. The formerly failing
Aiken NFT one-shot case now accepts; its three rejection gates remain closed.

### DEBT-SUB2: cps_builder discards all source spans

`src/backend/cps_builder.ml` accepts spans on its whole API and drops
them (`ignore_span`, "until Cps_ast carries locations"). Consequence: the
FE path emits no genuine source-map spans, and the residual routes
fabricate filenames/lines (`synthetic_span ~filename:"purpose-gate"`).
Fixing this means teaching `Cps_ast` to carry locations end to end — a
project, not a patch; recorded so it is tracked, not silent.

### DEBT-SUB3: Reference-evaluator builtins that cannot run in-tree

`eval_reference.ml` now has a complete arity table and named-reason
`Unsupported` for what it cannot evaluate (commit e9768f33):
`verifyEd25519Signature`, `verifyEcdsaSecp256k1Signature`,
`verifySchnorrSecp256k1Signature` (no ed25519/secp256k1 library linked),
all fourteen `Bls12_381_*` builtins (no pairing library), and
`serialiseData` (needs a Plutus-conformant indefinite-length CBOR
serialiser). None are faked. Wiring real ed25519/BLS would require
adding e.g. hacl/blst OCaml bindings to the flake.

### DEBT-SUB4: WITHDRAWN — no digestif keccak divergence (entry was wrong)

This entry claimed digestif 1.3.0's KECCAK_256 diverges from the
canonical keccak256("") digest. It does not: the 2026-08-21 adversarial
validator ran digestif directly and confirmed
keccak256("") = `c5d246...85a470`, exactly the canonical constant — the
entry's "canonical" constant (`...85a456`) was itself misquoted. Kept
as a withdrawn stub rather than deleted so numbering stays stable; the
empty-input keccak256 vector is now pinned alongside "abc" in
`test/backend/test_backend.ml`.

### DEBT-SUB5: lode m4 scripts still set CABOL_LEGACY_COMPILE=1 — RESOLVED 2026-08-23

`lode/language-family/m4/scripts/class-a-family-fixtures.sh` and
`c01-agreement.sh` set `CABOL_LEGACY_COMPILE=1` for their "legacy" legs.
The env var was removed with the legacy pipeline (commit cfeb090f), so those
legs silently produced backend artifacts under old names. The active M4
scripts now compile the backend twice, label the check as repeat-build
identity, and compare those outputs. The family fixture note and Make target
use the same honest name. Historical evidence still describes the route that
existed when that evidence was captured.

### DEBT-SUB6: FE lanes still reference the Source_map_v3 alias

`Cabol_backend.Source_map_v3` is now a pure include-alias over
`Source_map_v3_reader` (commit 310976f8) so FE packages keep compiling
while other lanes own their files. FE code and tests should migrate to
`Cabol_backend.Source_map_v3_reader`; drop the alias afterwards. The alias has
an explicit compatibility interface, and the clean-install findlib test proves
in bytecode and native modes that its public types remain identical to the
reader while this migration is open.

### DEBT-SUB7: residual_sc_fragment teaching ABI (incl. valid_range) unchanged — RESOLVED 2026-08-22

**Resolved by the S1 ABI migration** (commits `49024595`, `200bac5b`,
`7edd40d3`, `0f3b6a81`, then the S1 validation fixes `26609983` /
`e1751e0b` for W6-003 Set-dedup parity and fail-closed wrong-tag checks):
the ScriptContext field walks in `residual_sc_fragment.ml` and
`residual_sc_pred.ml` now decode the REAL Plutus V3 ledger shapes —
Address = Constr 0 [Credential, Maybe Staking], Value = Map
CurrencySymbol (Map TokenName Integer), TxInInfo = Constr 0 [TxOutRef,
TxOut] with the wrapped TxOutRef — and the validity walks decode the real
Interval with the closure booleans honored (kernel interval.ml
effective-endpoint semantics, Closure Bool = True = Constr 1). The
original text is kept for history:

> Interval closures are honored in `src/cps/transform_validate.ml`,
> `transform_v3_helpers.ml`, and the kernel `Interval` (commit 5ec2deab),
> but `residual_sc_fragment.ml`'s ScriptContext field walks (TxOut
> Address/Value decode, inputs, valid_range) and `residual_sc_pred.ml`'s
> teaching validity checks are deliberately untouched — the ScriptContext
> ABI migration is a later wave that owns those modules. Their
> validity-lower checks remain integer-pair teaching shape with no closure
> booleans until then.

Remaining S1 follow-ups live in the "S1 ABI migration follow-ups
(2026-08-22)" section below: DEBT-S1-LEGACY-WALKS (three fenced FE
teaching-Value walks) and DEBT-S1-FE-CEILINGS (PasCard FC01 ceiling
re-pin).

### DEBT-SURF1: flagship_envelope pascard↔karda fully diverged (no shared core) — RESOLVED 2026-08-22

**Resolved by the adv0821 S5 lane** (commits `42cdc5a4` karda,
`1ed75d00` pascard, on top of the DEBT-SURF2 harness `7d08a64a`): the
shared envelope core both files implemented — temp-file management,
subprocess-with-timeout, pluc argv construction, cost-line handling, and
the text/compact/flat/double-CBOR size metrics — now lives once in
`src/backend/pluc_process.ml` (see DEBT-SURF2, same seam).

- `src/karda/flagship_envelope.ml` 703 → 618 lines: its inline
  waitpid/timeout poll loop, terminate/reap escalation, temp-file pair
  management, and flat/cost probing subprocess are deleted; the adapter
  keeps Karda's merged stdout/stderr capture (cost lines on either stream
  still parse), its 0.5s terminate grace, and its uncosted taxonomy. The
  partial "CPU without memory" cost branches were dead under the shared
  strict parser and are gone.
- `src/pascard/flagship_envelope.ml` 620 → 621 lines: `metric_with_flat`
  is now `Pluc.flat_and_double_cbor` behind a nominal-type seam;
  compact-text sizing and the Data-argument text replacement delegate too.
  The file's mass is its FE types, fixture table + canonical proofs, and
  report codecs, which stay FE-side by design.

Both FE report vocabularies (`expectation`/`metric`/`report` vs
`decision`/`exunits`/`evidence`) stay FE-side and unchanged. No karda
suite re-pins were needed — behavior was preserved byte-identically
(audit goldens included).

### DEBT-SURF2: pluc subprocess + cost-parsing harness triplicated with policy drift — RESOLVED 2026-08-22

**Resolved by the adv0821 S5 lane** (commit `7d08a64a`): one shared
harness `src/backend/pluc_process.{ml,mli}` (module
`Cabol_backend.Pluc_process`), parameterized over exactly the policy
knobs the forks disagreed on:

- timeout budget + normalizer policy — 0.01s floor / 3600s ceiling (the
  adv0821 clamp-wave semantics; `test_configured_timeout_above_retired_clamp`
  passes unchanged);
- argv spelling as data — `timeout_wrapper_argv` builds the
  `timeout -k 2s 20s pluc --timeout 15` wrapper (with the
  `timeout`→`gtimeout` spawn fallback), `argv_echo_flat` /
  `argv_costs_stdout` / `argv_parse_only_flat` build the pluc flag
  spellings;
- byte caps — 2 MiB input / 4 MiB output channel reads (AdaBasic's
  capped readers) and the fd-based 1 MiB bounded read (PasCard's);
- terminal waitpid handling — EINTR-safe blocking/`WNOHANG` waits, the
  stopped-child SIGKILL terminal reap, and the SIGTERM→grace→SIGKILL
  `terminate_and_reap` (grace 0.25s PasCard / 0.5s Karda) plus the
  deadline `poll` loop with optional live output policing;
- cost-line parsing — ONE strict `({cpu: N | mem: N})` parser (positive
  N, the AdaBasic-pinned grammar) and ONE canonical last-match output
  scan. The former PasCard-private grammar additionally accepted
  zero-valued axes, which pluc never emits and no pin exercised; the
  forward→last-match scan change is observationally identical because
  pluc emits exactly one cost line.

Routed through it (FE types and error vocabularies stay FE-side):
`src/adabasic/basic_pluc_measurement.ml` 378 → 224 lines (adapter;
`basic_signer_envelope.ml` keeps delegating to it),
`src/pascard/flagship_process.ml` 268 → 153 lines,
`src/pascard/measurement_tools.ml` 234 → 175 lines, and Karda's envelope
via DEBT-SURF1. Not routed (out of this entry's scope, recorded here for
the next wave): `src/karda/karda_tooling.ml`'s serializer runner is a
further pluc subprocess harness with a different I/O architecture (live
non-blocking pipe drain with select during the run, not temp-file
capture) — unifying it is a behavior-changing redesign, not a
de-duplication. Validation (2026-08-22) additionally surfaced a
pre-existing family of simple `Sys.command` shell-outs carrying their
own lenient `parse_pluc_cost` copies (three accept zero-valued cost
lines, which pluc never emits): `src/adabasic/residual.ml:1064-1145`,
`src/adabasic/smoke.ml:80-109`, `src/pascard/smoke.ml:3238-3267` +
`:3384`, `src/karda/array_core.ml:3099-3172`,
`src/cardalog/relcore.ml:2343-2420`, `src/cardalog/fc03_live_cps.ml:76`,
`src/cardalog/fc05_dispatch_cps.ml:252`. These predate this entry, have
no timeout policy, and are recorded here as the DEBT-SURF2 remainder
rather than silently counted as routed.

## S1 ABI migration follow-ups (2026-08-22)

### DEBT-S1-LEGACY-WALKS — fenced legacy teaching-Value walks

`residual_sc_fragment.ml`, `residual_sc_pred.ml`, and
`kernel/sc_predicates.ml` now decode the REAL Plutus V3 ledger shapes
(Address = Constr 0 [Credential, Maybe], Value = Map CurrencySymbol
(Map TokenName Integer), Interval = Constr 0 [LowerBound, UpperBound]
with closure booleans, TxInInfo = Constr 0 [TxOutRef, TxOut]), and
`kernel/sc_fixture.ml` builds chain-shaped fixtures by default.

**PORTED (2026-08-22, AdaBasic lane):** `src/adabasic/residual.ml` —
`compile_tx_outputs_residual_cps` / `project_txout_lovelace_into` (the
T12 Tx.Outputs and A1 SC.OUTPUTS-sum residuals; the latter is the
product route behind `REQUIRE SC_OUTPUTS_SUM >= N` / `FOR EACH o IN
SC.OUTPUTS`). The walks now decode the real Map Value via a LOCAL
re-encode of the shared fragment's nested Map-Value walk
(`project_value_ada_into` mirrors
`residual_sc_fragment.bounded_value_paid_to_at_least_core`'s symbol/token
walks primop-for-primop; the fragment itself was NOT reused because its
beneficiary-filter + Set-dedup semantics do not fit these constructs —
T12 observes the head output, A1 sums every output, duplicates
counted). Teaching `Constr 0 [I lovelace]` Value support is DROPPED
(non-Map Values fail closed at `unMapData`); the adabasic tests were
migrated fully to chain-shaped (default) contexts and the
`~value_encoding:Teaching_constr` opt-in survives there only as the
malformed-Value fail-closed negative test.

**PORTED (2026-08-29, PasCard lane):**
`src/pascard/smoke.ml` — `residual_project_output_lovelace_cps` now walks
the real nested Map Value, aggregates every matching Ada policy/token entry,
and rejects empty, malformed, unrelated-only, and teaching-constructor Values.
One compiled artifact is tested against amount, policy, token, malformed-map,
duplicate-key, and old-teaching-shape variants. See OX-E05 and `5ccb8e762`.

One FE residual walk still decodes only the legacy teaching Value form
`Constr 0 [I lovelace]` and therefore FAILS CLOSED on chain-shaped data
(test-only, no non-test callers):

- `src/cardalog/relcore.ml` — `residual_sc_outputs_sum_body` (the
  CardaLog DEF-003 outputs-sum residual).

Its CEK tests keep anti-theater coverage by evaluating the same
compiled artifact against a locally built
`~value_encoding:Teaching_constr` context (the encoding survives as an
opt-in on `to_script_context_data`). Migrating this remaining walk needs a
CardaLog-lane edit: either port it to the shared fragment core or re-encode it
onto the Map Value walk. Until then it is fenced: it rejects chain-shaped
Values rather than mis-reading them.

### DEBT-S1-FE-CEILINGS — PasCard flagship FC01 ceilings need an FE re-pin (closed)

**CLOSED 2026-11-13, lane 82.** Was OPEN: the FC01 artifact exceeds the
four historical ceilings. Re-measured at HEAD and session base
669fbce92 (identical bytes): pretty 32087, compact 25083, flat 686,
double_cbor 692 — exactly the pinned observations
(test_flagship_envelope green, 16 tests), so no observation re-pin is
needed. The ceilings stay as historical ledger-budget probes by design
(ceiling_for: metrics exceed them on purpose; tests pin the measured
exceedance, not the ceiling itself), so no ceiling re-pin either:
raising them would erase the probe and bless current sizes without a
budget justification. The flagship FC01 path already shares the single
decoded context (bounded_value_paid_to_at_least_in_context inside
with_decoded_context); the remaining cost is required checks, and
lane-82's walk sharing does not move the flagship artifact (BASE==HEAD
bytes). The size-reduction alternative (bounded-variant gate) remains a
separate optimization, not a re-pin.

The S1 real-shape paid walk roughly doubles the FC01 flagship artifact
(measured native pretty 36,678 bytes, compact 6,457, flat 821,
double-CBOR 827). The product ceilings live in
`src/pascard/flagship_envelope.ml` (`Fc01 -> { pretty_text = 30000;
compact_text = 5000; flat = 600; double_cbor = 620 }`), a PasCard FE
implementation file this backend lane must not touch.
`test/pascard/test_flagship_envelope.ml` now PINS the expected
`Ceiling_exceeded` verdicts to those measured observations so the re-pin
is deliberate and observable. Action for the PasCard lane: re-measure
and re-pin the four ceilings (or gate the FC01 route on the walk's
cheaper bounded variant) and restore the within-ceiling assertions.

## Adversarial-review fixes, AdaBasic lane (2026-08-22)

### DEBT-ABAS-SUB1: backend eval_reference integer-division family diverges from the chain

Found during the AdaBasic Z.div audit (review item 3). Authoritative
semantics (PlutusTx.Builtins.Internal): `divideInteger = div` (floor,
toward -∞), `quotientInteger = quot` (truncate), `remainderInteger =
rem` (sign of dividend), `modInteger = mod` (sign of DIVISOR). The
pinned zarith 1.14 `Z.div` TRUNCATES toward zero (z.mli: "truncated
towards zero"; verified `Z.div (-7) 2 = -3`; floor lives in `Z.fdiv`,
verified `Z.fdiv (-7) 2 = -4`), and zarith 1.14 has no floor-mod
(`(mod)` aliases `rem`). Against that:

- `src/backend/eval_reference.ml:592-599` maps DivideInteger and
  QuotientInteger BOTH to `Z.div` (truncate). QuotientInteger is
  correct; **DivideInteger is wrong** — chain gives -4 for (-7)/2, the
  in-tree evaluator gives -3.
- `:604-607` maps ModInteger to `Z.rem` (sign of dividend). Chain
  modInteger = Haskell mod (sign of divisor): `mod (-7) 2 = 1` vs
  `Z.rem (-7) 2 = -1` — **wrong**.
- The block comment at :587-591 ("UPLC truncates toward zero for ALL
  four builtins"; "Z.div/Z.mod_ are floor semantics") is wrong in both
  directions (wrong about UPLC and about the pinned zarith).

AdaBasic's own surface exposes only `/` (Basic_core.Divide), fixed in
this lane to `Z.fdiv` (floor = DivideInteger) with both-sign tests. The
backend evaluator is shared by all FE eval/observation routes and is
out of the AdaBasic lane's write scope — substrate lane action: switch
DivideInteger to `Z.fdiv`, ModInteger to `a - b * Z.fdiv a b` (or an
equivalent floor-mod), fix the comment, and add negative-operand pins.
Until then, any UPLC artifact that actually applies DivideInteger or
ModInteger to negative operands observes a truncated/remainder result
in-tree that the chain would not produce.

**RESOLVED 2026-08-22 (controller, adv0821 fix session):** DivideInteger
now maps to `Z.fdiv` and ModInteger to a derived floor-mod
(`rem`-then-adjust-to-divisor-sign); the false block comment is replaced
and `test_eval_division_family` pins all four builtins with
negative-operand cases for both signs.

### DEBT-ABAS-1: signer/vesting/envelope teaching wedges are product-dead but retained (2026-08-22)

Dead-lines inventory (adversarial review item 9). Three AdaBasic modules
are unreachable from every product CLI route (`adabasic compile/eval/cost/
check/parse/explain/format` and the `contract *` routes go through
surface/basic_ir/residual_sc_surface and the FC01/FC03/FC05 residual
modules — none of them calls these):

| Wedge | Lines (.ml+.mli) | Direct tests | Indirect test users |
|---|---|---|---|
| `basic_signer_residual` (A4c) | 1,121 | `test_a4c_signer_residual` (602) | `test_a4d_boolean_fc03` (compiles boolean FC03 DNF shapes through it), `test_membership_expression` (LET/IF-membership lowering) |
| `basic_vesting_residual` (A4f) | 651 | `test_a4f_fc01_vesting` (398) | `test_a4h_fc01_live` (`Legacy.backend_config` residual-mode pin) |
| `basic_signer_envelope` (A4e) | 300 | `test_a4e_signer_envelope` (405) | — (pluc harness now shared via `basic_pluc_measurement`) |

~2,072 product lines plus ~1,405 dedicated test lines — matching the
review's ~2,100 estimate. `basic_signer_runtime` (208 lines) is NOT dead:
all three FC residual product modules use it.

Why retained instead of deleted this session:

1. All three are re-exported through `cabol.adabasic`'s PUBLIC library
   interface (`adabasic.mli`). Removing them is a breaking API change,
   which per the repo's ground rules needs user review/confirmation, not
   an agent judgment call.
2. Removal is not clean: `test_a4d_boolean_fc03` and
   `test_membership_expression` exercise the canonical checker's boolean/
   membership lowering THROUGH the signer wedge (semantic coverage that
   would be lost, not just dead weight), and `test_a4h_fc01_live` pins
   the vesting route's backend config.
3. The A4c/A4d/A4e/A4f evidence chains (envelope honesty struct,
   teaching-cost measurement) are cited by audit docs in
   `test/adabasic/AUDIT-{PREVIEW,FREEZE}.md`.

Decision (user call, not taken unilaterally): either delete the three
wedges + their dedicated tests + the two entangled test sites' wedge
usage (re-homing the boolean/membership lowering coverage onto a live
route), or keep them as a documented teaching library. Until then they
are fenced here: product-dead, test-kept, public-API-exported.

**CLOSED 2026-11-03 (lane 50 round 2, R4).** The user decision the entry
waited for is spent: `330d13639f` ("refactor(adabasic): retire dead
teaching wedges", 2026-08-31) deleted `basic_signer_residual.ml/.mli`,
`basic_vesting_residual.ml/.mli`, `basic_signer_envelope.ml/.mli`
(~2,080 lines) plus the dedicated `test_a4c/a4d/a4e/a4f` suites
(21 files, +167/−4254), re-homed the boolean/membership lowering
coverage onto live routes, and dropped the public re-exports; independent
review `ADABASIC-DEAD-WEDGES-CLEARED-REVIEW-2026-08-31`
(`lode/critical-review/four-language-post-l4-audit-2026-08-28/`,
APPROVE, no findings) traced every removed suite to live replacement
coverage. The modules this entry fences no longer exist, so there is
nothing left to delete or keep. Remaining references are intentional
history: the negative importability pins in
`test_adabasic_installed_api.ml` (the boundary that proves they stay
gone) and historical review docs. No code change.

### DEBT-ABAS-FUSED-SIGNER-WALK: fusing signer validation into the membership walk (possible future cost item, 2026-11-13)

Idea (lane 83 item 5, commit `a5b4b9e3d`, reverted by controller ruling
on review r1 `lode/critical-review/adabasic-sweep/REVIEW.md`, REVISE):
`with_signers` bound the decoded signatories without the standalone
per-element validation walk; `lower_signer_present` validated each
element (Data kind probe under the same fault-guard/D2 gates, unBData,
28-byte keyhash length with the same explicit rejects) and threaded a
matched flag through the same pass — one list walk instead of two.
Measured saving on the 12-case survey: locked-fc01 vesting_claim
-1,328.97 lovelace at default / -219.76 at -O1; 11/12 artifacts
byte-identical at both levels.

Review counterexamples any revival must fix (B1/B2/B3):

1. B1 — skipped validation: the fused walk runs only when a membership
   call executes, so a membership in an untaken branch (`branch.abas`,
   `or.abas`, `any-branch.abas`: `IF Ctx.ValidityStart >= D.Deadline`
   takes ACCEPT while `REQUIRE D.Beneficiary IN Ctx.Signers` sits in the
   dead branch) skips element validation entirely — malformed
   signatories (bad bytes lengths 0/27/29, all four non-bytes Data kinds
   before/after/between matches) accept where BASE rejects. A revival
   must keep eager validation of every element whenever BASE validates,
   on every accepting path. Also flips rejection kind on combined
   faults (29-byte signer after a match + bad validity range: BASE's
   explicit key-hash rejection becomes an evaluator fault at default).
2. B2 — strengthened `--unchecked`: the fused membership always
   length-checks and walks the full suffix, ignoring the
   ledger-context/txinfo-arity suppression that previously bypassed
   validation — BASE successes under `--unchecked=ledger-context` /
   `txinfo-arity` become rejections. A revival must keep each
   `--unchecked` policy's accept set exactly.
3. B3 — higher fees on accepting rows: +49.1 (locked, 14 signers, match
   first, default), +58.7 (O1), +673.5 (two membership checks, 1
   signer, default), +1,323.7 (ledger-context off), +1,957.2/+4,096.7
   (32 signers, first match, default/O1). Repeated membership calls
   repeat validation BASE did once, and the tail keeps walking after a
   match.

Revival gate: eager validation on every BASE-validated path, exact
`--unchecked` accept sets, no fee rise on any accepting row, and the
reviewer's full differential matrix green.

### DEBT-ABAS-LD-A2-RESIDUAL: pre-existing check-0 / compile-refuse gaps (2026-11-14)

Recorded for lane 89 r3 (review r2 Q2; unchanged by the lane — byte- and
verdict-identical on BASE and HEAD). The LD-A2 post-pass
(`Basic_purpose_read.refuse_unlowered`) deliberately does not close
these: each needs its route's own lowering or a new check rule, and the
name work (R2-B3) must not change what compiles. None is name-dependent
(the r3 name matrix agrees on every name here).

1. `PARAMETER` + `SPENDING CONTEXT Ctx` + `ACCEPT`: check 0, compile
   refuses `ABAS-LOWER` + `ABAS-CTX-CORE` (the parameter-aware CONTEXT
   route binds sidecar values; a bare `ACCEPT` with declared-but-unvalued
   parameters has no lowering).
2. `MINTING CONTEXT Ctx` + `REQUIRE TRANSACTION_SIGNED_BY(k)`: check 0,
   compile refuses `ABAS-LOWER` + `ABAS-E2402` (the shape the lowering
   phase pins as its own diagnostic; a signer leg never enrolls under
   MINTING).
3. The five SPC `ABAS-CTX-CORE` gaps (SPENDING with CONTEXT; the general
   route declines, the context route has no reader): the check passes
   and compile refuses with the construct's position —
   `TRANSACTION_SIGNED_BY(PaymentKeyHash(...))`,
   `VALUE_PAID_TO_AT_LEAST(PaymentKeyHash(...), n)`, a FUNCTION
   returning a key, and the `validity_after` / `validity_at_or_after` /
   `bool_combo` matrix shapes.
   **CLOSED (AdaBasic lane 99, 2026-11-16, commit 993a1c213 "Lane 99
   item 3: LD-A2 check==compile items 1-4"; verified lane 99 r7,
   2026-11-21 on main 3bab7f68c):** bare `check` refuses every shape
   in rows 1-3 with compile's own code, text and span — row 1
   `[ABAS-LOWER]` `[ABAS-CTX-CORE]` at the `ACCEPT`/nest span (the
   pre-lock old-surface `PARAMETER` + `CONTEXT` spelling refuses
   `ABAS-E2101` "mutually exclusive" on both sides instead), row 2
   `[ABAS-LOWER]` `[ABAS-E2402]` at the validator span, row 3
   `[ABAS-LOWER]` `[ABAS-CTX-CORE]` at the construct's span — at
   default and `-O1`. Evidence: the row pins in
   `test/adabasic/test_ld_a2_check_parity.ml` (`test_row1_*`,
   `test_row2_*`, `test_ctx_core_*`, 78 tests green in the full
   `test/adabasic` run) and the 73-row q2 matrix
   (`T/l99-adabasic/r7/q2-base.json`, 0 non-parity at default and
   `-O1`).
4. `REQUIRE Ctx.Redeemer IN Ctx.Signers` together with
   `REQUIRE Ctx.ValidityStart >= Ctx.Redeemer`: each view is well-typed
   in its own position, so the combination compiles — but it always
   faults at runtime (raw `unBData` and `unIData` on the same value). A
   check-time refusal naming the clash would be friendlier; until then
   the fault is fail-closed, never a wrong verdict.
   **CLOSED (same commit 993a1c213; verified lane 99 r7):** bare
   `check` refuses the clash with the novel `ABAS-E2405` at the later
   construct's span (`test_row4_clash`, `test_row4_clash_any` pin
   `ABAS-E2405` 6:30 == compile at default and `-O1`); the fault is
   now a located refusal, never a runtime fault.
5. Parameterized no-CONTEXT SPENDING bodies owned by no plan (review r3
   Q1; pre-existing on BASE and r2/r3 HEAD, every name including `V`):
   `PARAMETER X AS Integer` + `REJECT "no"`, and
   `PARAMETER K AS PaymentKeyHash` +
   `REQUIRE TRANSACTION_SIGNED_BY(K)` + `REQUIRE 1 = 1` + `ACCEPT`, are
   check 0 while compile refuses `ABAS-LOWER` + `ABAS-E2401` at the
   first statement (`basic_purpose_read.ml` assumes the Claim/Cancel/
   Refund/arithmetic plans and the factory hint own every other
   parameterized shape). Preferred later fix: check emits the factory
   hint there, so `adabasic check` never passes a program `compile`
   refuses for any name.
   **CLOSED (AdaBasic lane l96, 2026-11-14, R3-N3 option (a)):** bare
   `check` refuses both shapes with the compile code at the construct's
   span (row 5a lone `REJECT` at its span; row 5b `signed_by` REQUIRE at
   the REQUIRE span), for every validator name; bare `Surface` compile
   echoes the identical code/text/span wrapped in `ABAS-LOWER` with the
   contract-route command notes. Evidence: `T/l96-adabasic/matrices/`
   `q2c-authorize.log` row-5 closeout cells (12/12 E2401 refusal parity)
   and `test_ld_a2_check_parity.ml` (44 tests, green in the lane's full
   `test/adabasic` run). Rows 1-4 above are closed (lane 99 item 3,
   commit 993a1c213; verified lane 99 r7, 2026-11-21).
6. Residual parameterized no-CONTEXT SPENDING check-pass /
   compile-refuse splits (lane l96 r3 N3 option (b); pre-existing on
   BASE — the B1 ownership gate deliberately does not close them, so
   the check-and-evaluate pins below keep working). A catch-all check
   refusal was tried and reverted: it flips those pins (membership 3
   failures) and removes evaluation coverage of live `LET`/`IF`
   semantics. USAGE.md, `examples/adabasic/README.md` and
   `lode/STATE.md` therefore scope the check==compile guarantee to the
   factory-hint, row-5 and (lane l98) legs-shaped bodies.
   **CLOSED by lane l98 (Fable r3 N3, 2026-11-15):** bare `check`
   now refuses unowned legs-shaped bodies — REQUIRE legs only before a
   terminal `ACCEPT` — with the compile code/text at the first leg,
   under every validator name: `PARAMETER X AS Integer` +
   `REQUIRE X > 1` + `ACCEPT`; `PARAMETER K AS PaymentKeyHash` + two
   `TRANSACTION_SIGNED_BY(K)` + `ACCEPT` (review-r1
   `probe/head/v-*.abas` legs-shaped rows); the FC03 triple-signer
   body; the FC01 Signers-TYPE body (Fable r3 review N3: check-pass
   under non-catalog names, compile-refuse under every name).
   Name-verdicts uniform and check==compile on all 18x8 q2 matrix
   cells (`T/l98-adabasic/probe/matrix.json`). The catalog-name
   dependence is gone for verdicts on owned, row-5 and legs-shaped
   bodies: the hint text still appears only where the envelope admits
   a catalog name, exactly as `compile` emits it. It persists where the
   residual exclusions below meet the factory hint: under a catalog name
   (e.g. `Authorize`) bare `check` refuses with the hint at 3:1, while
   under other names it passes and bare `compile` refuses at the first
   leg (lane l98 r2 item (b)).
   **Was still open at r7 (closed r8 below; all check 0 while bare
   compile refuses `[ABAS-LOWER]` + `[ABAS-E2401]` at the first
   statement):** bodies
   with `LET`/`IF`/`FOR EACH`/`WITH`/`MATCH` (+ `LET Y = X` +
   `REQUIRE Y > 1`; `lode/critical-review/.../adabasic_demoA.abas`
   `IF`/`ELSE` over an enum parameter;
   `test/adabasic/fixtures/structured_property_gate.abas`
   check-accept pinned; the membership `structured_let_if` family with
   check-accept and `Basic_eval` verdicts pinned by
   `test_structured_let_if_in` / `test_structured_let_if_evaluates` /
   `test_structured_let_if_else_reject`); lone `IN`-membership legs
   (pinned by `test_structured_eval_in` /
   `test_max9_structured_does_not_die`); legs over live
   evaluation-only spellings — a function call in the source legs
   (`test_checked_enum_calls_and_select_flow`,
   `test_abas_id_06_a3c_forward_calls_and_nominal_types`; calls inline
   away before the check, so the inlined legs look factory-shaped), a
   bare policy input (`test_require_and_exact_injection`), the constant
   `TRUE` (`test_abas_id_04_typed_conditions_and_comparisons`,
   `test_lovelace_is_nominal`), or a comparison against a Boolean
   literal (`REQUIRE Ready = TRUE`, ox_f07 display-free policy pin);
   single validity legs with parameter operands (`PARAMETER D AS
   PosixTime` + `REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(D)` +
   `ACCEPT`: `structural_ok` in `basic_purpose_read.ml` is operand-blind
   so check passes, while bare `compile` needs a literal deadline and
   refuses `ABAS-E2401` at 5:1; the single signer-operand twin compiles
   bare and is not a split — `test_spn_parameterized_exempt` pins the
   check-accept; lane l98 r2 item (c));
   `REQUIRE`-only bodies with a non-`ACCEPT` terminal
   (`REQUIRE X = 1` + `REJECT`).
   **Lane l99 r7 (2026-11-21, main 3bab7f68c):** re-measured on the
   1318-source matrix (`T/l99-adabasic/r7/base.json`): 68
   check-ok / compile-refuse `[ABAS-E2401]` cells at default and `-O1`
   (66 review-r1 matrix-extra probes across 9 families —
   `x-bool-param-bare`, `x-bool-param-eq-true`, `x-func-call-leg`,
   `x-int-eq-bool-mixed`, `x-int-param-legs-reject-terminal`,
   `x-int-param-let`, `x-paren-call-leg`, `x-true-literal`,
   `y-param-deadline-only`, 7-8 names each — plus
   `adabasic_demoA.abas` @6:1 and
   `structured_property_gate.abas` @13:3). Inline `Basic_eval` pin
   sources (`structured_let_if`, `structured_max9`,
   `require_and_exact_injection`) split the same way at the same
   triple. Classification: class (iii) — every family is pinned
   check-accept by a live-semantics test
   (`test_require_and_exact_injection`,
   `test_structured_let_if_in` / `test_structured_let_if_evaluates` /
   `test_structured_let_if_else_reject`, `test_structured_eval_in` /
   `test_max9_structured_does_not_die`,
   `test_checked_enum_calls_and_select_flow`,
   `test_abas_id_06_a3c_forward_calls_and_nominal_types`,
   `test_abas_id_04_typed_conditions_and_comparisons`,
   `test_lovelace_is_nominal`, `test_ox_f07_*`,
   `test_spn_parameterized_exempt`; the l96 catch-all was reverted for
   exactly these pins), so closing any family without first re-homing
   its coverage to a compiling twin breaks the pin — and no compiling
   twin exists (compile refuses `[ABAS-E2401]` on all of them).
   Re-homing ~10 pins with exact assertions kept is not a small round;
   listed, not closed.
   **CLOSED (AdaBasic lane 99 r8, 2026-11-21):** bare `check` refuses
   every shape in the "Still open" list with compile's `[ABAS-LOWER]`
   `[ABAS-E2401]` triple at compile's span (first statement, or the
   tail after a consumed intrinsic REQUIRE prefix; the
   factory-hint shapes keep the hint at the validator span), at default
   and `-O1`. The check-side ownership gate
   (`Basic_purpose_read.refuse_unlowered`) now mirrors the structural
   route's literal-operand admission (`structural_route_owned`: bare
   `ACCEPT`, single literal-keyed signer / literal-deadline validity
   `REQUIRE` + `ACCEPT`) and refuses every other unowned
   parameterized single-validator no-`CONTEXT` `SPENDING` body at the
   first statement; the CLI wraps the bare check code exactly as it
   wraps the chain refusal. Live-semantics coverage moved to the
   evaluation-semantics entry (`Basic_check.typecheck_for_eval` /
   `check_source_for_eval`: same type/flow checks, no route admission)
   with every value assertion exact; refusal pins live in
   `test_ld_a2_check_parity.ml` (`r8 *`, check + compile default/-O1)
   plus the converted accept pins (`test_abas_id_04`,
   `test_lovelace_is_nominal` ordinary body, `test_adjacent_display_free_policy`,
   `test_a2_properties.ml` gate CLI pin). The two tracked programs are
   refusal examples, kept byte-identical: `adabasic_demoA.abas` (a frozen
   review wart — the review prescribed a check-time span, which bare
   `check` now carries at 6:1; review artifacts are never rewritten) and
   `test/adabasic/fixtures/structured_property_gate.abas` (a line-pinned
   parser-test input, not a sample contract; 13:3). Evidence: the r8
   1318-source matrix (check-ok/compile-refuse default/-O1 99 -> 31;
   the remaining 31 are the class (ii) `CHECK-ROUTE` residue, next
   round), 0 BASE-compile-ok -> HEAD-refusal, tracked artifacts
   byte-identical, the full `test/adabasic` run green.
   **Lane l99 r3 (review r2 N2, 2026-11-17):** one tracked program left
   the check-ok / compile-refuse set this round by the intended item-3
   parity, not a regression —
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.abas`:
   BASE `check` passed while `compile` refused (`[ABAS-LOWER]`
   `[ABAS-CTX-CORE]` @25:5); HEAD `check` refuses with the identical
   triple. The only remaining tracked check-ok / compile-refuse
   programs on both trees are the two listed under "Still open" above
   (`adabasic_demoA.abas`, `structured_property_gate.abas`); the q2
   matrix claim stays scoped to its 73 rows.
7. In-source `PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK` is ignored by
   `check` (lane l99 review r5 N1; pre-existing, verdict-identical on
   BASE and HEAD): on 31 PRAGMA sources over the 1318-source r5 matrix
   — and the same programs under `--unchecked=ledger-context` — bare
   `check` passes while `compile` refuses `[ABAS-CHECK-ROUTE]` (route
   `rewarding`|`governance` refuses unchecked check classes:
   `ledger-context`) from a route that does not honour the class.
   USAGE.md documents the route refusals. Preferred later fix: the
   check consults the same in-source policy (and flag) the owning
   route consults, so `adabasic check` never passes a program
   `compile` refuses; until then these 31 cells stay check-ok /
   compile-refuse.
   **Lane l99 r7 (2026-11-21, main 3bab7f68c):** re-measured
   (`T/l99-adabasic/r7/base.json`): the same 31 cells at default and
   `-O1`, spanning 4 routes x 3 off-classes (core/ledger-context 14,
   core/fault-guards 5, core/purpose 2, structural/fault-guards 5,
   context/fault-guards 4, rewarding/fault-guards 1), plus 31
   flag-only `--unchecked=ledger-context` twins that compile at
   default and refuse only under the flag (`check` takes no
   `--unchecked` flag). Classification: class (ii) — emitting
   compile's refusal needs (a) the same policy input (the `check`
   subcommands take no `--unchecked`/`--checked`; `Check_policy.merge`
   runs only on the compile path in `adabasic_main.ml`) and (b) the
   owning route with its exact span/message (4 routes, 9 route/line
   shapes across 31 cells);
   (a) alone changes no verdict. Not small (CLI flags, chain-probe
   design, `test_check_policy.ml` PRAGMA pins to re-home); listed,
   not closed.
   **Lane l99 r9 (2026-11-21): CLOSED.** Public `adabasic check` is
   policy-aware exactly as `compile` is: the same `--unchecked`/`--checked`
   flags (the shared `Check_policy.consume_compile` parser, not a copy),
   the same in-source PRAGMA merge (the shared `Check_policy.merge`), and
   the same owning-route admission compile runs (once the static check
   passes, `check` mirrors the compile outcome, reporting compile's code,
   text and span). 1318-source matrix (`T/l99-adabasic/r9/`): bare-check /
   compile-refuse at default and `-O1` 31 -> 0; the OFF configuration (bare
   check vs `--unchecked=ledger-context` compile) 62 -> 31, the remaining
   31 being pure flag twins (no-PRAGMA sources that compile at default and
   refuse only under the flag — `check --unchecked=ledger-context` refuses
   them with compile's identical triple, so every same-flags pairing is 0);
   check-refuse / compile-accept 0 under every configuration; what `compile`
   accepts or emits is unchanged (0 BASE-compile-ok -> HEAD refusal, 0
   sha-diff, 0 diag-change in all four compile configurations; tracked
   artifacts byte-identical). Pins: +2 `test_a4i_contract_cli.ml` (PRAGMA
   refusal triple, flag accept/refuse parity, shared-parser error,
   no-artifact guard); `test_check_policy.ml` PRAGMA pins unchanged and
   green (26/26) — no pin asserted check-ok on a compile-refused program,
   so nothing was re-homed. Commits: `5a3ce49f2` (check), `7f3067bfb`
   (pins); docs here and in `USAGE.md`.
   **Lane l99 r10 (2026-11-21, review r9 N1-N4):** two further
   check/compile splits the 1318-source r9 matrix could not contain (no
   matrix source has the shape), found by new probes and fixed the same
   way — `check` reuses `compile`'s admission, no check-side special
   case. (a) CONTRACT with no VALIDATOR: `check` reported the parser
   `[ABAS-E2101]` while `compile` reports the lowering triple
   `[ABAS-LOWER] [ABAS-E2401]` at the same span — `check` now shares
   `compile`'s canonical parse-error home
   (`canonical_parse_error_outcome`). (b) File-backed sibling `USES`
   modules: `check`'s static pass ran filename-free, so it refused
   `[ABAS-E2285]` (with garbled "no importing file" text) on programs
   `compile` accepts, and its nowhere-`USES` text named no tried path —
   `check` now passes the importing filename exactly as `compile` does.
   1332-source matrix (`T/l99-adabasic/r10/`: 221 tracked + 1097 r9
   probes + 14 new) BASE vs HEAD: compile 0/0/0/0 in all four
   configurations (ok-flip, sha-diff, diag-change); HEAD same-flags
   pairings 0/0/0 (refuse/accept, accept/refuse, triple-mismatch) in all
   four; BASE had 7 triple-mismatches + 1 check-refuse/compile-accept
   per pairing (the two no-validator rows, five `USES` rows), all fixed.
   Cross-flags still the 31 pure ledger-context flag twins. Flag sweep
   (17 spellings x probe dirs): only the known N2 token-order rows
   differ. Pins: `test_a4i_contract_cli.ml` +2 tests (no-validator
   triple at default and -O1, sibling accept + nowhere triple);
   installed-API digest re-pinned for the additive
   `canonical_parse_error_outcome` (34/34 green).
   (N2, information only) `--unchecked` with a missing value consumes
   the FILE argument exactly as `compile` does (shared parser):
   `check --unchecked FILE` and `compile --unchecked FILE -o out` both
   take FILE as the class name (rc 1 "unknown check class" vs rc 2
   "needs an argument").
   (N3, latency note — do NOT optimise without a fresh measurement)
   `check` costs what `compile` costs (20 sources, best of 3: BASE check
   244 ms, HEAD check 344 ms = HEAD compile 345 ms; x1.41): `cmd_check`
   parses three times and runs the static pass twice. The first pass is
   still kept so the r8 E2401 pins stay byte-exact.

### DEBT-ABAS-SPENT-SIBLING: structural Validity/Accept arms skip the spent-ref check (2026-11-14)

Found by the same probe as lane 96 r4 item 3 (which fixed the
structural `Signer_key` arm, `9d8149077`, and confirmed the count arm
already rejects): the structural Validity arm
(`adabasic_canonical_cli.ml` `Ok (`Validity deadline)` arm) and, by
code reading, the structural Accept arm never record a
`with_spent_ref_checked` intent, so a deadline twin accepts all six
malformed-TxOutRef contexts at default (evidence:
`T/l96-adabasic/r4/gapsurvey.py` — deadline row all-`accept`, count
row all-named-reject; the accept arm is unprobed). Same
`Fragment.with_spent_ref_checked` wrap as item 3 applies, measured the
same way; the r4 order scoped item 3 to the signer twin, so this is
left for the controller to scope (fee impact lands on the deadline
row, which is outside the r4 cap row list).

**CLOSED (AdaBasic lane l98, 2026-11-15, Fable r3 N2):** the same gap
covered more arms than listed — the structural Signer_present arm, the
FC05 Cancel/Claim and FC06 Refund parameterized plans, and the core IF
arm also accepted all six malformed-TxOutRef contexts at default and
-O1. All now record the lane-96 item-2b `with_spent_ref_checked`
intent, discharged fused into the gate walk (the core IF arm drops the
redundant outer CONTEXT guard); with ledger-context off the check is
dropped as on every other route. Measured ruling-18 ON deltas
(default / -O1): accept +3389.73/+9448.77, deadline +3463.89/+9492.77,
sharedsigner +3412.97/+9448.77, sharedvalid +3463.89/+9492.77, cancel
+3345.73/+9448.77, claim +2880.05/+9492.77 (vs lane-96 head;
+2836.05/+9492.77 vs main `f15e8565b`), refund +3450.03/+9492.77,
ifbody +3389.74/+9492.77 (evidence:
`T/l98-adabasic/probe/n2-{pre,post}.json`). Pins: +4
`test_eq_spent_ref` cells; the FC05/FC06 plan `test_b05_source_coordinates`
identity pins re-pinned with the value evidence (coordinates unchanged).

**Extended (lane l98 r2 item (a), 2026-11-16):** the remaining novel
no-CONTEXT enrolled Spending shapes (GEN-6/GEN-11, FC02 port) accepted
all six mutants too (pre-existing; Fable r1 N1). They now record the
same fused intent, scoped to Spending without CONTEXT (non-Spending
and CONTEXT bodies keep their route contract; with ledger-context off
the route refuses outright, so there is no OFF artifact). Measured ON
delta on the enrolled accept cell
(`T/l98-adabasic/r2/enrolled-cost-{before,after}.json`): +3382.81 /
+9448.76, flat +64 / +178 (-O1 cpu +5306833 / mem +21389, the N2 fused
signature). No forward Spending arm accepts a malformed TxOutRef
anymore (the boolean/count, paid and port arms reject 6/6 through
their own guards, as on BASE). Pins: +1 `test_eq_spent_ref` cell (ON
accept plus six named rejects at default and -O1, OFF refusal). TxId
length/sign stay unchecked by design: see DEBT-ABAS-SPENT-REF-SHAPE.

### DEBT-ABAS-D2-FAULTS: pre-existing evaluator-fault rows (D2, decided set closed 2026-11-16; residue open 2026-11-17)

Fable r3 review N6 (byte-identical to BASE, no verdict change in any
lane): with checks ON, the `txinfo:kind_int` (`TxInfo = I 3`) and
`sigs:kind_int` (signatories `= I 9`) mutants fault a builtin at
default AND -O1 on every route — the gate kind-tests TxInfo only under
payload, and the in-context legs unwrap the signatories raw. The
nested context route additionally faults on `ctx:arity2` /
`ctx:kind_int` / `si:kind_int` at -O1, and on the datum kind mutants
(`datum ben int` / `datum arity 1` / `deadline bytes` / `datum int`)
at both levels. The D2 rule (user decision 2026-11-05, structural
faults only at default, named checks at -O1) wants these to become
named rejections at -O1; pre-existing on every route including BASE,
so recorded here, not fixed in lane l98.

CLOSED by lane l99 item 1 (`a724e5d33`, 2026-11-16) for the decided
set: the `txinfo:kind_int` / `sigs:kind_int` mutants (plus the
nested-route `ctx:arity2` / `ctx:kind_int` / `si:kind_int` and
datum-kind mutants) are named rejections at -O1 on every route via
opt-in `~d2_checks` probes; default keeps the fault with zero byte
change. The -O1 rises are the measured cost of the named checks — q4
sweep BASE `a26f2e900` vs HEAD (221 programs: 0 BASE-ok→HEAD-fail,
0 default byte diffs, 125 -O1 rises with identical verdicts; evidence
`T/l99-adabasic/r1/q4-sweep.json`, per-file listing in GAPS LD-A3).

REOPENED in part by Fable review r1 B3 (2026-11-17): the entry's own
listed rows `range`/`outputs:kind_int` and short-TxInfo still fault at
-O1 (pre-existing on BASE, no verdict change), so CLOSED claimed more
than ships. Residue, all faulting at -O1 with checks ON (review r1
`probe/d2.py`, `logs/compare-d2.log`):
- `range:kind_int` (`TxInfo.validRange = I 5`) on deadline,
  shared_valid_from, FC01 port, FC05 claim, FC05 port, FC06 refund;
- `outputs:kind_int` on paid, FC05 claim, FC05 port;
- short TxInfo (`txinfo:15`, `txinfo:0`) on every signer-reading route
  (accept, signer, count, ifbody, enrolled, sha2signer, hashlock,
  shared_signer, FC01 refund/port, FC02 port, cancel, claim, FC06
  refund, FC03, FC05 port) via `validate_exact_list_with_field`
  (`residual_sc_fragment.ml`, the `txinfo_validation` used by
  `signer_present_gen` / `bound_with_max_gen` / `count`), which
  received no D2 null proofs (only `validate_exact_list` did);
- `redeemer:kind_list` on redeemer-message/hash routes (redeemer-shape
  class, ADDENDUM 3).
Decided set stays closed; the residue above stays open until D2 probes
cover `validate_exact_list_with_field`, the range/outputs kind gates,
and the short-TxInfo arity gates at -O1.

Lane 99 r11 (2026-11-21, branch `family/adabasic-residuals-20261116`,
commits b3e76b748/125e0812e/2daa57746/0062dde96/f07bccdad): residue
CLOSED. D2 named checks ship at -O0/-O1/-O2 through the opt-in
`~d2_checks` mechanism; default keeps zero byte change:
- `validate_exact_list_with_field` and
  `validate_exact_list_with_named_fields` (TxInfo walk) null-prove
  every tail/head step (short TxInfo names the reject; the
  ScriptContext field walk stays raw, gate-owned — the discharged
  gate proves the ScriptInfo arity first);
- kind probes (want 0/2/4) before the validRange/outputs/redeemer
  unwraps: validity standalone + in-context _d2 trio, paid
  standalone closures + in-context _d2 pair, redeemer message/hash
  standalone + in-context _d2s, constr dispatch in-context _d2;
- nested old-surface validity/paid/dispatch legs and the boolean
  AND/OR signer path thread `~d2_checks` through.
Evidence (T/l99-adabasic/r11/): d2-BASE.json vs d2-HEAD.json — all
22 residue rows named rejects at -O1, fault class unchanged at
default, 0 accept flips at any level; q4-sweep.json — 0 flips and
0 default/off byte diffs over 221 tracked .abas, 16 o1 + 9 o1-off
rises all verdict-identical with accept-cell fees
(q4-analysis.md, q4-rises.json; ADDENDUM 7 recomputed per the
reviewer's table — every FAM-1 twin row (signer/count/paid/combo,
OLD = main's shipped-artifact pins) holds with ZERO allowance,
off/old 0.38-0.95 on the r11 numbers; no tolerance GAPS row.
Evidence `T/l99-adabasic/review-r11/twin-cap.txt`); 1332-source check==compile
matrix 0 mismatches (matrix-compare.json, matrix-rises.json);
1569-file other-language sweep effective 0 DIFF
(sweep-other.json; the single CU-132 row was a 300 s contention
timeout, both trees byte-identical on rerun: sweep-cu132-note.json);
whole test/adabasic green (checks.log) incl. new
test_r11_d2_residue, with the -O1 ceilings re-pinned per the files'
lane convention (FC01 CPU 34,990,014 -> 43,027,596, memory
138,211 -> 170,171; FC05 Cancel pretty 55,679 -> 72,185, compact
23,291 -> 28,033, flat 864 -> 1,063) and the W8-002 flat paid twin
expecting the named reject at -O1 (fault stays at default);
native-identity 5/5; -O1 source maps full with private a4g0d2_*
names only (ruling 25).

Lane 99 r12 (2026-11-22, branch `family/adabasic-residuals-20261116`,
commits de2c6d89c/a7664765d/96a8629b6): deeper-field residue CLOSED
(review r11 N1+N4, all pre-existing on BASE, no verdict change):
- validity core null-proves the range-fields head and both arity
  tails and kind-probes the lower bound (`range:arity0`,
  `range:arity1`, lower bound `I 3` name at -O1 on deadline,
  sharedvalid, claim, fc05port, port01, refund06; the datum-deadline
  leg keeps the raw walk);
- paid core kind-probes each output element (`outputs` element `I 1`
  names at -O1 on paid, claim, fc05port);
- signer core, count core (member + validate walks) and the Boolean
  `contains` walk kind-probe each signatory element (element `I 1`
  names at -O1 on the 16 signer-reading routes);
- redeemer constr dispatch threads `~d2_checks` into the arm arity
  walk (fc06port Claim arm names `Constr 0 []`; ADDENDUM 3
  redeemer-shape class);
- flat CONTEXT paid legs lower the projected arm through the `_d2`
  entry, so `-O1 --unchecked=ledger-context` names
  `outputs:kind_int` (N4); the locked_fc01 `range:kind_int` row is
  untouched by decision (never edit that directory);
- review r11 N3 kept: the retained index runs the tail on the raw
  step (the head proof covers it); measured on the before/after pair
  r12/d2-HEAD-probes.json (MID de2c6d89c, probes before the N3
  removal) vs d2-HEAD.json, 0 verdict changes and every changed -O1
  artifact smaller in flat bytes and fee (17 -O1 + 2 -O1-off,
  x0.9558-0.9937), confirmed by the reviewer's independent
  MID(de2c6d89c)->HEAD isolation on 128 rows
  (T/l99-adabasic/review-r12/compare-mid-head.txt: 0 verdict
  changes, 22 changed -O1/-O1-off artifacts all smaller).
Mechanism unchanged: opt-in `~d2_checks`, default and
`--unchecked=ledger-context` default byte-identical. Evidence
(`T/l99-adabasic/r12/`): d2-BASE.json (534307de5) vs d2-HEAD.json —
every listed row named at -O1 (and -O1-off where the leg runs: 77
fault->named, 0 named->fault, 0 flips, unread fields on non-reader
routes still accept); q4-sweep.json — 221 tracked .abas, 0 flips,
0 default/off byte diffs, 16 -O1 + 13 -O1-off rises all
verdict-identical with accept-cell fees (q4-rises.json; twin-cap.txt:
ADDENDUM 7 holds every FAM-1 twin row with ZERO allowance, off/old
0.43-0.96); matrix-compare.json — 1332 sources, 0 same-flags
check==compile mismatches; family-sweep-88.json — 0 diffs;
srcmap-check.txt — -O1 maps full (positions superset, default
identical); whole test/adabasic green incl. new test_r12_d2_residue.

Lane 99 r13 (2026-11-22, branch `family/adabasic-residuals-20261116`,
commits bfd858ac4/f2f81aeed; THIS ROUND: review r12 N1-N3, one class):
- N1 deeper residue CLOSED (all rows pre-existing and identical on
  BASE 9259184a2): the lower-bound inner walk null-proves `lb_fields`
  and kind-probes the extended bound (`Constr 0 []`, `Constr 0 [ext]`,
  extended `I 3` name at -O1 on the 7 range routes), the extended
  finite value is null-proven + kind-probed (`Constr 1 []`, finite `B`
  name), the closure tail is null-proven (`Constr 0 [ext]` names);
  the paid core null-proves `txout_fields`/`after_addr` and
  kind-probes the address (`Constr 0 []`, non-Constr address name at
  -O1 on paid, claim, fc05port); the retained redeemer field is
  kind-probed in `with_redeemer_field_in_context` (the tail/head walk
  needs no proofs — the dispatch already null-proved the exact arity
  walk of the same redeemer value) and, with the full
  tails/head/kind pattern, in the standalone `with_redeemer_field`
  (the fc06port Claim arm reads its preimage through the standalone
  helper because its hashlock REQUIRE precedes the signer leg, so
  fc06port `Constr 0 [I 1]` names at -O1 too).
  Mechanism unchanged: opt-in `~d2_checks` (now mandatory on both
  redeemer-field helpers; pascard/karda/cardalog and the legacy
  narrowing callers pass `false`), default and
  `--unchecked=ledger-context` default byte-identical.
- N2 (review r12 cost): the duplicated `valid_range_tail1` null proof
  removed as a pure removal (the remaining `valid_range_head` proof
  dominates it on the same variable); default identical, changed -O1
  artifacts only smaller.
- N3: the r12 N3 sentence now cites the before/after pair
  (r12/d2-HEAD-probes.json at MID de2c6d89c vs d2-HEAD.json, plus the
  reviewer's MID->HEAD isolation).
Evidence (`T/l99-adabasic/r13/`, HEAD 012944b5d for code; branch
tip 8c081247d adds the FC01 ceiling re-pin and this DEBT-figures
paragraph on top):
test_r13_d2_residue pins the 17 new rows plus the legacy-arm preimage
row (named at -O1, fault class unchanged at default, 0 flips);
d2-BASE.json (9259184a2) vs d2-HEAD.json — 84 fault->named at -O1 /
-O1-off (35+35 range, 6+6 outputs, 1+1 redeemer), 0 flips, 0
named->fault, 0 default/default-off byte or verdict changes, unread
fields still accept; N2 isolation BASE vs d2-MID2.json (bfd858ac4):
0 verdict changes, 8 changed -O1 artifacts all smaller, default
identical; q4-sweep.json — 221 tracked .abas, 0 BAD (no BASE-ok ->
HEAD-fail, no rc/diag change, no default byte diff), 7+7 -O1/-O1-off
rises all verdict-identical with accept-cell fees (q4-fees.txt);
twin-cap.txt — ADDENDUM 7 holds every FAM-1 twin row with ZERO
allowance (off/old 0.43-0.96); matrix-compare.json — 1332 sources, 0
same-flags check==compile mismatches (18/17 -O1/-O1-off sha diffs =
the 7 tracked risers plus 11/10 generated review probes, 0 flips);
family-sweep-88.json — 0 diffs (83 compile on both trees, 5 cardalog
FC01/04/06/07 ports refuse identically, pre-existing E3013);
srcmap-check.txt — -O1 maps full (positions superset, only private
a4g0d2_* names added, only the removed N2 binder dropped); census.txt
— deltas are chooseData/nullList/ifThenElse/error only; the FC01
-O1 ceilings re-pinned per the files' convention (CPU 44,264,444 ->
46,282,256, memory 175,837 -> 184,569); whole test/adabasic green
(95 suites, 1367 cases); native-identity 5/5; parity-audit exit 0.

Lane 99 r14 (2026-11-22, branch `family/adabasic-residuals-20261116`,
commits 37e980cf3/94bbb027d/9c9a3f09c; THIS ROUND: review r13 N1-N3,
one class):
- N1 paid-walk residue CLOSED (all rows pre-existing and identical on
  BASE ed1d2a807): the paid core kind-probes the output Value (Map),
  the currency symbol and token name (bytes), the ADA token map (Map)
  and the amount (int) and the credential and its hash (Constr/bytes),
  and null-proves the address and credential field lists, when
  ~d2_checks — 14 fault classes x paid/claim/fc05port x -O1/-O1-off
  close to named rejections (84 closures), 0 flips, 0 named->fault, 0
  default/default-off byte or verdict changes, unread fields still
  accept. Test `test_r14_d2_residue` pins the 14 new rows plus the
  two-outputs credential row (named at -O1, exact fault text at
  default, accept cells unchanged).
- N2 (review r13 cost): the duplicated standalone redeemer tail/head
  proofs removed as a pure removal (the dispatch's exact-arity walk
  dominates them on the same redeemer value; binds range-checked at
  ABAS-E2254); default identical, only fc06port -O1/-O1-off change
  (flat 2825->2813 / 2095->2082, fee down), every other row identical.
- N3: the r13 Evidence line now names the true branch tip 8c081247d.
Evidence (`T/l99-adabasic/r14/`, BASE ed1d2a807, HEAD = N1+N2):
d2-MAIN.json vs d2-N1c.json — 84 fault->named at -O1/-O1-off, 0 of
anything else; d2-N1c.json vs d2-N2.json — 0 verdict changes, 1+1
changed -O1/-O1-off artifacts, both smaller; q4-sweep.json — 221
tracked .abas, 0 flips, 0 default/off byte diffs, 2+1 -O1/-O1-off
risers all verdict-identical with accept-cell fees (q4-fees.txt);
review r14 Q3 twin-cap (OLD = BASE ed1d2a807 older-lowering API via
`Residual_sc_surface.parse_legs_lines` -> `compile_legs_with` /
`compile_count_with`, OFF = forward `--unchecked=ledger-context`;
replaces the r14 lane-96 pins from d1dab6f3c; evidence
`T/l99-adabasic/r14/review-20261122-195952/cost/table.json` and
`cost/NOTES.md`) — ADDENDUM 7 holds every FAM-1 twin row (paid -O1
needs the measured D2 allowance, holds-a=D2; all other rows hold with
zero allowance): signer default off/old 0.95145 (OLD 8561.28, HEAD-off
8145.63), signer -O1 0.95913 (OLD 18877.86, HEAD-off 18106.33), count
default 0.54831 (OLD 18452.44, HEAD-off 10117.69), count -O1 0.29646
(OLD 59037.45, HEAD-off 17502.15), paid default 0.98948 (OLD 19306.06,
HEAD-off 19102.93), paid -O1 1.29198 before allowance (OLD 40026.28,
HEAD-off 51713.26, allowance 10797.58, cap `(OLD+allowance)*1.02 =
51840.34`, passes by 127.08; residue 889.40 lovelace / 7 Flat bytes /
1.74996%, registered per ADDENDUM 7 below), combo/FC05-Claim default
0.81483 (OLD 31350.18, HEAD-off 25545.18), combo -O1 0.86038 (OLD
92122.95, HEAD-off 79261.00); matrix-compare.json —
1332 sources, 0 same-flags check==compile mismatches; 88-source
other-language sweep 0 diffs and all 286 tracked .pascard byte-identical
at default and -O1 (BASE!=HEAD: 0; refusing fixtures refuse identically);
srcmap-check.txt — -O1 maps full (positions superset, only private
a4g0d2_* names added, only the removed N2 binder dropped); census.txt
— deltas are chooseData/nullList/ifThenElse/error only; the FC05
Claim -O1 ceilings re-pinned per the files' convention (pretty
271,878 -> 284,593, flat 2,132 -> 2,288, double-CBOR 2,138 -> 2,294;
Cancel pins unchanged); whole test/adabasic green; parity-audit exit
0.

### DEBT-ABAS-SPENT-REF-SHAPE: the shared spent-reference check tests kinds only (TxId length/sign unchecked — DECIDED, no runtime check)

Fable r1 review N4 (pre-existing, shared builder, not this lane): the
lane-96 item-2b `with_spent_ref_checked` intent (recorded on every
forward Spending arm, discharged fused into the gate walk) checks the
TxOutRef SHAPE (Constr tag 0, exactly two fields, bytes then integer)
but not the TxId VALUE: 31-byte, 33-byte and empty ids, and a negative
index, all accept at default and -O1 on every checked row
(review-r1 q1-head.json `ref-id-long33` / `ref-id-short31` /
`ref-id-empty` / `ref-idx-neg` cells). Pinned as the intended boundary
in `test_eq_spent_ref.ml` (`test_fixture_accepts_well_formed`: "accepts
a short id", "accepts a negative index"). DECIDED per ADDENDUM 13(7)
(user decision 2026-11-23, initial release; recorded lane 99 r20):
ledger-impossible shapes get no runtime check — a ledger-issued
reference always carries a 32-byte txid and a non-negative index — and
the shape is disclosed in `lode/GAPS.md` (2026-11-24 r20 entry) instead,
consistent with the decoding-strictness decision. Closed as a work item;
the disclosure is the deliverable.

## Midnight direct-ZKIR emitter scaling notes (2026-09-29, MZK-O R9 review)

Surfaced by the R9 twin convergence work (`fb1c010dd`); controller decisions
recorded in `implementer/midnight-r9/REPORT.md` open questions.

### DEBT-MID-EMIT1: `instruction_by_id` is the same quadratic class as the fixed `wire_by_id`

`src/midnight/direct_zkir_emit.ml` `instruction_by_id` still does
`List.find_opt` over the full instruction list per branch-arm lookup — the
same O(n·lookups) shape that made `wire_by_id` cost ~95% `caml_equal` samples
on the 54K-op S3 twin before the R9 indexed `wire_by_id_tables` fix. Cold on
the current corpus (the twin has 2 branches), so deliberately not fixed in R9.
Trigger to fix: any branch-heavy program (wide EVALUATE/MATCHING lowering)
profiling hot here; fix shape is identical (indexed table in
`dependency_tables`, first-wins).

### DEBT-MID-EMIT2: worklist skip-check scaling (noted, no action)

R9 Item 1's dependency-driven worklist re-attempts an instruction only when
touched wire facts change; per-wave cost is O(remaining × touched-set). Fine
at 27K instructions (both twins converge: 437s/445s CPU), but a ~10x bigger
program with fat touch sets would need a coarser generation scheme. Recorded
for the next scaling wall; no action until profiled.

## Explicit-purpose lanes: cost follow-ups (2026-10-13)

### DEBT-EP-PASCARD-COST: the new PasCard compiler's output is larger and dearer than the retired state machine's

Requested by the user on 2026-10-13, with the approval to delete the old
state machine: look at UPLC size, CPU and memory and get back to the old
values eventually.

Measured 2026-10-13 by the controller with `pluc`, lane `family/ep-pascard`
at `287036620`, the locked vesting program, one accepting spending context
(signed by the beneficiary, lower validity bound after the deadline):

| Route | UPLC text | CPU | Memory |
|---|---|---|---|
| new compiler (`ep_*`), the fixture as locked | 177,547 bytes | 55,800,042 | 222,339 |
| old state machine, same program plus the one-line in-file record | 34,757 bytes | 22,923,076 | 63,153 |

The two rows are not like for like:

- The old route skipped checks. Of 13 malformed datum and reference shapes
  it accepted 7; the new route rejects all 13. The target is the old size
  and cost with every check kept.
- The old route's artifact was compiled at O3 (`[BE-OPT-FORCE] residual
  artifact without source map forces optimization O3 (requested O1)`); the
  new route printed no such line. The new route at O3 is not measured.

To reproduce the old row after the deletion: build the compiler at
`287036620` and compile the source `locked_declared_record` from
`test/pascard/test_qr_locked_route.ml` at that commit.

Update 2026-11-03 (lane 49, PasCard WP2 round 3 measurement, WP1 head
`6cef0f4c3`, default = O3, fixed pluc, contexts from
`scripts/cost/contexts.py`; pluc CPU/memory units are deterministic).
Locked fixture now vs the retired state machine, every check kept (54/54
sampled rejects reject by explicit check; the retired route accepted 7 of
13 malformed datum/reference shapes):

| Route | UPLC text | CPU | Memory |
|---|---|---|---|
| new compiler, locked fixture | 21,337 bytes | 14,580,998 | 68,241 |
| retired state machine | 34,757 bytes | 22,923,076 | 63,153 |
| delta | -38.6% | -36.4% | +8.0% |

Per-class split (fee table, same fixture): PasCard ties for best (FC01,
FC05-claim) or trails by <=1% (locked, FC05 dispatcher) except FC03
(-7.5%: pascard 374B/14077849/54623 vs karda 345B/13034580/51171, fee
+1550.40; cardalog identical cost to pascard). FC03 cause: different
source algorithms (`CountUnique(Context.Tx.Signatories in Authorizers) >=
2` vs Karda's membership-map-then-sum), not a duplicated emission
(tailList 20 vs 15, headList 16 vs 13 from the walk shape; +29 flat bytes
of extra applications; `reuse.py` walk structure identical). Ranked
hypotheses found no PasCard-local, measurement-supported cause for any
remaining gap: the ledger-context envelope (~45%) and fault guards (~36%)
are shared backend lowering whose checks must stay; the memory residual
(+8.0%, 68241 vs 63153) scales the same way in all five languages with no
PasCard-local part identified.

Target status: text and CPU now beat the retired route with strictly more
checks, so those halves are met. This entry stays open narrowed to the
memory residual only, pending a controller-side cause (shared scaling,
outside PasCard code).

Plan for the whole language family (2026-10-13):
`lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`.

Method: follow the performance loop of the shared rules. First measure the
split (context and TxInfo envelope checks, the two casts, the two library
functions, optimization level); change code only from that measurement.

Same class, smaller: the CABOL declared-record walk costs 13.3% more CPU and
14.9% more memory on the tagged fixture copy (25,030,723 CPU, 89,504 memory
at `47b808f44`); the Karda fixture grew from 50,583 to 63,184 bytes when the
library lambdas started to run (`e2be3685a`).

## Residual-closure takeover: findings of 2026-10-13

Found by the controller (Claude Opus 5.5) and the reviewers (gpt-6.1-sol
through codex) after the takeover of the residual-closure campaign from the
ZCode session. None blocks the campaign close; each is a real defect or a
stale record.

### DEBT-RC-DUNE-PRIVATE-CMI: PasCard tests read private interfaces that dune does not track

`src/pascard/dune` (`pascard_main`) and several stanzas in `test/pascard/dune`
pass `-I src/pascard/.cabol_pascard.objs/byte` to bind private modules
(`Ep_*`, `Product_compile`). Dune has no dependency for those `.cmi` files.
After a change in the PasCard library the first `dune build` fails with
"make inconsistent assumptions over interface" or "Ep_compile ... is
missing"; a second build passes. It hit every merge that touched PasCard on
2026-10-13. Fix: give the private modules a tracked home (an internal
library) or declare the dependency.

Fixed 2026-10-18 by declaring the dependency. An internal library is not
possible: the public `Pascard`, `Canonical_v2` and `Flagship_envelope` use
`Product_compile`. Making `Product_compile` public would move the pinned
installed CMIs (`test_pc03_installed_api`). A `%{dep:...}` in `flags` also
reaches the link and makes ld warn; `preprocessor_deps` alone is ignored or
cut off early. The fix: `src/pascard/dune` writes `private_cmi.stamp`, a
checksum of every library CMI, and the four stanzas prepend it to their
source in a comment (then a line directive). Checked on a small dune
project: without the fix a private interface change breaks the next link;
with it both consumers rebuild and run.

Re-checked 2026-10-24 (lane 12, family/compiler-backlog-20261024): a fresh
change to `src/pascard/ep_compile.ml` (inferred interface) rebuilt its
consumers on the first `dune build -j 1`; `test_rb01_private_profile` passed.
**CLOSED.**

### DEBT-RC-MERGE-GATE: the campaign merge gate did not read the test output until 864d2141c

`lode/language-family/residual-closure-2026-10-05/lane-merge.sh` passed the
test run through a helper that keeps only the last 5 or 20 lines and then
searched those lines for failing signatures. Merges before `864d2141c` had
no real test check from this gate. The full forced run of 2026-10-13
(438 suites, 8,416 tests) found no failure outside the base record, and one
stale pin inside it (`pascard-pc03-installed-api:0`, re-pinned in
`daecdb2e2`). Lesson for the next campaign: a signature in the base record
is not checked; keep the record short and re-derive it at each stage exit.
`reg-c07-lexer-columns:15` is still in the record (temp-directory
dependent under load); it needs a private temp path.

### DEBT-RC-KARDA-RAW-INTERNAL: Karda forms that pass the checker and fail in code generation with an internal message

**CLOSED 2026-10-24 (lane 12, commits 1db3d9aad, 8dee5ed8b).** The checker
(`src/karda/locked_check.ml`) now refuses every form below with a located
diagnostic (KARD-E2823 / E2828 / E2833; register KRD-44..48); the emitter is
unchanged, so no artifact changed. The emitter's other internal messages were
checked one by one; none is reachable from a program that passes `check`
(inventory: `lode/critical-review/compiler-backlog-20261024/LANE-REPORT.md`). Regression:
`test/karda/test_karda_locked_internal_refusals.ml`. Original entry:

Two of this class were fixed on 2026-10-13 (`f633e1d24`: `+/` and `&/` over
an unchecked list; `2336d13d6`: `&/` over a membership vector never
succeeded at run time). Still open, all fail closed (no artifact):
- `bytes[`len(first constrFields ctx`redeemer)]` ends with the raw text
  `locked_surface: emit_as_rawbytes on a non-bytes operand`;
- a membership vector passed through a lambda helper
  (`allHold:{[mask] &/mask}; allHold[signed]`) ends with
  `locked_surface: unbound name mask`;
- the same pattern exists for `emit_as_list on a non-list operand` and
  `reduce over a non-vector operand`.
The checker must refuse these with a located diagnostic, or the emitter must
support them. The two fixed defects were found only because a reviewer
evaluated compiled scripts; most Karda tests and the whole corpus sweep stop
at `check`. See the guard in
`lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`.

### DEBT-RC-CABOL-BUILTIN-ARGS: CABOL does not check the arguments of builtin FUNCTIONs and CALL names early

**CLOSED 2026-10-24 (lane 12, commits aa2335dd7, 2427b6b9f; register
CBL-58..60).** The semantic check (`src/validation/type_checker.ml`) checks
the arity and argument kinds of the 96 mapped builtin FUNCTIONs (TYPE007)
and refuses unmapped FUNCTION names (TYPE008); the unknown-CALL error is
located and `cabol cps` reports it like `cabol compile`. Calibration: the
first strict kind table refused 14 compiling corpus programs (CU-023, -027,
-045, -050, -051, -056, -114, -123, -124, -127, -145, -226, -229, -230).
Two causes were errors in the table itself (SLICE-BYTESTRING is (start,
length, bytes); BLS scalarMul is (scalar, element)). The rest pass Data
where bytes or an integer is expected (bytes-shaped LINKAGE fields, which the
lowering unwraps with UnBData, and Data array elements); the check admits
these, so no compiling program is newly refused. Whether every admitted
Data-array shape is unwrapped at run time is not yet checked at value level
(see the follow-up entry DEBT-CBL-DATA-ARRAY-BUILTIN-ARGS once the lane
review settles it). Original entry:

- `FUNCTION INTEGER-TO-BYTES(WS-N, 8, TRUE)` (arguments in the wrong order)
  compiles; the right order is (big-endian, width, value).
- `FUNCTION INTEGER-TO-STRING` parses and then fails with
  `[BE-CODEGEN] Builtin INTEGER-TO-STRING not yet mapped`.
- `cabol parse` accepts an unknown `CALL` name; `cabol compile` refuses it
  with a diagnostic; `cabol cps` ends with an uncaught
  `Cabol_cps.Transform_error.Error`.

### DEBT-CBL-DATA-ARRAY-BUILTIN-ARGS: Data array elements at typed builtin positions are not unwrapped by the lowering

**OPEN (recorded 2026-10-24, lane 12 round 2; from the round-1 review
dossier `lode/critical-review/compiler-backlog-20261024/REVIEW.md` and
its 14-program evidence table).** The semantic check admits Data array
elements at integer/bytestring builtin positions (they are UNKNOWN to
the kind check), but the lowering only unwraps scalar/qualified LINKAGE
operands (`prepare_native_args` in `src/cps/transform_expr.ml`);
array elements take the unchanged path, so the raw Data value reaches
the native primop and faults. Confirmed missing unwraps (isolated
emitted-read probes, each exiting 6; whole-contract reachability is NOT
established):
- CU-145:455 — signatory array Data element into EQUALS-BYTES, no
  `unBData` (the contract also has an earlier initializer fault, which
  limits end-to-end reachability claims);
- CU-229:945,960 — nibble/prefix arrays into CONS-BYTES, no `unIData` /
  `unBData`;
- CU-230:370,376 — coefficient array into G2-SCALARMUL, no `unIData`;
  array-fed G2 uncompress likewise lacks `unBData` (the PIC X(1)
  G2 carrier itself is native and valid).
The other 11 programs of the table are correct at their sites (`unBData`
at LINKAGE reads, or native-byte producers such as SERIALISE-DATA /
APPEND-BYTESTRING results, which need no unwrap).
Fix direction (a separate lane): the lowering unwraps Data array
elements at typed builtin positions; that lane changes those programs'
compiled output. Not fixed in this lane (kind check only).

### DEBT-RC-CLG-MINT-COUNT: the per-policy mint count does not deduplicate token names

**CLOSED 2026-10-24 by user decision (distinct-token meaning), fix commit dcf4437ec.**
`mint_policy_asset_count/2` (lane r4mv, register CLG-29) counted mint-fixture
rows under a policy; the whole-mint count next to it deduplicated decoded
token names (`src/cardalog/cardano_relations.ml`, about lines 2615-2664).
The user decided the distinct-token meaning: both counts now deduplicate on
the canonicalized (policy, token) atoms through one shared helper
(`distinct_mint_asset_keys`), so they cannot drift again; register CLG-29
states the distinct-token meaning with the decision date. Regressions in
`test/cardalog/test_minting_boundary.ml` pin the gold/silver example
(3 before, 2 after), the no-repeat, absent-policy, absent-mint, and
whole-equals-sum-of-per-policy cases. No compiled script changed: neither
count relation has a CardaLog UPLC lowering, no corpus program declares
either, and the six `examples/cardalog/*.clog` programs compile
byte-identically to the integration head.
(Amendment, 2026-11-03, lane 48: the "no lowering" clause above is kept
as written for the closure record. Precisely: lane r4mv (register
CLG-29) added the checked declaration, registry, and planner lowering
for both count relations in `src/cardalog/cardano_relations.ml`, but no
CLI route compiles them to UPLC — using one is still a shape refusal
(open item CLG-C4) — so no compiled script changed. History above is
not rewritten.)

### DEBT-CLG-EMPTY-TOKEN-NAME: a CardaLog mint fixture cannot hold an empty token name

**CLOSED 2026-10-24, commit aa90a1bf0.** Found by the lane 12b review
(gpt-6.1-sol, 2026-10-24); pre-existing. A mint fixture row `(P1, "", 1)`
was refused with `CLOG-E2513: quoted token_name literal must be 0-64
hexadecimal characters (0-32 bytes)`, on the base 1d2a7b4ca and after the
distinct-token fix. The message allows 0 characters, but the shared
decoder `Hex.decode` (`src/common/hex.ml`) returns `None` for the empty
string. The ledger allows an empty token name (common for NFT and
single-asset policies), so such a mint could not be modelled at the
checked or reference level. Fix: `Checked.decode_hex_nominal_literal`
maps the `token_name` spelling `""` to the empty byte string (fixture
rows, quoted literals in rules and source facts, and ground keys in
every keyed mint/value view); `Hex.decode` keeps refusing empty input
for every other nominal. Regression tests in
`test/cardalog/test_minting_boundary.ml` (accept with count 1, empty vs
`"00"` counted as 2 distinct tokens, quoted-literal join, empty policy
still refused, odd/non-hex/33-byte still refused with the exact prior
messages) and `test/cardalog/test_value_relations.ml` (empty-name sum);
model/chain agreement shown by evaluating the compiled
`mints_exactly_one` residual against a ScriptContext holding
`(P1, "", 1)` + `(P1, "676f6c64", 2)` with the fixed pluc
(two-token rejects, each one-token mint accepts — the reference
evaluator agrees on all three). Register CLG-15/CLG-29 updated.

### DEBT-RC-REGISTER-COLLISIONS: five register numbers are each used by several rules

**CLOSED 2026-10-14 by user ruling 12, commit a658a4308.** The earliest
heading of each number kept it. Thirteen later headings took the next free
number of their prefix, each with one provenance line. The applying run
counted 401 citations: 129 rewritten, 230 left undecidable, 42 kept.
Undecidable citations were not guessed.

`PAS-23` and `CLG-20` were renumbered on 2026-10-13 (goal item 0.6). Five
more numbers collided in the same way and were recorded by a controller
note in their register file: `CBL-31` (six entries), `ABA-25` (four),
`KRD-20` (three), `PAS-22` (three), `KRD-21` (two). Also: the AdaBasic
register's ABA-12 sample `SELECT CASE REDEEMER` parses and is refused by
`adabasic check` (`ABAS-E2204`); the working spelling is
`SELECT CASE Ctx.Redeemer`.

### DEBT-RC-STALE-CORPUS-TEXT: corpus notes and ledger fields that are stale

- 52 `LIMITATIONS.md` files of earlier lanes still say that Karda has no
  minting combinator; it has one.
- The ledger's `diagnostic` field is stale on many rows that now exit 0;
  the unit notes were re-baselined (N-1), the ledger field was not.
- `catalogue-map.jsonl` differs from `dispositions.jsonl` in the `wave`
  field on 29 rows; three were named stale and two of them corrected.
- Header dates of artifacts are authoring dates; the H-3 census counts 637
  of them as older than the row's first revision date. No rule asks for a
  rewrite.
- The family census (`make test-family-contract-coverage-*`) fails on the
  base as a whole; the pin of `examples/adabasic/always_accept.abas` is one
  of its stale rows.
- CU-149: the CABOL bullet "no builtin" for the integer encoding is not
  re-derived (the catalogue has `INTEGER-TO-BYTES`).
- CU-008, CU-082, CU-128: accepted Karda artifacts stay byte-frozen although
  part of their byte-length leg is spellable since lane r4bs.

**RESOLVED 2026-10-17 on lane family/stale-corpus-text (commits below;
working tree verified after each step, no assertion weakened).**

- Minting combinator (`94808373c`): 50 `LIMITATIONS.md` files corrected
  to the current truth — `PlutusV3.mintingValidator` + scalar own-policy
  mint view sanctioned by KRD-27 (residual-closure R3 lane MK, merged
  2026-10-08), census views by KRD-30 (R4MV, merged 2026-10-13);
  per-row open improvements cite R3-MK report section 5. Recorded-gap
  postures stand; re-derivation open, not done. Count note: 48 files
  carried the literal phrase plus CU-129/CU-160 with variant phrasings
  (R4BS round-2 `f2de06aa0` had already fixed nine units' wording, hence
  50 not 52). Left deliberately: adabasic `SPENDING CONTEXT` lines and
  cardalog `minting_script/1` lines (other surfaces), CU-060's
  certifying-combinator sentence (not minting), and `.karda` artifact
  header comments (dozens still cite KRD-15(2); candidate follow-up —
  this lane's order scoped `LIMITATIONS.md`).
- Diagnostics (`0769451d4`): 565 exit-0 rows refreshed to the current
  route-sweep per-row result (sweep 775 HOLD, 0 REGRESS; evidence
  `sweep.jsonl`/`sweep.log`): 117 karda rows to their `CPS
  optimizations` line, 154 cabol + 154 adabasic + 140 cardalog rows to
  the current (empty) success output; 152 pascard `name:` markers
  verified current against live stdout (0 drift); CU-125 cardalog
  manifest and CU-125 adabasic/cabol success lines left as deliberate
  lane records. Proof: 565 rows changed, zero non-`diagnostic` field
  changes; zero exit-0 error-text diagnostics remain.
- Wave (`3181adc18`): 25 `catalogue-map.jsonl` rows set to W7, matching
  `dispositions.jsonl` (which carries `t28_resolution` + wave per the
  sanction `f32df290a`: "dispositions.jsonl carries t28_resolution +
  wave fields per row"; W7 doc selects exactly these 27 units; H-3
  `74abda132` corrected CC-0165/CC-0181 the same way). The 29: 25
  corrected here + 2 already correct (CC-0165, CC-0181) + 2 listed
  undecided (CU-165 `units.jsonl` wave is a third file outside the named
  pair; CC-0181's empty catalogue `unit_id` beside existing CU-181 is
  linkage, not wave). Remaining catalogue/dispositions wave diffs: 0.
- Header dates: DECIDED — left as authoring dates; no rule asks for a
  rewrite (entry's own finding stands).
- Family census: RESOLVED — `check_family_contract_coverage.py --audit`
  PASS and `--check-generated` PASS on this lane (evidence
  `census-audit.log`, `census-generated.log` in lane scratch), green
  since 2026-10-13 per the lane records; the `always_accept.abas` pin
  row passes with it.
- CU-149 (`0ff07bd7a`): CABOL bullet corrected — the integer-encoding
  half HAS a builtin (`FUNCTION INTEGER-TO-BYTES`, alias of
  `INTEGER-TO-BYTESTRING` for UPLC `integerToByteString`,
  `src/cps/transform_expr.ml:1579-1582`, sanctioned by CBL-34);
  re-deriving the sign-prefixed arbitrary-precision seal composition
  with it is an open improvement; artifact untouched.
- CU-008/CU-082/CU-128 (`0e474c70f`): all three decided NO with
  value-level evidence — CU-008's `:173` guard compiles but is vacuous
  (required-Just decode enforces Shape_bytes28 on player2,
  `src/karda/locked_ast.ml:390`; old/new bodies evaluate identically on
  28/27/1/0-byte contexts with the fixed evaluator, ACCEPT only on 28;
  `:110`/`:226` contradict in one body); CU-082 needs `sha3_256`
  (KRD-15(5) gap, concat alone would be a surrogate); CU-128's `int`
  operand must be a declared bytes-shaped field/quoted string/byte-view
  result (KRD-34) but the token name comes from an unsanctioned
  per-value map read, plus redeemer-index input gaps. Artifacts stay
  byte-frozen by decision; no digest refresh needed.

### DEBT-RC-MIGRATION-LEDGER-GATE: the locked-surface migration ledger gate cannot pass without a decision

**CLOSED 2026-10-14 by user ruling: the gate is retired.** The ledger
(`lode/language-family/locked-surface-migration-2026-09-14/`) and its
authority files stay as historical records. `make test` no longer runs
`test-locked-surface-migration-ledger`; the four ledger targets stay in the
Makefile, marked RETIRED, for the record. Lost with it: the machine check
that every CardaLog consumer occurrence is linked. The finding as recorded:

`make test-locked-surface-migration-ledger` fails before it compares a row:
its pinned CardaLog occurrence authority
(`cardalog-consumer-occurrences.json`, unchanged since `d8a068b1e`) does not
have the shape the checker expects (no `registry_sha256`; 67 occurrences of
kind `non-source` where the checker accepts `non-source-product`; 118
`assembly` resolutions without an id). With that validation forced off in a
probe, 1,446 errors remain, all CardaLog: the ledger has no occurrence links
for the 866 authority occurrences, and 76 CardaLog rows have a differing
link set. The rows of the other four languages validate. Older checker
versions fail the same way. The gate needs a reissued and re-pinned CardaLog
authority, or a checker adapter for the old authority shape. Found
2026-10-13 during the family census re-baseline (which is green again).

### DEBT-RC-GLM-LANE-TESTS: mock tests of the retired GLM lane dispatch fail

**CLOSED 2026-10-14 by user ruling: tests and tooling are retired.** The
GLM lane tests left `make test-family-contract-coverage-self-test` (and with
it `make test`); their targets are marked RETIRED in `make help`; the
scripts and the `.grok/skills/glm-lane` tooling stay for the record. The
finding as recorded:

`make test-family-contract-coverage-self-test` stops at
`test_glm_lane_dispatch.sh` (`sync done lane=pascard exit=2`);
`test-glm-four-launchers` and `test-fe-worktree-isolation` fail too (mock
dispatch exits 2; `instruction_census` finds an unclassified shared-lane
identity in `lode/language-family/m10/WO-GEN8.5-PROGRAMME.md`). They fail
the same way on the base. They test the ZCode and GLM lane tooling, which
is not in use since 2026-10-13. Decide: repair, or retire the tests with the
tooling.

### DEBT-RC-SOURCE-MAPS-LOCKED: source maps of the locked routes do not locate source lines

Found by the reviewer of the optimization-flag change (2026-10-13), present
with the base compilers and at every optimization level: the source map of
the Karda locked fixture carries original positions that do not exist in
the source, and the source map of the PasCard locked fixture has only one
anchor at the program header. The maps are consistent with the emitted
UPLC text (the backend validates that), so they do not break a build; they
do not help a reader either. The project rule asks for a source map that
is consistent with the generated code and for precise locations. Details:
`lode/critical-review/cost-autoresearch/optflag/REVIEW.md` on the branch
`family/cost-optflag` (section "Inherited observations").

### DEBT-SPAWN-SESSION-RACE: the secure-spawn session check fails when a child exits quickly

Found 2026-10-14 in the full gate of the evaluator pin (staging `709db3e69`).
`adabasic-rb01:0` ("retained installed route matrix") failed once with
`confirm_spawned_session[pid=...;sid=-1;sid_errno=3;...;waitid=0;...;wait_pid=0](.../pluc): No such process`:
the spawn helper asks for the session of the evaluator process, the process
has already exited, and `getsid` answers ESRCH, which the helper treats as a
failure. The same test passed three times when run alone, and a strictness
lane saw the same failure once with the old evaluator while the host was
loaded. The new evaluator exits faster, so the race may show more often. Fix
in the spawn helper (treat an exited child as confirmed, or let the child
wait until the parent has checked its session), with a stage test in
`test/secure_spawn/`. Not a failure of the evaluator or of a compiler.

**RESOLVED 2026-10-17** (commits `f6595d78e`, `bf5e911f6`, lane
`family/spawn-race`): `confirm_spawned_session`
(`src/common/secure_os_stubs.c`) now retries the observation when
`getsid`/`getpgid` answer ESRCH and the non-reaping `waitid` exit is not yet
visible: at most 100 observation rounds
(`CABOL_SPAWN_CONFIRM_ATTEMPTS`), requesting 1 ms of spacing between rounds
(`CABOL_SPAWN_CONFIRM_DELAY_NS`, so at most 99 requested 1 ms spacings).
That bounds the attempt count and the requested sleep budget; it is not a
wall-clock guarantee, since scheduling delay can stretch the elapsed time.
Each spacing sleep is completed from its `nanosleep` remainder after EINTR
with at most 8 interrupted resumptions per round
(`CABOL_SPAWN_CONFIRM_SLEEP_RESUMPTIONS`); other sleep errors end that
round's spacing explicitly. Definitive answers fail fast without consuming
the budget: a non-ESRCH session/group error returns at once even when the
other query reports ESRCH, a permanent `waitid` error (for example ECHILD)
returns at once with the observation fields kept, and only `waitid` EINTR
takes the next round. The helper succeeds as soon as either proof holds
(live child with `getsid == pid` and `getpgid == pid`, or unreaped exited
child of the successful `POSIX_SPAWN_SETSID` spawn); the kill-and-reap on
failure is unchanged, and the failure record gains `attempts=N`. The
security property holds: a child that could be alive in the parent's
session is never accepted. Evidence: `test/secure_spawn/` stage suite 14/14
(incl. a simulated ESRCH-then-late-exit success, both mixed EPERM/ESRCH
orders failing fast with EPERM, the ECHILD fail-fast, an interrupted-sleep
completion, and a sleep-EINTR-storm bound, plus the earlier exhausted-bound
failure record) and a real-spawn test (2,000 immediate exits all confirmed
and reaped with no zombie left, long-running child confirmed by its
session); `driver-d2` (50 tests), `driver-d3` (27), karda
`test_optflag_cli` (8) each pass 5/5 runs with two suites in parallel;
C warning flags clean.

### DEBT-CABOL-ON-SIZE-ERROR-DROPPED: CABOL accepts ON SIZE ERROR and drops its body without a word

Found 2026-10-14 in the survey of run-time checks for the check flags
(ruling 17). `src/cps/transform.ml` `wrap_size_error_handlers` compiles the
`NOT ON SIZE ERROR` branch and drops the `ON SIZE ERROR` body: UPLC
integers are unbounded, so a size error never happens and PIC sizes are
not enforced on computed values. The code comment names the risk (a
program that relies on the handler as an overflow guard gets no guard).
The compiler prints nothing. Fix direction: a compiler warning at the
dropped handler, located at the clause, or an enforced PIC range when the
handler is present (that would be a language change; ask first). Related:
GAP-M5 in `lode/GAPS.md`.

Closed 2026-11-13 by lane family/cabol-size-error-20261113 (commits
1848a107a lowering, 174fd8334 per-field stores + paragraph writes,
431962085 r1 cells): ON SIZE ERROR follows COBOL (user decision
2026-11-13) — CBL-86 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
and USAGE.md. A checked ADD/SUBTRACT/COMPUTE evaluates once, checks
the result against each receiving field's PIC (integer digits; an
unsigned PIC rejects a negative result), stores iff it fits and runs
NOT ON SIZE ERROR, else leaves the receiver unchanged and runs ON
SIZE ERROR; DIVIDE by zero with the clause is a size error
(STMT002 skipped), without it today's fault/refusal. Statements
without the clause are byte-identical to main (36/36 probe outputs
across default/-O1/-O0). Regression:
test/reg_CBL86_on_size_error.ml (45 value cells with real pluc at
O3/O1/O0, default and zero call budgets, incl. an over-budget shared
paragraph, plus malformed twins).

Note 2026-11-13 (lane 86 r3, review r2 F2): the checked semantics
apply per statement — only when THAT statement carries ON SIZE ERROR
or NOT ON SIZE ERROR. A NOT-only statement on overflow skips the NOT
body and stores the truncated value (low-order digits; unsigned
wraps modulo 10^digits). A statement with no phrase keeps the
historical unbounded behaviour (no truncation), also inside a
handler body and in a program that carries the clause elsewhere;
bare statements do not truncate.

Note 2026-11-15 (lane 86 r6, review r5 B1/B2): two corrections to the
note above. (a) A NOT-only overflow of a NEGATIVE result into an
unsigned picture stores the low-order digits of its ABSOLUTE value
per the COBOL MOVE rules (`SUBTRACT 1 FROM N`, `N = 0`, into `PIC
9` stores `1`, not `9`); the signed branch was already right. (b)
Handler-body writes inside loops are loop-carried values like any
other write (review r2 F3), not iteration-local. (c) A with-clause
division nested inside inline loops lowers whenever every arm
representation stays native (constant, literal, zero and runtime
divisors; live zero divisors run the ON body as at depth 0/1) and is
refused with a located `[CBL-86]` diagnostic only when its arms
disagree on a name that held `Data` (or a bytestring) just before
the loop. Regression: test/reg_CBL86_on_size_error.ml (52 tests).

Note 2026-11-17 (lane 86 r8, review r6 B2/N1/N3): the note above
is superseded. (a) Trailing-`P` pictures now store scaled values
(`0 - 7` into `PIC 9PP` stores `0`; capacity `(10^d - 1) * 10^tp`;
regression cell f6-n3-trailing-p-neg). (c) The gate is removed:
takes whose arms disagreed through a pre-loop `Data` fact lower
via entry-resolved arm ends (regression cells
f6-loop-nested-div0, f6-loop-nested-div-nonzero-data,
f6-b2-takeless-data-recv); the `[CBL-86]` backstop stays only for
live-arm disagreements no sweep shape reaches. Regression:
test/reg_CBL86_on_size_error.ml (60 tests).

Note 2026-11-17 (lane 86 r9, lane-69 review r15 NEW-ITEM, closed):
the default (pasted) route lost writes made in a PERFORMed paragraph
that precede a post-test (TEST AFTER) loop or an EXIT PERFORM CYCLE
— the caller rest fell back outside the loop's accumulator scope
(`m1-postuntil-dead` gave 0 for 2, `m1-postvary-dead` 0 for 2,
`n2-in-post-until` 0 for 1, `m2-times-cycle` 2 for 1; pre-existing
on main, no lane involvement). Three splice walls in
`src/cps/transform_perform.ml` are now descended under the loop's
own push decision (two-self body joins over the post-test checks;
kernel tails that are nested loop applications, with enclosing-self
awareness so outer recursions are never force-wrapped;
transfer-tailed branches absorbed instead of wrapped past the jump,
which ran on unwind with stale binders); gate-false paths are
byte-identical. The shared route crashed unlocated (`[BE-CPS-WF]
Free variable: I`) for an undeclared VARYING counter no caller
writes: a call site that binds no parameter now keeps the pasted
expansion instead of building a call around a free variable.
Default == shared == COBOL on all four shapes and a 41-probe
matrix (writes before/inside/after TEST AFTER UNTIL, TEST AFTER
VARYING, n TIMES, inline/out-of-line PERFORM, EXIT PERFORM, EXIT
PERFORM CYCLE, nested; dead and live IF arms; 1 and many
iterations; default/b0/-O1/-O0). Regression:
test/reg_CBL86b_pasted_loop_writes.ml (45 cells).

Reopened 2026-11-17 (lane 86 r11, review r9 B1): the 41-probe
matrix did not cover a loop body ending in `ADD` then an
unconditional `EXIT PERFORM CYCLE` — the default route still lost
the loop writes and the write after the loop there (72 wrong
cells per route; `ends_in_jump` did not see a jump after an
`ADD`). Fixed in `src/cps/transform_perform.ml` (`ends_in_jump`
now recognises a jump after any statements); re-closed with the
B1 regression cells (lane-69 m2 program plus `ADD 1 TO K` gives
COBOL 1 on default/`-O1`/`-O0`).

Note 2026-11-17 (lane 86 r9, review r8 B1/B2/B3, closed): B1 — a
statement after a checked take inside an inner TEST AFTER body,
under an outer UNTIL/TIMES/VARYING/counter-TEST-AFTER loop, spun
(the inner until-exit fell back to the bare arm flag when both
export packs declined, dropping the arm values while the outer
recursed with stale accumulators). Fixed in
`src/cps/transform_perform.ml` (VARYING + UNTIL lowerings): with no
capturing outer loop the bare flag has no consumer, so the exit
keeps the default and the enclosing splice threads the outer
continuation through it exactly like the take-last shape; the
record still re-exports upward. All 20 review-r8 spinning cells
now give the COBOL values (e.g. t_u1is_take_s 2001000); nothing
else changed value. Regression: 44-cell B1 extension matrix
(T/l86-sizeerr/r9/b1ext/, all COBOL, all routes) plus new
f6-b1-* cells in test/reg_CBL86_on_size_error.ml. B2 (IF in a
handler body yielding `unit ()`) was already fixed by the NEW-ITEM
commit (same splice family); pinned by new f6-b2-* cells
(300070). B3 — P-scaling: capacity is now 10^digits - 1
(high-order loss only; the old (10^d - 1) * 10^tp band wrongly ran
ON for 901..999 into PIC 9PP), and arithmetic stores
(ADD/SUBTRACT/COMPUTE, checked and bare) scale via
`lane86_fit_store` (7 into 9PP stores 0; 1234 bare into 9PP stores
2000; leading-P truncates to 0). `MOVE` stores keep the historical raw store (e.g. bare `MOVE 1234`
into `PIC 9PP` stores 12340 = BASE; COBOL decimal alignment stores
200), and so does `MOVE` into an array element — open gap, no
tracked source affected. Checked arithmetic into an array element
scales like the scalar case instead (checked `ADD 949` into `PIC
9PP` stores `900`; verified lane 86 r11). The r8
`(10^d - 1) * 10^tp` capacity note above is superseded.
Regression: new f6-b3-* cells; the reviewer's 100-cell p_* family
gives the COBOL EXPECT.tsv values on all four routes.
Boundary (pre-existing r3, not a regression): a take with a
trailing statement nested two loops deep (triple nest) keeps the
located `[CBL-86] cannot lower a SIZE ERROR take nested inside two
loops` refusal (three-deep propagation is not implemented); BASE
lowers the fit case to the COBOL value (verified lane 86 r11:
tri_c4f23498/tri_6751c116 give 200010000 on all four routes), HEAD
refuses located.

Note 2026-11-18 (lane 86 r12, review r11 B1/B2): two corrections to
the boundary above. (a) An ordinary double nest — a checked take
with a trailing statement inside `PERFORM n TIMES` directly inside
one other inline loop (`TEST AFTER`, `UNTIL`, or `VARYING`) — now
lowers to the COBOL value on every route (verified r12: the 12
review-r11 `dn2` programs plus neighbours give 200020000 fit /
30020700 ovf; the `TIMES` exit drops its own top-level take-split
records and threads the joined values outward). The old
double-nest `CBL-86` refusal is gone. (b) The sentence "take-last
triple nests lower fine" was untrue: `PERFORM 1 TIMES` over two
`TEST AFTER` loops, take-only and take-plus-trailing alike
(`t2_t1_ta_ta_fit/ovf_none/adds`, `tri_68d16dc5`, `tri_bfee06f4`),
compiled to a silent wrong value (30000000, every effect lost) on
every route, BASE identical — 24 both-wrong cells. Those shapes now
refuse located `[CBL-86] ... under a single-nested-loop exit with
an empty uncaptured rest ...` (the nested exit's take-split tuple
is computed and dropped, so no consumer exists for it). No silent
wrong value remains in the `tri`/`tri2`/`dn`/`dn2` matrices on any
route. A take sitting directly in a `TIMES` body inside one other
loop keeps lowering (the `TIMES` exit drops its own top-level
take-split records and threads the joined values outward); three
deep it lowers except under two enclosing `TEST AFTER` loops whose
bodies are each a single nested loop (`TEST AFTER` over `TEST
AFTER` over `TIMES`, and the `TEST AFTER` over counted-`TEST AFTER`
over `TIMES` twin), which refuses located `[CBL-86] ... under a
single-nested-loop exit ...` on every route (verified r12: 9
programs, 36 cells, e.g. `ta_ta_t1_adds_rn_fit.cabol:22:12`; the
base compiler computes 3000000000 there, losing every effect) —
while the same take three deep under a counted-`TEST AFTER` outer
(`tac_ta_t1_adds_rn_fit`) lowers to the COBOL value 20002000000.
The r10 THRU item stays open.

Note (review r12 N3, not a lane defect): the base compiler has its
own effect-loss defects on these nests with no size-error
involvement — under `TEST AFTER` over `TEST AFTER` nests with a
single-loop body it loses every effect of the inner body
(3000000000 on all take variants, fit and ovf alike), and an `IF`
after a checked statement in an inner `TEST AFTER` loop faults or
loses effects there too. HEAD gives the COBOL value on the double
nests and refuses located on the triple nests.

Note 2026-11-24 (lane 86 r24, review r22 B1/B2/B3, closed): the
size bound now follows the full COBOL picture-editing rules —
sign from `S`, `-`/`+` (including floating `---`/`+++`), and
`CR`/`DB`; floating `$$$`/`---`/`+++` strings count their
positions minus one as digit positions; `Z` and `*` are digit
positions; `B`, `0`, `/` and `,` are insertion characters; the
`.` editing character (or `V`) ends the integer part — so `-999`
receiving `-5` stores `-5` and runs `NOT` (was: ran `ON`),
`$$$9` holds three digits, `ZZ9.99` has three integer digits, and
pictures with no `9` (`ZZZ`, `***`) get the check. The digit rule
is shared with the numeric-storage classifier, so `ZZZ`/`***`
fields bind integer zero instead of an empty bytestring. A
checked statement whose receiver has no derivable bound (`USAGE
DATA`, group, undeclared, non-numeric picture) is refused with a
located `[CBL-86]` error naming the receiver and its declared
shape; a zero divisor with no `PIC`-bounded receiver keeps the
guards-only plan. A `SEARCH` in an `ON SIZE ERROR` handler inside
an inline loop now threads its stepped index out of the loop
(review r22 B3: `s62a`/`s62d` give COBOL 27). After this round no
code path ignores the `ON SIZE ERROR` body: the historical
lowering fails loudly if ever reached with an `ON` body. Review
r22 B4/B5 closed lane 86 r28 on the probed shapes:
performed-paragraph writes thread through loop-exit joins to the
COBOL value, and a shared body with no threadable completion
point is refused with a located `[CBL-86] unsupported shape`
diagnostic naming the paragraph; the remaining boundary is the
over-budget shared-paragraph-with-loop-in-arm `(con unit ())`
shape. `ROUNDED` ships per ADDENDUM 14 (per-receiver phrase;
negative divisors keep the sign; edited receivers round at digit
positions only; refused under Midnight with located `TARGET019`).
Regression:
test/reg_CBL86_on_size_error.ml (136 tests).

### DEBT-CABOL-SIZEERROR-DATA-ARITH-LOOPS: checked arithmetic over Data-holding scalars inside loops; preserved-Data universality

Seen 2026-11-15 (lane 86 r6, review r5 N1/N2): a checked
ADD/SUBTRACT whose scalar PIC receiver or operand currently holds
`Data` unwraps only in straight-line code — inside any inline loop
it faults at run time (`Type mismatch`) exactly as the base
compiler does — and a receiver preserved on overflow keeps its
`Data` representation, readable only where a `Data`-holding scalar
was readable before (a later bare read faults on both). Disclosed
in USAGE.md (CBL-86 boundaries). Fix direction: thread the F7
scalar unwrap through the loop-body lowering and the takeless
export pack (the pack refines `Unknown` with the pre-loop fact even
on arms that stored a native over it — see the r6 B1 gate), or make
the preserved representation universally readable. The assertions
stay: no new accept may turn a `Type mismatch` into a silent wrong
value.

Seen 2026-11-17 (lane 86 r8, review r6 N5): a `REDEFINES` alias of
a `Data`-holding scalar as a checked receiver faults `Type
mismatch: Expected integer constant` identically on the base
compiler and HEAD (straight-line, single loop, nested with and
without division), except `d_redefines_recv_zero` where the base
faults and HEAD returns `data (I 7)` — no base-success →
HEAD-fault in the family. The r8 takeless entry-resolution does not
cover it (alias spellings miss the entry fact). Fix direction:
align the check with the splice-write key normalisation (the old
residue (b) above), only with a probe that faults today and a
base-compiler oracle.

### DEBT-CABOL-ROUNDED-DIAGNOSTIC: silent second receiver for the ROUNDED word

Seen 2026-11-15 (lane 86 r6, review r5 N5): `COMPUTE N ROUNDED =
10 ...` compiles on base and head alike, silently treating the
undeclared `ROUNDED` as a second receiver. Disclosed in USAGE.md
(CBL-86) and the CBL-86 register entry. Fix direction: refuse the
reserved word `ROUNDED` in receiver position with a located
diagnostic naming the cause (a field actually named `ROUNDED`
would need an escape hatch; ask first, since a refusal where the
base compiler accepts is a public-contract change). Pre-existing,
outside lane 86.

Resolved 2026-11-24 (lane 86 r25, ADDENDUM 14(1)): `ROUNDED` is a
per-receiver phrase on `COMPUTE`/`ADD`/`SUBTRACT` (round half away
from zero at the receiver scale, exact intermediate, size check on
the rounded value) and a reserved word everywhere else — a field
named `ROUNDED`, a bare `COMPUTE ROUNDED = ...`, a doubled phrase, or
`ADD 1 TO ROUNDED` is a located `[CBL-86]` refusal. Regression:
test/reg_CBL86_rounded.ml (58 cells with real pluc at O3/O1/O0,
default and zero call budgets) plus the rounded-word-is-phrase cell in
test/reg_CBL86_on_size_error.ml (106 tests).

### DEBT-CABOL-PARA-AFTER-ORACLE: no-clause oracle gap behind six CBL85 re-pins

Seen 2026-11-15 (lane 86 r6, review r5 N7): the six re-pinned CBL85
probes of the `*_para_after_*` / `*_extra_para1_after_*` shape
cannot be confirmed by a no-clause oracle (the oracle program
returns `bytestring #` on base and head, byte-identical — a
pre-existing lost write: `MOVE MV TO RES` after nested TEST AFTER
loops in a performed paragraph). Their pins (integer 42 / integer
7 / `data (I 42)`) are hand-derived COBOL values under the existing
MOVE conventions. Fix direction: a lane-76 follow-up for the lost
no-clause write; then re-confirm these six pins against the fixed
oracle.

### DEBT-CABOL-NESTED-DIV-BOUNDARIES: residual edges of the nested divisor-take gate

Seen 2026-11-15 (lane 86 r6, review r5 B1): the r6 gate refuses a
nested divisor take only when its arms disagree on a name whose
pre-loop representation (innermost enclosing `UNTIL`/`VARYING`
loop) is `Data`/`Bytes`. Residue, each without a probe: (a) a
`TIMES`/`MAP` loop pushes no arm sink, so a take inside one sees
the outer sinked loop's entry — a stale-Data over-refusal is
possible where the base compiler succeeds; (b) a name whose arm
and entry keys use different spellings (REDEFINES bases) can miss
the entry check and fault as before; (c) a provably-dead `Data`
arm (e.g. a never-zero variable divisor over a `Data` holder) is
refused although the base compiler succeeds. Fix direction: push
entries for all loop forms, align the check with the splice-write
key normalisation, or prove dead arms — each only with a probe
that faults today and a base-compiler oracle.

Resolved 2026-11-17 (lane 86 r8, review r6 B2/N1): the r6 gate is
gone. The root fix resolves every takeless arm end through the
entry-refined body end (an arm that stores a native no longer
inherits the pre-loop `Data` fact; untouched names agree), and the
zero/overflow pack serves the zero path exactly when the resolved
ends agree. Residue (a) and (c) are moot — there is no gate left
to over-refuse: a never-zero variable divisor over a `Data` holder
lowers to the base value (`data (I 7)`, reg cell
f6-loop-nested-div-nonzero-data), and multi-form nests lower across
the 150-cell B1 matrix. The located `[CBL-86]` backstop stays for
live-arm disagreements no sweep shape reaches. Residue (b)
(REDEFINES aliases) stands as its own item below.

### DEBT-ADABASIC-INSTALLED-API-COLOR: installed-API tests fail when the OCaml compiler colors its messages

Seen 2026-10-14 in two implementer environments (not in the controller's
gates): 20 cases of `adabasic-installed-api` (`:2` to `:7`, `:10`, `:11`,
`:22` to `:33`) fail. They compile a client against a private module and
look for the compiler's exact message text (`Error: Internal path "..." is
dangling.`); when the OCaml compiler colors its output, the name is printed
in ANSI bold without the quotes and the text does not match. With
`OCAML_COLOR=never` the same cases pass. Fix direction: set
`OCAML_COLOR=never` in the test's child environment, or strip ANSI
sequences before matching. The assertion itself stays.

**RESOLVED 2026-11-13 (lane 83, item 2).** Both halves of the fix direction
were already in the harness (commits `070c99b32`, `4c835880f`) and are now
verified, not just present: every child compiler command carries
`OCAML_COLOR=never` in its own command string (never `putenv`, which would
trip OUnit's environment check) and every captured stream passes through
`strip_ansi`; all exact-match pins are unchanged. Proof: the full
`adabasic-installed-api` suite (34 tests) passes with `OCAML_COLOR=always`
and `TERM=xterm-256color` in the parent environment, and raw
`OCAML_COLOR=always` output was shown to exhibit exactly the reported
failure mode (bold without quotes: `Error: Unbound module Cabol_adabasic…`
does not match the pinned `Error: Unbound module "Cabol_adabasic…"`).

## Default-O3 lane: follow-ups (2026-10-17)

### DEBT-O3-COMPILE-LATENCY: O3 compiler latency is ~8x O1 on the example corpus

Measured 2026-10-15 at the O3 default (ruling 26: land now, optimize in a
follow-up performance lane; do not optimize here). Per-example timing over
253 corpus files at {-O1, -O3} with a 600 s per-file cap, CU-229 excluded
(it times out at both levels): compiler latency total 81 s at -O1 vs
638 s at -O3. Slowest cases: CU-132 32.3 s -> 490.4 s, CU-181 3.6 s ->
47.5 s. Compiler exit statuses match at both levels (0 O3-only and 0
O1-only failures; 23 files fail identically at both, including CU-229,
which times out at both levels and is excluded from the timing totals
above). Compiler latency is a separate
metric from on-chain execution cost, where O3 wins on every locked
fixture. Fix direction: profile the O3 CPS/UPLC pass pipeline (shrink
fixpoint, repeated fixpoint runs) and bound the worst cases; set a
compile-time budget first. Evidence: the lane's `example-times.tsv`.

Fixed 2026-10-18 (branch `family/o3-compile-time`; reviewed by
gpt-6.1-sol, ACCEPT). Per-pass timers (`CABOL_PHASE_TIMINGS=1`) showed
CU-132 at -O 3 spending 718 s of 767 s in the UPLC optimizer:
`constant_fold` 404 s CPU (87 %) and `share_z_combinator` 49 s (10 %).
Both did about n x depth work per pass: `constant_fold` tested change
with a structural `<>` on whole subtrees at every node, and the Z
matcher copied each subterm without locations before matching. Fixed by
`==` change tests on identity-preserving folds and a location-skipping
matcher. CU-132 compiler CPU 474 s -> 50 s (-O 1: 36 s); CU-181
145 s -> 5 s wall. Output byte-identical on all 66 cost-manifest
programs and on every non-Midnight example that compiles (246). The
largest UPLC pass on CU-132 is now `beta` (10 s CPU). CU-229 still does
not finish: its time is in the PERFORM expansion (DEBT-D9).

## Defects batch (2026-10-24, branch family/defects-review-20261022)

Carried over from the 31-finding grok review (extracted to the defects
scratchpad as DEFECTS-findings.md): items that are real but out of the
batch's charter — either not one of the 31 finding IDs, or a larger
refactor than the finding asks for.

### DEBT-DEFECTS-1 — missing-period hint regex uses Str `\s` (not fixed)

`suggestions_for_line` in `src/parser/syntax_helper.ml`, missing-period
arm: `Str.regexp ".*\\(DIVISION\\|CONTRACT-ID\\)\\s*$"`. OCaml `Str` has
no `\s` class — it matches the literal letter "s" (established
empirically for the OCCURS sibling arms under DRY-3, which were fixed
with `[ \t]` in commit c9651b2c5). `Str` `\s*` is the literal letter
"s" repeated zero or more times, so the arm fires on the bare
`IDENTIFICATION DIVISION` (the `\s*` matches zero "s" characters after
...DIVISION), does not fire on `IDENTIFICATION DIVISION ` (trailing
space), and does fire on `IDENTIFICATION DIVISIONs`. No test pins the arm either way
(`test/reg_L5_comment_cliff_hint.ml` covers the early-star arm and the
fixed OCCURS detector only). The fix is one character class (`[ \t]*`),
deliberately deferred: it is not one of the 31 findings, and the batch
charter implements exactly what was asked for.

### DEBT-DEFECTS-2 — reference evaluator: no apply-time force-count check (not fixed)

CORRECTNESS-5 (commit d91ca9856) fixed the `Force` arm itself to match
pluc 0.2.0 on forcing values: forcing a constant or closure fails,
forcing a monomorphic builtin fails, forcing past a polymorphic
builtin's ∀-binder count fails, and the cost tracer stays exact 84/84
on cost-run/baseline-r6. (Some error wordings still differ from pluc.) `apply_value` (`src/backend/eval_reference.ml`),
however, checks only arity when a `VBuiltin (b, acc, f)` accumulates
arguments — it never checks the force-instantiation state `f` against
the builtin's binders. A builtin applied with fewer forces than its
∀-binders (still polymorphic) therefore reduces instead of failing as
pluc does. Session 4 of this batch verified this as a pre-existing
residual gap outside the finding's Force-arm letter and re-traced the
instrumented bare-ifT-app carrying (the `is_lazy_branch` delay carry in
the `Apply` arm) as already mirroring pluc WHNF via carried wrappers,
so no `apply_value` change was made. Fix direction: probe pluc on
under-forced builtin application, add the force-count-vs-binders check
at apply time, and re-run the 84-row tracer plus scripts/cost/measure.py
and guard.py against cost-run/baseline-r6 (verdicts, status, rejection
kinds, matrices, fees).

### DEBT-DEFECTS-3 — AdaBasic syntax diagnostics repeat the location/code prefix (CLOSED by lane 50)

`Syntax.error_to_string` (`src/adabasic/syntax.ml`) renders
`file:line:col [CODE] message`, but the CLI (`src/adabasic/adabasic_canonical_cli.ml`,
`static_check_error_outcome`) already carries the bare `error.message`
with `code` and the span in separate structured fields (lane-50 A2 fix,
comment at `adabasic_canonical_cli.ml:149-156`): renderers print each
once on BASE and HEAD alike — nothing was duplicated on either tree.
Lane 99 item 4 mislabeled the lowering envelope's inner `[<route-code>]`
prefix (a different diagnostic class: `[ABAS-LOWER] [<route-code>] <text>`
in the human CLI text, code ABAS-LOWER + span in the structured fields)
as this row and dropped it; lane 99 r2 B1 restores it so the CLI,
the contract route (`adabasic_contract_cli.ml` `gate_diagnostic`, still
`[ABAS-LOWER] [ABAS-CHECK-ROUTE] ...`), USAGE.md:330-363 and
examples/adabasic/README.md agree, re-pinning the 19 exact-text suites.

### DEBT-DEFECTS-4 — Karda syntax diagnostics omit the filename (not fixed; prefix reverted per gate r88)

`Syntax.parse_error` (`src/karda/syntax.ml`) is `{ span; message }`
with `position = { line; column }` — no filename — and the bare
`string_of_parse_error` renders `karda syntax <span>: <message>`, so a
syntax diagnostic never names its file. Pre-existing; out of the batch
charter. Lane 84 item 4 briefly prefixed the compiling file onto the
public legacy `Invalid_argument` texts, but gate r88 pinned the exact
installed-API text as a contract (`test_fl_w2_installed_client`
"api compat client"): the prefix is reverted, and the legacy strings
keep their historical unprefixed rendering on every public route.
Filenames remain available in the structured `compile_located`
diagnostics and the pre-existing `Typed.Refuse` G2 rendering.
Fix direction: thread the filename through `parse`/`error` into the
span and printer, then re-pin the Karda diagnostic tests.

### DEBT-DEFECTS-5 — `test_parser` has no expected-AST oracle (not fixed)

`src/parser/test_parser.ml` (TEST-3 remainder) is a CLI probe: it
prints the contract id and paragraph names for a fixture and exits 0/1.
It asserts nothing about the parsed AST, so a grammar change that
keeps the fixtures parseable but reshapes the tree goes unnoticed.
(The strengthened shared-parser coverage — `test_parse` contract/
paragraph/reject-reason assertions — pins behaviour around it, not the
AST itself.) Pre-existing; out of the batch charter. Fix direction:
add an expected-AST (or contract-id/paragraph/shape) oracle over a
small fixture in an OUnit suite.

## Test flakes under host load (2026-10-24)

### DEBT-FLAKE-1 — `pluc-contained:7:root-before-descendant` depended on a 50 ms wall limit (fixed)

`test/backend/test_pluc_contained.ml` `test_root_exit_before_descendant`
ran the `pipe-root` helper with `~wall_seconds:0.05` and asserted that
the timed-out result's stdout holds the descendant pid. Under host load
the limit could expire before the helper wrote the pid, and the case
failed with "pipe-holding descendant pid was not captured". Seen once in
gate r25 (staging merge 10b516049, which changes no spawn code); 5/5
direct reruns pass.

Fixed 2026-10-24 (commit `aebec3a75`): the proof is split. The
short-lived-descendant run captures the pid and proves reaping with no
timeout pressure (60 s cap, completes at EOF), while the `pipe-root`
run asserts only the `Timed_out` kind at the original 50 ms wall —
scheduling-independent, since the supervisor's pipes are open from
spawn. The `pipe-root` descendant is forked rather than re-executed,
and the kill grace is a 20 s cap covering init's reap tail. All
assertions kept. Evidence: before, 48/50 + 59/60 under a 10-CPU burner
with the recorded message (plus a capture failure at wall 2.0 in an
interim variant, proving helper exec tails exceed seconds under load);
after, 50/50 under the same burn, full `test_pluc_contained` 12/12 OK.

Round-2 follow-up 2026-10-25 (commit `fe19b795a`): the split had dropped
the stdout assertion on the timed-out run, so the conjunction was no
longer proved there. Restored: the timed-out run asserts `Timed_out`,
parses `descendant:group` from the timed-out failure's own stdout, and
proves the group empty afterwards — excluding the runner's own pid,
which is provably outside the child group (excluding the descendant
would hide exactly the leak this proves absent). Walls from measurement
under a 10-CPU burner (60 runs): spawn-to-pid-written latency max 14 ms
(p50 6 ms); reap tail after direct SIGKILL max 158 ms (p50 11 ms), kills
60/60 clean. Wall 0.05 → 0.5 s (~35x margin; the run always lasts the
full wall, ~0.5 s added). Kill grace 20 s → 1.0 s: a cap, not a wait
(cleanup ends as soon as the group is empty), covering the worst
observed reap tail ~6x. Evidence: full `test_pluc_contained` 12/12;
`root-before-descendant` 50/50 under the burner.

### DEBT-FLAKE-2 — `BudgetDeadlineTest` wall deadlines raced setup latency (fixed)

Four cases of `scripts/test/cost/test_loop.py` `BudgetDeadlineTest`
used real wall-clock deadlines against real-subprocess setup phases
whose latency under host load is unbounded: 30/30 class runs under a
10-CPU burner failed 29 (exhaustion_between_setup 29/30 — `LoopError`
from `claim_branch` or a wrong-phase "during setup" reason as the 1 s
budget burned in fixture/setup git; every_phase 12/30 and
git_operations 2/30 — discard as the 30/60 s budgets burned before
judging; retry_shares 1/30 — budget-exhausted from the second snapshot's
mocked ~1 s real budget). The `loop.py` deadline machinery
(`cap_timeout`, `_deadline_budget`, `build_slot` allowance) is correct
in all four cases — no product change. Fixed 2026-10-24 (commit
`0a540c443`, test-timing only): the monotonic clock is frozen
(precedent in-file) so deadline decisions and per-phase caps cannot
race scaffolding latency, and scaffolding git keeps real configured
timeouts where the frozen remaining would be marginal. Every assertion
unchanged. Evidence: 11/11 unloaded OK; 15/15 under the same burn OK.

### DEBT-FLAKE-4 — `pluc-contained:6:timeout-cleanup` parsed a pid from a 50 ms timed-out run (fixed)

Same race as DEBT-FLAKE-1 round 2: the `timeout` helper prints its pid
right after the root starts and then loops forever, so the run always
lasts the full wall — but a 50 ms wall could expire before the pid was
written under load (`int_of_string` on empty stdout). Fixed 2026-10-25
(commit `fe19b795a`, shared with the FLAKE-1 follow-up): wall 0.05 →
0.5 s from the same 60-run latency measurement (~35x margin; the run
always lasts the full wall, ~0.5 s added), kill grace 1.0 s cap for the
same reap tail. Every assertion unchanged. Evidence: before, 50/50 passes
under the burner — the race needs a spawn stall above 50 ms and the
worst observed was 14 ms, so the fix buys margin rather than flipping a
red test (the pre-fork round-1 failures, 48/50 + 59/60, prove the
mechanism); after, 50/50 under the same burner.

### DEBT-FLAKE-3 — `reg_D9_perform_calls` gate failures: wall-clock `pluc --timeout` guard under load, not CPU (fixed; CPU analysis stands)

`test/reg_D9_perform_calls.ml` `test_cu229_compiles` (`cu229_cpu_bound_s`
= 900.0) was reported over bound under load in a full gate. Measured
2026-10-24: the reported time is process-tree CPU (`Unix.times`
utime+stime+cutime+cstime — the parent plus the reaped forked compile
child; sleeping/waiting excluded, proved by CPU ~5 s against wall
34–278 s): isolated 5.0/4.8/4.9 s CPU (wall 86/55/34 s), loaded
(10-CPU burner) 5.2/5.3/5.2 s CPU (wall 211/263/278 s). Load-invariant
with ~175x headroom, so load cannot inflate it past the bound and no
change was made. The only in-repo path found to `dt > 900` is the pasted-form
blowup via an ambient `CABOL_DEBUG_PERFORM_CALL_BUDGET` override
(DEBT-D9): with the override forced on, the forked child burns past a
60 s CPU cap and dies (404 s wall). That establishes only that the
overridden build burns more than 60 s CPU — it does not establish that an
uncapped run exceeds 900 s ("sails past 900 s" is an extrapolation from a
run the cap killed, not a measured exceedance), and "only path" covers the
paths examined, not a proven exclusivity;
nothing in the repo's build/test path sets that variable. The gate
exceedance was therefore not CPU inflation under load (wall time, e.g.
`pluc --parse-only` of the 2.8 MB UPLC at 30–270 s wall, is the
load-sensitive part and is not bounded by this test).

Correction 2026-10-25, revised round 3: the `Parse error: Unexpected
character '_'` failures on f10/f7/cu229 artifacts did not come from the
gate toolchain — they came from runs that bypassed direnv and used the
defective ambient-PATH pluc. Under the fixed pinned pluc
(`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`,
version 0.2.0) leading-underscore binders parse: the controller probe
`(program 1.1.0 [(lam __x __x) (con integer 1)])` evaluates to
`(con integer 1)` (replicated round 3 through direnv, PROBE_EXIT:0), and
`reg_D9_perform_calls` passed in the staging gates r26, r27b and r28,
which run under direnv with that pluc. Commit `80fdfb0bd` (codegen
`sanitize_name` stripping leading underscores, the
`transform_perform.ml` comment change, and the f7 pin change) was
therefore a product naming change on a false premise and outside this
lane; it was reverted with `git revert` (commit `51fc47151`), restoring
`__cabol_perf_fn_*` output, the `__cabol_perf_fn_` f7 pin, and both
comments. The CU-229 CPU analysis above stands as evidence (bound kept,
no change). The nested f10 case: its artifacts contain no `__` names and
parse under every pluc — the gate's "f10-nested-default-O3: accepts 14"
failure is the stale gate pluc (0.1.0) statically rejecting valid O3
output ("Type mismatch: Case scrutinee must be constructor, got type 0")
while the pinned pluc (0.2.0) accepts it. The O3 output is valid: O1 and
O3 artifacts agree on all four probe inputs under the pinned pluc (14
accepts with unit; 15/0/200 reject with the same evaluation error), so
this is a stale-toolchain rejection, not a product or load defect — the
gate must run the pinned toolchain through direnv. Guard notes (the real
load flake): pluc's `--timeout` is wall-clock (a 3 s guard fired at 3028
ms wall with ~0.5 s CPU under load, exit 3), and eval CPU is centiseconds
(user+sys round to 0.00 s on all three f10 artifacts) while wall stretches
with contention (0.01–1 s), so the 60 s wall guard could false-red under
enough load: commit `677a2be1a` replaces it with `ulimit -t` 60 CPU
seconds (a spin is killed with SIGXCPU, exit 152, still nonzero) keeping
a 600 s wall only as a backstop for stalls that burn no CPU. Every
acceptance/rejection assertion kept. Evidence (round 3, post-revert,
through direnv with the pinned pluc): the probe evaluates; 27/27
`reg_D9_perform_calls` tests pass sequentially — 25 in one per-test loop
(tests 0-2, 4-23, 25, 26), test 24 solo (582 s wall under lane
contention), cu229 solo (27 s wall, cpu=4.8 s, 2.8 MB artifact "Parsing
successful."); test 23 passes twice under the 10-CPU burner (11 s, 7 s
wall); test 24 passes under the burner (3661 s wall, exit 0; two earlier
attempts hit 1500 s and 3000 s timeouts with no failure output on a host
at load 44-70 on 10 cores — OCaml stdout is block-buffered to file, so a
killed run shows no progress). The suite lists 27 cases numbered 0-26
(the f10 pair is 23/24); one single full-suite run hit `timeout` 1500
inside cu229 while other lanes' test processes contended the host,
superseded by these same-binary split runs.

### DEBT-FLAKE-5 — parity-audit `run_checked` cleanup crashed with killpg EPERM under load (fixed)

`make test-language-sample-parity-audit` died with `[Errno 1] Operation
not permitted` (exit 2) after the content phases passed. Cause: the
`finally`-block `terminate_group` signalled the child's process group
unconditionally after every run, catching only `ProcessLookupError`;
on macOS a group that is already gone (zombies only, no members left, or
a reused pgid) reports EPERM instead of ESRCH — measured 18/300 on raw
killpg and 3/300 through `run_checked` under a 10-CPU burner, and the
first full audit under the burner crashed the same way. Fixed 2026-10-25
(commit `33b76d199`): a group that is already gone is not an error, EPERM
is tolerated around the TERM/KILL signals, the child surviving SIGKILL
fails the run, and a group that still has a live member fails the run
(verified by pgrep/ps enumeration excluding zombies — a leaked `sleep`
grandchild was shown to fail the run). Evidence: 300/300 `run_checked`
loop clean; 10/10 full audits under the burner pass.

Follow-up 2026-10-25, R1 review (commits `f8ffbc0b6`, `443fd26a9`,
`8349e7c6b`): the reviewer's probe showed two gaps in the `33b76d199`
fix. (1) Liveness inspection failed open: any pgrep/ps exception, timeout
or failed lookup (e.g. a real pgrep exit 3 "Cannot get process list") read
as "group empty", so a leaked live descendant passed while its heartbeat
kept advancing. Only confirmed absence reads as empty now (pgrep exit 1;
a ps lookup saying the pid is gone or a zombie); any other exit, exception
or timeout raises AuditError naming the failed command, failing the run
after cleanup. (2) A group with a live member after the root exited raised
without terminating the members, and the SIGKILL was skipped once TERM had
reaped the root, so descendants kept running. Cleanup now always runs
first (SIGTERM to the group, short bounded wait, SIGKILL to the group;
ESRCH and the macOS zombie-only/gone EPERM tolerated as before) whether
the root is still running or not, the group is verified empty, and only
then is the kept live-after-exit failure raised. The harness self-test
(`make test-language-sample-parity-self-test`) regresses the probe
scenarios in-process: a SIGTERM-ignoring heartbeat grandchild fails with
"live member after exit" and its heartbeat stops; a clean command returns
0; pgrep exit 3 and a pgrep timeout each fail naming the pgrep inspection.
Evidence: reviewer probe vs the fixed HEAD — BASE normal RETURNED 0 with
the heartbeat stopped, HEAD normal RAISED "live member after exit" with
the heartbeat stopped, pgrep-timeout/pgrep-error/ps-timeout each RAISED
naming the failed inspection with the heartbeat stopped, members-visible
RAISED with the heartbeat stopped (log
`scratchpad/takeover/flakes/parity_probe_head_r4.log`); 10/10 full audits
under the 10-CPU burner pass (logs `audit_burn_r4_1..10.log`) plus 1/1
without the burner (exit 0, ~105 s, log `audit_noburn_r4.log`).

Follow-up 2026-10-25, R2 review (commits `b7f366f30`, `3f77897b7`): the
narrow review showed the R1 rule still failed open and hid diagnostics.
(1) Every nonzero `ps` exit read as "absent", so an injected exit 2
"Cannot get process list" let a leaking command RETURN 0 (and with signal
EPERM also injected the heartbeat kept running). Only a confirmed
disappearance reads as absent now, measured on this host: `ps -o
pgid=,stat= -p PID` for a gone pid exits 1 with empty stdout and stderr;
an out-of-range pid also exits 1 but with an error on stderr; a zombie
exits 0 with a Z state; a live pid exits 0 with its pgid and state. Any
other exit code, any stderr, an unparseable line, an exception or a
timeout raises AuditError naming the failed inspection, failing the run
after cleanup. This supersedes the R1 sentence above: a ps lookup "saying
the pid is gone" is no longer enough — exactly exit 1 with no output
counts as gone. (2) A cleanup inspection failure used to replace the
command's own failure: an exit 7 with a diagnostic, and an output-cap
violation, each reported only "pgrep inspection failed". The command's
own outcome is now reported first — exit code with stdout/stderr head, or
the output-policy message — with the cleanup failure attached; the run
still fails. (3) The `ps` state check no longer trusts pgrep grouping
alone: pgid and state are read in one `ps -o pgid=,stat=` call and a pid
counts as a live member only if its pgid is still the group and it is not
a zombie, so a recycled pid cannot report as a leak. A single-field ps
success line (only stubs answering the old format produce one; the real
call always prints both columns) falls back to confirming membership with
getpgid instead of trusting pgrep. Cleanup has one aggregate deadline:
all inspections and waits share 30 s (individual inspections keep 10 s
limits); expiring it raises AuditError and fails the run. The post-reap
`killpg` recycled-PGID race stays theoretical and is accepted: once the
root is reaped, the pgid could in principle be recycled before the
unconditional SIGKILL lands on an unrelated group, but the window is one
syscall after the reap observation, no occurrence was ever observed, and
skipping the signal would leave real leaked descendants running, which
round 4 item 2 forbids. The harness self-test regresses all of this
in-process: ps-error and ps-error-and-EPERM fail naming the ps
inspection (heartbeat stopped where signals work); exit 7 and the
output-cap violation report the primary failure first with the cleanup
failure attached; a recycled pid is not a member, a same-group live pid
is, a zombie is not. Evidence: reviewer r2 probes and the round-1 probe
at the new HEAD (no scenario RETURNED 0 with a leak; heartbeats stopped
where signals are delivered; primary failures shown); `make
test-language-sample-parity-self-test` passes; 5/5 full audits under the
10-CPU burner pass plus 1/1 without (logs `scratchpad/takeover/flakes/r5/`).

### DEBT-UPLC-TEXT-LEADING-UNDERSCORE — generated UPLC binders print with a leading underscore (closed 2026-10-25: accepted by the reference grammar)

`src/cps/transform_perform.ml` mints generated shared-function binders
with a double-underscore prefix (`__cabol_perf_fn_*`,
`__cabol_perf_ret`, ...); `src/uplc/codegen_textual.ml` prints them
verbatim, so emitted UPLC text contains leading-underscore names. The
pinned pluc (0.2.0) accepts them (round-3 probe through direnv; staging
gates r26/r27b/r28), but it is unchecked whether the reference Plutus
textual grammar and other tools accept a leading underscore: neither the
Plutus `uplc` executable nor `aiken uplc` is in the dev shell (checked
round 3 via `command -v` under direnv; only the pinned pluc is present).
If the reference grammar/tools reject it, fix the naming in its own lane
with an output survey (a generated-binder prefix that stays unspellable
in COBOL yet letter-led in text) — do not change naming in a flake lane.
No behavior change here.

Closed 2026-10-25 (controller check, no code change): the reference
Plutus textual grammar accepts a leading underscore. Plutus 1.63.0.0
`plutus-core/src/PlutusCore/Name/Unique.hs`:
`isIdentifierStartingChar c = isAscii c && isAlpha c || c == '_'`
(the parser in `PlutusCore/Parser/ParserCommon.hs` uses it for unquoted
names). `aiken` 1.1.24 (`/nix/store/vmwrjgd5…-aiken-1.1.24`, outside the
dev shell) evaluates `(program 1.1.0 [(lam __x __x) (con integer 1)])`
to `(con integer 1)` and `aiken uplc fmt` parses the real 1.38 MB
CU-229 O3 artifact (names such as `__cabol_perf_chunk_APPLY_FORK_3031_1098992`)
with rc 0. pluc 0.2.0 accepts them (above). No naming change is needed.

## CABOL data-array builtin-args lane (2026-10-24)

### DEBT-CBL-DATA-ARRAY-BUILTIN-ARGS: OCCURS array elements at typed builtin FUNCTION positions fault

**CLOSED 2026-10-24 on lane family/cbl-data-array-unwrap-20261024
(fix commit 7a21d60b8, regressions bd2114845).** A WORKING-STORAGE
OCCURS array element is stored as Plutus Data, but
`prepare_native_args` (`src/cps/transform_expr.ml`) unwrapped only
scalar/qualified LINKAGE operands, so an array element at a typed
builtin position reached the primop as raw Data (pluc exit 6). Array
elements now unwrap exactly like the existing typed reads (always
Data; `unBData` for PIC X/A, `unIData` otherwise — including a
missing PIC, which takes the integer fallback); Data positions
(`lift_data_arg`) keep the raw element. Same encoding defect on the
storage side: `wrap_as_data` (`src/cps/transform_perf.ml`) wrapped
every OCCURS initial element with `iData`, so a PIC X array
(CU-145's `VALUE SPACES`) faulted at init; it now wraps by scalar
kind. Compiler survey (768 programs pre/post at `-O 1`): 4 changed
outputs, all authorized — CU-145 (`:455` EQUALS-BYTES plus the
SIGNATORY init), CU-229 (`:945`/`:960` CONS-BYTES, `:800`/`:803`/
`:806`/`:809` SLICE-BYTES over WS-R-NEIGHBORS — four further sites
of the same class the review had missed — plus PIC X inits), CU-230
(`:301`/`:322`/`:374` G2-UNCOMPRESS, `:370`/`:376` G2-SCALARMUL),
CU-138 (four PIC X `VALUE SPACES` inits only, no new unwraps).
Value evidence in `test/reg_CBL_data_array_builtin_args.ml` (9
pluc-evaluated cases) and the lane scratchpad probes. Register note
under CBL-47; no new CBL number taken.

**Round-1 review (REVISE,
`lode/critical-review/cbl-data-array-unwrap/REVIEW.md`) found the
closure too broad: the `CONSTR-DATA` tag, the
`COUNT-SIGNATURES-IN` present flags, the
`COUNT-TX-*-AT-ADDRESS-WITH-LOVELACE-AT-LEAST` minimums, and the
`VALUE-OF-*` policy/name keys still took raw array Data (pluc exit 6
while scalars exit 0). Fixed in `3a6ac7554` (new helper
`unwrap_array_arg_by_pic`, `src/cps/transform_expr.ml:1383` — the
same PIC rule as `prepare_native_args`, wired into the
`CONSTR-DATA` tag and `unwrap_integer_arg_if_linkage`; the
`VALUE-OF-*` local lifts pass `OCCURS` elements through raw, as
`Data` positions must): regressions in `463a4d878` (14/14
pluc-evaluated cases; `check_reject` pinned to the script's own
error term). Compiler survey (768 programs, base `275b67a27` vs new
HEAD, `-O 1` and default level for changed programs): the same 4
programs change as round 1 (CU-138 four `iData`→`bData` init wraps
only; CU-145/229/230 byte-identical to the round-1 post outputs —
the round-2 arms have no corpus exercisers), zero compile-status
flips (one base-only 300 s timeout on CU-132 reruns clean on both
sides and byte-identical: host-load flake). Value evidence for the
round-2 arms is probe-level (each base exit 6 type mismatch →
correct value after, at `-O 1` and default): `CONSTR-DATA` tag,
`COUNT-SIGNATURES-IN` flag (flat and qualified),
`LOVELACE-AT-LEAST` minimum (count 1), `VALUE-OF-MINT-ASSET`
policy/name (quantity 7). Recorded exception: a `LINKAGE` scalar at
the `CONSTR-DATA` tag position still passes raw (faults) — same
seam, non-array operand, out of the array lane (see REMAINDER).
Register note broadened to the implementation; no new CBL number.**

**Round-2 review (REVISE,
`lode/critical-review/cbl-data-array-unwrap/REVIEW-R2.md`) found one
blocking drift: the round-2 helper treated a missing PIC as "raw"
while `prepare_native_args` applies the integer fallback, so
`USAGE INTEGER` arrays and PIC-less LINKAGE Data arrays still
faulted at the `CONSTR-DATA` tag, the `COUNT-SIGNATURES-IN` flags,
and the `LOVELACE-AT-LEAST` minimums (pluc exit 6 "Type mismatch:
Expected integer constant", `-O 1` and default) while `EQ-INTEGER`
accepted them; plus a nonblocking reject-pin gap (`check_reject`
accepted other builtin faults such as divide-by-zero). Fixed in
`9539384ae` (one shared `array_elem_unwrap_primop`,
`src/cps/transform_expr.ml`, called by both `prepare_native_args`
and `unwrap_array_arg_by_pic`, so the decisions cannot drift apart);
reject legs pinned to the script's own error term in `98dd2fb96`
(all prior assertions kept). Regressions in `98dd2fb96` (21/21
pluc-evaluated cases: the 14 round-2 cases plus USAGE INTEGER at
tag/flag/native/minimum, PIC-less LINKAGE Data at tag/flag, and the
fused `MOVE FUNCTION`/`IF-REJECT` mint guard of
`src/cps/transform.ml:1578`, whose `VALUE-OF-*` keys travel through
the existing Data lift unchanged). Compiler survey (768 programs,
base `275b67a27` vs new HEAD, `-O 1` and default level for changed
programs): the same 4 programs change as rounds 1-2 (CU-138 four
`iData`→`bData` init wraps only; CU-145/229/230 byte-identical to
the round-2 post outputs at both levels — the newly fixed arms have
no corpus exercisers), zero compile-status flips (the CU-132
base-only 300 s timeout reruns clean and byte-identical: host-load
flake). Value evidence for the newly fixed arms is probe-level
(each base and round-2 exit 6 type mismatch → correct value after,
at `-O 1` and default). The recorded `LINKAGE`-scalar-at-tag
exception is unchanged (non-array operand, out of the lane).**

### DEBT-CBL-DATA-ARRAY-REMAINDER: array Data-kind handling outside the builtin seam (closed 2026-10-25)

Four verified gaps in the same theme but different seams — all fail
closed at runtime (pluc exit 6), all out of the builtin-args lane
(the survey gate limits output changes to builtin-position and
initializer programs):
- WS OCCURS-group subordinate reads/writes assume a list, but the
  subordinate is scalar-bound (`build_var_init_list`,
  `src/cps/transform_perf.ml`; flat read path via
  `transform_identifier`, `src/cps/transform_expr.ml`). The emitted
  read walks `headList`/`tailList` over `(con integer 0)` /
  `(con bytestring #)` → "Expected list constant". Blocks every
  CU-229 WS-table path (`:692`/`:696` writes, `:857`/`:861` and later
  reads, `:945`/`:960` CONS sites). Fix direction: represent WS
  group subordinates as lists (or route them through the OCCURS-group
  path); re-pin CU-229. FIXED 2026-10-25: `build_var_init_list`
  binds each subordinate as a list of N element defaults (N =
  nearest enclosing OCCURS count) — the same `List Data`
  representation a flat OCCURS leaf gets (fix commit `a519e1ffe`).
- MOVE from a PIC X array element unwraps with `unIData`
  (`src_unwrap_primop` falls through to `_ -> PUnIData`,
  `src/cps/transform.ml`): `MOVE WS-A(1) TO WS-X` faults
  `unIData((B ...))`. FIXED 2026-10-25: the fallthrough dispatches
  on the element PIC through the shared `array_elem_unwrap_primop`
  decision (`unBData` for PIC X/A; fix commit `a519e1ffe`).
- MOVE of a bytestring scalar into an array element wraps with
  `iData` (`ListUpdate`, `src/cps/transform_utils.ml`,
  integer-only): `MOVE WS-X TO WS-A(1)` faults "Expected integer
  constant". FIXED 2026-10-25: the destination arm wraps with the
  destination PIC's constructor through the new
  `array_elem_wrap_primop` sibling (delegates to the single shared
  element-kind decision); `ListUpdate` takes an optional wrap primop
  defaulting to `iData` (fix commit `a519e1ffe`).
- A `LINKAGE` scalar at the `CONSTR-DATA` tag position passes raw
  (`src/cps/transform_expr.ml` `CONSTR-DATA` arm: only array
  operands route through `unwrap_array_arg_by_pic`, `LINKAGE`
  scalars keep the pre-existing raw path): `CONSTR-DATA(LK-TAG,
  ...)` with tag 3 faults "Expected integer constant" before and
  after the array-lane fix, while the WS scalar works. FIXED
  2026-10-25: the tag routes through `unwrap_integer_arg_if_linkage`
  (array operands keep the element-PIC rule, `LINKAGE` scalars
  unwrap, WS scalars stay raw; fix commit `a519e1ffe`).

Value evidence and regressions: `test/reg_CBL_data_array_remainder.ml`
(commit `4f0f84b8f`) pins all four per gap with pluc-backed
accept/reject legs and exact unwrap counts; only CU-229 changes
output repo-wide (its WS-table sites now evaluate; isolated
write/read/CONS shapes ACCEPT post-fix, faulted at base).

CBL-62 follow-up (2026-10-26): round-1 independent review (REVISE)
showed the G1 representation regresses unsubscripted references to an
OCCURS-group subordinate that worked at base (the scalar VALUE
default read; post-fix "Expected integer constant" / "Expected
bytestring constant" at runtime). User decision: an unsubscripted
reference to a table field is a located COMPILE ERROR (COBOL: an item
under OCCURS needs a subscript). Rule CBL-62
(`src/cps/transform_expr.ml` `table_field_occurs` /
`refuse_table_field_element`): a data item described with OCCURS or
subordinate to one at any depth, in WORKING-STORAGE or LINKAGE,
referenced WITHOUT a subscript where the lowering reads or writes
ONE element value refuses at the reference —
`prog.cabol:22:17: error: [CBL-62] X is a table field (G OCCURS 3);
use X(n)` (flat leaf: `(A OCCURS 3)`; nested tables name the
nearest OCCURS item; written operands report the recorded operand
span as CBL-57 does, expression references their own span, other bare
statement operands the statement span). The check sits at the
element-value seam (`transform_operand`'s `OpIdentifier` arm and the
resolved qualified arms, whole-Data FUNCTION arguments exempted) plus
the binding sites that bypass operands (MOVE / ADD / SUBTRACT /
COMPUTE destinations, group-MOVE and MOVE CORRESPONDING operands,
CALL RETURNING, the EVALUATE MATCHING scrutinee, STRING / UNSTRING /
INSPECT element positions, the 88-level variable, SET and PERFORM
VARYING destinations). PERFORM-level lowerings bypassed
`transform_stmt` so UNTIL / from / by errors were unlocated; they now
run under the PERFORM's span (this also locates pre-existing UNTIL
diagnostics).
Whole-table positions stay legal: the SEARCH / SEARCH ALL table name,
LENGTH OF, CONTAINS / IN, the DISPLAY trace, the INSPECT tallying
target (which traverses the target as a whole list by construction),
FUNCTION parameters that take a whole table (NULL-LIST / HEAD-LIST /
TAIL-LIST, CONSTR-DATA fields, and — user decision 2026-10-26 — the
any-Data positions: SERIALISE-DATA argument, both EQ-DATA arguments,
LIST-DATA items; COUNT-SIGNATURES-IN signers and the one-Data
value/lookup positions stay element), and subscripted reads.
Evidence: the reviewer's four shapes (plus
PIC X subordinate, flat leaf, nested OCCURS, LINKAGE field, MOVE /
arithmetic / group destinations) refuse with the exact text and
location on compile / run / blueprint / batch / cps and as a ranged
LSP diagnostic; survey of all tracked `.cabol` / `.cabal` (794
programs at `-O 1` and default) shows zero output changes
(byte-identical UPLC); regressions in
`test/reg_CBL62_table_field.ml` (28 tests) and the LSP case in
`test/lsp/test_diagnostics_parity.ml`. The open remainder below is
unchanged (still fail-closed at runtime, still out of scope).

Open remainder (same theme, adjacent seams — all fail closed at
runtime, none blocks the four shapes above):
- MOVE from an `OpQualifiedArray` source (`LK-F OF LK-DATUM(1)`) to a
  scalar binds raw Data: `src_needs_unwrap` (`src/cps/transform.ml`)
  covers only the flat `OpArrayAccess` form. Extend the G2 arm when a
  corpus program needs it.
- MOVE array-element to array-element double-wraps (`iData`/`bData`
  over Data): `MOVE WS-I(1) TO WS-J(2)` faults "Expected integer
  constant" (verified 2026-10-25). Needs a Data-passthrough (or
  unwrap-then-wrap) in the array-destination arm.
- MOVE array-element to a `USAGE DATA` destination unwraps into a
  Data-keeping var: `MOVE WS-I(1) TO WS-DATA` faults "Expected data
  constant" (verified 2026-10-25). Needs the `dest_keeps_data`
  Data-passthrough the `M2` arm already gives linkage groups.
- Whole-program CU-229 ACCEPT: a hand-built one-step branch proof
  never satisfies the `EVALUATE MATCHING` redeemer tag check — the
  `WHEN OTHER` ("FORESTRY REDEEMER NOT RECOGNISED") error fires at
  the identical site at base and with the fix (preamble and match
  lowering untouched), so execution never reaches the table. The
  table lowerings themselves are proven in isolation; constructing a
  reaching input needs the redeemer-bind contract settled first.

## Cost-exp run 4 review finding (2026-10-25, branch family/cost-exp/r4-review)

### DEBT-R4-VALIDITY-SURPLUS-FIELDS — a finite validity endpoint with surplus fields is accepted (open)

Pre-existing at baseline r8 (`93fe731d1`); unchanged by the run-4
validity change; recorded per the run-4 review (NONBLOCKING finding, no
fix in this lane).

`src/adabasic/basic_validity_end_residual.ml` (~348) and
`src/backend/residual_sc_fragment.ml` (~6193) read the first field of
the finite endpoint without an arity check. Example:
`REQUIRE Ctx.ValidityEnd <= Close` with `Close = 9000` and the range
upper bound `Constr 0 [Constr 1 [I 9000, I 2], Constr 0 []]` (a Finite
extended with a surplus `I 2` field) accepts at base and head — the
surplus field is silently ignored and the bound reads as open 9000
(effective 8999 <= 9000). A strict decoder would reject the malformed
endpoint. Fix direction: arity-check the Extended/Finite decode on both
validity paths so surplus fields fail closed. The run-4 regression
`test/backend/test_validity_one_compare.ml` pins the well-formed
neighbors (open 9000 accepts, closed 9001 rejects); it does not cover
the surplus shape.

### DEBT-CBL57-POINTER-TALLYING-IGNORED: the lowering ignores STRING/UNSTRING POINTER and UNSTRING TALLYING IN (closed 2026-10-26 by lane family/string-unstring-cobol-20261026)

`STRING ... WITH POINTER p`, `UNSTRING ... WITH POINTER p` and
`UNSTRING ... TALLYING IN t` lower to the same UPLC with the clause
as without it (removing the clause is byte-identical — the r3
`option_controls.py` probe): the pointer/count is never updated.
CBL-57 still refuses a `LINKAGE` item in those positions (user
decision 2026-10-25: the target counts as a write — a `LINKAGE`
pointer/count the user meant and lost), and the CBL-57 register text
says so. Fix direction (a later lane): either implement the clause
(thread the pointer/count through the lowering) or refuse the clause
itself with a located diagnostic; re-pin the `option_controls`
programs either way.

Closed 2026-10-26 by lane family/string-unstring-cobol-20261026
(commits daebc9ba9 lowering, 805c5bb44 regressions, 7aeaa8646
re-pins): lane 31 implements the clause (the first fix direction) —
COBOL grouping, WITH POINTER, TALLYING IN, pointer/overrun rejection
— with CBL-63/64/65 compile-time rules, closes the CBL-57 register
stale sentence, and re-pins the string_unstring goldens (verdict
ACCEPT unchanged). The Midnight target keeps its own lowering
(untouched by design; see DEBT-LANE31-MIDNIGHT-STRING-DIVERGENCE).

## STRING/UNSTRING COBOL-semantics lane (2026-10-26, branch family/string-unstring-cobol-20261026)

### DEBT-LANE31-MIDNIGHT-STRING-DIVERGENCE: the Midnight target still ignores STRING/UNSTRING POINTER and TALLYING IN (open)

`src/midnight/midnight_ir.ml:2720-2745,8035-8070` lowers STRING and
UNSTRING separately from the Cardano path and was deliberately left
untouched by lane 31 (lane scope: Cardano target only). It keeps the
old shape semantics (plain concatenation; first-delimiter-only split
from position 0; no POINTER/TALLYING clauses). If the Midnight target
must match COBOL D1–D3, port the lane-31 lowering
(`src/cps/transform.ml` `transform_string_stmt`/`transform_unstring_stmt`
plus the CBL-63/64/65 static checks) to the Midnight IR in its own
lane with Midnight-side pins; do not change Midnight files in a
Cardano lane.

### DEBT-LANE31-SOURCEMAP-CANDIDATE-DRIFT: update_all_sourcemaps.sh --goldens-only cannot reproduce the checked-in in-place candidates (open, pre-existing)

`scripts/update_all_sourcemaps.sh --goldens-only` recompiles every
`test/golden/sourcemaps/*/*.cabol` with the CLI default flags, but
for fixtures other than string_unstring the fresh output does not
match the checked-in in-place `.uplc`/`.map` candidates (e.g.
`evaluate_range_test`: fresh output uses O3-style `case` while the
pinned candidate uses `ifThenElse`/`delay`; observed 2026-10-26 while
re-pinning lane 31 — all non-string churn was reverted, range-fixture
hashes verified unchanged). The `UPDATE=1 scripts/test_golden_sourcemaps.sh`
gate still passes because it compares fresh output against the
`.golden` files (which do match); only the in-place candidates have
drifted, apparently pinned by an older flow or flags. The same script
also fails to compile `test_copy_suppressing.cabol` (no `-I copybooks`
flag, unlike the gate script). Fix in its own lane: align the two
scripts' flags and re-pin or document the candidate flow; do not
regenerate the O1 range fixture (`test/golden/sourcemaps/evaluate_range_test/evaluate_range_test.uplc`
and its `.map`) as a side effect.

## O3 choosedata kind-test lane (2026-10-25)

### DEBT-UPLC-TOTALITY-WELL-TYPED-ASSUMPTION: totality analysis assumes well-typed builtin arguments (open)

`Builtin_domain.may_fail` (`src/uplc/builtin_domain.ml:14`)
models only out-of-domain failures (empty list, wrong Data tag,
division by zero, malformed key/point/length, …) and returns
`false` for every other builtin — including `chooseData` and
`equalsInteger`, which fail in pluc on ill-typed arguments
(non-Data scrutinee, non-integer comparison operand). So
`Optimize.is_total` (`src/uplc/optimize.ml:256`) treats an
ill-typed builtin application as total, and dead-binding/beta
passes erase it when its value is unused, turning a rejection
into an acceptance. Verified predating this lane at `93fe731d1`
(controller) and at head (lane session 1, fixed pluc 0.2.0):
probes in `scratchpad/takeover/choosedata/ctl/tot/probe.ml`
- `six_const`: `[(lam unused (con integer 9)) [equalsInteger
  <7-arg chooseData over (con integer 0), six constant bodies>
  (con integer 0)]]` — in: `Type mismatch: Expected data
  constant` (rc=6); full-O3 out: `(con integer 9)` (rc=0).
  NARROWED 2026-10-26 by lane family/o3-final-beta-round (r4): the
  shared totality rule now requires syntactic-lambda branches for the
  7-argument `chooseData` form, so `six_const` is non-total and full
  O3 keeps the failure (`Failure("chooseData: non-Data scrutinee")`
  both sides, reference evaluator; lane session 4 probe
  `six_const.ml`). The entry stays open for the remaining shape:
- `eqbs`: `[(lam unused (con integer 9)) [equalsInteger
  (con bytestring #) (con integer 0)]]` — in: `Type mismatch:
  Expected integer constant` (rc=6); full-O3 out:
  `(con integer 9)` (rc=0) — still flips at r4 head
  (`Failure("equalsInteger: non-integer args")` vs `Success(9)`).
The invariant this relies on: the compilers emit well-typed
builtin arguments, so no reachable program trips the gap.
Consequence if that invariant breaks: any unused ill-typed
builtin application is silently erased and a failing script
succeeds. Fix direction: extend the may-fail table (or
`is_total`) with ill-typed-argument failures, or make
dead-binding elimination keep unused applications whose
builtin could fail on its actual argument types; re-pin every
O3 golden whose output changes. Not fixed here: the
choosedata pass itself is sound under the same invariant and
adds its own totality rule (it never changes `is_total` of a
rewritten term — see the `choosedata` doc comment in
`src/uplc/optimize.ml`), with regressions in
`test/backend/reg_choosedata_kind_test.ml`.
Third probe (shrinkdiff-r2 lane, fixed pluc 0.2.0): `chooseUnit`
with a non-unit first argument, result unused —
`letcont k1(r) = halt(0) in chooseUnit(3, ()) -> k1`
(CPS shrink keeps it on both sides: rule 2D declines the
may-fail primop and rule 2B never applies to a primop use, so
shrink on/off UPLC is byte-identical). Unoptimized: the reference
evaluator reports `Failure("chooseUnit: non-unit arg")` and pluc
reports `Type mismatch: Expected unit constant`; full-O3 output on
both sides is `(con integer 0)` (rc=0). Same invariant, same
consequence; no fix here.
CPS side (shrinkdiff-r3 lane, fixed pluc 0.2.0): `cps_may_fail`
(`src/cps/optimize.ml`) likewise models only out-of-domain failures —
a `TIf` whose condition is total but not a Bool at runtime still fails
(`src/backend/eval_reference.ml:535-539`
`Failure("ifThenElse: non-bool condition")`; pluc `Type mismatch`),
and the analysis answers `false` for it. Example from this lane's M3
power run (rule-2B totality guard off): the computed-head witness
applied to `Unit` reports
`Failure("ifThenElse: non-bool condition")` on both sides (the
condition is the `Unit` program parameter, total but not a Bool).
The compiler front-ends emit Bool conditions, so this stays under the
same well-typed assumption; no fix here.
Round 2 (2026-10-26/27, lane 34 round 2, reviewer finding): the
"front ends emit Bool conditions" premise is FALSE for CABOL — it
accepts an integer-returning FUNCTION as an IF condition
(`IF FUNCTION LENGTH-BYTESTRING("a")`, both branches ACCEPT), and the
round-1 rule (a) (any total condition) erased the failing ifThenElse:
base O3 rejects ("Type mismatch: Expected bool constant"), round-1
head O3 ACCEPTs. Fixed by making the CONDITION kind shape-based
instead of assumed: rule (a) now requires KNOWN Bool — a Bool
constant, or the same saturated bool-returning-builtin application
rule (b') accepts — and total (`src/uplc/totality.ml`
`is_total_known_bool`; (a)/(b') soundness comments rewritten to split
the precondition: builtin ARGUMENT types still assumed as in base
`check_arity`, condition/scrutinee KIND no longer assumed). What
stays open is exactly the ARGUMENT-type remainder documented above
(`eqbs` class): found reachable through CABOL in this round
(report-only, not fixed here) — `IF "a" = 1` and `IF WS-N = "a"`
(both branches ACCEPT) are accepted, O0 rejects ("Expected
bytestring constant"), O3 ACCEPTs, via the `either_bs`
byte-equality lowering with no operand-type check. Front-end survey:
CABOL IF/PERFORM UNTIL/EVALUATE/NOT/AND/`=TRUE` all take the same
hole; PasCard scalar `IF` is gate-refused on every CLI route
(PASC-P5-E012/E010); AdaBasic is Boolean-typed-gated (ABAS-E2208);
Karda require is Typed-gated (KRD-07) or route-refused (E2213);
VALIDATE/EP/CardaLog conditions are compiler-generated Bools.
Round 3 (2026-10-27, lane 34 round 3, review r2 REVISE n2): the
round-2 soundness text was still false where it said "an ill-typed
argument fails first, so the rule declines" — `is_total` does not
see that failure (r2: hand-built forced-ifThenElse/Case probes with
`equalsInteger #78 1` / `nullList 1` are classed total and change
failure into `9` when unused). Restated exactly: the known-Bool
shape gives the result KIND only when the condition/scrutinee
builtin SUCCEEDS; SUCCESS rests on the well-typed-argument
precondition, the same one base `check_arity` uses for any
saturated builtin. This lane therefore WIDENS what the assumption
guards: base erased only the unused ill-typed builtin application
itself (`eqbs` class), while rules (a)/(b') erase the enclosing
conditional around it — either rule alone flips r2 probes c0-halt
(`IF "a" = 1`) and c1-halt (`IF WS-N = "a"`) from O0/O3 reject
(`Type mismatch`) to head-O3 ACCEPT (disabling both restores the
failure). The front-end checks are now load-bearing for the
assumption: CABOL comparison and condition type checks (lane 36 —
comparing alphanumeric with numeric, and a non-Bool condition, are
LOCATED COMPILE ERRORS per the 2026-10-27 user decision; lane 34
lands only after lane 36); other front ends already typed-gate
their comparisons/conditions (PasCard PASC-P5-E012/E010, AdaBasic
ABAS-E2208/E2206, Karda KRD-07/E2213/KARD-E2304, CardaLog no
surface conditionals, CABOL VALIDATE/EP compiler-generated Bools).
Evidence: r2 probes c0-*–c5-* (halt/moves/same_moves over `=`,
`<`, LENGTH-BYTESTRING, NULL-LIST) in the review probe directory.
Round 5 (2026-10-27/28, lane 34 round 5): lane 36 landed as staging
57761f850 (REVIEW-R6) — CBL-66/67/68 refuse ill-typed conditions and
comparisons at compile time — and the round-4/5 expected-flip markers
are gone (b0fb99899; the merge's J3 UPLC guard pins stand). The T3
probe (13 operand classes x halt/moves x 1/"a", O0..O3, fixed pluc
0.2.0) narrowed the remaining reachable hole to five programs whose
compared operand the shared classifier reports Unknown (so CBL-67
does not refuse them) and rules (a)/(b') erase at O1+ when both
branches are dead: a MAP binder key K and value V (`PERFORM VARYING
K, V IN M`, M `MAP-OF BYTESTRING TO BYTESTRING`) against 1, a
SELECT-bound name SLX (`SELECT SLX ASSIGN TO KEY-HASH "4142"`)
against 1 and against "a", and a WS `USAGE DATA` item against 1 —
each rejects at O0 (`Type mismatch`) and ACCEPTs at O1/O2/O3.
Round 6 (2026-10-29, lane 34 round 6, user decision "Front end proves
these"): the shared classifier (`operand_runtime_kind`,
`src/cps/transform_expr.ml`, one helper `lane34_binder_kind`) proves
these operands — MAP binders from the map's declared MAP-OF key/value
types (BYTESTRING -> Bytes, INTEGER -> Int, DATA -> Data), every
SELECT-bound name as Data (all SELECT forms bind Data terms), scalar
WS USAGE DATA items as Data — and lane 36's existing CBL-67 site
refuses Data-vs-numeric/alphanumeric (message `cannot compare Data
item WS-DATA with numeric literal 1` + EQUALS-DATA hint, documented in
USAGE.md under CBL-67). The V2 rerun of the T3 set on the new HEAD:
the five refuse at every level O0..O3 with the exact message, and no
program rejects at O0 and accepts at O1-O3. Remaining Unknown
classes stay assumed well-typed (the optimizer keeps its
well-typed-argument precondition): SEARCH VARYING index, scalar
PERFORM VARYING counter (resolves via WS), SCRIPT-PARAMETER reads,
LINKAGE items without a proven PIC (LINKAGE USAGE DATA included —
unwrapped by the other operand's kind, so a datum of the right kind
runs), Data field reads, FUNCTION results of Unknown kind, unproven
table elements, raw (non-MAP) binders, undeclared names (refused).
Data = Data comparisons keep compiling (lenient, as Unknown).
Cells: `test/reg_CBL67_binder_select_data.ml` (refusals at O0..O3
with exact message and 1-based span, exact-kind/same-kind controls
byte-identical to L36F, WS-homonym and MAP-OF INTEGER/DATA cells,
hook==check assertions; mutations drop each classifier fact).

### DEBT-UPLC-O3-SINGLE-SHOT-NONIDEMPOTENT: whole O3 is not idempotent for newly typed pair/list consumers (var-arg leftovers closed 2026-10-26; map-floor + non-var-arg residuals stay open)

The single-shot passes after the fixpoint (`choosedata`,
`pv11case`, `lazycase`, `pv11pair`, `pv11list` in
`optimize_o3_term`, `src/uplc/optimize.ml`) can compose only in
one run, and the composed shape is not fully reduced in that
run: `pv11pair`/`pv11list` build a beta redex `[(lam p (case p
...)) E]` after the fixpoint beta loop already ran, so a second
O3 run inlines it — values equal, CPU/memory strictly lower.
The choosedata lane extends the inputs that hit this: a
7-argument emission has no static type (`static_arity` gives
chooseData arity 6, so `typeof_env` is `None`), and only the R2
shape (five bare constants) is a known pair/list that
`pv11pair`/`pv11list` consume. Verified in lane session 1 with
`scratchpad/takeover/choosedata/idempotency_probe.ml` (direct
`typeof_env`/`optimize_at_level` probes, same shapes as the
reviewer's `r2_composed_{pair,list}.old.uplc`):
- pair: 7-arg E `unknown`, 6-arg E `(pair int int)`,
  pv11-before-choosedata fires `false`; O3 once 25 nodes
  `Success(8)`, O3 twice 22 nodes `Success(8)`;
- list: 7-arg E `unknown`, 6-arg E `(list int)`,
  pv11list-before-choosedata fires `false`; O3 once 22 nodes
  `Success(6)`, O3 twice 19 nodes `Success(6)`;
- with `CABOL_DEBUG_UPLC_DISABLE=choosedata` both are idempotent
  (37/37 and 34/34 nodes), i.e. base-like behavior.
A pure reorder cannot fix it (pv11 before choosedata provably
does not fire — the 7-argument scrutinee is untyped). Closing it
needs another beta/deadbind round after the single-shot passes,
a pipeline-wide change to every O3 output: not done here, no
corpus effect from this entry. Fix direction: run one
beta+deadbind fixpoint after `pv11list` (before CSE) and re-pin
every O3 golden whose fee falls; confirm the full corpus judge
still shows no rise and no verdict flip.
Closed 2026-10-26 by lane family/o3-final-beta-round (cost loop run
5, H1): the beta2 round (`beta2_reduce`, gate `beta2`) runs one
`beta_reduce` plus `eliminate_dead_bindings_fixpoint` after
`pv11list`, before CSE. Refined cause: `pv11pair`/`pv11list` do not
wrap `E` in a new redex — they preserve the redex and substitute
projections with their fresh case binders (`subst_pair_binders` /
`subst_list_binders`), including in nested redex-argument
position; every leftover var-arg redex is named `pv11_pair_a/b`
or `pv11_list_h/t` (corpus: 739, all with variable arguments, all
removed). A full-fixpoint rerun at the same slot was measured
byte-identical on all 84 accepting rows (only 3 `.map` files
differ, by the embedded output-dir path), so the smaller round
ships; neither undoes pv11/lazycase shapes. Judge vs baseline-r10
(fixed evaluator): guard-compare exit 0, locked matrices equal,
84/84 accepting rows fall, 0 rise; per-language accepting fee
adabasic -8.64%, cabol -17.32%, cardalog -8.75%, karda -8.45%,
pascard -8.09% (gain above the -10..-13% / -3..-4% prediction:
RETRACTED 2026-10-26 — the extra gain is not CEK applications.
Controller measurement (fee_split/redex_kinds, baseline-r10 vs
judge-a): 85% of the fee drop is bytes, 12-13% memory, 2.5% CPU
in every language; the lambdas removed equal var-arg redexes plus
single-use app-arg redexes (e.g. cabol 316+49), and 20 bits each
predicts the real flat-byte drop within 3%. The prediction
under-counted because it counted var-arg redexes only, missing the
single-use app-arg redexes beta2 also inlines). Round 2
(span keeper, 2026-10-26): the O3 map-name floors are re-pinned
with zero dead spans — cabol 115 -> 52, adabasic 48 -> 94,
karda/pascard/cardalog unchanged at 41/42/56 (0 keeper claims).
Stays open: non-var-arg leftovers (e.g. const-arg redexes) still
need a second O3 run wherever the single-shot passes build them
— none remain on the current corpus, but the pipeline still makes
no idempotence promise beyond the regression inputs
(`test/backend/reg_beta2_post_single_shot.ml`).
Round 3 (2026-10-26, reviewer): `fc01-cabol-ref` still changes on a
second O3 run via the public backend AST — `PUBLIC_O3
ast_equal=false text_equal=false bytes=5799->5658`, fixed-pluc flat
`416 -> 407` bytes. Beta2 closed the 739 var-arg leftovers; what
stays is non-var-arg residuals. Cost-loop hypothesis: a second O3
pass saves ~2% bytes on this program.

### DEBT-UPLC-TOTALITY-HEAD-AWARE: is_total was head-blind for Apply/Force (closed 2026-10-26)

`Optimize.is_total` (`src/uplc/optimize.ml:326`) and `Cse.is_total`
(`src/uplc/cse.ml:196`) treated `Var` as total everywhere, so
`[f h]` counted as total even when `f` is bound to a partial function
(`f n = 1 / n`), and `Force v` counted as total when `v` is bound to a
constant. The strictness gate then let beta2 move such calls into
unselected `Case` branches: reviewer `review_partial_late_unit`
disabled `Failure("divideInteger: divide by zero")` / pluc exit 6
vs enabled `Success(unit)` / exit 0; the `Force` witness flipped
`Cannot force constant value` to `Success(9)`. Well-typed programs;
not the ill-typed-builtin gap of
DEBT-UPLC-TOTALITY-WELL-TYPED-ASSUMPTION.
Closed 2026-10-26 by lane family/o3-final-beta-round (r3): an
application is total only for a known-total head (a syntactic total
`Lambda`; a builtin chain whose builtin cannot fail and is not
over-saturated, with legal force count; `Var` heads are never total
heads), and a force only of a `Delay` of a total term or of a legal
builtin instantiation (`Force(Builtin)` with `1 <= n <= type_vars`,
`Force(Delay t)` with `t` total; `Force(Var)` and all other forces are
non-total). A variable in argument/value position stays total.
Exception: the in-tree 7-argument `chooseData` emission stays total
when its arguments are (the `choosedata` pass requires `is_total`
preservation across its R1/R2 rewrites).
Round 4 (2026-10-26, review R2): the definition moves to the single
shared module `src/uplc/totality.ml` (`is_total`, Case table and
`choose7_total`; `Optimize`/`Cse` re-export it) and both blocking
holes close — the 7-argument form is total only for five syntactic
lambda branches with total bodies plus total scrutinee/7th argument
(the real constant-lambda emission still qualifies; partial-builtin
or constant branches do not), and a `Case` is total only for a known
constant scrutinee kind with enough branches, each branch total at
the kind's field arity. This also closes the `six_const` instance of
DEBT-UPLC-TOTALITY-WELL-TYPED-ASSUMPTION (constant branches are
non-total, so the failing binding is kept). Corpus effect of the
narrowing: none — controller judge vs baseline-r10 byte-identical to
the r3 judge-a totals (84/84 fees equal, 0 rises).
Applied globally in both `is_total`s, closing the same hole in the
fixpoint beta, dead-binding elimination, let-floating, and CSE
hoisting (the base pipeline already flipped `var_partial`,
`unused_app_head`, and `review_dead_late` at `DISABLE=beta2`).
Corpus effect: none — controller judge vs baseline-r10 keeps
adabasic -8.64%, cabol -17.32%, cardalog -8.75%, karda -8.45%,
pascard -8.09% with 0 meaningful per-program diffs vs round-2
judge-c (guard-compare 0, locked-equal 0). Regressions in
`test/backend/reg_beta2_post_single_shot.ml` (division + force
witnesses on vs off agree, both `Failure`/rc 6; Var-headed partial in
arg kept; total-lambda head and forced-delay-of-total still inline).
Traces: the reviewer `TRACE: ARG` witness defers a *total* trace
(`[trace ARG pv11_h]` with `Var` arg). The base pipeline already
moves total traces under `Delay` and drops unused ones (probed
`[(lam z (delay z)) [trace ARG 1]]` and `[(lam unused 9) [trace ARG
1]]`: `DISABLE=beta2` and enabled agree), so beta2 stays consistent
with base; no trace-specific gate was added.

### DEBT-UPLC-FRESH-AFTER-RESET: UPLC fresh names cannot collide on the compile path (no fix)

Round-3 review of the shrink-diff lane asked whether the UPLC-side
fresh names (`src/uplc/optimize.ml`, via `Uplc_ast.fresh_name`) can
collide with names already in the term after a reset, the way the CPS
array lowering did (R3-array). Answer: not on any pipeline path.
`reset_per_call_state` (`src/backend/compile.ml`) resets
`Uplc_ast.name_counter` BEFORE codegen, and codegen mints EVERY UPLC
binder through `fresh_name` (`codegen_textual.ml`, including the
per-application `alpha_freshen` copies). UPLC optimization runs after
codegen on that same term, so every later `fresh_name` draw has a
unique strictly greater than every existing binder: collision is
impossible by counter monotonicity (the CPS case differs because
`compile_from_cps` accepts externally built terms whose string names
were never drawn from the counter). Tried probe (lane scratch
`muse/shrinkdiff-r5/uplc_probe.ml`, read-only reviewer-style): after
`reset_names`, full O3 `Optimize.optimize_at_level` on hand-built
small-unique terms, evaluated with the reference evaluator before and
after — `shadow` (inner binder shadows outer, body reads outer)
`Success(5)` -> `Success(5)`, `id` `Success(42)` -> `Success(42)`, no
verdict flip. Off the compile path a collision is NOT benign: the
round-4 review (gpt-6.1-sol, `REVIEW-R4.md`, probe
`codex/eq/shrinkdiff-probes/r4/uplc_foreign.ml`) hand-builds
`λpv11_pair_a_0 ctx_100. let pair_101 = unConstrData ctx_100 in
if fstPair pair_101 + fstPair pair_101 + pv11_pair_a_0 = 18 then 2
else error`, applies it to `7, Constr(6,[])`, and after
`reset_names (); optimize_at_level O3` a pv11 draw re-mints
`pv11_pair_a_0` and captures the outer binder: reference
`Failure("error term")` -> `Success(2)`, fixed pluc rc=6 -> rc=0. The
same shape through `compile_from_cps` keeps the outer name and mints
`pv11_pair_a_29` (rejects in both evaluators). So the guarantee holds
only for terms whose binders were all minted after the reset, which is
every compiler path today; the optimizer is unsafe on foreign UPLC
whose binder uniques the counter can reach. No fix (no pipeline path
feeds such a term to the optimizer); a caller that does must seed the
counter above the term's largest unique or rename the term first.

### DEBT-CPS-PLISTNTH-ARG-ORDER: vestigial PListNth has two arg orders, no production emitter (open)

`optimize_array_accesses` (`src/cps/optimize.ml`) matches
`PListNth [arr; index]`, but codegen (`src/uplc/codegen_textual.ml`)
reads `[index; list]`. Nothing in production emits `PListNth` any
more (DEF-B-05 lowers array reads to head/tail chains at transform
time), so the mismatch only affects hand-built CPS fed to
`compile_from_cps`: at O1 the primop reaches codegen un-rewritten and
evaluates with swapped operands (e.g. a direct valid read rejects
with `Failure("nullList: non-list arg")`), while O2/O3 consume it in
the optimizer first. Seen in the lane's term-variable probe
(`muse/shrinkdiff-r5/termvar_probe.ml`: O1 rejects, O3 accepts, at
base and HEAD alike — the O1 leg is this wart, not a capture).
Recorded, not fixed here: changing either convention alters behavior
beyond the lane order, and the array pass consumes the primop before
codegen at O2/O3. Fix direction: document one order on the `PListNth`
constructor in `cps_ast.ml` and align the stale side; re-pin any
hand-built-term goldens that change.

### DEBT-UPLC-BETA-LOOP-INVARIANT-DUPLICATION: beta_reduce re-evaluates loop-invariant lets per iteration (open)

O2/O3 `beta_reduce` (`src/uplc/optimize.ml`) inlines single-use
bindings unconditionally, and small total multi-use bindings when
`is_inline_profitable`, with no notion of execution multiplicity: a
let whose single static use sits inside a `fix` loop body is spliced
into the loop and re-evaluated on every iteration. Observed in lane
family/string-unstring-cobol-20261026 round 2 on the 64-byte
`cost_string_64` STRING probe (delimiter `"|"` absent, 64 scans):
per-pass bisection with `CABOL_DEBUG_UPLC_DISABLE` (each of
zshare, forcedelay, eta, float, cse, fbprelude, factor, choosedata,
lazycase, pv11case, pv11drop, pv11pair, pv11list, and all of them at
once) and `CABOL_DEBUG_CPS_DISABLE=shrink,notelim` all keep
`length_calls=196` at O3 versus 3 at O1 (reference-observer dynamic
counts; static `lengthOfByteString` sites stay 3); O2 (which adds
`beta_reduce` over O1's identity+deadbind) already shows 196. The
general rule is therefore the mover, not any single gated pass.
Fixed-pluc O3 for that probe at the round-1 HEAD: CPU 81,015,248 /
mem 350,538 (base O3: 6,209,167 / 32,988). Not changed in this lane
(the optimizer is shared by all languages): the STRING/UNSTRING
finder lowering instead passes the source/delimiter lengths as loop
parameters, so each evaluates once per call — O3 `length_calls` 3
(total O3 CPU 73,504,658 / mem 328,607), O1 unchanged at 3. Fix
direction for the cost loop: teach `beta_reduce` (or a preceding
loop-invariance analysis) not to splice total computations into
`fix`-bound bodies that execute more than once — e.g. skip
single-use inlining when the use sits under a `fix` lambda, or
weight uses by loop depth; then re-pin every O2/O3 golden whose fee
falls and confirm the corpus judge shows no rise and no verdict
flip. Hypothesis only: no optimizer change made or verified here.

### DEBT-UPLC-TOTALITY-PRECISION-STRING: sound totality rules leave the UNSTRING finder unreduced (open)

Merging lane 31 (COBOL STRING/UNSTRING) with lane 33 (O3
beta2 + span keeper + sound totality) grows the `string_unstring_test`
golden: flat bytes (fixed pluc `pluc --echo --output-format flat`, rc=0
both) **468 -> 688** (+47%); text 28388 -> 38267. The program verdict
is unchanged (test 16 in its exact context still ACCEPTs
`(con unit ())`), but its evaluation cost regresses ~2.1x: CPU
**19820618** / mem **88297** vs lane 31's 9293143 / 44675. The cost
corpus has no STRING/UNSTRING program (judge cases are
fc00-fc07/locked-fc01/rewarding only), so the controller judge never
saw this — corpus fees stay equal (see the r6 judge comparison).
User decision 2026-10-26 (Q/A tool): "Land now, recover next" — the
merged output ships as-is; a follow-up lane recovers the precision
soundly (measure first). No optimizer change in this lane.
Cause as far as known: the delta staging->merged is exactly this
lane's O3 changes, and with `CABOL_DEBUG_UPLC_DISABLE=beta2` the
output still differs from lane 31's, so the remainder is the sound
totality rules of rounds 3-4 (reviewer-mandated, round-5 ACCEPTED;
see DEBT-UPLC-TOTALITY-HEAD-AWARE) declining fixpoint-beta/CSE
rewrites the old unsound analysis allowed. Concretely the UNSTRING
finder keeps its self-applied recursive lambda
(`unstr_find_68_13057` bound at line 203 of
`test/golden/string_unstring_test.uplc`, applied at lines 269/342)
and unreduced `(force (ifThenElse c (delay t) (delay e)))` chains
where lane 31's output has the scanner fully specialized: merged has
5 `ifThenElse` sites and 18 `force` lines vs lane 31's 0 and 8. One
small example from the finder (lines 246-252):
`(force [(force (builtin ifThenElse)) unstr_ended_80_13061 (delay (con
integer 0)) (delay (con integer 1))])` — a forced saturated
`ifThenElse` whose branches are Delays of total terms, which the old
analysis reduced and the sound rules will not call total.
Fix direction for the follow-up lane: instrument which totality rule
declines which rewrite (counts by shape) on `string_unstring_test`
and `loop_test`, then add precise sound rules — e.g. a forced
saturated `ifThenElse` whose two branches are Delays of total terms
is total; a self-recursive call whose arguments are total and whose
body is total under that assumption is total — and re-measure flat
bytes plus test-16 CPU/mem against 468 and 9293143/44675.
Lane 34 (2026-10-27, branch family/totality-precision-20261027,
PARTIALLY recovered — recursion remainder stays open): default-off
`CABOL_TOTALITY_TRACE` counting (asker x decline-reason class x
old-would-perform, plus `CABOL_TOTALITY_TRACE_TERMS` sampling) showed
the regression is exactly three classes: forced saturated
`ifThenElse` (103 string_unstring + 21 corpus queries),
`Case`-on-non-constant-scrutinee (22 + 0), and fixpoint-shaped
`Var`-head self-application (4 + ~300 corpus-wide); `Case` branch
arity and `chooseData-7` have zero instances. Two sound rules added
to the one shared `src/uplc/totality.ml` (each with its
`Eval_reference` soundness argument): (a) Force of a saturated, fully
forced `ifThenElse` with a total condition and Delays of total terms;
(b') `Case` on a total saturated Bool-returning-builtin scrutinee
with exactly two total arity-0 branches (`bool_returning_builtin`
moved to `Totality` as the single definition). Variable scrutinees
and redex-bound `Var` heads were NOT built: the measurement shows
zero variable scrutinees, and every `Var`-head instance is the
closure-converted fixpoint self-application, which totalizing would
assume terminating. Per-rule attribution (temp unsound-rule-disabled
builds, restored exactly): (b') alone flat 688 -> 583 / cpu
19820618 -> 17792590 / mem 88297 -> 79071; (a) on top flat 583 ->
539 / cpu -> 16610027 / mem -> 74364. Totals: flat 539 (149/220 =
~68% of the 468 -> 688 regression), cpu 16610027 (~30%),
mem 74364 (~32%); verdict still ACCEPTs `(con unit ())`.
`loop_test` is unchanged (21010): its declines are all recursion in
delays/branches, correctly non-total. The remainder (flat 71 bytes,
~7.3M cpu) is the recursive finder `unstr_find_68_13057` in delays
and branches plus fixpoint `Var` heads — soundly unrecoverable
without a termination bound; the "self-recursive call is total"
sketch from the fix direction is retracted for this reason.
Open: a termination-bound analysis for the finder shapes; variable
scrutinees if a future measurement shows them. Trace tooling stays
in-tree (default-off, byte-identical output).
Lane 34 round 2 (2026-10-27, branch
family/totality-precision-20261027, SOUNDNESS fix for rule (a) plus
plain validation of what the restriction keeps): the known-Bool
restriction holds (b') fully and (a) nowhere on the corpus —
string_unstring O3 returns to the (b')-alone shape: text 29893 ->
32707 bytes, flat 539 -> 583, test-16 cpu 16610027 -> 17792590 /
mem 74364 -> 79071 (fixed pluc, ACCEPT `(con unit ())`); loop_test
unchanged at 21010. Restriction cost vs round 1: +44 flat bytes
(+7.1% cpu, +6.3% mem). Kept of the 468 -> 688 regression: 105/220
bytes (~48%), ~63% cpu, ~66% mem. Measured cause: every one of
rule (a)'s 103 string_unstring query conditions is a redex-bound
variable (e.g. `unstr_ended_80` bound to `force (ifThenElse
unstr_cend (delay False) (delay True))`, `unstr_cend` bound to a
saturated `lessThanInteger`); the order's listed extra shapes
(literal forced-ifThenElse / known-Bool-Case conditions) occur zero
times and were NOT built. An environment-threaded known-Bool
(redex-bound vars, plus the literal-ite value shape to unlock the
chain inductively) was built and measured: unit pins pass and the
full differential stays green (200 seeds, 0 divergences), but the
corpus flat stays 583 with identical decline counts — the gates
query binder-less subterms (redex arguments), so no query ever
includes a defining redex. Retracted per the measure-first rule
(worktree clean; no trace left in-tree). The recovery remainder is
therefore: 44 var-condition bytes (needs gate-level environments —
`optimize.ml`, another lane's file — or front-end Bool typing, a
user decision) plus the recursive-finder remainder. Judge vs
baseline-r11: guard-compare exit 0, locked equal exit 0, 84
programs 0 rises 0 falls (fees identical — the cost corpus has no
STRING program). Re-pins: the 5 string_unstring O3 outputs only;
keep-spans verified by VLQ decode (same 9 source lines, none lost).

## O3 factor code-sharing lane (2026-10-26/27, branch family/cabol-fieldwalk-share-20261027)

### LANE35R2-H5-RETRACTED: the two-step walk share raised fees (closed)

Round-1 H5 (share the two-step TxInfo walk) measured fee
+8.5..+14.3% on the judge corpus and is RETRACTED. Round 2
implements H2 (kind-test sharing generalized to alpha-equivalence
with free-variable parameterization) instead.

### LANE35R2-H2-RESULT: factor_repeated_subtrees with alpha-equivalence (shipped)

`factor_repeated_subtrees` (`src/uplc/optimize.ml`) groups
candidates by alpha-equivalence with free-variable parameterization
(one helper per shape, free variables passed as arguments,
continuation explicit where the shape needs one). Judge vs
baseline-r11: decision KEEP; CABOL fee -4.27%, adabasic -0.32%,
karda -0.47%, cardalog/pascard 0; no per-program FEE rise in the
corpus (16 fees fell, 68 unchanged). CPU/memory may rise where the
fee falls (flagged trade-offs): e.g. the ep unchecked
branch-accept probe cpu 3861042 -> 4005042 (+3.7%), mem
15980 -> 16880 (+5.6%), witness bytes 309 -> 304, fee -1.07%.
Gate: `CABOL_DEBUG_UPLC_DISABLE=factorfree` restores the exact old
key (fallback output is byte-identical to base on all re-pinned
suites). Keep-spans holds: all 15 checked programs (5 locked
fixtures + 10 CABOL corpus) lose no source line from their O3 V3
maps, factor on vs off.

### LANE35R3-LOOP-BOUND-POLICY: fee may rise past 32 iterations per level (recorded)

Pre-existing policy, no code change (round-3 review n2). A factored
call costs the measured 3k CEK steps per call for k parameters plus
the 3-step definition binding, priced through the fee formula
(`factor_steps_per_call`, `factor_defn_binding_steps`); every
recursive loop body counts `factor_loop_contacts` (33 = 32 iterations
plus the terminal contact) per level, nested levels multiply. The
profitability rule admits factoring only when the byte saving covers
the added steps for up to N = `factor_typical_loop_iterations` = 32
iterations per loop level. Past that bound a fee rise is allowed by
policy. Reviewer witness (100-iteration new-group probe,
integer-equal on both evaluators): witness bytes 249 -> 165, cpu
499540282 -> 509188282, memory 1338902 -> 1399202, fee 124227.50 ->
124706.43 (+478.93, +0.38553%). Measured overhead is exactly 6n+3
CEK steps, so the pricing is right and the bound is policy, not a
defect. The judge corpus (maxima well under the bound) shows no
per-program fee rise. No CardaLog new-group witness exists (CardaLog
gain is 0).

### DEBT-UPLC-FACTOR-DECODE-ONCE: factored helpers re-walk per call site (open)

The factored helper on the ep branch-accept probe is self-recursive
through a self-passing first argument and re-walks the TxInfo tail
per call site (cpu +144k on that probe even as the fee falls via
-5 witness bytes). A decode-once follow-up — one shared decode of
the walked structure reused across the helper's call sites instead
of one walk per site — could keep the byte win while removing the
cpu/mem rise. Count to beat on the probe: cpu 4005042 / mem 16880
back toward 3861042 / 15980 with witness bytes at most 304.

### DEBT-UPLC-MIXED-DEBRUIJN: O3 binder add/remove passes assume named terms (open, report-only round-4 survey)

Round-4 review r2 BLOCKING: `factor_repeated_subtrees`
(`src/uplc/optimize.ml`) inserted its helper binder mid-term without
shifting DeBruijn-indexed references, rebinding `DB(2)` from the
prelude to the helper (raw/factorfree `Success(919)`, factored
`Failure`, pluc exit 6; validator accepted both). Fixed by refusal:
the pass returns the input unchanged when the core mentions any
DeBruijn name (round-4 commits `99cdfaa9c`, `47e18aeba`; corpus cost
zero — the compile path emits named terms only, judge-pinned). No
source-language witness exists (front ends emit named terms). The
survey below covers the other O3 passes that add or remove binders;
NOT fixed per the round-4 order, listed here as evidence.

Validator ground rule (`src/uplc/validator.ml`): every `Lambda`
(named or DeBruijn) increments DeBruijn depth by 1, so adding or
removing any binder re-scopes every DeBruijn reference across it.
All use-count/substitution helpers (`is_name_used`,
`count_name_uses`, `uplc_subst_name`, `occurs_strict_name`,
`uplc_would_capture_name`) compare exact names and pass DeBruijn
references through unchanged, so no pass shifts them.

| Pass | Binder change | Mixed-term handling | Verdict |
|---|---|---|---|
| `beta_reduce` | removes one binder per inlined redex (`uplc_subst_name`, no shifting) | DB refs across the redex re-scope; `count_name_uses`/`subst_name_is_safe` are DB-blind | UNSOUND on mixed terms (probe below: 207 -> 107, valid both sides) |
| `eliminate_dead_bindings` (+fixpoint) | removes the binder of an unused total arg | `is_name_used` never sees DB uses, so the binder reads as unused; cascade can strip outer binders too | UNSOUND on mixed terms (probe below: `Success(200)` -> `Failure(unbound de Bruijn index 2)`, validator 0 -> 1 error) |
| `beta2_reduce` | keeper rename pre-pass + one `beta_reduce` + deadbind fixpoint | rename (`uplc_subst_name`) only renames named binders (index-neutral); the beta/deadbind rounds inherit their rows | rename SAFE; inline/cleanup UNSOUND as above |
| `float_lets_inward` | moves one binder (removes outer, re-adds inside a `Delay` branch) | use counts are DB-blind; moved binder re-scopes DB refs on the fast/slow paths differently | UNSOUND class (not probed) |
| CSE hoist (`apply_cse`) | adds outermost `Lambda` binders around the whole term | outermost wrap is index-neutral for bound references, BUT hoisting relocates candidate bodies outward so free DB refs inside a candidate re-scope; the scope filter (`free_vars`/`program_fvs`) treats DeBruijn names nominally, not positionally | UNSOUND class for candidates with free DB refs (not probed) |
| pv11 pair (`pair_destructure_to_case`) | adds 2 binders (`pv11_pair_a/b`) inside the body around replaced projections | `subst_pair_binders` only rewrites the named target; other DB refs in the body shift across the 2 new binders | UNSOUND class (not probed) |
| pv11 list (`nulltest_to_list_case`) | adds 2 binders (`pv11_list_h/t`) around the nonempty branch | same as pair: `subst_list_binders` stops only at the named target | UNSOUND class (not probed) |
| choosedata R1/R2 | removes 6 branch `Lambda`s | accepted shapes require constant branch bodies (no names of any kind inside), so nothing re-scopes | SAFE (by shape restriction) |
| lazycase (`bool_case_delay_elision`) | removes `Delay` wrappers only — not binders | n/a | SAFE |
| ifthenelse->case, taillist->droplist | `Apply`->`Case`/builtin, no binder change | n/a | SAFE |
| span keeper (`keeper_rename_pass`) | renames named binders only, adds/removes none | DB references pass through `uplc_subst_name` unchanged and unshifted, which is correct for a pure rename | SAFE |
| `share_forced_builtins` | adds outermost prelude binders | outermost wrap is index-neutral; hoisted definitions are closed `Force (Builtin _)` shapes with no names inside, and only `Var` sites are rewritten | SAFE even for mixed terms |
| factor (`factor_repeated_subtrees`) | inserted one binder mid-term (inside the prelude) | shifted every DB ref past the insertion point | UNSOUND — FIXED by refusal (this lane) |

Probes (scratch, removed after the run; reference evaluator +
repository validator; `beta` mirrors the r2 finding with the
validator passing before AND after):

- deadbind: `[lam p. lam q. lam r. (lam x. DB(2)) 7] 100 200 300`
  — raw: 0 validator errors, `Success(200)` (DB(2) = q); after
  `eliminate_dead_bindings_fixpoint`: 1 validator error
  (`UnboundDeBruijnIndex`), `Failure(unbound de Bruijn index 2)` —
  the cascade also strips p/q/r since DB uses are invisible to
  `is_name_used`.
- beta: same spine with body `add(x, DB(2))`, x:=7 — raw: 0
  errors, `Success(207)`; after one `beta_reduce`: 0 errors,
  `Success(107)` (DB(2) re-scoped from q = 200 to p = 100).

Where a DeBruijn name can enter the optimizer: the UPLC text
parser `src/tools/cost_trace/uplc_text.ml` (`!N` tokens, used by
the `cost-trace` CLI for programs and arguments) and hand-built
terms in tests/probes. No compile path produces one: the backend
calls `optimize_at_level` only on codegen output
(`src/backend/compile.ml`), codegen emits `Name` binders only
(`fresh_name`; `alpha_freshen` in `src/uplc/codegen_textual.ml`
passes a `DeBruijn` binder through but never creates one), and no
frontend emits DeBruijn. So the factor refusal costs the corpus
nothing, and none of the open rows above can fire on compiled
programs — only on parsed or hand-built mixed terms.

### DEBT-CBL67-UNKNOWN-MIXED-USAGE-DATA: mixed-kind WS USAGE DATA stays Unknown (open, accepted 2026-11-01)

A scalar WS USAGE DATA item written from sources of more than one
representation kind — or from an unproven source — answers Unknown at
comparison positions and stays lenient ("Unknown is assumed
well-typed", user decision 2026-11-01 "Prove more, refuse the rest").
The lane-34 round-9 write join proves all-Bytes writes (Bytes: the
native empty-bytestring initial value always joins, so all-Int and
all-Data joins are unreachable), and joins anything else — a
LINKAGE USAGE DATA field, an integer, a DATA binder, a SELECT name,
an unproven name — to Unknown. When the Unknown hides an ill-typed
comparison, O0 fails at run time and the optimizer succeeds:

```cobol
       01 W USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 LK-DATUM.
          15 LK-FIELDS USAGE DATA.
          15 LK-EXPECTED USAGE DATA.
           MOVE LK-FIELDS TO W.
           MOVE "a" TO W.
           IF W = 1 ACCEPT ELSE ACCEPT END-IF.
```

`W` has one unproven write (the datum field) and one Bytes write:
kind Unknown at every level; all four levels compile. Fixed-pluc
evaluation (Spending, datum `Constr 0 [List [], Constr 3 []]`):
O0 `Type mismatch: Expected integer constant` (exit 6);
O1/O3/default `(program 1.1.0 (con unit ()))` (exit 0). The optimizer
fires because the ill-typed integer-builtin application is classed
total under the well-typed-builtin-argument precondition
(DEBT-UPLC-TOTALITY-WELL-TYPED-ASSUMPTION): exactly the accepted
"Unknown is assumed well-typed" gap, pinned by
`test/reg_CBL67_binder_select_data.ml` (mixed-write Unknown cells)
and the round-9 T3/V2 probe rerun. Fix direction: none proposed —
proving the join would need a value-level union the classifier does
not carry, and every proven fact must describe the term the lowering
actually reads at that site.

### Round-10 extension (2026-11-01, lane 34): one worked example per Unknown class

Round 10 (review-R4 U1-U3) fixes the Unknown list so it matches the
implementation exactly, and pins one documented-gap cell per class in
`test/reg_CBL67_binder_select_data.ml` (`t_r10_gap_*`). The accepted
gap ("Unknown is assumed well-typed", user decision 2026-11-01) is
exactly the Unknown operand classes whose dead-`IF` probe fails at O0
and succeeds at O1-O3; every other class pins level-consistent
outcomes. All probes below use Spending purpose with fixed-pluc
evaluation; HEAD is the round-10 exe, STAGE is the lane-39 build
(`cost-run/l39-9f2f437af/cabol.exe`).

Lane 41 r10, K6 (REVIEW-R3 B7, 2026-11-03): the seven all-ACCEPT `IF`
dead-compare gap cells (`c67-r10-gap-mixed`, `c67-r10-gap-write`,
`c67-r10-gap-redef`, `c67-r11-case-void`, `c67-r11-gap-group`,
`c67-r11-gap-para`, `c67-r12-gap-search`, all pinned O0 rc 6 / O3 rc 0)
are re-pinned O3 0 -> 6, level-consistent with O0 (same needle). The O3
erasure depended on the halt-erasing `TLet` wrap, which lane 41 r10
deletes (no exceptions: any `TLet` with `may_halt` erases). Remaining
gap cells (arithmetic `COMPUTE N = K + 0`, funcarg `DISPLAY ...`) still
succeed at O3; all other classes were already level-consistent.

1. Mixed-kind WS USAGE DATA (the entry above): input the entry's own
   program (`MOVE LK-FIELDS TO W. MOVE "a" TO W. IF W = 1 ACCEPT ELSE
   ACCEPT END-IF.` with the entry's linkage layout and datum `Constr 0
   [List [], Constr 3 []]`). Outcome: compiles at every level; O0
   `Type mismatch: Expected integer constant` (exit 6); O3 `(program
   1.1.0 (con unit ()))` (exit 0). STAGE O3 exits 6 — the O0-fail /
   O3-succeed split is the accepted gap.

2. Binder/SELECT name written or re-bound anywhere in the program,
   spelling compared case-insensitively (round-11 Z1, replacing the
   round-9/10 scope wording): `PERFORM VARYING K, V IN M` (bytes map
   with one entry) / `IF K = 1 ACCEPT ELSE ACCEPT END-IF` / `MOVE 1
   TO K` — the write sits after the read and still ends the fact;
   likewise a `SEARCH T VARYING K`, an `EVALUATE MATCHING` arm bind
   of `K`, a nested `PERFORM VARYING K, V IN M2`, or a `PERFORM
   VARYING K` counter anywhere — including inside a performed
   paragraph, which the lowering pastes at the `PERFORM` site, or
   spelled a different case (`MOVE 1 TO k`, `SEARCH T VARYING k`).
   Outcome: compiles at every level; O0 `Expected integer
   constant` (exit 6); O3 unit (exit 0). Accepted gap.

3. Binder/SELECT name re-bound by a different occurrence (round-10 U1,
   program-wide since round-11 Z1): nested `PERFORM VARYING K, V IN
   M2` (integer map) inside the bytes-MAP loop, then dead `IF K = 1
   ACCEPT ELSE ACCEPT END-IF`. Outcome: compiles at every level;
   O0 `Expected integer constant` (exit 6); O3 the same fault (exit
   6) — the rest term sits inside the fix-combinator, so the
   optimizer does not erase it. Level-consistent 6/6 on HEAD and
   STAGE alike (no gap, but Unknown all the same: the fact must
   not describe the stale inner binding).

4. Binder/SELECT read at a FUNCTION-argument or arithmetic position
   (lane-38 site gating: proven only at comparison positions).
   Arithmetic: unused `COMPUTE N = K + 0` over the bytes-MAP key.
   Outcome: compiles at every level; O0 `Expected integer constant`
   (exit 6); O3 unit (exit 0). FUNCTION-argument: `DISPLAY FUNCTION
   LENGTH-BYTESTRING(SLX)` on a UTXO-REFERENCE SELECT name.
   Outcome: compiles at every level with hook `SLX: Unknown`; O0
   `Expected bytestring constant` (exit 6); O3 unit (exit 0). Both
   are the accepted gap at a non-Compare site — the round-10 U2 proof
   fires only at Compare sites.

5. REDEFINES alias with a crossing picture (review B4c): `01 B PIC X
   VALUE "a". 01 R REDEFINES B PIC 9.` then dead `IF R = 1 ACCEPT ELSE
   ACCEPT END-IF`. Outcome: compiles at every level; O0 `Expected
   integer constant` (exit 6); O3 unit (exit 0). Accepted gap (the 9X
   mirror, `R REDEFINES` numeric base with alphanumeric picture vs
   `"a"`, behaves the same with an expected-bytestring fault).

6. LINKAGE USAGE DATA: `IF LKUD = 1 ACCEPT ELSE ACCEPT END-IF` on a
   `05 LKUD USAGE DATA` leaf (datum `Constr 0 [List [], Constr 3 []]`).
   Outcome: compiles at every level; O0 and O3 both `unIData`
   mismatch (exit 6). Level-consistent.

7. LINKAGE item without a proven PIC rule: `IF LINK-U = 1 ACCEPT ELSE
   ACCEPT END-IF` on a picless `05 LINK-U` group leaf. Outcome:
   compiles at every level; O0 and O3 both `unIData` mismatch
   (exit 6). Level-consistent.

8. SCRIPT-PARAMETERS read: `05 K USAGE DATA` under
   `SCRIPT-PARAMETERS SECTION`, dead `IF K = 1 ACCEPT ELSE ACCEPT
   END-IF`. Outcome: compiles at every level with hook `K: Unknown`;
   O0 and O3 both exit 0 without reducing the compare (script params
   arrive as leading lambdas, so pluc returns the awaiting
   application). Level-consistent.

9. Unproven FUNCTION result: `IF FUNCTION SHA2-256(P) = "a" ACCEPT
   ELSE ACCEPT END-IF`. The classifier answers Unknown for non-Bool
   FUNCTION calls (the `FUNCTION SHA2-256(P): Unknown` hook) while
   the CBL-67 check decides from its table (SHA2-256 proves Bytes),
   so the compare compiles. Outcome: O0 and O3 both exit 0 (the
   digest never equals `"a"`, so the ELSE branch runs).
   Level-consistent.

10. Undeclared name: dead `IF Q = 1 ACCEPT ELSE ACCEPT END-IF` with no
    `Q` declared anywhere. Outcome: refused at every level —
    `[BE-CPS-WF] Free variable in CPS` (exit 1). The classifier's
    Unknown never reaches codegen; the lowering has no binding.
    (Contrast class 13 below: a binder name read inside a performed
    paragraph also answers Unknown but compiles — the pasted
    paragraph captures the loop binding at lowering time.)

11. Unproven table read/element: dead `IF T(2) = 1 ACCEPT ELSE ACCEPT
    END-IF` on `01 T PIC 9 OCCURS 3 TIMES` (never proven List).
    Outcome: compiles at every level; O0 and O3 both exit 0 (zero-
    initialised element reads succeed). Level-consistent.

12. WS group item compared as a whole (round-11 Z2a, review R5 B3):
    `01 G.` / `05 GA PIC X VALUE "a".` then dead `IF G = 1 ACCEPT
    ELSE ACCEPT END-IF`. Groups bind no scalar storage, so `G`
    answers Unknown (hook `G: Unknown`); the value form `IF G = "a"`
    faults on HEAD and STAGE alike at every level (pre-existing,
    review R5 N2). Outcome: compiles at every level; O0 `Type
    mismatch: Expected integer constant` (exit 6); O1/O3/default
    `(program 1.1.0 (con unit ()))` (exit 0). Accepted gap.

13. MAP binder read inside a performed paragraph (round-11 Z2b,
    review R5 B3): `PERFORM VARYING K, V IN M` (bytes map) /
    `PERFORM PARA-B` / `END-PERFORM` with `PARA-B. IF K = 1 ACCEPT
    ELSE ACCEPT END-IF.` The classifier walks each paragraph from
    no binder, so `K` answers Unknown (hook `K: Unknown`); at
    lowering time the pasted paragraph captures the loop's `K`.
    The value form (`IF K = "A" ...`) evaluates unit on HEAD and
    STAGE. Outcome: compiles at every level; O0 `Type mismatch:
    Expected integer constant` (exit 6); O1/O3/default `(program
    1.1.0 (con unit ()))` (exit 0). Accepted gap.

### Round-12 extension (2026-11-02, lane 34): one worked example for the review-R6 B2 class

14. WS item used as a `SEARCH VARYING` index, read after
    `END-SEARCH` (round-12 F2, review R6 B2): `01 K PIC X VALUE
    "a".` / `01 T PIC 9 OCCURS 2 TIMES VALUE 7.` / `SEARCH T
    VARYING K AT END CONTINUE WHEN T(K) = 7 CONTINUE END-SEARCH.`
    / dead `IF K = "a" ACCEPT ELSE ACCEPT END-IF.` The index bind
    ends the `PIC` fact, so `K` answers Unknown (hook `K:
    Unknown`) at every read; the comparison lowering keeps the
    historical picture dispatch (bytestring, from the `"a"`
    literal), so the dead `IF` faults at `O0` and the optimizer
    erases it above:

```cobol
       01 K PIC X VALUE "a".
       01 T PIC 9 OCCURS 2 TIMES VALUE 7.
           SEARCH T VARYING K
           AT END CONTINUE
           WHEN T(K) = 7 CONTINUE
           END-SEARCH.
           IF K = "a" ACCEPT ELSE ACCEPT END-IF.
```

    Outcome: compiles at every level; O0 `Type mismatch: Expected
    bytestring constant` (exit 6); O1/O3/default `(program 1.1.0
    (con unit ()))` (exit 0). Accepted gap — pinned by
    `test/reg_CBL67_binder_select_data.ml` (`t_r12_gap_search_varying_outcomes`).
    The value forms (`z1/ws-x-search-then-{int,bytes}-v`: `IF K =
    "a"` / `IF K = 1` with `ACCEPT ELSE REJECT`) fault identically
    on HEAD and STAGE at every level (`Expected bytestring
    constant`, exit 6 — `K` holds the integer index while the
    dispatch keeps the `PIC X` bytestring builtin); the `01 K PIC 9`
    mirror (`IF K = 1`, review R6 B2 control
    `z1/ws-9-search-then-int-v`) keeps its `Int` fact and evaluates
    unit like STAGE.

## Corpus-backlog lane 59 (2026-11-04, branch family/cabol-corpus-backlog-20261104)

### DEBT-CORPBACK-VALUELESS-MOVE-DEST: valueless MOVE-written WS leaf in Data position (closed)

**CLOSED 2026-11-12, lane 80 (commits 238785453, d427ced22).** Was
a RECORDED GAP (lane 59 r6, ruling G3): a valueless
WORKING-STORAGE leaf MOVE-written and read in a Data position
faulted with `Type mismatch: Expected data constant` on both MAIN
and HEAD, because the fail-safe rule (ruling F1) kept MAIN's
blanket Data mark and the operand lift passed the native value
raw. Lane 76's flow-sensitive record proves the reaching
representation at the read, and lane 80's operand lift uses it
(`Bytes` wraps with `bData`). `move-chain-hit` accepts and
`move-chain-miss` rejects by the ZERO error term on HEAD
(`test/reg_ws_databind_flows.ml`, re-pinned; value evidence in the
lane-80 matrix); MAIN (`main-859baa83d`) still faults on both, as
pinned. Shared-FUNCTION boundaries and loop exits invalidate the
record, so the same shape through a shared paragraph or a
loop-carried write keeps the fault on HEAD too (sound
conservatism, no regression). Bounded to the recorded cases only
(lane-80 r2 matrix `r1-movechain` rows at def/O0/b0):
`move-chain-miss`, `move-chain-branch-agree-miss`,
`move-chain-loop-varying-miss`, `move-chain-loop-untouched-miss`
and `move-chain-performed-miss` (both sides fault; each miss row
changes a base type fault into the intended explicit rejection,
except `move-chain-performed-miss` at b0, which keeps the identical
`Expected data constant` on both sides — value evidence in the
lane-80 r3 scratch cells), plus the `g2-ba` fault-site row. No wider
shared/loop fallback is claimed.

## TxInfo-envelope lane 67 (2026-11-11, branch family/txinfo-envelope-20261110)

### DEBT-TXINFO-GATE-DUPLICATE-WALK: the gate re-walks TxInfo the body already decodes

**CLOSED 2026-11-12 (lane 71, commit ac06dfe4e).** Recipe (b) landed:
per-entry-clause tracking in the locked lowering, `~skip_txinfo_envelope`
at `locked_lower.ml`; family_ports always-accept, FC05/FC06 dispatch keep
the walk (fragments name tag/arity but not kinds).

`Purpose_shape_gate.gate_term` (`src/cardalog/purpose_shape_gate.ml`)
always proves the TxInfo envelope (tag 0, exactly 16 Conway fields
plus the surplus test) while ledger-context checks are on. On programs
whose lowered entry clauses already decode `tx_info` with named checks
(the vesting family, `rewarding.clog`, CU-125 and the other TxInfo-binding
locked modules), that walk duplicates a walk the body performs anyway.
Review r2 (ACCEPT) declined the skip for want of per-clause tracking;
this entry records the recipe and the margins so a later session can
land it.

Cost of the duplicate walk (HEAD dd7c3da2d vs MAIN 218d230e1):

- pluc nesting headroom on the FC01 fixture, measured with the r2
  wrap probe (artifact wrapped in N extra `[(lam z BODY) (con integer 1)]`
  layers must still flat-encode): default 337, -O2 169, -O1 12, -O0 1
  extra layers (MAIN, reviewer-measured in r2: -O0 70, -O1 170).
  The 7 boundary_id vesting
  variants are the same shape (`owner_wins.clog`: 337/169/12/3).
- Flat bytes per TxInfo-binding program: +146..+197 B at default
  (fixture +165, `rewarding.clog` +146, CU-125 +197), +407..+414 B at
  -O1 (fixture and shadows +411, CU-214/CU-125/CU-031 +414; from the
  lane-67r2 92-module sweep, `T/txinfoenv/r2/sweep/summary.txt`).
- Fees on the valid row (review r2 §5): locked vesting +8680.12
  lovelace at default / +22132.41 at -O1 vs MAIN.

Recipe (b): in the CardaLog lowering, track per entry clause whether
`tx_info` is decoded through the gate's named-check readers under the
effective policy, and pass `~skip_txinfo_envelope:true` at the
`gate_term` call sites (`src/cardalog/locked_lower.ml:959`,
`src/cardalog/family_ports.ml:1005`,
`src/cardalog/fc05_dispatch_family.ml:1344`,
`src/cardalog/fc06_dispatch_family.ml:678`) only when every entry
clause qualifies. A mixed `Tx`/`_` program (some clause binds the
transaction to `_`) must keep the walk. Expected effect: flat bytes
back to ~MAIN on the binding programs, nesting headroom restored, and
the two N3 rows below flipping back from the evaluator fault to the
named check.

The two remaining N3 moves (default profile, verdict unchanged,
`reject/check` on MAIN, `reject/evaluator` on HEAD: `headList` faults
on the same short list; `-O1` keeps the named check) are the duplicate
walk faulting where the body would check; rows from the lane-67r2 guard
matrices (`T/txinfoenv/r2/guard/matrix-MAIN.json` vs
`matrix-HEAD.json`):

- `locked-fc01-cardalog` / `mutate.vesting_claim.root.0:missing_field`
- `rewarding-cardalog` / `mutate.reward_signed.root.0:missing_field`

Guard: `test/cardalog/test_guard_blueprint.ml` ("txinfo envelope flat
headroom") compiles the locked FC01 fixture and `owner_wins.clog` at
-O0/-O1/-O2/default with `--blueprint`, asserts flat bytes, the
double-CBOR blueprint coherence, and the headroom floors (O0: 1,
O1: 12, O2: 169, default: 337). A later improvement landing the recipe
above may raise the floor.

Closure evidence (lane 71, branch `family/txinfo-dedup-20261111`):
25 compiling sweep modules qualify statically; 22 take the skip at all
four levels (all flat bytes fall, none rise; the other 3 bind a `var`
ScriptInfo, so no named purpose and no gate is emitted at all).
No compile-status change on any of the 191 modules. FC05/FC06 dispatch,
the always-accept head fragment, mixed `Tx`/`_` programs (e.g. CU-032,
CU-214) and reject-all stubs keep the walk byte-identically. Ledgershape survey (212 records) HEAD vs BASE:
zero verdict changes; `-O1` kinds unchanged; exactly the two N3 rows
(`locked-cardalog` `txinfo:15`, `txinfo:0`; guard matrices
`locked-fc01-cardalog` / `rewarding-cardalog`
`mutate.*.root.0:missing_field` at default) move evaluator back to
check. No fee rise on any surveyed program; locked vesting default
50783.26 -> 41665.60, -O1 155527.27 -> 133394.86 (at/near MAIN
42103.14/133394.86); fixture headroom 337/169/12/1 -> 371/232/96/85,
floors re-pinned in the guard test. The 19-row adversarial TxInfo
sweep is identical to the lane-67 head side on every cell; the only
diffs are vs MAIN on the already-accepted `txinfo_tag_huge` gap row,
unchanged. Also fixed in passing: the lane-61 ACCEPT pin in
`test_locked_purpose.ml` on ignores-tx heads, stale since the lane-67
envelope (verified failing on the untouched lane-67 base), now rejects
per ruling 18.

**REVISE and repair, round 2 (lane 71r2).** Independent review r1
(`lode/critical-review/txinfo-dedup/REVIEW.md`, Claude Fable, REVISE)
found the r1 analysis unsound: a decode under `not(...)` was credited
as proving the envelope, but negation lowers in Count mode, where a
malformed TxInfo is a skipped row, not a reject (Constr-1 and 17-field
TxInfo went from BASE reject to HEAD accept at default, -O0 and -O1;
same for a negated helper and a callee made total by a negated clause),
and disqualification was checked on the entry clause only, moving
-O0/-O1 named checks to evaluator faults through callee clauses.
The analysis is now an explicit allow-list (`locked_lower.ml`: only a
top-level call conjunct counts as a decode; negated goals never decode;
any not/count/sum/compare goal mentioning the tracked variable
anywhere disqualifies, on the entry clause and every callee clause
transitively; everything else keeps the walk). The five reviewer
probes plus negation-removed twins are value-level cells in
`test_ledgershape_payload.ml` (default/-O0/-O1; malformed rows reject
with a named check at -O0/-O1); the p1..p3 tag1/17 rows accept 36/36
on the pre-fix `7b4fed875`. Re-validated: survey 212 records, zero
verdict changes and only the two blessed back-to-check kind moves;
456 adversarial cells identical; 191-module sweep 764 cells, zero
rises, the same 22 programs keep the skip and none lost it; headroom
floors hold at the measured 371/85/96/232; fees fall vs MAIN
(41665.60/133394.86). Entry stays CLOSED on this evidence.

**REVISE and repair, round 3 (lane 71r3).** Independent review r2
(`lode/critical-review/txinfo-dedup/REVIEW-R2.md`, Claude Fable, REVISE)
confirmed B1/B2 repaired but found B3 (BLOCKING, D2 class, no verdict
flips): a plain `G_call` never disqualified, and the decode walk
descended only into the credited call, so a sibling/nested call that
consumes the transaction under `not`/`count` -- or the same actual
passed twice, aliasing two callee formals -- took the skip and moved
-O0/-O1 named checks to evaluator faults. The header comment's claim
that no second name for the same value can arise was false across the
call boundary. The rule is now: EVERY top-level call goal passing the
tracked variable at ANY argument position must decode that position
recursively (every callee clause disqualification-free and decoding in
every alternative), tracked per position across calls; a callee with no
clauses fails; the walk stays whenever unsure (`locked_lower.ml`:
`txinfo_skip_calls_decode`, wired into the entry and callee clause
checks; header comment corrected). The four reviewer probes plus the q4
accept control and negation-removed twins are value-level cells in
`test_ledgershape_payload.ml` (default/-O0/-O1; malformed rows reject
with a named check at -O0/-O1); q1/q2/q3/q5 compile byte-identical to
the pre-skip base at all three levels, q4 and the twins keep the skip
byte-identically, and the suite runs 74/74 OK. Re-validated: survey 212
records, zero verdict changes and only the two blessed N3 kind moves, 0
flat rises; adversarial 0 diffs vs r2; 191-module sweep 764 cells, zero
rc moves, zero rises -- 19 programs keep the skip (25629 flat bytes
saved), while CU-063, CU-125 and CU-154 legitimately lose it (each
passes the transaction to a declared-but-clauseless fail-closed helper,
so no clause proves the envelope; all three are flat-identical to base
at all four levels); guard `compare --profile d2` vs MAIN shows only
the two known N3 flips; fees identical to r2 (41665.60/133394.86, no
rise vs MAIN 50783.26/155527.27); headroom floors hold at the measured
371/85/96/232 with no re-pin (CU-125 headroom reverts with its walk, as
expected). Entry stays CLOSED on this evidence.

## No-purpose lane 73 (2026-11-11, branch family/no-purpose-20261111)

### DEBT-NOPURPOSE-R2-UNMEASURED: purpose-agnostic R2 routes measured; SI Constr decided (closed 2026-11-12)

measured: lane 77 surveyed all five R2 routes with real pluc at default,
-O1 and `--unchecked=ledger-context` (60 columns each); all six valid
purposes accept on every route. Envelope checks held everywhere. The one
family gap — non-Constr ScriptInfo accepted in the four non-CABOL walks —
is closed by user decision 2026-11-12: R2 keeps the envelope checks and
additionally requires the ScriptInfo to be a constructor; measured
(envelope + SI Constr checked; SI tag/payload raw by design). CABOL ANY
already enforced this (S-02A); PasCard params-without-cast, AdaBasic ANY
CONTEXT, Karda anyValidator and the CardaLog variable-head routes now do
too, inside the walk each route already performs (D2: named check at
-O0/-O1, guarded builtin fault at default/O3; `--unchecked=ledger-context`
equals MAIN).

Follow-up (lane 77r3, review r1 B1, closed 2026-11-12): the "held
everywhere" claim above was false for one route. The CardaLog variable
head without a transaction read (`main(script_context(_Tx, _R, _Info)).`)
left the TxInfo envelope unchecked: `I 0`, `Constr 1 [...]` and 15-field
TxInfo accepted at default and -O1, while the sibling R2 walks, CABOL ANY
and CardaLog's own named heads all rejected without reading the
transaction. The r1 survey had measured CardaLog R2 only with a tx read,
so the gap hid inside this closure. The controller ruled (user decision
2026-11-12, ruling 18) that the variable head must check the TxInfo
envelope (Constr 0, exactly 16 fields) whether or not the body reads the
transaction. The fix (`lower_tx` in `src/cardalog/locked_lower_common.ml`,
flagged per clause by the lane-71 skip analysis in `src/cardalog/locked_lower.ml`):
the head decodes the envelope when no body read does; a body read keeps
the lane-71 skip so the two never double-walk (no TxInfo walk added to
the tx-reading route: same flat size, normalised-structure diff confined
to the lane-77 SI region). Re-surveyed on all 60 columns at default, -O1 and
unchecked: only the `txinfo:*` rows of the no-read variant move, from
accept to reject; `--unchecked=ledger-context` stays byte-identical to
MAIN; R1 (`main(_).`) stays accept-any. New pins:
`test/cardalog/test_locked_purpose.ml` (`test_variable_info`, unread
program) plus one non-Constr-SI cell each at default and -O1 in
`test_ep_locked_m2.ml`, `test_ep_m2_general.ml`, `test_ep_karda_m1.ml`.

## R2 lane 77 round 3 (2026-11-12, branch family/r2-routes-20261112)

### DEBT-R2-CARDALOG-REDUNDANT-SI-HEAD-CHECK: the R2 head kind check stays when the body later narrows the ScriptInfo (open, cost-only)

**OPEN (recorded 2026-11-12, lane 77r3; review r1 N2; narrowed 2026-11-12,
lane 79r1).** `lower_si` fires for every variable/ignored ScriptInfo field
of a `script_context` head, before the body runs. When the body later
narrows the ScriptInfo itself (e.g. `main(script_context(_Tx,_R,Info)) :-
spending_outref(Info,_Ref).`), both walks run: the head check rejects
every non-Spending and non-Constr SI identically on MAIN and HEAD, so
verdicts never change, but HEAD pays the redundant walk (review-measured
+5 flat bytes at default, 157 -> 162, about +220 lovelace, and +44 at
-O1, 500 -> 544; lane-79 narrow probe at 327 default / 984 -O1, unchanged).
The lane-77 exemption ("never a purpose constructor, whose own walk proves
the kind") covers head patterns only, not body narrowing. Lane 79 assessed
the body-narrowing exemption and left the code unchanged: per-site D2
equivalence holds (both the head check and a body purpose-constructor narrow
go through `expect_data_tag ~fault:true`, `src/cardalog/locked_lower_common.ml:502`,
dropping to the bare unwrap under the identical `skip_kind` conditions), but
verdict identity additionally needs the narrow to dominate every path that
could otherwise fail or accept (a pre-narrow failing goal, or a later clause
accepting without narrowing, diverges from the head-first fault, including
reject_kind). So the sound rule is first-goal dominance plus a recursive
every-path narrow proof through inlined helpers/libraries with memo and
cycle guard, mirroring the lane-71 `txinfo_skip_*` analysis
(`src/cardalog/locked_lower.ml:928-1077`, `T.goal` has only
`G_call`/`G_compare`/`G_aggregate`/`G_not` so the shape is bounded, and only
`P_constr` callee heads count since literals/records have different fault
behavior): roughly 100 lines in the verdict-critical path plus its own
verdict-matrix proof, for a cost-only +5B/+44B. A later session can implement
that rule; until then the head check stays.

Follow-up (lane 85, 2026-11-13): re-verified at HEAD, no code change.
The narrow probe (`head SI variable + body spending_outref narrow`) still
measures exactly 327 flat bytes at default / 984 at -O1 with both walks
present. Fresh re-runs of the lane-77 probe sets against this HEAD give
58/58 verdict-identical cells vs review-r4 PRE and 90/90 vs the
review-r5 adversarial PRE contract (the only deltas vs the recorded
r4/r5 HEAD snapshots are the intended post-snapshot fixes: the r6 B1
same-value repair on gate-datum and the r5 whole-helper repair, both
pinned in `test_locked_purpose.ml`). Per-site D2 equivalence holds, but
verdict identity still needs first-goal dominance plus the recursive
every-path narrow proof (a pre-narrow failing goal changes the reject
kind; a narrow under `not`/`count`/`sum` accepts-or-filters a malformed
SI instead of rejecting — the B1 episode showed this flip class with 36
accept-regressions). ~100 lines in the verdict-critical lowering plus
proof matrix for +5B/+44B on a rare shape is not cheap, so the head
check stays per the order's fallback.

### DEBT-R2-KARDA-DOUBLE-UNCONSTRDATA: R2 mint-view bodies unwrap the ScriptInfo twice (closed, cost-only)

**CLOSED (recorded 2026-11-12, lane 77r3; review r1 N3; fixed 2026-11-12,
lane 79r1, commit 17c9056ae).** The R2 ScriptInfo kind check now opens the
cell (`open_cell ~guard:true` in `emit_stmts`, `src/karda/locked_emit.ml`),
so `derive_own_policy` reuses its tag and fields instead of unwrapping the
same cell again: one `unConstrData` with the same reject, named at -O0/-O1
and a guarded builtin fault at default/O3. Measured on an R2 mint-view body
(`ctx[`mint;`asset(`script;"6e6674")]>=1` under `anyValidator`): flat bytes
350 -> 346 at default and 1157 -> 1153 at -O1, cpu -104588 and mem -532 on
the accepting minting context at both levels (exclusive rerun), fee
17502.06 -> 17287.82 at default (-214.24) and 57998.07 -> 57783.84 at -O1
(-214.23). Verdicts: 0 differences over 60 envelope/payload/purpose cells at
default and -O1 before vs after; all other R2 survey programs byte-identical;
the 478-file tracked Karda+CardaLog sweep shows no other change. Follow-up
the same session: the reuse first bound the opening's variables through
alias lets, which stay live at -O0 (+1 flat byte, +68 mem, fee +47.30 there);
`derive_own_policy` now takes the tag/fields variables as parameters and a
recorded opening is reused directly with no alias lets (the unrecorded path
emits the identical term). Final at that commit (48c2388ee): -4 flat bytes on the mint-view body at
default, -O1 and -O0 (350 -> 346, 1157 -> 1153, 1181 -> 1177), fee -214.24 /
-214.23 / -214.24 there. CORRECTION (review r1 BLOCKER B1, fixed lane 79r2,
commit 7958b23d0): the "no rise on any program or config" claim was false.
The unconditional `open_cell` also bound `fstPair`/`sndPair` on bodies that
never consume the opening, and those projections survive at -O0: the minimal
`anyValidator` grew 556 -> 566 flat bytes (+507,887 CPU, +1,464 mem,
+561.09 lovelace), with 574 accepting comparisons fee-rised across the
review matrix. The fix opens the cell only when `body_mentions_mint` holds;
other bodies keep the BASE `expect_data_kind` term. Measured after the fix
(exclusive rerun): non-mint `anyValidator` byte-identical base-vs-head at
all three levels (default 124 flat, -O0 556, -O1 551; -O0 costs equal at
17,159,940 CPU / 67,329 mem, fee 29586.1150 both); signers/time/count_all/
redeemer probes identical too (-O0 flats 752/1098/726/632). Mint-view saving
kept at every level (accepting minting context): default 350 -> 346,
7,909,823 -> 7,805,235 CPU, 26,547 -> 26,015 mem, fee -214.24; -O1
1157 -> 1153, 25,257,747 -> 25,153,159 CPU, 91,317 -> 90,785 mem, fee
-214.24; -O0 1181 -> 1177, 25,497,747 -> 25,393,159 CPU, 92,817 -> 92,285
mem, fee -214.24. Verdicts: 0 differences on the review matrix rerun
(13 programs x 3 levels x 223 contexts = 8,697 comparisons), the author
5-level matrix (300 cells) and the 478-source sweep at default/-O0/-O1
(0 diffs; only probe mint-view programs change).

## Data-group lane 76 (2026-11-11, branch family/data-group-20261111)

### DEBT-CBL85-DATA-ELEM-FUNCTION-ARG: a DATA table element at a typed FUNCTION position unwraps with unIData unless its kind is proven (open)

**OPEN (recorded 2026-11-12, lane 76 r2; review r1 N3, pre-existing;
narrowed 2026-11-12, lane 80 r2: the proven literal-index case is
fixed, review r1 documentation point 1).** Lane 76 ITEM B stores a
`USAGE DATA` table element in its writes' kind, and lane 80's
FUNCTION-argument read path unwraps a proven element by its own
recorded representation (`lane76_lookup_elem_repr` at the literal
index in `prepare_native_args`): a literal-index bytes write read
back at a literal index uses `unBData`, so `MOVE "abc" TO WS-T(2)`
followed by `MOVE FUNCTION LENGTH-BYTESTRING(WS-T(2)) TO K` computes
3 and the program accepts (`test_r2_q3_bytes_fn_arg`, `(con integer
1)`; BASE still faults `unIData`, as pinned).

What remains: an element read whose reaching representation is
`Unknown` keeps the integer fallback (`unIData`), identically on
BASE and HEAD (byte-identical UPLC, lane-80 r2 docprobes):
- a dynamic-index write invalidates every recorded element of the
  array, so a later literal read is unproven (`elem-dynamic`,
  both sides fault with the same error term);
- disagreeing literal writes joined across branches prove no
  common kind (`elem-disagree`, both sides fault identically);
- a LINKAGE DATA element holding bytes faults the same way on
  BASE and HEAD (`test_r2_q3_fn_arg_linkage`, byte-identical
  `unIData` fault), while a WS DATA scalar works
  (`q3-fn-arg-wsdata`: 1 on both).
Close by proving one of the remaining `Unknown` shapes (dynamic
index, linkage element, disagreeing join) under a new controller
ruling; the proven literal-index rule is complete.

### DEBT-CBL85-ITEMB-UNPROVEN-BYTES: a DATA-table store of an unproven name keeps BASE's wrapper (open)

**OPEN (recorded 2026-11-12, lane 76 r5; rewritten 2026-11-12, lane
80 r1: the r5 program-wide exclusion is superseded by the r7
flow-sensitive record).** The r5 rule is gone: a `CALL ...
RETURNING` write no longer kills every proof program-wide — it
invalidates just that name at that point, and a later rewrite
re-proves it. So the r5 casualty is fixed on main:
`r2/q1-call-rewrite-elem` (`MV` written by `CALL
"map-value-of-key" ... RETURNING MV`, then rewritten with `MOVE
"xyz" TO MV`) stores `bData` at `MOVE MV TO WS-T(2)` and accepts
`(con integer 1)` on BASE (main 4768927c5) and HEAD identically
(lane-80 matrix `review-r2,q3-bytes-fn-arg` rows are the analogous
typed-FUNCTION-argument fix; the store-level proof is the same
record). The suite cells `test_r2_q1_call_rewrite_elem` and the older
duplicate `test_call_rewritten_to_data_elem_ok` are accept cells on
main now, not fault cells.

What remains: a `MOVE` into a `DATA` table whose source has no
common reaching proof at the `MOVE` keeps BASE's wrapper selection
— the integer fallback (`iData`) for an unmarked name —
byte-for-byte. No common reaching proof means no single
representation is proven on all reaching paths: a `CALL`-written
name with no later rewrite on some path, disagreeing proven writes
joined across branches (each arm proves its own kind, so the join
is `Unknown`), or loop-carried/loop-exit writes. A dynamic
destination index does not itself make the source's representation
`Unknown` — it invalidates the recorded elements of the target
array, so a later element read is unproven while the source
operand keeps its own fact. A bytes-holding value stored that way
faults at the store (`Type mismatch: Expected integer constant`),
identically on BASE and HEAD. Probe: lane-80 `g2-item-b-remainder`
(`CALL ... RETURNING MV`, then a one-branch `MOVE "xyz" TO MV`, so
the one-arm join of proven `Bytes` against the entry's `Unknown` is
`Unknown`; `MOVE MV TO WS-T(2)` wraps `iData` and faults identically
on both).
The r6 `unmark_data_bound` whole-program whitelist is unchanged, and
every round-3/round-4 ITEM B bytes repair stays proven (direct
literals, `PUnBData` elements, bytestring `FUNCTION` results, and the
unwritten `VALUE "zzz"` `PIC X` of `r2/q3-picx-compare`). Close by
proving one of the remaining `Unknown` shapes (branch-join,
loop-carried, dynamic-index) under a new controller ruling; the
current last-write rule is complete.

### DEBT-CBL85-MARK-FLOW-LENIENCY: the CBL-85 proof stays lenient for Unknown-reaching group MOVEs (open, accepted)

**OPEN (rewritten 2026-11-12, lane 76 r4; rewritten 2026-11-12,
lane 80 r1: rules (a)/(b)/(c) are superseded by the r7
program-order record and the ITEM-A reaching-`Data` refusal).** A
`CALL ... RETURNING` write invalidates just that name (no
program-wide proof survives a `CALL`, and none is needed: the cell
holds the reaching write, not a name property). A group `MOVE`
refuses with a located CBL-85 when the moved value's reaching
representation at the `MOVE` is `Data` — declared `USAGE
DATA`, an active lane-34 binder fact, a direct Data-typed
expression, or any last write the record proves (a `CALL`-written
name rewritten afterwards counts: the rewrite re-proves it) — or
(as retained below) when main's declaration rule fires for a
`USAGE DATA`-denoting source even when its reaching value is
native or unproven.
The refusal also fires when main's declaration rule fires even
though the reaching value is native: the source operand denotes a
`USAGE DATA` leaf or group (lane-80 r2 docprobe `decl-except`, a
native-valued `01 D USAGE DATA VALUE 7` moved into a group, refuses
with the identical located CBL-85 on BASE and HEAD). The
declaration-based refusal exception is preserved byte-for-byte;
reaching-`Data` is not the only trigger.
The r4 arm-bind leniency is gone on main: pure `EVALUATE MATCHING` arm
binds install `Data` in the record, so the group `MOVE` refuses at
compile time — `extra-nested-match`, `q2-match`,
`x-leniency-match` are `BOTH-REFUSE` with identical located CBL-85
diagnostics on BASE (main 4768927c5) and HEAD (lane-80 matrix,
def mode). Exactly these forms stay lenient (accepted gap, by
controller ruling) — each has no reaching-`Data` proof at the group
`MOVE`, so no refusal fires and the lowering path is untouched:
- reaching-`Unknown` with no proof: `new-call-no-competing` (a
  `CALL` into `PIC X(3)` with the group `MOVE` a silent no-op —
  `(con integer 1)`, byte-identical UPLC on both) and
  `new-callee-map-undeclared` (`(con integer 7)`, byte-identical),
  or a competing write in a never-performed paragraph
  (`x-leniency-call`, `(con integer 1)`, byte-identical);
- a proven non-`Data` reaching value: `q1-call-rewrite` (the
  literal `MOVE "xyz" TO MV` before the group `MOVE` records
  `Bytes`, `(con integer 7)`, byte-identical) — lenient because
  only reaching `Data` refuses, not an `Unknown` example.
Every lenient form above is a silent no-op on BASE too, so none is
a regression. Close by re-proving one of the remaining
`Unknown`-reaching forms `Data` only under a new controller
ruling; the current rule (proven `Data` at the `MOVE` refuses,
anything unproven stays silent) is complete.

### DEBT-CARDALOG-REFERENCE-TXOUTPUT-ROWS: host Reference_executor models tx_output as (pkh, amount) rows (open)

Lane 94 review r2 found the tension; lane 94 r3 records it without
changing either side. The host reference route
(`src/cardalog/reference_runtime.ml`, `add_derivation`) models the
`tx_output` imported relation as `(payment_key_hash, amount)` rows with
Set collapse: two outputs to one payee paying 5 with different datums
collapse to one row, so a sum over them is 5. Ruling B3 fixes the
opposite for the locked route: two such outputs sum to 10 (only
byte-identical outputs collapse), because the on-chain rowkey carries
the whole `TxOut` including the datum. Both behaviours are pinned:
the reference harness (`ref2.exe`) reports 5 where the locked route
reports 10, and the lane-94 kept tests pin the B3 collapse of
byte-identical rows. Close by a controller ruling only: either the
reference gains datum-carrying rows or B3 is revisited. Until then the
locked route follows B3 and the typed reference route is not the
adjudicator for different-datum output sums (lane 94 r3 F3 uses the
host Reference_executor for derived-relation Set checks, which do not
involve the datum).

### DEBT-CARDALOG-LOCKED-COUNT-SHAPES: locked-route Count/Sum accepted-shape changes and static-bail blow-up (open)

Lane 94 r4 records the shape boundary without changing it. The typed
route refuses two BASE-compiled head shapes with a located
`CLOG-E3103` that names the freshened join variable and its source
span (e.g. `p(_T, X) :- q(X). p(3, _U).` over `count(p(_, _), N)`,
refused at the `p(_, _)` call site naming `_llwild_85`; `p3(Y) :-
p(Y, X), q(X)` over the same mixed-bound/unbound join, refused the
same way): a parameter bound on one alternative and unbound on
another stays refused, matching the r2 order's N1 scope, while the
never-bound `rest = []` case compiles to the Set value. Accepted
changes pinned as kept tests: `count(big(_))` with `big(X) :- q(X),
X >= 2` (BASE `CLOG-E3103`, HEAD value 1; `r3/compare-big`) and the
`has_signer` constant-head Set pin (`test_locked_m4.ml`
`test_count_signers` counts 1, like `flag(1)`). Separately, the static
evaluator bails to the runtime fold when a repeated head formal meets
two unbound caller variables (`p(Y, Y)` aliasing, `unify_prev`
`None, None`): the 7-clause fact program in the lane-94 r4 scratch
(`blowup.clog`: `s(Z, Z) :- r(2, Z), r(Z, 3).` with `p(Y, Y) :- s(2,
W), q(Y), q(Y).` over 4 `q` and 3 `r` facts, ~1.08 million derivation
paths, 4 distinct tuples) compiles to a 53KB artifact and exceeds the
1GB evaluator arena on chain, while BASE folds it to a (bag-wrong)
constant. Close by a controller ruling or a follow-up: alias the two
unbound sides in the static substitution instead of bailing, or keep
the refusal. No BASE-correct verdict changes on this program.

### DEBT-CARDALOG-COUNT-COST-RESIDUE: fold cost after the r7 no-dedup rewrite (closed r7)

Lane 94 r7 implements the 2026-11-14 USER DECISION "Every output counts"
(ledger multiplicity family-wide): direct imported ledger walks
(`tx_output`, `tx_output_value`, `tx_input_value`, `tx_mint`, Value map
walks) use the marker counter / plain `Key_marker` sum — each walk row is
its own derivation (outputs by index, inputs by TxOutRef, maps by unique
keys). The r6 per-output dedup fold (seen-set, membership loop, lifted
scan key, raw-vs-digest identity split) is removed; `locked_fold.ml`
shrinks by ~340 lines. Derived relations keep head-tuple dedup;
`tx_signer` keeps its 28-byte key dedup; fact relations keep Set
semantics. Counts are 1.00-1.01x BASE cpu at every scale (1/4/16/64
rows, plain and 4-asset multi, default and -O1; exclusive 64-row
measurement): the F9 <= 1.5x BASE at 64 rows target is met with margin.
Sums are 0.17x/0.21x BASE (plain, def/-O1) and 0.08x/0.10x (multi) at 64
rows, exclusive — the old fold was quadratic (BASE sum multi at 64 rows
blows both budgets: 169%/216% cpu, 246%/395% mem). Fee table (24
exclusive 64-row cells): 22 Accept with costs; the 2 ERROR rows are
BASE-only exact-value multi-sum cells (main undercounts recurring asset
rows: 32 vs oracle 50 at 4 outputs — pre-existing wrong value on main,
fixed by HEAD; BASE multi costs taken at N>=0, exclusive). All 12 HEAD
64-row cells sit inside the V3 budget (worst: sum multi -O1, cpu 22%,
mem 64%, fee 777k lovelace; counts worst 16% cpu / 47% mem).
Correctness: rebuilt ledger differential (`ledger_diff.py`: seeded
contexts with duplicates/byte-identical outputs/scripts/mint/
signer-dups, seeded programs with helpers, tests, not, count/sum/not
tops, bag oracle): 1288 + 1292 evals, 0 mismatches, both levels;
fact-only differential 2 x 8 models (412 + 436 evals), 0 mismatches;
oracle hand-check (`validate_oracle.py`, incl. aa:5/bb:5 and the 26
multi-asset case) green. STOP-REPORTS (not lane-94 regressions):
(1) WITHDRAWN in lane-94 r9: the unused-`paid/1`-before-`paid2/2`
breakage does not reproduce — review r6 rebuilt the program with full
clauses in every declaration-order variant and all variants accept on
both binaries at both levels, and r9 re-confirmed Accept on HEAD; the
saved r8 repro file holds declarations only (no clauses or `go` rule)
and cannot have produced the recorded Reject. No miscompile evidence
remains. (2) main undercounts multi-asset sums with recurring rows
(above). The
382-row r5/r6 sweep scratch was lost in the 2026-11-14 reboot and is
superseded by the differential; probes r2-r5 live on as in-tree cells.
Closed r7: whole test/cardalog and test/family gates green on the final
tree (dune runtest, both exit 0), on top of the focused suites (m4 17,
distinct 118, m3 47, user_data 7, purpose 11, value_relations 24,
locked_library 39).

### DEBT-CARDALOG-COUNT-MALFORMED-CREDENTIAL: stricter fail-closed shape (disclosed, not a defect)

Lane 94 r5 review found one shape where HEAD is stricter than BASE:
`Constr 0 [I 5]` as a pubkey credential (integer where the ledger
always emits bytes). BASE skips the row (pattern miss); HEAD faults
(`unBData` in the ledger fold's `decode_unchecked`, identically at
default and -O1, in every fold position). The shape is
ledger-unreachable and HEAD fails closed (a fault rejects the script;
nothing is accepted that BASE rejects — 0 cells in the 612-cell
malformed sweep where BASE rejects and HEAD accepts). Pinned as
Reject in `test_locked_count_distinct` (`r6/malcred/count`). No action;
recorded so a future strictness audit can find it.

### DEBT-CARDALOG-COUNT-R10-DERIVED-ROWS: F10 on-chain budget overruns on derived rows, bottom-up sort plus sorted-input fast path (shipped r10)

Lane 94 r10 F10 (blocking): 11 rows of the 60-row derived growth
table that main 50d59c95e evaluates inside the Plutus V3 budget (cpu
1e10, mem 1.4e7) left the r9 HEAD budget over (e.g. count(outval)
64x4 default 105%/246% and -O1 156%/416%; count(paid) 64x4 -O1 116%
mem; sum(outval) 16x4 -O1 140% mem vs 38% BASE). Root cause,
established by per-derivation cpu/mem splits: the dedup machinery,
not the blobs — the top-down sort's split pass plus per-step
whole-key compares on length-prefixed concatenated multi-field keys.
Legacy-key elision and hashed multi blobs (P1/P2) bought only ~2-3%.

Fix, committed signed in lane 94 r10 (locked_fold.ml): (a) the sort
is now bottom-up (pair_up/merge_pairs, fused merge_count/merge_total,
no materialized sorted list; runs travel Constr-wrapped because pluc
checks mkCons element types); (b) multi-field derived heads
(SH_fields only: every head field scalar, classified at compile time)
cons a structured key (the head field Datas as a Data list,
positional and injective, no per-row blobs or hashes) and the
assembly verifies monotonic order linearly with a lazy per-field tag
compare (0 same / 1 asc / 2 desc; deeper fields sit under the
all-equal-so-far Delay thunk; per-field sames double as the equality
test, so no whole-key equalsData). On success the checked total is
returned directly (no rehash, no sort); on an order violation the
assembly falls back to rehash plus the bottom-up sort on the let-bound
original collect, so semantics stay byte-identical. A lean
established-direction loop (previous key carried unlisted, single
forbidden-tag test, no direction bookkeeping) runs the hot path after
a dir-less general loop orders the first pair. Single/const/legacy
shapes keep byte-identical codegen. Two codegen bugs found via raw
pluc probes and fixed: the sum collect consed a bare [key;value] UPLC
list into the Data seen-set (mkCons element-type fault; fixed by
wrapping the pair with listData), and the checked total was
IData-packed Data while the aggregate result must be a raw Integer
(fixed by unIData in the success branch).

Evidence: value twins exact on all probe cells both levels; exclusive
60-row rerun of the reviewer's growth table (both levels, budget
column): every row main evaluates inside the budget stays inside on
HEAD, and where main is <= 30% HEAD is <= 60% on 53 of 54 rows (e.g.
count(outval) 64x4 o1 94.8% vs 43.7% main; count(outval) 32x4 o1 48.2%
vs 22.6% main; several sum rows where main is over budget now
evaluate inside on HEAD, e.g. sum(outval) 64x4 def 69.2% vs 246%
main). The 6 rows where main itself exceeds budget are excluded from
the criterion. The one margin miss is count(outval) 64x4 def at 60.9%
(+0.9pp over the 60% target, main 26.6%; deterministic exclusive
measurement) — the per-row cost of the same-key test below, accepted
rather than micro-optimized against proven-exact code.

Correctness fix after the first measurement (committed signed,
lane 94 r10, same file): the ledger-11 differential (9308 evals)
caught a real overcount — the established-direction loop bumped the
accumulator on same-key (tag 0) rows, overcounting sorted inputs with
adjacent duplicate derived keys (e.g. count(paid2) with N>=3 accepted
instead of rejecting). The same class affected sum. The loop now
branches on is_same first (same rows carry acc through unbumped) and
only then applies the forbidden-tag test; G and P2 tags are each bound
once with a UPLC let (the tag had been double-evaluated, +~30% mem).
Twins exact after the fix; ledger seeds 11+12, rev seed 2026, and fact
seeds 7+8 all 0 mismatches.

Open follow-ups (not lane-94 regressions): (1) the HEAD-only pluc
nesting limit on a 2-walk helper at -O1 (nesting 1071 vs 1024) is
walk/gate-dominated and backend-level — the same program shape needs
backend shallowing outside this lane; (2) the -O1 program-size
inflation (~1.6x mem vs default, systemic across old-path rows too)
is a backend inliner effect; (3) dead `is_sorted_*` code verified
removed (no references); in-tree cells cover the sort path (N-I S1-S5
in test_locked_count_distinct); value-correct literal-clause-head
acceptance is documented in the register (§5.3) and USAGE.
Lane 94 r12 N-M (review r11): the fallback multi-field blob encoding
(`blob_of_fields`, locked_fold.ml) is blake2b_256 of the
length-prefixed per-field concatenation. Stated as a cryptographic
assumption: distinct field tuples hash distinctly up to the 256-bit
collision resistance of blake2b_256 — a collision would undercount the
derived Count/Sum by one per colliding pair. The fast path (sorted
collect with adjacent dedup under the strict total order) and the
single-field shapes carry no such assumption.

### DEBT-FAM1-FINAL-OPTIMISATION-RUN: forward-twin fee pairs passing only by the ADDENDUM 7 tolerance (open, shared)

ADDENDUM 7 (2026-11-17): a forward twin passes the cap when, with
ledger-context off, its fee at default and -O1 is at most 2% above the
old program's fee (old = main's shipped artifact, ADDENDUM 6(1)) after
the measured ADDENDUM-5 decided-check allowance. Pairs passing only by
the tolerance get a GAPS row and are all listed here; a full
optimisation pass at the end of the campaign removes them.

Lane 94 r12 (review r11 N-K) entries — decided cause: the lane's
head-tuple dedup on derived Count/Sum (correctness: main walks count
every derivation / dedup by value instead of by head tuple, e.g.
CU-032 accepts with zero owner signers). Cause is a decided
correctness rule, not ledger-context class, so the rise is listed, not
blocking:

- 60-row derived growth table, count rows: HEAD fee 1.3-2.3x BASE fee
  on the 43 BASE-in-budget count rows (sums fall); largest
  count(outval) 64x4 at 2.34x. All 54 BASE-in-budget rows stay inside
  budget (r10 criterion met, one 60.9% margin miss). Review r11
  measured, author table reproduced cell-for-cell.
- CU-032 tracked corpus (2-of-3 multisig): 758 -> 1798 flat bytes at
  default (+1040 bytes, about +45,800 lovelace at 44/byte), 1741 ->
  3212 at -O1 (review r11 measured). Single-field head over a 28-byte
  key still carries the pair_up/merge_pairs/narrow_count sort
  machinery; the future size pass can reconsider single-field heads.

Lane 94 r22 (review r20 N2) entries — decided cause: the r19
ADDENDUM 13(2) `_` freshening (a `_` actual is a real variable, so a
`tx_output(_, A)`-shaped position now decodes and width-checks the
28-byte payment-key field: one extra `unBData`, one
`lengthOfByteString`, one `equalsInteger`; verdicts identical on all
13 reviewer contexts). Cause is a decided correctness rule, not the
ledger-context class, so the rise is listed, not blocking:

- `tx_output(_, A)` probe shapes (16 programs, 64 cells, none in the
  tracked corpus): fee +0.3..0.8% at default, +0.8..2.7% at -O1
  (review r20 measured: `T/l94-count/review-r20/logs/fee-echo.log`;
  corroborated on this tree — `q2_forward` compiles to exactly the
  review's HEAD sizes, 1014 flat bytes default / 2920 -O1). The
  tracked corpus is unaffected (only CU-214 moves, renumbering only).
  A future size pass can drop the key decode when the position is
  never read (e.g. keep `_` unfolded when the callee formal occurs
  exactly once and is unread by aggregates/negation, as the reviewer
  suggests).
## Name-case lane 69 (2026-11-11, branch family/name-case-20261111)

### DEBT-NAMECASE-R3-TYPE004-HOMONYM: validation type checker keys data names case-insensitively (open)

A MAP-OF binder `k` (bytestring) beside a WORKING-STORAGE item
`01 K PIC 9(3)` makes the exact-spelled `MOVE k TO WS-B` fail
`[TYPE004] MOVE: numeric source to alphanumeric destination` on HEAD
and on the pre-lane-69 base alike: the validation-phase type checker
resolves the binder read through its case-insensitive symbol table and
types it as the WS item. Under the user decision (2026-11-11, names
are case-sensitive) the exact spelling should read the binder. Probe:
`T/namecase/review-r2/probes4/map3_tc_homonym.pasted.cbl`
(`MOVE k TO WS-B` after `PERFORM VARYING k, v IN M`), refused
`23:38` on HEAD and `23:37` on the base. Pre-existing, not a
regression. The fix touches `src/validation` (linked by the Midnight
gate); follow-up work.

### DEBT-NAMECASE-R20-EXACT-LOCATED-FREEVAR: exact reads the flow does not carry lower as on main; main crashes become located (open)

An exact-spelled read of an undeclared `VARYING` counter that the
flow does not carry to the use — a straight-line caller after its
`PERFORM`, a `THRU` middle/end use, two loops, an unperformed
paragraph, a paragraph performed before an inline loop — lowers
exactly as on main (controller decision 2026-11-17, replacing the
r15/r18 out-of-flow `... does not reach this use` refusal and the
r19 dead-write skip, which tried to predict what main's optimizer
deletes). Rule: (1) a case-only reference — a spelling differing
from a reachable declaration or binder only by letter case —
always refuses located `CBL-84`, dead or not; (2) an exact spelling
is never refused by the name checker, so every exact-spelled
program main compiles keeps main's value (this fixes the r19
`R19-NOWS`-twin gap: no liveness test is needed); (3) where BASE
(`main` 50d59c95e) dies on such a program with unlocated
`[BE-CPS-WF] Free variable in CPS (compiler bug): NAME`, the same
failure is reported located, carrying the read's source location —
`NAME is read where no declaration or loop counter reaches it`
(`file:line:col`), same refusal class, better diagnostic. Location
rule (lane 69 r21, review r20 B3): the validator keeps the free
leaf's own span when the lowered term preserves it (the enclosing
span is one of the lowering-recorded operand spans of that name);
otherwise it carries the lowering's first recorded operand span for
the name — source reads first, then `SEARCH VARYING` references,
then writes (exact match; plumbing/desugared occurrences and empty
spans excluded). A read the lowering synthesizes carries the span
of the statement that emits it (e.g. an unbound accumulator-init
read is located at its `PERFORM`, as in
`T/namecase/review-r19/q1/y06-in-loop-ZZ-X.cbl` at 13:12, while the
`MAIN` read in `T/namecase/review-r17/aprobes/b3-undecl-before-loop.cbl`
keeps its own 12:24). The r19
`R19-NOWS` pin stands (`q3-thru-use-before-loop-nows.cbl` compiles
with value 0 on both: the THRU splice confines the paragraph's
write under a dead sequence binding; main's O1 substitution drops
it; pinned in `test/reg_CBL84_case_sensitive_names.ml`).
The write confinement itself (P's writes lost when S holds a
`VARYING` loop) is lane-86 area, not this lane. Probes:
`T/namecase/review-r17/probes-r17/q3-main-after-perform-nows.cbl`,
`q3-s-after-p-mainseq-nows.cbl`, `q3-s-before-p-mainseq-nows.cbl`,
`q3-two-loops-nows.cbl`, `q3-thru-use-after-nows.cbl`,
`q3-thru-use-in-range-end-nows.cbl`, `q3-thru-loop-middle-nows.cbl`,
`q3-loop-in-times-nows.cbl`,
`T/namecase/review-r17/aprobes/b3-dual-performed.cbl`,
`b3-undecl-before-loop.cbl`.

### DEBT-NAMECASE-R3-AFTER-LOOP-SCOPE: exact binder use after its loop keeps route-dependent behavior (open, lane-68 area)

The lowering drops loop binders at `END-PERFORM` on both routes, so an
exact-spelled binder use after its loop is dangling there: a live read
fails `[BE-CPS-WF] Free variable in CPS` (unlocated) on both routes,
while a dead read is eliminated before the check and the program
compiles on the pasted route. The apparent pasted-vs-shared difference
is dead-code-elimination timing, not a scope difference, and an exact
spelling is unaffected by the CBL-84 after-loop rule (lane 69 r3),
which only refuses case-variant references. A case-variant reference
after the loop is a located CBL-84 naming the binder on both routes —
including `MAP-OF` key/value binders (lane 69 r20 records the binder
introductions, so the post-loop case-only read refuses instead of
compiling silently or crashing; previously the MAP-OF claim was
false). Probes: `T/namecase/review-r2/probes4/map3_after_loop_exact.*`
and `pv3_undecl_after_exact.*`. For reads the flow does not carry
(straight-line callers, THRU middle/end uses), see
DEBT-NAMECASE-R20-EXACT-LOCATED-FREEVAR: exact spellings lower as on
main, and main crashes are reported located. Do not change here.

### DEBT-NAMECASE-R15-SHARED-UNREACHED: exact counter read without a reaching write refuses on the shared route (open, narrowed lane 86 r15, execution-order lane 86 r19)

Lane 86 r15 narrowed the shared-route keep (`keep_bound_unreached`,
`src/cps/transform_perform.ml`) to fire only where the merged tree
would otherwise give a wrong value, crash, or an unlocated error.
Lane 86 r19 states the rule that ships (code comment above
`keep_bound_unreached` is normative): rule (1) a loop-counter read
outside its own loop statement that execution cannot carry the
post-loop binding to — reached means reachable through the performs
graph from the loop statement onwards (statements after the loop in
its paragraph, later paragraphs of a called THRU range containing the
loop paragraph, paragraphs PERFORMed from MAIN or any performer after
the range call, and their callees), minus the loop paragraph's own
callees. Source order is never consulted: a reader paragraph
textually before the loop paragraph is reached when execution carries
the exit binding to it (cells `r19-x20*`, `r19-x06c`, `r19-x06d` in
`test/reg_CBL86b_pasted_loop_writes.ml`). A use preceding the loop in
its own paragraph (lane-69 c17/c26/c62), or in a paragraph the loop
paragraph performs (rk22/rv04, the R15 take r15b2/n3-*/rk05), still
refuses. Rule (2) a paste-bound name a nested performed paragraph
writes and reads itself — nested means performed by a single PERFORM
from a performed paragraph (subroutine re-entry, cells `r19-x08c`,
`r19-x08e` keep the decided refusal); range membership is fall-through,
not nesting, so a loop paragraph performed only by a THRU range
(`r19-x06c/x06d`) is not nested (outside uses match the candidate's
exact spelling; the span is lane 69's recorded read span). The r19
safety net (`res_tail` bare-marker splice in
`resolve_function_markers`): a shared splice whose paste ends with no
continuation for the caller rest (loop-ending paste, no terminal
unit, no return continuation, no nested marker) refuses located
`[CBL-84] <name> is read in the shared-route splice of paragraph
<para> ...` at the read (cells `r19-x27*`, `r19-x27c/d/e/f/g/i`)
instead of emitting the rest as a unit stub. Programs whose value
reaches now compile on both routes:
`b2-search-all-exact.cbl` compiles on default and budget-0 alike, and
the 40 review-r14 N1 cells give their PRE/COBOL value at b0. What
still refuses at budget-0 is the genuinely unreached plus the decided
rule-2 class plus the netted splices: `b2x-plain-read.cbl` keeps the
located refusal (`16:49 [BE-CPS-WF] QQ is read where no declaration
or loop counter reaches it`, lane 69 r20 wording) while the default
route compiles it. Binding that remainder needs codegen threading of
the implicit counter into the shared function
(parameters/results), which this round does not attempt.
Probes: `T/namecase/review-r14/probes/b2x-plain-read.cbl` (b0 refuses,
default compiles), `b2-search-all-exact.cbl` (both routes compile),
`b2-search-var-r12-qq.cbl` (mixed case refuses as intended).

Lane 86 r21 (review r19 B2) makes the safety net structural
(`splice_covers`, `src/cps/transform_perform.ml`; the r19
`has_transfer` existence test is deleted): a splice is exempt only if
every completion path of the pasted body carries the caller-rest hole
(a placed hole at every continuation-reachable terminal unit, a rebound
shared return continuation, a nested marker on every path, or a path
that provably never falls through); EXIT PERFORM / EXIT PERFORM CYCLE
transfers fall through to the join and never exempt by themselves; a
`TLetCont` needs every path through both sides. What ships: the nine
B2 pastes refuse located on the shared route at b0 and b0O1 with the
existing wording (`[CBL-84] K is read in the shared-route splice of
paragraph S, whose body ends with no continuation for the rest of the
program; the shared route cannot thread the caller rest past it.`,
exact cells `r21-b2-*` in
`test/reg_CBL86b_pasted_loop_writes.ml`): z02 21:52, z30 25:52, z31
21:52, z32 21:52, n10 22:31 (b0/b0O1 were `(con unit ())`), z04 21:15,
z13 22:17, z33 21:15, n14 21:15 (b0 was `(con unit ())`; b0O1 was lane
69's located `[BE-CPS-WF]` J-read refusal at 22:48/23:48/24:48).
def/O1/O0 keep the COBOL value on all nine (1313/11231123/12311231/
1312313123/1313/123123/123123/123123/123123). Recorded, no code change
(controller rulings on review r19 nonblocking items): N1 — the wider
x27-like class refuses located `[CBL-84]` at b0/b0O1 where main gives
the value, accepted under the r19 x27 ruling (a located refusal on the
debug budget route, never a wrong value): z05, z06, z07, z10, z11, z17,
z18, z20, n06 (def values 12371237/71237123/111111/123123/123123/
123123123123/3333/12331233/12371237) and s15, s16, s18 (def values
33/33/333). N2 — y02, y02b, y02c, y15, z19 stay in the decided rule-2
class (located `[BE-CPS-WF]` refusal, unchanged since r17); the y02b
(21:35) / z19 (19:52) span difference (read span instead of loop
header) is recorded, not fixed.

### DEBT-NAMECASE-R15-TAKE-TEXT-PREEMPTION: r11 take guard's [CBL-84] text pre-empts lane 69's [BE-CPS-WF] text on loop-take refusals (open, diagnostics tier, recorded lane 86 r19 for review r15 N4)

On 8 decision cells (`q1_c7_i{TAU,TAV}{1,3}_{cyc,pcyc}`) and the
review-r15 probes rk03/rk04/rk14/rk17/rv03, the shared route refuses
with the unchanged r11 take guard (`13:12: [CBL-84] QQ does not reach
this shared-route loop take; ...`, naming the loop-take accumulator
QQ) where main refuses lane 69's `[BE-CPS-WF] K is read where no
declaration or loop counter reaches it` at the read span. Both
located, same accept/reject outcome; the guard fires first because the
narrowed keep no longer pre-empts it. Diagnostics tier only: no value,
verdict, or span-class change. Recorded here per the controller relay
for review r15 N4 (lane 86 r19); the r19 safety net adds a second
[CBL-84] refusal text for splice-no-continuation shapes (cells
`r19-x27*`), which likewise pre-empts lane 69's text on those shapes
by construction (the net fires during resolution, before the
validator).

### DEBT-NAMECASE-R15-CALL-NOTHING: undeclared CALL target crashes unlocated (closed lane 69 r16)

`CALL nothing` (undeclared, any case) died with
`[BE-CPS-WF] Free variable in CPS (compiler bug): nothing` on BASE
and HEAD alike. Lane 69 r16 refuses the `CallIdentifier` arm's
`R_unknown` target located at the CALL operand
(`src/cps/transform.ml`, `Invalid CALL usage: Unknown function: ...`,
same contract as the static L13 path); cells
`call-nothing-{lower,upper,mixed,using}[-b0]` in
`test/reg_CBL84_case_sensitive_names.ml`. Probe:
`T/namecase/review-r14/probes/c6-undeclared-lower.cbl`.

## Paid-sum lane 97 r2 (2026-11-14, branch family/paid-sum-equal-20261114)

### DEBT-L97-MATCHES-NAME: the stable "matches" language-row source-map name is gone (open)

**OPEN (recorded lane 97 r2, review r1 item 11 + R2).** The old
`"matches"` named mapping did not name the filter output: it named the
byte-identity dedup walk's list parameter, renamed to the language row by
`label_source_loop` (`src/karda/array_live_impl.ml:31-77`). Lane 97
removed the dedup walk, so no lambda binder at the matches row qualifies
for the rename and the Karda FC01 live v3 source map carries no stable
language-row name there (the filter output remains mapped under the
generated `paid_filter_matches`, so coordinates are not lost — and the
absence is pinned by
`test_repeated_use_order_o0_o1_o2_o3`). Follow-up (production-code
change, out of lane 97 scope per the work order): extend
`label_source_loop` to continuation-parameter filter bindings, or give
the filter continuation parameter a lambda binder, to restore a stable
language-row name at the matches site.

### DEBT-L97-FC01-GRANULARITY: Karda fc01 tooling granularity downgraded to named-residual-sites (open)

**OPEN (recorded lane 97 r2, review r1 item 8).** Losing the only
language-row stable name above moved the Karda FC01 flagship tooling
granularity from `named-language` (name_count 228) to
`named-residual-sites` (214) on the `-O 1` plan. The re-pinned
`test_tooling_cli` granularity pin records the downgrade, not an
improvement. Closes with DEBT-L97-MATCHES-NAME: restoring a stable
language-row name at the matches site restores the granularity.

## FAM-1 final optimisation run (2026-11-17, CLOSED r10b ITEM 2;
  verified r11 with the pinned pluc)

The FAM-1 cost cap carries the ADDENDUM 7 2% fee tolerance: a twin
passes iff, with ledger-context off, `twin_off_fee <= (old_fee +
decided-check allowance) * 1.02` at default and -O1 (evidence
`T/l90-karda/r10/tol_table_r10.md`, refreshed
`T/l90-karda/r11/q4_pairs.json`).
**CLOSED (lane 90 r10b ITEM 2, 2026-11-17).** The d2-gated exact
small-count fuse closed every remaining default gap; the refreshed
`tols` show 15/15 contracts PASS with every default row STRICT
(FC05-port -2.16%/-1.58%, FC06-port -1.23%/-0.60%). No remaining size
work.
**Lane 90 r11 correction (2026-11-18).** Measured with the pinned pluc,
there are NO tolerance-only pairs on this tree — the r10b
"Tolerance-only rows remaining (allowance-assisted o1)" line is
superseded, not kept: FC05-port o1 and FC06-port o1 pass on the
decided-check allowance alone (margins vs old + allowance: FC05-port
claim -7.25%, cancel -5.79%; FC06-port claim -9.09%, refund -8.95%).
Without the allowance FC05-port o1 cancel would fail at +2.72% > 2%,
so its pass rests on the per-mutant decided rows. The row stays CLOSED.
Historical
pre-close snapshot: the tolerance-only rows at opening were FC06-port
o1 claim +967.9 (+1.70%, -19 B), FC06-port o1 refund +889.1 (+1.51%,
-19 B), FC06-refund o1 +362.4 (+0.81%, +11 B); the post-tolerance OVER
set then was FC02-default, FC05-claim both, FC05-port all 4,
FC06-port/refund default, vector o1 — all closed by the exact fuse
(default rows) and the single-needle/paid_to fuses. ITEM 3 retirement
criterion met (every pair passes both levels with ledger-context
off); the switch itself stays OFF per the ADDENDUM 7 process (the
flip lands as its own small change).
**Lane 90 r14 B1 (2026-11-21).** Measured with the pinned pluc
(`T/l90-karda/r14/q4_pairs.r14.json`): still NO tolerance-only pairs
— FC05-port o1 (claim +0.07%, cancel +2.28%) and FC06-port o1 (claim
+1.16%, refund +0.95%) pass on the decided-check allowance alone
(margins -7.60% / -6.20% / -9.58% / -9.45%, unchanged from r13). The
B1 denotation-key fix moved FC04-port mint_one DOWN (lock 545->537 B
default / 1245->1232 B -O1; off fees -21.75% / -39.86% vs old, strict
pass); every other pair byte- and fee-identical. The row stays
CLOSED.
**Lane 90 r15 B2 (2026-11-21, review r15 N1).** The B2 alias-capture fix
freshens every binder a stored expression can mention (SBind, lambda
parameter, dispatch arm field) to a unique `$bN` internal at check time
and rewrites every later reference to it, so a stored lexpr is closed
under later rebinding and substitutes anywhere. Measured with the
pinned pluc: 436/436 tracked Karda cells byte- and status-identical to
r14 (no tracked program hits the B2 class); the 33-program battery
shows 0 HEAD-wrong rows, the 72 R14-vs-HEAD flips exactly the B2-class
rows where R14 was wrong. The row stays CLOSED.
**Lane 90 r26 ADDENDUM 12(5)(6) ruling (2026-11-23, initial release).**
The FAM-1 cost cap and twin-parity rows above are NO LONGER release or
retirement gates: the fee cap against the older route is not a gate
(ADDENDUM 12(5)) and no twin is required before release (ADDENDUM
12(6)). Cost moves to its own measure-first optimisation track; the
rows stay as optimisation-track evidence (not deleted). The r26
battery re-proves the verdict layer (218 tracked .karda x
default/`-O 1`, 0 mismatches vs BASE f000687ab); the twin rows
themselves are untouched.
**Lane 99 r15 AdaBasic paid -O1 (2026-11-22, tolerance-only).**
Measured with the pinned pluc (review r14 Q3,
`T/l99-adabasic/r14/review-20261122-195952/cost/`): AdaBasic paid -O1
passes ONLY by the tolerance — fee 51713.26 vs 50823.86 old+allowance
(+889.40 lovelace, +1.74996%), +7 Flat bytes after the 207-byte D2
allowance (OLD 769 B -> HEAD 983 B; allowance-assisted cap 51840.34
passes by 127.08; zero-allowance cap 40826.81 fails). GAPS row:
`lode/GAPS.md` 2026-11-22 AdaBasic lane 99 r15 (nine-guard D2 breakdown
there). Every other AdaBasic twin row passes with zero allowance.
Closes when the final optimisation run shrinks paid -O1 below the cap
(or the review accepts the residue).
**Lane 99 r19 ADDENDUM 12(5)(6) ruling (2026-11-23).** The fee cap is
no longer a release or retirement gate; the r17 twin residues join this
optimisation track (verdicts all match, no allowance covers them):
deadline twin -O1 +15.3%, redeemer-msg twin +35.9% default / +52.2%
-O1, plus the paid -O1 +1.74996% above. GAPS row: `lode/GAPS.md`
2026-11-23 AdaBasic lane 99 r19.
### DEBT-L91-MINT-WIDTH: locked mint walk kind-checks but does not width-check currency-symbol keys (open)

**OPEN (recorded lane 91 r7, review r1 N5).** `lower_mints_exactly_one`
(`src/cardalog/locked_lower_common.ml`) unwraps each mint entry key
with bare `PUnBData` and compares it to the policy, but never applies
the declared 28-byte width the way the signatory-element walk does
(`decode_to` + `with_width` via `list_element_width`: every element
checked, no short-circuit). Verdict-neutral in practice while the
compared policy is ledger-bound (28 bytes: a non-28-byte mint key can
never equal it, so the comparison already fails closed), and the
39-vector FC04 battery shows identical old-vs-twin verdicts (r8:
twin ON-vs-OFF identical except the three documented checks-OFF
disclosure rows; old row verified via the residual `--source`
profile: 360 B, mint_one accept, zero/two/no-input reject/check).
The fix is small in code (wrap the key with the 28-length assertion)
but grows FC04 bytes against an already-missed default cap for no
verdict gain, so it is deferred (r2 N7: the -O1 cap holds since the
r7 ITEM 1(a) patch, 639 < 651; the gap itself is real). Close by
adding the width assertion if a verdict case ever requires it.

## CABOL corpus lane 86 r3 (2026-11-30, branch family/cabol-corpus-ledger)

### DEBT-L86-R3-OWN-INPUT: recorded contexts omit the script's own input (r2 review finding; fixed in batteries, execution pending)

**RECORDED (r2 review, 2026-11-29).** Sixteen spending units' sources
locate their own input (`find_input` / `resolve_spent_utxo` /
`ownHash`), so the recorded input-free contexts are not
source-accepting. Fixed in `scripts/cabol_corpus_batteries.py`: the 18
ACCEPT/ACCEPT rows of the 15 FAITHFUL/PARTIAL units in
`OWN_INPUT_UNITS` now resolve TXID_A#0 (CU-039 via its pre-existing
`_CU039_IN`; CU-035 stays excluded — its source takes the None-branch
escape on input-free contexts), pinned by checker rule CABOL-CR-014
plus the module import self-check and bite tests. Closes when the
batteries are re-executed at both levels with zero mismatches (Task 2).

### DEBT-L86-R3-CU-225: Resolve leg recorded gap (r2 review finding; r3 PARTIAL reversed by r4; own-input policy fixed by r5)

**RECORDED GAP (r5, 2026-12-01; supersedes the r3 Task-2 PARTIAL and the r4 context).**
The r3 PARTIAL rested on a misdiagnosis and is reversed. The r3
`resolve` context (own input at a pubkey address carrying ADA only,
treasury holding ADA only) is rejected by the Hydrozoa source on two
of r2's three legs: the own input must carry exactly one non-ADA
asset (source 553-554 `onlyNonAdaAsset`) and the treasury must hold
the CIP-67 head beacon (source 558-572 `ResolveTreasurySpent`) — so
`expect_original = ACCEPT` was never supported. The r4 battery fixed the
shape (one-asset own input, beacon treasury) but kept the own input's token
under POLICY_P 70x28 while the treasury beacon/datum headMp use _CU225_HEADMP
68x28; the source reads headMp off the own input's token policy, so that r4
context still fails `ResolveTreasurySpent` and `expect_original = ACCEPT` stayed
unsupported (r4 review Blocker 1). R5 puts the own input under _CU225_HEADMP so the
context is genuinely source-accepting (onlyNonAdaAsset + matching headMp). No
source-accepting context can still pass the shipped artifact: its Resolve
arm compares the treasury datum headMp to the unresolved
WS-HEAD-POLICY empty placeholder, which a real 28-byte headMp never
equals, so every source-accepting Resolve rejects as-shipped while
only placeholder-keyed contexts (which the source rejects) ACCEPT.
The r2 REJECT was a placeholder address collision (own input placed
at `script_address(b"")`, colliding with the unresolved treasury
placeholder count), not a semantic result. `resolve` stays an
ACCEPT/REJECT gap row on the corrected source-shaped context (real 28-byte
headMp, one-asset own input under _CU225_HEADMP, beacon-carrying treasury), class
RECORDED GAP via the generator, with the net-acceptance bullet in
`LIMITATIONS.md` corrected. Lesson: an artifact ACCEPT proves source
fidelity only on a source-accepting context — placeholder-keyed
ACCEPTs prove nothing. Non-blocking caveat (disclosed in LIMITATIONS.md): if
WS-HEAD-POLICY were populated post-placeholder, the shipped Resolve arm does not
re-check the own-input token policy vs the treasury headMp (source 584
ResolveTreasuryVoteMatch), so it would ACCEPT headMp-mismatched contexts the source
rejects; as shipped it fails closed.

### DEBT-L86-R3-CAP-PROBES: capability probes are static-only (recorded 2026-11-30; made genuine in r4; made honest in r5)

**GENUINE (r5, 2026-12-01; supersedes the r4 form).** The 11 CAP-*
negative probes (`scripts/cabol_cap_probes/`, pinned by checker rule
CABOL-CR-013 per lang-lane-common rule 19) were vacuous in r3 (bare
`PROCEDURE DIVISION`, refused before any construct parsed) and still
vacuous in r4: all 11 used invented COBOL verbs (SCAN-REFERENCE-INPUTS,
TOTAL AS VALUE-PAID-TO, PROBE VALUE QUANTITY-OF, etc.) refused at
Syntax error regardless of capability, so none could falsify its gap
claim — and three gap notes claiming "no spelling on the locked surface"
were false (CALL "value-paid-to-pubkey",
CALL "sum-reference-input-value-of-asset" and CALL "value-of-input-asset"
compile with exit 0; CU-138 already uses value-paid-to-pubkey). R5 fixes
this honestly against the `src/cps/transform.ml` builtin dispatch table:
9 probes are rewritten as minimal well-formed programs whose single
capability-targeted construct is a valid CABOL CALL "<missing-builtin>"
spelling, so compilation reaches builtin resolution and fails with
"Invalid CALL usage: Unknown function" at the CALL line (would pass if the
builtin shipped): CAP-01 CALL "value-of-nth-reference-input-asset", CAP-03
CALL "read-output-datum", CAP-04 CALL "read-attested-datum-field-int",
CAP-05 CALL "count-tx-votes", CAP-06 CALL "address-equals", CAP-07
CALL "value-paid-to-script", CAP-08 CALL "value-paid-to-address", CAP-09
CALL "value-of-reference-input-asset", CAP-11
CALL "token-name-of-nth-input-asset" (verified: `cabol.exe compile` exits 1
on each with the Unknown-function diagnostic at the CALL line, never a
Syntax error; per-probe diagnostics in
`.controller/muse/cabol-corpus-r5/task1_commit.md`). Gap notes for all 11
are narrowed honestly (existing builtins disclosed, actually-missing sibling
named). Two syntax-level gaps with no CALL spelling carry explicit structured
waivers in `B.CAP_WAIVERS` instead of probe programs: CAP-02 (request walk,
list-traversal control-flow) and CAP-10 (list-of-records, record-type plus
traversal); their LIMITATIONS.md bullets and battery notes cite the waivers.
Bite tests enforce the form durably (well-formed header, CALL of the pinned
missing builtin in the body, Unknown-function at the CALL line, no Syntax
error; waivers exactly CAP-02/CAP-10 with no probe files). Compile-negativity
as a make-gated check is still open — no make target runs the probes through
the release CLI. Closes when a probe-compile gate exists.

**REVISED (r6, 2026-12-01; supersedes the r5 probe bindings for CAP-06/07/08
and narrows CAP-01/05).** The r5 review proved three probe notes false
against the `src/cps/transform.ml` dispatch table (paid-to-address and
whole-address builtins shipped since June 2026), and r6 acts on all three:
- F1/CAP-08: CALL "count-tx-outputs-at-address-with-lovelace-at-least"
  renders the CU-234 Buy paid check exactly (per-output lovelace bucket
  plus whole-address equality; verified on the buy-shaped battery row,
  plus underpaid/wrong-address/exact-price/split-payment cases at default
  and -O1 — r7 correction, review-r6 N1: those discrimination cases come
  from the review-r5/r6 senior-review scratch evaluation at value level
  (review-r6 §F1: paid 3000 ACCEPT, exact price 1000 ACCEPT, underpaid
  999 REJECT, split 600+600 REJECT, wrong pkh REJECT, stake-mismatched
  seller pkh REJECT, second own-script input ACCEPT), not from battery
  rows). The buy-shaped row carries the single own input and is wire, so
  the buy battery row closes (CU-234 stays PARTIAL via the recorded
  buy-double-spend guard gap). The r5 "paid-to-address builtin
  missing" claim is retracted; CAP-08 now binds the residual
  buy-double-spend gap (check_single_utxo_spent: resolving the spending
  purpose's TxOutRef to the own input's address has no spelling; the
  at-script/at-address counts key by other names) with genuinely-missing
  CALL "count-tx-inputs-at-own-address". (r7: Buy fails closed again per
  review-r6 B1 option A — see the r7 note below.)
- F2/CAP-07: CU-139 pays a pubkey, so the r5 "value-paid-to-script"
  story is retracted; CAP-07 now targets the real gap — the multi-asset
  geq against the datum Value — with genuinely-missing CALL "value-geq".
  The CU-139 battery datum is fixed to honest empty Values, so the
  redeem-fail-closed ACCEPT expectation is genuinely source-shaped.
- F3/CAP-06: CALL "data-equals" compares whole Data (hence whole
  addresses) and compiles, so the r5 "only script-credential-equals
  exists" claim is retracted; CU-094's true gap is the
  validator-parameter fee leg plus own-input resolution, which has no
  single CALL spelling — CAP-06 moves from probe to waiver (waivers now
  exactly CAP-02/CAP-06/CAP-10; the CAP-06 probe file is removed).
  (r7 correction, review-r6 B2: both halves of the waiver reason are
  false — validator parameters spell via CBL-41 SCRIPT-PARAMETERS, and
  the own-input need has a CALL spelling — so CAP-06 is a probe again;
  see the r7 note below.)
- Smaller notes: CAP-01 and CAP-05 notes now state that shipping the nth
  reference-input scan / the votes census alone would NOT close the
  CU-014 revoke arm / CU-214 claim (credential/token/datum/seed legs and
  voter/action binding stay unexpressed).

**REVISED (r7, 2026-12-01; acts on review-r6 VERDICT: REVISE at `bc3bd0d62`,
`claude#opus`).** Two blockers fixed, one evidence citation corrected:
- B1: CU-234 Buy is fail-closed again (review-r6 option A, no
  user-decision exception). The Buy leg is REJECT BECAUSE
  "SINGLE-UTXO GUARD NOT EXPRESSIBLE", keyed to the inexpressible
  check_single_utxo_spent guard under CBL-28 rung (b) — not to the paid
  check. The banner keeps the r6 retraction (check_paid IS expressible
  via shipped CALL
  "count-tx-outputs-at-address-with-lovelace-at-least") and no longer
  cites CBL-28(b) for below-floor payments (those reject by the
  source's own check). Battery: buy-shaped returns to a gap row
  (ACCEPT/REJECT, strictly stronger) bound by probe CAP-08;
  buy-double-spend becomes an exact REJECT row (REJECT/REJECT, both
  sides reject). Weaker-than-source rows drop back from 14 to 12.
  CU-234 stays PARTIAL (unlist-shaped ACCEPT/ACCEPT preserved).
- B2: CAP-06 is a real CALL probe again. New
  `scripts/cabol_cap_probes/CAP-06-proceeds-fee-check.cabol` probes the
  missing own-input capability via CALL "count-tx-inputs-at-own-address"
  (same genuinely-missing builtin as CAP-08: the residual own-input
  gap is one gap with two unit bindings). CAP-06 is removed from
  `B.CAP_WAIVERS` (waivers back to exactly CAP-02/CAP-10; bite test
  updated) and binds CU-094 buy-dropped. CU-094 artifact, LIMITATIONS
  and battery notes now state that validator parameters ARE expressible
  via the CBL-41 SCRIPT-PARAMETERS SECTION (`--params`) and stay
  unrendered ONLY because their sole consumer (the fee leg) sits inside
  the fail-closed Buy path blocked by the own-input gap; the pre-CBL-41
  "not declared anywhere (CBL-30(3) deviation)" line is corrected.
- N1: the paid-check discrimination cases (paid 3000 / exact price 1000
  ACCEPT; underpaid 999 / split 600+600 / wrong pkh / stake-mismatched
  seller pkh REJECT; second own-script input ACCEPT) are attributed to
  the review-r5/r6 senior-review scratch evaluation at value level
  (review-r6 §F1), cited verbatim in the CU-234 banner and LIMITATIONS
  — never battery rows. As-shipped r7 Buy rejects everything, so the
  rendering stays unwired behind the fail-closed guard.

Backlog (review-r6 N2/N3/N4 — recorded here, semantics untouched):
- N2: CU-105 (`LIMITATIONS.md:22`, `.cabol:67,143`), CU-047
  (`LIMITATIONS.md:25`, `.cabol:63`) and CU-048
  (`LIMITATIONS.md:9,97`, `.cabol:86`) still state "no whole-address
  equality" or "no value-map/lovelace introspection" for legs they fail
  closed — contradicted inside the same ledger since r6 retracted that
  claim for CU-094/CU-234. Their fail-closed postures may well be right
  (CU-105 for the B1 reason); the stated reasons need reconciliation.
- N3: `own_input()` puts the spending input at `ledger_address(K_VAULT)`
  (a PubKey credential); a real spending context's own input sits at a
  script address. Source verdicts for hebi are unaffected (whole-address
  comparison), but any `own-script-*` rendering evaluated on these rows
  would see a pubkey credential. Fix the fixture before relying on
  own-script-hash paths.
- N4: possible compiler issue (undiagnosed, for the compiler owner):
  scratch `CU-234-dbg.cabol` declaring `01 WS-OWN-HASH PIC X(28)` (also
  tried `X(56)`) and CALLing "own-script-hash" then
  "count-tx-inputs-at-script" counted 0 on a context whose own input
  sits at the script credential — every single-input Buy and Unlist
  rejected, and the `> 1`-only variant accepted. Do not rely on the
  credential-level guard route until this is diagnosed.
- Carry-over: no make target runs the CAP probe compile gate; CR-014
  own-input credential item still open.
+**REVISED (r8 c5b1e43ee, 2026-12-01; review-r7 ACCEPT discharged, comment-only).** C1 CAP-08 header battery buy-double-spend → buy-shaped; C2 CU-094 LIMITATIONS.md:29 CBL-41 prose; verdicts/semantics unchanged.

## PasCard lane 88 r11 (2026-11-18, branch family/pascard-fam1-20261113)

### DEBT-L88-FINAL-OPT: FAM-1 final optimisation run (open)

**OPEN (recorded lane 88 r11).** The ADDENDUM 7 fee classification leaves
6 tolerance pairs and 8 fail pairs, all at -O1, all in one systematic
residue class: the datum-stage decode walk unrolls ~+28-32 witness bytes
(+160 for the twin-1 OutputDatum walk; +531/+528 for the CU-117/vault
corpus programs). Verdicts and cpu/mem caps are unaffected (all agree/hold
strictly). Closes when the final optimisation run shrinks each item below
the cap (or the review accepts the residue): twin15b-dyn-{mul,div,mod}-O1,
twin15b-leg-{pays,paid,spends}-O1 (tolerance); twin1-O1, twin9-datum-O1,
twin14-upper-{strict,nonstrict}-O1, twin15b-leg-{exact,mints}-O1,
CU-117-O1, vault-O1 (fail). Evidence: `T/l88-pascard/r11/fee_r11.tsv`,
`T/l88-pascard/r11/stop_r11.tsv`; GAPS rows in `lode/GAPS.md` (2026-11-18
lane 88 r11 section). RULING (ADDENDUM 12(5)(6), user decision
2026-11-23, recorded lane 88 r22): cost is its own measure-first
optimisation track, NOT a release or retirement gate — this item no
longer blocks the FAM-1 retirement; it closes when a dedicated
optimisation lane shrinks each item (or review accepts the residue).

## PasCard lane 88 r22 (2026-11-23, branch family/pascard-fam1-20261113)

### DEBT-L88-R22-DEL: older-route cluster deletion (done)

**DONE (recorded lane 88 r22).** Commit `608edcfb2` deletes the
older-route product cluster: `src/pascard` loses `canonical_v2.{ml,mli}`,
`surface_bridge.{ml,mli}`, `surface_resolve.{ml,mli}`,
`recovery_vault.{ml,mli}`, `v2_teaching.{ml,mli}` plus the
`v2_teaching` example client (`examples/pascard/` no longer ships
`v2_teaching_validity_datum_client.ml`); zero live product users remain
(in-tree references are comments). Flagship-envelope Fc01/Fc03 canonical
measurement replaced by `Error "native artifact retired"`; dead
`residual_route` removed (`.ml` + `.mli`). Kept and verified live:
`surface_ast`/`pascore` (locked route reaches them through
`validity_upper`, called from `ep_lower`), product entry points,
`v2_teaching_core` + `datum_bound_core` as loose sealed-regression files.
Lane 88 r26 removed the retired host-IR surface from the installed library
itself (Menhir chain, Ast/Lower, Pretty, host eval/codec, Bound_coll,
Assign, Script_record, Datum_bound — the "Lower.Script_record plans
reachable from locked `product_compile`" claim was false: only the retired
dispatch reached them); the retired units live on in the test-only
`pascard_legacy_regression` library, which is not installed.
`surface_bridge`/`surface_resolve` vendored byte-identical into
`test/pascard/legacy_regression` (sealed FC05 snapshot only; the product
no longer ships them). Evidence: 430-cell BASE-vs-HEAD sweep — 336
locked artifact cells byte-identical, 92 refuse-to-`[PASC-SURFACE-RETIRED]`
transitions (94 refuse→refuse total); 47/47 rewritten-CU `pluc` cells;
94/94 OUnit suites green post-deletion
(`T/l88-pascard/r22/matrix-{base,head}.tsv`, `corpus5-cells.log`,
`suite-postdel-force.log`). Gap rows for the retired-only capabilities
in `lode/GAPS.md` (2026-11-23 lane 88 r22 section); ADDENDUM 12(5)(6)
ruling referenced there, not duplicated. Closes the DEBT-L88-FINAL-OPT
retirement half: retirement is shipped, so the fee-classification item
above stands as a pure measure-first optimisation track.

## CardaLog lane 94 r25 (2026-11-24, branch family/cardalog-count-20261114)

### DEBT-L94-R25-PLAN: no locked `plan` route (open)

**OPEN (recorded lane 94 r25; GAPS row GEN-9:2).** `cardalog plan` is not
a locked command: locked modules refuse it with `CLOG-LOCKED-ROUTE`.
General planning from a `.clog` policy is unavailable until a locked
plan route lands. Close by adding the locked plan entry (or an explicit
decision that planning stays off the locked surface) and re-pointing the
GEN-9:2 cell.

### DEBT-L94-R25-BARE-REDEEMER: no locked bare-bytes redeemer relation (removed false)

**REMOVED (recorded lane 94 r25; removed lane 94 r27 B4).** The WO-K:8
premise was false: `redeemer_as_bytes/2` is the locked bare-bytes
redeemer spelling. No relation needs landing; the K-04 leg-order cell
runs on the locked FC02 port in both orders.

### DEBT-L94-R25-SMAP-ORIGIN: narrowing source-map attribution has no locked twin (open)

**OPEN (recorded lane 94 r25; GAPS row B05:8+11).** Shared-`Ctx`-decode
origin attribution survives only through the kept `Surface.compile` test
helper, which the CLI must not reach. Close by re-establishing the B05:8
and B05:11 pins against a locked module on `cardalog compile --map` if a
locked validator ever needs shared-decode attribution in its `.uplc.map`.

### DEBT-L94-R25-O1-SPELL: `-O1` single-dash spelling retired with the older CLI (fixed lane 94 r26)

**FIXED (lane 94 r26, commit `909b6c9aa`).** The r25 finding stood for
one round: none of the four hand-rolled CLIs accepted bare `-O1`
(only CABOL's `Arg` did). `extract_optimization_flags`
(`src/backend/backend_config.ml`) now accepts attached `-O0`/`-O1`/
`-O2`/`-O3` (CABOL Arg parity), placed head-driven so `-o -O1` and
`-- -O1` keep their old meanings; `-O4` still fails closed. Shared
argv-only change: no codegen touched, all five languages'
artifacts byte-identical (271-source sweep 542 cells 0 moves;
12256-row ledgershape sweep 0 mismatches). Pinned in-tree in
`test/cardalog/test_tooling_cli.ml` (`attached -O spelling`: each
attached spelling byte-identical to its split twin, `-O4` unknown
flag, bare `-O` exit 2).
