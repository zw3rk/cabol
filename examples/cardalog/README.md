# CardaLog examples

Minimal surface fixtures for the **CardaLog** frontend
(`cabol.cardalog` / `src/cardalog/`).

CardaLog is host-side relational: a finite fact/rule base is resolved
host-side and lowered to a **residual UPLC** program whose accept/reject
**OUTCOME is decided on-chain** by a bounded list-walk fold (never a host
boolean). The host only projects the amount column(s); it supplies no
verdict.

## Status

| Piece | State |
|-------|-------|
| Line-oriented surface (`.clog`) | **Live** — `make test-cardalog` |
| `FACT` / `THRESHOLD` / `PREDICATE` / `COLUMN` | **Live** — W8 plain sum-threshold residual |
| `RULE head(V) :- body(V).` | **Live** — W10 finite host-resolve → residual fold |
| `FORBID <pred>` | **Live** — W9 residual NAF stand-in (allow-sum ∧ null forbid bag) |
| Bare Horn dual-parse (`payment(5).`, `h(X) :- b(X).`) | **Live** — W6-030; same statements as `FACT`/`RULE` |
| `:- threshold(N).` goal directive | **Live** — W6-031; the goal IS the threshold, drives the residual sum-threshold fold (no separate `THRESHOLD` needed) |
| Context-fact inject (`Surface.compile_with_context`) | **Live** — W6-033; inject host facts (signer/redeemer/outputs) into the base before the residual fold |
| `EXPLAIN <pred>` | **Planner/host only** — `cardalog explain`; does NOT compile |
| Dedicated `cardalog` CLI | **Live** — `make cardalog` / `dune exec -- cardalog …` |

The SC outputs-list residual and a full Datalog surface (negation in rule
bodies, multi-goal joins, recursion, multi-stratum scheduler) remain open
audit items — see `test/cardalog/AUDIT-PREVIEW.md`. The `.clog` surface is a
deliberately tiny line-oriented reader, not a full Datalog grammar.

## Surface sketch

One statement per line; blank lines and `%` / `#` comments are ignored;
every statement ends with `.`.

```clog
% a comment
PREDICATE payment.          % which predicate to sum (else first FACT)
COLUMN 0.                   % which arg column to sum (default 0)
FACT payment(10).           % one ground integer fact
FACT payment(20).
THRESHOLD 25.               % on-chain sum must reach this
FORBID forbidden.           % optional: forbidden pred (NAF stand-in)
RULE ok(X) :- payment(X).   % optional: finite rule -> residual
EXPLAIN ok.                 % optional: host planner tree (no UPLC)
```

### Bare Horn dual-parse (W6-030)

CardaLog also accepts the bare Prolog/Datalog surface forms — pure
syntactic sugar that lowers to the **same** statements as the keyword forms:

```clog
payment(10).              % same as  FACT payment(10).
ok(X) :- payment(X).      % same as  RULE ok(X) :- payment(X).
:- threshold(25).         % goal directive: the goal IS the threshold (W6-031)
```

Bare facts, bare rules, and the keyword directives may be freely mixed in
one program. See `payment_bare.clog`.

### Goal directive `:-` drives the residual (W6-031)

A `:- threshold(N).` goal directive **drives** the residual sum-threshold
path: it carries the threshold `N`, and the facts name the relation to sum.
No separate `THRESHOLD` directive is needed — the goal *is* the threshold.
The accept/reject outcome is still decided on-chain by the same `[List Data]`
fold + `PLte threshold sum`. Other goal predicates are parsed but do not yet
select a residual path.

```clog
payment(10).
payment(20).
:- threshold(25).         % on-chain sum 10 + 20 = 30 ≥ 25 → accept
```

### Context-fact inject (W6-033)

A host (CLI/library/future SC-binding) may hold finite facts not in the
`.clog` source — e.g. signers, a redeemer, or projected outputs.
`Surface.compile_with_context ~context src` injects those facts into the
base **before** the residual compile, so the on-chain fold genuinely sums
over source facts ∪ injected host facts (anti-theater: flipping the injected
amounts flips the runtime verdict). There is no new surface syntax — it is a
library affordance.

### Three residual paths (`cardalog compile` auto-routes)

Precedence (a program carries at most one of these in practice; if both
appear, `FORBID` wins so the NAF stand-in is reached):

| Directive(s)            | Residual path  | On-chain decision                                       |
|-------------------------|----------------|---------------------------------------------------------|
| `THRESHOLD` (+ facts)   | `sum-threshold`| `PLte threshold sum` on a folded `[List Data]` of amounts |
| `FORBID`                | `naf-stand-in` | allow-sum fold **∧** `PNullList` null check on forbid bag |
| `RULE`                  | `rule-head`    | sum-threshold fold over the **derived** head column      |
| `:- threshold(N)`       | `goal-threshold`| sum-threshold fold where the goal **is** the threshold  |

Longer amount lists (N > `Relcore.max_residual_sum_n`, 8) raise
`Invalid_argument` rather than silently truncating.

## Examples

| File | Path exercised | Outcome (decided on-chain) |
|------|----------------|----------------------------|
| `payment_threshold.clog` | W8 sum-threshold | `10 + 20 = 30 ≥ 25` → **accept** |
| `payment_rule.clog`      | W10 finite host-resolve → residual | derived `ok` sums `5 + 15 = 20 ≥ 10` → **accept** |
| `payment_forbid.clog`    | W9 residual NAF stand-in | allow sum `30 ≥ 25` ∧ forbid bag **empty** → **accept** |
| `payment_bare.clog`      | W6-030 bare Horn → W10 rule-head | bare facts + bare rule; derived `ok` sums `5 + 15 = 20 ≥ 10` → **accept** |
| `vault_fixture_residual.clog` | W6-052 vested-vault **stage S2** fixture-residual | claim `claim_paid` sums `60 + 40 = 100 ≥ 50` (`min_payout`) → **accept** |

## CLI

```bash
make cardalog
# public_name cardalog — also installed by `make install` (dune install)

dune exec -- cardalog compile examples/cardalog/payment_threshold.clog -o /tmp/a.uplc
dune exec -- cardalog compile examples/cardalog/payment_rule.clog      -o /tmp/r.uplc
dune exec -- cardalog compile examples/cardalog/payment_forbid.clog    -o /tmp/f.uplc
dune exec -- cardalog compile test/cardalog/fixtures/lc2_bounded_auth.clog \
  --native bounded-auth --source-map -o /tmp/bounded-auth.uplc
explain_src=$(mktemp "${TMPDIR:-/tmp}/cardalog-explain.XXXXXX.clog")
printf '%s\n' 'EXPLAIN payment.' 'FACT payment(10).' 'THRESHOLD 5.' > "$explain_src"
dune exec -- cardalog explain "$explain_src"
rm -f "$explain_src"
dune exec -- cardalog version
```

The no-selector `compile FILE` form is the legacy `Surface.compile` route. It
writes UPLC to stdout or `-o`, but it does not support source maps. A legacy
`--source-map` request fails nonzero before stdout success and before writing
or overwriting either the UPLC or map path, with
`cardalog compile: --source-map requested but backend returned no source_map_v3`.
With no `-o`, the default UPLC and map paths remain absent. Explicit native
bounded-auth compilation and exact canonical flagship compilation
(`--flagship fc01|fc03|fc05`) support `.map` sidecars when `--source-map` is
requested. `explain FILE` is a planner/diagnostic surface: it requires an
`EXPLAIN` statement, prints the host-side EXPLAIN tree plus the one-line
residual-path note, and does not compile UPLC or decide the on-chain
sum-threshold outcome.

### Compile all examples

```bash
make examples-cardalog
```

This builds the `cardalog` CLI, then for each `examples/cardalog/*.clog`
runs `cardalog compile … -o /tmp/cardalog_ex_<name>.uplc` and prints `OK`.

## Library path

```bash
make test-cardalog
```

```ocaml
open Cabol_cardalog

let out = Surface.compile "FACT payment(10).\nFACT payment(20).\nTHRESHOLD 25.\n" in
match out.artifacts with
| Some arts -> print_endline arts.uplc_text   (* residual UPLC; outcome decided on-chain *)
| None ->
    List.iter print_endline
      (List.map Cabol_backend.Diagnostic.to_string out.diagnostics)
```

The host-resolve / residual split is available staged too:
`Surface.parse` → `Surface.resolve` / `resolve_naf` / `resolve_rule`
→ `compile_policy` / `compile_naf` / `compile_rule`.

## Related docs

- `test/cardalog/AUDIT-PREVIEW.md` — open items (full Datalog surface, SC outputs-list)
- `test/cardalog/AUDIT-FREEZE.md` — frozen product-closed claim boundary
- `lode/language-family/` — CardaLog dossier + language-family programme
