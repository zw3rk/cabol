# CardaLog — Audit Preview (CLOG-7 seed)

This is a **preview outline** for an external Datalog/Cardano review of the
CardaLog relational frontend. It is deliberately short: it states the
model, points at the shipped code, and lists open items. It is NOT a
finished audit report.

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

## 2. Stratified NAF seed, aggregates, bounded closure

- **Stratified negation-as-failure (CLOG-4).** A negated literal
  (`not pred(args)`) is a single closed-world membership test. Mode
  check (`check_mode`, errors `CLOG-E1004`/`CLOG-E1005`) enforces that
  every variable in a negated literal is bound by an earlier positive
  goal, so negation ranges only over extensional facts — never over an
  intensional head derived in the same stratum. No recursion through
  negation. See `rule_safe`, `not_holds`.
- **Aggregates (CLOG-3).** `count_atoms` and `sum_int_column` evaluate
  host-side over a finite relation; the residual stays a plain
  accept/reject program. `sum_int_column` fails LOUD on type/arity
  mismatch (no silent skipping).
- **Bounded transitive closure (CLOG-5).** The ONE intentionally
  recursive form: BFS over a finite `edge_pred/2` relation, hard-capped
  at `max_depth` (`bounded_reachability`, `bounded_closure`). Recursion
  ranges only over nodes already present in a finite extensional edge
  relation; the cap is a hard stop, not an error. The status flag
  (`Converged` / `HitBound`) is **honest**: `HitBound` is reported only
  when the last frontier still leads to an undiscovered node.

## 3. Residual accept/reject + Eval_reference

Every host policy funnels through `compile_decision` / `compile_policy`
/ `compile_policy_with_witness`. The residual UPLC carries no policy
logic — it is a decision program. Each shipped policy has a residual
test asserting the accept/reject outcome both ways:

- `compile_decision` directly (aggregates, bounded closure),
- `compile_policy_with_witness` (joins, NAF) — embeds the witness
  label in the reject message.

`witness_recheck` re-derives the decision against the current base; a
label string carries no trust by itself (adversarial cases covered:
stale base, wrong args, wrong predicate, tampered missing→success,
garbage).

## 4. Open items for external review

- **Bounded closure soundness.** Confirm the `HitBound` status honestly
  reflects "more reachable nodes may exist past the cap" and never
  overclaims `Converged`. Review the cycle-termination argument
  (expanded-set dedup) on pathological graphs.
- **Stratification completeness.** The seed enforces trivial
  stratification (negation only over extensional facts). A future
  multi-stratum scheduler is out of scope; review whether any realistic
  policy could need negation over a derived head.
- **Witness trust boundary.** Confirm `witness_recheck` is the sole
  authority for label trust and that no on-chain path accepts a label
  without re-derivation.
- **Aggregate semantics.** `sum_int_column` fails loud; review whether a
  silent-skip alternative is ever wanted for partial schemas.
- **Determinism.** `explain_plan` and `explain_goal` produce stable
  strings; confirm output ordering is fully determined for tooling use.

## 5. Shipped test-name anchors (CLOG-7)

The OUnit case labels in `test/cardalog/test_cardalog.ml` (the strings in
the `suite` list) that back the claims above. An external reader can grep
these verbatim:

- **CLOG-4 — stratified NAF over finite facts:**
  - `"CLOG-4 not_holds closed-world NAF"` — host `not_holds` membership.
  - `"CLOG-4 safe(Who) NAF derive + witness"` — `safe/1` host derivation.
  - `"CLOG-4 safe policy compile + Eval_reference"` — `safe` residual
    accept/reject via `Eval_reference`.
  - `"CLOG-4 eligible policy compile + Eval_reference (second NAF)"` —
    the second distinct NAF policy (`eligible/1`) residual.
- **CLOG-5 — bounded transitive closure:**
  - `"CLOG-5 bounded_reachability (depth + status)"`,
    `"CLOG-5 bounded_reachability HitBound honest"`,
    `"CLOG-5 bounded_closure materializes reachable/2"`,
    `"CLOG-5 bounded_closure HitBound honest"`,
    `"CLOG-5 bounded_reachability cycle (no hang)"`,
    `"CLOG-5 delegation-reach policy compile + Eval_reference"`.
- **CLOG-6 — planner string:**
  - `"CLOG-6 explain_plan planner string"` — name + mode-check markers.
- **CLOG-3 — aggregates:** `"CLOG-3 count_atoms (SET cardinality)"`,
  `"CLOG-3 sum_int_column (finite sum)"`,
  `"CLOG-3 aggregate sum-threshold policy (accept + reject)"`,
  `"CLOG-3 aggregate count-threshold policy (accept + reject)"`.
- **Witness trust (cross-cutting):**
  - `"CLOG-2 witness recheck hardening (label ≠ trust)"` — adversarial
    re-derivation cases (stale base, wrong args/predicate, tampering).
