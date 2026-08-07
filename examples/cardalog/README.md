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
| `:- pred(args).` goal directive | **Partial** — parsed; does not drive a residual path yet |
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
:- payment(10).           % goal directive (partial — parsed, not yet a residual path)
```

Bare facts, bare rules, and the keyword directives may be freely mixed in
one program. See `payment_bare.clog`.

### Three residual paths (`cardalog compile` auto-routes)

Precedence (a program carries at most one of these in practice; if both
appear, `FORBID` wins so the NAF stand-in is reached):

| Directive(s)            | Residual path  | On-chain decision                                       |
|-------------------------|----------------|---------------------------------------------------------|
| `THRESHOLD` (+ facts)   | `sum-threshold`| `PLte threshold sum` on a folded `[List Data]` of amounts |
| `FORBID`                | `naf-stand-in` | allow-sum fold **∧** `PNullList` null check on forbid bag |
| `RULE`                  | `rule-head`    | sum-threshold fold over the **derived** head column      |

Longer amount lists (N > `Relcore.max_residual_sum_n`, 8) raise
`Invalid_argument` rather than silently truncating.

## Examples

| File | Path exercised | Outcome (decided on-chain) |
|------|----------------|----------------------------|
| `payment_threshold.clog` | W8 sum-threshold | `10 + 20 = 30 ≥ 25` → **accept** |
| `payment_rule.clog`      | W10 finite host-resolve → residual | derived `ok` sums `5 + 15 = 20 ≥ 10` → **accept** |
| `payment_forbid.clog`    | W9 residual NAF stand-in | allow sum `30 ≥ 25` ∧ forbid bag **empty** → **accept** |
| `payment_bare.clog`      | W6-030 bare Horn → W10 rule-head | bare facts + bare rule; derived `ok` sums `5 + 15 = 20 ≥ 10` → **accept** |

## CLI

```bash
make cardalog
# public_name cardalog — also installed by `make install` (dune install)

dune exec -- cardalog compile examples/cardalog/payment_threshold.clog -o /tmp/a.uplc
dune exec -- cardalog compile examples/cardalog/payment_rule.clog      -o /tmp/r.uplc
dune exec -- cardalog compile examples/cardalog/payment_forbid.clog    -o /tmp/f.uplc
dune exec -- cardalog compile examples/cardalog/payment_threshold.clog --source-map
dune exec -- cardalog explain  examples/cardalog/payment_threshold.clog   # needs an EXPLAIN directive
dune exec -- cardalog version
```

`compile FILE [-o OUT.uplc] [--source-map]` writes the residual UPLC to
stdout or `-o`; `--source-map` writes a `.map` sidecar next to the output.
`explain FILE` is a planner/diagnostic surface: it prints the host-side
EXPLAIN tree + the one-line residual-path note, and does NOT compile UPLC
nor decide the on-chain sum-threshold outcome.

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
