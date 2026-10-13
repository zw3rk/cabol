# Independent Astra plan review

Verdict: **REVISE**. Four bounded corrections below are required before cleanup
execution. The proposed scope, historical distinctions, isolated Luna authoring
and archive-before-retirement approach are otherwise appropriate. This review
does not request compiler work, broad tests or a new campaign framework.

- Reviewer: **gpt-6-astra**, independent plan-review subagent.
- Date: 2026-10-13.
- Review mode: HARDEN for this plan only; the parent session remains BUILD.
- Reviewed integration HEAD: `8a40d44ae5712335e1f1e1d05e8d0200e684ed11`.
- Reviewed `PLAN.md` SHA-256:
  `7f496dd51d7264a7a3d19ef0b6e9ef252716aed932686db169eed1535eba3f69`.
- Line references below refer to that exact plan version.

## Required corrections

### R1 — High: bind the executable allowlist to the correct inventory

**Plan lines 50–56, 77–88, 200–203.** The plan promises an explicit list but
does not identify its source. The supplied supplemental file
`/tmp/cabol-midnight-relevant-worktrees-20261013.json` contains **99** entries
with `candidate: true`, including the unrelated
`/Users/angerman/Projects/zw3rk/cabol-r4cl-res01`. The original main review's
`worktrees` array contains the intended **98** paths. Selecting the supplemental
file by its candidate flag would violate the plan's scope and inspect an
unrelated, staged family checkout for removal.

Smallest correction: name the main review JSON's `worktrees` and `branches`
arrays as the initial inputs, persist those exact tuples in the existing task
result before mutation, and assert 98 unique worktree paths and 103 unique
branch refs. Explicitly exclude the integration checkout and `cabol-r4cl-res01`.
Join each path to its full branch ref and original object ID; refresh may retain
or exclude changed entries, but must not add candidates. Keep the three legacy
feature refs in a distinct retain disposition. Do not load deletion candidates
from the supplemental file's `candidate` flags.

### R2 — High: revalidate ignored data and source bytes immediately before removal

**Plan lines 93–103, 200–209.** Phase 1 inventories ignored files, but the final
check names only working state/new files, and source-file removal explicitly
checks the destination hash only. Ordinary porcelain state omits ignored data;
normal `git worktree remove` is not a preservation barrier for ignored files.
An ignored file can appear or change after inventory without a tracked edit or
HEAD change. Likewise, a recovered source file can change after its copy was
committed. Archive refs preserve neither case.

Smallest correction: explicitly include a fresh ignored/untracked inventory in
the final candidate check. Every current nontracked entry must have a recorded
disposition: verified committed public copy, established reproducible cache,
or retain. Immediately before unlinking a recovered source, verify its current
bytes against both the recorded source hash and the committed destination blob.
Reject new or changed non-cache data and incomplete/error/timeout inventories.
Do not treat a directory name or a collapsed ignored-directory status entry as
a file inventory. Traverse without following symlinks outside the candidate;
record links themselves and retain unresolved special cases. Cache exclusions
must identify established cache contents, rather than exempt any arbitrary
`_build*`-named directory. If private/unknown data remains, retain the checkout.

This is a final freshness check, not a request to preserve reproducible caches
or to recursively hash all installed dependencies. Check process use immediately
before retirement; an inconclusive process check retains that candidate. These
checks narrow races but are not an atomic lock against an external writer.

### R3 — Medium: make serial integration respect the shared checkout's Git operation

**Plan lines 185–196.** Serializing this cleanup's own commits does not exclude
another task's merge or staged work in the integration checkout. This repository
has a directly relevant recorded incident: the M1 follow-up was committed into
another task's pending merge (`WO-MAP-EMISSION-E1-E6.md`, lines 143–151).
The plan says to preserve other work, but omits the concrete precondition that
prevents repeating that incident.

Smallest correction: before each integration mutation and commit, verify the
expected integration branch/HEAD, absence of an in-progress merge, cherry-pick,
revert, rebase or sequencer operation, and absence of foreign staged paths. If
another task owns the index/operation, defer integration while other independent
recovery work continues. Do not complete or abort its operation. Recheck after
each integration step and verify the actual new commit's paths and parents.
Concurrent HEAD movement means refresh/reconcile, not force-update. Use atomic
create-if-absent archive ref creation as the implementation of the existing
never-overwrite rule; retain the existing expected-OID branch deletion rule.

At review time the integration checkout had no tracked changes and no detected
in-progress Git operation. This is a required execution precondition, not a
claim that such an operation is active now.

### R4 — Medium: distinguish archived source artifacts from product source edits

**Plan lines 121–139, 173–189.** Phase 2 requires recovery of original probe
scripts, normative contract sources and generated IR, but Phase 4 rejects any
changed executable source, test or golden. Two of the 13 absent originals are
`REVIEW-PUBLICATION-FINAL-1-pid-probe.py` and
`REVIEW-PUBLICATION-FINAL-1-probe.py`. A literal source-extension check would
reject the required recovery, and an improvised exception would weaken the
named-file rule.

Smallest correction: explicitly permit the individually named, byte-preserved
historical source/probe/IR artifacts under their evidence destinations. Keep
product source, active tests, build inputs and golden fixtures immutable. The
controller's path check should use the recovery manifest plus named living
documents, not a blanket extension ban. No scripts need to run and no semantic
suite is required for these archive copies.

## Coverage and verified facts

| Area | Assessment |
| --- | --- |
| Historical G4/G5/R7 claims | G4 and G5 dossier text supports the stated native compactc-free cycles; R7 records successful deployment and rejected first call. The plan keeps those distinct from later installed-product preprod limitations. |
| G5 source provenance | `git show c45461eae:examples/midnight/privacy_bulletin_board.cabol` hashes to the plan's exact `cf03713d…0fea6ac2` SHA-256. |
| Missing result records | All five source blobs still match their recorded hashes and remain absent from integration. Their stopped/superseded status must remain historical. |
| Public raw copies | All 22 source files still match the prior comparison hashes; nine integration copies remain identical and 13 remain absent. |
| Original branch tips | All 103 selected branch refs still equal the original snapshot object IDs. Integration advanced independently to the HEAD recorded above. |
| MRE continuation | The work order records M2b and M3 testable scope landed, with the Rust extension and M4/M5 still deferred. The plan appropriately leaves implementation and qualification to the next task. |
| Secrets and preimages | Explicit public-file recovery, unknown-data retention and no wallet/preimage commits are appropriate. Content classification must precede copying; filenames and proof-related suffixes alone are insufficient. |
| Model provenance | The plan names Astra and Luna and prohibits silent substitution. Original external reviews and author identities stay unchanged. |
| Archive and restore | Verified archive refs preserve committed tips locally and the provided branch/worktree restoration commands are suitable. They do not preserve untracked data; R2 supplies the necessary separate condition. No remote backup is claimed or required. |
| Scope and tests | Documentation, evidence recovery and local Git retirement are authorized. No pushes, builds, deploys, runtime changes or new network qualification are needed. Retained exceptions are an honest completion result. |

Read-only commands included `git status --short`, `git rev-parse HEAD`, exact-ref
`git rev-parse --verify`, `git show` for pinned blobs, Python SHA-256 comparisons,
and targeted `git status --porcelain=v1 --ignored=matching --untracked-files=all`
in the gates-final and publication-review checkouts. The latter demonstrate
ignored `scripts/test/__pycache__/` entries alongside the known public evidence;
they are not a complete ignored-data inventory of all candidates.

Applicable shared/project instructions, the concrete plan, supplied prior-review
JSON, relevant deployment dossiers, current gap text and the MRE work order
were read. No applicable `CONTEXT.md` was found on the direct ancestor paths
checked. No network requests, builds, removals, branch/ref changes, commits or
product edits were performed. This review writes only this file.

The four corrections are enough to proceed with this bounded workflow. There is
no need for a whole-tree re-audit; execution still must perform its own fresh
inventory, public-content classification and guarded retirement checks.

## Amended-plan review — final verdict

Verdict: **ACCEPT** for the bounded cleanup workflow described by the exact
amended inputs below. The initial REVISE verdict and findings above remain
unaltered as historical review provenance. Reviewer: **gpt-6-astra**, same
independent subagent, 2026-10-13.

- `PLAN.md` SHA-256:
  `5202cef3d7b2b609fc4a155d7f1a85d8be4e04fa257f0a3d06c3c334e851f0de`.
- `INPUT.json` SHA-256:
  `cf64b7f37bb7bdf494b79716207fb4e608c581d46f7f26ff02b6b63f31f83eb9`.
- Integration HEAD observed during re-review:
  `8a40d44ae5712335e1f1e1d05e8d0200e684ed11`.

The four amendments resolve R1–R4:

1. The plan binds execution to `INPUT.json`. I independently verified exactly
   98 unique worktree tuples and 103 unique branch tuples against the original
   main review, including each path/branch/OID join. Both excluded checkout paths
   are absent. The five missing-record and 22 untracked-record entries match
   their supplied originals, and the original-review digest matches. The
   three legacy feature branches remain protected by the plan's explicit
   retain rule; the input's `legacy` group alone is not a deletion disposition.
2. No-follow inspection, current source bytes and file type before unlink,
   fresh ignored/untracked enumeration immediately before removal, and candidate
   Git-operation checks are now explicit. The five generated output symlinks
   have individually recorded paths and exact Nix store targets. I checked all
   five with `lstat`/`readlink`, without traversing the targets; all match. The
   amended plan permits removal of these links only and retains changed/new
   links. The complete 98-tree cache inventory was reported by the controller;
   I did not independently repeat that inventory or classify all 16,119 items.
3. Shared-checkout operations now check actual Git operation/lock paths and
   preserve independently staged work through task-path and unrelated-index
   comparisons. The existing moving-HEAD reconciliation and never-overwrite
   rules remain mandatory.
4. Historical probe, contract, IR, proof and deployed-source artifacts are
   explicitly allowed under evidence dossiers. Product code, live tests and
   build declarations remain outside the cleanup change scope.

This is acceptance of the plan and exact input scope, not certification of a
retirement script or of completed execution. The controller must still enforce
the written guards: establish cache dispositions from actual contents, treat
failed/incomplete inventory or process checks as inconclusive and retain those
candidates, implement never-overwrite archive creation atomically, and verify
each resulting task commit. Normal Git removal and prior scans alone do not
establish preservation. These are implementation obligations of the accepted
plan, not additional review phases or requests for broader testing.

Only this review file was changed during re-review. No cleanup, ref mutation,
commit, build, deployment or network request was performed.

## Amended plan and executable workflow — ACCEPT

Native subagent `/root/midnight_cleanup_astra_review`, actual model `gpt-6-astra`, independently re-reviewed the cache/process amendment and driver on 2026-10-13. The original code REVISE is preserved in `WORKFLOW-REVISE.json`; the exact final verdict and discriminating probes are preserved in `WORKFLOW-REVIEW.json`. All W1–W5 findings and the interruption-recovery follow-up are resolved.

Accepted PLAN SHA-256: `5efc55219363c2b34370e793dbe9039bb4576af8469346010d47f77a9bdff25b`.

Accepted INPUT SHA-256: `cf64b7f37bb7bdf494b79716207fb4e608c581d46f7f26ff02b6b63f31f83eb9`.

Accepted workflow SHA-256: `c73c28d409144474ed62570f082b73b65ec7c63c5544b6456f188c8c5999ce24`.

Acceptance is bounded to the original 98 worktrees and 103 branch names. Opaque caches are preserved privately outside Git; cache space is not reclaimed. No retirement had occurred when this amendment was accepted.
