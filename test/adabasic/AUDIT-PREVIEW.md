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

**Re-run everything here:** `make test-adabasic` (≥56 OUnit cases at HEAD).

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
  `parse_and_compile`, `parse_and_eval`), not a `cabol-adabasic` binary.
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
