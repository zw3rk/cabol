# Four-language restart review — 2026-09-08

Reviewed controller: `master`, `a83b82a0c` (2026-09-02).
Scope: repository architecture, four frontend source/test surfaces, shared
compiler and qualification machinery, live ledgers, and current worktree
heads. Three parallel read-only reviews covered the frontend pairs and shared
substrate. This is a restart assessment, not an exhaustive security audit or
a new L4 qualification. No compiler implementation was changed.

## Result

Work stopped during correctness and integration repairs. None of the four
frontends generally lowers its complete checked language to UPLC. The current
generated census records **40 L0 implementations across 32 cells**: 29 root
mismatches and 11 without accepted current source review. This describes
qualification evidence, not absence of working compiler functionality.

The last controller commit freezes the approved bounds work order
`lode/language-family/m8/WO-POSTL4-ENROLLED-BOUNDS-PURPOSE-SUBSTRATE.md`.
Its worktree `cabol-postl4-bounds-substrate-r1` is clean at the same commit:
implementation has not started. The exact limits are eight signatories,
eight FC05 Claim outputs, 64 authority inputs, and 64 outer mint policies.
Complete input lengths must be checked before an early semantic success.

## Architecture and language boundaries

CABOL runs preprocessing, parsing, validation and CPS conversion, then the
shared backend emits UPLC and Source Map v3. The four frontends have their own
parsers/checkers/IRs and reach that backend through CPS or shared ledger
predicate builders. Kernel modules own ledger layouts and data/value/interval
operations. D1 stages public commands, D2 executes and snapshots outputs, and
D3 publishes sealed evidence; having these APIs does not prove the complete
public route has run and qualified.

| Language | Present on controller | Remaining general-language boundary |
|---|---|---|
| PasCard | Typed v2 policy surface, nominal subranges, purpose-sensitive policy composition, exact public artifact profile, canonical FC00 checks, combined FC05/FC06 actions | Canonical/structured/residual fallbacks remain (`src/pascard/smoke.ml:1085`). General bounded Pascal functions, modules and control flow are not all supported on the active route. |
| AdaBasic | Rich located parser/checker, scoped Basic Core, reference evaluator, selected structural/context lowering, runtime support parameters, exact public profile | Canonical compilation remains restricted to Spending, one validator, and supported shapes (`adabasic_canonical_cli.ml:826`). The checker accepts DIM reassignment while the evaluator rejects a second assignment (`basic_check.ml:866`, `basic_eval.ml:647`). General checked-core lowering and rebinding to SSA remain open. |
| Karda | Canonical immutable array surface, retired table dialect, typed Array IR, selected live ledger operations, combined action dispatch, structured public profile | Array IR refuses general Boolean reductions and lookup (`array_ir.ml:90,111`). The public compiler selects supported plans; it is not a general K compiler. |
| CardaLog | Located Horn parser/checker, finite planner/reference evaluator, bounded authorization specialization, selected family policies, combined action dispatch, structured public profile | Typed compilation still selects bounded authorization or recognized family ports (`cardalog_tooling.ml:1756`). General finite checked-rule-to-UPLC lowering remains open. |

The combined FC05 Claim/Cancel and FC06 Claim/Refund work at `73148f39a` is
integrated. The active corpus also contains the later canonical V3 migration
(`b66b6ca42`, `239bfc908`, `b7c25c655`). Older checklist prose saying this
migration has not landed must not override the source history. Final
conformance, bounds, purpose and publication qualification remain open.

## Current controller findings

1. **Karda can leave partial new outputs after publication failure.**
   `src/karda/public_publish/public_compile_publish.ml:68` rolls back only
   entries with `backup_taken`; absent destinations never acquire that flag.
   A temporary OCaml probe loaded the actual publisher, supplied five absent
   destinations, and injected a failure before the second stage rename.
   Publication returned `Error`, but artifact 1 remained. The remaining four
   files were absent. Command: `ocaml -I +unix unix.cma
   /private/tmp/cabol-review-karda-publish-probe.ml` (exit 0, defect reproduced).
   The probe uses `For_test.publish ~rename`; the rename callback counts
   `.stage` sources and raises before the second rename. A repair exists in
   the unmerged Karda public-route worktree; its latest tip needs review.
2. **CABOL type-checker findings still do not block compilation.**
   `src/cabol.ml:357` prints warnings and continues. The independently
   approved repair at `308852df7` is unmerged. This review confirmed control
   flow; it did not rerun every unsafe-type fixture from that review.
3. **Shared CPS builders discard supplied spans.**
   `src/backend/cps_builder.ml:20` explicitly ignores them. Existing maps can
   use frontend location tables, but general occurrence-span propagation
   requires the unmerged `TLocated` work and all frontend walkers.
4. **Runtime bound enforcement is not uniform across enrolled routes.**
   Optional unbounded shared helpers remain. Existing purpose gates do
   support all six tags/arities; the missing work is strict shared bounds
   and proof that every enrolled artifact uses them and rejects each of the
   five incompatible purposes. `Backend_input.purpose` alone is metadata.
5. **Current publication evidence is incomplete.**
   `test/family/emit_l4_facts.ml:543` disables the old synthetic producer by
   default. Its dormant path still constructs placeholder input/context
   payloads. Do not use its override to restore a completion claim.

## Work preserved outside master

These are exact inspected heads, not permission to merge blindly. Reconcile
dependencies, cherry-picks and integration branches before replaying a range.
An approval applies to its reviewed head, not later edits.

| Work | Head | Disposition on September 8 |
|---|---|---|
| CABOL type failures, OX-D03 | `308852df7` | Approved; unmerged |
| PasCard FC07 exact datum shape/MAX8 | `48405d3eb` | Approved; unmerged |
| AdaBasic typed binding/D123 repair | `1e45f556c` | Approved; unmerged; depends on named-source controller support |
| Karda FC07 datum-shape repair | `4ade660e3` | Approved; unmerged |
| CardaLog canonical Value/output walk | `e72e47bfc` | Approved; unmerged; also incorporated in later lane work |
| CardaLog D123/CL04 | `49dba4966` | Approved; unmerged |
| CardaLog FC04 purpose honesty | `25ec652e7` | Approved; unmerged integration slice |
| PasCard route consolidation | `f5a74b7df` | Repair after rejection; fresh review and controller consumer migration needed |
| AdaBasic CPS spans | `ff09115d6` | Repair after rejection; fresh review needed |
| Karda FC07 public route/maps/rollback | `14f21a8a7` | Repair after rejection; fresh review needed |
| Karda CPS spans | `c4a99817d` | Repair after rejection; fresh review needed |
| CardaLog CPS spans | `4a16249e8` plus working changes | Ten source files dirty; preserve unfinished repair |
| Shared CPS-location integration | `dd6203b43` | Partial integration, not four-lane closure |
| Live-chain conformance, OX-D04 | `833dba0d5` | Repairs after rejected `2d24d9c80`; no later approval found |
| GLM isolation, OX-C03 | `da436a3d6` | Still the exact R14 rejected head |

C03's archived rejection concerns orphan-cleanup exemptions and a static
executable-variable scanner bypass. This review did not verify whether the
historical orphan PID is still alive. D04's current repaired tip must not be
described as still containing every defect in its earlier rejection.

The older `family/*-dev` heads are not the newest lane work. Missing commit
ancestry also does not prove missing code: AdaBasic dead-wedge retirement is
already integrated by patch-equivalent `330d13639`.

## Restart order

1. Reconcile approved lane/controller ranges and partial integration branches;
   preserve dirty work. Repair/review the remaining rejected candidates.
2. Implement and review the already-approved shared bounds substrate, then
   migrate all ten enrolled routes per frontend and execute retained-UPLC
   bound/purpose tests. Complete source truth, public diagnostics, atomic
   publication and coordinated CPS occurrence spans.
3. Execute exact installed D1/D2/D3 routes in distinct clean generations;
   close retained-byte, outcome, identity and provenance evidence; obtain
   fresh independent review before promoting any cell.
4. Refresh living/generated records and establish comparable measured cost
   baselines. Keep cost-driven lowering and Wave 6 language expansion frozen
   until their prerequisite qualification boundary is accepted.

The September 1 five-language porting plan targets a 240-row external contract
catalogue and explicitly says implementation has not started. It is a later
campaign, not evidence that those contracts have been ported. Separately,
Blaster records 0/24 current product closures because historical receipts are
stale; Midnight still has official-tool/proof qualification work. Neither
programme was rebuilt during this review.

## Fresh verification

Exact command (completed with exit 0 within the 900-second limit):

```sh
nix develop -c bash scripts/run_lake_timeout.sh 900 -- make -k \
  test-pascard test-adabasic test-karda test-cardalog \
  test-family-portfolio test-family-native-identity \
  test-family-contract-coverage-audit check-family-contract-coverage-generated
```

- All four full lane targets passed. AdaBasic and CardaLog targets also
  compiled their public examples.
- Family portfolio: 27/27 passed.
- Native identity: 4/4 passed, no skips.
- Coverage audit and generated coverage identity: passed; inventory 153
  sources, 40 implementations, 32 cells, 77 semantic and 54 ABI cases.
- The separate Karda publication fault-injection probe reproduced the defect
  despite the green lane suite.

These checks do not execute the complete installed D1/D2/D3 qualification or
re-review unmerged candidates. A repository-wide `make test`, heavyweight
Blaster proofs and Midnight official-tool builds were not run: this review
prioritized the four-language restart boundary. The next targeted checks
belong to the exact approved/repaired integration ranges, followed by the
installed public-route and bounds matrices.

Tracked implementation files remained unchanged. The initial untracked
`_build_final/`, `_build_iso/`, `_build_iso2/`, and `_build_iso3/` directories
were preserved.
