# CardaLog — Audit Freeze (CLOG-7, W14)

This is the **freeze manifest** for the CardaLog relational frontend. It
exists to be an honest, greppable index of what is actually shipped under
`src/cardalog` + `test/cardalog` at the W14 freeze, with the residual
accept/reject paths named by their OUnit case labels and the open work
called out plainly. It is a manifest, not a finished external audit report
(the preview narrative lives in `AUDIT-PREVIEW.md`).

**Lane:** cardalog · ACL `src/cardalog` `test/cardalog` · `make test-cardalog`
· **W14 baseline:** 106 cases, all green (W13 was 100; +3 CLOG-4 witness
field tests, +3 CLOG-6 CLI tests at W14).
· **Tier-12 W1:** 114 cases, all green (W14 was 106; +5 L5 pluc-cost, +3 L2
SC-residual).

**Freeze version:** `cardalog 0.0.0` (the `language_version` embedded by
every compiled residual — see `language_version = "0.0.0"` in
`Relcore.compile_*`). This is the version string an external reviewer should
quote against the artifact. It is `0.0.0` because CardaLog is a prototype,
not a product release; bumping it is gated on closing the §4 open items.

## 0. W13 CLOG WP full-bar honesty table

Each CLOG-0…7 dossier work-package against the §25 / §3.3 "full bar", rated
`full` (meets the bar at W13) or `partial` (honest gap). Evidence is one
sentence (a shipped test or API); the open items live in §4 and §6.

| WP | Bar (dossier) | Status | Evidence (one sentence) |
|----|---------------|--------|-------------------------|
| **CLOG-0** | Typed facts, non-recursive rules, host interpreter, explain tree | **full** | `Relcore.explain_goal` emits a finite explain tree with `decision ACCEPT`/`REJECT` + a witness line on BOTH branches, asserted by `"CLOG-0 explain_goal host tree (ACCEPT + REJECT)"` and the W13 `"CLOG-4 explain_goal witness branches"` (the witness line on each branch). |
| **CLOG-1** | Modes + det/semidet (duplicate-derivation diagnostics if present) | **full** | `check_mode` enforces range-restriction + safe negation (`CLOG-E1004/1005`) and `check_determinism` rejects SemiDet-multi (`CLOG-E1208`) and Det-≠-1 (`CLOG-E1209`), asserted by `"CLOG-1 check_determinism"` + `"relcore mode check"`. |
| **CLOG-2** | RelCore → CPS; vault/policy UPLC; no unbounded Prolog | **full** | `compile_recovery_vault` + `compile_signer_role` lower finite joins to CPS → UPLC and accept/reject are verified observationally with `Eval_reference` (`"CLOG-2 recovery-vault policy compile+explain"`, `"CLOG-2 signer-role policy compile + Eval_reference"`); `saturate` raises on non-convergence (no unbounded search). |
| **CLOG-3** | Aggregates and bags (host + residual evidence) | **full** | host `count_atoms`/`sum_int_column` + bag `assert_bag_fact`/`count_bag_atoms`/`distinct_of` + W6/W7 **residual on-chain folds** that decide accept/reject by the runtime fold outcome (`"W6 residual sum-threshold (accept + reject) on-chain fold"`, `"CLOG-3 residual bag-multiplicity vs SET dedup"`); W13 adds the optional host `all_holds`/`any_holds` quantifier + `compile_quantifier`. |
| **CLOG-4** | Stratified negation + witnesses (host NAF + residual NAF stand-in) | **partial** | host stratified NAF (`rule_safe`/`rule_eligible`, `not_holds`, trivial stratification) + the W9 residual NAF stand-in (`compile_residual_naf_stand_in`) now explicitly named as a **two-stratum stand-in** at W14: stratum 0 = allow-bag sum fold (`addInteger`/`lessThanEqualsInteger`), stratum 1 = forbid-bag `nullList` NAF check. The W14 witness-field tests prove EACH stratum drives the outcome independently. **partial** because there is **no multi-stratum on-chain engine** — a full Datalog NAF surface (`X >= 10`, negation-as-syntax, multi-stratum scheduler) is out of scope (§4). |
| **CLOG-5** | Bounded recursion / closure (host bound + residual decision) | **full** | `bounded_reachability`/`bounded_closure` BFS over a finite edge relation with an honest `Converged`/`HitBound` status (cycle-no-hang), and `compile_delegation_reach` lowers the bounded decision to a plain residual; a too-tight bound rejects via `"CLOG-5 delegation-reach policy compile + Eval_reference"` (depth-1 too tight). |
| **CLOG-6** | Planner / EXPLAIN tooling surface | **partial** | `Relcore.explain_plan` emits a deterministic multi-line planner string and `Surface.explain` answers an `EXPLAIN <pred>.` directive host-side (`"CLOG-6 explain_plan planner string"`, `"W11 surface EXPLAIN tree"`); W14 ships a real **`cardalog` CLI** (`public_name`, `cardalog_main.ml`) with `explain`/`compile`/`version` driving those APIs, asserted by `"CLOG-6 cardalog CLI version/explain/compile (API + binary)"`; **partial** because this is a programmatic + CLI tooling surface, **not an LSP** integration — a language-server driver is future work (§4). |
| **CLOG-7** | Audit preview + AUDIT-FREEZE manifest | **partial** | this file (`AUDIT-FREEZE.md`) + `AUDIT-PREVIEW.md` are the self-authored freeze manifest and preview; W14 declares the freeze a **review candidate** (`external review: candidate ready` below) per the dossier bar (full external sign-off still open). **partial** because **external review is not done** — every box in the §6 external-review checklist is empty, and `pluc` cost/cardinality is deferred. |

Net: CLOG-0/1/2/3/5 meet the full bar; CLOG-4/6/7 are honestly partial
(multi-stratum engine / CLI-not-LSP / external sign-off respectively). No W14
work claims a programme goal complete.

## 1. The model in one paragraph

A CardaLog policy is reduced **host-side** to either (a) a single boolean
(`compile_decision`), or (b) an **amount column** projected from a finite
relation (`amounts_of_column`). The host does the finite relational work
(facts + acyclic rules via nested-loop join / `saturate`, closed-world
negation, bounded transitive closure). The on-chain residual is always one
of:

- a plain `halt unit` / `error` decision program (host-decided boolean); or
- a **bounded list-walk fold** (`mkCons`/`headList`/`tailList`/`unIData`/
  `addInteger` + `lessThanEqualsInteger`, unrolled for N ≤ 8) that decides
  accept/reject **on-chain** — the outcome is the runtime result of the fold,
  never a host constant.

There is **no relational engine, no trail, no choicepoint stack, no search,
no recursion, and no multi-stratum scheduler on-chain**. That is the central
honesty claim of this freeze.

## 2. Residual paths — shipped test anchors

OUnit case labels in `test/cardalog/test_cardalog.ml` (the strings in the
`suite` list). Grep these verbatim. Each residual path is covered by an
accept/reject pair plus anti-theater and bound cases, verified
observationally with `Eval_reference`.

### 2.1 W6 — residual bag/relation sum (BE-009 list-walk fold)

Outcome decided on-chain by `List Data` fold + `PLte threshold sum`.

- `"W6 residual sum-threshold (accept + reject) on-chain fold"`
- `"W6 residual sum-threshold two bags (anti-theater)"`
- `"W6 residual sum-threshold empty relation (0 in UPLC)"`
- `"W6 amounts_of_column host projection"` (host projection only)
- `"W6 residual sum-threshold bound (N > max rejects)"`
- `"CLOG-3 residual bag-multiplicity vs SET dedup (on-chain fold)`
  (W12 — identical tuples under BAG vs SET semantics reach different
  on-chain fold outcomes; multiset cardinality is not lost at the
  `amounts_of_column` projection boundary)

### 2.2 W7 — residual two-bag conservation / join-sum (two folds + PEq/PLte)

Outcome decided on-chain by TWO folds compared with `PEq` (conservation) or
`PLte` (join-obligation).

- `"W7 residual conservation (accept) two-fold PEq on-chain"`
- `"W7 residual conservation (reject disagreeing totals)"`
- `"W7 residual conservation two bags (anti-theater)"`
- `"W7 residual join-obligation (accept) two-fold PLte on-chain"`
- `"W7 residual join-obligation (reject) obligation > out"`
- `"W7 residual conservation/join empty relations (0 == 0 / 0 <= 0)"`
- `"W7 residual join bound (N > max rejects)"`

### 2.3 W9 — residual NAF stand-in (sum-threshold AND forbid-bag null check)

Outcome decided on-chain by the CONJUNCTION of an allow-sum fold
(`PLte threshold sum`) and a forbid-bag `PNullList` null check (accept iff
the forbidden bag is empty). Host projects two columns; it computes no
boolean.

- `"W9 residual NAF stand-in (accept) sum≥thr + empty forbid"`
- `"W9 residual NAF stand-in reject (allow sum < threshold)"`
- `"W9 residual NAF stand-in reject (forbid bag non-empty)"`
- `"W9 residual NAF stand-in two forbid bags (anti-theater)"`
- `"W9 residual NAF stand-in empty allow (0 ≥ 0 + empty forbid)"`
- `"W9 residual NAF stand-in bound (N > max rejects)"`

### 2.4 W10 — minimal RULE surface → finite host resolve → residual

A `RULE head(V) :- body_pred(V).` directive is resolved HOST-SIDE by the
finite RelCore join (`saturate` / `derive_rule`), then the DERIVED head
column feeds the SAME W6 fold. The host does the finite derivation; the
accept/reject OUTCOME is still decided on-chain by the fold + `PLte`.

- `"W10 surface RULE parse (head/body pred + vars)"`
- `"W10 surface RULE parse distinct vars"`
- `"W10 surface RULE parse errors (located + loud)"`
- `"W10 surface RULE empty body errors (located + loud)"` (W11 extra negative)
- `"W10 surface RULE resolve missing (THRESHOLD/RULE)"`
- `"W10 surface RULE resolve defaults (pred=head, col=0, derived ok/2)"`
- `"W10 surface RULE accept (derived sum ≥ thr) via Eval_reference"`
- `"W10 surface RULE reject (derived sum < thr)"`
- `"W10 surface RULE two bodies (anti-theater)"`
- `"W10 surface RULE AUDIT-honesty (no multi-stratum engine)"`

### 2.5 W8 — surface facts → residual sum-threshold (BE-009)

The thin text surface (`FACT`/`THRESHOLD`/`PREDICATE`/`COLUMN`) that reaches
the W6 fold. NAF-surface anchors (`FORBID`) and rule-surface anchors
(`RULE`) live in §3.4 / §3.5 of `AUDIT-PREVIEW.md`.

- `"W8 surface residual accept/reject via Eval_reference"`
- `"W8 surface residual COLUMN directive on-chain fold"`
- `"W8 surface residual SET dedup reaches fold"`
- `"W8 surface compile parse error raises Invalid_argument"`

### 2.6 W13 additions — CLOG-4 witness branches + CLOG-3 all/any quantifier

Two targeted slices advancing the CLOG-0…7 dossier bars without changing
any frozen residual path (W6/W7/W9/W10 stay untouched):

- **CLOG-4 explain witness branches.** A dedicated OUnit asserting BOTH
  branches of the host `explain_goal` tree for the `safe`/1 and `eligible`/1
  stratified-NAF rules: ACCEPT carries `decision ACCEPT` + a `witness
  witness:safe(alice)` line; REJECT carries `decision REJECT` + a `witness
  witness:missing:safe(bob)` line. The existing NAF residual tests asserted
  only the ACCEPT decision line; this names the witness line on both branches
  in the one place both appear together. Not a multi-stratum on-chain engine.
- **CLOG-3 host all/any quantifier.** `all_holds` / `any_holds` reduce a
  finite boolean-flag relation to a single bool (dossier §8.3 all/any);
  `compile_quantifier` lowers an `` `All `` / `` `Any `` verdict to a plain
  accept/reject residual via `compile_decision` (host-decided boolean; the
  on-chain aggregate story stays the W6/W7 fold). Closed-world (all vacuously
  true on empty, any vacuously false), fails loud on a non-`TBool` /
  out-of-range column.

Anchors (grep verbatim):

- `"CLOG-4 explain_goal witness branches (ACCEPT witness / REJECT missing)"`
- `"CLOG-3 all_holds (universal over finite relation)"`
- `"CLOG-3 any_holds (existential over finite relation)"`
- `"CLOG-3 all/any fail loud (non-TBool + out-of-range)"`
- `"CLOG-3 quantifier policy (any accept / all reject) via Eval_reference"`

### 2.7 W14 additions — CLOG-4 two-stratum witness FIELDS

A targeted slice advancing CLOG-4 without changing any frozen residual path
(W6/W7/W9/W10 stay untouched; the residual NAF stand-in itself is unchanged
— only its two-stratum structure is now named in tests):

- **CLOG-4 stratified-negation witness FIELDS.** The residual NAF stand-in
  (`compile_residual_naf_stand_in`) encodes a TWO-STRATUM decision as two
  on-chain witness fields, neither of which is a host-decided boolean:
  - **stratum 0 — allow-bag sum.** the allow column is folded on-chain via
    `mkCons`/`iData`/`addInteger` and compared with `lessThanEqualsInteger`
    against the threshold (positive stratum).
  - **stratum 1 — forbid-bag NAF null-check.** the forbid column is built
    as a `List Data` and tested with `nullList` (accept iff the bag is
    empty — closed-world negation-as-failure; negative stratum).

  Three W14 tests name both fields and prove the decision is driven by EACH
  stratum independently: flipping only the forbid bag (sum held) flips the
  outcome; flipping only the threshold (forbid held empty) flips the
  outcome. This is the dossier CLOG-4 bar met by host stratified + residual
  NAF — NOT a multi-stratum engine.

Anchors (grep verbatim):

- `"CLOG-4 residual NAF two-strata witness fields (stratum0 + stratum1)"`
- `"CLOG-4 residual NAF stratum-1 witness drives reject (sum held)"`
- `"CLOG-4 residual NAF stratum-0 witness drives reject (forbid held)"`

### 2.8 Tier-12 W1 — L2 SC residual relations + L5 pluc costs

A targeted slice advancing the Tier-1/2 residual goal WITHOUT changing any
frozen residual path (W6/W7/W9/W10 stay untouched):

- **L2 — SC residual relations (field-dependent CEK).** A new residual
  `Relcore.compile_residual_sc_sum_threshold` / `eval_residual_sc_sum_threshold`
  projects the **redeemer** off the shared `Kernel.Sc_fixture` ScriptContext
  `Data` blob **AT UPLC RUNTIME** (via BE-009 `unConstrData`/`sndPair`/
  `headList`/`tailList`/`unIData`/`lessThanEqualsInteger`) and accepts iff
  `threshold ≤ redeemer_int`. This advances the W6/W7 residuals past the
  host-built `[List Data]`: the decision term no longer folds a host constant
  but reads a fixture field off the SC blob, so two SC blobs with different
  redeemer fields yield opposite outcomes under
  `Eval_reference.evaluate_validator_with_data` (the anti-theater bar for
  field-dependent CEK). Stamped `language_id = "cardalog"`. This is the
  CardaLog SC residual relations path; it uses the BE-009 fragment only
  (no on-chain relational engine). The full L2 bar (multi-field / list-walk
  over SC outputs) is **partial** until the BE-009 `unListData`/`chooseData`
  fragment lands, since the SC `outputs` list is `Data (DataList …)` not a
  walkable `List` constant; the redeemer axis is the residual that ships now.
- **L5 — pluc ledger-cost measurement on residual UPLC.** `Relcore.pluc_cost`
  (`{cpu; mem}`) + `pluc_on_path` / `parse_pluc_cost` / `pluc_cost_of_uplc`
  / `pluc_cost_of_outcome` / `pluc_cost_of_residual` / `string_of_pluc_cost`
  measure Cardano execution units via `pluc --costs-stdout` — the metric CABOL
  performance is measured in (CPU steps + memory units, not wall-clock compile
  time). `pluc_cost_of_residual` measures the canonical W7 conservation
  residual; pluc-dependent tests **skip (not fail)** when `pluc` is absent
  (family honesty convention). On a machine with pluc, the conservation
  residual measures a real `{cpu; mem}` pair (the UPLC parses + reduces under
  pluc — real UPLC, not just bracket text). Mirrors the PasCard / AdaBasic /
  Karda `pluc_cost` shape so the four lanes share one cost-line grammar.
  **REPAIR1:** when pluc is present, `l5_assert_some_cost` now requires
  `cpu > 0` AND `mem > 0` (not merely `Some`), matching the family bar.

Anchors (grep verbatim):

- `"L2 SC residual accept/reject via evaluate_validator_with_data"`
- `"L2 SC residual flips on redeemer (anti-theater)"`
- `"L2 SC residual UPLC no host constant (BE-009 builtins)"`
- `"L5 parse pluc cost (both axes)"`
- `"L5 parse pluc cost (large values)"`
- `"L5 parse pluc cost garbage → None"`
- `"L5 string_of_pluc_cost rendering"`
- `"L5 pluc cost of residual conservation (skip if no pluc)"`

## 3. CLOG-6 planner surface (W11) — EXPLAIN

`Surface.explain` answers an `EXPLAIN <pred>.` directive HOST-SIDE: it
builds the fact base (saturating with any `RULE`), runs `Relcore.explain_goal`
per atom of the explained relation (decision ACCEPT/REJECT + witness per
ground goal), and appends a one-line `residual-path:` note naming the fold
path `Surface.compile` would take (`sum-threshold` / `naf-stand-in` /
`rule-head`). It does NOT compile UPLC and does NOT decide the sum-threshold
outcome — `explain_goal` describes goal MEMBERSHIP; the sum decision is a
residual on-chain concern. `Relcore.explain_plan` (CLOG-6 seed) emits a
deterministic multi-line plan over a rule set (`mode=ok` / `mode=err:CLOG-EXXXX`).

- `"CLOG-6 explain_plan planner string"` (incl. multi-rule + mode-err)
- `"W11 surface EXPLAIN parse (pred + line)"`
- `"W11 surface EXPLAIN parse errors (located + loud)"`
- `"W11 surface EXPLAIN tree (ACCEPT + residual-path note)"`
- `"W11 surface EXPLAIN reject (REJECT + residual-path note)"`
- `"W11 surface EXPLAIN residual paths (NAF + rule-head)"`
- `"W11 surface EXPLAIN missing directive raises Invalid_argument"`

### 3.1 W14 — `cardalog` CLI (CLOG-6 tooling driver)

A real `cardalog` executable (`public_name cardalog`, `cardalog_main.ml`)
drives the same public APIs the tests use directly. It is a thin dispatch +
I/O layer over `Surface.explain` (host tree) and `Surface.compile` (residual
UPLC); the residual's accept/reject outcome is still decided on-chain by the
fold, never a host constant. Three subcommands:

```text
cardalog explain FILE                # host EXPLAIN tree + residual-path note
cardalog compile FILE [-o OUT.uplc]  # residual UPLC (stdout or -o)
             [--source-map]
cardalog version
```

`explain` is a planner/diagnostic surface: it prints the `Surface.explain`
decision tree (ACCEPT/REJECT + witness per goal, `residual-path:` note). It
does NOT compile UPLC and does NOT decide the on-chain sum-threshold outcome.
`compile` runs `Surface.compile` and writes the residual UPLC. A parse /
resolve error prints a located message and exits non-zero (`Invalid_argument`
convention). This is NOT an LSP — a language-server driver is future work (§4).

- `"CLOG-6 cardalog CLI version (API + binary)"`
- `"CLOG-6 cardalog CLI explain (API + binary)"`
- `"CLOG-6 cardalog CLI compile (API + binary)"`

## 4. Open items — NOT in this freeze

These are deliberately out of scope at W14 and are the honest boundary of
what the residual tests cover (they are why CLOG-4/6/7 are `partial` in §0):

- **No multi-stratum on-chain engine (CLOG-4 partial).** There is no UPLC
  relational interpreter, no recursion, no choicepoints, no `PERFORM
  VARYING`-style on-chain loop. The W10 RULE is resolved host-side; the
  residual is a plain W6 fold over the derived head column. The W9/W14 NAF
  stand-in residualises negation as a **two-stratum stand-in**: stratum 0
  (allow-bag sum fold + `lessThanEqualsInteger`) AND stratum 1 (forbid-bag
  `nullList` check) — NOT a stratified-negation scheduler. The W14 witness
  fields prove each stratum drives the outcome independently (§2.7).
  Verified by `"W10 surface RULE AUDIT-honesty (no multi-stratum engine)"`
  (the residual lacks `saturate` / `derive_rule` markers and carries only
  the scalar fold builtins). A real on-chain relational engine and a
  multi-stratum scheduler remain future work; the two-stratum stand-in is
  the dossier bar, not full Prolog.
- **No LSP for the planner (CLOG-6 partial).** `explain_plan`,
  `Surface.explain`, and the W14 `cardalog` CLI (§3.1) are a programmatic +
  CLI tooling surface; no language-server (LSP) driver is wired at W14.
- **No external audit sign-off (CLOG-7 partial).** This file is a
  self-authored manifest; at W14 it declares the freeze a **review
  candidate** (per the dossier bar), but the §6 checklist still records,
  not closes, the external-review gap. `pluc` cost/cardinality is deferred
  (see `lode/STATE.md`).
- **Residual fold bound (W6/W7/W9/W10).** `compile_residual_sum_threshold`,
  `compile_residual_conservation`, `compile_residual_join_obligation`, and
  `compile_residual_naf_stand_in` unroll each list-walk/build for
  N ≤ `max_residual_sum_n` / `max_residual_join_n` (= 8). Longer amount
  lists raise `Invalid_argument` rather than silently truncating or falling
  back to a host decision. There is no recursive on-chain fold.
- **Surface grammar scope.** `Surface` is a deliberately tiny line-oriented
  reader: `FACT`/`THRESHOLD`/`PREDICATE`/`COLUMN` (W8) + `FORBID` (W9) + a
  single-goal `RULE head(V) :- pred(V).` (W10) + `EXPLAIN <pred>.` (W11, host
  planner). No `X >= 10` comparison, no negated goal as syntax, no multi-goal
  body, no recursion, no aggregates-as-syntax. A full CardaLog Datalog
  surface is future work.
- **Out-modes / multi / nondet.** Deferred; only `In` + Det/SemiDet seed.

## 5. Verify

```
make test-cardalog      # 114 cases, all green at Tier-12 W1 (was 106 at W14)
```

See `AUDIT-PREVIEW.md` for the narrative preview (§3.1–§3.5 residual paths,
§4 planner, §5 open items, §6 full test-name anchors).

## 6. External review checklist — candidate ready, sign-off open

**External review: candidate ready (W14).** This freeze meets the dossier
CLOG-7 bar as a **review candidate**: every residual path has accept/reject
+ anti-theater + bound coverage verified observationally with
`Eval_reference` (§2), the two-stratum NAF stand-in is named by witness
fields (§2.7), and the `cardalog` CLI exposes the planner/compile surface
(§3.1). Full independent sign-off is **not yet done** — the dossier bar is
the freeze-candidate, not external sign-off, and the boxes below remain
empty until that review lands.

This freeze is a **self-authored manifest**, not an external sign-off. The
following checklist records what an independent Datalog/Mercury + Cardano
reviewer must still do before this prototype can be called audited. **Every
box is empty at W14** — recording the gap, not closing it.

- [ ] **Semantics spec.** A written operational semantics for the finite
      RelCore join / `saturate` / closed-world NAF, reviewed against a
      reference Datalog or Mercury semantics (dossier §25 CLOG-7).
- [ ] **No on-chain Prolog.** Independent confirmation that the residual is
      only `halt unit`/`error` or a bounded list-walk fold, with no
      relational engine / recursion / choicepoint stack on-chain (§1 claim).
- [ ] **Stratified negation.** Review that all negation is ground and ranges
      only over extensional facts; no recursion through negation (§2.3, §4).
- [ ] **Modes + determinism.** Review `check_mode` (`CLOG-E1004/1005`) and
      `check_determinism` (`CLOG-E1208/1209`) against the declared modes.
- [ ] **Witness ≠ trust.** Review `witness_recheck` adversarial suite
      (stale base, wrong args, wrong predicate, missing→success, garbage)
      — a label carries no trust by itself.
- [ ] **Bounded folds.** Review that residual folds unroll for N ≤ 8 and
      raise `Invalid_argument` beyond it (no silent truncation, no host
      fallback).
- [ ] **Cost / cardinality.** Residual cost measured under `pluc` for the W7
      conservation residual (`pluc_cost_of_residual`, Tier-12 W1 L5); pluc-
      dependent tests skip when `pluc` is absent. **Join-cardinality** report
      and per-path cost across all residual shapes (W6/W7/W9/W10/SC) remains
      future work — L5 ships the cost-measurement surface, not a full
      cardinality/cost-budget report.
- [ ] **Fuzzing / adversarial corpus.** Witness + residual adversarial
      corpus beyond the OUnit anchors (dossier §25 CLOG-7).
