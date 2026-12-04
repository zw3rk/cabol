# WORK ORDER — Lane DEMO: first loop family WITH ledger effects (on-chain demo spike)

**Date:** 2026-10-03 · **Controller:** kimi (pane 0:4.1) · **Implementor:** mus (pane 0:4.2)
**Dossier:** `lode/critical-review/midnight-ledger-loop-demo-2026-10-03/`

## Context

`lode/CURRENT-LIMITATIONS.md` §9(a): all R7 loop families are stateless, and
stateless circuits are platform-unprovable (proven on preprod
2026-10-02). Therefore **no on-chain call demo of loop lowering is possible
on any route** until a loop family WITH ledger effects exists. None exists in
the corpus. This lane authors the first one and pushes it as far as the
platform allows, honestly recording wherever it stops.

## Non-interference frame (hard)

Codex is implementing `lode/MIDNIGHT-PRODUCT-WORKFLOW-PLAN.md` in separate
worktrees. This lane creates NEW files only, inside the ACL below. It must
not modify ANY existing file — no `src/`, no `test/` (including
`test_midnight.ml`, which is codex-controller-owned during their programme),
no existing example, no dune file, no schema. Compiler-side blockers are a
legitimate terminal result: record them verbatim, plus a precise
"compiler change that would be needed" proposal section — but do NOT
implement such changes. That is a future controller WO after codex's
programme settles.

## ACL (write exactly these, nothing else)

- `examples/midnight/r7_ledger_map_loop.cabol` (NEW file — see Phase 0 gate)
- `lode/critical-review/midnight-ledger-loop-demo-2026-10-03/**`
- `SCRATCH/midnight-ledger-loop-2026-10-03/**`

Do NOT commit anything. Controller integrates.

## Phase 0 — example-directory gate check (before writing any contract)

Determine whether any build gate or test enumerates `examples/midnight/*.cabol`
(grep `test/`, `src/`, `scripts/` for `examples/midnight`). If adding a file
there would change an existing gate's behavior (expected-blocker registries,
golden lists), DO NOT add it: put the probe contract under the SCRATCH dir
instead and record the finding. Report the Phase 0 finding either way in
EVIDENCE §0.

## Phase 1 — author + compile probe

Author a CABOL contract with:

- a ledger `MAP-OF` declaration,
- a bounded loop (start with bound 4–8, e.g. `PERFORM VARYING IDX FROM 1 BY
  1 UNTIL IDX > 4`) whose body inserts one map entry per iteration, keyed so
  that after unrolling each iteration's key is a distinct compile-time
  literal (the promoted map-insert policy and the
  `reject-duplicate-normalized-map-output-keys-v1` fail-closed policy both
  key on this),
- disclosed map writes (the promoted path carries `writeEventId` metadata),
- optionally a plain disclosed scalar ledger write OUTSIDE the loop
  (repeated scalar writes to the same target hit
  `reject-repeated-targets-v1` — do not put per-iteration scalar writes to
  one target in the loop).

Compile with the direct route (default backend). Record verbatim: Ready /
not-Ready, every blocker token, and the artifact set. If refused, iterate on
the SOURCE shape only (key type variants, bound size, disclosure placement —
a few bounded variants) to find a promoting shape. Never iterate by touching
the compiler.

STOP conditions (report, do not fix): any blocker whose lifting would
require changes to `src/` or `test/`, especially the codex-controller glue
(`backend.ml`, `midnight_js_package`, `direct_zkir_emit`,
`direct_zkir_boundary`, `exec_ir_emit`, `cli_summary`,
`official_external_contract`, `replay_file`).

## Phase 2 — proving ladder (only if Phase 1 reaches Ready)

Package + key lifecycle + proof-server ladder (`/check`, then `/prove`) via
the established harness conventions (`build/midnight-direct/` layouts,
`r7-rehearse.mjs` pattern). Probe local proof-server availability first; if
absent, record the environmental blocker and stop the phase — that is data,
not failure.

## Phase 3 — devnet cycle (only if Phase 2 /prove is green)

Local devnet deploy + one positive call + state readback via the established
harness. If devnet is not up, record the environmental blocker.
**Preprod is NOT authorized** (faucet/human steps; that is a controller
decision) — this lane stops at devnet.

## Method discipline

- `dune build -j 1` if a rebuild is needed; invoke
  `_build/default/src/cabol.exe` directly; never race the dune lock.
- 5-min load < 40 before ladder/deploy runs; record load in evidence headers.
- Verbatim outputs and SHA256 digests for every artifact and every blocker.

## Deliverables

- `EVIDENCE.md` — §0 gate finding, every compile variant with verbatim
  blocker text, ladder/deploy logs or environmental blockers.
- `REPORT.md` — terminal state (one of: promoted+deployed / promoted+proving
  only / Ready+packaged only / fail-closed with exact blocker), and the
  "compiler change that would be needed" proposal section if stopped.
- `status.json` — machine-readable terminal state.

## Acceptance

Controller independently re-runs the compile of the final contract shape,
verifies the claimed Ready/blocker status byte-for-byte, re-checks any
proof/deploy evidence against the artifacts, and confirms the ACL was
respected (zero existing files modified).
