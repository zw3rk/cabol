# CardaLog — Audit Preview (CLOG-7)

This is a **preview outline** for an external Datalog/Cardano review of the
CardaLog relational frontend. It is deliberately short: it states the
model, points at the shipped code, and lists open items. It is NOT a
finished audit report.

**Freeze candidate (W4):** CLOG-0…7 dossier **seed bar** closed under
`src/cardalog` + `test/cardalog` with residual accept/reject via
`Eval_reference`; W8 adds a minimal facts-only text surface that reaches
the W6 residual fold; W9 adds a `FORBID` directive that auto-routes to a
residual NAF stand-in; W10 adds a minimal `RULE head(V) :- pred(V).`
surface that the host resolves via the finite RelCore join, then feeds the
derived head column to the SAME W6 residual fold. Full Datalog surface
syntax, multi-stratum scheduler, and on-chain relational engine remain out
of scope.

**Frozen (W11):** see `AUDIT-FREEZE.md` for the greppable residual-path
manifest (W6/W7/W9/W10 test anchors + open multi-stratum engine). W11 adds
the CLOG-6 `EXPLAIN <pred>.` host planner surface (`Surface.explain` →
`Relcore.explain_goal` per atom + a `residual-path:` note); it does NOT
compile UPLC.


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

Most host policies funnel through `compile_decision` /
`compile_policy` / `compile_policy_with_witness`. For those, the host
reduces the relational query to a single `bool` and the residual UPLC
carries no policy logic — it is a plain `halt unit` / `error` decision
program. Shipped host-decided residual paths:

- vault / signer (CLOG-2 joins)
- aggregate sum/count thresholds + bag-count threshold (CLOG-3)
- `safe` / `eligible` NAF (CLOG-4)
- delegation reachability (CLOG-5)

### 3.1 Residual bag/relation sum under BE-009 (W6)

CLOG-3 aggregate policies lower a **host-computed** boolean. W6 advances
the residual so the accept/reject **outcome is decided on-chain** by a
UPLC fold, not by a host boolean:

- `compile_residual_sum_threshold` (in `src/cardalog/relcore.ml`) takes a
  fact base + predicate + integer column + threshold.
- The **host** only projects the amount column (`amounts_of_column`,
  host-side extraction, fails loud on non-`TInt`).
- The **residual UPLC** builds a `List Data` of `IData` integers
  (`mkNilData` / `iData` / `mkCons`), folds it with an unrolled
  `headList` / `tailList` / `unIData` / `addInteger` chain (N ≤ 8), and
  compares the sum to the threshold with `lessThanEqualsInteger`
  (`PLte`) → `halt unit` (accept) or `error` (reject).

Anti-theater: the on-chain program carries the list/int builtins on
**both** accept and reject paths (the decision is the runtime outcome of
the fold, not a host constant). Verified with `Eval_reference`:
- two **thresholds** on the same bag → different outcomes
  (`test_residual_sum_threshold_policy`);
- two **bags** with the same threshold → different outcomes, driven by
  list contents (`test_residual_sum_threshold_two_bags`);
- empty relation sums to 0 in UPLC (`test_residual_sum_threshold_empty`).

The list-walk CPS is built **locally** in `relcore.ml`
(`residual_build_list` / `residual_walk_sum` / `residual_threshold_check`);
it does **not** depend on `cabol.pascard`.

**Open gap (honest):** the fold is **unrolled** for N ≤
`max_residual_sum_n` (8). There is no recursive on-chain fold, no
multi-stratum UPLC engine, and no general relational interpreter
on-chain — only this bounded scalar sum reduction.

### 3.2 Residual two-bag conservation / join-sum under BE-009 (W7)

W6 folds one amount list and compares the on-chain sum to a HOST CONSTANT
threshold. W7 advances the residual again so **both** decision operands are
folded on-chain from two amount lists, and the accept/reject **outcome is
decided by a residual integer comparison between those two on-chain sums** —
not by a host boolean, and not by a host constant.

- `compile_residual_conservation` (in `src/cardalog/relcore.ml`) takes two
  amount lists (e.g. inputs vs. outputs), folds each on-chain into a separate
  `List Data` of `IData` integers (`mkNilData`/`iData`/`mkCons` build,
  `headList`/`tailList`/`unIData`/`addInteger` unrolled walk, N ≤
  `max_residual_join_n`), and compares the two sums with `equalsInteger`
  (`PEq`): accept iff `sum_in == sum_out`.
- `compile_residual_join_obligation` generalises the W6 threshold: the
  **obligation itself is an on-chain fold result** (a second amount bag, not a
  scalar constant), compared to the paid-out sum with
  `lessThanEqualsInteger` (`PLte`): accept iff `sum_obligation <= sum_out`.

The host only **projects** the two amount columns (`amounts_of_column`,
host-side extraction, fails loud on non-`TInt`); it computes no boolean and
supplies no threshold constant. Anti-theater: both folds appear in the UPLC
on **both** accept and reject paths (two builds + two walks + the comparison
primitive), so the decision is the runtime outcome of `PEq`/`PLte` between
two on-chain values. Verified with `Eval_reference`:
- conservation **accepts** when totals match, **rejects** when they disagree
  (`test_residual_conservation_accept`/`_reject`);
- flipping ONE list (keeping builtins + `equalsInteger`) flips the outcome
  (`test_residual_conservation_two_bags`);
- join-obligation **accepts** when the folded obligation ≤ folded payout,
  **rejects** when it exceeds it (`test_residual_join_obligation_accept`/
  `_reject`);
- empty relations fold to 0 on both sides (`test_residual_join_empty`).

The W7 walkers are self-contained and **name-tagged** (every continuation/
variable carries a tag `a`/`b`) so two walks in one program never collide;
they do **not** touch the frozen W6 helpers
(`residual_walk_sum`/`residual_build_list`/`residual_sum_threshold_body`/
`compile_residual_sum_threshold`).

**Open gap (honest):** each walk is still **unrolled** for N ≤
`max_residual_join_n` (8, shared with W6). There is no recursive on-chain
fold, no multi-stratum UPLC engine, and no general relational interpreter
on-chain — only this bounded two-sum reduction. Longer lists raise
`Invalid_argument` rather than silently truncating or falling back to a
host decision.

### 3.3 Minimal surface facts → residual sum-threshold (W8)

W6/W7 are programmatic entry points: callers build a `fact_base` in OCaml
and hand it to `compile_residual_sum_threshold` /
`compile_residual_conservation`. W8 adds a tiny **text surface**
(`src/cardalog/surface.ml`) so the same on-chain residual fold can be
reached from source, with no host boolean in the path:

- `Surface.parse` reads a line-oriented grammar (one statement per line,
  terminated by `.`; blank lines and `%`/`#` comments skipped):
  - `FACT <pred>(<int>, …).` — one ground integer fact
  - `THRESHOLD <int>.` — required on-chain sum target
  - `PREDICATE <name>.` — optional: which relation to sum (else the first
    `FACT` predicate)
  - `COLUMN <int>.` — optional: which argument column (default 0)
- `Surface.resolve` builds a `Relcore.fact_base` (SET semantics via
  `assert_fact`, so duplicate tuples collapse) and picks pred/col/threshold.
  `THRESHOLD` and a predicate are mandatory; errors are located and honest.
- `Surface.compile_policy` / `Surface.compile` hand the resolved base to
  `Relcore.compile_residual_sum_threshold` — the **same W6 on-chain fold**
  (`mkNilData`/`iData`/`mkCons` build + unrolled `headList`/`tailList`/
  `unIData`/`addInteger` walk + `lessThanEqualsInteger` decision, N ≤
  `max_residual_sum_n`). The host only projected the amount column; it
  computes no boolean. A parse/resolve error raises `Invalid_argument`
  carrying the located message (no silent swallow).

Anti-theater: the residual fold builtins appear in the UPLC on **both**
accept and reject paths (the decision is the runtime outcome of the
on-chain fold, not a host boolean). Verified with `Eval_reference`:
- WO example `FACT payment(10). FACT payment(20). THRESHOLD 25.` sums to
  30 ≥ 25 → unit; same facts with `THRESHOLD 100` → `Failure` + error term
  (`test_surface_residual_accept_reject`);
- `COLUMN 1` on a two-column relation targets col 1 and still decides
  on-chain (`test_surface_residual_column_directive`);
- duplicate `FACT payment(10).` dedups to one amount under SET semantics,
  and the fold outcome tracks that (`test_surface_residual_set_dedup`).

**Open gap (honest):** this is a line-oriented facts-only surface, **not a
Datalog surface grammar** — no rule syntax (`:-`), no variables, no
multi-stratum scheduler, and no on-chain relational engine. It loads
ground integer facts and reaches exactly the W6 bounded scalar sum
reduction. A full CardaLog surface (rules, recursion, aggregates as
first-class syntax) remains future work; see `src/cardalog/surface.ml`
header comment and §5.

`witness_recheck` re-derives the decision against the current base; a
label string carries no trust by itself (adversarial cases covered:
stale base, wrong args, wrong predicate, tampered missing→success,
garbage).

### 3.4 Residual NAF stand-in (W9) — sum-threshold AND forbidden-bag null check

W6/W7/W8 each residualise ONE decision operand on-chain (a sum vs a host
threshold, or two sums vs each other). A real Datalog
negation-as-failure rule like

    ok :- payment(X), X >= 10, not forbidden(_).

would need a full rule/variable surface (rule syntax `:-`, variables,
multi-stratum scheduler, on-chain relational engine — all listed as
open in §5). Rather than ship a partial Datalog surface, W9 stands the
rule's TWO decision operands in as residual checks and decides BOTH
on-chain, by CONJUNCTION:

1. **Allow bag sum ≥ threshold** — a W6-style tagged fold (`PLte
   threshold sum`) over the projected allow column
   (`compile_residual_naf_stand_in` in `src/cardalog/relcore.ml`,
   reusing `residual_fold_one` tag `a`).
2. **Forbidden bag is empty** — a SECOND `List Data` build (tag `f`) of
   the projected forbid column followed by a `PNullList` null check:
   accept iff the list is empty. `nullList` returns `Bool true` iff the
   list is empty (closed-world "not forbidden" membership test,
   residualised as a list null test).

The host only projects the two columns (`amounts_of_column`); it
computes no boolean and supplies no membership verdict. Anti-theater:
the allow fold builtins AND the forbid build + `nullList` appear on both
accept and reject paths — the decision is the runtime outcome of the two
residual checks. Verified with `Eval_reference`:

- allow sum 200 ≥ 150 AND forbid bag empty → unit
  (`test_residual_naf_stand_in_accept`);
- allow sum 200 < 250 (forbid empty) → `Failure` + error term, the allow
  fold builtins still on the reject path
  (`test_residual_naf_stand_in_reject_sum`);
- allow sum passes BUT forbid bag non-empty → `Failure`, driven by the
  on-chain `nullList` → false (`test_residual_naf_stand_in_reject_forbid`);
- SAME allow bag + threshold, one forbid bag empty (accept) and one
  non-empty (reject) → different outcomes, driven by the forbid list
  contents (`test_residual_naf_stand_in_two_forbid`, anti-theater);
- empty allow bag sums to 0 on-chain; threshold 0 + empty forbid → unit
  (`test_residual_naf_stand_in_empty_allow`);
- N > `max_residual_sum_n` on EITHER list raises `Invalid_argument`, not
  silent truncation (`test_residual_naf_stand_in_bound`).

The forbid null check is a SECOND LIST WALK of a different bag than W7's
two-sum comparison: it proves a list is empty rather than comparing two
sums. It reuses the W7 tagged builder (`residual_build_list_tagged`)
with tag `f` so three builds in one program never collide.

The W9 surface entry point is a `FORBID <name>.` directive
(`src/cardalog/surface.ml`):

- `Surface.parse` recognises `FORBID` (a located, loud parse error on a
  non-identifier).
- `Surface.resolve_naf` builds a `policy_naf` (requires `THRESHOLD`,
  allow predicate, `FORBID`; allow column from `COLUMN` default 0, forbid
  column always 0). `Surface.compile_naf` hands it to
  `compile_residual_naf_stand_in`.
- `Surface.compile` AUTO-ROUTES: a `FORBID` present → NAF stand-in
  (`resolve_naf` → `compile_naf`); no `FORBID` → W8 plain sum-threshold
  (`resolve` → `compile_policy`). The W8 path stays frozen.

WO surface NAF example:

    FACT payment(10).
    FACT payment(20).
    THRESHOLD 25.
    FORBID forbidden.

Sums to 30 ≥ 25 AND forbid bag empty → accept, decided by the on-chain
fold + null check (N=2 ≤ `max_residual_sum_n`). Verified end-to-end via
`Surface.compile` → `Eval_reference`:
- accept (sum ≥ threshold, empty forbid) → unit
  (`test_surface_naf_accept`);
- a non-empty forbid bag (`FACT forbidden(7).`) → `Failure` even though
  the allow sum passes (`test_surface_naf_reject_forbid`);
- same allow facts + threshold, one empty forbid (accept) and one
  non-empty (reject) → different outcomes
  (`test_surface_naf_two_forbid`, anti-theater);
- parse/resolve/defaults covered (`test_surface_naf_parse_forbid`,
  `test_surface_naf_parse_forbid_error`, `test_surface_naf_resolve_*`).

**Open gap (honest):** this is a stand-in, NOT a Datalog surface. There
is no rule syntax (`:-`), no variables, no `X >= 10` comparison, no
multi-stratum scheduler, and no on-chain relational engine. The
allow-side comparison is still a sum-vs-host-threshold fold (W6 shape),
and the forbid side is a list-emptiness test, not a general negated
goal. A full CardaLog Datalog surface (rules, recursion, NAF as
first-class syntax) remains future work; see §5.

### 3.5 Minimal RULE surface → finite host resolve → residual (W10)

W8/W9 reach the residual fold from ground facts directly (`FACT` → column
projection → W6 fold). W10 adds a tiny **rule** to the surface so the
residual fold runs over a **host-derived** relation, not just asserted
facts:

- `Surface.parse` recognises `RULE <head>(<v>) :- <body_pred>(<v>).` — a
  single-variable head and a SINGLE positive enumerating body goal sharing
  one variable (the Datalog neck `:-`, no negation, no comparison, no
  multi-goal body). Parse errors are located and loud (missing `:-`, lone
  `:`, missing `(`/`)`, bad predicate/variable names).
- `Surface.resolve_rule` builds a `Relcore.fact_base` from every `FACT`,
  constructs a `Relcore.rule` (one `Relcore.pos` body goal), and
  **saturates** the base with it (`Relcore.saturate` → `derive_rule`,
  a finite nested-loop join over the extensional relation). The rule is
  nonrecursive (one positive goal), so this terminates in one step. The
  sum predicate is the rule **HEAD** (the derived relation); `COLUMN`
  defaults the head column to 0.
- `Surface.compile_rule` hands the saturated base + derived head pred to
  the **SAME frozen W6 fold** (`Relcore.compile_residual_sum_threshold`):
  `mkNilData`/`iData`/`mkCons` build + unrolled
  `headList`/`tailList`/`unIData`/`addInteger` walk + `lessThanEqualsInteger`
  decision, N ≤ `max_residual_sum_n`. The host did the finite relational
  derivation; it computes NO boolean. The accept/reject OUTCOME is decided
  on-chain by the fold over the DERIVED head column.
- `Surface.compile` AUTO-ROUTES: a `FORBID` present → NAF stand-in
  (§3.4); else a `RULE` present → W10 rule path (`resolve_rule` →
  `compile_rule`); else W8 plain sum-threshold. The W8/W9 paths stay
  frozen.

This is "host resolve finite → residual": the relational work (join,
derivation) happens host-side over a finite relation (the one place a
search is permitted — see §1), and the residual stays a plain scalar sum
fold carrying no rule engine. Anti-theater: the residual fold builtins
appear in the UPLC on **both** accept and reject paths (the decision is
the runtime outcome of the fold over the derived head column). Verified
with `Eval_reference`:
- WO example `FACT payment(5). FACT payment(15). RULE ok(X) :- payment(X).
  THRESHOLD 10.` derives `ok(5), ok(15)` host-side, sums the derived `ok`
  column to 20 ≥ 10 → unit (`test_surface_rule_accept`);
- same rule + body but `THRESHOLD 100` → `Failure` + error term, the fold
  builtins still on the reject path (`test_surface_rule_reject`);
- SAME rule, body `{5,15}` (derived sum 20 ≥ 10 accept) vs. body `{5}`
  (derived sum 5 < 10 reject) → different outcomes driven by the derived
  head column via the finite host join (`test_surface_rule_two_bodies`,
  anti-theater);
- parse/resolve/defaults covered (`test_surface_rule_parse`,
  `test_surface_rule_parse_distinct_vars`, `test_surface_rule_parse_errors`,
  `test_surface_rule_resolve_missing`, `test_surface_rule_resolve_defaults`).
- AUDIT-honesty (`test_surface_rule_audit_no_engine`): the residual is
  structurally a W6 scalar fold — it carries the list/int builtins but no
  `saturate`/`derive_rule`/choicepoint machinery. There is no on-chain
  relational engine.

**Open gap (honest):** this is a single-goal, single-variable, positive
rule slice — **not a Datalog surface**. There is no multi-body join, no
negation, no comparison (`X >= 10`), no recursion, and no multi-stratum
scheduler. The host derivation is the finite RelCore join (the permitted
place for relational search); the on-chain residual is the bounded scalar
sum fold. A full CardaLog Datalog surface (multi-goal rules, recursion,
NAF as first-class syntax, on-chain relational engine) is out of scope.

## 4. Planner string + EXPLAIN surface (CLOG-6, W11)

`explain_plan` emits a deterministic multi-line plan: header
`plan: rules=N`, per-rule head/arity/body-count/det, left-to-right goal
predicates with `not_` markers, rule `name=`, and mode marker
(`mode=ok` / `mode=err:CLOG-EXXXX`). Multi-rule plans carry mixed
markers. Not a cost model — tooling/LSP seed surface.

The W11 `EXPLAIN <pred>.` surface directive (`Surface.explain`) is the thin
text entry point for the CLOG-6 planner: it builds the fact base (saturating
with any `RULE`), runs `explain_goal` per atom of the explained relation
(decision ACCEPT/REJECT + witness per ground goal), and appends a one-line
`residual-path:` note naming the on-chain fold path `Surface.compile` would
take (`sum-threshold` / `naf-stand-in` / `rule-head`). It does NOT compile
UPLC and does NOT decide the sum-threshold outcome — `explain_goal` describes
goal MEMBERSHIP; the sum decision is a residual on-chain concern.

## 5. Open items for external review

- **Bounded closure soundness.** Confirm `HitBound` never overclaims
  `Converged`. Cycle-termination (expanded-set dedup) on pathological
  graphs.
- **Stratification completeness.** Seed enforces trivial stratification
  (negation only over extensional facts). Multi-stratum scheduler out of
  scope — **no on-chain relational engine exists**.
- **Witness trust boundary.** `witness_recheck` sole authority for label
  trust; no on-chain path accepts a label without re-derivation.
- **Aggregate semantics.** `sum_int_column` fails loud; bags are explicit
  via `assert_bag_fact` (not default).
- **Determinism.** `explain_plan` / `explain_goal` produce stable strings.
- **Out-modes / multi / nondet.** Deferred; only `In` + Det/SemiDet seed.
- **Residual fold bound (W6/W7/W9).** `compile_residual_sum_threshold`
  (W6), `compile_residual_conservation`, and
  `compile_residual_join_obligation` (W7), and
  `compile_residual_naf_stand_in` (W9) unroll each list-walk/build for
  N ≤ `max_residual_sum_n` (W6) / `max_residual_join_n` (W7, shared =
  8). W9 applies the same bound to BOTH the allow fold AND the forbid
  build. There is **no recursive on-chain fold**, **no `PERFORM
  VARYING`-style UPLC loop**, and **no multi-stratum UPLC engine**.
  Longer amount lists raise `Invalid_argument` rather than silently
  truncating or falling back to a host decision. A real on-chain
  relational/aggregation engine remains future work.
- **Surface grammar scope (W8/W9/W10).** `Surface`
  (`src/cardalog/surface.ml`) is a deliberately tiny line-oriented reader:
  `FACT`/`THRESHOLD`/`PREDICATE`/`COLUMN` (W8) plus `FORBID` (W9) plus a
  single-goal `RULE head(V) :- pred(V).` (W10), no multi-body joins, no
  negation as syntax, no recursion, no aggregates-as-syntax. W8 reaches
  exactly the W6 bounded scalar sum residual; W9 adds a `FORBID` directive
  that auto-routes to the NAF stand-in (§3.4) — a conjunction of an
  allow-sum fold and a forbid-bag `PNullList` null check; W10 adds a
  single-variable positive rule that the host resolves via the finite
  RelCore join, then feeds the derived head column to the SAME W6 fold
  (§3.5). These are stand-ins / slices, NOT a full Datalog surface (no `X
  >= 10` comparison, no negated goal as syntax, no multi-goal body, no
  recursion). A full CardaLog Datalog surface (rules, multi-stratum
  scheduler, on-chain relational engine) is out of scope.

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
- **W6 — residual bag/relation sum under BE-009 (list-walk fold):**
  - `"W6 residual sum-threshold (accept + reject) on-chain fold"`
  - `"W6 residual sum-threshold two bags (anti-theater)"`
  - `"W6 residual sum-threshold empty relation (0 in UPLC)"`
  - `"W6 amounts_of_column host projection"`
  - `"W6 residual sum-threshold bound (N > max rejects)"`
- **W7 — residual two-bag conservation / join-sum (two folds + PEq/PLte):**
  - `"W7 residual conservation (accept) two-fold PEq on-chain"`
  - `"W7 residual conservation (reject disagreeing totals)"`
  - `"W7 residual conservation two bags (anti-theater)"`
  - `"W7 residual join-obligation (accept) two-fold PLte on-chain"`
  - `"W7 residual join-obligation (reject) obligation > out"`
  - `"W7 residual conservation/join empty relations (0 == 0 / 0 <= 0)"`
  - `"W7 residual join bound (N > max rejects)"`
- **W8 — minimal surface facts → residual sum-threshold (BE-009):**
  - `"W8 surface parse basic (comments/blanks/order)"`
  - `"W8 surface parse multi-arg FACT"`
  - `"W8 surface parse directives (PREDICATE/COLUMN/0-arity)"`
  - `"W8 surface parse errors located + loud"`
  - `"W8 surface resolve missing threshold"`
  - `"W8 surface resolve missing predicate"`
  - `"W8 surface resolve defaults (pred=first FACT, col=0)"`
  - `"W8 surface resolve directives (PREDICATE/COLUMN override)"`
  - `"W8 surface residual accept/reject via Eval_reference"`
  - `"W8 surface residual COLUMN directive on-chain fold"`
  - `"W8 surface residual SET dedup reaches fold"`
  - `"W8 surface compile parse error raises Invalid_argument"`
- **W9 — residual NAF stand-in (sum-threshold AND forbid-bag null check):**
  - `"W9 residual NAF stand-in (accept) sum≥thr + empty forbid"`
  - `"W9 residual NAF stand-in reject (allow sum < threshold)"`
  - `"W9 residual NAF stand-in reject (forbid bag non-empty)"`
  - `"W9 residual NAF stand-in two forbid bags (anti-theater)"`
  - `"W9 residual NAF stand-in empty allow (0 ≥ 0 + empty forbid)"`
  - `"W9 residual NAF stand-in bound (N > max rejects)"`
- **W9 — surface residual NAF stand-in (FORBID directive):**
  - `"W9 surface NAF parse FORBID"`
  - `"W9 surface NAF parse FORBID error (non-ident)"`
  - `"W9 surface NAF resolve missing (THRESHOLD/allow/FORBID)"`
  - `"W9 surface NAF resolve defaults (allow=first FACT, forbid-col=0)"`
  - `"W9 surface NAF accept (sum≥thr + empty forbid) via Eval_reference"`
  - `"W9 surface NAF reject (forbid bag non-empty)"`
  - `"W9 surface NAF two forbid bags (anti-theater)"`
- **W10 — minimal RULE surface → finite host resolve → residual:**
  - `"W10 surface RULE parse (head/body pred + vars)"`
  - `"W10 surface RULE parse distinct vars"`
  - `"W10 surface RULE parse errors (located + loud)"`
  - `"W10 surface RULE empty body errors (located + loud)"` (W11 extra)
  - `"W10 surface RULE resolve missing (THRESHOLD/RULE)"`
  - `"W10 surface RULE resolve defaults (pred=head, col=0, derived ok/2)"`
  - `"W10 surface RULE accept (derived sum ≥ thr) via Eval_reference"`
  - `"W10 surface RULE reject (derived sum < thr)"`
  - `"W10 surface RULE two bodies (anti-theater)"`
  - `"W10 surface RULE AUDIT-honesty (no multi-stratum engine)"`
- **W11 — CLOG-6 EXPLAIN planner surface (host explain + residual note):**
  - `"W11 surface EXPLAIN parse (pred + line)"`
  - `"W11 surface EXPLAIN parse errors (located + loud)"`
  - `"W11 surface EXPLAIN tree (ACCEPT + residual-path note)"`
  - `"W11 surface EXPLAIN reject (REJECT + residual-path note)"`
  - `"W11 surface EXPLAIN residual paths (NAF + rule-head)"`
  - `"W11 surface EXPLAIN missing directive raises Invalid_argument"`
- **Witness trust (cross-cutting):**
  - `"CLOG-2 witness recheck hardening (label ≠ trust)"`
