# /goal — Wave 0: Lock Charter, Docs & Paradigm-Guardrail Lexer/Parser Tests

Codify the open-world compositional compilation charter and strict authentic
lineage across all remaining living docs, and land mechanical positive/negative
token guardrail tests in all four sibling frontends so **no Wave 2 worker lane
can drift into SQL, `q`, VB.NET LINQ, or C syntax**.

Prerequisite: Wave -1 (`wave-minus-1-consolidate.md`) landed and green.  
Specs:
- `lode/language-family/OPEN-WORLD-AUTHENTIC-LINEAGE.goal`
- `lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md` (§3 Paradigm Guardrail Matrix)

---

## 1. Charter & Living Documentation Updates

1. **`lode/language-family/ADABASIC-LINQ-W8.md`**:
   - Stamp top banner **`STATUS: PERMANENTLY REJECTED`**.
   - State explicitly: AdaBasic is Structured BASIC (QuickBASIC / Classic VB;
     ADA + BASIC), never VB.NET LINQ. `FROM ... IN ... WHERE ... SELECT` and
     SQL query clauses are permanently banned.
2. **`lode/language-family/SURFACE-RETIREMENT-POLICY.md`**:
   - Keep legacy line-scanner DSLs retired (`*-SURFACE-RETIRED`).
   - Repeal closed-world recognizer caps (`LD-P1` for PasCard, `LD-K1` `q`/SQL
     framing for Karda, `CLOG-LOCKED-ROUTE` compile lock for CardaLog,
     `ABAS-E2401` refusal on valid `BasicCore` programs for AdaBasic).
   - Point to `OPEN-WORLD-AUTHENTIC-LINEAGE.goal` and `Cardano_ir` as the single
     authorized forward path.
3. **`lode/language-family/BACKLOG-CARDASQL.md`**:
   - Mark any SQL/kSQL syntax proposals for Karda/AdaBasic as permanently
     rejected (SQL drift belongs nowhere in CABOL's 5-language family).
4. **Per-language READMEs**:
   - `examples/pascard/README.md`: repeal `LD-P1` ("closed-world recognizer");
     document authentic Wirthian Pascal (`program`/`unit`, `record`, variant
     types, `:=`, `case`, `function`, bounded `for ... in ... do`).
   - `examples/adabasic/README.md`: confirm Structured BASIC (ADA + BASIC)
     lineage, `TYPE`/`CHOICE`/`FUNCTION`/`SELECT CASE`/`FOR EACH`, and
     permanent ban on LINQ/SQL.
   - `examples/cardalog/README.md`: document authentic Edinburgh/ISO Prolog
     (`:- data`, Horn clauses, `=`, `is`, `\+`, indexed `tx_output/3`,
     `sum_all`/`count_all`) and lifting of `CLOG-LOCKED-ROUTE`.
   - `examples/karda/README.md`: repeal `LD-K1`'s `q`-subset / "Relational Data
     Algebra" framing; document pure Arthur Whitney K3/K4 vector algebra over
     SoA columns (`&`, `@`, `+/`, `?`, `#`, `~`, `$`, `/ \ '`, `{[x;y] ...}`)
     and the hard ban on SQL/`q` English query words.

---

## 2. Mechanical Paradigm-Guardrail Regression Tests (All 4 Frontends)

Implement positive & negative lexer/parser unit tests enforcing every row of
`OPEN-WORLD-GOLDEN-SPEC.md §3` (with located diagnostics on every refusal):

| Frontend | Hard-Refused Drift Tokens (MUST fail parse/lex with located error) |
|---|---|
| **PasCard** (`test/pascard/`) | `==`, `!=`, `&&`, `\|\|`, `{`, `}`, `require-tx-*` |
| **AdaBasic** (`test/adabasic/`) | `FROM`, `WHERE`, `SELECT` (outside `SELECT CASE`), `JOIN`, `GOTO`, `GOSUB` |
| **CardaLog** (`test/cardalog/`) | `FACT`, `RULE`, `THRESHOLD`, `!` (cut), `assertz`, `retract`, `while` |
| **Karda** (`test/karda/`) | `SELECT`, `FROM`, `WHERE` (including infix `xs where mask`, emitting migration hint to `xs @ & mask` or `+/ xs * mask`), `BY`, `GROUP`, `ORDER`, `JOIN`, `TABLE`, `ROW`, `SCHEMA`, `IN` (`KARD-E1008`) |

Also check existing `.karda` examples in `examples/karda/`: migrate any
remaining infix `where` to K-idiomatic `&` / `@` / `+/ ... * ...` (or flag them
explicitly for Wave 2d if the current Karda parser doesn't yet parse `&` / `@`).

---

## 3. Verification Gates

```bash
nix develop -c dune build -j 1
nix develop -c dune runtest -j 1 test/pascard test/adabasic test/cardalog test/karda
nix develop -c make test-golden-uplc
```

All four guardrail test suites pass, docs are mutually consistent with zero
contradictory `LD-P1`/`LD-K1`/LINQ/Ada-language claims, and commits carry zero
agent attribution.
