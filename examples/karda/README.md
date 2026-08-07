# Karda examples

Minimal surface fixtures for the **Karda** frontend
(`cabol.karda` / `src/karda/`).

## Status

| Piece | State |
|-------|--------|
| Host IR + `compile_from_cps` smoke | **Live** — `make test-karda` (175 tests) |
| Line-oriented surface (`.karda`) | **Live** — `TABLE` / `ROW` / `THRESHOLD` |
| `SCHEMA` header (W6-040) | **Live** — parsed + recorded, residual-irrelevant |
| `CONSTRAINT` named threshold alias (W6-042) | **Live** — alias of `THRESHOLD` |
| Dedicated `karda` CLI | **Live** — `make` (auto) / `dune exec -- karda …` |
| Residual table-sum list-walk | **Live** — on-chain `addInteger` fold + `lessThanEqualsInteger` |
| Unbounded recursive multi-column kernels | **Not in surface** — see *Scope & honesty* below |

## Surface

Karda's surface is deliberately tiny — one statement per line, blank lines
and `#` / `%` comments ignored (no trailing period):

```
SCHEMA <name>           optional header (W6-040): identifier, residual-irrelevant
TABLE <name>            required: table name (identifier)
ROW <id> <lovelace>     one row: identifier key + non-negative lovelace
THRESHOLD <lovelace>    threshold: on-chain sum must reach this
CONSTRAINT <name> IS SUM >= <lovelace>   named threshold alias (W6-042)
          | CONSTRAINT <name> IS <lovelace>
```

A program sets its on-chain sum bound with exactly one of `THRESHOLD` or
`CONSTRAINT`; supplying both (or two of either) is a duplicate-threshold
error. `CONSTRAINT name IS SUM >= N` and `CONSTRAINT name IS N` both compile
to the same residual fold + `lessThanEqualsInteger` as `THRESHOLD N` — the
name is a label, not a different computation. `SCHEMA` is an optional header
that parses and round-trips but does not change the emitted UPLC (column
projection is a later milestone, W6-040).

The compiled residual does **not** bake the accept/reject answer in as a
host constant. The host only reads each row's lovelace amount into a
bounded list; the on-chain residual walks that `List Data` of `IData`
amounts (`addInteger`) and decides with `lessThanEqualsInteger threshold
sum`. The number of rows is bounded by `Array_core.max_bulk_residual_n`
(= 8).

## Examples

| File | Rows → sum | Threshold | On-chain outcome |
|------|-----------|-----------|------------------|
| `table_threshold.karda` | a 10, b 20 → 30 | 25 | **accept** (30 ≥ 25) |
| `table_reject.karda`    | alice 1 → 1    | 100 | **reject** (1 < 100) |
| `table_empty.karda`     | (none) → 0     | 1   | **reject** (0 < 1) |
| `table_multi.karda`     | alice 10, bob 20, carol 15, dave 25 → 70 | 60 | **accept** (70 ≥ 60) |
| `schema_constraint.karda` | SCHEMA vault; alice 10, bob 20 → 30 | `CONSTRAINT enough IS SUM >= 25` (=25) | **accept** (30 ≥ 25) |

## CLI

```bash
# karda CLI is built by the default `dune build` (public_name karda).
dune exec -- karda version
dune exec -- karda compile examples/karda/table_threshold.karda -o /tmp/threshold.uplc
dune exec -- karda eval   examples/karda/table_threshold.karda     # -> ACCEPT sum=30 threshold=25 ... + Success(unit)
dune exec -- karda cost   examples/karda/table_threshold.karda     # needs pluc on PATH
```

`karda eval` prints a one-line human-readable summary (row sum, threshold,
delta = sum − threshold, and an accept/reject reason — W5-009) followed by
the in-tree CEK outcome. The summary mirrors the residual's on-chain
decision; it is for the reader, not a host constant baked into the residual.

### Compile all examples

```bash
make examples-karda
```

This builds the `karda` CLI, then for each `examples/karda/*.karda` runs
`karda compile … -o /tmp/karda_ex_<name>.uplc` and prints `OK`.

## Scope & honesty

### Package API boundary (W5-018)

Karda's **surface** is the `TABLE` / `ROW` / `THRESHOLD` reader above
(`src/karda/surface.ml`) — one statement per line, no trailing period,
three keywords. Several richer capabilities exist as **package APIs** under
`src/karda/array_core.ml` but are **not** reachable from this surface
syntax — they are exercised directly by the test suite, not by `.karda`
files:

- **Constr-row recursive table-sum** (DEF-004 / K1) — an unbounded
  recursive fold over `Constr`-shaped rows that is *not* bound to the
  `N ≤ 8` row limit. This is a package-level residual
  (`Array_core.compile_table_sum_recursive_residual`), reached from tests,
  not from a `TABLE` file.
- **Multi-column / biloc rows (B+I)** (K2 / DEF-008) — rows carrying more
  than one field (bytes + integer), compiled via
  `compile_table_row_sum_residual` shapes. Again a package API, not surface.
- **Map / filter / group / scan / join residuals** (W6–W15) — the bulk
  algebra lives in `Array_core`; none of it has a `TABLE`-file keyword.

**These are package APIs, not surface syntax.** There is no `.karda`
keyword that selects the constr-row recursive or the B+I biloc residual;
both are reached only through `Array_core` calls in `make test-karda`.

### Anti-claim: not a SQL engine, not a full table algebra

The surface is deliberately minimal and is **not** a SQL engine or a full
relational table algebra. Concretely, the `TABLE` / `ROW` / `THRESHOLD`
surface does **not** provide:

- no `SELECT`, `JOIN`, `WHERE`, `GROUP BY`, or column projection;
- no arbitrary multi-column projection or ad-hoc queries;
- no unbounded on-chain recursion (surface rows are bounded by
  `Array_core.max_bulk_residual_n` = 8);
- no surface verb for map / filter / group / scan / join.

The honest one-line claim is: **the `TABLE` / `ROW` / `THRESHOLD` surface
compiles to a real, bounded on-chain list-walk fold (`addInteger` +
`lessThanEqualsInteger`); richer recursive and multi-column residuals are
package APIs covered by `make test-karda`, not by example files.**

The earlier package-doc line "No surface syntax" is corrected in
`src/karda/karda.mli`.

See `test/karda/AUDIT-FREEZE.md` for the full residual-path freeze manifest.
