REJECT. R7a29 adds a live-session API, but its acceptance path does not implement
the approved execution contract. Genuine witnessed commands can support changed
archive, inventory, provenance and report claims. The helper returns a complete
result with no replay events. The normal dispatcher skips the complete foundation
verifier. Process cleanup, deadline, archive and package controls also fail.
Do not integrate or grant a production qualification lease.

Immutable candidate: `/tmp/cabol-cardalog-stage0-r7a29-luna`, branch
`family/cardalog-stage0-r7a29-luna`, HEAD
`ebaac734e3bf83a443432b1bf897b5fc077da13b`, base
`02ba1af27bffe8670e7db3f23d999b0af2646c75`. Reviewed history:

```text
6dcdbb61e828ac1d374dd1d366d711e56a392b8c test(cardalog): add Stage 0 R7a29 execution controls
d097b5d28d420c05c1d4cc8e78340a664639ed88 test(cardalog): pin R7a29 tool policy identities
59c0084431f728ac1bb18f871c98b52541c2c3ba feat(cardalog): add trusted evidence and shared process runtime
3675aad101023e05cd9df03548d3ef526638cf66 feat(cardalog): wire live session reproduction and validation
ebaac734e3bf83a443432b1bf897b5fc077da13b feat(cardalog): derive per-package Dune ownership graph
```

Authority: applicable global/project rules, the locked five-language migration
goal and Phase 8 authority, the R7a27/R7a28 review record, and the controlling
[R7a29 execution decision](../cardalog-stage0-r7a29-execution-design-astra-2026-09-18/DECISION.md).
No applicable `CONTEXT.md` was found on the candidate or report paths. The
physical source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`.
The accepted live-session/portable-cleanup boundary remains unchanged. This
review authorizes no language change, shared C–F milestone, R7b/R7c, Stage 0
closure, held test correction, artifact refresh or production qualification.

Evidence is retained in `/tmp/cardalog-r7a29-astra-review` (`$E`). All execution
used reviewer-owned copies or tiny separately pinned Git fixtures. Candidate
files were read only. Drivers and raw failed observations remain available;
an observation driver's zero exit means it recorded results, not that all
observed acceptances were correct.

**1. P1 — the new complete result does not establish its claims.**

`validate_foundation.py:403–472` checks the six projections against the supplied
session and hashes the current compare files. It does not authenticate current
candidate/source provenance, enforce the approved command plans, check the
mandatory binary openings, connect the top-level maps/digests to the events,
or run the required replays. It copies supplied provenance into `Preflight`,
uses an archive hash and an inventory hash as its two extraction expectations,
and returns `VerifiedReproduction(..., replay_events=(), complete=True)`.
Its six comparisons say only `exact-observation`.

The independent live control uses actual authorized Make, actual Git archive,
actual extraction and the existing OCaml analyzer on a one-file source. It
authenticates all 21 listed candidate inputs against a separate tiny pinned
candidate. Neither authentication nor validation is mocked. The reviewer
explicitly selects the tiny source/candidate pins and fixture module roots;
this is not a production authority or a claim that entry-root normalization is
complete. Setup takes 3.365 seconds, records 154 subprocess launches including
Git authentication/scanners, and supplies six actual journal events. Each
helper call retains a 120-second caller budget. Setup launches are separate
from the following validation counters.

| Complete R7a29 helper control | Result | Validation launches / replay events |
|---|---|---:|
| Genuine six witnessed events | Accept | 0 / 0 |
| Same projection without its live session | Refuse `unwitnessed-history` | 0 / 0 |
| Nonexistent candidate and authority repository arguments | **Accept** | 0 / 0 |
| Replace top-level archive hash with 64 `a` characters | **Accept** | 0 / 0 |
| Replace top-level inventory hash with 64 `b` characters | **Accept** | 0 / 0 |
| Replace provenance with `{}` or unrelated garbage | **Accept** | 0 / 0 |
| Change the report after execution and recompute both top-level generation maps | **Accept** | 0 / 0 |
| Set analyzer opening to null and recompute both current-file maps | **Accept** | 0 / 0 |
| Delete historical scratch roots; retain original exact projections | Accept | 0 / 0 |

The changed-report control does not change the witnessed generation output
maps. Acceptance therefore compares the current file to the caller's changed
map while leaving the contradictory observed outputs unconsumed.

The 102-case live matrix independently changes every field of each receipt.
Most changed fields refuse before any validation launch. However, all six
`exit: 0` fields can become `exit: false`, and G2's `ordinal: 1` can become
`ordinal: true`, while still accepting. `validate_receipt_projection` uses
ordinary Python equality; it does not enforce exact numeric types. The JSON
entry points still use ordinary `json.load`, without duplicate-key or
nonfinite-number rejection. The new duplicate-key test tests an inline lambda
in the test itself, not either production loader.

The genuine setup retains **zero roots and zero byte objects** in the session.
`_run` discards the runtime cleanup result and termination reason before
recording its receipt. `_clean_generation` and `_archive_inventory` append
hash dictionaries. They do not record materialization, compilation, extraction,
retained stream/output bytes, device/inode roots, or witnessed analyzer-build
edges. Inventory executes `ROOT/build/analyzer`, not the binary retained from a
witnessed generation. Missing analyzer evidence bypasses `_run`'s opening check.
Generation still authenticates working files and subsequently copies mutable
`ROOT` files with `shutil.copy2`; it does not materialize retained Git bytes.

`ExecutionSession.append`, `JournalEvent`, `Preflight` and
`VerifiedReproduction` names do not supply these absent observations. No
`accept_foundation` implementation exists. In addition, the old R7a28 branch
of `validate_reproduction_evidence` remains reachable without a session and
retains its fresh-replay treatment of detached receipts. This is a source-level
finding; this review did not rerun the full old-schema copy-history driver.
The new-schema refusal is real, but does not establish removal of the forbidden
fallback or complete genuine/copy/replacement controls.

Evidence: `$E/live-evidence.py`, `live-setup.json`, `live-results.json`,
`live-document.json`. The candidate's event count remains six after all helper
checks. No fresh execution can be inferred from the returned `complete` flag.

**2. P1 — normal entry drops full verification and does not select verifier authority.**

`test_foundation.py:365–418` runs reproduction, calls only
`validate_reproduction_evidence`, ignores that function's returned value, then
sets `phases = PHASES[1:]`. The omitted first phase is the complete
`validate_foundation.py` check. That check contains source/tree reconstruction,
report/count/site/binder checks, independent inventory comparison, binary
openings, and Dune certificate comparison. The dispatcher has no equivalent
in-process call and no final acceptance check. Remaining mutation and TDD
phases are not a replacement for checking the unmutated complete artifact.

The default context also sets both `source_commit` and `verifier_commit` to
the **candidate** commit. `verifier_input_manifest` is the literal
`scope.json`; `toolchain_policy` is the literal policy filename. No independent
verifier commit/manifest or parent-owned context pipe is authenticated.
`run_entry` is an unused generic command wrapper, not the specified selected
verifier watchdog/worker entry.

`make check` now has one dispatcher recipe and no generating prerequisites;
this part is repaired. Real tiny Make entry probes confirm an exit-7 Python
dispatcher fails Make with exit 2; exit zero returns zero. Dry runs confirm
that `analyze`, `evidence`, `reproduce`, `test`, `mutate` and `verify` still
use their old separate recipes, rather than the required common dispatcher.
No parse-time Git/default commit inference remains.

Two tiny normal-dispatch attempts retained real reproduction and authentication
and replaced only the phase command seam with safe probes. Both stopped early
with scanner errors (2.538 and 3.053 seconds); they did not reach the phase
selection assertion. They are **not** reported as successful end-to-end bypass
executions. The omitted complete verifier is established by the explicit branch
and call graph above. Both attempts separately record the wrong context pins.

`validate_foundation.main` still loads detached receipt JSON and passes no
session. A current R7a29 receipt necessarily refuses there. That refusal is
correct for detached history; a retained normal `verify` route must instead
create the approved current session and run full in-process acceptance. The
following `.get('verified_receipts', [])` expects the old dictionary API. It is
also incompatible with `VerifiedReproduction`, but is not reached after the
current detached-history refusal; this review does not claim an observed
dataclass `.get` crash. Do not fix this by accepting detached history.

Evidence: `$E/make-entry-probes.json`, `dispatch-real.json`,
`dispatch-real-repeat.json`, and the immutable Make/dispatcher/verifier sources.

**3. P1 — deadlines and the tool policy do not govern the full entry.**

The new finite parser accepts ordinary inherited decimal strings and rejects
the tested NaN, infinities, booleans, expired and malformed values. Direct
invalid helper entries launch nothing. Those are useful repairs. Remaining
independent controls establish:

- `Deadline.start('', default_seconds=5)` silently supplies a new deadline;
  `run_dispatch((), deadline='')` succeeds. The decision requires an explicitly
  empty value to refuse. The new test omits `default_seconds`, so it misses
  normal entry's behavior.
- An inherited deadline 0.05 seconds away can be replaced by an explicit larger
  `run_entry` deadline. A real 0.15-second child completes successfully.
- A final verifier callback sleeping beyond its 0.05-second deadline still
  returns dispatcher status zero. The reproduction-callback branch has the
  same missing final deadline check. These are controlled pauses at the real
  callback boundary, not production performance measurements.
- `_run` without an inherited deadline passes no aggregate `Deadline` to the
  runtime. Cleanup uses a fresh 0.1-second wait and 0.05-second drain; even with
  a deadline, its wait fallback adds 0.05 seconds. `run_phase` supplies a new
  phase deadline rather than retaining the same absolute transport value.
- `artifact_evidence.main` reads inputs before initializing any deadline and
  invokes authentication with `deadline=None`. The unchanged `freeze_scope.py`
  and `run_inventory.py` retain unbounded Git/analyzer calls; inventory also
  performs I/O at import. Later `validate_foundation.main` Git/compiler/inventory
  calls, support Git/Dune calls, file hashing, extraction, comparison and writes
  remain outside complete deadline supervision.

The policy records bootstrap hashes, but lacks byte lengths, compiler-library
and Nix closure identities, and separate exact invocation/resolution entries.
`load_toolchain_policy` does not require the exact tool set. `_tool_identity`
falls back to ambient `PATH` when the policy file or a tool entry is missing.
The missing-policy and unknown-tool controls both return ambient executable
hashes. Policy lookup applies only to a small set of bare argv names; ordinary
Git authentication, Python/OCaml descendants and the scanner are not governed
by it. The runtime builds the child environment from all of `os.environ`;
the policy's environment list is unused.

An actual authorized Make command consumes an ambient `MAKEFILES` file which
writes a marker; `_run` accepts. A replacement Make on `PATH` correctly refuses
before its marker executes. A separate substituted-scanner control was stopped
before its marker by a scanner error and is recorded as not reached, not as an
executed replacement success. Source still calls bare `ps` without policy
selection. These observations do not qualify the remaining tool/loader/import
environment matrix.

Evidence: `$E/entry-archive-results.json`, `tool-replacement-results.json`, and
the corresponding driver sources. No custom cryptography was introduced.

**4. P1 — process ownership still leaks descendants and loses status semantics.**

The immediate first source-line exception after real `Popen` now kills and
reaps the observed leader, restores control, and leaves no delayed marker.
The new owner also retains a union of observed PIDs, instead of replacing the
set with later empty scans. These repairs do not establish complete cleanup.

The default scanner follows one current PPID tree. It does not use the
transported lineage token, so a detached child which reparents before a
successful scan can disappear from that tree. Scanner failures retain a failed
verdict but can leave that child alive. Independent real ready-child controls
record scanner-error returns with live detached children and later forbidden
markers. The unrelated sentinel survives every case. The retained R7a17 gate
also observes a forbidden nested-child marker, and R7a21 observes its forbidden
early-exit inherited-pipe marker on both complete gate runs.

One independent normal-ready case reaches readiness only after the helper
returns; its PID was therefore absent at the immediate return sample, but its
later marker is recorded. The attempted observed-then-error control never
obtains an initial successful observation under the real scanner, so it is not
claimed as a test of that specific pair. The inherited-pipe independent control
does not reach child readiness and is not counted as a valid positive.
These qualifications preserve the failed evidence rather than substituting an
easier scanner or extending the frozen budget.

Real `ps` sampling is limited to a fixed 0.05 seconds, with no remaining-budget
cap inside `_default_scan`. The host later reports load averages
13.88/15.43/11.72; one `/bin/ps` sample takes 38 milliseconds. Scanner-sensitive
pass/fail variation is retained as timing uncertainty, not assigned an invented
root cause. Cleanup returning failure while a ready child writes its marker
still fails the approved portable scope. No timing run qualifies cleanup.

Other source-level gaps remain: process identities are only `pid:N`; they are
not revalidated before signals; malformed scanner lines are silently skipped;
scanner cleanup does not cover every exception; cleanup scans again before
signalling known descendants after an error; there is no final bounded absence
loop for observed descendants. The legacy cleanup implementations remain in
the files alongside the new adapters.

`ProcessOwner` raises on any nonzero command instead of returning an owned
result with its exact exit/streams. Real shell commands exit 7 with complete
cleanup and produce `RuntimeError(...nonzero...)`. `run_phase` maps that error
to 124; `r7a4_attacks.run_bounded` maps every such error to exit 124,
`timed_out=True`, empty stdout and an error string. This changes the retained
phase/attack result API and loses the command's original captured streams.

Evidence: `$E/runtime-results.json`, `nonzero-status.json`, focused/retry logs.
Tests use bounded, owned children only. No unrelated user process was signalled.

**5. P1 — extraction accepts malformed or unauthenticated archive structure.**

`reproduce_foundation._safe_extract` is safer than unchecked `extractall`: it
materializes only requested regular files and rejects selected links and
explicit parent traversal. However, its dictionary comprehension silently
collapses duplicate names. A duplicate selected destination with bytes `one`
then `two` succeeds and supplies `two`. `PurePosixPath` removes dot/empty
components before the checks, so `src/./a.ml` and `src//a.ml` both succeed.
Unselected FIFOs, arbitrary symlinks and unrecognized regular entries also
succeed; they are not authenticated against the pinned Git tree.

The approved exception for a known, unrelated pinned Git symlink does not
authorize arbitrary unselected member types. The extractor accepts no tree
manifest at all and performs no bounded/chunked archive work. It cannot enforce
the decision's authenticated-other-entry contract. All these controls use
in-memory tar bytes and scratch destinations; no candidate bytes or external
path were overwritten. Evidence: `$E/entry-archive-results.json`.

**6. P1 — package graphs remain incomplete, and new graph spans disagree.**

The synthetic `support_bytes` branch and global attachment Boolean are removed.
Real producer/checker paths now correctly distinguish an unattached package,
an attached private/public library, a second unattached package, an allowed
empty second package, an undefined library package and rules that associate
without installing. Rule package association correctly requires Dune 3.8.

The graph functions (`support_manifest.py:516`, `dune_checker.py:1458`) still
consume only `dune`, `src/dune`, `test/dune` and `dune-project`. They omit
physical scope Dune files such as `src/cardalog/dune` and do not expand package
attachment occurrences through includes/effective directories. Public executable
inference and `public_names` vectors are incomplete. A package-only private
executable is silently ignored instead of refused. Metadata decoding still
rejects explicitly approved legal empty values.

The following results use actual authenticated producer sidecars, independent
reconstruction and certificate comparison. The oracle is Dune 3.18.2
`describe rules --root <tiny-root> --no-config --cache=disabled -j 1`, with a
ten-second limit per invocation; no Dune build runs.

| Configuration | Certificate | Dune |
|---|---|---|
| Public executable, sole package, no explicit package | **Refuse** | Accept |
| Public executable with explicit package | Accept | Accept |
| Private executable with package, package allows empty | **Accept** | Refuse useless package field |
| Public executable with two possible packages, both allow empty | **Accept** | Refuse ambiguity |
| Public `executables`, matched names/public-names, explicit package | **Refuse** | Accept |
| All-`-` public names with nonempty package requirement | Refuse | Refuse |
| Quoted empty synopsis | **Refuse** | Accept |
| Quoted empty description | **Refuse** | Accept |
| `(tags ())` | **Refuse** | Accept |
| Present-empty synopsis or tags field | Refuse | Refuse |
| Included installed library also present at its physical Dune path | **Accept** | Refuse duplicate library |

Initial executable fixtures used `(modules)` and were independently rejected
by Dune for omitting their main module. Those initial results are retained but
do not prove executable legal-neighbor behavior. Corrected reviewer-owned
fixtures use real trivial `.ml` files and omit the invalid modules restriction;
the table uses those corrected executable results.

The producer graph uses character offsets returned by `_sexps`; the checker
graph uses byte offsets. With a UTF-8 comment before a package/library, the
producer reports attachment span `[4,52]` and the checker `[5,53]`. A legal
actual-path fixture with `(lang dune 3.0)` first, followed by the UTF-8 comment,
passes Dune and producer construction but fails certificate comparison at
`dune_context`. An initial fixture with a comment before the required first
language line is correctly rejected by both Dune and the audit; it is retained
and is not used as the legal-neighbor evidence.

The new graph's `[path,start,end]` identities also omit include occurrence
chains/effective directories. Prior include-effect expansion remains in the
code, but it does not repair package graph occurrence identity. Existing
non-package grammar/context tests remain unchanged; the focused results below
are not a new complete fourteen-mutation or full source-matrix qualification.

Evidence: `$E/package-results.json`, `package-exec-results.json`,
`package-utf8-graph.json`, `package-utf8-corrected-results.json`, and their
retained sources/CLI roots. Legal out-of-subset forms are not newly approved.

**7. Red history and retained gates do not support the worker's all-green claim.**

All thirteen new leaves were invoked separately at `6dcdbb6`, `d097b5d`, and
the immutable candidate copy. All thirteen pass at the candidate. All thirteen
red/control invocations instead stop at import with
`ModuleNotFoundError: No module named 'foundation_runtime'`. None reaches its
intended regression assertion. This is expressly excluded as red evidence by
the controlling decision. The tests stay unchanged after their red commit,
but they do not freeze the required real behavior matrix. The session tests
append synthetic events and use a supplied callback; they do not test complete
normal entry, real copy history, actual package reconstruction, mandatory
openings or full result consumption.

The following commands ran serially in `$E/focused-copy`, each retaining its
recipe bound and a 260-second outer subprocess bound:

```text
make --no-print-directory -j1 r7a29-focused
make --no-print-directory -j1 r7a25-focused
make --no-print-directory -j1 r7a26-focused
make --no-print-directory -j1 r7a27-focused
make --no-print-directory -j1 r7a28-focused
make --no-print-directory -j1 r7a5-focused
make --no-print-directory -j1 r7a7-focused
make --no-print-directory -j1 r7a8-focused
make --no-print-directory -j1 r7a10-focused
make --no-print-directory -j1 r7a11-focused
make --no-print-directory -j1 r7a12-focused
make --no-print-directory -j1 r7a13-focused
make --no-print-directory -j1 r7a15-focused
make --no-print-directory -j1 r7a16-focused
make --no-print-directory -j1 r7a17-focused
make --no-print-directory -j1 r7a18-focused
make --no-print-directory -j1 r7a19-focused
make --no-print-directory -j1 r7a20-focused
make --no-print-directory -j1 r7a21-focused
make --no-print-directory -j1 r7a23-focused
make --no-print-directory -j1 r7a24-focused
python3 -B test_r7a4_instrumentation.py
python3 -B tdd_red_tests.py
```

Sixteen exit zero. Seven fail:

| Gate | Initial result |
|---|---|
| R7a26 | Six-command positive, cleanup-incomplete at command 6 |
| R7a17 | Nested detached child writes forbidden marker |
| R7a18 | Retained timeout diagnostic assertion no longer matches adapter error |
| R7a19 | Original two-second million-byte stream control returns failure |
| R7a20 | Retained explicit old Make prerequisite assertion fails |
| R7a21 | Early-exit inherited-pipe child writes forbidden marker |
| R7a23 | Historical fixture commit lacks newly required `foundation_runtime.py` |

Three isolated repetitions of the exact R7a26 positive fail with scanner errors;
one subsequent full R7a26 target passes. R7a17, R7a19 and R7a21 full retries
still fail, with their exact failure paths retained. Treat timing variation as
unqualified, not as a stable elapsed-time claim or an erased initial failure.
R7a20's obsolete exact-text expectation and R7a23's historical fixture need
explicit correction review. Restoring a comment containing the old Make string
or dropping new authenticated dependencies is not an acceptable remedy.

Top-level commands (all bounded drivers exit zero):

```text
timeout --kill-after=5s 1500 python3 -B $E/focused-driver.py
timeout --kill-after=5s 180 python3 -B $E/live-evidence.py
timeout --kill-after=5s 40 python3 -B $E/runtime-controls.py
timeout --kill-after=5s 40 python3 -B $E/entry-archive-controls.py
timeout --kill-after=5s 240 python3 -B $E/package-controls.py
timeout --kill-after=5s 100 python3 -B $E/package-exec-controls.py
timeout --kill-after=5s 30 python3 -B $E/package-utf8-controls.py
timeout --kill-after=5s 30 python3 -B $E/package-utf8-corrected-controls.py
timeout --kill-after=5s 150 python3 -B $E/dispatch-real.py
timeout --kill-after=5s 150 python3 -B $E/dispatch-real-repeat.py
timeout --kill-after=5s 180 python3 -B $E/red-and-retries.py
timeout --kill-after=5s 30 python3 -B $E/make-entry-probes.py
timeout --kill-after=5s 15 python3 -B $E/tool-replacement-controls.py
```

`git diff --check 02ba1af27bffe8670e7db3f23d999b0af2646c75..HEAD` exits zero.
No heavyweight/full mutation/corpus/integration gate, production generation,
push or deployment runs. Tiny OCaml walker compilation occurs only in existing
focused targets. Held R7a6, R7a9, R7a14, harness-budget and R7a22 tests are not
run or changed. Existing source, scope, tests and historical artifacts remain
unchanged across the candidate range.

**8. Exact bounded successor: R7a30 execution acceptance and package closure.**

Preserve this candidate and all earlier partials. Create one new task worktree
from exact `ebaac734e3bf83a443432b1bf897b5fc077da13b`; do not repair the immutable
candidate. Use the locked goal's Luna implementation lane and fresh independent
Astra review. No heavyweight lease or artifact refresh is implied.

The implementation ACL is exactly the following relative paths:

```text
Makefile
reproduce_foundation.py
test_foundation.py
validate_foundation.py
artifact_evidence.py
support_manifest.py
dune_checker.py
freeze_scope.py
run_inventory.py
r7a4_attacks.py
foundation_runtime.py
execution_evidence.py
foundation_toolchain.json
r7a30_red_tests.py              (new)
```

Keep `r7a29_red_tests.py`, all prior tests, held tests, source, scope, generated
outputs, historical receipts/seals/reports, controller ledger/goal/plan, shared
checker and frontend packages read only. `r7a4_attacks.py` changes remain
limited to runner/deadline/result plumbing; preserve every mutation and semantic
expectation. `freeze_scope.py`/`run_inventory.py` changes remain limited to
early entry, authorized tools, bounded I/O and deadline transport. No census or
inventory algorithm change is authorized.

Freeze runnable behavior controls first, without importing a nonexistent new
module as the red oracle. The bounded work order is:

1. Implement the accepted decision's supervisor/worker and independently pinned
   verifier context. Route every normal Make entry through it. Retain the full
   in-process foundation verifier and explicit final acceptance. Refuse every
   detached historical schema without upgrading it through fresh execution.
2. Record authenticated retained input/output/stream bytes, roots, materialization,
   compilation and extraction edges. Complete both sides of preflight before
   any replay. Run exactly six fresh replay events and require their links and
   comparisons at acceptance. Reject top-level/receipt numeric-type mutations,
   altered current reports/openings, garbage provenance and invented roots.
   Restore real fixed-generator/copy/replacement controls with matching bytes.
3. Enforce the complete selected tool/closure policy and environment allowlist;
   remove ambient fallback. Retain one minimum absolute deadline through entry,
   commands, scanners, I/O, cleanup and acceptance. Preserve original status and
   stream APIs. Run the exact ready-child/observed-scanner/post-Popen/nested/
   million-byte controls with their original budgets and unrelated sentinels.
4. Authenticate archive structure and every entry against the pinned tree,
   reject raw-path aliases/duplicates/unsafe types before writing, and retain
   extraction manifests/roots. Implement both package graphs over the complete
   approved physical/governing/include closure, actual package semantics,
   UTF-8 byte spans and include occurrence/effective-directory identities.
5. Run all non-held focused gates serially, retain initial failures/retries,
   and request review of a new immutable candidate. Do not claim the old
   full matrix is covered by the thirteen new synthetic controls.

R7a20 and R7a23 require separately approved, exact test/fixture corrections
before their expectations can change. Prepare concrete proposals which retain
their ordering/authenticated-materialization intent. The existing held approvals
remain separate. Do not silently expand this ACL to edit those tests, omit them,
fabricate old recipe text, remove runtime dependencies, or restore unsigned
history compatibility to make them green. Escalate any need for stronger OS
containment, a trusted historical witness store, new grammar narrowing, or an
additional source/API/artifact change.

**9. Preservation and commit.**

All 294 candidate file hashes match preflight, with no added/missing files and
no candidate Git dirt. Exact base ancestry, branch and five-commit history are
verified. The twelve changed/new files are within the R7a29 ACL; `freeze_scope.py`
and `run_inventory.py` are unchanged. Commit messages use the configured identity
and contain no attribution trailers.

Controller pre-review HEAD was
`2738cec2e92b00e19b71551992c3e2e1f54a4973`. The protected migration ledger hash
remains `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
The untracked corpus goal and plan retain hashes
`3c3d39c1e7a68a06379724448702465e1c0df153455bf28d29eb64014cc1a169` and
`db1f7131522e5bed506d6d5d9f50784423cb6b16b917fd47d5142bb83d84eb51`.
Evidence: `$E/preflight.json`, `integrity.json`, `focused.json`,
`red-and-retries.json`. Commit only this report with `git commit --only`.
