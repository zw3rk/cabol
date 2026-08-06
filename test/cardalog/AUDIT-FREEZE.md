# CardaLog — Audit Freeze (CLOG-7, W12)

This is the **freeze manifest** for the CardaLog relational frontend. It
exists to be an honest, greppable index of what is actually shipped under
`src/cardalog` + `test/cardalog` at the W12 freeze, with the residual
accept/reject paths named by their OUnit case labels and the open work
called out plainly. It is a manifest, not a finished external audit report
(the preview narrative lives in `AUDIT-PREVIEW.md`).

**Lane:** cardalog · ACL `src/cardalog` `test/cardalog` · `make test-cardalog`
· **W12 baseline:** 95 cases, all green.

**Freeze version:** `cardalog 0.0.0` (the `language_version` embedded by
every compiled residual — see `language_version = "0.0.0"` in
`Relcore.compile_*`). This is the version string an external reviewer should
quote against the artifact. It is `0.0.0` because CardaLog is a prototype,
not a product release; bumping it is gated on closing the §4 open items.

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

## 4. Open items — NOT in this freeze

These are deliberately out of scope at W12 and are the honest boundary of
what the residual tests cover:

- **No multi-stratum on-chain engine.** There is no UPLC relational
  interpreter, no recursion, no choicepoints, no `PERFORM VARYING`-style
  on-chain loop. The W10 RULE is resolved host-side; the residual is a plain
  W6 fold over the derived head column. Verified by
  `"W10 surface RULE AUDIT-honesty (no multi-stratum engine)"` (the residual
  lacks `saturate` / `derive_rule` markers and carries only the scalar fold
  builtins). A real on-chain relational engine remains future work.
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
make test-cardalog      # 95 cases, all green at W12
```

See `AUDIT-PREVIEW.md` for the narrative preview (§3.1–§3.5 residual paths,
§4 planner, §5 open items, §6 full test-name anchors).

## 6. External review checklist — empty

This freeze is a **self-authored manifest**, not an external sign-off. The
following checklist records what an independent Datalog/Mercury + Cardano
reviewer must still do before this prototype can be called audited. **Every
box is empty at W12** — recording the gap, not closing it.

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
- [ ] **Cost / cardinality.** Residual cost + join-cardinality report under
      `pluc` once available (currently deferred — see `lode/STATE.md`).
- [ ] **Fuzzing / adversarial corpus.** Witness + residual adversarial
      corpus beyond the OUnit anchors (dossier §25 CLOG-7).
