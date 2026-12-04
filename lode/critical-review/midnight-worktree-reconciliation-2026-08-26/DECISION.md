# Midnight worktree/branch reconciliation — decision record

**Date:** 2026-08-26
**Slice:** S1.1 of `lode/MIDNIGHT_NEXT.md`.
**Trigger:** state report found divergent Midnight heads ("richest Midnight
stack" on `feature/midnight-zkir-field-vector-index`; stale dirty sibling
`cabol-midnight-zkir-current` noted in `lode/GAPS.md:2398-2404` and
`lode/SUBSTRATE_OVERVIEW.md:401-416`).

## Inventory at decision time (master = `c3293c7d`)

| Ref / path | State | Unique vs master | Verdict |
|---|---|---|---|
| `feature/midnight-zkir-field-vector-index` @ `2fc58162` (2026-08-23) | clean, committed | **508 commits**; 1894 behind master | **Keep as forensic archive.** Contains the real proof stack (below). Do not bulk-merge. |
| `feature/midnight-zkir-direct-handoff-replay` | clean | 74 commits, 1894 behind | Keep as archive; replay-coverage slice lineage superseded by master's own coverage gates. |
| `feature/midnight-zkir-integrated-next` | clean | 96 commits, 1894 behind | Keep as archive; integrated-next lineage superseded on master. |
| `feature/midnight-zkir-support` @ `742fd7429` (2026-06-18) | clean | 1 commit ("docs: add property and Midnight target designs"); its doc blobs are **older versions** of docs that exist on master (`MIDNIGHT_ZKIR_TARGET_DESIGN.md`, `PROPERTY_TESTING_DESIGN.md`) | Fully absorbed; nothing to port. |
| `/private/tmp/cabol-midnight-audit.D6eIjt/{direct,field,integrated}` worktrees | all three **clean** | none | Created 2026-08-23 for a reconciliation audit; removed after this dossier (`git worktree remove` + prune). |
| `/Users/angerman/Projects/zw3rk/cabol-midnight*` siblings | **no longer exist** | — | The dirty sibling recorded in GAPS is already gone; GAPS note is stale and was updated. |

## What the field-vector branch actually contains

- `tools/midnight-proof-adapter/` — Rust crate `cabol-midnight-proof-adapter`
  0.6.0 (~8k lines), pinned to upstream `midnight-ledger`
  rev `b3551952593f44e82308ca4802bfb849453ea199` with `midnight-zkir`,
  `midnight-circuits =6.2.0`, `midnight-proofs =0.7.1`. This ran **real
  proofs** for six certified boundaries (identity Bytes<32>/Bytes<5>, Boolean
  identity/NOT/AND/IMPLIES) with wire protocol
  `cabol-midnight-proof-adapter-v2`, provenance manifest schema v2.
- Branch-only OCaml modules under `src/midnight/`: `proof_adapter_{driver,
  output,provenance,runtime}*`, `proof_compile_identity*`, `proof_io_layout*`,
  `proof_preimage_request.ml`, `fixed_bytes_repr.ml`,
  `source_property_{plan,run}.ml`, plus matching golden/test suites
  (branch reported 37 suites / 2,370 cases green, 76+1 Rust tests, 12 Nix
  checks).
- Branch-only handoffs `lode/SESSION-2026-08-03.md` and
  `lode/SESSION-2026-08-04.md` → **ported verbatim to master** in this slice
  per the preserve-handoffs rule.

## Decisions

1. **Ported now:** the two session-handoff documents only (verbatim).
2. **Not ported now:** all code (adapter crate + OCaml proof modules + goldens).
   Rationale: 508 commits against a master whose `backend.ml` (16.4k lines)
   and CPS have moved 1894 commits ahead; a bulk merge would be unreviewable
   and high-risk in this slice. The adapter stack also predates master's newer
   fail-closed pin/gate contracts, so it needs a dedicated re-integration
   slice, not a merge.
3. **Branch refs kept** as forensic archive (all clean and committed; deleting
   refs would destroy the only record of the certified-boundary evidence).
   Operational two-head risk is ended by removing the extra *worktrees*, not
   the history.
4. **Follow-up slices registered** (see `lode/MIDNIGHT_NEXT.md`):
   - S2 input: the branch proves the upstream toolchain pins actually prove;
     use its Cargo rev/pins and certified boundaries as reference material for
     the real-tool audit run.
   - New follow-up: "port proof-adapter stack" as a dedicated reviewed slice
     after S3/S4 freeze master-side contracts, so the adapter lands against
     frozen schemas instead of being merged into moving ones.

## Honesty notes carried from the branch handoffs

All six boundaries are local-test evidence with `officialSuccessAllowed:
false`; production transaction binding remains externally blocked (no
authoritative Midnight transaction-context binding authority upstream). None
of this constitutes full or production Midnight support.
