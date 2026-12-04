# R12 — Per-call name supply (kill process-global counters)

**Status:** design only. Do **not** implement from this doc; it awaits review.
**Scope:** `src/backend/compile.ml`, `src/cps/transform_utils.{mli,ml}`,
`src/uplc/uplc_ast.{mli,ml}`, `src/uplc/span_tree_enhanced.{mli,ml}`,
and the three duplicated `reset_all_counters`/`reset_per_call_state`
copies in `cabol.ml`, `batch_compile.ml`, `lsp/compile_helper.ml`.
**Prompt:** `PROMPT-R12-name-supply.md`.

## 0. Problem statement

`Cabol_backend.Compile.compile_from_cps` opens with
`reset_per_call_state ()` (`compile.ml:235`), which zeroes **three
process-global counters + two global hashtables** owned by three
different modules (`compile.ml:21-24`):

```ocaml
let reset_per_call_state () =
  Transform_utils.reset_var_counter ();        (* cps layer *)
  Cabol_uplc.Span_tree_enhanced.reset_span_counter (); (* uplc layer *)
  Cabol_uplc.Uplc_ast.reset_names ()           (* uplc layer *)
```

Because the state is process-global, two interleaved
`compile_from_cps` calls (LSP recompiling two buffers, batch mode if it
ever goes parallel, or any future `Domain`-based driver) **race**:

- `Uplc_ast.name_counter` (`uplc_ast.ml:213`) — both calls mint
  `Name (prefix, n)` from the same pool; interleaving produces
  non-deterministic uniques and, worse, **colliding uniques** →
  `Name ("v", 7)` in two terms that alpha-renaming / DeBruijn
  conversion treat as the same binding.
- `Span_tree_enhanced.span_counter` (`span_tree_enhanced.ml:48`) —
  colliding span IDs corrupt the sourcemap v3 emission
  (`Span_final_complete.generate_complete` → `enhanced_to_source_map`).
- `Transform_utils.var_counter` + side tables — see §1; these are
  actually a frontend concern the backend reaches into.

The reset-at-entry pattern also forces the current
**snapshot-before-clear** dance (§1 "Symptom"), and it silently couples
the backend to CPS-layer internals — a layering violation flagged as
design debt.

**Invariant the redesign must preserve:** every backend contract — the
**BE-006** outcome invariant (`artifacts = None` iff ≥1 `Error`;
`PROGRAMME-PLAN.md:40`) and the **BE-E010** `TSelect`-under-`No_fields`
rejection (`compile.ml:35`, `admit_field_strategy`) — must hold bit-for
-bit under interleaved compiles. Determinism of a *single* call must be
unchanged; the change only adds isolation *between* calls.

## 1. Current mutation sites

### 1a. Global state declarations

| # | Module | Location | State | Kind | Lives during |
|---|--------|----------|-------|------|--------------|
| 1 | `Cabol_cps.Transform_utils` | `transform_utils.ml:10` | `var_counter : int ref` | counter | AST→CPS (Phase 1) |
| 2 | `Cabol_cps.Transform_utils` | `transform_utils.ml:17` | `current_stmt_loc : loc option ref` | ambient | AST→CPS (Phase 1) |
| 3 | `Cabol_cps.Transform_utils` | `transform_utils.ml:24-25` | `fresh_var_locs : (string, loc) Hashtbl.t` | side table | AST→CPS (Phase 1); **read** by sourcemap (frontend snapshot) |
| 4 | `Cabol_cps.Transform_utils` | `transform_utils.ml:34` | `data_bound_names : (string, unit) Hashtbl.t` | side table | AST→CPS (Phase 1); produced & consumed within Phase 1 only |
| 5 | `Cabol_uplc.Uplc_ast` | `uplc_ast.ml:213` | `name_counter : int ref` | counter | **CPS→UPLC (Phase 2, inside `compile_from_cps`)** |
| 6 | `Cabol_uplc.Span_tree_enhanced` | `span_tree_enhanced.ml:48` | `span_counter : int ref` | counter | **CPS→UPLC (Phase 2, inside `compile_from_cps`)** |

Sites #1–#4 are **frontend (Phase 1)** state, populated by
`Transform.transform_program` (`transform.ml:5382` resets on entry; mint
via `fresh_var`/`fresh_cont`/`mark_data_bound`). Sites #5–#6 are the
only state the **backend (Phase 2)** itself mutates during
`compile_from_cps` (UPLC codegen mints `Name (prefix, n)`;
sourcemap mints span IDs).

**Cross-check (grep-verified 2026-08-06):** no `src/uplc/` code calls
`Transform_utils.fresh_var` — the lone reference
(`span_final_complete.ml:114`) is a doc comment. So the backend does
**not** need Phase-1 state to do its work; it only *clears* it as
defensive housekeeping.

### 1b. Reset entry points (four duplicated copies of the same trio)

| Module | Function | Location | Resets |
|--------|----------|----------|--------|
| `Cabol_backend.Compile` | `reset_per_call_state` | `compile.ml:21-24` | #1–#6 (all) |
| `Cabol.batch_compile` | `reset_all_counters` | `batch_compile.ml:7-10` | #1–#6 (all) |
| `Cabol` | `reset_all_counters` | `cabol.ml:207-210` | #1–#6 (all) |
| `Cabol_lsp.Compile_helper` | *(inline, unnamed)* | `compile_helper.ml:753-755` | #1–#6 (all) |
| `Cabol_cps.Transform` | *(entry of `transform_program`)* | `transform.ml:5382` | #1–#4 only (Phase-1 self-reset) |

`compile_from_cps` calls the first one at `compile.ml:235`. `transform_program`
calls its own Phase-1-only reset at `transform.ml:5382`.

### 1c. Symptom: snapshot-before-clear dance

Because `compile_from_cps` clears `fresh_var_locs` (site #3), every
frontend adapter must snapshot the loc tables *after* `transform_program`
and *before* `compile_from_cps`:

- `cabol.ml:219-243` — comment: *"Snapshot … before `compile_from_cps`
  (which clears `fresh_var_locs`)"*; folds `Transform_utils.fresh_var_locs`
  into `Backend_input.source_map_locs`.
- `batch_compile.ml:68-85` — same pattern, same comment thread.
- `lsp/compile_helper.ml:752-776` — same pattern, comment:
  *"Snapshot before `compile_from_cps` clears `fresh_var_locs`"*.

This ordering constraint exists **only** because a backend function
mutates frontend globals. It is the canary of the layering violation.

## 2. Recommended isolation design

Two designs are sketched. The **minimal** path is the one to land first;
the **ideal** path is the end state if/when Phase 1 is also threaded.

### 2a. Minimal — isolate the two backend counters (sites #5, #6)

Observation: the backend's only *own* mutable state is sites #5 and #6
(the UPLC name counter and the span counter). Phase-1 state (#1–#4) is
already reset by `transform_program` itself and snapshotted before the
backend runs. Therefore the **smallest change that makes
`compile_from_cps` safe to interleave** is to stop using globals for #5
and #6.

Introduce a small per-call supply record and pass it where uniques are
minted:

```ocaml
(* src/uplc/name_supply.ml — new, ~30 lines *)
type t = {
  mutable uplc_counter : int;
  mutable span_counter : int;
}
let create () = { uplc_counter = 0; span_counter = 0 }
let fresh_uplc_name s prefix =
  let n = s.uplc_counter in s.uplc_counter <- n + 1; Name (prefix, n)
let fresh_span_id s =
  let n = s.span_counter in s.span_counter <- n + 1; n
```

- `Uplc_ast.fresh_name` gains a `supply` arg (or a new
  `fresh_name_in supply prefix`); the global `name_counter` and
  `reset_names` become deprecated shims that read/write a
  process-global default supply (kept so the CABOL legacy path and any
  direct-codegen callers keep building unchanged during migration).
- `Span_tree_enhanced.create_span` gains a `supply` arg; span IDs come
  from `fresh_span_id supply`. `reset_span_counter` is likewise a shim.
- `compile_from_cps` allocates `let supply = Name_supply.create () in`
  at entry (replacing `reset_per_call_state ()`) and threads it through
  codegen + `Span_final_complete.generate_complete`.
- `reset_per_call_state` is **gutted**: it no longer touches #5/#6
  (the backend owns its own supply now). What remains is the Phase-1
  defensive reset — which should move to where Phase 1 lives. See §3.

This is minimal because:
- No change to any public `compile_from_cps` signature (the supply is
  internal) — **no frontend adapter breaks**, BE-007 Class-A
  compatibility is unaffected.
- No change to `transform_program` or any Phase-1 caller.
- The snapshot-before-clear dance stays as-is for now (it's harmless
  once the backend stops racing; it becomes removable in §2b).

### 2b. Ideal — one threaded supply for the whole pipeline (#1–#6)

End state: eliminate all process-global compiler state.

- Fold #1–#4 into `Name_supply.t` (or a sibling `cps_supply`) and thread
  it through `Transform.transform_program` and every `fresh_var` /
  `with_stmt_loc` / `mark_data_bound` call site (the heavy users are
  `transform.ml`, `transform_expr.ml`, `transform_validate.ml`,
  `transform_perform.ml`, `transform_evaluate.ml`, `transform_v3_helpers.ml`,
  `transform_perf.ml` — `transform_v3_helpers.ml` alone has ~1070 fresh-name
  call sites, so this is a large mechanical edit).
- `fresh_var_locs` and `data_bound_names` become fields of the supply
  (per-call `Hashtbl`), so they are naturally isolated and never need a
  reset.
- `compile_from_cps` receives a supply (or the CPS-side fragment of one)
  via `Backend_input`, and the frontend snapshot-before-clear dance
  (§1c) is deleted: the backend reads `fresh_var_locs` straight off the
  caller's supply.

This is the only design that makes full-pipeline **`Domain`-parallel**
compiles safe. It is intentionally deferred because it touches every
CPS transform file and is not required to unblock concurrent
`compile_from_cps` (the actual ask).

### 2c. Why not a mutex / `Domain` lock on the globals?

A lock around `compile_from_cps` would restore correctness but defeats
the purpose (it serializes the very compiles we want to parallelize) and
leaves the layering violation and the snapshot-before-clear fragility in
place. Rejected.

## 3. Implementation plan (minimal path, §2a)

Ordered so the tree builds and tests stay green at every step. Each
step is one commit.

1. **Add `src/uplc/name_supply.{mli,ml}`** with the record + three
   functions in §2a. Unit-test that two `create ()` supplies diverge
   independently. Wire into `dune`.
2. **Global-default shim.** In `Uplc_ast`, keep `name_counter` and
   `reset_names` but reimplement them on top of a module-internal
   `default_supply`; `fresh_name prefix` reads the default, add
   `fresh_name_in supply prefix`. Same for `Span_tree_enhanced`:
   keep `reset_span_counter` (now resets a module default) and add
   `create_span_in supply ...`. **No caller changes yet.**
3. **Thread the supply through `compile_from_cps`.** At `compile.ml:235`
   replace `reset_per_call_state ()` with `let supply =
   Name_supply.create () in`; pass `supply` to codegen and to
   `Span_final_complete.generate_complete` (the two places that mint
   Phase-2 uniques/span IDs). Audit `print_uplc` (`compile.ml:176-210`)
   to confirm the supply is in scope there.
4. **Stop resetting #5/#6 from the frontend.** In the three frontend
   copies (`cabol.ml:207-210`, `batch_compile.ml:7-10`,
   `compile_helper.ml:753-755`) drop the `Uplc_ast.reset_names` and
   `Span_tree_enhanced.reset_span_counter` calls — they are now no-ops
   on the backend's behalf. Keep the `Transform_utils.reset_var_counter`
   call only if `transform_program`'s own reset (`transform.ml:5382`)
   turns out not to subsume it (it does today; verify, then drop).
5. **Deprecate `reset_per_call_state`'s UPLC half.** Reduce
   `compile.ml:21-24` to the Phase-1 defensive reset only (or delete it
   outright if step 4 confirmed `transform_program` is the sole
   Phase-1 resetter). Mark `Uplc_ast.reset_names` and
   `Span_tree_enhanced.reset_span_counter` `[@@deprecated]` in the
   `.mli` with a pointer to `Name_supply.create`.
6. **Docs.** Update `lode/DEBT.md` (remove the global-counter item if
   listed), `lode/ARCHITECTURE.md` module inventory, and the
   `FE-HOWTO-compile_from_cps.md` note that reassures FEs the
   per-call supply is now backend-internal.

Each step is independently revertible; the behaviour-preserving
boundary is step 3 (after it, a single `compile_from_cps` call is
byte-identical to today, but two interleaved calls no longer share
state).

## 4. Test plan

Goal: prove (a) single-call determinism is unchanged, and (b) interleaved
calls don't cross-contaminate. The `BE-006` fixtures
(`PROGRAMME-PLAN.md:239-240`) are the determinism oracle.

**4.1 Determinism parity (single call, must not regress).**
- Run the full Class-A batch (`CLASS-A-BATCH-ORCH.md`): for each
  contract, `be`-compiled output must be byte-identical to the
  pre-change baseline (30/30 identical today). This guards the
  `Name (prefix, 0)`-starting invariant per call.
- `BE-006` determinism pairs: same input compiled twice in one process
  must be identical (already a fixture; must still pass).
- `BE-E010` negative fixture: `No_fields` + a `TSelect` still yields
  exactly the hard `BE-E010` diagnostic, unchanged count/order.

**4.2 Interleaved compiles (new — the whole point of R12).**
- Add `test/backend/interleaved_compile_test.ml`:
  - Build two distinct CPS programs `P`, `Q` (e.g. `always_accept` and
    `amm_demo` lowered to CPS via `Transform.transform_program`).
  - **Interleave by hand** at the term level: call codegen for `P`'s
    first lambda, then `Q`'s, then resume `P`, etc. Assert the resulting
    UPLC terms are byte-identical to each compiled alone. Before the
    fix this fails with colliding `Name (_, n)` uniques; after it
    passes.
  - **Span-ID isolation:** generate sourcemaps for `P` and `Q` from two
    fresh supplies; assert span IDs are disjoint and each map round-trips.
- Property test (optional, `alcotest`): for any two fresh supplies
  `s1 s2`, the streams `fresh_uplc_name s1 "v"`, `fresh_uplc_name s2 "v"`
  produce independent, collision-free sequences.

**4.3 Regression — snapshot dance still holds.**
- After step 4, re-run Class-A batch **with sourcemaps on**
  (`--source-map`). The frontend still snapshots `fresh_var_locs` before
  `compile_from_cps`; output `.uplc.map` must be byte-identical to
  baseline (this confirms we did not change Phase-1 state ownership).

**4.4 LSP path.**
- `lsp/compile_helper.ml` reset was inlined; exercise a
  recompile-same-buffer sequence in the LSP test harness and confirm
  diagnostics + artifacts match the standalone CLI path.

## 5. Risks

- **Hidden Phase-2 global readers.** If any codegen/sourcemap path we
  missed still calls the un-threaded `Uplc_ast.fresh_name` (default
  supply), interleaving silently resumes. Mitigation: the
  `[@@deprecated]` shim in step 5 plus a grep gate in CI; the §4.2
  interleaved test catches it directly.
- **`Span_final_complete` coupling.** `generate_complete` takes a
  `synthetic_names` table already snapshotted from `fresh_var_locs`
  (`span_final_complete.ml:114`, built by `build_source_map_locs`). It
  must *not* also read the global `fresh_var_locs`; verify it only
  consumes the passed-in table, or the snapshot dance (§1c) becomes a
  stale-read hazard under interleaving.
- **Order-of-reset semantics for Phase 1.** `transform_program` resets
  #1–#4 at entry (`transform.ml:5382`). If a caller invokes codegen on a
  CPS program without going through `transform_program` (hand-built /
  deserialized `Cps_ast.program`, the BE-E010 defence-in-depth case),
  the old `reset_per_call_state` was the thing that cleaned the slate.
  After step 4, such callers must reset Phase-1 state themselves (or we
  keep a thin Phase-1-only reset helper). Flag this in the
  `FE-HOWTO-compile_from_cps.md` "deserialized CPS" note.
- **Snapshot-before-clear fragility remains** under the minimal path —
  it's harmless once #5/#6 are isolated, but it's still a foot-gun the
  ideal path (§2b) removes. Do not advertise "concurrent-compiles safe"
  for the *whole pipeline* until §2b lands; only `compile_from_cps` is
  isolated by §2a.
- **Mutable-record vs functional supply.** The sketch uses a mutable
  record (matches today's ergonomics — no plumbed return values). If we
  later want full `Domain` parallelism *within* one compile, a
  functional (append-only / return-new) supply is safer; defer.
