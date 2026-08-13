# /goal — M-V7 rationalized sample-parity schema gate

Continue four-language sample parity from the current accepted controller HEAD
on `audit/2026-06-17-findings`. The user explicitly authorizes lowering M-V6A
gates that exceeded or sat outside the actual product trust boundary.

Read the project instructions, M-V6 goal and complete M-V6A dossier, and the
verbatim M-V7A Sol xhigh gate-rationalization review before implementation.
That review is the architecture freeze for this goal.

## Starting truth

- Accepted schema remains v2.
- Coverage remains 0 `example`, 16 `test-only`, 0 `absent`.
- Completeness remains RED.
- No rejected M-V3 through M-V6 source may be copied, recovered, repaired,
  cherry-picked, or used as an implementation base.
- Their verified defects may be restated as tests.
- The four accepted v2 files remain byte-identical.

Never push or deploy. Never touch Blaster, FE packages, unrelated dirt, or
accepted v2 product files. Never weaken origin binding, complete authority
digests, the planned/current split, invalid-source authority, FC equality, or
the 0/16 truth boundary. No attribution trailers.

## Models, management, and budget

Use one reviewing middle-manager in a fresh isolated worktree from recorded
BASE. The product ACL is exactly two new files:

- `scripts/test/family/sample_parity_schema.py`
- `test/family/test_sample_parity_schema.py`

Luna is the implementation workhorse:

```text
PATH="/etc/profiles/per-user/$USER/bin:$PATH"
KICKBACKS_TMUX=1
timeout 2400 /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
  --model gpt-5.6-luna --mode impl --effort high \
  --cwd <fresh-worktree> --prompt-file <work-order>
```

Authorize one ordinary Luna attempt. Authorize one review-directed Luna repair
only after the candidate passes every manager gate and a fresh cleared-context
Sol xhigh candidate review finds a bounded defect. The repair may not change
the architecture or weaken a test. Tests/builds are capped at 1,200 seconds.
Pre-model dispatcher incompatibility does not consume an attempt if it changes
no file and is fully recorded.

## Rationalized product boundary

Keep the exact eleven-profile registry from the M-V7A review. Never add
`pascard.eval.v1`, Karda evidence, or common-FC runtime profiles.

Public route APIs accept profile IDs only:

```text
validate_manifest_v3_generic(manifest, root) -> ValidatedPlan
bind_route(profile_id, authorities...) -> exact argv
require_executable(profile_id) -> registry RouteProfile
assert_current_repository_boundary(plan, counts)
derive_trial_identity(validated_vector, trial_id, executed_input)
```

Caller-created `RouteProfile` values are not authorities. Resolve all IDs from
the closed registry. Generic validation accepts planned profiles;
`require_executable` rejects them.

Store validated plan, vector, and trial authority as immutable canonical JSON
byte snapshots. Compute digests from those bytes. Decoded views may be mutable
copies but can never alter or replace the validated snapshot. No consumer may
trust a cached digest over mutable authority.

Typed-input shape validation and route serialization are separate. A generic
Unit shape may contain non-route tokens. The selected route must enforce the
exact `--input-unit` token. The selected Arguments route must enforce exact
cardinality and slots. Unit has no opposite-binding trial.

Paths use POSIX semantics. A backslash is an ordinary filename character.
Reject absolute paths, NUL, empty components, `.`/`..`, lexical
non-normalization, and root escape. Do not reinterpret backslash as a Windows
separator.

Normalized digest authorities are complete and have no optional omissions:

- group binds ID, ordered source facts, compile profile ID/digest, rendered
  compile argv, every output fact, fingerprint, cost policy, all Flat facts,
  and determinism policy;
- vector binds ID, group ID/digest, typed input, runtime profile ID/digest,
  rendered runtime argv, exact expected result, and cost;
- trial binds trial ID, validated vector digest, and exact executed input;
- plan binds schema identity plus ordered cell/sample invalid/group/vector
  digests.

Runtime binding must occur during vector validation. Invalid-source authority,
reference closure, source membership, output alias rules, and all-occurrence FC
file equality remain required. M-V7A executes no process and promotes no cell.

## Reduced product tests

Write the 31 high-signal tests named in the Sol review before implementation.
Use table-driven subtests for mutation families with precise error paths. Tests
for route, invalid-case, group, vector, trial, and plan digests must compute the
independent canonical expectation. Group/vector tests must inspect normalized
authority and prove ordered source facts and rendered argv are present.

One aggregate run is sufficient. Test selection may remain available for
diagnosis, but PASS does not require 148 separate processes. Do not include a
product ACL test. Do not STOP because a shape-only Unit parser accepts a token
that no selected route accepts, a decoded snapshot copy is mutable, or a valid
POSIX filename contains a backslash.

## Manager-owned gates

The manager independently runs:

- `python3 -m py_compile` for both files;
- the aggregate 31-test suite;
- targeted manager counterexamples for ID-only routes, route-level Unit,
  canonical snapshot safety, complete group/vector authority, and digest
  sensitivity;
- AST/import scans for process, receipt, supervisor, environment-mode,
  generated-output, fixture-bypass, fake-tool, and live-evidence code;
- a real ACL comparison from BASE over tracked, untracked, and changed ignored
  support files, explicitly excluding only generated `_build` and
  `__pycache__`;
- `git diff --check`;
- exact four-file v2 blob/SHA identities;
- retained v2 self-test, audit, generated identity, portfolio, and native
  identity;
- direct completeness exit 1 with exactly 16 non-example cells.

Manager gates must pass before fresh Sol xhigh candidate review. Dispatcher
exit 0 and Luna's own green suite are not acceptance.

## PASS and STOP

PASS requires the 31 tests, ID-only registry resolution, exact route binding,
canonical snapshot safety, complete normalized digests, planned/current split,
invalid-source authority, all-occurrence FC equality, exact v2 identities,
retained gates, 0/16 RED, real manager ACL, clean diff, manager acceptance, and
fresh Sol xhigh PASS.

STOP on an invented profile, caller profile object, planned execution,
manifest-controlled argv, route-level Unit/Arguments mismatch, missing or
aliased authority, incomplete group/vector digest, trusted stale digest,
missing invalid case, first-sample-only FC equality, v2 drift, process/live
code, real out-of-ACL change, or non-PASS review.

If the ordinary attempt fails manager gates, preserve exact evidence and stop
DEFERRED. The conditional repair is unavailable. If it passes manager gates
but Sol finds a bounded defect, issue one precise repair order and rerun all
gates. Commit product code only after complete PASS.

After M-V7A PASS, continue M-V6B receipt work under a separately frozen work
order and its already authorized budget. Do not start downstream work before
schema PASS.

Formal honesty dominates apparent progress.

## Outcome — 2026-08-13

M-V7A stopped **DEFERRED** after the one authorized ordinary Luna attempt.
Candidate `a112717c8` passed its visible 31-test suite but failed manager-owned
STOP gates: extra Unit route token, opposite Unit trial, three-language FC
acceptance, a skipped wrong v2 report path, and no multi-sample authority
surface. The conditional repair was unavailable because manager gates did not
pass, so no fresh Sol candidate review occurred. No product code was accepted,
no downstream stage started, and no push occurred. Full evidence and exact
hashes are in `lode/critical-review/sample-parity-mv7a-2026-08-13/README.md`.
