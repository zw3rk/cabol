# CABOL Parser Conflicts

Last audited: 2026-06-04

Menhir currently reports **3 shift/reduce conflict states** and
**6 reduce/reduce conflict states** (**162 reduce/reduce conflicts
total**). `src/parser/parser.conflicts` contains **8 representative
explained conflict blocks**:

- **3 shift/reduce states on `NOT`** inside nested `ON SIZE ERROR`
  handlers. Menhir shifts, which binds `NOT ON SIZE ERROR` to the
  innermost arithmetic statement. That is the intended COBOL reading.
- **Reduce/reduce states** around `TRUE` / `FALSE` /
  `IDENTIFIER` as condition atoms versus operands, including
  `SET id TO TRUE/FALSE` as either the boolean `SET` form or the
  operand form. Menhir's first-production choice keeps bare
  condition names and boolean `SET` syntax working.

These conflicts are covered by the parser/regression corpus and no
current test surfaces ambiguous behavior. Re-audit this file whenever
new grammar surface is added around conditions, `SET`, or arithmetic
error handlers.

To reproduce:

```bash
dune build src/parser/parser.conflicts
rg -n "\\*\\* Conflict" src/parser/parser.conflicts
```

The generated warning count is visible during a fresh parser build:

```text
Warning: 3 states have shift/reduce conflicts.
Warning: 6 states have reduce/reduce conflicts.
Warning: 3 shift/reduce conflicts were arbitrarily resolved.
Warning: 162 reduce/reduce conflicts were arbitrarily resolved.
```
