# TRACK-karda — Wave 8, Pane C

**Pane:** C · **Model:** zcode/glm-5.2 · **Role:** prototype
**Authority:** `PROGRAMME-PLAN.md` §M3 (Karda row), `m3/PROTOTYPE-FE-ACL.md` §2/§4.
**Slogan:** **Karda balances.** Transactions are tables, `Value` is a sparse keyed vector, validators are equations.

## 0. Role bar — prototype, not product

Karda is a **prototype** pane (PROTOTYPE-FE-ACL §4 A/C/D). That means:

- **Narrow vertical spike only** — same shape as the minimal PasCard smoke
  (`Cps_builder.c00_accept` → `Compile.compile_from_cps` under `No_fields`).
  Enough to prove the FE compiles through the substrate and one
  representative op works. **Not** a full language surface.
- **Forbidden by default:** inventing a full grammar, goldens, Blaster
  banks, Midnight paths, or shared kernel/backend changes "for
  convenience".
- **Never block B (PasCard).** If a spike needs a substrate change, it
  queues behind B via the controller.
- **No main-merge path.** Output is a spike report + a branch the
  controller may fold in. Merges to `main` are not expected from C.
- Per `PROGRAMME-PLAN.md` §M3 gate + S5: if ArrayCore costs miss
  envelopes, **Karda-as-library** (ArrayCore ops embedded in PasCard,
  not a full language) is a permitted outcome. Cost feasibility is the
  real question, not syntax breadth.

## 1. Write ACL — where pane C may write

From PROTOTYPE-FE-ACL §2, pane C owns exactly:

```
src/karda/                      # dune, smoke.ml, karda.ml/.mli, future ArrayCore
test/karda/                     # dune, test_karda.ml
lode/language-family/karda/     # package-local notes
```

Everything else is **read-only or controller-gated**:
- Shared substrate (`src/kernel`, `src/backend`, `src/common`,
  `src/midnight`, `src/parser`, `src/cps`, `src/uplc`, `src/validation`,
  `src/preprocessor`, `src/lsp`, `src/tools`, root glue) — propose in
  your worktree, controller reviews and lands. **Never edit in place.**
- Goldens (`test/golden/`), Blaster (`CabolBlaster*`, `test/blaster_*`)
  — off-limits.
- Other FEs' owned paths — route through controller.
- No dependency on another FE package (`libraries cabol.<other_lang>`).

## 2. Milestones (prototype track)

Each milestone ends green on its named test plus the baseline smoke.

**M0 — Baseline smoke boring-green (Gate 4, already in place).**
The `c00_accept` vertical compiles through the substrate with no
Error-severity diagnostics. Confirm before any spike work.
- Test: `karda > compile_smoke → artifacts Some, no Error`
- Test: `karda > smoke_program name/params`

**M1 — ArrayCore interpreter spike (S5 feasibility).**
Smallest IR + interpreter for bulk ops over one keyed vector, behind a
new in-package test. No parser; hand-construct the IR like the smoke.
Answers: can map/filter/group/reduce lower through the substrate without
cost blowup? This is the M3 "ArrayCore interpreter first" ask.
- New test (proposed): `karda > arraycore map+filter over keyed vector`
- Bar: green; **does not** need to match a product-quality bar.

**M2 — `Value` as sparse vector on reduced C05 (S5 cost gate).**
Prove shared `Value` covers/group semantics on a **reduced** C05
(Value conservation) fixture, or C02. This is the S5 exit: if costs
miss envelopes, declare **Karda-as-library** and stop — do not chase a
full language.
- New test (proposed): `karda > value covers on reduced C05`
- Permitted outcome: spike report recommending ArrayCore-as-library.

## 3. First command for the pane C worker

Run this first in your worktree to confirm the Gate 4 baseline is
boring-green before touching anything:

```bash
make test-karda
```

Expect both `karda >` tests green. If not green, **stop and report** —
do not start M1 on a broken baseline. Honor the lake/Lean wall-clock
rule (`AGENTS.md`): bound any `lake`/`lean`, kill no-progress runs.

## Related

- `PROGRAMME-PLAN.md` §M3 Karda row, §S5, §risks (Karda cost blowups).
- `m3/PROTOTYPE-FE-ACL.md` §2 (owned paths), §4 (prototype scope).
- `dossier/10-KARDA-LANGUAGE-PLAN.md` — full language plan (read-only
  inspiration; do not implement the whole surface).
- `src/karda/smoke.ml` — the Gate 4 reference shape to copy.
