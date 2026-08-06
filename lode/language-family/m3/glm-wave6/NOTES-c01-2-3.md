# C01 steps 2–3 — acceptance criteria (Eq/Lt host-fold, multi-asset Value.leq)

**Date:** 2026-08-06
**Scope:** `src/pascard/` (steps 2–3 of `PASCARD-C01-ROADMAP.md`).
**Baseline:** `ast.mli` has `expr = Unit|Bool|Int`, `stmt = …|RequireLovelaceLeq`;
`kernel/value.mli` exposes `singleton`, `add`, `leq`, `of_lovelace`.
Grounded in `lower.mli` (no `TSelect`; `No_fields`; `compile_from_cps`).

Acceptance for shipping steps 2 and 3 — all five must hold:

- **Eq/Lt host-fold (step 2).** `Eq (Int m, Int n)` and `Lt (Int m, Int n)`
  fold to a literal `Bool` at lower time when both operands are `Int`
  (no UPLC prim emitted this stage); the folded `Bool` flows through the
  existing `Require` truthiness rule (`true`/nonzero → continue, `false`/0 →
  `Reject message`). `Require (Eq (Int 1, Int 1), …)` and `Lt`-false cases
  compile end-to-end via `Lower.to_cps` → `compile_from_cps` under
  `Backend_input.No_fields`, emitting UPLC + `uplc.map`.

- **Non-literal operand is an explicit error (step 2 guard).** Until param
  binding (roadmap step 4) lands, any `Eq`/`Lt` operand that is not a literal
  `Int` lowers to a `Result.Error` (named reason) — it must NOT silently fold
  to `false` nor emit a half-lowered prim. The future prim path
  (`equalsInteger` / `lessThanInteger`) is noted in `lower.mli` but not built
  here.

- **Multi-asset `RequireValueLeq` node (step 3).** A new statement distinct
  from `RequireLovelaceLeq` carries `{ need : Value.t; have : Value.t;
  message : string }`. Lowering builds `need`/`have` from static fixtures via
  `Value.singleton` / `Value.add` / `Value.of_lovelace` and asserts
  `Value.leq need have`: success continues (→ `Accept` standalone, → right of
  `Seq` when chained), failure → `Reject message`. `Value.contains` may
  substitute (`leq need have`); ADA component uses `of_lovelace`, not
  `singleton`.

- **leq semantics coverage (step 3 tests).** Unit tests exercise the
  componentwise `≤` contract from `value.mli:79` through the node:
  (a) covered → continue/Accept (e.g. need A 5 ≤ have A 10);
  (b) missing asset class in `have` → `Reject` (missing = 0, per `value.mli`);
  (c) one-of-two assets short → `Reject` even if the other is covered;
  at least one `add`-built two-asset fixture on both `need` and `have`.
  ADA-only path stays covered by the existing `RequireLovelaceLeq` tests.

- **Regression + build gate.** `make test-pascard` green; the existing 17
  Seq/Require/RequireLovelaceLeq tests unchanged; new Eq/Lt/Value cases added
  to the same PasCard unit test file. `dune`/`make` clean; `lower.mli` doc
  updated for the new node and the Eq/Lt fold + non-literal-error rule.
  Commit on this branch, no `Co-authored-by`.
