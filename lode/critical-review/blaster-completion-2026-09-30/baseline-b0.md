# B0 baseline — campaign start record (2026-09-30)

Recorded before any campaign edit. All items are controller-observed facts.

## Repository state

- Controller branch: `integration/corpus-idiomatic-translation-20260917`
- Controller HEAD: `bbb008a4a669f4477c9a4f4ab2e53aa45c547d11`
- Plan commit `cfabc0eae` ("docs(blaster): replace backlog with reviewed completion
  plan") is an ancestor of HEAD; the plan applies to HEAD and successors.
- `git status` at start: exactly one modified file,
  `lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`.
  This is unrelated user work from the language-family campaign. It is preserved
  untouched: never staged, committed, reverted, or overwritten by this campaign.
- Worktrees: ~150 registered (mostly historical `prunable` review worktrees under
  `/private/tmp` and per-lane family worktrees under
  `~/Projects/zw3rk/cabol-*`). No existing worktree or branch named
  `blaster/*-20260930`; campaign worktrees are new and task-qualified.
- No `lode/critical-review/blaster-completion-*` dossier existed; this campaign
  starts the dossier fresh.

## B0 truth gates (run 2026-09-30, controller)

```
$ PYTHONDONTWRITEBYTECODE=1 python3 scripts/blaster_status.py --check-drift
ok: status registry matches regeneration (no drift)          exit 0
$ PYTHONDONTWRITEBYTECODE=1 python3 scripts/blaster_status.py --check-vacuity
ok: vacuity check                                            exit 0
```

Registry authority: `lode/BLASTER_STATUS.json` (generatedAt 2026-08-24) —
corpus 24, productClosedCount **0**; all 24 rows `stale` /
`legacy-unsealed receipt: source hash mismatch`; the seven refinement rows are
`pattern-closed` only. No `schemaVersion: 2` proof-run receipt exists anywhere
in the tree; `attempts/` and `archive/` under `test/blaster_evidence/` do not
exist yet. Historical 24/24 claims are superseded evidence of earlier runs.

Old canonical receipts stay in place as historical inputs. They are never
mutated into current receipts; only fresh stamped runs create current evidence.

## Host state at start

- Load average: 21.68 / 41.22 / 44.47 (falling); system memory 25% free;
  swap 19456 MiB total, 17851 MiB used.
- Active unrelated user processes (never signal): several `muse --yolo`
  sessions, a nix build of `codex` (rustc, `_nixbld1`), GHC-JVM work
  (`jstg2`, `ghc_jvm.py`), `nix eval` sentry job, a darwin system rebuild,
  lima/aosp agent, birc IRC client.
- No `lake`, `lean`, `dune`, or blaster-gate processes were running.

Resource consequence: heavyweight proof builds stay serial under the
controller's heavy-build lease; parallel dispatch is limited to lightweight
shell/python implementation lanes first (no Lake, no nix proof-tool builds in
worker lanes).

## Provider authority (user-directed 2026-09-30, this campaign only)

- Supervisor / architecture owner / reviewer / integrator / controller:
  GLM-5.3 (session).
- Implementation workers: `account:zai-individual-coding-plan/GLM-5.3-Flash`.
- Independent trust-critical gate reviewer: Muse, max reasoning, fresh session
  per gate, via the local `muse` CLI (1.4.0).
- Never push. No `Co-authored-by`-style trailers. Frozen CABOL surface.

## Base-commit chain proof (Muse G1 P2-7, added 2026-09-30)

```
$ git log --oneline bbb008a4a..81e95a325
81e95a325 docs(blaster): Wave-B work orders base on the dossier commit d1e581825
d1e581825 docs(blaster): campaign dossier — B0 baseline, frozen interfaces, Wave-B work orders
d3b5908eb midnight: work order for devnet deploy spike (Compact-managed route)

$ git diff --stat bbb008a4a..81e95a325   (tail)
 lode/critical-review/blaster-completion-2026-09-30/{CAMPAIGN,WORK-ORDER-COMMON,
 baseline-b0,interfaces-freeze,ledger.json,WO-B-*}.md   (dossier, new)
 lode/midnight-devnet-spike-2026-09-30/WORK-ORDER.md    (unrelated campaign, new)
 10 files changed, 757 insertions(+)
```

Every path in the delta is documentation under `lode/`; no code, script,
Makefile, flake, or test file changed. Dispatch base `81e95a325` is therefore
code-identical to the plan-verified `bbb008a4a`.

## Muse G1 limitation record

Muse 1.4.0 rejected `--workspace == --worktree-existing`; the working shape is
`--workspace <main repo> --worktree existing --worktree-existing <review
worktree>`. Inside the sandboxed review worktree, git history commands were
unusable (the worktree `.git` pointer targets a path denied to the review
session), so commit-ancestry claims were verified by the controller instead
(above). Recorded per the goal's limitation rule; not a silent weakening —
the re-review worktree carries the amendment commit and the same constraint,
with this file providing the in-dossier proof.
