# CardaLog — pane D track (Wave 8)

**Slogan:** infers — contracts as relations, transactions as proofs.

**Role: prototype, not product.** CardaLog is a finite-relational spike,
not a product-track frontend. Per `PROGRAMME-PLAN.md` §M3 (ADR-030) and
`PROTOTYPE-FE-ACL.md` §4, pane D runs a narrow vertical spike only and
**cannot acquire product-track status before the M4 exit decision.**
Named owner, capacity, and timebox are required for every prototype.
Pane D never blocks pane B (PasCard); substrate needs queue behind B.

**Discipline:** finite modes, interpreter first — CardaLog must not
become unbounded Prolog (`PROGRAMME-PLAN.md` §Risk: "CardaLog becomes
unbounded Prolog → High → Finite modes; interpreter first"). On-chain
code rechecks every witness; off-chain planning may search more broadly.

**Write ACL (owned paths — write freely):**
`src/cardalog/`, `test/cardalog/`, `lode/language-family/cardalog/`.
Shared substrate (`src/kernel/`, `src/backend/`, `src/common/`, …) is
**read-only**; propose substrate changes through the controller in a
worktree. No dependency on another FE's package.

## Milestones

Each milestone has a named test that must pass. Prototype bar = its own
smoke compiles green; not a product-quality bar.

### M1 — Smoke green (Gate 4 skeleton)
The `cabol.cardalog` package skeleton already exists
(`src/cardalog/{smoke.ml,cardalog.ml,dune}`, `test/cardalog/test_cardalog.ml`)
wired to `Cps_builder.c00_accept` → `Compile.compile_from_cps` under
`No_fields`. M1 proves the prototype compiles through the substrate.
- **Test:** `make test-cardalog` (→
  `cardalog:compile_smoke → artifacts Some, no Error` and
  `cardalog:smoke_program name/params` in `test/cardalog/test_cardalog.ml`).

### M2 — RelCore + one-mode interpreter (S4 feasibility)
Build a relational core (RelCore): typed facts, nonrecursive Horn
clauses, one declared mode, deterministic/set semantics. Resolve witness
placement as the exit criterion (`PROGRAMME-PLAN.md` S4: "CardaLog rel
interpreter + join plan; resolve witness placement as exit"). No parser
yet; drive RelCore from OCaml.
- **Test:** `test/cardalog/test_relcore.ml` — a fixed fact base derives
  a goal relation with a bounded, terminating join; no infinite search.

### M3 — C01/C02 relational contract, e2e observational agreement
Lower RelCore through `Cps_builder` → `Compile.compile_from_cps` for one
representative C01/C02-style contract (rel interpreter first, per
PROGRAMME-PLAN §M3 CardaLog row). Accept/reject must agree with the
reference oracle under BE-009 (after BE-009-CONF pass). Off-chain plan
may search, on-chain rechecks the witness.
- **Test:** `test/cardalog/test_cardalog_c01.ml` — relational accept
  policy compiles to UPLC and agrees with BE-009 accept/reject on
  generated ScriptContexts; witness-recheck invariant holds.

## First command (pane D worker)

```bash
make test-cardalog
```

Run this first. It is the M1 gate: it must be green before any RelCore
work. If it is not green, stop and report to the controller — do not
edit shared substrate to fix it.
