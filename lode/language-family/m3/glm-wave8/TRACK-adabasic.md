# TRACK — AdaBasic (Pane A)

**Slogan:** AdaBasic *teaches*.
**Role:** **prototype, not product.** It exists to prove a second
frontend compiles through the shared substrate and to carry the
teaching track; it does **not** race PasCard for product status.
Per `PROGRAMME-PLAN.md` §M3 portfolio gate (ADR-030), AdaBasic cannot
acquire product-track status before the M4 exit decision, and only if
it shows distinct value as a *teaching dialect / docs generator over
PasCore*.

## Write ACL (from `m3/PROTOTYPE-FE-ACL.md` §2)

Pane A owns exactly, and may write freely:

```
src/adabasic/      test/adabasic/      lode/language-family/adabasic/
```

Everything else is read-only — shared substrate (`src/kernel`,
`src/backend`, `src/common`, …), other FEs, goldens, Blaster, build
packaging — and routes through the controller. Package depends **only**
on the shared substrate (`cabol.backend cabol.cps cabol.common
cabol.kernel`), never on another FE. Runs in its **own worktree/branch**;
merges to `main` are **not** expected.

## Milestones

### M1 — Vertical smoke through substrate  *(Gate 4 — DONE)*

Prove the prototype produces UPLC without a surface frontend.
Hand CPS (`Cps_builder.c00_accept`) → `Compile.compile_from_cps` under
`No_fields`. No parser, no fields, no product semantics.

Tests (`test/adabasic/test_adabasic.ml`, live and green):
- `compile_smoke → artifacts Some, no Error`
- `smoke_program name/params`

Bar: `make test-adabasic` green.

### M2 — Teaching surface: scalar C01 + `explain`  *(prototype spike)*

Earliest *teaching*-shaped surface: `TYPE/END TYPE`, `DIM`, `CONST`,
`IF…THEN…ELSE…END IF`, `SELECT CASE…END SELECT`, `REQUIRE`. Strongly
typed, no implicits, no truthy coercions (ADR-020). Target contract
**C01** (vesting/refund), the showcase from `PROGRAMME-PLAN.md` §M3.
Begin a beginner-readable `explain` path (statement-by-statement
prose), since *teaches* is the slogan, not *parses*.

Planned tests:
- `compile C01 vesting → artifacts Some, no Error`
- `explain C01 → non-empty prose lines`
- `REQUIRE false → artifacts None, REJECT/ABAS-* diagnostic`
- `implicit coercion rejected (TYPE/DIM mismatch)`

Bar: its own smoke green; not a product-quality bar.

### M3 — Bounded iteration + portfolio gate  *(prototype spike)*

`FOR EACH…NEXT` bounded iteration (every loop has a bound). Target
**C04** (teaching policy; AdaBasic primary per corpus table). At the
portfolio gate, the controller decides: keep AdaBasic as prototype,
advance to **teaching dialect / docs generator over PasCore**, or
freeze. No advance to product-track without that decision.

Planned tests:
- `FOR EACH bounded → artifacts Some`
- `unbounded loop rejected (no bound) → ABAS-* diagnostic`
- `C04 teaching policy → artifacts Some, explain present`

Bar: spike green + a one-page spike report for the gate; no `main` merge.

## First command for the Pane A worker

Confirm the M1 baseline is green in the worktree before any spike:

```bash
make test-adabasic
```

Then branch for the M2 spike; do not touch the shared substrate.

## Related

- `m3/PROTOTYPE-FE-ACL.md` §2 (owned paths), §4 (prototype scope).
- `dossier/08-ADABASIC-LANGUAGE-PLAN.md` — grammar, retain/reject lists.
- `PROGRAMME-PLAN.md` §M3 table + portfolio gate (ADR-030).
- `src/pascard/` — product-track reference skeleton to mirror, not copy.
