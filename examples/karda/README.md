# Karda examples

Minimal surface fixtures for the **Karda** frontend
(`cabol.karda` / `src/karda/`).

## Status

| Piece | State |
|-------|--------|
| Host IR + `compile_from_cps` smoke | **Live** — `make test-karda` passes, including the 242-test core suite and its separate tooling suites |
| Line-oriented surface (`.karda`) | **Live** — `TABLE` / `ROW` / `THRESHOLD` |
| `SCHEMA` header (W6-040) | **Live** — parsed + recorded, residual-irrelevant |
| `SCHEMA` column declaration (W6-040) | **Live** — `SCHEMA T = { c : INT, … }` + `SUM(col)` residual |
| `CONSTRAINT` named threshold alias (W6-042) | **Live** — alias of `THRESHOLD` |
| `ASSERT` alias (W6-043) | **Live** — anonymous/named alias of `CONSTRAINT`/`THRESHOLD` |
| Dedicated `karda` CLI | **Live** — `make` (auto) / `dune exec -- karda …` |
| Residual table-sum list-walk | **Live** — on-chain `addInteger` fold + `lessThanEqualsInteger` |
| Unbounded recursive multi-column kernels | **Not in surface** — see *Scope & honesty* below |

## Surface

Karda's surface is deliberately tiny — one statement per line, blank lines
and `#` / `%` comments ignored (no trailing period):

```
SCHEMA <name>                       optional header (W6-040): identifier only,
|   SCHEMA <name> = { c0 : INT, … }   OR a column declaration naming the
                                      residual table's columns (ROWs then carry
                                      per-column integer cells and SUM(col)
                                      projects one column)
TABLE <name>                        required: table name (identifier)
ROW <id> <lovelace>                 legacy row: identifier key + amount
ROW <c0> <c1> …                     column row: one non-negative int per column
THRESHOLD <lovelace>                threshold: on-chain sum must reach this
CONSTRAINT <name>? IS SUM(col)? >= <lovelace>   named threshold alias (W6-042)
ASSERT <name>? SUM(col)? >= <lovelace>           anonymous/named alias (W6-043)
```

A program sets its on-chain sum bound with exactly one of `THRESHOLD`,
`CONSTRAINT`, or `ASSERT`; supplying two (of any kind) is a duplicate-
threshold error. `SUM(col)` must name a declared column when a column schema
is present; without one it names no projection (the legacy fold of the row
amount). The `<name>?` on `CONSTRAINT`/`ASSERT` is an optional label.

### Column schema (W6-040)

When a `SCHEMA T = { id : INT, val : INT }` declares columns, `ROW`s carry
one integer cell per column, and `SUM(col)` names the column the residual
projects on chain:

```
SCHEMA T = { id : INT, val : INT }
TABLE t
ROW 1 10
ROW 2 20
CONSTRAINT enough IS SUM(val) >= 25
```

The compiled residual carries each row as a real multi-field `Constr` row
(`constrData`), projects the named `val` column on chain (`tailList`-skip +
`headList` + `unIData`), folds it with `addInteger`, and decides with
`lessThanEqualsInteger`. The host only reads the row cell integers; the
column projection + sum + threshold check is residual UPLC. Without a
column schema, the residual is the W11 `List Data` list-walk fold.

The compiled residual does **not** bake the accept/reject answer in as a
host constant. The number of rows is bounded by
`Array_core.max_bulk_residual_n` (= 8).

## Examples

| File | Rows → sum | Threshold | On-chain outcome |
|------|-----------|-----------|------------------|
| `table_threshold.karda` | a 10, b 20 → 30 | 25 | **accept** (30 ≥ 25) |
| `table_reject.karda`    | alice 1 → 1    | 100 | **reject** (1 < 100) |
| `table_empty.karda`     | (none) → 0     | 1   | **reject** (0 < 1) |
| `table_multi.karda`     | alice 10, bob 20, carol 15, dave 25 → 70 | 60 | **accept** (70 ≥ 60) |
| `schema_constraint.karda` | SCHEMA vault; alice 10, bob 20 → 30 | `CONSTRAINT enough IS SUM >= 25` (=25) | **accept** (30 ≥ 25) |
| `vault_fixture_residual.karda` | SCHEMA vault `{id,val}`; (1,10),(2,20) → val=30 | `ASSERT SUM(val) >= 25` | **accept** (30 ≥ 25, column fold) |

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

### Public stamp boundary

`Surface.compile` does build the residual List/Constr folds through
`Array_core.compile_*_residual` (including the list-walk and named-column
folds described above). Those paths currently do not stamp
`artifacts.residual_mode`, so `cli_stamp_of_option None` renders the public
`[HOST-FOLD]` label. The residual semantics in this README are therefore
true, but the public stamp is false/misleading. Phase 0 records that label
gap as evidence; it does not change the Karda frontend here.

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
surface offers one bounded **named-column** projection (`SCHEMA T = { … }` +
`SUM(col)`, W6-040) and **does not** provide:

- no `SELECT`, `JOIN`, `WHERE`, `GROUP BY`;
- no arbitrary ad-hoc column projection or multi-aggregate queries (only the
  single named `SUM(col)` fold over declared columns);
- no unbounded on-chain recursion (surface rows are bounded by
  `Array_core.max_bulk_residual_n` = 8);
- no surface verb for map / filter / group / scan / join.

The honest one-line claim is: **the `TABLE` / `ROW` / `THRESHOLD` surface
compiles to a real, bounded on-chain fold — either a `List Data` list-walk
(`addInteger` + `lessThanEqualsInteger`) or, with a `SCHEMA T = { … }`
column declaration, a `Constr`-row column-projection fold
(`constrData`/`unConstrData`/`tailList`/`headList`/`unIData` + `addInteger`
+ `lessThanEqualsInteger`); richer recursive and multi-column residuals are
package APIs covered by `make test-karda`, not by example files.**

The earlier package-doc line "No surface syntax" is corrected in
`src/karda/karda.mli`.

See `test/karda/AUDIT-FREEZE.md` for the full residual-path freeze manifest.
