# Per-pane write ACL — multi-FE controller layout

**Status:** Draft (Gates 4–5 not clear). **Authority:** `TMUX-CONTROLLER-LAYOUT.md` §Gates; `PROGRAMME-PLAN.md` §M3.
**Last updated:** 2026-08-06

Operationalizes the ACL table in `TMUX-CONTROLLER-LAYOUT.md`
(“Per-pane write ACL (when live)”) into a per-FE rule set, and records
**product vs prototype** roles so agents do not over-scope A/C/D. **Not
live** until Gate 3 smoke is boring-green and Gate 4 package isolation
lands — see §6 “Activation”. Until then only **controller + optional B**
runs (see the layout doc's “Start sketch”).

Pane keys: **controller** = Grok orchestrator; **A** = AdaBasic;
**B** = PasCard; **C** = Karda; **D** = CardaLog (A/C/D on zcode/glm-5.2).

## 1. Roles

| Pane | Language | Package | Role | Scope bar |
|------|----------|---------|------|-----------|
| A | AdaBasic | `cabol.adabasic` | **prototype** | Smoke + narrow spikes only |
| B | PasCard | `cabol.pascard` | **product track** (priority) | Full surface later; smoke must stay green |
| C | Karda | `cabol.karda` | **prototype** | Smoke + narrow spikes only |
| D | CardaLog | `cabol.cardalog` | **prototype** | Smoke + narrow spikes only |
| controller | — | — | orchestrator | Plan, ACL, verify, merge, kill thrash |

## 2. Per-FE owned paths

Each FE owns exactly **its own language package + tests + notes**.
Nothing else is writable without controller approval. Own-path means
add/edit files, dune rules, tests, package-local notes freely. A change
to the **public package boundary** (new `public_name`, cross-package
`libraries`, exported `.mli`) still needs controller sign-off — it
touches shared rails.

| Pane | Owns (may write freely) |
|------|-------------------------|
| A AdaBasic | `src/adabasic/`, `test/adabasic/`, `lode/language-family/adabasic/` |
| B PasCard | `src/pascard/`, `test/pascard/`, `lode/language-family/pascard/` |
| C Karda | `src/karda/`, `test/karda/`, `lode/language-family/karda/` |
| D CardaLog | `src/cardalog/`, `test/cardalog/`, `lode/language-family/cardalog/` |

*(Package dirs that do not yet exist — `src/adabasic`, `src/karda`,
`src/cardalog` — are created on first use under controller direction,
following the layout in §5.)*

## 3. Shared substrate — restricted for all FEs

All four FEs are **read-only** on the shared compiler substrate. The
controller owns merges here, after review, on behalf of whichever FE
proposed the change. Any FE edit in this zone must go through the
controller (propose in a branch/worktree, never edit in place).

```
src/kernel/   src/backend/   src/common/   src/midnight/
src/parser/   src/cps/       src/uplc/     src/validation/
src/preprocessor/ src/lsp/   src/tools/
```
plus top-level glue: `src/cabol.ml`, `src/cli_args.*`,
`src/batch_compile.ml`, `src/blaster_gen.ml`, and `src/dune`.

**Hard off-limits for FEs (write = ACL violation):**
- `src/kernel/`, `src/backend/` — the wire-kernel contract (Gate 2).
- `src/common/` — shared AST / Plutus V3 / CIP-57/171 types.
- `src/midnight/` — zkir boundary, direct emit, compact gen.
- `test/golden/` — golden UPLC/map fixtures.
- `test/kernel/`, `test/backend/` — shared-substrate tests.
- `CabolBlaster*`, `test/blaster_*` — Blaster theorem work and PIN dirs.
- Repo root build/packaging: `dune-project`, `flake.nix`, `.envrc`,
  root `Makefile`.

> **Rationale:** `cabol.kernel` + `cabol.backend` are the shared rails
> every FE compiles against (see `src/pascard/dune` — it `libraries`
> backend, cps, common, kernel). One FE editing them can break the other
> three. Goldens + Blaster theorems are the durable correctness gate;
> FEs must not edit expected outputs to make a test pass.

### Cross-FE isolation

- An FE **must not** write another FE’s owned paths (§2), even “just a
  quick fix.” Route through the controller.
- An FE **must not** add a dependency on another FE’s package
  (`libraries cabol.<other_lang>`). FE packages depend **only** on the
  shared substrate (§3), never on each other.
- Shared-substrate work that an FE needs (e.g., a new `Cps_builder`
  entry point) is proposed by the FE in its own worktree; the controller
  reviews and lands it on the substrate, then all FEs pick it up.

## 4. Product vs prototype scope

This is the role policy (Gate 5) in operational form.

### B — PasCard (product track)
- **Priority lane.** The controller prioritizes B’s shared-substrate
  proposals over A/C/D.
- **Scope:** full vertical — package → `Cps_builder` →
  `Compile.compile_from_cps` green, real contract surface (parser, AST,
  C01 semantics), goldens may be **added** (never edited to pass) under
  controller review.
- **Bar:** the smoke must stay **boring-green** (`make test-pascard`).
  B does not merge if it breaks its own smoke.
- **Merging:** B may land to `main` after controller review. **B is the
  only FE with a main-merge path.**

### A / C / D — AdaBasic, Karda, CardaLog (prototype)
- **Scope:** narrow vertical spike only — same shape as the minimal
  PasCard smoke (`Cps_builder.c00_accept` → `Compile.compile_from_cps`
  under `No_fields`): enough to prove the FE compiles through the
  substrate and one representative contract works. **Not** a full
  language surface.
- **Forbidden by default:** inventing full grammars, goldens, Blaster
  banks, Midnight paths, or shared kernel/backend changes “for
  convenience”.
- **Isolation:** each runs in its **own worktree/branch**, never in the
  shared checkout. Merges to `main` are **not** expected from prototypes;
  output is a spike report + a branch the controller may fold in.
- **Blocking:** A/C/D must never block B. If a prototype spike needs a
  substrate change, it queues behind B’s lane via the controller.
- **Bar:** prototype spike succeeds = its own smoke compiles green; it
  does **not** need to match a product-quality bar.

## 5. Package layout (Gate 4 skeleton)

Each frontend library follows the PasCard smoke shape:

```text
src/<lang>/
  dune              # public_name cabol.<lang>; libraries the shared substrate only
  smoke.ml          # c00_accept, language_id, compile_smoke
  <lang>.ml/.mli    # facade: include Smoke

test/<lang>/
  dune
  test_<lang>.ml    # OUnit: compile_smoke → artifacts Some
```

| Language | `language_id` | Make target |
|----------|---------------|-------------|
| pascard | `pascard` | `make test-pascard` |
| adabasic | `adabasic` | `make test-adabasic` |
| karda | `karda` | `make test-karda` |
| cardalog | `cardalog` | `make test-cardalog` |

All four: `make test-frontends`. `src/pascard/` is the product-track
reference skeleton the others copy.

## 6. Activation

This ACL is **draft until**:
- Gate 3 (PasCard smoke) is boring-green, and
- Gate 4 (package isolation for A/C/D) is in place (own worktrees /
  own `public_name` packages).

Until then: **controller + optional B only**, under the
`TMUX-CONTROLLER-LAYOUT.md` “Start sketch.” A/C/D are not launched.

## 7. Controller duties (ACL enforcement)

The controller is the **only** actor with cross-cutting write authority,
and even then only after review. It:

1. **Plan & assign** — issues per-FE slices from `PROGRAMME-PLAN.md` /
   `GLM-QUEUE.md`; never runs four equal FEs before Gate 3 clears.
2. **Own shared substrate** — reviews FE proposals on `src/kernel`,
   `src/backend`, `src/common`, etc., and lands them itself (FEs may not).
3. **ACL enforcement** — rejects any write outside an FE’s §2 owned
   paths; rejects cross-FE package deps; keeps PasCard product priority.
4. **Merge gate** — B → `main` after review; A/C/D stay on branches.
   No blind force-push.
5. **Correctness gate** — keeps `make test-pascard`, goldens, and
   Blaster theorem suites green; treats golden edits as suspicious.
6. **Kill thrash** — applies the lake/Lean wall-clock rule
   (`AGENTS.md` “Lake / Lean wall-clock timeouts”): bounds every
   `lake build` / `lake env lean`, kills multi-hour no-progress runs.
7. **Cross-FE arbitration** — when two FEs need the same substrate
   change, serializes them: B first, then prototypes.

The controller writes **nowhere blindly** — even its own substrate edits
follow review (self-review + the correctness gate above).

## Related

- **`PARALLEL-FE-TRACKS.md`** — **A/C/D near-term work content** (milestones,
  mental models, hard write rules, controller assignment vs B). Prefer this
  over inventing full-language scope for prototypes.
- `TMUX-CONTROLLER-LAYOUT.md` — target layout, gates, ACL table this expands.
- `WAVE4-BRIEF.md` / `WAVE4-PROGRESS.md` — Wave 4 (Gate 2/3) status.
- `PASCARD-SKELETON-SPEC.md` — PasCard product-track slice spec.
- `../m2/FE-HOWTO-compile_from_cps.md` — FE compile path.
- `../m2/GLM-QUEUE.md` — job queue the controller feeds.
- `../dossier/07-PASCARD-LANGUAGE-PLAN.md`, `08-ADABASIC…`,
  `09-CARDALOG…`, `10-KARDA…` — per-language plans.
- `src/pascard/` — product-track reference skeleton.
