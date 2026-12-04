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

**Superseding law (same day, controller):** P25 / A48 / K33 and any
“complete previous review” red are **cancelled**. Further Stage 0 reds follow
[`FINITE-RED-PROTOCOL-2026-09-18.md`](./FINITE-RED-PROTOCOL-2026-09-18.md):
one seam, 8–16 measured leaves, Astra authors, mechanical preflight, then a
different Astra review. Held tests stay unapplied.

## Frozen lanes

| Lane / package | Immutable base | Architectural defect | Authentic production seam | Red-contract status | Next bounded package | Luna writer | Astra reviewer | Held-test dependency |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| CABOL shared schema | `51907d7782e74b1e1fc346c3d26fa30f7d70faea` | R19 is accepted; cumulative integration is blocked by stale fixture metadata, not a schema heuristic. | `_load_catalog_authority` → `validate_authority` and `audit_reconciliation` over pinned physical bytes. | **Astra accepted** R19 red/code pair. | Apply and verify H-CABOL-01 only after approval; then focused schema dependency integration. | None; accepted candidate is frozen. | Completed: `cabol-shared-schema-r19-astra-2026-09-17`. | H-CABOL-01. |
| PasCard finite red | `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f` | Root/component identity, ordinary destructuring, literal framing and exact OCaml bytes, interface/wrapper exports, module identity and Dune ownership remain inconsistent. | Real OCaml compiler/inventory producer, independent checker and ownership validator, compiler-valid compile/run specimens, both byte evaluators and exact obligation-set comparison. | **P24 rejected** (`3b59a0b1` / `cda402efa`). P25 cancelled. | One finite-red design per the protocol: one ordinary destructuring pair plus its denied sibling, measured leaf table, 8–16 rows. | Unassigned. | Design Astra measures first; different Astra reviews the red. | None known. |
| AdaBasic finite red | `27adeb8011d55a650efa0af8d1fad9037595ea29` | Graphs are reconstructed projections. Queries create applications and change allocation/exception identities; lookup does not consume evaluated environment edges. | Live `_ast_flow_analysis` pre-query boundary, native result versus real consumer flow, correctly attributed reads of existing evaluated records, fresh checker and zero-obligation checks. | **A47 rejected** (`0a60377` / `adbf730b3`). A48 cancelled. | Wait. No A48. One finite-red design only after the PasCard finite design commit exists. | Unassigned. | Same protocol; do not start in parallel from the old launch order. | H-ADABASIC-01. |
| Karda finite red | `a9e64aaec6a3171a07d260f82526c291637d54e4` | Adapter decisions still do not prove selected identities and real dataflow. Namespace certificates, installed-writer evidence and Dune source/result binding remain incomplete. | Deterministic adapter selection at each retained path; OCaml compile/link/run; producer, independent checker and hidden-view namespace paths; authentic installed writer; exact Dune source through producer/checker/CLI. | **K32 rejected** (`12e573b` / `6f418410c`). K33 cancelled. | Wait. No K33. One finite-red design only after the PasCard finite design commit exists. | Unassigned. | Same protocol; do not start in parallel from the old launch order. | H-KARDA-01. |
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
| PasCard P23 base snapshot | `/tmp/cabol-pascard-stage0-r23-luna` / `family/pascard-stage0-r23-luna` | `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f` | Base before P23; design is `WO-PASCARD-P23-RED-DESIGN-2026-09-18.md`. |
| PasCard P23 rejected red | `/tmp/cabol-pascard-stage0-r23-luna` / `family/pascard-stage0-r23-luna` | `7d4517c4f2a0bcd70da16e87453f511129513c8b` | `lode/critical-review/pascard-stage0-r23-red-astra-2026-09-18/REVIEW.md`. |
| PasCard P24 rejected red | `/tmp/cabol-pascard-stage0-r24-luna` / `family/pascard-stage0-r24-luna` | `3b59a0b1b99ba264ef049884c25df4b71814e564` | `lode/critical-review/pascard-stage0-r24-red-astra-2026-09-18/REVIEW.md`; focused evidence `/tmp/pascard-stage0-r24-red-astra-2026-09-18-review`. |
| AdaBasic candidate | `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice44-luna` / `family/adabasic-stage0-r7-slice44-luna` | `27adeb8011d55a650efa0af8d1fad9037595ea29` | `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice44-astra-review-6x8z96y9` |
| AdaBasic A45 base snapshot | `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice45-luna` / `family/adabasic-stage0-r7-slice45-luna` | `27adeb8011d55a650efa0af8d1fad9037595ea29` | Base before the A45 red was authored. |
| AdaBasic A45 rejected red | `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice45-luna` / `family/adabasic-stage0-r7-slice45-luna` | `770cd2732310c36bcf62a303c049d1d922b667be` | `lode/critical-review/adabasic-stage0-r7-slice45-red-astra-2026-09-18/REVIEW.md` |
| AdaBasic A46 base snapshot | `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice46-luna` / `family/adabasic-stage0-r7-slice46-luna` | `27adeb8011d55a650efa0af8d1fad9037595ea29` | Base before A46; design is `WO-ADABASIC-A46-RED-DESIGN-2026-09-18.md`. |
| AdaBasic A46 rejected red | `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice46-luna` / `family/adabasic-stage0-r7-slice46-luna` | `9e6c42d80f38b74b6cc50134266f28778cd0132a` | `lode/critical-review/adabasic-stage0-r7-slice46-red-astra-2026-09-18/REVIEW.md`. |
| AdaBasic A47 rejected red | `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice47-luna` / `family/adabasic-stage0-r7-slice47-luna` | `0a6037719fbf46705393549c18994cea0626eaf3` | `lode/critical-review/adabasic-stage0-r7-slice47-red-astra-2026-09-18/REVIEW.md`; author manifest `/tmp/adabasic-a47-evidence/a47-results-complete.json`. |
| Karda candidate | `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r30-luna` / `family/karda-stage0-r30-luna` | `a9e64aaec6a3171a07d260f82526c291637d54e4` | `/tmp/karda-r30-astra-review-20260918` |
| Karda R31 base snapshot | `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r31-luna` / `family/karda-stage0-r31-luna` | `a9e64aaec6a3171a07d260f82526c291637d54e4` | Base before the R31 red was authored. |
| Karda R31 rejected red | `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r31-luna` / `family/karda-stage0-r31-luna` | `a989d48c807f5968e389a93a1276065ae683eea9` | `lode/critical-review/karda-stage0-r31-red-astra-2026-09-18/REVIEW.md`; focused receipt `/tmp/karda-r31-astra-focused-review.json`. |
| Karda R32 rejected red | `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r32-luna` / `family/karda-stage0-r32-luna` | `12e573b4026e5c56ef54afd399d98498e40c3868` | `lode/critical-review/karda-stage0-r32-red-astra-2026-09-18/REVIEW.md`; author receipt `/tmp/karda-r32-red-results-v2.json`. |
| CardaLog | `/tmp/cabol-cardalog-stage0-r7a30-luna` / `family/cardalog-stage0-r7a30-luna` | `0076a36e19e132ccebc9c794ca004e3173a8576f` | `/tmp/cardalog-r7a29-astra-review` |
| CardaLog C1 red | `/tmp/cabol-cardalog-stage0-c1-replay-red` / `family/cardalog-stage0-c1-replay-red` | `ebaac734e3bf83a443432b1bf897b5fc077da13b` | Red contract not authored. |
| CardaLog C2 red | `/tmp/cabol-cardalog-stage0-c2-deadline-tool-red` / `family/cardalog-stage0-c2-deadline-tool-red` | `ebaac734e3bf83a443432b1bf897b5fc077da13b` | Red contract not authored. |
| CardaLog C3 red | `/tmp/cabol-cardalog-stage0-c3-process-red` / `family/cardalog-stage0-c3-process-red` | `ebaac734e3bf83a443432b1bf897b5fc077da13b` | Red contract not authored. |
| CardaLog C4 red | `/tmp/cabol-cardalog-stage0-c4-archive-red` / `family/cardalog-stage0-c4-archive-red` | `ebaac734e3bf83a443432b1bf897b5fc077da13b` | Red contract not authored. |
| CardaLog C5 red | `/tmp/cabol-cardalog-stage0-c5-dune-package-red` / `family/cardalog-stage0-c5-dune-package-red` | `ebaac734e3bf83a443432b1bf897b5fc077da13b` | Red contract not authored. |

The CardaLog `0076a36` commit is retained only as rejected red-contract evidence.
It is not the base for green implementation. The five CardaLog packages start
from the immutable production base and receive separate red reviews.

## Fresh-continuation launch order — CANCELLED

The P25 / A48 / K33 parallel Astra-design launch is **cancelled**. Those
packages would repeat the reject mill: unbounded predecessor matrices,
unmeasured oracles, and Luna authorship of 100+ leaf tests.

Frozen rejected tips remain evidence. Do not author P25, A48, or K33. Do not
collapse a predecessor review into a larger matrix. Do not start three
language reds in parallel from this list.

**Replacement order** (see the finite-red protocol):

1. Abort any live P25 / A48 / K33 child.
2. PasCard: one measured finite-red **design** (leaf table only) on base
   `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f`, one seam, 8–16 leaves.
3. After that design commit exists, Astra authors the test from the table.
   Preflight, then a different Astra reviews. Luna does not invent oracles.
4. AdaBasic, Karda, and CardaLog C1 wait for that PasCard design commit.
   CardaLog still must not revive monolithic R7a30.

## Dispatch law after reset

The finite-red protocol is now the dispatch law for Stage 0 reds. Summary:

1. Design Astra **measures** the exact base and commits a closed leaf table
   before any test author starts.
2. Astra authors the red from that table. Luna may copy a committed table
   only. Luna does not write unmeasured reds.
3. A different fresh Astra agent reviews the immutable red commit after
   mechanical preflight. It records `ACCEPT` or `REJECT` and never opens a
   production ACL on reject.
4. Luna receives a **production** work order only after that exact red commit
   is accepted. One writer owns one language worktree.
5. A different fresh Astra agent reviews the immutable green candidate.
6. Focused semantic checks run before heavyweight qualification. Full Dune,
   mutation, corpus and integration gates require later controller scheduling.
7. If ghost agents or the thread cap prevent useful workers, preserve state.
   Do not fill the gap with controller frontend implementation. Do not
   compensate by launching three unbounded designs.
