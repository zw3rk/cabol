# AdaBasic AUDIT-PREVIEW — ABAS-5 (preview, not freeze)

**Status:** preview evidence pack. This is **not** a goal-complete / freeze
audit — residual items below remain open. Canonical lode audit lives outside
this worktree's ACL (`lode/language-family/adabasic/AUDIT-PREVIEW.md`); this
file is the ACL-scoped mirror that sits next to the OUnit corpus backing every
bullet, so an FE worktree always has the evidence map at hand.

**Freeze candidate (W4):** ABAS-0…5 dossier surface is **freeze-candidate**
for the teaching prototype once controller harvests `make test-adabasic` green
with the W4 pretty/explain/SC suite — still **not** product freeze (no CLI/LSP,
no version bump, residuals below). Tag line for coordinator:
`FREEZE-CANDIDATE: adabasic ABAS-0..5 teaching prototype (test-adabasic ≥56)`.

**Re-run everything here:** `make test-adabasic` (93 OUnit cases at HEAD).

---

## Evidence bullets (≥10)

Each bullet names a real registered OUnit test id and what it proves.

1. **`test_compile_smoke_artifacts`** — the `cabol.adabasic` package produces
   non-empty UPLC text from the smoke program with no `Error` diagnostics
   (Gate 4 vertical: `Cps_builder` → `compile_from_cps` under `No_fields`).
2. **`test_basic_ir_require_positive_ok` / `..._fail`** — host-folded
   `Basic_ir` REQUIRE program compiles to UPLC for both the accept (`x=5`)
   and reject (`x=0`, lowers to a UPLC `Error` term) paths; stable
   `ABAS-REQUIRE` message asserted by `test_basic_ir_require_fail_stable_message`.
3. **`test_basic_types_int_kernel` / `test_basic_types_enum_table`** — INT
   surface maps to `Kernel.Types.Lovelace` (Z-backed) and the Status ENUM
   tag table accepts known tags / rejects unknown tags (`Ok` vs `Weird`).
4. **`test_basic_ir_typed_dim_enum_ok`** — typed INT Dim + Status ENUM Dim
   host-folds and compiles end-to-end (typed `Dim` init checked via
   `Basic_types.check_init`).
5. **`test_m3_if_true_accepts` / `test_m3_if_false_rejects`** — Ada-style IF
   host-folds the `Gt` condition and commits the THEN/ELSE branch; the ELSE
   reject carries its raw message and still lowers to a UPLC `Error` term.
6. **`test_m3_evaluate_ok_branches` / `test_m3_evaluate_rejects` /
   `test_m3_c01_compile`** — EVALUATE (SELECT CASE) over a Status enum
   scrutinee: `Ok`+positive accepts, `Ok`+zero rejects with `ABAS-REQUIRE`,
   `Pending` and WHEN OTHER reject with arm messages; C01 fixture compiles
   end-to-end (full `Dim` + `Evaluate` + nested `If_then` + `Require`).
7. **`test_m3_coerce_reject` + `test_surface_typing_reject_int_from_bool` /
   `test_surface_typing_reject_bool_from_int` /
   `test_surface_typing_reject_eval_failure`** — no implicit coercion: the IR
   fixture (`coerce_fail_int_into_bool`) and the **surface** path both reject
   INT←BOOL / BOOL←INT with a stable `ABAS-COERCE` message naming both types;
   `compile_program` yields `artifacts = None` and `parse_and_eval` is
   `Failure` (no silent success, not a vague "parse failed").
8. **`test_m3_explain_control_flow` + `test_abas3_nested_for_explain`** — the
   teaching `explain` path emits IF (true/false), EVALUATE (matched/other),
   and nested-FOR step lines without crashing (walks `If_then`, `Evaluate`,
   and recursive `For_each`).
9. **`test_abas3_for_accept_eval` / `..._reject_eval` /
   `test_abas3_for_bound_exceed` + `test_abas3_function_add2_eval`** — ABAS-3
   bounded FOR (`FOR … UP TO`) host-folds accept/reject and multi-arg pure
   `FUNCTION` (`Add2(a,b)=a+b`) via `Eval_reference` (BE-009 observational);
   range length > UP TO raises `ABAS-BOUND` with `artifacts = None`.
10. **`test_abas3_nested_for_accept_eval` / `..._reject_eval` /
    `test_abas3_nested_for_outer_var_accept`** — **nested FOR** (ABAS-3 W3):
    an outer `For_each` whose body is an inner `For_each`; the recursive
    `fold_stmt` exposes the outer index to the inner REQUIRE; accept/reject
    both observationally evaluated, plus an outer-var accept proving env
    nesting.
11. **`test_abas3_surface_for_eval` / `test_abas3_surface_nested_for_accept` /
    `..._reject` / `..._missing_next`** — **surface** FOR and **nested** FOR
    (`FOR … NEXT` with depth-aware pairing so an inner NEXT closes the inner
    loop): accept/reject via `parse_and_eval`, plus a missing-inner-NEXT
    negative.
12. **`test_c01_sc_fixture_accept_reject` + `test_c01_evaluate_be009_observational`
    + `test_surface_c01_evaluate_be009` + `test_surface_if_be009`** — ABAS-2
    C01 from `Sc_fixture` (flat params → UPLC + non-empty `source_map_v3`) and
    the EVALUATE / multi-line IF teaching paths, all observationally evaluated
    via `Eval_reference.evaluate_validator` (accept → unit success, reject →
    `Failure`).
13. **`test_abas4_purpose_minting` + `test_abas4_multi_purpose_source_map`** —
    ABAS-4 all six Plutus V3 purposes (SPENDING/MINTING/REWARDING/CERTIFYING/
    VOTING/PROPOSING): IR fixture + surface `PURPOSE <name>` parse, pretty +
    round-trip, non-empty `source_map_v3`, and `Eval_reference` unit success on
    SPENDING + MINTING.
14. **`test_surface_error_corpus`** — negative corpus: ≥25 (currently ~50)
    distinct bad sources each fail with a non-empty **located** message
    (`line ≥ 1`), covering PROGRAM/DIM/REQUIRE/IF/EVALUATE/enum/PURPOSE/
    FOR/nested-FOR/FUNCTION malformed inputs.
15. **`test_abas0_pretty_roundtrip_for_function_purpose`** — ABAS-0 W4:
    one program with **PURPOSE + FUNCTION + FOR** pretty-prints and
    round-trips through the parser (purpose, Add2, FOR_each preserved);
    host-fold + `Eval_reference` unit + non-empty `source_map_v3`.
16. **`test_abas1_explain_for_and_function`** — ABAS-1 W4: `Basic_ir.explain`
    lists `FUNCTION Add2(…)`, emits `CALL Add2 → 7`, walks `FOR i = …` /
    `FOR step` / `FOR done`, and covers the surface combo (PURPOSE+FUNCTION+FOR).

## Stable host message contracts (cross-referenced by tests)

- `ABAS-REQUIRE: <user message>` — failed `Require` (`require_fail_message`).
- `ABAS-COERCE: DIM declared <T> but init is <K> — no implicit coercion` —
  type mismatch (`Basic_types.check_init`), surfaced from both IR and surface.
- `ABAS-BOUND: FOR exceeds UP TO N (range length M)` — FOR range exceeds bound.

## Residual (not claimed here)

This preview does **not** claim goal completion. Honest open items:

- **No product CLI / LSP** — surface is a library API (`Surface.parse_program`,
  `parse_and_compile`, `parse_and_eval`). **W8 progress:** a product-ish
  `adabasic` CLI binary now exists (see *Product-ish CLI invoke path (W8)*
  below) — it is a teaching invoke path, not a full product binary, and there
  is still no LSP.
- **No fuzz harness ≥40** — only the static negative corpus
  (`test_surface_error_corpus`); no randomized fuzzing target.
- **No version freeze / changelog** — `language_version = "0.0.0"`;
  pre-product, breaking changes still allowed.
- **Real Tx.Outputs FOR EACH** is a dossier residual (host-folded int-range
  FOR only; no on-chain datum list iteration). **W6 progress:** a residual
  bounded list-walk-sum stand-in now exists (see `## Residual bounded sum/FOR
  stand-in (W6)` below) — on-chain list arithmetic, not yet real ScriptContext.
- **Class-A `source_map_locs`** — FE emits a valid (empty table) source map;
  full location tables are not yet supplied by the FE.
- Multi-session goal-complete / `FOUR-COMPLETE-STATUS` edits are out of ACL
  (coordinator-owned).

## Residual bounded sum/FOR stand-in (W6)

ABAS-3/4 toward full DoD: the host-folded `Basic_ir` FOR folds the sum at
compile time, so its emitted UPLC carries **no** list arithmetic — not
observational evidence of an on-chain list walk. W6 ships a residual path
(`src/adabasic/residual.ml`) that builds a `List Data` in CPS
(`mkNilData` / `iData` / `mkCons`) and unrolls an N≤8 walk
(`headList` / `tailList` / `unIData`) folding with `PAdd` and thresholding
with `PLte`. The sum is reduced at **UPLC runtime**, so BE-009
`Eval_reference` must actually walk the list to decide accept (halt unit) vs
reject (error term). Pattern reimplemented here from the PasCard
`to_list_walk_sum_cps` reference (read-only sibling package, **not** imported).

Evidence (all registered OUnit ids):

- **`test_abas5_residual_sum_accept_eval`** — `[10;20;5]` (sum 35) ≥
  threshold 30 ⇒ `Eval_reference` unit success (the on-chain walk reached
  accept).
- **`test_abas5_residual_sum_reject_eval`** — same list, threshold 100 ⇒
  `Eval_reference` `Failure` (the on-chain `PLte` fell through to the error
  term).
- **`test_abas5_residual_uplc_has_list_builtins`** — asserts the compiled
  `uplc_text` mentions `headList` **and** `mkCons` **and** `mkNilData` **and**
  `iData` **and** `unIData` **and** `addInteger` **and**
  `lessThanEqualsInteger` — i.e. the residual is real on-chain list
  arithmetic, not a pre-folded boolean (contrast the host-folded FOR, which
  emits none of these).
- **`test_abas5_residual_bound_exceed`** — N=9 > `Residual.max_n` (8) is
  rejected by `Residual.make` with a bound-mentioning message.
- **`test_abas5_residual_empty_list`** — empty list (sum 0): threshold 0 ⇒
  accept, threshold 1 ⇒ reject, exercising the empty-list branch (threshold
  check runs directly on `acc0 = 0`, no build/walk).

**Still residual (not claimed):** this is a bounded FOR/sum **stand-in**, not
real `Tx.Outputs` FOR EACH — it walks a host-supplied `List Data`, not a
decoded on-chain ScriptContext outputs list (blocked until the shared SC list
decode is standard). Not a goal-complete flag.

## Surface/IR entry reaching the residual (W7)

W7 closes the gap that the W6 residual path was reachable only via the
`Residual` module directly — there was no `Basic_ir` / `Surface` construct that
compiled to `Residual.compile_bounded_sum_residual` instead of the host fold.
W7 adds two entries that reach the residual:

1. **`Basic_ir.Residual_sum`** — an IR `stmt` node
   (`Residual_sum { items; threshold; reject_message; cont }`). A program
   whose **top-level body** is `Residual_sum` is routed by
   `Basic_ir.compile_program` to `Residual.compile_outcome` (the on-chain list
   walk), so `Basic_ir.evaluate_program` observes the accept/reject decision
   made at UPLC runtime via `Eval_reference`. `fold_stmt` / `explain` still
   report the honest host-fold outcome for teaching/explain; a non-top-level
   `Residual_sum` (e.g. nested under a `Dim`) falls through to `to_cps`, whose
   host fold reduces it to a plain Accept/Reject program. The
   `residual_sum_program` fixture builder constructs the IR node. Items beyond
   `Residual.max_n` surface as an `ABAS-RESIDUAL-BOUND` diagnostic with
   `artifacts = None` (same shape as `ABAS-BOUND` for the host FOR).

2. **`REQUIRE SUM [...] >= N`** — a surface form parsed by
   `Surface.parse_program` into a top-level `Residual_sum` node. The WO
   example:

   ```text
   PROGRAM ResidualSum
     REM amounts prepared as residual list
     REQUIRE SUM [1, 2, 3] >= 6
     ACCEPT
   ```

   `REQUIRE SUM [int, int, …] >= N` builds a residual list walk over the int
   list; accept when `sum ≥ N` (maps onto the residual `PLte(threshold, acc)`
   accept check). Only `>=` is accepted — a bare `>` is rejected so it does
   not silently match. The parsed program compiles/evals through the same
   `Surface.parse_and_compile` / `Surface.parse_and_eval` public API every
   other surface construct uses. (`REM ...` full-line comments are now
   recognised, COBOL-style.)

### How a user runs residual eval (CLI path)

W8 ships a product-ish `adabasic` CLI binary (`src/adabasic/adabasic_main.ml`,
`public_name adabasic`) whose `eval` mode is the residual-sum eval path. It
reads a `.abas`/`.txt` file or stdin (use `-` for stdin) and prints the BE-009
observational verdict:

```text
$ printf 'PROGRAM ResidualSum\n  REQUIRE SUM [1, 2, 3] >= 6\n  ACCEPT\n' \
  | dune exec -- adabasic eval -
eval: accept (Success(unit))            # exit 0

$ printf 'PROGRAM ResidualSum\n  REQUIRE SUM [1, 2, 3] >= 100\n  ACCEPT\n' \
  | dune exec -- adabasic eval -
eval: reject (Failure("error term"))    # exit 2
```

`compile` writes UPLC (stdout or `-o`) with an optional `.uplc.map` sidecar
(`--source-map`) and prints a one-line summary that names the uplc_text
length, honestly prefixed `residual` only when the program is a residual sum:

```text
$ printf 'PROGRAM ResidualSum\n  REQUIRE SUM [1, 2, 3] >= 6\n  ACCEPT\n' \
  | dune exec -- adabasic compile - 2>/dev/null | tail -1
residual uplc_text length: 1812 ok      # residual: large (list walk)

$ printf 'PROGRAM Hello\n  DIM x AS INT = 5\n  REQUIRE x > 0\n  ACCEPT\n' \
  | dune exec -- adabasic compile - 2>/dev/null | tail -1
uplc_text length: 41 ok                 # host-folded accept: tiny
```

`check` parses + compiles and prints ok/fail only; `parse` prints a teaching
summary (name/purpose/body kind); `version`/`help`/`--help` round out the
commands. The library API is the programmatic equivalent (and the path the
CLI's `eval`/`compile` modes call internally):

```ocaml
(* The public API the CLI main() invokes for a residual sum program. *)
let outcome = Cabol_adabasic.Surface.parse_and_eval src in
(* outcome : Cabol_backend.Eval_reference.t
   — is_unit_success = accept, is_failure = reject *)
```

or, for UPLC artifacts + source map rather than just the eval verdict:

```ocaml
let out = Cabol_adabasic.Surface.parse_and_compile src in
match out.Cabol_backend.Compile.artifacts with
| Some a -> (* a.uplc_text, a.source_map_v3 — residual list builtins present *)
| None -> (* out.diagnostics *)
```

The IR builder is the equivalent entry for programmatic (non-source) use:

```ocaml
let p = Cabol_adabasic.Basic_ir.residual_sum_program
          ~name:"ResidualSum" ~items:[1;2;3] ~threshold:6 () in
let ev = Cabol_adabasic.Basic_ir.evaluate_program p in   (* unit success *)
let out = Cabol_adabasic.Basic_ir.compile_program p in   (* residual UPLC *)
```

Evidence (all registered OUnit ids):

- **`test_w7_ir_residual_sum_accept_eval`** — IR `Residual_sum` over `[1;2;3]`
  (sum 6), threshold 6 ⇒ host-fold accept, compiled UPLC contains the list
  builtins (`headList`/`mkCons`/`mkNilData`/`iData`/`unIData`/`addInteger`/
  `lessThanEqualsInteger`), and `evaluate_program` ⇒ `Eval_reference` unit
  success (the on-chain walk reached accept).
- **`test_w7_ir_residual_sum_reject_eval`** — same list, threshold 100 ⇒
  host-fold reject, `evaluate_program` ⇒ `Failure`.
- **`test_w7_ir_residual_sum_bound_exceed`** — IR `Residual_sum` with 9 items
  (beyond `max_n`) ⇒ `ABAS-RESIDUAL-BOUND` diagnostic, `artifacts = None`.
- **`test_w7_ir_residual_sum_custom_message`** — a custom `~reject_message`
  threads through the residual compile path (artifacts + `Failure`).
- **`test_w7_ir_residual_sum_explain`** — `explain` emits a `RESIDUAL SUM`
  header plus accept/reject outcome (the host-fold view of the on-chain
  decision).
- **`test_w7_surface_residual_sum_accept`** — `REQUIRE SUM [1, 2, 3] >= 6`
  parses to a top-level `Residual_sum`, compiled UPLC contains the list
  builtins, and both `evaluate_program` (IR) and `parse_and_eval` (surface)
  ⇒ unit success.
- **`test_w7_surface_residual_sum_reject`** — `REQUIRE SUM [1, 2, 3] >= 100`
  ⇒ `Failure` on both IR and surface eval entry points.
- **`test_w7_surface_residual_sum_negatives`** — six malformed `REQUIRE SUM`
  sources (non-int item, non-int/missing threshold, missing bracket, wrong
  op, missing open bracket) each fail with a non-empty located message.
- **`test_w7_surface_residual_sum_pretty`** — `pretty` round-trips the
  residual sum program, the re-parsed program is still a top-level
  `Residual_sum`, and it still observationally accepts.
- Six malformed `REQUIRE SUM` cases are also folded into
  `test_surface_error_corpus`.

**Still residual (not claimed):** the residual list is still host-supplied
(literal int list in source/IR), not a decoded on-chain ScriptContext outputs
list. No full product CLI/LSP binary (W8 ships a teaching invoke path — see
*Product-ish CLI invoke path (W8)* below). Not a goal-complete flag.

## Product-ish CLI invoke path (W8)

W8 closes the "no CLI" gap noted above — but only as a product-**ish** (teaching)
invoke path, not a full product binary like PasCard. It adds
`src/adabasic/adabasic_main.ml` (`public_name adabasic`), mirroring the PasCard
CLI shape, with `eval` as the standout residual-sum eval mode.

Commands:

- `adabasic eval FILE` (or `-` for stdin) — parse + compile + run
  `Eval_reference.evaluate_validator`; print `eval: accept|reject (...)`. Exit
  0 on accept, 2 on reject, 1 on read error. This is the residual-sum eval
  path: for a `REQUIRE SUM [...] >= N` program the verdict is decided at UPLC
  runtime by the on-chain list walk.
- `adabasic compile FILE [-o OUT.uplc] [--source-map]` — write UPLC text
  (stdout or `-o`), optional `.uplc.map` sidecar, and print a one-line
  summary. The summary is honestly prefixed `residual uplc_text length:` only
  when the source looks like a `REQUIRE SUM` program; otherwise plain
  `uplc_text length:` (a host-folded accept is ~41 bytes; the residual walk is
  ~1.8 KB).
- `adabasic check FILE` — parse + compile, print `ok:`/`fail:` only.
- `adabasic parse FILE` — teaching summary (name/params/purpose/body kind).
- `adabasic version` / `adabasic help` / `--help`.

The CLI's `eval`/`compile` modes call the same public API (`Surface.parse_and_eval`
/ `Surface.parse_and_compile`) that every other surface construct uses, so a
binary invocation and a library invocation are observationally the same path.

Evidence (all registered OUnit ids; `make test-adabasic` ≥74 at HEAD):

- **`test_w8_cli_version`** — `adabasic version` exits 0 and the captured
  stdout contains `adabasic 0.0.0`.
- **`test_w8_cli_help`** — `adabasic --help` exits 0 and the usage banner
  lists `compile` and `eval`.
- **`test_w8_eval_mode_accept_via_api`** — the public API the CLI `eval` mode
  invokes (`Surface.parse_and_eval`) on `[1,2,3] >= 6` ⇒ `Eval_reference` unit
  success.
- **`test_w8_eval_mode_reject_via_api`** — same API, threshold 100 ⇒
  `Failure`.
- **`test_w8_compile_mode_residual_via_api`** — `Surface.parse_and_compile`
  on the residual-sum source emits UPLC containing the list builtins
  (`headList`/`mkCons`/`mkNilData`/`iData`/`unIData`/`addInteger`/
  `lessThanEqualsInteger`) — i.e. the `compile` summary line is backed by real
  on-chain list arithmetic.
- **`test_w8_cli_eval_accept_stdin`** — the built binary, fed the residual-sum
  accept source on stdin (`eval -`), exits 0 and prints `accept`.
- **`test_w8_cli_eval_reject_stdin`** — the built binary on the reject source
  exits 2 (reject verdict) and prints `reject`.
- **`test_w8_cli_compile_residual_summary`** — the built binary `compile` on
  the residual-sum source (stdin) prints the `residual uplc_text length:` …
  `ok` summary line.
- **`test_w8_cli_compile_non_residual_summary`** — a non-residual program's
  `compile` summary never claims `residual` (plain `uplc_text length:`) — the
  residual label is honest, not unconditional.

**Still residual (not claimed):** this is a product-**ish** teaching invoke
path, not a full product binary — there is no LSP, no cost report, no blueprint
emit (PasCard's product features). The residual list is still host-supplied
(literal int list in source), not a decoded on-chain ScriptContext outputs
list. Not a goal-complete flag.

## Residual bounded FOR stand-in (W10) — freeze-candidate test inventory

W10 closes the gap that the residual path was reachable only via
`REQUIRE SUM` / the `Residual_sum` node: there was no bounded `FOR` that
compiled to a residual list walk (the host-folded `For_each` folds the sum at
compile time, so its UPLC carries no list arithmetic). W10 adds a
`Residual_for` IR node and a `FOR RESIDUAL i = lo TO hi >= N` surface form.
The inclusive range `[lo..hi]` becomes the residual integer list, summed at
**UPLC runtime** (headList/tailList/unIData + PAdd), accepting iff
`sum ≥ threshold` (`PLte`). This reuses the W6/W7 list walk
(`Residual.compile_bounded_for_residual` over `Residual.range lo hi`) — the
FOR is opt-in via the `RESIDUAL` keyword, so the host-fold
`FOR … UP TO … NEXT` is unchanged.

### WO example

```text
PROGRAM ForSum
  REM residual amounts 1,2,3 from the FOR range
  FOR RESIDUAL i = 1 TO 3 >= 6
  ACCEPT
```

`FOR RESIDUAL i = lo TO hi >= N` is a single-line, top-level `Residual_for`
node — distinct from the host-fold `FOR i = lo TO hi UP TO n … NEXT`. Only
`>=` is accepted (same accept contract as `REQUIRE SUM`). The residual-FOR
is a **stand-in**: it unrolls residual adds for the integer range, not a
decoded on-chain outputs list.

### Freeze-candidate residual test inventory

All residual `SC` + residual `sum`/`for` OUnit ids, registered at HEAD:

**Residual list-walk sum (W6/W7) — `Residual_sum`:**

- `test_abas5_residual_sum_accept_eval` — `[10;20;5]` (sum 35) ≥ 30 ⇒ unit.
- `test_abas5_residual_sum_reject_eval` — same list, threshold 100 ⇒ Failure.
- `test_abas5_residual_uplc_has_list_builtins` — UPLC mentions
  headList/mkCons/mkNilData/iData/unIData/addInteger/lessThanEqualsInteger.
- `test_abas5_residual_bound_exceed` — N=9 > `max_n` (8) rejected by `make`.
- `test_abas5_residual_empty_list` — empty list (sum 0): thr 0 accept, thr 1 reject.
- `test_w7_ir_residual_sum_accept_eval` — IR `[1;2;3]` ≥ 6 ⇒ unit + builtins.
- `test_w7_ir_residual_sum_reject_eval` — threshold 100 ⇒ Failure.
- `test_w7_ir_residual_sum_bound_exceed` — 9 items ⇒ `ABAS-RESIDUAL-BOUND`.
- `test_w7_ir_residual_sum_custom_message` — custom reject threads through.
- `test_w7_ir_residual_sum_explain` — explain emits `RESIDUAL SUM` accept/reject.
- `test_w7_surface_residual_sum_accept` — `REQUIRE SUM [1,2,3] >= 6` ⇒ unit.
- `test_w7_surface_residual_sum_reject` — threshold 100 ⇒ Failure.
- `test_w7_surface_residual_sum_negatives` — 6 malformed `REQUIRE SUM` errors.
- `test_w7_surface_residual_sum_pretty` — pretty round-trips the residual sum.

**Residual lovelace from ScriptContext Data (W9 / NR-SC-DATA-CEK):**

- `test_w9_residual_lovelace_spending_accept` — need 5 ≤ have 10 ⇒ unit.
- `test_w9_residual_lovelace_spending_reject` — need 5 > have 3 ⇒ Failure.
- `test_w9_residual_lovelace_minting_accept` — Minting fixture, need 5 ⇒ unit.
- `test_w9_residual_lovelace_minting_reject` — Minting, have 3 ⇒ Failure.
- `test_w9_residual_lovelace_uplc_has_sc_builtins` — unConstrData/sndPair/
  headList/tailList/unIData/lessThanEqualsInteger.
- `test_w9_residual_lovelace_cps_has_chain` — CPS projection chain primops.
- `test_w9_residual_lovelace_custom_message` — custom reject threads through.

**Residual bounded FOR (W10) — `Residual_for` (NEW):**

- `test_w10_residual_range` — `Residual.range` inclusive/empty/single.
- `test_w10_ir_residual_for_accept_eval` — `FOR i = 1 TO 3` sum 6 ≥ 6 ⇒ unit.
- `test_w10_ir_residual_for_reject_eval` — threshold 100 ⇒ Failure.
- `test_w10_ir_residual_for_bound_exceed` — range 1..9 ⇒ `ABAS-RESIDUAL-BOUND`.
- `test_w10_ir_residual_for_custom_message` — custom reject threads through.
- `test_w10_ir_residual_for_explain` — explain emits `RESIDUAL FOR` accept/reject.
- `test_w10_cps_has_for_chain` — CPS carries the list-walk primops.
- `test_w10_surface_residual_for_accept` — `FOR RESIDUAL i = 1 TO 3 >= 6` ⇒ unit.
- `test_w10_surface_residual_for_reject` — threshold 100 ⇒ Failure.
- `test_w10_surface_residual_for_negatives` — 7 malformed `FOR RESIDUAL` errors.
- `test_w10_surface_residual_for_pretty` — pretty round-trips the residual FOR.
- `test_w10_host_fold_for_not_residual` — host-fold `FOR … UP TO … NEXT`
  still routes to `For_each`, not `Residual_for` (regression guard).

Evidence (all registered OUnit ids; `make test-adabasic` = 93 at HEAD):

- **`test_w10_ir_residual_for_accept_eval`** — IR `Residual_for` over range
  `[1;2;3]` (sum 6), threshold 6 ⇒ host-fold accept, compiled UPLC contains
  the list builtins, and `evaluate_program` ⇒ unit success.
- **`test_w10_ir_residual_for_reject_eval`** — same range, threshold 100 ⇒
  `evaluate_program` ⇒ `Failure`.
- **`test_w10_ir_residual_for_bound_exceed`** — range 1..9 (length 9) beyond
  `max_n` ⇒ `ABAS-RESIDUAL-BOUND`, `artifacts = None`.
- **`test_w10_cps_has_for_chain`** — the residual-FOR CPS carries
  PMkCons/PMkNilData/PIData/PHeadList/PTailList/PUnIData/PAdd/PLte — the
  on-chain FOR sum is real list arithmetic.
- **`test_w10_surface_residual_for_accept`** — `FOR RESIDUAL i = 1 TO 3 >= 6`
  parses to a top-level `Residual_for`, UPLC contains the list builtins, and
  both `evaluate_program` (IR) and `parse_and_eval` (surface) ⇒ unit success.
- **`test_w10_host_fold_for_not_residual`** — the host-fold FOR is unchanged:
  `is_for_opener` excludes `FOR RESIDUAL`, so `FOR … UP TO … NEXT` still
  routes to `For_each`.

### Explicit open items (not claimed by W10)

This is **not** goal completion. Honest open items carried forward:

- **Tx.Outputs FOR EACH** — still a dossier residual. Both `Residual_sum`
  and the new `Residual_for` walk a host-derived list (a literal int list or
  an integer range), not a decoded on-chain `TxInfo.outputs` list. Real
  `FOR EACH` over decoded on-chain datum outputs is blocked until the shared
  SC list decode (output Value map → lovelace) is standard. The W9 lovelace
  residual projects a single `fee` field, not an outputs walk.
- **Full BASIC** — the AdaBasic surface is a teaching dialect (host-folded
  `REQUIRE`/`IF`/`EVALUATE`/`FOR`, residual `REQUIRE SUM` / `FOR RESIDUAL`).
  It is not a full COBOL/BASIC language (no file section, no working-storage,
  no full arithmetic expressions beyond host-folded `Add`/`Gt`/`Ge`/`Eq`).
- **Ledger costs** — no `pluc`-based on-chain cost report. Performance for
  CABOL is measured in Cardano execution units (CPU/memory) once `pluc` is
  available; W10 ships no cost measurement (deferred). The residual-FOR UPLC
  is the same shape/size as the residual sum (one unrolled list walk).
- **Class-A `source_map_locs`** — FE emits a valid (empty table) source map.
- **No product CLI/LSP** — W8 ships a teaching invoke path only.
- Multi-session goal-complete / `FOUR-COMPLETE-STATUS` edits are out of ACL
  (coordinator-owned).

**Tag line for coordinator:**
`W10: adabasic residual bounded FOR stand-in (test-adabasic = 93, residual sum/SC/FOR inventoried; Tx.Outputs FOR EACH, full BASIC, ledger costs open).`

