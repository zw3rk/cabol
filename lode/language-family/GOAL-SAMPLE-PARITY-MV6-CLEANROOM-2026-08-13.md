# /goal — M-V6 clean-room sample-parity qualification and 16/16 completion

> **Outcome, updated 2026-08-13:** M-V6A stopped **DEFERRED after 2/2
> rejected ordinary Luna attempts**. The conditional review-directed repair
> was not available because neither candidate passed manager gates and reached
> Sol candidate review. No schema-v3 product code was accepted. M-V6B-E and
> downstream parity lanes remain blocked by A. Accepted truth remains schema
> v2, 0 `example`, 16 `test-only`, 0 `absent`, completeness RED. See the
> [M-V6A dossier](../critical-review/sample-parity-mv6a-2026-08-13/README.md).
> This goal's M-V6A ordinary implementation budget is consumed.

Continue four-language sample parity on `audit/2026-06-17-findings` from the
current accepted controller HEAD. The user explicitly authorizes this M-V6
programme after M-V5A stopped DEFERRED.

Read `AGENTS.md`, `CLAUDE.md`, the M-V5 goal, the complete M-V3/M-V4/M-V5A
critical-review dossiers, the live v2 parity files, the reviewed remaining work
orders, and the current parser entry points before editing or dispatching.
Preserve each external architecture or acceptance review verbatim with SHA-256
and byte count before acting on it.

## Starting truth and clean-room law

- Accepted schema remains v2.
- Coverage remains 0 `example`, 16 `test-only`, 0 `absent`.
- Completeness remains RED.
- M-V5A did not falsify schema qualification or equal sample coverage.
- Both rejected M-V5A candidates are forensic evidence only. Never copy,
  recover, repair, cherry-pick, or use their source as an implementation base.
- Reuse their counterexample shapes and exact diagnostics as required tests.
- Keep the four accepted v2 files byte-identical until the reviewed migration
  stage.

Never push or deploy. Never touch Blaster, erase unrelated dirt, weaken a test
or cap, invent evidence, or add `Co-authored-by`, `Generated-by`, `Assisted-by`,
or similar attribution. Use TDD and hard timeouts. A dispatcher exit 0 is not
acceptance.

## Roles, worktrees, and budgets

Use one reviewing middle-manager subagent per lane. Each manager records BASE,
creates a fresh isolated worktree, freezes its ACL and work order, dispatches
the required worker, reads the full response/meta/stderr/diff, runs every gate
independently, obtains a fresh cleared-context Sol xhigh review, and reports
only reviewed commits.

Parity infrastructure, evidence, controller integration, and non-FE work use
`gpt-5.6-luna` as implementation workhorse:

```text
PATH="/etc/profiles/per-user/$USER/bin:$PATH"
KICKBACKS_TMUX=1
timeout 2400 /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
  --model gpt-5.6-luna --mode impl --effort high \
  --cwd <fresh-worktree> --prompt-file <work-order>
```

Edits under `src|test|examples/{pascard,adabasic,karda,cardalog}` must use the
repository `glm-lane` process in the matching isolated FE worktree. The
controller and Luna must not implement FE code.

Fresh authorization:

- M-V6A: two Luna implementation attempts, plus one review-directed Luna
  repair dispatch only after the architecture has survived manager gates and a
  fresh Sol xhigh review identifies a bounded defect;
- M-V6B receipt slice: two Luna attempts;
- M-V6C supervisor/filesystem qualification: three Luna attempts;
- M-V6D exact synthetic matrix: two Luna attempts;
- M-V6E migration/integration: two Luna attempts;
- S-02B.1-R5 substrate: three Luna attempts;
- AdaBasic, PasCard, CardaLog, and Karda native FE: two GLM attempts each;
- L-C3D: two attempts; K2C: three attempts;
- common FC01/FC03/FC05: two GLM attempts per language;
- final controller evidence/promotion repairs: two Luna attempts.

One dispatch is at most 2,400 seconds. Tests/builds are at most 1,200 seconds,
real PluC at most 600 seconds, and AdaBasic/PasCard child processes at most five
seconds with 1 MiB per stream. Retry only after a diagnosed defect and a
materially changed work order. Stop a lane DEFERRED when its budget is spent.

## M-V6A — Sol-frozen clean schema authority

Before Luna, obtain a fresh read-only Sol xhigh architecture freeze against the
current repository. It must give a compile-ready data model, exact route
registry grounded only in current parser code or reviewed future work orders,
an adversarial test matrix, and explicit PASS/STOP rules. Preserve it verbatim.

Product ACL is exactly two new files:

- `scripts/test/family/sample_parity_schema.py`
- `test/family/test_sample_parity_schema.py`

Do not modify or import from the v2 JSON, checker, wrapper, or generated report.
Do not reuse rejected product source. Implement a small additive schema core
whose central authorities are equivalent to:

```text
RouteProfile {
  id, availability: current|planned, role: compile|runtime|diagnostic,
  language, language_version, full_argv_template,
  read_roles, created_roles, typed_binding_contract
}
Sample { sources, invalid_case, artifact_groups, vectors }
```

Required laws:

1. Every full command template begins exactly with
   `dune exec --no-build -- <language>`.
2. Manifests select a closed profile ID and named authority bindings; they
   never provide arbitrary argv.
3. A pure binder substitutes exact source, artifact, map, and typed input
   authorities and rejects missing, extra, duplicate, aliased, or unconsumed
   bindings.
4. Generic structural validation accepts both current and planned profiles and
   never checks executability. A separate `require_executable` rejects planned
   profiles immediately before a later process launch.
5. Compile profiles read source and create artifact/map. Future evidence
   profiles have role `runtime`, read source/artifact/map, create no filesystem
   role, and declare only a future stdout-receipt contract.
6. Every example has a distinct exact invalid source, diagnostic profile,
   nonzero exit, located diagnostic authority, and digest. A source may not be
   validated without this authority.
7. Typed inputs distinguish file, arguments, and Unit. Unit identity includes
   source group and has no opposite-binding trial. Argument fields are exact;
   Boolean is not Integer; extra keys reject.
8. FC `(cell, vector-id)` file authority is identical at every occurrence in
   every language and every sample.
9. Canonical digests commit to profile availability, role, full argv template,
   I/O direction, binding contract, source facts, invalid diagnostic, typed
   input, output authority, and all ownership relationships.
10. M-V6A contains no subprocess, receipt parsing, supervisor, signal/thread,
    `lstat`/inode, fixture bypass, fake tool, environment-mode, generated-output
    inspection, or live-evidence claim.

Freeze only verified routes. Include reviewed compile and diagnostic shapes and
the exact planned AdaBasic, PasCard, and CardaLog evidence routes as
`planned/runtime`. Do not invent `pascard.eval.v1`, Karda evidence, or common-FC
selectors. Do not count current Karda `eval` as parity evidence. M-V6A may
validate partial and future plans. M-V6D must STOP until exact reviewed Karda
and common-FC runtime profiles exist.

Write RED tests first for every prior false green and every Sol-frozen case,
including: legacy byte drift; prefix omission/reordering; unknown/invented
profiles; planned-validation/execution split; role swaps; reversed evidence I/O;
unbound or aliased paths; arbitrary output suffixes; unconsumed signer; missing,
reused, or wrongly located invalid diagnostics; typed-input confusion; second
sample FC divergence; digest-insensitive mutation; and forbidden process/live
code. Every named case must run alone as well as in aggregate.

M-V6A PASS requires all named positive/negative tests, the reconstructed
missing-invalid-source candidate rejecting for that exact reason, exact v2 blob
identity, all retained v2 gates, direct completeness exit 1 with exactly 16
non-example cells, ACL and `git diff --check`, no prohibited code/claim, manager
acceptance, and fresh Sol xhigh PASS. If the review finds a bounded defect after
the two ordinary Luna attempts, the manager may issue the one authorized
review-directed repair. It may not change the architecture or weaken tests.

## M-V6B through M-V6E

Only after M-V6A PASS, implement the staged M-V5 receipt, supervisor, exact
synthetic matrix, and migration designs under the fresh M-V6 budgets and ACLs.
Retain all accepted laws and counterexamples.

- M-V6B: one strict canonical raw-byte receipt producer/parser vertical slice;
  real repository resolver in production and explicit fixture resolver only in
  tests; one fresh process per mutation; no inferred or manufactured evidence.
- M-V6C: one main-thread selector supervisor; complete process-group cleanup;
  separate/combined output caps; immutable structured results; real filesystem
  object negatives and independent liveness checks. Make no setsid-escape claim.
- M-V6D: exact synthetic 16/16 matrix through the same schema, receipt parser,
  runner, and supervisor; 56 authority vectors; required invalid and opposite
  trials; two serial roots and two roots with proved overlap; no global cache.
  STOP before implementation if exact Karda/common-FC profiles are still absent.
- M-V6E: integrate reviewed commits in order, migrate the default manifest and
  report, retain v2 as frozen regression fixtures, and keep real coverage 0/16
  RED until live FE evidence exists.

Each stage requires independent positive/negative gates, complete raw evidence,
and fresh Sol xhigh PASS before integration.

## Real four-language completion

After M-V6E, resume the reviewed dependency order:

1. S-02B.1-R5 substrate;
2. independently actionable AdaBasic/PasCard/CardaLog native FE lanes;
3. after substrate PASS, L-C3D and K2C;
4. Karda native plus the four common FC lanes;
5. controller evidence integration and mechanical per-cell promotion.

FE commits become evidence-ready only; they never self-promote. Promote a cell
only when its complete public compile/evaluate route, valid and invalid source,
canonical vectors, receipt, artifact/map identity, typed cost/Flat status,
serial and parallel determinism, cleanup, and independent review all pass.
Semantic Failure with a complete receipt is a valid negative. Unsupported,
non-Unit Success, setup, provenance, timeout, signal, cap, or cleanup failure is
fatal.

Final PASS requires 16/16 `example`, current generated files, all family and
example suites, portfolio/native identity, schema/receipt/supervisor negatives,
real PluC/validity gates, clean-build and determinism comparisons, a clean
tracked controller state, preserved unrelated untracked work, and final
cleared-context Sol xhigh PASS.

## Reports and commits

Make focused local commits after each reviewed PASS. Do not commit rejected
product code. Preserve failed raw worker/reviewer evidence only when it records
a durable boundary. For each stage record bases/tips/ancestry, dispatcher and
model settings, timestamps/exits, response/meta/stderr, changed paths, exact
tests/caps/exits, mutation outcomes, hashes/bytes, first exact frontier, and
no-push confirmation.

A timeout or implementation failure is DEFERRED, never falsification. Formal
honesty dominates apparent progress.
