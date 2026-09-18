# Stage 0 test and architecture reset — 2026-09-18

This record freezes the incremental correction loop. No frontend production
change may start from a red contract that lacks fresh Astra acceptance. A red
review must establish authentic positives, intended semantic negatives,
compiler/runtime validity where claimed, the exact immutable base outcome, and
the real production seam. Missing APIs, setup failures, source spelling,
synthetic events, inferred inputs, reconstructed projections and stale result
dictionaries are not red evidence.

No backward-compatibility constraint applies. Replace flawed internal designs
directly after the red contract is accepted.

## Frozen lanes

| Lane / package | Immutable base | Architectural defect | Authentic production seam | Red-contract status | Next bounded package | Luna writer | Astra reviewer | Held-test dependency |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| CABOL shared schema | `51907d7782e74b1e1fc346c3d26fa30f7d70faea` | R19 is accepted; cumulative integration is blocked by stale fixture metadata, not a schema heuristic. | `_load_catalog_authority` → `validate_authority` and `audit_reconciliation` over pinned physical bytes. | **Astra accepted** R19 red/code pair. | Apply and verify H-CABOL-01 only after approval; then focused schema dependency integration. | None; accepted candidate is frozen. | Completed: `cabol-shared-schema-r19-astra-2026-09-17`. | H-CABOL-01. |
| PasCard R23 | `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f` | Root/component identity, ordinary destructuring, literal framing and exact OCaml bytes, interface/wrapper exports, module identity and Dune ownership remain inconsistent. | Real OCaml compiler/inventory producer, independent checker and ownership validator, compiler-valid compile/run specimens, both byte evaluators and exact obligation-set comparison. | **Missing.** R22 red `a9fc712f92d174f3b2f4607d686f0cdcb4b5b364` was Astra rejected in `4df8f4ad4`: its three authentic failures omitted required pairs, independent byte-span evidence and retained leaf results. P23 design is `a3c72e8d1`. | P23 semantic red contract only. | Luna P23 author queued; the current thread cap refused dispatch. | A different fresh P23 Astra reviewer after the red commit. | None known. |
| AdaBasic Slice46 | `27adeb8011d55a650efa0af8d1fad9037595ea29` | Graphs are reconstructed projections. Queries create applications and change allocation/exception identities; lookup does not consume evaluated environment edges. | Live `_ast_flow_analysis` pre-query boundary, native result versus real consumer flow, transparent reads of existing evaluated records, fresh checker and zero-obligation checks. | **Missing.** A45 red `770cd2732310c36bcf62a303c049d1d922b667be` was Astra rejected in `983788206`: it observed post-consumer snapshots, omitted consumer-flow assertions and contained an invalid hidden `B` variant. A46 design is `5deb90799`. | Slice46 evaluated-graph red contract only. | Active: `/root/adabasic_a46_red_luna`. | A different fresh Slice46 Astra reviewer after the red commit. | H-ADABASIC-01. |
| Karda R32 | `a9e64aaec6a3171a07d260f82526c291637d54e4` | Adapter decisions still do not prove selected identities and real dataflow. Namespace certificates, installed-writer evidence and Dune source/result binding remain incomplete. | Deterministic adapter selection at each retained path; OCaml compile/link/run; producer, independent checker and hidden-view namespace paths; authentic installed writer; exact Dune source through producer/checker/CLI. | **Missing.** K31 red `a989d48c807f5968e389a93a1276065ae683eea9` was Astra rejected in `0a5ef6980`: wrong-adapter routing, interface-only dependency checks, incomplete namespace paths, fake writer flow and disconnected Dune evidence. | K32 red-contract design, then a new test-only author package. | Unassigned; thread cap prevented another useful slot. | Fresh K32 design Astra, then a different fresh red reviewer. | H-KARDA-01. |
| CardaLog execution/replay | `ebaac734e3bf83a443432b1bf897b5fc077da13b` production base; provisional red `0076a36e19e132ccebc9c794ca004e3173a8576f` | Acceptance consumes caller claims without six fresh replays, complete retained bytes/roots/openings, or full in-process verifier selection. | `run_reproduction` → `validate_reproduction_evidence` → normal dispatcher/full verifier, with independent source/candidate/verifier pins. | **Astra rejected** provisional monolithic red. Its events and documents are synthetic or malformed. | C1 trusted execution and replay red contract. | None until C1 Astra acceptance. | Fresh C1 red-contract Astra required. | H-CARDALOG-01; other CardaLog holds stay separate. |
| CardaLog deadline/tool environment | Same production base; no package candidate. | Deadlines can refresh or omit operations; policy falls back to ambient tools/environment. | `Deadline`, `run_dispatch`, `_run`, authentication/Git/compiler/analyzer paths and real Make/tool environment attacks. | **Missing.** | C2 deadline and tool-environment red contract, after C1 seam is fixed or with an independent accepted fixture. | None until C2 Astra acceptance. | Fresh C2 red-contract Astra required. | H-CARDALOG-04 affects harness expectations. |
| CardaLog process ownership | Same production base; no package candidate. | Detached/nested descendants leak; scanner errors lose ownership; nonzero status and streams become timeout results. | Shared process owner, `run_phase`, `run_bounded`, and real bounded ready-child/scanner-error/sentinel programs. | **Missing.** | C3 process-ownership red contract. | None until C3 Astra acceptance. | Fresh C3 red-contract Astra required. | H-CARDALOG-04. |
| CardaLog archive authentication | Same production base; no package candidate. | Extraction collapses duplicate/alias names and does not authenticate the complete pinned tree and member types. | Git archive/tree authentication and `_safe_extract` with before-write observations and bounded reads. | **Missing.** | C4 archive-authentication red contract. | None until C4 Astra acceptance. | Fresh C4 red-contract Astra required. | None. |
| CardaLog Dune/package ownership | Same production base; no package candidate. | Package inference, include ownership, byte spans, ordered-set context and generator replacement evidence disagree across paths. | Authenticated producer, `reconstruct_dune_certificate`, independent comparison, and bounded `dune describe rules --no-config --cache=disabled -j 1`. | **Missing.** | C5 Dune/package-ownership red contract. | None until C5 Astra acceptance. | Fresh C5 red-contract Astra required. | H-CARDALOG-02, H-CARDALOG-03 and H-CARDALOG-05. |

The held-test packet was independently reviewed in controller commit
`91bba9e528c142d20a11fcdb2447ec221545e70a` and revised in
`156b6d9ab`. The eight corrections remain unapplied and require explicit user
approval. The revised packet pins the original bytes, distinguishes two
semantic oracle corrections, and separates the unrun CardaLog repeated-env
negative from the recorded 25/25 repaired functions.

## Frozen worktrees and evidence

Every listed snapshot was clean and passed `git diff --check` when recorded.
Historical rows identify immutable commits even where the same worktree later
advanced to a rejected red commit.

| Lane | Frozen worktree / branch | Frozen tip | Preserved evidence |
| --- | --- | --- | --- |
| CABOL | `/Users/angerman/Projects/zw3rk/cabol-shared-schema-r19-luna` / `fix/cabol-shared-schema-r19-luna` | `51907d7782e74b1e1fc346c3d26fa30f7d70faea` | `/tmp/cabol-shared-schema-r19-review-20260917` |
| PasCard R22 base snapshot | `/tmp/cabol-pascard-stage0-r22-luna` / `family/pascard-stage0-r22-luna` | `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f` | `/tmp/pascard-r21-independent-review` |
| PasCard R22 rejected red | `/tmp/cabol-pascard-stage0-r22-luna` / `family/pascard-stage0-r22-luna` | `a9fc712f92d174f3b2f4607d686f0cdcb4b5b364` | `lode/critical-review/pascard-stage0-r22-red-astra-2026-09-18/REVIEW.md` |
| PasCard R23 successor | `/tmp/cabol-pascard-stage0-r23-luna` / `family/pascard-stage0-r23-luna` | `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f` | P23 red not authored; design is `WO-PASCARD-P23-RED-DESIGN-2026-09-18.md`. |
| AdaBasic candidate | `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice44-luna` / `family/adabasic-stage0-r7-slice44-luna` | `27adeb8011d55a650efa0af8d1fad9037595ea29` | `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice44-astra-review-6x8z96y9` |
| AdaBasic A45 base snapshot | `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice45-luna` / `family/adabasic-stage0-r7-slice45-luna` | `27adeb8011d55a650efa0af8d1fad9037595ea29` | Base before the A45 red was authored. |
| AdaBasic A45 rejected red | `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice45-luna` / `family/adabasic-stage0-r7-slice45-luna` | `770cd2732310c36bcf62a303c049d1d922b667be` | `lode/critical-review/adabasic-stage0-r7-slice45-red-astra-2026-09-18/REVIEW.md` |
| AdaBasic A46 successor | `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice46-luna` / `family/adabasic-stage0-r7-slice46-luna` | `27adeb8011d55a650efa0af8d1fad9037595ea29` | A46 author active; design is `WO-ADABASIC-A46-RED-DESIGN-2026-09-18.md`. |
| Karda candidate | `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r30-luna` / `family/karda-stage0-r30-luna` | `a9e64aaec6a3171a07d260f82526c291637d54e4` | `/tmp/karda-r30-astra-review-20260918` |
| Karda R31 base snapshot | `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r31-luna` / `family/karda-stage0-r31-luna` | `a9e64aaec6a3171a07d260f82526c291637d54e4` | Base before the R31 red was authored. |
| Karda R31 rejected red | `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r31-luna` / `family/karda-stage0-r31-luna` | `a989d48c807f5968e389a93a1276065ae683eea9` | `lode/critical-review/karda-stage0-r31-red-astra-2026-09-18/REVIEW.md`; focused receipt `/tmp/karda-r31-astra-focused-review.json`. |
| CardaLog | `/tmp/cabol-cardalog-stage0-r7a30-luna` / `family/cardalog-stage0-r7a30-luna` | `0076a36e19e132ccebc9c794ca004e3173a8576f` | `/tmp/cardalog-r7a29-astra-review` |
| CardaLog C1 red | `/tmp/cabol-cardalog-stage0-c1-replay-red` / `family/cardalog-stage0-c1-replay-red` | `ebaac734e3bf83a443432b1bf897b5fc077da13b` | Red contract not authored. |
| CardaLog C2 red | `/tmp/cabol-cardalog-stage0-c2-deadline-tool-red` / `family/cardalog-stage0-c2-deadline-tool-red` | `ebaac734e3bf83a443432b1bf897b5fc077da13b` | Red contract not authored. |
| CardaLog C3 red | `/tmp/cabol-cardalog-stage0-c3-process-red` / `family/cardalog-stage0-c3-process-red` | `ebaac734e3bf83a443432b1bf897b5fc077da13b` | Red contract not authored. |
| CardaLog C4 red | `/tmp/cabol-cardalog-stage0-c4-archive-red` / `family/cardalog-stage0-c4-archive-red` | `ebaac734e3bf83a443432b1bf897b5fc077da13b` | Red contract not authored. |
| CardaLog C5 red | `/tmp/cabol-cardalog-stage0-c5-dune-package-red` / `family/cardalog-stage0-c5-dune-package-red` | `ebaac734e3bf83a443432b1bf897b5fc077da13b` | Red contract not authored. |

The CardaLog `0076a36` commit is retained only as rejected red-contract evidence.
It is not the base for green implementation. The five CardaLog packages start
from the immutable production base and receive separate red reviews.

## Dispatch law after reset

1. A fresh Astra agent owns each red-contract review. It records exact base
   outcomes and either accepts the red contract or returns it without any green
   implementation.
2. Luna receives a production work order only after that exact red commit is
   accepted. One writer owns one language worktree.
3. A different fresh Astra agent reviews the immutable green candidate.
4. Focused semantic checks run before heavyweight qualification. Full Dune,
   mutation, corpus and integration gates require later controller scheduling.
5. If ghost agents or the thread cap prevent three useful workers, preserve
   state and start a fresh continuation. Do not fill the gap with controller
   frontend implementation.
