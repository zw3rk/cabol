# Stage 0 red-contract work orders — 2026-09-18

**Superseded dispatch.** Do not run the Luna-author block below. P22, A45, and
K31 were authored and Astra-rejected. P23/P24, A46/A47, and K32 likewise.
P25 / A48 / K33 are cancelled. Live Stage 0 reds follow
[`FINITE-RED-PROTOCOL-2026-09-18.md`](./FINITE-RED-PROTOCOL-2026-09-18.md).
The package texts remain provenance for seams and forbidden oracles.

These are test-only packages. Production ACLs open only after a fresh Astra
review records `ACCEPT` for the exact commit.

Every Astra red review must prove all of the following:

1. each positive reaches the named real production seam;
2. each negative fails for its intended semantic reason;
3. every source claimed valid compiles and runs through its native toolchain;
4. no source-text inspection, inferred input, synthetic event, stale result,
   unsupported API, missing module, import failure or setup failure is counted;
5. the contract fails on its exact immutable base, with every leaf outcome and
   command retained;
6. focused semantic execution is independent of heavyweight qualification.

## Dispatch order — CANCELLED

Historical, do not execute:

1. PasCard P22-RED;
2. AdaBasic A45-RED;
3. Karda K31-RED.

Replacement: one PasCard finite-red **design** (measured leaf table) first.
Astra authors the test from that table. AdaBasic, Karda, and CardaLog wait.
CABOL has no new red-author package because R19 already has Astra acceptance.
Held tests stay unapplied.

## P22-RED — PasCard exact-set semantics

- Worktree: `/tmp/cabol-pascard-stage0-r22-luna`
- Branch: `family/pascard-stage0-r22-luna`
- Base: `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f`
- Red-author ACL: `Makefile` and new `tests/test_r22_red_contract.py` only.
- Production seam: real OCaml inventory producer, independent checker, native
  compiler/runtime and exact source-derived obligation-set comparison.

Required paired cases:

- ordinary tuple, option, record, case, guarded-case, constructor-tuple and
  alias destructuring with independently compiled external bindings;
- unresolved arrays and function arguments without erased origins;
- literal framing and exact OCaml bytes, including independently computed byte
  spans;
- `.mli` lexical scope, nested signatures, explicit wrapper views and module
  identity through every path component;
- Dune package/interface ownership disagreements from the R21 report;
- supported non-OCaml and valid nonrecursive controls.

The original R21 invalid `let external` and any corrected expectation applied
only after green are forbidden red evidence. Freeze compiler argv, exit,
stdout/stderr, producer set and checker set per case.

## A45-RED — AdaBasic evaluated resolution graph

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice45-luna`
- Branch: `family/adabasic-stage0-r7-slice45-luna`
- Base: `27adeb8011d55a650efa0af8d1fad9037595ea29`
- Red-author ACL: `Makefile` and new `fixtures/test_slice45.py` only.
- Production seam: existing `query_paths` API through the real resolver, native
  OCaml compile/run, fresh checker, consumer-flow result and zero obligations.

Required paired cases:

- compiler-valid ordinary `R.M` / `S.M` and nested `R.Box.M` / `S.Box.M`;
- graph snapshot before any consumer query;
- opposite and root/inner schedules with exact stable identities, allocations,
  application/callee edges and resolver evaluation counts;
- direct nested and parameter-selected callees, distinct callers/same capture,
  same caller/distinct capture, nearer frames, inner parameters, unit,
  anonymous and repeated slots;
- declaration/open/alias/include edges read by lookup, with read counters or
  equivalent behavioral perturbation;
- supported unresolved result and refused input, plus diagnostic-only handling
  of any compiler-invalid recursive cycle;
- explicit new-input refusal and no cross-input graph reuse;
- all live/nonflow polarities compile/run, check fresh and have zero obligations.

Missing `query_paths`, an absent output field or the invalid recursive specimen
cannot be an intended red. The base must fail because real queries complete or
change the graph and because lookup does not consume evaluated edges.

## K31-RED — Karda selected identity and dataflow

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r31-luna`
- Branch: `family/karda-stage0-r31-luna`
- Base: `a9e64aaec6a3171a07d260f82526c291637d54e4`
- Red-author ACL: `Makefile` and new `test_r31_red.py` only.
- Production seam: every real adapter at its manifest/path input, OCaml
  compile/link/execute, producer and independent-checker certificates, and
  physical Dune source/span reconstruction.

Required paired cases:

- all 39 retained adapter inputs with their exact forms reconstructed from
  authority, never inferred by adapter family;
- exact native/fake runner, assertion, suite, comparison and discard/value-flow
  controls, with adapter verdict separate from runtime result;
- direct and alias positives and the three separately compiled dependency
  controls;
- installed writer destination, bytes, ordered compiler argv, produced
  executable and checked execution, including parameter-shadowed negatives;
- complete namespace certificates for value, instance variable, type,
  constructor, label, class, class type, module and module type;
- ordinary and destructive type constraints, nested selected views and
  unrelated abstract/empty siblings;
- real Dune quoted/commented/multiline atoms, ordered argv, original byte spans
  and inherited/invalid contexts.

The red contract must not use candidate-byte equality, qualified-name bans,
callee spelling filters, regex/literal writer blacklists, inferred `forms`, or
old buggy outputs as its oracle.

## CardaLog split packages

All five worktrees start at production base
`ebaac734e3bf83a443432b1bf897b5fc077da13b`. The rejected monolithic
`0076a36` test is evidence only and must not be copied wholesale.

### C1-RED — trusted execution and replay

- Worktree: `/tmp/cabol-cardalog-stage0-c1-replay-red`
- Branch: `family/cardalog-stage0-c1-replay-red`
- Red-author ACL: `Makefile`, new `r7a30_c1_replay_red_tests.py`, and new
  `r7a30_c1_fixture.py` if a fixture module is necessary.
- Seam: `run_reproduction` → `validate_reproduction_evidence` → normal
  dispatcher and full in-process verifier.

Use independently pinned source, candidate and verifier repositories. Build
real scope/inventory/report/Dune/opening artifacts with both real OCaml walkers.
Require genuine historical `G1 G2 A1 I1 A2 I2`, exactly six fresh replays,
retained bytes/roots/build edges, both preflights before replay, full acceptance
and acceptance after scratch deletion. Mutate complete current documents and
actual returned results. Record launch and replay counts. Synthetic journal
events, dummy reports and callback-success substitutes are forbidden.

### C2-RED — deadline and tool environment

- Worktree: `/tmp/cabol-cardalog-stage0-c2-deadline-tool-red`
- Branch: `family/cardalog-stage0-c2-deadline-tool-red`
- Red-author ACL: `Makefile` and new `r7a30_c2_deadline_tool_red_tests.py`.
- Seam: `Deadline`, `run_dispatch`, `_run`, authentication, Git, compiler,
  analyzer, scanner and real child environments.

Prove one inherited absolute deadline across every operation, including empty,
expired, refreshed and final-callback cases. Authenticate all required tool
identities, runtime/compiler configuration and closure facts. Use real
`MAKEFILES`, `PATH`, Python startup/import, Git configuration and OCaml/findlib
attacks with marker/launch observations. Missing policy and unknown tools must
not fall back to ambient resolution.

### C3-RED — process ownership

- Worktree: `/tmp/cabol-cardalog-stage0-c3-process-red`
- Branch: `family/cardalog-stage0-c3-process-red`
- Red-author ACL: `Makefile` and new `r7a30_c3_process_red_tests.py`.
- Seam: shared process owner, `run_phase`, `run_bounded` and `_run`.

Use real ready children, detached/nested descendants, observed-then-scanner
error, early-exit inherited pipes, large streams and an unrelated sentinel.
Prove readiness, retained observed identities, bounded absence at return, no
late marker, caller/sentinel survival, handler restoration and exact nonzero
status/streams. Failed readiness and never-observed children are inconclusive,
not red positives.

### C4-RED — archive authentication

- Worktree: `/tmp/cabol-cardalog-stage0-c4-archive-red`
- Branch: `family/cardalog-stage0-c4-archive-red`
- Red-author ACL: `Makefile` and new `r7a30_c4_archive_red_tests.py`.
- Seam: authenticated Git archive/tree and `_safe_extract` before writes.

Use a pinned tree with selected/unselected files, directories and the approved
unrelated symlink. Cover duplicate names/destinations, normalized aliases,
traversal, overlaps, selected links, unselected special types/arbitrary links,
unknown regular files, changed bytes/modes, missing/extra entries, count/size/
total/path/deadline limits, plus the exact positive. Unsupported keyword errors
and pre-existing empty destination directories are not red evidence.

### C5-RED — Dune and package ownership

- Worktree: `/tmp/cabol-cardalog-stage0-c5-dune-package-red`
- Branch: `family/cardalog-stage0-c5-dune-package-red`
- Red-author ACL: `Makefile` and new `r7a30_c5_dune_package_red_tests.py`.
- Seam: authenticated producer, `reconstruct_dune_certificate`, independent
  comparison and bounded `dune describe rules --root ... --no-config
  --cache=disabled -j 1` without a build.

Freeze the full package table, physical/include ownership, duplicate and
repeated includes, corrected UTF-8 byte slices, dependencies, ordered sets,
templates and every retained context mutation. Copy and generator replacements
must actually execute outside trusted recording and leave markers; hand-built
dictionary inequality is not evidence.

## Acceptance and handoff

Each red author must finish with a clean worktree, an exact red commit, a case
registry, exact commands/outcomes and no production diff. The Astra reviewer
commits a controller-only report. On rejection, the test author corrects only
the red contract and obtains another fresh review. On acceptance, the
controller creates a new production worktree from the accepted red tip and
issues a narrow Luna implementation order. The green candidate receives a
different fresh Astra review.

