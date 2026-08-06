# CardaLog — Audit Preview (CLOG-7)

This is a **preview outline** for an external Datalog/Cardano review of the
CardaLog relational frontend. It is deliberately short: it states the
model, points at the shipped code, and lists open items. It is NOT a
finished audit report.

**Freeze candidate (W4):** CLOG-0…7 dossier **seed bar** closed under
`src/cardalog` + `test/cardalog` with residual accept/reject via
`Eval_reference`. Full surface syntax, multi-stratum scheduler, and
on-chain relational engine remain out of scope.

## 1. Finite relational model — no on-chain Prolog

CardaLog reduces a policy to a single **boolean** host-side, then lowers
that boolean to a plain accept/reject UPLC program. There is **no
relational engine, no trail, no choicepoint stack, no search, and no
interpreter on-chain**.

- Core: `src/cardalog/relcore.ml`.
- Host evaluates a fixed, acyclic rule set over a finite fact base by
  nested-loop join (`join_all`), reduces a goal to `bool`
  (`goal_holds`), and hands the boolean to `compile_decision` →
  `Cps_builder` → `Compile.compile_from_cps` under `No_fields`.
- The on-chain residual is always `halt unit` (accept) or `error`
  (reject). Verified observationally with `Eval_reference`:
  accept → unit success, reject → `Failure` + an `error` term in the
  UPLC text (see `test_*_policy` residual tests).

## 2. Modes, det, stratified NAF, aggregates, bags, bounded closure

- **Modes + det (CLOG-1).** `check_mode` enforces range-restriction and
  safe negation (`CLOG-E1004` / `CLOG-E1005`). `check_determinism` checks
  declared `Det` / `SemiDet` against distinct head solutions on a finite
  base (`CLOG-E1208` multi under SemiDet, `CLOG-E1209` Det ≠ 1). One mode
  (`In`) only — out-modes deferred.
- **Stratified negation-as-failure (CLOG-4).** A negated literal
  (`not pred(args)`) is a single closed-world membership test. Mode
  check enforces that every variable in a negated literal is bound by an
  earlier positive goal. No recursion through negation. See `rule_safe`,
  `not_holds`.
- **Aggregates + bags (CLOG-3).** `count_atoms` / `sum_int_column` over
  SET relations; `assert_bag_fact` / `count_bag_atoms` / `distinct_of`
  for multiset multiplicity (dossier §8.2). Residual stays plain
  accept/reject. `sum_int_column` fails LOUD on type/arity mismatch.
- **Bounded transitive closure (CLOG-5).** BFS over finite `edge_pred/2`,
  hard-capped at `max_depth` (`bounded_reachability`, `bounded_closure`).
  Status (`Converged` / `HitBound`) is honest.

## 3. Residual accept/reject + Eval_reference

Every host policy funnels through `compile_decision` / `compile_policy`
/ `compile_policy_with_witness`. The residual UPLC carries no policy
logic — it is a decision program. Shipped residual paths:

- vault / signer (CLOG-2 joins)
- aggregate sum/count thresholds + bag-count threshold (CLOG-3)
- `safe` / `eligible` NAF (CLOG-4)
- delegation reachability (CLOG-5)

`witness_recheck` re-derives the decision against the current base; a
label string carries no trust by itself (adversarial cases covered:
stale base, wrong args, wrong predicate, tampered missing→success,
garbage).

## 4. Planner string (CLOG-6)

`explain_plan` emits a deterministic multi-line plan: header
`plan: rules=N`, per-rule head/arity/body-count/det, left-to-right goal
predicates with `not_` markers, rule `name=`, and mode marker
(`mode=ok` / `mode=err:CLOG-EXXXX`). Multi-rule plans carry mixed
markers. Not a cost model — tooling/LSP seed surface.

## 5. Open items for external review

- **Bounded closure soundness.** Confirm `HitBound` never overclaims
  `Converged`. Cycle-termination (expanded-set dedup) on pathological
  graphs.
- **Stratification completeness.** Seed enforces trivial stratification
  (negation only over extensional facts). Multi-stratum scheduler out of
  scope.
- **Witness trust boundary.** `witness_recheck` sole authority for label
  trust; no on-chain path accepts a label without re-derivation.
- **Aggregate semantics.** `sum_int_column` fails loud; bags are explicit
  via `assert_bag_fact` (not default).
- **Determinism.** `explain_plan` / `explain_goal` produce stable strings.
- **Out-modes / multi / nondet.** Deferred; only `In` + Det/SemiDet seed.

## 6. Shipped test-name anchors (CLOG-7)

OUnit case labels in `test/cardalog/test_cardalog.ml` (the strings in
the `suite` list). Grep these verbatim:

- **CLOG-0 — explain tree:**
  - `"CLOG-0 explain_goal host tree (ACCEPT + REJECT)"`
- **CLOG-1 — modes + det:**
  - `"relcore mode check (accept + reject)"`
  - `"CLOG-1 check_determinism (SemiDet multi + Det zero)"`
- **CLOG-2 — RelCore → CPS / vault / witness:**
  - `"CLOG-2 recovery-vault policy compile+explain"`
  - `"CLOG-2 recovery-vault reject → error term in UPLC"`
  - `"CLOG-2 signer-role policy compile + Eval_reference"`
  - `"CLOG-2 witness recheck hardening (label ≠ trust)"`
- **CLOG-3 — aggregates + bags:**
  - `"CLOG-3 count_atoms (SET cardinality)"`
  - `"CLOG-3 count_atoms set semantics"`
  - `"CLOG-3 sum_int_column (finite sum)"`
  - `"CLOG-3 sum_int_column fails loud"`
  - `"CLOG-3 aggregate sum-threshold policy (accept + reject)"`
  - `"CLOG-3 aggregate count-threshold policy (accept + reject)"`
  - `"CLOG-3 bags (multiset count + distinct_of)"`
  - `"CLOG-3 bag-count policy (accept + reject)"`
- **CLOG-4 — stratified NAF:**
  - `"CLOG-4 not_holds closed-world NAF"`
  - `"CLOG-4 safe(Who) NAF derive + witness"`
  - `"CLOG-4 safe policy compile + Eval_reference"`
  - `"CLOG-4 eligible policy compile + Eval_reference (second NAF)"`
- **CLOG-5 — bounded closure:**
  - `"CLOG-5 bounded_reachability (depth + status)"`
  - `"CLOG-5 bounded_reachability HitBound honest"`
  - `"CLOG-5 bounded_closure materializes reachable/2"`
  - `"CLOG-5 bounded_closure HitBound honest"`
  - `"CLOG-5 bounded_reachability cycle (no hang)"`
  - `"CLOG-5 delegation-reach policy compile + Eval_reference"`
- **CLOG-6 — planner string:**
  - `"CLOG-6 explain_plan planner string"` (incl. multi-rule + mode-err)
- **Witness trust (cross-cutting):**
  - `"CLOG-2 witness recheck hardening (label ≠ trust)"`
