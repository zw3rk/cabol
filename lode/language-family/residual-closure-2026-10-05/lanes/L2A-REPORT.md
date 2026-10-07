# L2A — cardalog aggregate relations ×4 (count/2, sum/3 on the check route)

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-l2a-res01`, branch `family/l2a-res01`,
branch point = R0 baseline HEAD `c28eeb4ee`. Worker: GLM-5.3-Flash.

## Summary

The CLG-11 bounded aggregates `count/2` and `sum/3` are now carried by the
base `cardalog check` route on the locked module surface, with the mode law
enforced by located diagnostics, and all four lane rows re-gated to
`accepted`:

| unit | disposition | route | manifest evidence |
|---|---|---|---|
| CU-032-cardano-foundation-template-simple-walle | accepted | exit 0 | count over `owner_signed/2` at 80:5 |
| CU-040-cardano-foundation-template-vault-scalus | accepted | exit 0 | count over `tx_output/2` at 146:5, sum over `tx_output/2` at 148:5 |
| CU-144-plutus-apps-use-case-multisig | accepted | exit 0 | count over `multisig_present/2` at 108:5 |
| CU-214-reward-governance-votes | accepted | exit 0 | count over `tx_output/2` at 233:5 |

The class card's diagnosis held exactly: the head shapes already parsed —
the sole blocker was the `count`/`sum` goal refusal in the locked reader
(`src/cardalog/locked_surface.ml`, former `parse_goal` aggregate guard).
Lowering stays closed: `cardalog compile` still refuses locked modules
(CLOG-LOCKED-ROUTE), so every accepted row remains
`accepted-pending-route` (A6) for lowering; the route landing here is the
check route only.

Commits on `family/l2a-res01`:
1. `7a833179a` — the aggregate landing (checker + tests).
2. `4a187b7e7` — the four artifact re-gates + provenance.
3. (this commit) — lane report + dispositions.

## What landed (semantics of the new surface)

`count(Rel(args), Total)` and `sum(Rel(args), Value, Total)` in rule and
entry bodies of locked modules (`src/cardalog/locked_surface.ml`):

| Law | Enforcement | Diagnostic |
|---|---|---|
| The counted goal is a plain relation call; reserved builtins refuse as targets | parse, located at the inner token | `CLOG-LC2-E-PARSE` |
| Aggregate over a relation defined by another aggregate rule | checked, at the counted goal | `CLOG-E3021` |
| Result must be a named fresh variable; binds integer; never `_`; sum total distinct from its value | checked, at the result term | `CLOG-E3019` |
| Result freshness exception: the clause's own declared **Out** head variable is producible (the FC03 producer shape `threshold_met(Count) :- count(present(_), Count), 2 <= Count.`) | checked | acceptance |
| `sum` value: fresh, occurs exactly once in the counted goal, at an integer **Out** column (In column and non-integer columns refuse) | checked, at the value term | `CLOG-E3020` |
| Aggregate-local scope: the counted goal is checked in a child scope — outer bindings flow in as **filters** (the CU-040 bound owner key at a payee column), the goal's own Out bindings never leak outward (a later use of a sum's per-row value is refused unbound-before) | checked, at the leaking use | `CLOG-E3009` |
| Determinism: count/2 and sum/3 always yield exactly one result; empty enumeration → count 0 / sum 0 | recorded register law; numeric semantics pinned on the typed reference route (see tests) | — |
| Reserved names: no `:- predicate(count/…)` (pre-existing) and no clause/fact definitions under `count`/`sum`/`mul`/`div`/`mod` | checked, at the clause head | `CLOG-E3006` |
| Counted goals count as call edges: acyclicity (`CLOG-E3016`) and traversal-bound usage (LD-D2 `CLOG-E3005`) see through aggregates | walker extension | — |
| Malformed shapes (wrong arities, non-variable result) | parse, located | `CLOG-LC2-E-PARSE` |
| The check manifest (`cardalog.locked.manifest.v1`) records every aggregate as `{goal, relation, line, column}` (additive key) | `summary.aggregates` | — |

Additivity: the aggregate parse/check fires only inside the locked reader
(`has_module_skeleton` gate), and only for sources using the new forms; the
pre-lock typed route (`syntax.ml`), the narrowing routes, and every
non-aggregate locked program are untouched (sweep: 150/154 cardalog rows
HOLD).

## Per-class verdict (CLG-11, 4/4 rows)

- **Accepted — CU-032, CU-144** (count thresholds): the artifacts already
  carried the sanctioned shape; clause bodies unchanged. The count runs over
  a bounded helper (`owner_signed/2`, `multisig_present/2` walking the
  structurally bounded `tx_signer/2`) and the single threshold comparison
  follows after grounding.
- **Accepted — CU-040** (count + sum finalize leg): the bound owner key from
  the datum head filters both enumerated goals; the sum value sits at
  `tx_output/2`'s integer Out column; the total compares against the datum
  amount. Unchanged body.
- **Accepted — CU-214** (recover-leg exactly-one-output count): required one
  mode-correcting rewrite (below). The count goal
  `count(tx_output(_, _), OutputCount)` plus `OutputCount <= 1` and the
  `owner_pkh(Pkh), tx_output(Pkh, _)` join encode the source's
  exactly-one-owner-output policy; unchanged after the declaration fix.
- No row is `recorded-gap`. No refusal was forced: the one diagnostic the
  artifacts still hit after the landing (CU-214, `CLOG-E3009` at 231:15) was
  a real mode error in the artifact — `owner_pkh/1` declared `in` while the
  clause produces the deployed owner key with a fresh variable (the
  QR-registered CU-136/CU-212 class, masked until the count goal checked).
  The declaration was flipped to `out` (LD-D3 producer law); the recover
  clause body is byte-identical.

## Test evidence (all run this session, serialized)

New suite `test/cardalog/test_locked_aggregates.ml` (22 tests, registered in
`test/cardalog/dune`, `OUNIT_RUNNER=sequential`):

```
$ DUNE_CACHE=enabled direnv exec . dune runtest test/cardalog -j 1
Ran: 22 tests in: 0.01 seconds.      # L2a locked-route aggregates — OK
Ran: 36 tests in: 0.36 seconds.      # qr-locked-route — OK (flipped pin included)
… (no FAILED/Error lines in the whole test/cardalog tree)
```

Evidence classes: (a) check-positive sanctioned shapes (helper-fact count
with threshold compare, CU-040 count+sum over the imported `tx_output/2`
with a bound filter, traversal-bound-used-via-aggregate-inner-call);
(b) value-level cross-stratum — the aggregate SEMANTICS the locked shapes
sanction execute on the typed reference route with concrete numbers:
grouped count over facts → `[0; 2]`, keyed sum over the concrete output
fixture (5,7 | 7) → `[7; 12]`; the locked route gates exactly those shapes
as locked modules; (c) located refusals with exact spans, e.g.

```
count result `_`              → CLOG-E3019 (body line, col of the `_`)
count result bound-before     → CLOG-E3019 "already bound before the `count` goal"
count over tally/1 (defined
  by an aggregate rule)       → CLOG-E3021 naming "tally/1"
count(count(owner(_), I), T)  → CLOG-LC2-E-PARSE at the inner `count` token
sum(mul(2, 3, P), P, T)       → CLOG-LC2-E-PARSE at the inner `mul` token
sum value absent / at a
  payment_key_hash Out column → CLOG-E3020 naming the column type
sum total = value / bound-
  before                      → CLOG-E3019
aggregate-local leak
  (`Paid >= 1` after the sum) → CLOG-E3009 unbound-before
fact `count(zap, 1).`         → CLOG-E3006 "reserved"
count(owner(_)) / sum(..., V) → CLOG-LC2-E-PARSE at the offending token
count(owner(_), 3)            → CLOG-LC2-E-PARSE at the `3`
```

Flipped pin (sanctioned by the WO — this lane lands the very construct the
old test pinned as refused): `test_locked_route.ml`
`test_aggregate_refused_located` → `test_aggregate_sanctioned_shape_accepted`
(same source; now asserts ACCEPT plus the manifest record at its exact
position). The arithmetic-refusal and all other QR pins are untouched and
pass.

Full-tree gate (serialized, `DUNE_CACHE=enabled direnv exec . dune test -j 1`,
log `/tmp/l2a-dune-test.log`): exit 1 with EXACTLY the 17 recorded base
signatures (`lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`)
— `comm` of the lane's `suite:case` set against the base record is empty in
both directions (17 = 17). No new failing signature; the red is the
documented pre-existing base red.

## Route evidence (canonical route form, this worktree)

```
$ DUNE_CACHE=enabled direnv exec . dune exec cardalog -- check <artifact>   # per row
CU-032… exit=0  aggregates=[{"goal":"count","relation":"owner_signed/2","line":80,…}]
CU-040… exit=0  aggregates=[{"goal":"count",…146:5},{"goal":"sum",…148:5}]
CU-144… exit=0  aggregates=[{"goal":"count","relation":"multisig_present/2","line":108,…}]
CU-214… exit=0  aggregates=[{"goal":"count","relation":"tx_output/2","line":233,…}]
```

Baseline (same four rows, controller checkout at the identical branch-point
HEAD `c28eeb4ee`): exit 1 on each with
`CLOG-LC2-E-PARSE: … aggregate `count` is not accepted on the locked module
surface …` at the class card's lines (79 / 145 / 106 / 229).

## Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— identical before and after (recorded in full at the top of this session's
transcript; clog pin `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`
matches `manifest.json`). Five locked-fixture route exits, before (controller
binaries, read-only run at the same R0 HEAD) and after (lane binaries at lane
HEAD): `cabol parse` 0, `pascard parse` 0, `adabasic parse` 0,
`karda check` 0, `cardalog check` 0 — bytes and exits unchanged.

## Route sweep

```
$ python3 scripts/test/family/route_sweep.py --langs cardalog --out /tmp/l2a-sweep-cardalog.jsonl
sweep: 154 rows  HOLD 150  IMPROVE 4  REGRESS 0
```

The 4 IMPROVE rows are exactly this lane's four units (recorded
`parse-rejected-route-prelock` → current exit 0); zero REGRESS. Other
languages untouched (no source changes outside `src/cardalog/` and this
lane's four `.clog` artifacts).

## Uncertainties / findings

1. **CU-214 mode flip** is the one artifact behavior change; it is recorded
   in the unit's VERIFICATION provenance and the dispositions note. The
   pre-flip clause could never have passed any mode-checking route (fresh
   variable at a declared `in` position), so the acceptance relation against
   the source is unchanged.
2. **Filter-at-Out columns**: the locked route's established mode flow
   treats a bound variable at an Out column as a filter (that is how
   `tx_signer(TxInfo, Owner)` filters in `owner_signed`); the aggregate law
   inherits it, so `count(tx_output(Owner, _), C)` with a bound `Owner`
   counts outputs TO the owner — the CU-040 policy. This is intentionally
   NOT the typed route's stricter "Count Out columns must be `_`" scheduler
   law (planner_aggregate `CLOG-E2409`), which has no locked-surface
   spelling for a keyed count and would have forced a policy change.
   Noted for the eventual lowering design.
3. **Determinism wording**: count/2 and sum/3 yield exactly one result
   (empty enumeration → 0 / 0). The corpus artifacts declare their
   aggregate-bearing helpers `semidet` (at-most-one), which remains true;
   the register proposal records the builtins' own `det` contract.
4. **Value-level scope**: the check route is a well-formedness route (no
   evaluation, no UPLC for locked modules — compile refuses, A6). The
   numeric semantics of the sanctioned shapes are therefore evidenced on
   the typed reference route (reference executor, concrete fixtures), and
   the locked-route tests pin the mode/grounding law plus manifest
   evidence. No UPLC golden exists for aggregates on locked modules — that
   is the A6 lowering boundary, unchanged by this lane.
5. The stale pre-landing VERIFICATION `## cardalog` sections (which
   recorded an even older `invalid character '['` state) were re-gated at
   the lane HEAD with the current manifest; historical lane-uncertainty
   paragraphs were left as written.

## REGISTER PROPOSAL

Controller-owned file; numbering assumes same-stage siblings may race.

Amendment to `sections/cardalog.md` — replace CLG-11's **Caveat** sentence
("count/2/sum/3 are attested only on the pre-lock example surface; the
locked fixture itself demonstrates no aggregate form — an aggregate-bearing
artifact notes its pending-route status in LIMITATIONS.md (A6)") with:

> **Route status (L2a, residual-closure 2026-10-05):** the base
> `cardalog check` route carries the bounded aggregates on the locked
> module surface. The locked fixture itself still demonstrates no aggregate
> form; lowering remains accepted-pending-route (A6) — `cardalog compile`
> still refuses locked modules.

and append to CLG-11:

> **Check-route aggregate law (L2a).** The counted goal of
> `count(G, Total)` / `sum(G, Value, Total)` is an ordinary relation call in
> an aggregate-local scope: outer bindings flow in as filters, and G's own
> Out bindings never leak outward. `Total` (and the sum total) is a fresh
> named integer variable — never `_`, never already bound (`CLOG-E3019`) —
> except that it may be the clause's own declared Out head variable (the
> FC03 producer shape). The `sum` value is a fresh variable occurring
> exactly once in G at an integer Out column (`CLOG-E3020`); an In or
> non-integer column refuses. Empty enumerations count zero and sum zero —
> each aggregate goal yields exactly one result (det). Aggregating over a
> relation defined by another aggregate rule refuses (`CLOG-E3021`);
> counted goals count as call edges for the acyclicity and traversal-bound
> gates; `count`/`sum` stay reserved against user definitions
> (`CLOG-E3006`), and the check manifest records every aggregate's goal,
> relation, and position.

Minimal DO example (locked module, checks clean — the CU-032/CLG-11 shape):

```prolog
:- predicate(signature_threshold_met/1).
:- argument(signature_threshold_met/1, 1, tx_info, in).
:- determinism(signature_threshold_met/1, semidet).

signature_threshold_met(TxInfo) :-
    signature_threshold(Required),
    count(owner_signed(TxInfo, _), Count),
    Required <= Count.
```

DON'T counter-examples (all located refusals on the route):

```prolog
% DON'T: reuse a result — the aggregate result is an Out position.
twice(N) :- threshold(N), count(owner_signed(TxInfo, _), N).   % CLOG-E3019
% DON'T: a sum value that is not a fresh integer Out column of the goal.
paid(T) :- sum(tx_signer(TxInfo, K), K, T).                    % CLOG-E3020
% DON'T: aggregate over an aggregate-defined helper (not a bounded
% enumeration), and DON'T aggregate over the builtins themselves.
grand(T) :- count(tally(_), T).        % tally/1 defined by count — CLOG-E3021
nested(N) :- count(count(item(_), M), N).                       % parse refusal
% DON'T: use a per-row sum value after the goal — it is aggregate-local.
leak(S) :- sum(tx_output(Who, Paid), Paid, S), Paid >= 1.      % CLOG-E3009
```

— L2A lane worker (GLM-5.3-Flash), 2026-10-07.
