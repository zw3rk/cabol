# scripts/

Helper scripts for the CABOL compiler family. Prefer the Make targets
(`nix develop -c make help`); they call these with the right flags and
timeouts. This index groups the flat top level by purpose. Test-named
scripts at the top level (`test_*.py`, `test_*.sh`) are kept in place because
Make targets reference them by path.

## Generators for checked-in pages and ledgers

Run from the repository root. Outputs are deterministic.

| Script | Writes |
|---|---|
| `gen_benchmark_dashboard.py` | `docs/benchmark-dashboard.html` (saved benchmark waves plus recorded corpus ledger labels read from git revisions) |
| `gen_language_shootout.py` | `docs/language-shootout.html` (12 languages × 4 contracts, sources and Wave 4e metrics) |
| `generate_family_site_portfolio.py`, `generate_family_site_binding.py` | `docs/family-site/portfolio.html`, `binding.html` (`make generate-family-site`) |
| `gen_cabol_corpus_records.py` | the CABOL corpus ledger `examples/corpus-idiomatic/cardano-2026-08-29/cabol-ledger/records.jsonl` |
| `gen_cabol_cu230_vectors.py`, `generate_bls_fixture.py` | test vectors and fixtures |

## Corpus and benchmark runners

- `run_cabol_corpus_batteries.py`, `cabol_corpus_batteries.py` — execute the corpus wire-shape value batteries (`make` corpus targets).
- `check_cabol_corpus_records.py`, `fetch_cabol_corpus_originals.py` — verify the CABOL ledger; fetch the upstream originals.
- `check_v3_bench_o1_parity.py`, `bench.sh`, `bench_opt_levels.sh` — benchmark and optimizer comparisons (the 12-compiler V3 benchmark itself lives in `comparison/v3-bench/`).
- `compile_all_contracts.sh`, `compile_aiken_references.sh`, `reference-exes.sh` — compile everything / build pinned reference compilers.
- `create_golden_files.sh`, `check_golden_uplc.sh`, `update_all_sourcemaps.sh`, `check_golden_sourcemap_candidates.py`, `visualize_sourcemap.py` — golden UPLC and source-map maintenance.
- `check_static_release.sh`, `smoke_static_release.sh`, `verify_release_debug_env.sh` — release-binary gates.
- `lsp_probe.sh`, `make_envelope.sh`, `nest_scriptcontext_linkage.py` — small utilities (LSP smoke test, UPLC → cardano-cli envelope, one-shot corpus converter).

## Blaster (Lean proof) tooling

`run_lake_timeout.sh` (bounded `lake` wrapper — always use it), `run_blaster_manifest.sh`,
`run_blaster_prep_cek_gate.sh`, `blaster_*.py`, `patch_blaster_*.py`, `check_blaster_*`,
`validate_blaster_manifest.py`, `write_blaster_evidence_receipt.py` and the
`*.lean.fragment` files. Patches are documented in `blaster_patches/README.md`.
The `test_blaster_*` scripts at the top level exercise them.

## Subdirectories

| Directory | Contents |
|---|---|
| `test/` | Test suites run by Make targets: `test_cabol_cir_*.py` and `test_cir_*.py` (Cardano IR runtime, parity and feature checks), `report_wave4e.py`, plus `cost/`, `family/` (family corpus/ledger checkers), `kernel/`, `pascard/`, `runtime/`, `contract_review/`, `lane_dashboard/` and `midnight_*` suites |
| `cost/` | Cost measurement library (compile with the language compilers, measure with `pluc`) and correctness guard |
| `contract_review/` | `make review` / `make review-comments` — local page for character-range comments on contract sources (`contract_review.py`) |
| `lane_dashboard/` | Read-only live dashboard for parallel implementation lanes |
| `midnight/` | Midnight preprod stack, proof-server and verifier build helpers |
| `host_evidence/` | OCaml host-evidence producer and checker |
| `cabol_cap_probes/` | Small capability probe contracts |
| `test_blaster_status_fixtures/` | Synthetic corpus used by the Blaster status tests |

## Retired

The GLM-lane dispatch tests under `test/family/` (`test_glm_*`,
`test_fe_worktree_isolation.sh`) belong to retired tooling (DEBT-RC-GLM-LANE-TESTS).
Their `.grok/skills/glm-lane` scripts were removed from the tree; the history is
in git.
