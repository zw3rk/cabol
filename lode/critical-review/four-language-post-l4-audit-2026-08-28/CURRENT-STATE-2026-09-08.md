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

## Completion campaign in progress — 2026-09-08

The user subsequently requested one subagent per language lane to complete the remaining work. The controller created `integration/four-language-completion-20260908`; `master` stays at restart-review commit `28c6b5421`. This section is a live handoff, not a completion claim.

### Integrated and verified through 9fd6ba29e

- Approved OX-D03 typing repair was merged at `3d11fd9d5`. `make test-ox-d03 test-lsp` passed, including unsafe/correct input pairs and old bytecode/native LSP compatibility.
- Replayed CardaLog H12 (`79de5230..e72e47bfc`), D123 (`ce064c609..49dba4966`), and FC04 honesty (`42a9951d2..25ec652e7`) without replaying duplicate integration ancestry.
- Replayed Karda FC07 datum shape (`0a195d3ef..4ade660e3`) and independently reviewed public route/rollback (`42a9951d2..14f21a8a7`), ending at `3acdfd96c`. The new manager review includes 15 additional post-effect rename/restore cases.
- Replayed approved PasCard PC03 (`4aaedf84d..48405d3eb`), ending at `4ab1a3d57`.
- Replayed approved AdaBasic AB06 (`79de5230..1e45f556c`) and its seven canonical source updates `c45f5b466`.
- Restored required canonical source/coverage dependencies from `736d8ea29`, `0cf1078c4`, `a524f1492`, `c18be8143`, and Karda GiftDatum `c00b8c12a` with RED `6ae384941`. Did not import old candidate `cell_evidence.json`.
- Restored the corresponding controller fixture definitions and exact pins: RED `81c0dd261`, source pins from `b3105d8ef`, fixture migration `e4b84a434`, and unfiltered parity `81a424bb8`. Integration `9fd6ba29e` verifies all 153 source rows against actual bytes. All four verdict comparisons remain; the intermediate historical FC07 filter was not retained.

Exact successful combined checks:

```sh
timeout --kill-after=30s 1200s nix develop -c make -k test-karda test-cardalog test-pascard
timeout --kill-after=30s 1200s nix develop -c bash -c 'dune build @install && make -k test-adabasic test-family-portfolio test-family-native-identity test-family-l4-route-runner'
```

Logs: `/private/tmp/cabol-completion-20260908/integrated-lanes-round1.log` and `integration-source-deps-round2.log`. Both exit 0. Final portfolio 30/30, native identity 5/5, route runner 13/13; no skips. An earlier AdaBasic run encountered inconsistent stale installed CMIs; rebuilding `@install` made the unchanged installed-client tests pass. Earlier source/fixture dependency failures are recorded in the round-1 logs.

Coverage audit currently fails honestly with `EVIDENCE-STALE` on the changed PasCard FC01 source. The remaining artifact records must be regenerated from the final composed routes. Source hashes alone do not close artifact or publication qualification.

### Shared substrate candidate and review

The controller implemented RB-01 only in `cabol-postl4-bounds-substrate-r1`: RED `1e5004139`, GREEN `fd5a022aa`, based on `a83b82a0c`. The sealed S8/O8/I64/P64 profile and twelve strict helpers pass 62 emitted-UPLC cases, installed bytecode/native and private-profile negatives, backend/kernel tests, clean-copy installed linking, the route runner, all four public profiles, portfolio, and native identity. See `BOUNDS-SUBSTRATE-HANDOFF-2026-09-08.md`.

A fresh cleared GPT-5.6-sol xhigh reviewer is checking exact `fd5a022aa`. It independently reproduced GREEN 62/62, RED 34 cases with the expected 15 failures, and the exact two-file installed inventory delta. Its provisional finding is trailing blank lines in the new ML/MLI at the base-to-head diff boundary. The final verdict remains pending. Do not compose or dispatch frontend bounds GREENs before approval.

A separate fresh cleared GPT-5.6-sol xhigh review of the whole integration snapshot `4ba888fd1` is running after approximately 50 commits. It uses an immutable archive and must distinguish that pinned snapshot from later dependency fixes at `9fd6ba29e`.

### Four lane managers and pending work

Three native GPT-5.6-sol xhigh managers own PasCard, Karda, and CardaLog. The native thread limit prevented a fourth thread, so a dedicated bounded external Codex GPT-5.6-sol xhigh manager owns AdaBasic. This is four lane ownerships, not four writers in one checkout.

- **Karda:** reviewed R4 is integrated. RB-01 ten-route WO and residual inventory are saved under `/private/tmp/cabol-completion-20260908/karda/`. Bounds-first dispatch will use a new isolated task worktree after shared approval. Later CPS-span reconciliation must preserve every strict bound. Existing span tip `c4a99817d` passes local focused checks but needs coordinated CPS integration.
- **PasCard:** fresh `f5a74b7df` consolidation review found public `parse` rejects the current FC07 script-record syntax that `check/compile` own. A bounded GLM repair is active. The separate CPS-span worktree is only `504370356` (Phase A); no PasCard B05 implementation exists. Rewrite its WO for current owned routes, excluding retired V1.
- **CardaLog:** dirty B05 tip `4a16249e8` plus ten source files remains preserved. Repeated parameters collapse to primary coordinates and a helper leaks inferred API. Full old span gate has six failures despite weak focused tests passing. One GLM process ended externally with exit 143 before its 1800-second limit, leaving only an exploratory probe and Dune stanza. A final 900-second repair is running; no more automatic retries after it.
- **AdaBasic:** `ff09115d6` preserves/exhaustively walks `TLocated`, but a shipped FC05 source-map probe maps parameter declarations to TARGET line 2 and misattributes uses. AB07 authorizes replacing the raw CMI hash test with exact source API/inventory/client checks; it does not permit new API. A repair WO is preserved under `/private/tmp/cabol-completion-20260908/adabasic/`. Its first GLM dispatch returned `attempt to write a readonly database` in the external manager's narrower sandbox, with no changes; correct the invocation environment before interpreting this as a dead GLM service.

Live process output and provisional reviews are under `/private/tmp/cabol-completion-20260908/`. Preserve final external reviews verbatim in this dossier before integration. GLM direct canary with ZCode 0.16.5 returned READY; do not pass `--max-turns` (advertised by help but rejected by this CLI). Native manager process containment uses explicit cwd, repository bounded-sync scripts, same-shell start/wait, and no shared installer/C03 path.

### Next integration boundaries

1. Close shared bounds review, compose it, and dispatch the Karda ten-route work order. Review every FE repair before replay.
2. Complete PasCard current-route parsing and all four B05 occurrence-span lanes. Shared Phase A is `89ed8c6dd` plus `504370356`; Phase B is not implemented. Integrate builder location changes and all FE walkers together; follow the exact map-byte approval boundary.
3. Recover/review corrected live D123 composition from `cabol-postl4-d123-r2` (latest `25ec652e7`). Its private harness has not been integrated. Do not revive the rejected sibling-binary/refresh-source-identity shortcuts.
4. Complete installed retained-byte/bounds/purpose/publication qualification and fresh source review; then regenerate current facts and living records. Keep Wave 6 and cost-driven optimization frozen until their prerequisite boundary closes.

Process incident: the PasCard manager accidentally operated in the controller cwd while trying to test controller consumer commit `1d71359bf`, created `15f0fd57e`, and reset it to prior `3d11fd9d5`. The controller verified its prior HEAD and tracked state were restored and no work was lost, then prohibited further manager mutations/resets in the controller. All subsequent cross-worktree git commands require explicit `git -C`. This was an error, not a permitted workflow.

No push has occurred. Original untracked `_build_final/`, `_build_iso/`, `_build_iso2/`, and `_build_iso3/` remain preserved.

### Completion continuation — bounds integrated, location and artifact work active

Controller integration is now `67f29c2ce`. Independent bounds R1 requested
stronger canonical fixture and baseline API evidence; R2 `4099a380d` fixes
those findings and has a preserved cleared **APPROVE** review. The three
bounds commits replay as `ad0cf6851`, `9b0545293`, `67f29c2ce`.
`timeout --kill-after=30s 900s make test-enrolled-route-bounds-substrate test-backend test-kernel`
passes on that integrated head (ambient Nix toolchain), including 28 focused
cases and 71 kernel cases. Log: `bounds-integrated-gates.log` in the campaign
temporary directory. Karda's isolated RB-01 worktree
`cabol-karda-rb01-bounds-20260908` starts at that exact head; bounded GLM is
active and has not supplied a reviewed result yet.

CardaLog's second real GLM attempt timed out at 900 seconds. Its late partial
changes still fail: focused 10/2 failures, full lane eight assertions across
six executables. No mergeable head exists. Original and final dirty patches,
probe, hashes, and manager handoff are preserved; the final handoff is copied
verbatim into this dossier. No further automatic GLM retry is authorized.
The controller asked the user whether Sol lane agents may implement directly
in isolated worktrees; no reply has arrived yet. Default GLM law still applies.
PasCard's first bounded parse repair produced only RED `bb6043d6c`; its final
900-second repair is active. AdaBasic's corrected-environment 900-second run
produced only RED `97c119c40`: five public-map cases, four expected failures,
UPLC identity control passing. Its manager review is finishing; no production
repair or AB07 implementation was produced.

Controller-only recovery of the private live D123 harness is committed at
`74b32077c` in `cabol-four-language-d123-20260908`, based on `9284b47ee`.
It recovers the exact candidate-tree archive/build, executable/source/vector
identities, and retained R5 roots from the corrected old candidate; no sibling
binaries or source-identity refresh is allowed. Added input/digest mutation
negatives. The bounded run has passed frozen-data 5/5 and route-runner 13/13;
full live composition is still running. Log: `d123-recovered-gates.log`.
Do not compose or claim qualification before the full result and fresh review.

Shared CPS Phase B is being prepared separately in
`cabol-cps-located-phase-b-20260908`. Phase A replays as `0adbd639a` and
`dc974ded0`; Phase B RED is `ebbc8e038` (four cases, three expected failures).
Working builder-span and nearest-BE-E010 changes pass 4/4 focused tests;
broader CPS/backend tests are running. No Phase B code is in the integration
branch yet. CardaLog manager is independently investigating the repeated-use
provenance requirement read-only. Optimized map derivation and real CABOL
statement/expression spans remain unfinished; no protected map was refreshed.

The whole-tree cleared review of `4ba888fd1` timed out before finalizing.
A bounded fresh Sol pass is finalizing its concrete findings and dispositions
at `d3dc7056a`/`9fd6ba29e`; neither provisional file is an approval.

### Exact follow-up evidence

Shared CPS builder/BE-E010 milestone `d04902ed6` and CABOL AST origins
`5b808d9e4` are committed only in `cabol-cps-located-phase-b-20260908`.
The four builder/error tests and three real-AST tests pass. The final bounded
CPS/backend/integration alias command exits 0; `make test-property` exits 0.
Logs: `cps-b-ast-gates-r2.log`, `cps-b-ast-property.log`. One attempted concurrent
Dune invocation was rejected by the normal build lock and was rerun sequentially;
no lock was removed. Four structural residual tests needed transparent wrapper
stripping in their ordering-only helper; all 75 then passed with unchanged
runtime and ordering assertions. No golden/map artifacts were edited.

The independent public provenance probe proves an architectural blocker:
CPS-to-UPLC reorders a TLet body and argument; UPLC DCE deletes earlier uses.
A name-ordered queue therefore attributes the retained late use to an earlier
source coordinate. The verbatim `CPS-B-PROVENANCE-ANALYSIS` dossier contains the
probes. A separate controller worktree `cabol-uplc-provenance-20260908` at
`d04902ed6` is preparing the minimal UPLC node-provenance candidate. Its public
variant compatibility and the conflict between explicit use queues and precise
optimized use attribution must be reviewed before integration.

Private D123 head `74b32077c` completed all 40 routes twice: 80 cases and 568
vectors per generation. Its 29 tests have four failures (all 40 R5 comparisons,
two focused R4/R5 checks, and the dependent retained-root assertion). Nothing
is published as qualified. Diagnostic-only `8f148d968` identifies the cause:
source-map `file` contains D1's fresh random `cabol-family-<nonce>` artifact
root. Pretty/compact/source/fingerprint facts match in the Karda FC00 probe,
but map bytes differ at that path. Exact R5 comparison is correctly refusing
those differing artifacts. A read-only architecture review is choosing the
smallest production repair; do not normalize R5, scrub retained bytes, or make
the random allocator deterministic without reviewing its contract.
Logs: `d123-recovered-gates.log`, `d123-r2-diff-probe.log`.

PasCard manager reports reviewed GREEN `acf40a994` after RED `bb6043d6c`,
including six parse tests, full lane, examples, installed boundaries, and the
21-case route suite. Final combined-range dossier is pending before replay.
The controller grammar census must migrate its retired Parse consumer to the
shipped parse CLI, which now owns both current syntax families.

Both whole-integration external review processes reached their wall-clock
limits before producing a complete final report. Their exact partial reports
are preserved under explicit PARTIAL filenames. They establish the two
pinned-head dependency defects already fixed by `d3dc7056a` and `9fd6ba29e`,
but supply no final approval. A cleared integrated-tree final review remains
required after the remaining implementation slices.

### Continuation: consolidated PasCard and remaining blockers

Integration `427b3de4a` contains reviewed PasCard consolidation range
`ce064c609..acf40a994` plus controller grammar-consumer migration `fb6604dad`.
The grammar census now executes the shipped parse CLI, including a malformed
owned-syntax negative. Integrated portfolio 31/31, native identity 5/5 and
four installed public profiles pass. The combined command nevertheless exited
2: PC03's Pascard self-CRC pin alone changed through the approved RB-01 backend
wrapper dependency. Lower and Surface_bridge self-CRCs, all public MLI blobs,
CMI inventories and positive/negative source clients are unchanged. The exact
mechanical pin repair is isolated at `d60b44451`; focused 3/3 passes and the
manager's full PasCard review is pending. Do not describe the combined command
as green until that repair is reviewed, replayed and checked.

The D123 path architecture review is preserved verbatim as
`D123-MAP-PATH-ARCHITECTURE-2026-09-08.md`. Approval packet RP-01 defines the
concrete accepted invocation-directory/relative-output binding change while
retaining absolute artifact facts and random private roots. User approval is
pending; no production R1/D1/D2 API implementation has started. The separate
question permitting direct Sol FE repairs after failed GLM runs is also
pending. Neither silence nor elapsed time is authorization.

Karda's latest bounded RB-01 GLM run ended 124 after repeated HTTP 502 responses.
Clean tip `7294cfd60` contains only RED tests; no production limits are fixed.
The focused suite has 13 cases and five expected failures. Manager found a
counter defect in the new RED test: the separate Cancel control must remain
outside the 52 bound-walk counter (currently counted as 53). No further
unchanged transport retry was started. AdaBasic remains RED-only `97c119c40`;
CardaLog's previously recorded dirty partial repair remains preserved.

Controller CPS worktree `cabol-cps-located-phase-b-20260908` now has
`c0b649db9` (binding snapshot from located terms), RED `523319146`, and GREEN
`84afdb365` (public transform snapshot derives from its returned tree; generated
preamble, SELECT and working-storage bindings carry locations). Six focused
AST/snapshot tests and bounded CPS/backend/integration aliases pass. The old
mutable table remains available for installed compatibility, but the public
owned snapshot no longer reads it. No Phase B code is integrated yet.

The separate UPLC provenance candidate has five focused passing cases,
including O0..O3 retained-use locations after reorder/DCE and unchanged compact
bytes, but currently regresses five wider backend tests. It remains uncommitted
and unapproved. Public `Uplc_ast.term` constructor compatibility must be
reviewed explicitly. Backend optimized-snapshot merging, source-filename
qualification, CLI/batch/LSP declaration fallback and four-lane composition
remain unfinished. No published maps or goldens have been refreshed.

### Verified follow-through

PasCard's exact mechanical correction is reviewed and replayed at `3df505f05`.
`timeout --kill-after=30s 900s bash -c 'dune build @install && make test-pascard test-family-portfolio test-family-native-identity test-family-l4-public-compile'`
now exits 0. The full lane, 31 portfolio cases, five native identities and four
installed profiles pass. Log: `pascard-consolidated-integrated-gates-r2.log`.
The manager is preparing a separate bounded GLM RB-01 migration of the four
current production lowerers, reusing existing 50 wrong-purpose cases.

Shared CPS candidate `2b9e218eb` adds qualified optimized binding snapshots
and per-name explicit declaration precedence in backend emission. RED
`cd93fc241` has one expected missing-derived-map failure; GREEN passes three
map cases, including unmatched/empty source paths, raw/disabled maps and
explicit output authority. Bounded CPS/backend/integration aliases exit 0.
The preceding generated-origin milestone also passes `make test-property`.
Logs: `cps-b-map-snapshot-{red,green,gates}.log` and
`cps-b-owned-snapshot-property.log`. UPLC use-node filename filtering still
requires the separate provenance candidate, so this is not full Phase B.

AdaBasic has one narrowly scoped bounded external Sol manager working on the
already-approved AB-07 installed API test replacement via GLM, in a new
isolated worktree. It must preserve the existing B05 coordinate RED failures;
a passing AB-07 slice does not make the lane green. Its outer limit is 900s.

C03 candidate `cabol-c03-r15-20260908` starts from rejected `da436a3d6`.
RED `ba2af694b` reproduces static executable dispatch bypasses and a harmless
static printf false positive; GREEN `6118c235b` resolves known static tokens.
`timeout 60 make test-glm-dispatch-docs` passes all 39 tests and tracked census.
Karda manager independently owns the remaining lifecycle cleanup repair in
that controller worktree. No shared skill installation occurred. A fresh
`/bin/ps -p 57540` finds no process; the historical orphan is not claimed alive.
C03 remains unmerged and unapproved until cleanup and independent review pass.

### Shared UPLC composition and additional verification

Immutable UPLC candidate `5abfea927` (RED `323d92bdb`, base `d04902ed6`) now
propagates the nearest enclosing CPS origin to variable leaves, including nested
overrides and sibling isolation. Its full manager handoff is preserved as
`UPLC-PROVENANCE-MANAGER-HANDOFF-2026-09-08.md`. Eight provenance tests, 69
backend tests, 18 Phase 6 tests and 75 residual tests pass. Public compatibility
changes only `Uplc_ast.term += TLocated of Ast.loc * term`; exhaustive source
clients need a case and rebuild. Optimized byte equivalence is claimed for
codegen-produced variable-leaf wrappers, not arbitrary structural UPLC wrapper
placement. A fresh Sol high reviewer is checking that exact immutable range.
No public-variant approval or integration merge has occurred.

Root composed those two commits only in the isolated Phase B worktree
(`cdeb877ea`, `ef43917ed`). RED qualification output reproduced the expected
unmatched-source leak; GREEN `8a55f059f` filters UPLC node origins before map
printing. Contrary to one sentence in the verbatim manager handoff, the
accepted policy allows `source_map_locs=None` to derive maps WITH a qualifying
source path; it retains an empty skeleton only WITHOUT a qualifying path.
Three focused map tests enforce this distinction and explicit authority.

Phase B `d77454739` migrates CABOL CLI, batch and LSP map callers to explicit
AST declaration fallback, with node origins for uses and backend binding
snapshots after optimization. The combined bounded CPS/backend/integration/LSP
aliases exit 0. Public batch CLI 4/4 passes, and `make test-blueprints` using
the candidate's exact CLI passes all 355 contracts. Logs:
`cps-b-uplc-composed-gates.log`, `cps-b-public-batch-gates.log`,
`cps-b-blueprint-gates.log`. No published map candidate, golden or example was
refreshed. Four-lane composition and the separate exact map review remain open.

D04 repaired candidate `833dba0d5` passes optimized-Python negative provenance
checks, nine certified transaction body/two full transaction/five context
checks, kernel 5/5, backend 2/2 and the installed API client. The combined
command exited 2 only because the ambient shell lacked Cabal. Repeating the
package check in the pinned ledger Nix shell exits 0. A new detached clean
checkout at `6176e413b2be9880c23cedbdaa899f9752693b22` is building the checked
extractor at `/private/tmp/cabol-d04-ledger-rebuild-20260908` under 600s bounds;
existing ledger checkout configuration was preserved. That fresh build and
fixture byte replay are not yet complete. Logs:
`d04-repaired-candidate-gates.log`, `d04-extractor-package-gate.log`,
`d04-extractor-fresh-build.log`.

AdaBasic AB-07 manager timed out at its 900s outer bound after reconstructing
all seven complete approved historical interfaces, exact 29-CMI inventory and
27 installed MLI inventory. No FE commit existed at that point. Its child
GLM is separately bounded by `timeout --kill-after=10s 600` (verified actual
PID/PGID 59318, wrapper 59267) and must be checked/reaped at exit before any
follow-up. The raw baseline exactly reproduces the approved Basic_ir 5829-byte
SHA-256 anchor. PasCard RB-01 is also still running under its original 1200s
limit; it has produced a new untracked test but no reviewed GREEN commit.

AdaBasic AB-07 follow-through: the separately timed 600-second child also
cancelled without a commit or working-tree change. The exact child log reports
`Error: Turn was cancelled. (traceId: 07b92331-97a7-460f-8e58-671cec43ef19)`.
A subsequent census finds none of PIDs 59267/59318/59324/59344/60526. Worktree
`cabol-adabasic-ab07-20260908` remains clean at `97c119c40`. There is no completed
manager review and no GREEN claim. Complete baseline interface evidence and
the narrower WO remain in `/private/tmp/cabol-completion-20260908/adabasic/ab07-glm/`
and its parent. No retry was started.

The first fresh D04 ledger build reached its 600-second wall limit after
compiling through Shelley into Allegra. It made visible object-build progress;
a second identical bounded invocation is continuing that same clean checkout,
with log `d04-extractor-fresh-build-r2.log`. This is unfinished build work,
not extractor qualification.

Fresh review agent `/root/uplc_cleared_review` sent this finding verbatim before
its final report; preserve it before acting on the review:

> Reproduced core finding at 5abfea927: normal CPS `TLocated(line20, TLet("x", TLocated(line10,TVar "ctx"), THalt(TVar "x")))` lowers to `[(lam x [loc20 x]) [loc10 ctx]]`. `Optimize.beta_reduce` correctly yields `[loc20 ctx]`, but `optimize_identity_applications` matches through the body wrapper and returns the argument unchanged, yielding `[loc10 ctx]`. O1/O2/O3 all map retained `ctx` to line10; expected nearest enclosing result-use site is line20. Exact repro in isolated `/private/tmp/cabol-uplc-cleared-probe.G3thPK`; test output confirms identity-specific mismatch. This is a candidate-blocking provenance defect. I’m finishing bounded checks/report now.

The identity-origin defect is now RED `0f2650501` / GREEN `93347f504` in the
isolated shared Phase B worktree. Ten provenance tests pass, with O0 retaining
both original occurrences and O1–O3 retaining the result-use origin. The
unlocated identity control preserves its argument's existing origin. Combined
CPS/backend/integration/LSP aliases exit 0 (`uplc-identity-origin-gates.log`).
The independent reviewer is rechecking the exact repair. Public proposal
UP-01 is prepared in the approval packet but is not approved or integrated.
The candidate worktree is held at `93347f504` for review.

PasCard RB-01 partial output is now recoverable at clean checkpoint
`9e40e55e0` in `cabol-pascard-rb01-r1`, parent `3df505f05`. It is explicitly
incomplete: no production bounds implementation; 12 focused cases with seven
failures. The exact final manager review is preserved as
`PASCARD-RB01-GLM-PARTIAL-FAIL-REVIEW-2026-09-08.md`, including false installed
identity, repeated artifact construction, duplicate FC07 coverage and missing
sealed-profile/FC00 evidence. Do not replay it as a completed repair. No FE
writer survives and no retry was started.

D04's second fresh build reached Conway before its 600s timeout. The third
identical bounded continuation uses `d04-extractor-fresh-build-r3.log`.
Root's prepared exact five-fixture replay script is
`/private/tmp/cabol-completion-20260908/replay_d04_fresh_extractor.py`; it must
run against the executable from that clean checkout, not the older cached
extractor. A separate fresh Sol high reviewer is checking repaired `833dba0d5`
without building in the active checkout. Source review and fresh build/byte
replay are separate required evidence.

C03 remains at `ec405861c` (lifecycle RED) over scanner GREEN `6118c235b`, with
manager-owned uncommitted lifecycle repairs. The focused ownership regression
and Bash 3/5 installer gates pass; other lifecycle gates and final review are
pending. No shared skill installation occurred.

### Latest reconciliation — D04 integrated at b2d3d71bf

D04's third bounded fresh build exited 0. The actual newly built extractor
has SHA-256 `ebbdc1a4d69730992cc57f6aab4e8bbee4c284342b9acfcac746c0a550c0fff8`.
Replay from both official transactions reproduced all five complete checked
context byte strings exactly. The independent reviewer also replayed them
and approved immutable `833dba0d5`; the verbatim review is
`OX-D04-R2-CLEARED-APPROVE-2026-09-08.md`. Root replayed the five reviewed
commits, ending at `b2d3d71bf`. Logs are `d04-extractor-fresh-build-r3.log`,
`d04-fresh-extractor-replay.log` and its raw-output directory under
`/private/tmp/cabol-completion-20260908/`.

The exact integrated command was:

```sh
timeout --kill-after=30s 1200s bash -c 'dune build @install && make -k test-ox-d04-live-chain test-enrolled-route-bounds-substrate test-pascard test-adabasic test-karda test-cardalog test-family-portfolio test-family-native-identity test-family-l4-public-compile'
```

It exited 2. D04, the strict shared bounds, AdaBasic, Karda, CardaLog,
portfolio 31/31, native identity 5/5 and four installed profiles passed.
PasCard's sole failed assertion is PC-03's Lower CMI self digest: expected
`971271093369c881741aa3b763637fb7`, actual
`9d920dda7db20ea0e21f211deb8771a2`. D04 adds a public wrapped kernel unit;
the precise interface/dependency delta must be checked before any protected
pin update. No pin was changed. Full log: `d04-integrated-family-gates.log`.

UPLC provenance repair at `93347f504` now has independent R2 APPROVE,
preserved in `UPLC-PROVENANCE-R2-CLEARED-APPROVE-2026-09-08.md`. UP-01 is
still awaiting the user's public-constructor decision. RP-01 and permission
for direct Sol frontend repairs after repeated GLM failures also remain
pending. No dependent implementation or integration is authorized by silence.

C03 lifecycle GREEN is clean `5740e3a14`, over RED `ec405861c`. All ten
focused checks pass across Bash 3.2 and 5.2. The manager's full review is
preserved as `C03-R15-LIFECYCLE-CLEANUP-GREEN-REVIEW-2026-09-08.md`.
A fresh independent review of the C03 candidate is in progress. A separate
pre-existing September 2 orphan was observed outside the captured generation
records and was not signalled. No global skill was installed. Root dispatcher
integration must wait until the current PasCard GLM has terminated.

A fresh whole-tree review of `829212622` produced one verified PasCard
publication finding: output paths can alias the source or another output
through exact or normalized names, allowing source overwrite or mixed output
roles. The finding is preserved verbatim in
`INTEGRATION-CLEARED-REVIEW-PARTIAL-ALIAS-2026-09-08.md`. One 600-second GLM
repair is active in isolated `cabol-pascard-public-alias-r1` at base
`3df505f05`; its manager must review the result before any replay.

The whole-tree review agent then failed with the exact diagnostic:
"This content was flagged for possible cybersecurity risk." Its final review
is incomplete; it was not retried or rephrased. Its targeted driver run
passed D1, D2, D3 and receipt tests, then failed the receipt installed-API
gate because `dllcabol_common_stubs.so` was missing. The pending C03 range's
`da436a3d6` already repairs that exact test-environment dependency. Rerun the
receipt gate after C03 integration; do not weaken the client test. No final
whole-tree approval or current L4 qualification is claimed.

C03 independent reviewer supplied this concrete finding before its final
report; preserve it verbatim before repair:

> Current independent review: candidate exact 5740e3a14 clean; true base 9b5ecf7cd. R15 cleanup helper PASS under /bin/bash 3.2 and bash 5; installer PASS both; lane-dispatch Bash3 PASS and Bash5 still finishing. Scanner 39/39+census PASS, but fresh adversarial probe found R14 remains bypassable: after `dispatcher=./glm-dispatch.sh`, executable `${dispatcher:?must-set}`, `${dispatcher:-./glm-dispatch.sh}`, and `${dispatcher:+./glm-dispatch.sh}` are ACCEPTED; Bash executes all. Also authoritative `.grok/.../references/work-order-template.md` remains unchanged and prescribes banned `<family/*-dev>` plus optional `<short sha>`, contradicting exact task branch/exact40 hard law.

The isolated C03 composition at `692b3dd28` has already passed scanner 39/39
plus tracked-document census and the full receipt installed-API boundary,
including the formerly missing-library seam. Full worktree isolation is
running. Root dispatcher remains unchanged. The newly found parameter forms
and template mismatch must be repaired and independently reviewed before
integration.

Further focused C03 review at `9a1e3c335` found the same incomplete static
executable classification. Preserve the reviewer message verbatim before repair:

> Focused rereview found repair still incomplete at current composition: scanner ACCEPTS known `dispatcher=./glm-dispatch.sh` followed by executable `${dispatcher:=./unused}`, `${dispatcher=./unused}`, `${dispatcher#not-a-prefix}`, `${dispatcher%not-a-suffix}`, `${dispatcher/not-present/replacement}`. It also ACCEPTS literal executable fallbacks `${missing:-./glm-dispatch.sh}` and `${missing-./glm-dispatch.sh}`. /bin/bash controls confirm `:=`, no-match pattern removal, and unset `:-` execute the selected command. This is same static executable-position class, so I cannot approve exact9a1 yet. Conservative fix should likely treat any recognized expansion of a known dispatch-valued variable as possible dispatch unless it proves a non-dispatch constant, plus detect literal dispatch alternatives; add = and pattern controls. Template at9a1 appears corrected/guarded.

At `c56e6f78b`, the reviewer supplied this further assignment-flow finding:

> Exact c56 focused counterexample remains in same static assignment-flow class: `dispatcher=./glm-dispatch.sh; alias="${dispatcher#not-a-prefix}"; "$alias" --sync` ACCEPT []; likewise `%` and `/not-present/replacement`. Also `dispatcher=./glm-dispatch.sh; printf ... "${alias:=$dispatcher}"; "$alias" --sync` ACCEPT []. Bash controls confirm both execute selected command. Plain alias now REJECTs. Root cause: variables store only literal strings; unresolved known-dispatch transforms/default writes are forgotten instead of propagated as possible-dispatch taint. Need carry conservative possible-dispatch state through standalone assignment RHS and `:=` RHS referencing a known dispatch value.

### Latest preserved candidates and decision boundary

Root source remains D04-integrated `b2d3d71bf`; later root commits preserve
reviews and decisions only. The exact combined gate remains exit 2 for the
one PC-03 digest test; its full evidence is above. Fresh pre/post comparison
now proves **two** protected constants need to change, Lower and Pascard,
while Surface_bridge's self CRC stays fixed. The installed 21-public/11-private
CMI inventory and all three complete source interfaces are unchanged. Both
installed source-client cases pass. See
`PASCARD-PC03-D04-CMI-READONLY-2026-09-08.md` and the prepared `PC-D04-CMI`
decision in `APPROVAL-PACKET.md`. The user has been asked; no pin was edited.

PasCard's alias attempt ended at its 600s wall with exit 124, all descendants
reaped. RED `3fe3642ce` is committed; only GLM's `src/pascard/pascard_main.ml`
candidate remains dirty. Its installed matrix has 56 passes and six cleanup
errors among 62 cases. Broken-symlink cleanup and uncontrolled `realpath`
errors prevent GREEN. The verbatim report and exact patch hashes are preserved
in `PASCARD-PUBLIC-ALIAS-R1-PARTIAL-REVIEW-2026-09-08.md`. No replay or retry
occurred. The manager has finished, with no active frontend writer.

C03 is composed only in `cabol-c03-composition-20260908`, clean at
`019902d8a`. It merges the full 41-commit C03 candidate over root `9afe6a345`,
then repairs the scanner and authoritative template with paired RED/GREEN.
Independent focused approval covers the scanner, template and four merge
resolutions: 44 tests, the tracked-document census and 23 additional controls
pass. Report:
`C03-R15-COMPOSITION-SCANNER-TEMPLATE-CLEARED-APPROVE-2026-09-08.md`.
That report's then-dirty experiment was subsequently removed from composition;
the original exact approved scanner head is now clean. Root's dispatcher and
the global installed skill remain unchanged.

Full C03 integration is still held for lifecycle verification. A traced Bash 3
run reproduced the review's nonzero result: the success case's outer 15s
watchdog killed the launcher after all four mock success logs were written,
before result collection. An experiment changes only that outer watchdog to
45s, preserving each lane's 5s limit and every result assertion. Bash 3 passed;
Bash 5 then failed an earlier unchanged `stubborn-3` CardaLog timeout result.
Its cleanup removed the exact result value, so no root cause is claimed for
that second failure. One final bounded evidence run with the existing
`GLM_TEST_KEEP_WORKDIR=1` seam is recovering that value. The experiment remains
uncommitted in distinct `cabol-c03-launcher-watchdog-20260908` at base
`c56e6f78b`; no incomplete watchdog change was integrated.

Pending user decisions are direct Sol frontend implementation after repeated
GLM failures, `RP-01`, `UP-01`, and `PC-D04-CMI`. These are distinct from the
already approved AB-07/RB-01 work. The four frontend bounds/source-map repairs,
AdaBasic installed-interface guard, PasCard alias repair, coordinated UPLC
client adaptation and exact D123 qualification remain open. Wave 6 stays
frozen. No current artifact qualification has been promoted.

Final C03 investigation is complete, with no active test process. The final
Bash 5 evidence run also exited 1, but did not reproduce the prior CardaLog
result mismatch: it produced all eight expected `EXIT=124` results for
stubborn-1 and stubborn-2, then exited without a diagnostic before stubborn-3
was created. No live mock PID or writer lock remained. The exact second
failure cause is unknown. The watchdog experiment remains uncommitted and
the whole C03 composition remains held. See the preserved report
`C03-R15-SILENT-BASH3-LAUNCHER-INVESTIGATION-2026-09-08.md` and its final raw
artifact snapshot. A continuation must first add or use a bounded diagnostic
seam that identifies the failing transition and preserves its exit status;
do not increase another timeout or declare the full gate green from the
separate Bash 3 success.

## Supervisor-authorized continuation and Astra override — 2026-09-08

The supervisor instructed continuation of independent C03 repairs; failed
tests are repair tasks and must not stop the programme. The user then
delegated approval review with the exact instruction **"Also review the
APPROVAL-PACKAET, and andwer with the best/appropriate answers."** Under that
delegation the supervisor approved all four then-pending decisions exactly:
direct lane implementation, RP-01, UP-01 and PC-D04-CMI. These are supervisor
decisions, not verbatim user selections. The packet records their precise
scope and fixes its stale claim that historical decisions approved future IDs.

The subsequent direct user instruction is **"Do not run anything through GLM.
Run everything through gpt-6-astra at varying intelligence levels, as
appropriate for the subagents!"** This supersedes both GLM-only and Sol
provider choices. All new/restarted implementation/review agents use Astra.
The only active Sol agent was a read-only C03 investigator; it was interrupted
before more work. No non-Astra writer was active. `CLAUDE.md` and the packet
record the durable override at root `38b7d441f`. Isolation, ACLs, independent
review, exact protected scopes, no push, Wave 6 freeze and PREP_CEK's
unqualified status remain.

Current parallel work:

- Native Astra high PasCard agent: isolated
  `cabol-pascard-astra-d04-alias-20260908`, base `38b7d441f`. Exact approved
  two-pin repair `c7a82976c` has focused RED 3/1 and GREEN 3/3. Full PasCard
  gate and independent Astra review are active. Alias repair follows using
  the preserved GLM partial, then bounds/UP-01 on the coordinated base.
- Native Astra high AdaBasic agent: isolated
  `cabol-adabasic-astra-ab07-20260908`, base `97c119c40`. Old guard reproduced
  10/11 with only Basic_ir's binary hash failing. The exact full-interface,
  inventory and installed-client guard is being completed before composition.
- Headless Astra high Karda and CardaLog agents: isolated
  `cabol-{karda,cardalog}-astra-completion-20260908`, base `d5eb11e31`.
  That base is the separate `integration/up01-composition-20260908` merge
  of current D04 source and reviewed shared Phase B `93347f504`. It is not
  integrated into root yet. Each lane owns bounds, source origins and
  mechanical CPS/UPLC walkers under its ACL. Both logs explicitly confirm
  model `gpt-6-astra`, provider `openai`, reasoning `high`.
- Headless Astra high RP-01 agent: isolated `cabol-rp01-astra-20260908`,
  base `81310e7b0`, which merges root `38b7d441f` with recovered private
  D123 harness `8f148d968`. The sole Makefile conflict was the union of
  strict-bounds and live-D123 targets. Actual sources are
  `src/family_evidence/cabol_family_evidence.ml` and
  `src/family_driver/{driver_d1_core,driver_d2_core}.ml`.
  `Invocation.cwd : string option` overrides the older architecture note.

Headless logs/WOs/final reports are under
`/private/tmp/cabol-completion-20260908/astra-{karda,cardalog,rp01}*`, each
bounded by a 2700s outer timeout. PC-D04's independent review has a 600s
bound. Native agents use bounded inherited Nix-store tools; new `nix develop`
initialization stalled without starting Dune and was stopped by its owner.

Root C03 work is isolated in `cabol-c03-diagnostics-20260908`, starting from
clean approved scanner composition `019902d8a`. Paired diagnostic tests pass
under Bash 3 and 5: fatal nested commands preserve case, line, command and
exit; explicitly handled nonzero waits do not produce false failures.
Default-off phase tracing was committed before further measurement.
Current head `3b90e07b3` includes those guards and preserves failed workdirs.
The first instrumented Bash 5 full run exited 1 at the aggregate case,
after passing all three stubborn cases and nine signal cases. Its exact
workdir is `glm-four-launchers.a2UKUZ` under the established temporary root.
All three supposed successful aggregate mocks wrote `ok`; Pascal's meta
records `EXIT=0`, but its bounded manager returned `124`, and CardaLog's
manager returned `125` with a non-acquiring lock message. Worker logs appeared
about four seconds after manager creation, close to the five-second total
dispatch bound. This is new preserved evidence, not qualification or a
claim that every earlier failure has the same cause. No diagnostic or
watchdog repair has been integrated into root.


## Astra integration and diagnostic continuation — later 2026-09-08

PC-D04-CMI is independently approved and integrated as root `91688e23a`.
The exact D04 boundary was verified before any UP-01 root composition:
PasCard's `timeout 900 make test-pascard` exited 0, and root
`timeout --kill-after=30s 300s dune exec test/pascard/test_pc03_installed_api.exe -- -runner sequential`
passed 3/3. The reviewer independently checked installed CRCs, interface
hashes and inventory, and read focused client logs; it did not rerun the
active lane suite. Its detailed report was accidentally overwritten by
headless `codex -o` using the same path. Controller and supervisor each
recovered the Python report literal without executing the logged command.
Both obtained exactly 6598 bytes, SHA-256
`2a9880f2fe8574cb3bfacfcf2c38e7cf80045e69153b0271729b47f1eb0c5c7c`, matching
the original SAVED hash. The full report was preserved verbatim at `e6fcbb2b0`
before integration. Raw `astra-pc-d04-review.log` and the original brief
`astra-pc-d04-review-final.md` are preserved separately in this dossier.
All subsequent headless jobs use different detailed-report and final paths.

PasCard alias candidate `c7a82976c..309efe924` passes its expanded 81 installed
CLI cases and @install; full PasCard/examples checks and an independent
Astra xhigh review remain active. The old failed partial is unchanged.
AdaBasic AB-07 candidate `97c119c40..1ac7c8c5e` passes 31 installed checks and
nine mutation controls. Full suite exit 2 retains four known B05 failures
and one intermittent blueprint rejection-cause failure, which passed alone;
its cause is not yet known. Independent Astra xhigh AB-07 review is active.

AdaBasic's historical shared merge conflicted outside its ACL. The controller
preserved that merging worktree and conflict diff, then created
`cabol-adabasic-astra-completion-20260908` from reviewed shared `d5eb11e31`.
Only the net AdaBasic paths from `504370356..ff09115d6` were applied with
three-way git composition (`0a36d512d`), followed by unchanged B05 RED and
AB-07 candidate commits (`89b4cae62`, `895fa0930`). The native Astra lane now
owns that clean composed worktree for B05/RB01/UP-01 client repairs. Root
has not promoted these partials or the shared UP-01 composition.

Root handed the clean C03 diagnostic tree `3b90e07b3` to a bounded headless
Astra high implementation agent (`astra-c03-cleanup.log`, 1800 seconds).
The supervisor requires a deterministic paired timeout during post-mock
bookkeeping/lock release, retaining all stubborn/signal assertions and
checking attributable writers and locks are absent. The measured aggregate
values were PasCard 124, AdaBasic 1, Karda 124, CardaLog 125; the last reported
a non-acquiring writer lock. A success/aggregate budget proposal requires
its own concrete supervisor review and must not conceal that cleanup path.
No such budget change is approved merely by this handoff. Diagnostics and
cleanup fixes remain independent authorized work. No real GLM provider ran.


### Resource control and fresh findings — 2026-09-08 01:25 UTC

Shared UP-01 candidate `d5eb11e31` passed
`timeout --kill-after=30s 600s dune build @test/backend/runtest @test/cps/runtest --force`
(exit 0, 239 OUnit cases plus additional command checks). Its subsequent
`make test-property test-o3-correctness test-opt-differential` was stopped
by the controller with exit 143 because the host measured load
309.69/244.31/179.46 and 14,337.56 MiB of swap in use on 32 GiB RAM. This is
incomplete validation, not a compiler failure or a passing property/O3 gate.
Logs and stop provenance remain under `/private/tmp/cabol-completion-20260908`.
Controller also stopped only attributed Karda/CardaLog full-gate timeouts
and the alias review install; exact parent chains/commands are retained in
`controller-contention-build-stops.json`. Native PasCard stopped its own
initial @install after checking cwd. The supervisor confirmed serialized
heavy gates, small explicit Dune job limits and sequential OUnit, with no
assertion weakening. `CLAUDE.md` records this scheduling rule.

Independent PasCard alias review found a real untested fresh case-insensitive
path collision: `fresh.uplc` and `FRESH.UPLC` can publish to the same file;
malformed-source alias precedence also fails. The exact in-progress review
was preserved before repair steering at
`pascard-alias-review-casefold-finding-snapshot.log` in the existing temporary
evidence root. Candidate `309efe924` is held; its 81-case/full-lane pass is
insufficient. The PasCard Astra lane owns a separate paired repair on the
new composed worktree. No old alias candidate is integrated into root.
The AB-07 independent review install completed at its exact candidate; its
independent guard and mutation controls are still running. RP-01's independent
profile check proves all 43 payloads equal the exact predicted transformation;
D2/D3 timing failures under contention remain validation holds.


### Approved repairs and retained checkpoints — 2026-09-08 01:52 UTC

C03-TB-01 was recorded in the approval packet at `961a03c26` before the
isolated C03 worktree applied it as `e2929ed73`. The exact approved four-edit
budget patch and one Makefile recipe change are applied. The full selected
Bash 5.2.37 suite passed with exit 0, including diagnostic, registration and
post-mock paired cases; log `c03-tb01-full-bash5.log` retains its workdirs.
The complete Bash 3.2.57 suite is running at the same clean head. Both use
`GLM_TEST_KEEP_WORKDIR=1 GLM_TEST_TRACE_PHASES=1 timeout --kill-after=30s 900s
make GLM_TEST_BASH=<shell> test-glm-four-launchers`. Final whole-composition
review remains required after both pass. Individual stubborn/signal checks
are unchanged. File mtimes do not establish phase durations.

The full PasCard D04 review is preserved verbatim with recovered SHA-256
`2a9880f2fe8574cb3bfacfcf2c38e7cf80045e69153b0271729b47f1eb0c5c7c`.
Its original short final and raw log are separate provenance files. The full
CardaLog handoff was also recovered from the logged Python f-string without
executing the logged command: 11,190 bytes, SHA-256
`5ce7bd3d85f6afe00e42947781985f1b85d00e01efa6c056b5f9d2d1c9760dd9`.
Its reconstructed immutable diff matches original patch SHA-256
`5a9e65e3e30f41472fe1e3c8edd4bb4bc9b4f5c70f0b26d586ef3d3f2ca2640a`;
no original handoff hash was logged. All subsequent jobs use separate detailed
report and final-message output paths. Root commit `d0144bec3` preserves
CardaLog/Karda handoffs and the AB-07/scheduling independent reviews.

RP-01 clean `0d3c67b4a` has independently approved source/API changes and
verified final installed R1, D2 50/50 plus boundary, and D3 27/27 plus boundary
(exit 0). The exact 43 profile transformations are verified. R5 remains
unqualified: focused Karda FC00 wrong-purpose and CardaLog FC04 malformed
outer-context vectors produced execution-error-evidence. No map comparison
relaxation is authorized. Two Astra jobs ended on service-capacity errors,
not compiler failures: original 225,144 tokens and retry 52,552. The second
retry preserved a clean head and empty diff; previous all40 descendants were
absent from the 01:50 UTC process snapshot, but their final exit is not
recovered. A concise same-Astra retry diagnoses retained evidence read-only
while C03 owns the runtime slot. No model switch or duplicate archive build.

Karda checkpoint `fefba12d4` is clean after its bounded job expired: bounds
13/13 and 50 wrong-purpose cases pass; provenance is 20/22 with two actual
paid-output phase failures. A controller-owned backend agent is threading
actual phase spans into the private bounded paid-output core without public
signature changes or name-based location reassignment. Recomposition and
independent Karda review remain open. CardaLog clean `3acfec772` records
715 individually executed lane cases, 142 retained-UPLC executions and five
examples passing. Its aggregate install still needs AdaBasic's TLocated
adaptation, and independent CardaLog source review is running.

AdaBasic `025349160` passes focused B05 5/5, OX 10/10 and new occurrence/raw
controls 7/7. Its retained RB01 matrix typechecks; runtime, installed API,
blueprint and full lane gates await the serialized slot. AB-07 independent
review approved its 31-case guard and 25 rejecting mutation controls; root
integrated exact reviewed files at `8a1c7ebd6`, with root rerun still pending.
PasCard case-alias candidate `d0e6a04eb` passes 107/107 installed CLI cases on
both real case-insensitive APFS and case-sensitive HFS+; independent re-review
is running. Its RB01 checkpoint `9430fa8cd` passes retained matrix 12/12,
private FC00 1/1 and selected existing live-purpose cases. B05 remains active.
Later UP-01 CMI changes still need measured exact comparison and a concrete
delegated decision; old D04 approval does not cover unknown new digests.

Heavy gates remain serialized under the recorded Astra-only rules. These
are staged repairs, not completion or renewed L4 qualification. Wave 6 and
PREP_CEK remain outside approval; no push has occurred.


### Exact reviewed progress and timing checkpoint — 2026-09-08 02:24 UTC

AdaBasic source `09991767c..904d392e9` is independently APPROVED. The
controller merged approved shared paid-phase `07d8facbb` as `195751096`.
One old enrolled FC04 MAX8 test conflicted with already approved I64/P64;
the packet records this exact application of RB-01. Test-only `969d5ef5a`
retains8/9 positives and adds64-last acceptance,65-last rejection and
an early-match65-element rejection for both walks. Final full lane passes
42 suites/707 cases and all3 examples. All50 retained files and the full
10-identity/52-bound/50-wrong-purpose/10-source-mutation/Cancel9 matrix pass.
The narrow independent test/composition addendum review is finishing.

RP-01 diagnostics `634bd36de` are independently APPROVED; three reviewer
controls pass with classification suffix and original test indexes unchanged.
Two real rejected vectors and two unit-positive controls replay correctly,
but Python replay is not an OCaml R5 generation. Original discarded process
failure details remain unknown. Focused R5 then full40 remain the next gates.

Karda staged source review REQUESTS CHANGES for private filter/sum/custodian
construction origins beyond the repaired shared core. The reviewer also
found that the old34/34 self-CRC JSON contains literal `Unit` values. That
claim is **retracted as unsupported**. An older, different-substrate installed
comparison has34 units and12 changed CRCs, which cannot be attributed to the
Karda source range. The new Astra lane repairs exact operation origins from
clean shared composition `1178aa2af`; actual same-substrate installed CRC,
interface and inventory evidence remains required before a stability claim.

CardaLog R2 `8638ba043` repairs same-line parsed occurrences with7/7 origin
cases,5/5 API checks and three repeated CLI reproductions; independent
re-review is finishing. PasCard umask/private temporary-resource repair
`b474c0136` is independently APPROVED for its three scoped commits, with80
independent helper controls and explicit CLI build-provenance limits.
An alias-only integration worktree is being composed from current root;
B05 continues separately at `86b01071d` plus lane edits. Preliminary PasCard
CRCs remain unapproved until final installed/interface/inventory comparison.

C03 final review at `e2929ed73` verified both full suites, all112 outcomes
and no attributable writer/lock, but REQUESTS CHANGES for failed process
observations being treated as absence. The full report is preserved.
Controller's isolated current-root composition now has RED `ff7a2837d`,
GREEN `0dbdff0f1`, final assertion `25ffc2272`. The supplied mock-only probe
is imported verbatim, with actual launcher-cleanup extraction proving
success/failed/transient observation status, diagnostics and workdir retention.
The new checks and old cleanup regression initially passed under both shells.
A final repetition of the old cleanup checks at `25ffc2272` timed out124
at30.294/30.636 seconds as measured load rose to177.38/93.50/64.35. These
are inconclusive timing results, not a new semantic failure. No attributable
cleanup worker was found in the subsequent process snapshot; no signals
were sent. The full-shell runner correctly did not start after the failed
prerequisite. Preserve `c03-final01-final-cleanup-results.json` and raw logs;
retry the smallest checks after load reduces, then both full shells and
focused final re-review. No deadline or ownership assertion was weakened.

All new work/reviews remain Astra-only; heavyweight gates are serialized.
No root source integration, qualification promotion or push is inferred
from these staged candidates. PREP_CEK and Wave6 remain outside approval.


### Continuation checkpoint — 2026-09-08 02:38 UTC

RP-01 exact `634bd36de` focused OCaml R5 gate exited0: two selected cases,
30 skipped,475.49 seconds and six sealed comparisons (1/1,1/8,8/8 for each
route). Exact command, log hash and retained workspace paths are preserved
in `rp01-final-focused-r5-results.json`. This closes the focused replay gate;
full40 and final qualification review remain. Validated Flat is still
unavailable, and the original discarded process failure has no established
cause. The independently approved diagnostic patch does not change classification.

C03 exact `25ffc2272` existing cleanup regression now passes both shells at
lower load:12.730751 and13.019806 seconds. The retry used an ad-hoc outer
command bound120 seconds; no internal deadline, assertion or source budget
changed. The earlier30-second timeouts remain inconclusive. Both complete
selected-shell suites are now running sequentially, with final focused review
queued. No result is inferred before their completion.

AdaBasic clean `969d5ef5a` is independently approved, including the exact
RB01 bounds reconciliation and shared phase composition:707/707,three
examples, retained and API gates pass. It is mechanically staged in the
shared UP worktree, and composed with CardaLog at `27eb489ef`; root source
integration and root AB07 rerun remain pending. CardaLog R2 reviewer hit its
900-second job bound after successful independent native controls but before
writing its report. The exact log/checkpoint is preserved and the remaining
read-only report slice resumes with Astra; no verdict is inferred.

PasCard B05 is clean at `05aa1b31b`: public provenance8/8, private CPS2/2,
installed retained12/12 and parse ownership6/6 pass. Independent B05/RB review
is active; full install/lane and exact CMI/inventory boundary remain queued.
The separate alias-only reviewed composition is clean `ec4f65017`, with
source-equality evidence; clean installed runtime qualification is pending.
Karda R2 retains RED `0d0dea566` and paired operation-origin repairs in its
isolated worktree. New focused10/10 passes are provisional until committed
review; actual hexadecimal CRC snapshots are being collected. The previous
placeholder CRC stability claim remains retracted.


C03 final exact `25ffc2272` full selected-shell gates completed0 under both
Bash versions. Monotonic elapsed totals: Bash5 118.628298 seconds, Bash3
114.649515 seconds. Both logs and exact command/hash manifest are preserved
here; final focused independent review is running. Root AB07 at `bdac3efd7`
now passes31/31 in14.43 seconds after bounded focused build, using the root
installed stublib path; exact commands and logs are preserved. PasCard05aa
now owns the serialized heavy slot for final install/full-lane and actual
CMI/inventory evidence. No source pins or protected artifacts were refreshed.


Supervisor reserved the next heavy slot for RP01 full40 immediately after
current PasCard final install/lane gate. CardaLog R2 independent source review
APPROVES exact8638ba043 and preserves the partial-bytecode/config proof limit;
full combined gate remains pending. PasCard B05/RB independent source review
APPROVES exact05aa1b31b with10 copied focused checks; no installed CRC/artifact
qualification. Both detailed reports are preserved verbatim. PasCard full
install exposed the known old AdaBasic TLocated base; controller will compose
reviewed969d5ef5a once the owned Dune exits, then resume its gate. No new
compatibility decision is inferred from that already-reviewed dependency.


C03 integrated by reviewed merge `7cb4fd3bf`; current root harness/Makefile/
CLAUDE bytes equal the independently reviewed25ffc2272 composition. The final
review verifies112retained lane outcomes, freshpairedchecks and44additional
mock controls per shell. Root integration is local only, no product promotion.
Karda R2 independent review APPROVES50c3ccbad and closes K1, with35independent
cases plus supplemental controls/39signaturecomparisons. Full original API
baseline proof and fullcombinedgates remain. Report preserved verbatim.
PasCard PC-UP01-CMI supervisor decision recorded229e60aa4 beforeapplication.
Full lanece2 exited2, exposing additional protectedsize/fingerprint/equality
andbound expectations plus two mechanicaltestwalkers; completecensus and
source investigationcontinue, withno protectedrefresh. Alias123passesboth
actualfilesystems androllback5passes onexactinstalledbinary.
RP01 full40 is now running at634bd36de in reserved heavy slot; exactcommand,
starttime and eventualexitmanifest live in campaign rp01-final-full40-results.json.


Continuation checkpoint: C03 is reviewed and integrated at7cb4fd3bf. RP01
634bd36de full40 subgate passed40/40,80cases and568vectors per generation,
zero mismatches; overall32 suite remained31/32 due retained CardaLog FC04
spawn-failed/ESRCH, not an FE rejection mismatch. Stage was unknown in the
old diagnostic. Independent review now APPROVES stage-only1fce99ef4 with
8/8 candidate,16/16 added reviewer controls,10/10 Secure_os and12/12 contained
checks;128 paired real calls did not reproduce the intermittent failure.
This does not establish its cause or repair. Integrate then rerun smallest
R4 case with positive control, preserving any first unexpected observation.

CardaLog config R2 ee3f54085 restores historical Fixture_residual O1 while
keeping approved default/explicit Residual diagnostic requests;15/15 paired
checks and three full inferred interfaces pass. Fresh independent review is
active; full install/lane remains queued. Karda d87afcd8a full lane failed
two underlying protected observations: FC01 fingerprint and FC05 audit JSON.
Exact proposals are being prepared without refreshing goldens. Actual same-
substrate installed Karda inventory34 and29 source interfaces match; Fc05_cps
and Smoke self CRCs changed, but complete inferred source interfaces match.
Do not repeat the retracted placeholder or original34-CRC stability claim.

PasCard approved PC-P3-LOC/PC-CANONICAL-BOUNDS/PC-ARTIFACT-TEST-01 applied
through eeb061832, production unchanged from ce2abd646. Artifact suites
22/22,16/16,17/17 pass. Full lane still fails: newly executable general408
suite has22 raw CPS structural-shape failures. Preserve production locations;
prepare exact transparent-consumer patch and paired controls. Independent
review also found P3 artifact_equal transitively loses same-source raw AST
equality; restore the already required comparison and test its guards.
No whole-candidate qualification, publication refresh, PREP_CEK, Wave6 or push.


Stage-labelled RP01 at1fce99ef4: bounded full-install plus selected R4 FC04
and three diagnostic controls exited0 in239.063988seconds. OUnit32registered,
4selected passed/28skipped,230.53seconds; all1/8,1/1,8/8 R5 pairs sealed.
Exact log SHA65bfe72e9a1681b2bf2a327739b1b1bce290aa9a2dbbc2b59f7f30e34b4a652b
and command/result manifest preserved. No intermittent failure recurred; no
root-cause or whole-programme qualification inferred. Retained old full40
zero-mismatch subgate remains distinct. Final composition worktree now
contains reviewed UP01/paid/AdaBasic/Karda/CardaLog/RP01 source and C03.
It awaits final PasCard and Karda approved tests and all combined gates.
CardaLog ee3 full install/lane owns heavy slot; PasCard final a6ca07392
409/409 and P3 17/17 pass, full lane next, then Karda full.


Individual final lanes are green: AdaBasic969707cases/3examples; CardaLog
ee3 install and full726registered/142retainedobservations/5examples, with
external installed B05 in bytecode/native15each and H11 sourceclients both
modes green; PasCarda6ca full868/868,7unchanged-source examples; Karda c74
full875visiblecases includingwrappers plus5examples. Karda44visible summaries
do not double-count a nested26-case wrapper. Exact logs/manifests retained.
PasCard final structural applied review APPROVES and is preserved separately
from subsequent full-green evidence. Karda artifact/API review is active.

Isolated final composition33e070788 contains reviewed four FE production
sources, RP01 invocation/diagnostic repairs and C03. PasCard PC03 merge
conflict resolved byte-exactly to approved a6ca pin/comment file; RP packet
conflict preserves both append-only decision/evidence sections. Final FE
trees compare exactly to approved lane tips, apart from not-yet-composed
Karda test-onlyc74 artifact patch. Clean final @install is active, Dune-j1.
Independent bounded D123 source-composition review is active. Remaining
shared/backend/property/common/family/finalD123 gates are not yet green.
Karda actual two-CMI rebuild boundary is being independently measured;
unchanged inferred source signatures do not assert old-object linkability.


Final actual-four-frontend D123 at f7c6e047 is GREEN: all32 registered tests,
40/40 routes,80 cases and568 vectors per generation,zero mismatches; all
six focusedR5pairs sealed. Command exit0 in374.896910seconds; OUnit364.39.
The isolated archive receipt binds tree84cf97a513a573659c9984374b7222fec62e70e6
and allfour executable hashes. Exact log SHA
aaffc51597f783ff1cd06a79d3c95ec90a17acdc1654b6db1ff7526c07e0781d,
receipt,roots,census/workspace list preserved. This supersedes the older
overall31/32 gate only at this final source boundary; original failed process
evidence and unknowncause remain. Hash-only roots are not accepted facts.

Optimizer/generated-property gates now own the serialized slot. Private
qualification producer/join implementation starts at f7 in isolated controller
worktree; paired Python join fix a430f38bd follows RED8e7b4cabc. Architecture
review is defining real accepted-bundle export, FC01 ABI alias and schema/
provenance seams. No tracked evidence, reviews, overlay or R3 policy/vector
block has been refreshed. Exact candidates still require delegated acceptance.

## Final source integration and remaining qualification work — 2026-09-08

Controller `d7394446f` integrates the reviewed four-language candidate
`f7c6e047e6c42c86daef2795158a3109ce7a8f8e`. The compiler, frontend tests,
scripts, Makefile, USAGE, CLAUDE and examples match the validated candidate.
Only the approval-packet merge required reconciliation; both parent decisions
were preserved, with exact comparison evidence retained. Nothing was pushed.

The final actual D123 run is green: 32/32 suite cases, all 40 routes,
80 cases and 568 vectors per generation, zero mismatches. This is runtime
evidence; the existing generated qualification census is still 40 L0.
The additional O3 gate passed 52 cases; differential checks passed 686 cases
at each of O1 and O3. Generated-property checks also exited 0. Exact commands,
head, raw logs and hashes are retained beside this note.

Packaging remains incomplete. Common installed findlib linking passed
(exit 0, 273.114816 seconds). R1 and R1a1 passed 18 and 3 OUnit cases.
D3-input passed 9/10: its v1 fact-root golden expected
`186ef488c04065e684ad29b085a25712e73e69f3cfc6bcec7cfa5099a9108a50`
and observed `7c7c71fe8d37193f639aecf4fbf4efd29a72a18483048fb72f6d4c4c0e3599e0`.
Native identity passed 5/5. S-01 validity arity failed on AdaBasic FC01 Claim
with `unConstrData((I 1000)) failed: expected Constr, got non-tagged data`.
The failed groups skipped later targets; those are now scheduled separately.
Both failures are investigation/repair tasks, not approval or programme stops.
No golden or semantic assertion was changed.

The private typed exporter implementer is active at checkpoint `aa571a085`.
Its first live paired Karda FC00 export test passed, with actual R5/D3
authority, unchanged public schema and mismatch/corruption controls.
F1–F4 repairs and pure unaccepted document preview are already authorized.
Implementation and independent source review remain required. Exact proposed
document bytes must be frozen before evidence roots; R3 bytes and policy hash
scope must remain unchanged. No accepted reviewer rows have been fabricated.

The scratch publication proposal contains exactly 247 map-only changes.
Both 169-call generations passed; all 338 artifacts matched across runs and
all 169 UPLC outputs remain unchanged. Patch SHA-256 is
`20ae95d73ba0f6b52aab3272ca27a777494d7da6276eb24d27eb8a5c167a9292`.
The earlier serialization is rejected, not an alternative candidate.
The unchanged narrow pretty audit rejects new occurrence provenance.
Independent source-aware Astra review is active; valid positions alone do
not establish correct occurrence ownership. No map or golden is accepted.
The proposal report is preserved verbatim under `publication-map-proposal/`;
full unapplied patch and raw origins remain in the referenced private scratch
directory. Any necessary audit adaptation needs its own exact proposal and
correct/incorrect occurrence controls.

PREP_CEK qualification, Wave 6 and push remain outside this work.

### Packaging follow-up census and bounded repairs

All previously skipped targets ran separately at exact final source `f7c6e047e`.
D1, D2, D3, the installed R1/R2/R3/R4/D3-input boundary, frozen data and
public compile passed. The route runner passed 12/13; its remaining assertion
compared relative argv leaves with typed absolute ownership paths.
`RP01-ROUTE-TEST-01` now explicitly approves the exact adaptation. Isolated
candidate `5cf331e09` passes all 13 copied installed-client cases; independent
review remains before integration. No public API or production source changed.

S-01 scratch probes distinguish three harness issues. Bare interval integers
do not encode the current canonical V3 bound constructors. AdaBasic FC05
source declares three parameters before context, and applying only context
returns a lambda rather than evaluating the validator. Supplying all three
parameters restores both Unit success and malformed/early rejection.
The PasCard FC05 sample uses the explicitly separate literal `ben` teaching
route; its signer configuration is still being checked independently.
Original test assertions remain unchanged while the concrete proposal is
prepared, including an actual-Unit result guard and omitted-parameter control.

The map ownership review is preserved verbatim (SHA-256
`58fa779bf0e44df82a2b293a50357eadb3f323c70c72a1502d7ecfa58a661308`).
Astra has started the authorized constant-origin repair in isolated
`cabol-constant-origin-repair-20260908`; paired occurrence tests and unchanged
UPLC bytes are gates. The previous map patch is rejected.

The supervisor explicitly confirmed private D3 diagnostic instrumentation
needs no further permission. An independent Astra job now reconstructs old
and current typed preimages and the five-field descriptor propagation,
keeping the ten assertions unchanged. No golden edit is accepted.
The exporter writer continues in its own worktree, with no architecture wait.

### Current repair checkpoints

Shared constant-origin repair `613428689` is clean in its isolated worktree.
Three UPLC source files change; no public signature or tracked artifact changes
are proposed. Author controls are green: ten new constant occurrence cases,
ten existing variable cases, 64 exact executable comparisons across eight
fixtures at O0/O1/O2/O3 in compact/pretty layouts, plus 64 map-position checks.
The complete author report is preserved verbatim. A fresh independent Astra
review is active; source is not integrated and no regenerated map is accepted.

Approved S01 candidate `b6a6b11ba` passed the actual package targets
`make test-family-l4-route-runner test-validity-arity-pluc` with Dune jobs1
and sequential OUnit, bounded900s. Exit0 in141.621332s; 13 route-runner and
3 S01 cases pass. Exact log SHA-256:
`7e122e0f8c5d92e5c1834f4fc4017f073b1ab9734ea798c4e834a81fa8a6f628`.
The approved patch, earlier copied installed-client result and final package
log are preserved under `s01-fixture-test-approved/`. S01 independent review
remains before its controller integration; the route-test-only commit is
already independently reviewed and integrated at `126e8c260`.

Private exporter checkpoint `968c5a038` passed its exact selected live test
(1 pass,32 intentionally unselected;76.201s). Independent source review is
active. Pure unaccepted preview `a14a7b1be` passed six paired Python controls
and seven join regressions. It rejects the22 stale tracked source observations
rather than refreshing them. An explicitly unaccepted preliminary fresh53
source observation run is scheduled next; final roots still wait the frozen
proposed document bytes and reviewed final source composition.

### D3 protected test boundary closed

`D3-FACT-ROOT-GOLDEN-01` explicitly approved the independently derived
one-line root update. Applied file bytes equal the exact proposed SHA-256
`cc5c64d51bf1fd98a3355ba4df7b51a64ac98de5e187c7369052ac162d6b6d42`.
Isolated candidate `f0eb63c30` passed bounded `make test-receipt-d3-input`: all
ten unit cases and the full installed R1/R2/R3/R4/D3-input boundary pass.
Exit0 in205.071047s, Dune jobs1 and OUnit sequential. Exact log SHA-256:
`aa5d71aa880bf7f859d95822dbdd3734c1d3b1c37a65ece46414c271f2300af3`.
The independent reconstruction and dumper review remain preserved; no actual
execution/vector/map/public-schema bytes were changed by this test update.
S01 source approval and package green are also preserved; integrated at
`53319654b`. The controller is integrating the exact D3 test-only descendant.

Private exporter source review requested three bounded repairs. The full
report is preserved verbatim at commit `42a9cdf30`. Overflow conversion has
paired RED/GREEN commits (`9dd925a0b`/`6c67fe02d`,10/10). The source owner is
reproducing reuse-A-as-B before sealing opaque generation captures, then
repairing truthful late-finalization outcomes with fault injection. Those
repairs and the remaining complete producer are already authorized.

### Reviewed constant repair ready for integrated regeneration

Independent Astra review APPROVES `613428689` for bounded source integration.
It independently checks 64 exact UPLC pairs,225 unchanged source interfaces,
40 source-aware occurrence positives and44 wrong-owner negatives,20 focused
tests,17 targeted folding/substitution controls and800 optimizer serialization
comparisons. Complete review is preserved verbatim, SHA-256
`6edefcf21cf1946ed3db1d377bcad0a0b53e79ed3fe69c39931e93b89a7b4a96`.
Distinct-producer folds deliberately retain a conservative origin policy;
precise ownership for every such fold is not claimed.

The supervisor read that review and confirms existing authorization covers
integration and scheduled composition checks. Regenerate a fresh169-program
A/B map proposal from the repaired integrated source; old patch20ae95 remains
rejected. Final qualification/D123 must bind the repaired compiler/source
closure. Earlier f7 D123 remains useful historical/subgate evidence, not the
final post-repair qualification. Coordinate package and full40 gates after
the intended source composition is ready, avoiding redundant broad builds.


### Repaired integrated source and executable next gates

Compiler and the three approved package-test repairs are integrated at
`16ead07a250f02c64a6570ae4c6bca1e3d1c1675`. The constant repair remains the
independently reviewed `613428689` source; distinct-producer folds retain
the documented conservative origin limitation. No public source interface
changed in that repair. Fresh installed-interface evidence remains required.

Fresh publication generation from that exact integrated source completed
A169/169 and B169/169. Controller independently verified all338 artifact
pairs,169 unchanged UPLC programs,510 baseline rows and251 changed map files.
Exact new unapplied patch SHA-256:
`a4bb9a5bcce3346fd77e5d8ec1476cd60ae2978c73a70deeedf4f5dfb2b06835`.
Independent source-derived R1–R4 and declaration/use controls pass40 exact
occurrences and44 wrong-owner/same-multiset swap negatives. These are bounded
occurrence checks, not a proof of every changed origin. All247 old paths
remain, with four newly changed minimal_test map/peer paths. The old20ae95
patch remains rejected. The historical audit still rejects the deliberate
always_accept ownership transition; a separately reviewable occurrence-bound
audit proposal and final source-aware publication review/acceptance remain.
Detailed generation lives in scratch `repaired-integrated-publication-proposal`;
controller verification scripts/results are preserved alongside this handoff.

Private exporter owner sealed R1–R3 repairs at `c07456391`. The full author
report is preserved verbatim with SHA-256
`1f4f6e5aa62aa4c9d3570809c53dd918eb3282c4a3bee66c0b6a8b052d43da76`.
Opaque live-generation pairing, overflow rejection and explicit private
Confirmed/Uncertain publication outcomes have paired RED/GREEN evidence.
Fresh independent Astra review of968..c074, including pure previewa14 and
manifest promotionecb, is running with a separate final-message path.
The author continues same-compile source sidecars, strict private envelope
and full40 live owner integration. The new53 reference emitter run is exit0
and exactly matches prior preliminary machine evidence; it is implementation
evidence using the older f7 compiler, not final post-repair qualification.
Preserve52 implementation-bound paths,53 machine records and40 selected routes.

Controller prepared isolated worktree
`/Users/angerman/Projects/zw3rk/cabol-final-qualification-20260908` at16ead,
branch `integration/final-qualification-composition-20260908`. After final
producer source review, compose once and schedule the affected installed,
lane/shared/package and actual D123/full40 gates serially with Dune jobs1.
D123's exact staged archive owns its separately attested install; a build in
the outer worktree cannot substitute for it. Preserve that existing boundary,
account for both necessary builds, and do not prebuild repeated candidates.
Earlier f7 all32/full40 GREEN is preserved historical evidence. Final roots
must bind the repaired source closure and exact frozen proposed policy bytes.
No qualification metadata, map, publication or reviewer row is accepted here.


### Independent c074 source review clears bounded repairs

Full PRIVATE-QUALIFICATION-C074-INDEPENDENT-ASTRA-REVIEW.md is preserved
verbatim. It APPROVES R1/R2/R3, pure preview and manifest promotion only.
The supervisor read it and confirms integration/completion remains authorized.
The reviewer independently ran Python controls and rehashed retained native
proofs; it did not rerun native/compiler/full40. Old f7 native controls remain
implementation evidence only. Confirmed/Uncertain must be persisted and consumed.
No source sidecar, strict envelope, full40 candidate, map or metadata acceptance
is inferred from this bounded disposition.

The controller now owns strict Python envelope/checker implementation in
`cabol-qualification-envelope-20260908`, based on ca3376fc3. Private boundary
RED b1f4020cc and GREEN b7fe4e99b preserve duplicate/nonfinite JSON rejection,
exact file descriptors, changed-byte and symlink negatives. Complete contract
is ENVELOPE-CONTRACT.md in the existing scratch implementation directory.
The Astra author owns OCaml input capture/full40 and frozen-preview sequencing.
A separate final source review will cover both composed slices before final
qualification. These ordinary private implementations require no new permission.

## Repaired map review and native source checkpoint

The complete repaired-map independent report is preserved verbatim beside this handoff. Exact map a4bb9a5bcce3346fd77e5d8ec1476cd60ae2978c73a70deeedf4f5dfb2b06835 remains unapproved: M1 scalar CPS substitution and M2 RangeCond desugaring account for 14 confirmed wrong owners. The frozen dossier remains unchanged. Astra publication-map owner is assigned a bounded mechanism repair with paired occurrence controls and exact executable invariance, including representative producer classes beyond the failing coordinates. THalt returns its child; TIf introduces the delay whose structural propagation inherits the unit origin. Separate occurrence-checker approval establishes consistency only.

Native producer source is frozen at 24a91c2dc8cfbe8b41a2f3dc52bdd339de59c9cc; complete author report is preserved verbatim. Confirmed and Uncertain are consumed explicitly. Root composes it with the private envelope for independent source review. Focused old-f7 native controls support implementation only. Final actual archive/compiler/evidence freeze waits for the needed source repair; no final full40, metadata/map acceptance, PREP_CEK or Wave 6 qualification is claimed. Existing scoped approvals remain sufficient for these repairs.

The isolated source-review composition is b7e3471d4aec38dfd5971d26f81fde26336b05ba. Fresh bounded Astra xhigh review is active against the post-c074 native/sidecar and new envelope/runner source, with Python-only controls while the repair owner holds the heavy slot. Composed envelope6 and sequence2 controls pass. Explicit UNACCEPTED40 proposed-level input SHA2568f9c565fd28b605291ae1a384d50b39e6df7d7ecbd345950ac24097e34642c11 is retained under `/private/tmp/cabol-completion-20260908/final-qualification-run-prep/`; it proposes L4/published conditionally for preview only and contains no reviewer or acceptance rows. Current-source/route inventory is separately retained with final execution roots pending. No final policy bytes have been frozen yet.

Private envelope follow-up: actual status/stdout inconsistency RED is retained; source413de6099 first added native classification agreement. Supervisor then required strict returned Unit and rejection/process distinction. Source8be9f7702 now rejects lambda-containing-Unit, nonterminal/timeout/killed outcomes and unknown exit-1 diagnostics; seven tests and actual Karda A/B component pass. Historical process-format census (not final qualification) verifies1325 evaluator records:315 complete Unit and1010 evaluation/type rejections. Initial mixed1515 census included190 compiler records, preserved separately along with the corrected-selection harness failure. All paths/hashes and proof limits are in ENVELOPE-CONTROLLER-REPAIR-CHECKPOINT.json.

Astra private author now owns the remaining envelope source/test repair in isolated cabol-qualification-envelope-20260908. Fresh b7 review has concrete RED process/source mutation controls; that review tree is unchanged. Root applied the exact ordinary Make/USAGE wiring proposal6c5e7998 atb64507bca in the repair worktree; native target execution waits final composition. M1/M2 map author has a four-case RED7e8f59143 and is implementing, with no public/source-map acceptance.

The complete native/envelope independent report is preserved verbatim:53749bytes SHA2567306696fd50025d259062f0553b503f94fd42ad4777f27a322d86ef2378a5319. Headless review exited0 only after the full report and separate final message existed; source disposition remains REQUIRES REPAIR(F1–F5), not green. Supervisor confirmed all five and explanatory source-sidecar consistency counterexamples are ordinary authorized repairs. Astra owner has checker2008e7a3 with12 unit controls and29 actual-component mutation rejections/canonical positive; native generic-table and failure-record/cleanup fault fixes are active. No final composition approved.

M1/M2 source677b2bef3 has46 focused tests,136 exact UPLC pairs and86+/86− occurrence controls GREEN. Fresh bounded Astra independent source review is running now, before report-formatting completion; initial full author report is separately preserved. Matching tracked Optimize MLI exists and hides scalar_substitution_uses, so no speculative relocation/API exception. Actual compiled-boundary positive/negative probes remain scheduled; no final installed compatibility claim follows merely from unchanged MLIs.

Final private repairs are frozen at native634fe064862659d6a1f3e9e022e443cf7753993e and Python974dbd1181af3d5f96f45ad72efc57c7cb3d0bef. Full author report16704bytes SHAb9327a18c037be629f8478f1f233a91dfad3c4c4813c7f235dccb2709af9773c is preserved verbatim. Fourteen unit controls,29 actual-component negatives,2 stronger process negatives,9 actual53 negatives,6 generic/metadata/history controls,4 native source-output cases and the selected native failure-report/owned-partial-cleanup case pass. These use historicalf7 compiler/native support and remain implementation-only. Main independent follow-up reviews cfb528fdb; separate final53-insertion/1-deletion review now covers cfb..ee9174a696f971f443f801793c2d3b473963e44b in isolated cabol-final-qualified-composition-20260908. That final delta explicitly joins original manifests and A/B artifact/vector semantics. Neither review is yet a final qualification.

Optimize compiled-boundary addendum is preserved verbatim (3754bytes SHAc927086ed2760e2bc5a02083f26b8ecdac2df02e8fdc6a5a914954d4b73b4859): actual positive optimize_term client compiles; hidden scalar_substitution_uses client rejects with the named Unbound value. Tracked optimize.mli hides the helper, as the supervisor confirmed. No API exception or speculative helper relocation. M1/M2 final focused proof includes86 positive,86 wrong-owner negative and4 multiset-preserving swap negative controls; the latter augment the earlier86/86 shorthand. Full installed composition comparison is still required.

M1/M2 independent report25913bytes SHA2309fd552a37f8b557bb137a9afedc27a1cbae7745aee6208e588969bfbc0e8a REQUESTS CHANGES at677: R1 extra location wrappers suppress valid scalar producer fallback; R2 located TLetCont treats appended computation as the preceding statement's use. SupportedM2 retained. These are source/Python traces, not native reproduction. Supervisor confirms ordinary bounded repair; controller released the native slot promptly to the source owner for prepared scope_probe and paired authored-use/shadowing controls. No new169-map proposal before successor source review passes.

Separate private final delta cfb..ee PASS report14258bytes SHA63f05f50e27bbed5ee417c03730992eeb698085877326e77af56dbff5022f8cf is preserved;14 unit and67 negative/four positive reviewer controls pass. This scoped disposition does not clear the maincfb review's five D3 artifact logical-path counterexamples. Those originals were preserved before repair; isolated360c01896 adds7 checker+12 test lines. Native unchanged. Fifteen unit tests and10 actual single/both-generation wrong-path negatives pass with genuine component before/after. Fresh bounded Astra independent review of exactly974..360 is active. No final compiler/artifact qualification inferred.

The complete cfb follow-up report51666bytes SHAbb2827422889910a61ed1893d587a56125a77738568fcd7a8c588532b5abe269 is preserved verbatim. It closes F1/F2/F4/F5 and originalF3 controls within retained-owner/source limits, leaving one F3-LPATH finding/five counterexamples. Reviewer ran13 envelope+2 sequence tests,73/78 targeted negative controls reject with the five expected remaining failures. Repair360 and its separate independent review address this precise finding. No new native/full40 run by this reviewer; full53 keeps52 mismatches on9unselected helpers and40 selected routes with zero oldf7 mismatches. Original reports and historical failed outcomes remain authoritative within their scope.

The complete private producer/checker composition is integrated into controller34815d326, with byte-identical Make/USAGE/scripts/test-family source to the isolated reviewed composition. Supervisor read the full D3-path review and exact full-index5875e0f477928cb54ae807594529bebc979079c8519ae69b792650ee47d81406 delta and explicitly clears ordinary integration; layered cfb+ee+360 reviews close the reported private source findings. Full D3-path report11632bytes SHAeed832b219bd5c6859fc92316b28a1c2b6e2e0c3986c0cdcc7bd5b0936f7c850 is preserved. Fresh full40 and exact map/metadata acceptance remain separate.

M1 successor source6cd19287b129c914e7eacad9727b1698ebfcabbe is frozen in cabol-scalar-continuation-origin-repair-20260908; actual native probes reproduced both prior source-level findings, with authored-use/shadowing positives. Fifty-one focused native cases pass. Independent source delta review has started while owner completes exact executable/occurrence matrix; M2,MLIs,UPLCsources unchanged. No source integration or169proposal yet. Final phase9/10 scratch driver is prepared but under separate review; malformed JSON raw-state retention finding is routed for ordinary bounded repair, not a permission stop.

Do not approve6cd19287b from focused51GREEN: completed136rawUPLC pairs and prior86+/86−/4swaps expose18additional O1 map tuple moves. Author confirmed dynamic-index MOVE's WS-IDX use moves incorrectly to declaration; TLetCont continuation can carry current-statement work, so blanket continuation reset is insufficient. Hydra IF/ASSERT deltas remain under source investigation. Current6cd tree stays frozen for review; separate bounded construction-aware successor and paired source controls are authorized/assigned. Source/executable evidence remains preserved; no169mapproposal.

Construction successor c57bd861ccaa00cc141bd82b54fd371bbcb675a7 is frozen in cabol-scalar-authored-use-repair-20260908, under active independent Astra source review. Actual operative references are annotated inside transform_stmt before sequenceappend; rawalias RHS stays raw. Intermediate260tuple alias leak is preserved. Final53nativecases,136original+24realCONTINUE/DISPLAY UPLC bytepairs and prior86ownerpairs+4swaps pass;36newvariantowner/wrong-owner pairs pass. FinalselectedO1delta against677 is zero tuples, so both rejected18 andintermediate260moves are gone. Actual34CMI publicOptimize/Transform clients and hidden-helper negative pass; these are focusedproofs, not final167inventory. Native slot released; source/report/operation sealing continues. No169proposal untilsourcegatepasses.

Scratch driver successor run-final-phases-9-10-r2.py is frozen SHAa56f48cdc80358b3dd1a600109aa03d21b291f0e7ba2228dbbcfaa4b415c9953. Full authorreport7117bytes SHAc134af3f368f1271c0734c12d04dda841bd92172d87cc2fd19f17c10fa3af428 is preserved. Five corrected pairedcontrols andsix harmlessPythonchild exit0/1/2 controls pass, preserving originalfailedcontrols andmock-signaturecorrection. Independentdelta review is active; originald7fed remainsunchanged. Use CORRECTED evidence named in FINAL-ATTESTATION.json, not earlierSEALED/FINALtestharnessresults. Driverextraction/full40 remainsunexecuted. Archiveinterfacecollector preparation found actualD123archive hasno.git; separateattested-source adapter is being prepared, neverclaimarchiveHEAD.

Driver preservationdelta review12117bytes SHAe36b8d42dc4941e58fbc14e3ecb0c364a2f6481c3507b4ba78d2525ab1dddbb1 closes bothP2findings for frozenr2 SHAa56f48cdc80358b3dd1a600109aa03d21b291f0e7ba2228dbbcfaa4b415c9953. Supervisor read/matchedfullreport and clears plannedrun aftercompiler sourcegate. Seventy-five distinctcontrols havepassingobservations; originalharnessfailures preserved. Actualfull34/full40/extraction stillpending.

Expandedc57mapcensus: O0/O1/O2 tuplesmatch677, O3 has7486changedtuples acrossarray,INSPECT,nft,amm,Hydra,vesting. All160UPLCpairs remainbyteidentical. Sourceaware O3 attribution is unadjudicated; current c57 remainsfrozen/unapproved underreview. Author is tracing realproducer/consumer paths andexistingCPSshrink/inlining, without hypothesizedfunction-positionedits. No169publicationproposal yet.

The c57 author dossier is sealed (4785 entries, manifest SHA f3e7e88896dcd7289936868ee8568667d1825cf376a15074ac1840dfae4cfcb8). Full author report 13561 bytes SHA ef6c8d5ae4158649122240f5c8291895f32a4a8aaef608b44f74728e362c1206 is preserved verbatim. The native three-case shrink probe establishes an identity-continuation provenance mechanism; it does not adjudicate all 7486 O3 tuples. The existing live reviewer remains running, as the supervisor requested. No source integration or new maps yet.

Archive collector R2 finite-number delta has independent author-of-original preflight approval for that delta only, with ten pure controls; full report preserved. A separate fresh Astra independent review now covers the complete scratch adapter. Actual collection remains pending. The raw-marker-hash-bound token-arity looseness is recorded without inflating it into a demonstrated association bypass.

The live c57 reviewer requests changes for an enclosing-statement boundary defect; it remains running to finish its full report. Root immediately ran its exact six bounded CLI comparisons (30s plus5s kill grace each, no build). All six compile exits are0 and all three6cd/c57 UPLC bytepairs match. Actual loop-lambda ordered-operand checks show c57 terminal-loop initializers both wrongly at PERFORM30:11 instead MOVE26:11/27:11; nested-if first initializer wrongly at secondMOVE28:11 instead27:11, with second initializer correct. Original control and all6cd initializers retain distinct producers. These are zero-based map positions. Full raw inputs/outputs and paired ownership results are preserved under m1-construction-native-red. Source owner has the released serialized native slot and is assigned a bounded isolated successor; c57 remains frozen/unapproved. No source/map normalization or permission dependency.

Both complete independent reports are now read and preserved verbatim: c57 construction review confirms R4 with controller native results and independently parsed loop parameter identities; all7486 O3 tuples remain unadjudicated. Original c57 supported dynamic MOVE/Hydra fixes remain retained, while an isolated operand-construction successor is assigned. Archive collector R2 full review requests two bounded changes (exact owner/runner identity, final full interface snapshot), with36 mock observations and original failure/proof limits retained. Separate scratch R3 bea117157ac9b6314b88fab9472d632d626a788c76c69ff52e8ed2a6745ec969 implements both plus strict marker token arity;23 replayed+8 additional mock observations match, independent delta review active. No actual archive collection or qualification.

Exact archive collector R3 bea117157ac9b6314b88fab9472d632d626a788c76c69ff52e8ed2a6745ec969 is independently approved for planned trusted local collection. Full R3 report SHA690ce7765d1c4649fb9ff9307be0510c518d4f82d9a3a9609aece2294e36722a is read/preserved;49 fresh mock observations match, with no COMPLETE after late mutation. Use R3, original sequence RUN beside its stdout/stderr, and actual final commit/tree plus matching install receipt. Caller must retain/check pinned immutable reference copies, populated actual CRC/import parses and collision-free actual inventory; completion alone is not CRC/artifact approval. Outer wall bound and serialized quiescent archive remain. Actual167/106 collection is pending final real run.

Operand-construction successor is frozen clean at0664d8572a363e3841fc63f0496d75e0942f1389 in cabol-scalar-operand-construction-repair-20260908, after source-derived RED7a560f521 (14pass/2fail). Source removes c57 whole-statement walk and annotates actual shared dynamic-index and scalar/bytes datum-field operands; no helper/API addition. Final focused57 tests pass. Fresh bounded Astra xhigh independent source review is active, report/final paths separate, while source owner holds the serialized native slot for exact remaining controls. Original136 UPLC pairs pass; O0/O1/O2 tuplesmatch677, O3 has24 vesting tuples. Author traces these to four empty-byte bData key operations perlayout, with consumer comparisons unchanged; exact6cd maps already contain these tuples. This attribution remains under independent review, not source/artifact approval. Preliminary merge-tree with controller8a8aa9363 is conflict-free and unaccepted, with no integration performed.

The complete0664 author report17220bytes SHA6f782a5beff65a961fb1761c000e05eb50021ebc1620c4bec00920d2748b054a is read/preserved. Dossier sealed1861 entries, manifest894d5af02784c7bcb85ccb0fa4bb1174d3a9c654a19471bf5aa6667caf51b785. Final208 rawUPLC pairs/416CLIcalls,84variant owner pairs, original86pairs+4swaps,18construction+30alias controls pass. Exact prior-source variants repair only0/2/1 c57 map tuples and match6cd. All24 vesting O3 deltas are traced policy/token bData keys with wrong-owner negatives and unchanged surrounding consumers; retained6cd maps are identical there. Native slot released; independent review remains active. Historical interface references are copied read-only and hash-pinned in final-controller-gates/pinned-interface-references; actual final collection remains pending.

Independent0664 source disposition is APPROVE for the bounded M1/M2/R1/R2 composition. Full report36388bytes SHA64aa11cbc8538de9477d6fb8d40e3cb175d0b9f59a21775c8b78961c1169b602 is read/preserved; exact11498byte c57..0664 patch SHAd3d3027a8297857677af2a82ef31a2744ab51b33deb5cff9e94b5ad95a297201 and clean head verified before integration. Reviewer checked208UPLCpairs,242owner mutation pairs+4swaps, whole final O3 delta, all69relevant/225sourceMLIs and34actualCMIs; no reviewer native rerun or final installed qualification. No native request pending. Proceed controller composition and main install.

Independent map-driver review reproduced a bounded parent-TERM cleanup defect in original frozen330line driver4a551cbd491c0c7389196b3a2a6c3e4f791a180083a97b72c76dfc46e04220a8: normal helper exits with no child; parent exit-15 leaves the exact own session child alive. Root preserved raw paired results and retired only that verified owned child. A separate Astra scratch-driver repair is active; supervisor confirms ordinary authorized compiler-launcher scope, excluding Blaster escaped-descendant containment. Compiler integration proceeds independently.

Reviewed0664 is integrated atc9a9da1cdaf55e198bf9e34a60218c0bc60eeb89, tree2dd23e459d41014a0c02b7ec0f74f8ae17e42514. Clean final-qualified-composition worktree fast-forwarded to this exact head and frozen for final gates. Bounded Dune-j1 install started under final-controller-gates/run_selected.py, raw results at /private/tmp/cabol-completion-20260908/final-c9a9da1cd-install. Supervisor independently read the36388byte review and exact successor patch, and cleared ordinary composition; no additional source permission dependency. Seven thousand four hundred sixty-two c57 O3 entries are reverted,24 CALL key-lift entries retained and dispositioned; map bytes are not claimed identical. Fresh169 publication and40-route qualification acceptance remain separate.

Finalc9 install passes exit0 in271.644315s; before/after clean head/tree equal. Main installed collection matches every pinned lane candidate:167 populated unique self CRCs/CMIbytes,106installedMLIs,108trackedFEMLIs and288FEsourcefiles; all651collected lane src/test/example files unchanged. final.json SHA017e51cbc87d8e5cd9d4eee92b56c307ea2f3f23d36f925865ee2e912e127f57; comparison44810e55199688243b0ceb2a0a277831e2135cfd9f676684212cd868af0351f3; CRC/pinsb15c52b7b18d3a06ca799dce4e395ba1f4cd3f7aca18ded077a9867264a13dbd. Raw files retained at /private/tmp/cabol-completion-20260908/final-c9a9da1cd-main-interfaces. Shared/features/phase6 pass. call_cps115cases has9failures (eight local searches/literalData.Boperand); exact compiled-term diagnostic/test-only proposal assigned isolated Astra, production frozen. Remaining compiler gates continue in fresh outputs; failure is not programme stop.

Map-driver4453 R2 independent review REQUESTS CHANGES: same-owned-group member with closed pipes survives normalleaderexit; callers correctly reject but cleanup incomplete. Complete report SHA b222ba6827458e4859dde22b0d2fc61a1b5e8a84470c2ecbc144b13ff6d2da71 is read/preserved; reviewer reran16controls and independently reproduced normal/timeout pair, then retired onlyverifiedownmember. Separate bounded R3 is active; no compiler/native/generation runs by those agents.

CALL-CPS-LOCATION-TEST-01 exacttestcommit62119b117 integratedf293bdd6f1b524f3dad35ec5a4015d37644964d9, treea8909e46c14ce763f481cdd55e94c7ba4b0e1e9d; scopedDune gate115/115GREEN. Exactfull-indexpatch6e08c4c6dd1d49b913bd6ce220f597e1f362b6849bbd4fecf79a6a5097c117ee verified; initial short-index-vs-full-index assertion failure preserved as formatting-only controller check, sourcebytesexact41db. Finalcomposition nowf293; c9..f293 onlydocs+approvedCALLtest, compiler/FEsrc/config/CLI unchanged. Remainingc9compiler gates allpass: roundtrip, corpusproperties,24generatedproperties,52O3,686O1+686O3 differential.

FinalPas full868 attempted cases has2failureassertions: FC01 map42024 violatesstrict42013, FC05 exactmap45695→45709 (laterfinite45696unreached). IsolatedAstraPas exactprotectedobservationproposal active, no refreshauthorized. Ada fullgatehas1REQUIREownerassertion failure typed-immutable-const:9; isolatedAstra source-ownerdiagnosis active, expectedowner preserved. Karda/CardaLog nowrunning sequentially on f293, followedby packages. MapdriverR3sourceindependently+supervisorcleared; bind/generate onlyafteractualsourceclosure settled. No broadqualificationorartifactacceptance yet.

Concrete final-gate census retained at /private/tmp/cabol-completion-20260908/final-gate-census-through-karda.json: shared19printedOUnit suites416attemptsGREEN; features18,phase6 18,roundtrip355,corpusproperties5GREEN; generated24/O3 52/differential686eachGREEN. Pas33suites868attempts2failedassertions; Ada42/707oneREQUIRE-ownerassertion; Karda44/875oneFC05JSONgoldenassertion (latertextunreached). Rawresultsandprintedcountlimits retained. ApprovedCALL scopedDune115/115GREEN atf293. Pas/Karda examplesGREEN; CardaLogactive. Rootnextnative afterCardaLog: preparedAda/Karda smallprobes, thenpackages. Pasold/currentnativeprobes0/0completed andslotreleased, exactsource-awareartifactanalysisactive. No tests/goldens normalized. Activeisolatedagents: map_driver_cleanup nowPas, map_driver_r2_review nowAda, headlessAstraKarda job71147/logkarda-final-map-observation-astra.log. Mainfinalsource remainsf293 (onlyCALLtest/docs fromc9); bridge /private/tmp/cabol-completion-20260908/final-f293bdd6f-source-interface-bridge.json confirms all273installedfiles andCLI byteidentity.
