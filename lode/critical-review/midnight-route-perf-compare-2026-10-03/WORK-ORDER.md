# WORK ORDER — Lane PERF: measured direct vs compact-managed route comparison

**Date:** 2026-10-03 · **Controller:** kimi (pane 0:4.1) · **Implementor:** mus (pane 0:4.2)
**Dossier:** `lode/critical-review/midnight-route-perf-compare-2026-10-03/`

## Context

The user asked "Do we have perf numbers for direct/non-direct paths?" There is
no consolidated, honestly-measured comparison. Numbers exist scattered across
dossiers (proof sizes 4508 B in Lane S, keygen timings, compile timings,
preprod tx hashes) but no single measured artifact answers the question.
This lane produces it.

## Non-interference frame (hard)

Codex is implementing `lode/MIDNIGHT-PRODUCT-WORKFLOW-PLAN.md` in separate
worktrees off branch `midnight/product-controller-20261003`. Its ownership
table (lanes A–H plus controller glue) is off-limits. This lane is
**read-only on the entire repo** except the two write paths below. No file
under `src/`, `test/`, `examples/`, `docs/`, `nix/`, `runtime/`, no dune file,
no existing dossier may be modified. If any measurement seems to require such
a modification, STOP and record the blocker instead.

## ACL (write exactly these, nothing else)

- `lode/critical-review/midnight-route-perf-compare-2026-10-03/**`
- `SCRATCH/midnight-perf-2026-10-03/**`

Do NOT commit anything. Controller integrates.

## Measurements required

Every number must carry: exact command, host (`uname -a`), date, route,
circuit, and SHA256 digest of the artifact measured. Tables must visually
distinguish **fresh** (measured now) from **cited** (from a dossier, with
exact path + section).

1. **Compile wall time.** Circuits: all six `examples/midnight/*.cabol`
   (`privacy_bulletin_board`, `r7_dyn_until`, `r7_dyn_varying`,
   `r7_dyn_if_defer`, `r7_inspect_tally`, `r7_inspect_replacing`).
   Direct route (default `official-direct-zkir`): 5 runs each, report
   median/min/max. Managed route (`--midnight-backend compact-managed-zkir`
   + the `CABOL_MIDNIGHT_COMPACTC` handoff): probe availability first
   (`command -v compactc`, env var); if available, same 5×6 matrix; if not,
   mark environmental and cite the committed dossier timings.
   Note the known compactc depth wall (CURRENT-LIMITATIONS §8): managed
   compiles of the 512-unrolled R7 families are EXPECTED to time out —
   cap at 120 s per run, record timeout as the datum, do not retry-loop.
2. **Artifact sizes.** Per circuit per route: zkir JSON, `.bzkir`, prover
   key, verifier key, proof blob, full package tree — byte counts + SHA256
   in a table. Use existing layout trees (`build/midnight-direct/layout-v2/`
   etc.) as cited sources where regeneration would need missing tools.
3. **Proof-server latency.** Probe local proof-server (established harness
   conventions). If up: time `/check` and `/prove` ×3 rounds for the three
   bulletin-board circuits, fresh. If down: cite Lane S / G4 dossier numbers
   (exact refs), marked cited.
4. **On-chain costs.** From existing preprod evidence only (no new on-chain
   submissions): tx sizes / fees per leg (deploy, POST, CLEAR) for the
   managed route (`midnight-testnet-deploy-2026-09-30`) and the direct route
   (`midnight-g5-preprod-direct-2026-10-02`, `midnight-onchain-r7-native-2026-10-02`).
   Indexer re-query if reachable (cite response); else dossier-cited.
5. **Route-semantics caveat section.** Managed emits IR v2.0, direct v2.1
   (or minor-0 under the flag); artifact sizes are NOT apples-to-apples
   across IR minors — state this explicitly wherever compared.

## Method discipline

- Build once if needed: `dune build -j 1`; then invoke
  `_build/default/src/cabol.exe` directly (never two concurrent dune
  invocations — the build lock races).
- Before each measurement batch: record 1/5/15-min load in the evidence
  header; run batches only when 5-min load < 40.
- Timeouts are data. Mismatches are data. Nothing gets massaged.

## Deliverables

- `EVIDENCE.md` — raw command outputs, load headers, full tables.
- `REPORT.md` — summary tables + honest caveats (fresh vs cited,
  environmental gaps, IR-minor caveat).
- `perf.json` — machine-readable form of every measured/cited datum with
  provenance field (`fresh` | `cited:<dossier-path>`).

## Acceptance

Controller independently re-runs a sample of the fresh measurements and
spot-checks every citation against the named dossier. Any number that
cannot be traced to a command line or a citation fails the lane.
