# /goal — Wave -1: Archive Tag & Repository Consolidation (~85% Footprint Cut)

Consolidate the repository **before** building `Cardano_ir` (Wave 1) and
lifting the closed-world frontends (Wave 2) so neither humans nor worker lanes
have to navigate ~165 MB of superseded `lode/` dossiers, retired compatibility
modules, or dead `legacy/` examples.

Default to `BUILD` policy per `CLAUDE.md`. Keep **CABOL proper** (`src/parser/`,
`src/cps/`, `src/uplc/`, `test/contracts/`, `test/golden/`), **Midnight**, and
**Blaster status** 100% green. Zero agent attribution in commits (`Moritz
Angermann <moritz@zw3rk.com>`).

---

## 0. Freeze Historical Provenance First (Non-Negotiable)

Before deleting a single file, create an annotated (and signed, when GPG is
available) archive tag at the pre-consolidation `HEAD`:

```bash
git tag -s archive/v0.1.0-closed-world \
  -m "Pre-consolidation snapshot with full historical lode dossiers and legacy routes"
```

Every historical review dossier, SHA-256 receipt, and retired route remains
permanently auditable via `git show archive/v0.1.0-closed-world:<path>`.

---

## 1. Amend `CLAUDE.md` Evidence Policy

In `CLAUDE.md` (`AGENTS.md` symlinks to it), replace the verbatim-hoarding
clauses (`Existing sealed evidence remains historical and truthful` and
`Preserve external/Fable architecture reviews verbatim here...`) with:

> **Living-tree hygiene**: Git history and release/archive tags
> (`archive/v0.1.0-closed-world`, `v0.1.0`, …) are the archive of record.
> Delete superseded `.goal`/`.plan` files, review dossiers, retired compiler
> routes, and historical battery logs from `HEAD` once their decisions are
> folded into code, tests, or `lode/ARCHITECTURE.md`.

Preserve all standing sections in `CLAUDE.md` (Execution policy, Compiler and
language invariants, **Language-family open-world & authentic-lineage
invariants**, Bounded builds, Contract review comments).

---

## 2. Directory-by-Directory Consolidation Plan

Execute each step cleanly, updating `dune` stanzas, `Makefile` targets, and
tests that referenced deleted retired routes. Never weaken CABOL, Midnight, or
Plutus V3 semantic assertions.

### 2.1 `lode/` (~165 MB → < 1.5 MB)
- **Delete**:
  - `git rm -r lode/critical-review/`
  - `git rm -r lode/language-family/critical-review/` (if present)
  - `git rm -r lode/language-family/dossier/` (if present)
  - `git rm -r lode/language-family/corpus-translation-2026-09-17/`
  - `git rm -r lode/language-family/cost-autoresearch-2026-10-13/`
  - `git rm -r lode/language-family/gap-closure-2026-10-03/`
  - `git rm -r lode/language-family/explicit-purpose-2026-10-12/`
  - Historical top-level `lode/` wave/review/session logs:
    `lode/GOAL-*`, `lode/FABLE5-*`, `lode/DEFECT-REMEDIATION-*`,
    `lode/SESSION-*`, `lode/FIVE-LANGUAGE-ANALYSIS-*`
  - Superseded `lode/language-family/` goals/plans/status files:
    `WAVE*`, `GOAL-*`, `FOUR-COMPLETE*`, `TIER12*`, `WO-*`, `GEMINI-*`,
    `CARDANO-CORPUS-*`, `GAP-CLOSURE-*`, `EXPLICIT-PURPOSE-*`
- **Keep**:
  - `lode/ARCHITECTURE.md`, `lode/SUBSTRATE_OVERVIEW.md`, `lode/STATE.md`,
    `lode/GAPS.md`, `lode/ROADMAP.md`, `lode/DEBT.md`
  - Active Blaster status files needed by `test-blaster-status`:
    `lode/BLASTER_STATUS.json`, `lode/BLASTER_STATUS.md`,
    `lode/BLASTER_NEXT.md`, `lode/BLASTER_CORPUS_WRITEUP.md`
  - `lode/contract-review/` (active review thread ledger)
  - `lode/language-family/{README.md, SURFACE-RETIREMENT-POLICY.md, ADABASIC-LINQ-W8.md, BACKLOG-CARDASQL.md, OPEN-WORLD-AUTHENTIC-LINEAGE.goal, OPEN-WORLD-GOLDEN-SPEC.md, waves/}`

### 2.2 `src/backend/`
- **Audit & delete retired residual/compatibility builders** once all callers
  are migrated or retired:
  - `residual_line_dsl.{ml,mli}`
  - `residual_c01.{ml,mli}`
  - `residual_sc_pred.{ml,mli}`
  - `residual_list_rec.{ml,mli}`
  - `enrolled_sc_fragment.{ml,mli}`
  - `flagship_envelope_core.{ml,mli}`
  - Deprecated `source_map_v3.{ml,mli}` alias (keep `source_map_v3_reader.{ml,mli}`)
- **Keep** (`src/backend/dune`):
  - `compile`, `cps_builder`, `apply_params`, `purpose_gate`,
    `purpose_gate_names`, `eval_reference`, `eval_cost`, `pluc_process`,
    `pluc_process_contained_core`, `publication_fs`, `publication_fs_core`,
    `source_map_v3_reader`, `backend_artifacts`, `backend_config`,
    `backend_input`, `diagnostic`, `family_diagnostic_emit`, `mock`
  - (If a Wave 2 frontend temporarily still references `residual_sc_fragment`,
    either keep only the minimal shared stub until Wave 2 deletes it or isolate
    it clearly as `DEPRECATED` for Wave 2 removal.)

### 2.3 Four Family Frontends (`src/{pascard,adabasic,karda,cardalog}`)
Prune dead compatibility/legacy/flagship-envelope shims and update each
directory's `dune` file so Wave 2 starts from a clean slate:
- **`src/pascard/`**: delete `flagship_envelope.ml`, `flagship_process.ml`,
  `route_capability.ml`, `v2_teaching_core.ml`, `surface_ast.ml` (v2 shims),
  and per-predicate closed-world shims (`value_predicates.ml`,
  `validity_upper.ml`, `output_datum.ml`, `reward_cred.ml`, `gov_boundary.ml`)
  plus `test/pascard_legacy_regression*` if present.
- **`src/adabasic/`**: delete retired `basic_ir.ml`, `residual.ml`,
  `residual_sc.ml`, `residual_sc_legs.ml`, `residual_sc_surface.ml`,
  `basic_fc01_residual.ml`, `basic_fc03_residual.ml`, `basic_fc05_residual.ml`,
  `basic_fc06_residual.ml`, `basic_governance_residual.ml`,
  `basic_minting_residual.ml`, `basic_rewarding_residual.ml`,
  `basic_validity_end_residual.ml`, `basic_value_residual.ml` (update
  `adabasic_contract_cli.ml` / `dune` accordingly; keep `midnight_*` intact).
- **`src/cardalog/`**: delete retired `bounded_auth_cps.ml`,
  `bounded_auth_plan.ml`, `fc01_live_*`, `fc03_*`, `fc05_*`, `fc06_*`,
  `residual_sc_narrowing.ml`, `residual_sc_outputs_sum_cps.ml`,
  `residual_sc_surface.ml`, `residual_sc.ml` (keep `midnight_*` and
  `locked_*` parser/checker scaffolding for Wave 2).
- **`src/karda/`**: delete retired `flagship_envelope.ml`, `fc01*`, `fc03*`,
  `fc05*`, `family_policy*`, `compatibility.ml`, `narrowing*`,
  `residual_sc.ml`, `audit_plan.ml` (keep `midnight_*` and `locked_*` /
  `array_ir.ml` scaffolding for Wave 2).

### 2.4 `examples/`
- **Delete**:
  - `examples/pascard/legacy/`
  - `examples/adabasic/legacy/` and `examples/adabasic/identity/`
  - `examples/karda/legacy/`
  - `examples/cardalog/legacy/`
  - Wave-6/10 staging docs (`README-vault-stages.md`,
    `STATUS-portfolio-pascard.md`, `EXTERNAL-REVIEW-SYNTHESIS.md`, etc.)
- **Keep**:
  - `examples/complex/` (CABOL DeFi/ZK contracts)
  - `examples/midnight/`
  - `examples/{pascard,adabasic,karda,cardalog}/` (top-level live samples only)
  - `examples/family/` (active cross-language Rosetta / FC contracts)

### 2.5 `examples/corpus-idiomatic/`
- **Delete** multi-round historical battery directories (`r27-batteries/`
  through `r36-batteries/`), `.prefail` logs, retired `.head.*` snapshots, and
  per-round fetch ledgers.
- **Keep** `units.jsonl` (or active `cabol-ledger/records.jsonl`), live wire
  fixture vectors, active verification script(s), and generated `STATUS.md`.

### 2.6 `comparison/`
- **Delete** broken 2025 `comparison/output/`, `comparison/test-project/`, and
  stale GHC-9.8 workaround scripts.
- **Keep** `comparison/compiled/` (referenced by `make test-equivalence`) and
  create a clean placeholder `comparison/v3-bench/README.md` for Wave 3.

---

## 3. Verification Gates (Must All Pass Before Wave -1 Closes)

Run with bounded Dune jobs (`-j 1`):

```bash
nix develop -c dune build -j 1
nix develop -c make test-unit
nix develop -c make test-cps
nix develop -c make test-golden-uplc
nix develop -c make test-blaster-status
nix develop -c make test-midnight-unlowered-guard
nix develop -c make test-midnight-cli-tokens
```

Also verify:
- Repository unpacked footprint dropped dramatically (`du -sh lode/ src/ examples/`).
- `git tag -v archive/v0.1.0-closed-world` succeeds (archive tag exists).
- `scripts/smoke_static_release.sh` still passes (update any sample path if a
  deleted legacy sample was referenced).
- Zero untracked junk, zero `Co-Authored-By:` trailers, clean `git status`.
