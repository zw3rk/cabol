# /goal — M-V8 five-RED sample-parity schema qualification

Qualify the rationalized sample-parity schema core on
`audit/2026-06-17-findings`. Continue autonomously through bounded clean-room
implementation, independent manager tests, fresh Sol xhigh review, evidence,
and focused local commits. Never push or deploy.

## Mission and accepted truth

M-V7A correctly lowered gates that exceeded the product trust boundary, but
its sole Luna candidate was rejected by five manager-owned counterexamples.
This goal does not restore the old 148-case ceremony. It makes those five
missed invariants executable before implementation and gives Luna a focused
repair budget against the already-approved rationalized architecture.

At goal start record `BASE=$(git rev-parse HEAD)` and read fully:

- project `AGENTS.md` / `CLAUDE.md` and applicable instructions;
- `lode/language-family/GOAL-SAMPLE-PARITY-MV7-RATIONALIZED-2026-08-13.md`;
- every file under
  `lode/critical-review/sample-parity-mv7a-2026-08-13/`;
- `lode/critical-review/sample-parity-mv6a-2026-08-13/README.md`;
- the accepted v2 parity JSON, checker, wrapper, and generated report;
- current parser entry points and the reviewed future route work orders.

Accepted truth remains schema v2, 0 `example`, 16 `test-only`, 0 `absent`,
and completeness RED. No cell may be promoted in this goal. Preserve unrelated
tracked and untracked work. Never clean, reset, overwrite, stage, or delete it.

Rejected M-V3 through M-V7 product source is forensic-only. Do not open, copy,
recover, repair, cherry-pick, diff into the worktree, or use it as an
implementation base. Use only durable reviews, work orders, and recorded
counterexample descriptions. The new implementation starts with both product
paths absent.

## Roles and budgets

Use one reviewing middle-manager subagent. It records BASE, creates a fresh
isolated worktree and branch, freezes the work order and exact ACL, prepares
the independent five-case harness outside the repository, dispatches Luna,
reads the complete response/meta/stderr/diff/commits, and runs every gate.

Product ACL is exactly two new files:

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

Authorize two Luna attempts of at most 2,400 seconds each:

1. a clean-room tests-first implementation;
2. one manager-directed repair only after attempt 1 has a diagnosed, bounded
   defect inside the frozen M-V8 architecture. The repair order must list the
   exact failing counterexamples and must not weaken tests, change profiles, or
   expand the ACL. If attempt 1 has broad architectural drift, v2 changes,
   process/live code, or out-of-ACL work, reject it and do not repair.

After all manager gates pass, obtain a fresh cleared-context Sol xhigh review.
Authorize one additional Luna repair only if Sol finds a bounded implementation
defect while accepting the architecture. Then rerun every manager gate and get
a new Sol xhigh PASS. Tests/builds are capped at 1,200 seconds. Record and
distinguish pre-model dispatcher failures; they consume no attempt only when no
model starts and no file changes.

Dispatcher exit 0, a commit, or a green worker suite is never acceptance.

## Frozen rationalized architecture

Keep M-V7A's exact eleven-profile registry. Never add `pascard.eval.v1`, Karda
evidence, a common-FC runtime selector, or a uniform invented CLI.

Public route APIs accept profile IDs only. Resolve IDs through the immutable
closed registry. Generic validation accepts planned profiles;
`require_executable` rejects them. Manifests never supply argv.

Validated plan, vector, and trial authority uses immutable canonical JSON byte
snapshots. Digests are computed from those bytes. A decoded view is a fresh
copy and cannot replace or mutate the validated authority.

Route binding enforces exact typed input. AdaBasic/PasCard Unit renders exactly
one `--input-unit` token. CardaLog Arguments binds exactly one signer. Unit has
no opposite-binding trial. POSIX repository paths reject absolute paths, NUL,
empty components, `.`/`..`, lexical non-normalization, and root escape; a
backslash is an ordinary POSIX filename character.

Group, vector, trial, and plan digests are complete. In particular, group
authority always contains ordered full source facts and rendered compile argv;
vector authority contains group digest and rendered runtime argv. No optional
or raw-dictionary digest shortcut may omit these fields.

Every example has exact invalid-source/located-diagnostic authority. Group and
vector references close exactly. FC file authority is checked across all four
languages and every sample occurrence. Native inputs are excluded from FC
equality. M-V8 runs no product process and makes no live-evidence claim.

## Five manager-owned RED controls

Before Luna dispatch, the manager writes a standalone temporary harness against
the frozen public API. The harness is manager evidence, not product code. It
must contain these five explicit tests and exact expected results:

1. **Exact Unit route** — bind AdaBasic and PasCard Unit vectors with the exact
   `cli_tokens=["--input-unit"]`; rendered argv ends with exactly that single
   token. Any additional, renamed, missing, or ignored token rejects at the
   route binding path.
2. **No Unit opposite trial** — derive a trial from a validated Unit vector.
   Reusing its exact Unit input is accepted; any different executed input is
   rejected specifically because Unit has no opposite-binding trial.
3. **Four-language FC closure** — a declared FC `(cell, vector-id)` with only
   three languages rejects. Four identical authorities accept. Missing or
   divergent language authority rejects.
4. **Actual v2 report identity** — verify without `git` subprocesses the exact
   bytes, Git blob, and SHA-256 of
   `lode/language-family/SAMPLE-CONTRACT-PARITY.md`. A missing file or byte
   change fails. No `exists()` skip and no reference to
   `SAMPLE-PARITY-REPORT.md` is allowed.
5. **All-sample FC equality** — model `samples` as a list. Two matching samples
   per language accept; divergence in a second sample in one language rejects;
   a consistently different second-sample authority across all four languages
   also rejects because equality covers every occurrence, not only each
   within-sample quartet.

Run these controls against every candidate independently of its own tests. A
candidate cannot repair or import the harness.

## Product tests and manager gates

Write tests before implementation and demonstrate the initial missing-module
RED. Retain the 31 high-signal M-V7A test topics. Add or correct explicit product
tests for the five controls above. Test count is not an acceptance criterion;
real branch coverage and exact diagnostics are.

The manager independently runs:

- `python3 -m py_compile` on both product files;
- the aggregate product suite;
- the external five-case harness;
- independent expected hashes for route, invalid-case, group, vector, trial,
  and plan authorities;
- source inspection proving ordered source facts and rendered argv are inside
  normalized group/vector authority;
- AST/import scans for subprocess, receipt, supervisor, signal/thread,
  environment-mode, fixture bypass, fake tool, generated-output inspection,
  and live-evidence code;
- real ACL comparison from BASE across tracked, untracked, and changed ignored
  files, excluding only generated `_build` and `__pycache__`;
- `git diff --check` and attribution scan;
- exact accepted v2 identities:
  - JSON blob `1e8e55d5cc43b80f7d1f9c0ef4c5d9640ec2d551`;
  - checker blob `c77c93134c503050374801f271ba530eabac6512`;
  - wrapper blob `678b89cd130c7d44b35a5f83eb80e07ebd0d806a`;
  - report blob `155a6b0af8973e5092d1b0822c73f5bf64297440`;
- retained v2 self-test, audit, generated identity, portfolio 13/13, and native
  identity 4/4;
- direct completeness exit 1 with exactly 16 required/non-example cells.

Supply an exact ignored controller `dune-project` only as recorded test
environment when a fresh worktree needs the already-built public CLI. It is not
product evidence or an ACL exception.

## Review, integration, and evidence

Only a manager-clean candidate goes to fresh Sol xhigh review. The reviewer
must inspect the complete diff, five external counterexamples, snapshot/digest
model, route registry/binding, multi-sample FC law, v2 identity, prohibited-code
scan, and claims. Preserve every external review verbatim with SHA-256 and byte
count.

Commit accepted product code only after manager and Sol PASS. Before controller
integration recheck ancestry, path overlap, current HEAD, and unrelated dirt.
After integration rerun the smallest complete gate set and leave tracked state
clean. Make focused local commits. Never push.

If no candidate passes within budget, commit evidence only: exact attempts,
commands/caps/exits, raw response/meta/stderr locations and hashes, rejected
diff hashes, manager/Sol verdicts, and first exact frontier. Do not commit
rejected product source.

## Final report

Report M-V8A PASS or DEFERRED; attempts used; five RED-control results; manager
and Sol verdicts; accepted/evidence commits; exact tests; v2 identities;
coverage (still 0/16 RED); clean tracked state; and no-push confirmation.

M-V8A PASS qualifies only the static schema authority. It does not establish
receipts, execution, supervisor cleanup, live evidence, or sample promotion.
Stop after M-V8A. Do not begin receipt or FE work in this goal.

Formal honesty dominates apparent progress.

## Outcome — 2026-08-13

M-V8A stopped **DEFERRED** after both ordinary Luna attempts and the one
authorized Sol-directed repair. The five manager RED controls ultimately
passed 5/5, and the final candidate passed its 38-test product suite plus all
retained gates. A second fresh cleared-context Sol xhigh review nevertheless
found remaining raw-digest and exact-Integer bypasses. No candidate product
code was integrated, no cell was promoted, downstream work did not start, and
no push occurred. The exact frontier, attempts, corrections, commands, hashes,
and verbatim final review are in
`lode/critical-review/sample-parity-mv8a-2026-08-13/README.md`.
