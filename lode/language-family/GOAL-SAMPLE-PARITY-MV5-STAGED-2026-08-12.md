# /goal — M-V5 staged sample-parity qualification and real 16/16 completion

> **Outcome, updated 2026-08-12:** M-V5A stopped **DEFERRED after 2/2
> rejected Luna attempts**. No schema-v3 product code was accepted. M-V5B-E
> and all downstream sample lanes were not started because A did not pass.
> The accepted boundary remains schema v2, 0 `example`, 16 `test-only`, 0
> `absent`, completeness RED. See the
> [M-V5A dossier](../critical-review/sample-parity-mv5a-2026-08-12/README.md).
> This goal's M-V5A authorization is consumed; it grants no third attempt.

Continue four-language sample parity on `audit/2026-06-17-findings` from the
current controller HEAD. Read `AGENTS.md`, `CLAUDE.md`, the complete parity
goal/work orders, the live parity JSON/report/checker, and every file under
`lode/critical-review/sample-parity-mv3-2026-08-12/` and
`lode/critical-review/sample-parity-mv4-2026-08-12/` before planning,
dispatching, or editing.

M-V4 is honestly DEFERRED after 3/3 rejected Luna attempts. No M-V4 candidate
code was accepted. Do not copy, cherry-pick, repair, or use those candidates as
an implementation base. Read them only as forensic evidence. This goal grants
new authority for a materially different, staged M-V5 architecture.

The accepted boundary at goal start is exactly 0 public `example`, 16
`test-only`, 0 absent; completeness is RED. Equal coverage is not falsified.
The final target is 16/16 public examples: FC01, FC03, FC05, and one native
showcase for each of PasCard, AdaBasic, CardaLog, and Karda, with equal
acceptance strength rather than identical syntax, UPLC bytes, costs, or native
inputs. Never promote a cell without complete live evidence.

Never push or deploy. Do not touch Blaster, weaken tests or caps, erase
unrelated dirt, retcon historical captures, or add attribution trailers.
Preserve all external reviews verbatim with hashes and byte counts. Use hard
timeouts and TDD. Dispatcher exit 0 is not acceptance.

## Management, models, and fresh budgets

Use one reviewing middle-manager subagent per lane. Each manager records BASE,
creates a fresh isolated worktree, freezes an exact ACL and work order,
dispatches the required implementation worker, reads the complete response,
metadata, stderr and diff, runs independent positive and negative gates, gets a
fresh cleared-context Sol xhigh review, and reports only reviewed commits.

For parity infrastructure, controller integration, evidence, and non-FE work,
use `gpt-5.6-luna` as the implementation workhorse:

```text
PATH="/etc/profiles/per-user/$USER/bin:$PATH"
KICKBACKS_TMUX=1
timeout 2400 .../dispatch-codex.sh --model gpt-5.6-luna \
  --mode impl --effort high --cwd <worktree> --prompt-file <work-order>
```

For edits under `src|test|examples/{pascard,adabasic,karda,cardalog}`, obey the
repository language-family law: a lane manager must use the `glm-lane` process
and dispatch GLM in the matching isolated FE worktree. The controller and Luna
must not implement FE code in the controller cwd. Luna may implement
controller-side harness, substrate, evidence, and integration work.

Fresh numeric authorization:

- M-V5A schema/digest core: 2 Luna attempts;
- M-V5B receipt vertical slice: 2 Luna attempts;
- M-V5C supervisor/filesystem qualification: 3 Luna attempts;
- M-V5D exact synthetic matrix and runner integration: 2 Luna attempts;
- M-V5E default-manifest migration/infrastructure integration: 2 Luna attempts;
- S-02B.1-R5 substrate: 3 Luna attempts;
- AdaBasic, PasCard, CardaLog, Karda native FE lanes: 2 GLM attempts each;
- L-C3D: 2 attempts; K2C: 3 attempts;
- common FC01/03/05 lane: 2 GLM attempts per language;
- final controller promotion/integration repairs: 2 Luna attempts.

One attempt is one dispatch of at most 2,400 seconds. Retry only after a
diagnosed defect and materially changed work order. Tests/builds are at most
1,200 seconds, real PluC at most 600 seconds, and AdaBasic/PasCard child
processes at most 5 seconds with 1 MiB per stream. There is no whole-goal wall
or token cap. Continue across turns until PASS or a reviewed architectural
stop. If a stage exhausts its budget, preserve evidence and stop it DEFERRED;
continue only independently actionable lanes.

## Expanded M-V5 infrastructure ACL

The manager freezes a subset per stage from this authorized superset:

- `test/family/language_sample_parity.json`
- `scripts/test/family/check_language_sample_parity.py`
- `scripts/test/family/test_language_sample_parity.sh`
- `scripts/test/family/sample_parity_schema.py` (new)
- `scripts/test/family/sample_parity_receipt.py` (new)
- `scripts/test/family/sample_parity_supervisor.py` (new)
- `scripts/test/family/sample_parity_runner.py` (new)
- `test/family/sample_parity_fixture_tool.py` (new)
- `test/family/test_sample_parity_schema.py` (new)
- `test/family/test_sample_parity_receipt.py` (new)
- `test/family/test_sample_parity_supervisor.py` (new)
- `test/family/test_sample_parity_runner.py` (new)
- `lode/language-family/SAMPLE-CONTRACT-PARITY.md`
- `Makefile` only if a reviewed stage needs additive self-documenting targets.

Prefer small modules. Do not build another monolithic checker. Only managers
may add stage dossiers under `lode/critical-review/`.

## M-V5A — schema and authority core only

Keep the accepted schema-v2/default validation and its tests intact. Add a
generic v3 core without subprocesses, fixture flags, private bypasses, or a
repository count policy. Separate:

```text
validate_manifest_v3_generic(manifest, root) -> validated plan
assert_current_repository_boundary(plan, 0, 16, 0)
```

The generic validator must accept a structurally valid 0..16-example plan. The
default boundary assertion alone preserves current 0/16 truth. Do not migrate
the default manifest in this stage.

Use exact-key tagged types for file, arguments, Unit, measured/Uncosted cost,
and observed/Unavailable Flat facts. Unit identity includes its group and
source; identical `--input-unit` tokens in separate source groups are valid.
Unit has no opposite-binding trial.

Freeze checker-owned route-profile IDs from verified real CLI code and reviewed
future work orders. Each profile owns the exact executable, ordered tokens,
placeholder positions, version, and natural sidecars. Do not use a token
whitelist or invented uniform `--compact --map` interface. If an intended route
does not yet exist, label it planned and do not let normal audit execute it
until its FE lane lands.

Group authority binds group ID, exact source membership/bytes, compile profile,
natural output roles, map, fingerprint, cost/Flat policy, and determinism.
Vector authority binds vector ID, group ID/digest, typed input, runtime profile,
expected exit/outcome/diagnostic, and cost. Executed trial identity additionally
binds the actual substituted input. FC `(cell, vector-id)` file facts must be
identical across all four languages and every sample, not only `samples[0]`.

PASS requires individually executable positive and structural-negative tests
for every law, all accepted v2 tests unchanged and green, generic v3 fixtures
accepted without a bypass, current 0/16 asserted separately, and Sol xhigh
PASS. No process or live-evidence claim is allowed in M-V5A.

## M-V5B — public receipt vertical slice

Build one strict raw-byte receipt producer/parser slice. The production runner
accepts a command-resolver dependency. Normal audit uses only a
`RepoToolResolver` that resolves the real repository CLI. Tests explicitly pass
a `FixtureToolResolver`; production code must never create a fake `dune`, alter
`PATH`, infer outcomes from filenames, or silently select a synthetic tool.

Raw stdout is exactly one newline-terminated canonical UTF-8 JSON object. It
contains group/vector/trial IDs, all authority and executed-binding digests,
source and exact executed input, rendered route/version/argv, every available
artifact and map identity, fingerprint, cost/Uncosted, independent raw/
validated/double-CBOR Flat facts, outcome, and diagnostic. The parser compares
all fields to validated authority. It cannot manufacture an envelope afterward.

Each receipt mutation is emitted by a distinct fresh fixture child and rejected
by the production raw-byte parser for the intended reason: every field,
missing/extra/duplicate key, malformed, truncated, noncanonical, wrong UTF-8,
non-Unit Success, Unsupported, and exits 1/3/137. Record PID, exact raw bytes,
exit class, expected rejection class, and reached branch. In-process dict
mutation or a generic exit cannot count.

Synthetic cost is typed Uncosted and Flat facts are independently typed
Unavailable unless the fixture really emits and binds the relevant raw tool or
sidecar evidence. PASS requires one fresh process per required fault, exact
evidence cardinality, no global cache, retained A/v2 gates, and Sol xhigh PASS.

## M-V5C — supervisor and filesystem qualification

Implement one main-thread selector supervisor used for all later build,
inventory, invalid-source, serial, and parallel work. The signal handler only
sets state and writes a registered/drained self-pipe. Worker threads may submit
work but never wait, signal, unregister, or clean children.

On every completion/failure path: TERM every registered PGID; wait a bounded
group-based grace period; KILL every still-live PGID even when its root exited;
reap direct children; prove group disappearance. Cleanup failure remains
registered and dominates all other outcomes. `setsid` escapees are explicitly
outside this goal.

Use immutable structured process results with PID/PGID, timing, separate stdout
and stderr bytes, per-stream and combined cap crossings, exit/signal class,
TERM/KILL/reap actions, and independently checked final liveness.

Create real, distinct tests for timeout, child signal, one-stream cap, split
combined cap, root-exit live descendant, forced cleanup failure with retained
registry, signal during two active workers, serial divergence, parallel
divergence, and exception cleanup. Create actual filesystem objects for
absolute/escaping/pre-existing output, symlink, broken symlink, hardlink,
same-inode alias, output-role alias, unexpected regular file, directory, FIFO,
and socket. Inventory uses `lstat`, requires regular single-link distinct
outputs, and checks the exact complete entry set. Verify liveness outside the
supervisor after every negative. PASS requires each named branch and object
type to be reached, no generic substitute, no surviving process, and Sol xhigh
PASS.

## M-V5D — exact synthetic 16/16 matrix

Only after A/B/C PASS, build the synthetic matrix through the same schema,
receipt parser, runner, and supervisor used by normal audit. Dependency
injection may replace only the external executable resolver. There is no
fixture flag in validation and no synthetic code path in `RepoToolResolver`.

Model the approved shapes exactly:

- 56 authority vectors total: 14 per language (FC01=3, FC03=4, FC05=5,
  native=2);
- all 48 FC vectors use the same exact `(cell, vector-id)` file bytes across
  languages;
- AdaBasic, PasCard, and Karda native use separate positive/reject source groups
  with one exact `--input-unit` token and no opposite trial;
- CardaLog native uses one group with two complete argument bindings;
- exactly one opposite-kind substitution per eligible file/arguments authority
  vector, reported separately from the 56 authority vectors;
- every cell has a distinct invalid source run through its exact check profile
  with one located diagnostic.

Run two roots sequentially, then two roots with proved temporal overlap. Keep
an immutable `TrialResult` for every execution: before/after source and input,
all output bytes and `lstat` entries, raw/parsed receipt, origin digests,
outcome, evidence provenance, PID/PGID, and cleanup. Compare exact structured
projections and normalize only declared path fields/placeholders. Never use
global string replacement or a process-global cache.

PASS requires exact counts decomposed by language/cell/sample/group/vector,
invalid route, opposite trial, root, process, and binding kind; a second sample
mutation proving every sample executes; all A/B/C negatives still green; real
default 0/16 still RED; and Sol xhigh PASS.

## M-V5E — integration and default migration

Only after A-D PASS, integrate their reviewed commits in order with ancestry
and path-overlap checks. Migrate the default manifest/report to v3 while keeping
all accepted v2 laws as frozen regression fixtures. Normal audit and
completeness must use `RepoToolResolver`; synthetic execution is test-only and
explicitly injected. The current repository remains 0/16 RED until real FE
evidence exists. Commit the qualified infrastructure only after full review.

Run sequentially: Python and shell syntax; strict duplicate-key JSON;
stage-specific tests; `make test-language-sample-parity-self-test`;
`make test-language-sample-parity-audit`; generated identity; portfolio;
native identity; direct and Make completeness; `git diff --check`; ACL,
attribution, prohibited-bypass, fake-tool, global-cache, and process-leak scans.
Record exact commands, caps, exits, and skips. Require final Sol xhigh PASS.

## Real language completion after M-V5E

Resume the reviewed prerequisite order in
`SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md`, updated only where M-V5 changes
the accepted interface:

1. S-02B.1-R5 substrate;
2. independently actionable AdaBasic/PasCard/CardaLog native lanes;
3. after substrate PASS, L-C3D and K2C;
4. Karda native and four common-FC lanes;
5. controller evidence integration and mechanical cell promotion.

FE lanes implement only in their isolated language worktrees through required
GLM managers. Each produces an evidence-ready commit, never self-promotes.
Controller/Luna integration verifies the real public CLI, exact valid and
invalid sources, all canonical vectors, receipts, artifacts/maps, cost/Flat
status, two serial plus two parallel runs, and cleanup. Semantic Failure with a
complete receipt is a valid negative; Unsupported, non-Unit Success, setup,
provenance, timeout, signal, cap, or cleanup failure is fatal.

Promote one cell only when its complete gate passes. Keep completeness RED
while any cell remains test-only. Final acceptance requires 16/16 examples,
current generated files, all FE/example suites, portfolio/native identity,
schema/receipt/supervisor mutations, real PluC/validity gates, clean-build and
determinism comparisons, final cleared-context Sol xhigh PASS, focused local
commits, clean tracked controller state, preserved unrelated untracked work,
and no push.

## Reporting and stop law

After each stage report PASS/FAIL, attempts consumed, reviewed commits, exact
tests, evidence paths, and the first exact frontier. A timeout or implementation
failure is DEFERRED, never falsification. Never count a control because its name
appears in a ledger: it must carry the exact structured rejection or live
observation from the intended branch. Never increase a cap or add a private
bypass to obtain green.

If all authorized attempts for a blocking stage fail, preserve Luna and Sol
outputs verbatim, write one concise dossier with hashes, update durable status,
commit evidence only, and stop that dependency chain. Formal honesty dominates
apparent progress.
