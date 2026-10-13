# Midnight cleanup and unification plan

Unify Midnight development around CABOL's existing direct ZKIR compiler,
preserve the evidence of deployed contracts and unfinished work, and retire
redundant local worktrees and branch names. The existing integration checkout
remains the shared source of truth. One isolated Midnight worktree will remain
for the next native development slice.

The user requested this plan, an independent Astra subagent review, and
execution through a workflow with Luna handling mechanical work on 2026-10-13.
That request authorizes the bounded local cleanup below. It does not authorize
pushes, new deployments, compiler semantic changes, or a ledger version upgrade.

## Established native route and current continuation

The canonical route is CABOL source to CABOL execution IR and ZKIR, followed by
official ZKIR serialization and key generation, CABOL's executor, and the
Midnight proving and transaction SDKs. The direct backend became the default
on October 2. Compact remains useful as a reference compiler.

| Milestone | Established result | Record |
| --- | --- | --- |
| October 1 G4 | Native compactc-free bulletin-board deploy, post, rejection and clear on local devnet | `../midnight-direct-fullcycle-2026-10-01/EVIDENCE.md` |
| October 2 G5 | Native compactc-free complete cycle on public preprod; blocks 2796106, 2796110 and 2796114 | `../midnight-g5-preprod-direct-2026-10-02/EVIDENCE.md` |
| October 2 R7 | Native 512-unrolled contract deployed on preprod at block 2800696; first call rejected by the proof server | `../midnight-onchain-r7-native-2026-10-02/EVIDENCE.md` |
| October 4 product qualification | Installed compiler and 42-step local-devnet workflow qualified at candidate `0658ea07d`; later installed-product preprod gate incomplete | `../../MIDNIGHT-PRODUCT-WORKFLOW-STATUS.json` |
| October 6 MRE | M1, M2a, M2b and M3 testable scope landed; Rust preimage extension and M4/M5 remain | `../midnight-membership-reverse-eng-2026-10-04/WO-MAP-EMISSION-E1-E6.md` |

The G5 deployed source at `c45461eae` hashes to
`cf03713dd50d196aac6dfbe90e47cf662dfcdb560e4122243a1304e30fea6ac2`.
The current example has changed; preserve the historical source separately.
The earlier G5 success and later installed-product preprod limitation describe
different candidates and remain distinct.

The next implementation task is the existing MRE work order: finish the Rust
adapter transcript extension, resolve the claimed ledger-cell binding gap,
capture an asymmetric key, add the wide-value builder check, then finish M4
replay/goldens and M5 real completion gates with the opt-in flag. Cleanup records
these tasks without implementing or qualifying them.

## Scope and ownership

The initial review scanned 408 registered worktrees and 627 local branches.
It identified 98 October Midnight branches and associated worktrees, plus five
older Midnight feature or scratch branches. The October branches comprise 11
ancestors of the reviewed integration head, 74 fully patch-equivalent branches,
and 13 partly equivalent branches. Their final product implementation files are
present in the integration checkout.

The executable scope is an explicit allowlist of those 98 October worktree paths
and 103 existing Midnight branch names, captured with full object IDs. Refresh
their state before executing; newly created or changed branches are retained
pending examination. Never infer deletion permission from a name substring.
The integration checkout, unrelated family worktrees, detached worktrees,
temporary worktrees of other tasks, and all other branches stay outside the
cleanup allowlist.

`INPUT.json` beside this plan is the durable execution input. It was derived
from the main review's `worktrees` array, not the 99-entry broad candidate list.
Assert exactly 98 paths and 103 refs, uniqueness, expected repository membership,
and explicit exclusion of the integration checkout and `cabol-r4cl-res01`.
Record and verify the plan, accepted Astra review and input file SHA-256 values
before mutation and on resume. Changing any input requires renewed review of
the changed scope; it never expands the allowlist implicitly.

| Role | Work | Mutation boundary |
| --- | --- | --- |
| Controller | Plan, workflow state, verification, serial integration and Git retirement | Named task files and exact reviewed Git refs/worktree paths |
| Astra `gpt-6-astra` | Independent plan review, especially preservation and destructive-operation rules | Read-only; writes its review only in this dossier |
| Luna `gpt-6-luna` | Byte-preserving file recovery and focused living-document reconciliation | One isolated cleanup worktree; no branch/worktree deletion, pushes, deploys or compiler edits |

Use an explicit branch `midnight/cleanup-unification-20261013` and isolated
worktree `cabol-midnight-cleanup-unification-20261013`. Execute Luna authoring
steps sequentially in that worktree. The controller verifies and integrates
only the resulting task commits. Preserve staged and unstaged work in the
integration checkout and every unrelated worktree.

## Workflow execution

Use a resumable repository-local workflow with durable phase results. Astra
reviews this plan before execution. Record the actual Astra and Luna identities;
never substitute another model silently. Luna receives bounded recovery and
documentation tasks. Deterministic controller checks govern retirement.

The workflow state records exact input refs, recovered-file source and destination
hashes, original status, archive refs, completed actions and retained paths with
reasons. A resumed phase verifies existing outputs rather than repeating writes
or destructive operations. Each operation fails closed on mismatched input.
Use one result record for this task, not a new general campaign framework.

### Phase 1 Capture and preserve the inputs

1. Refresh HEAD, selected refs, worktree registration, locks and porcelain state.
   Keep the original review snapshot as historical evidence and capture the
   actual execution snapshot. Check for processes using a candidate worktree;
   do not stop or signal them.
   Inspect directories without following symlinks. Skip shared Git metadata,
   never dereference ignored dependency links, and retain unexpected special
   files or links unless their disposition is explicitly established.
   `INPUT.json` also names five known generated `build/` output symlinks with
   their exact `/nix/store/` targets. Preserve this public link provenance;
   verify each link still matches before retirement. Git may unlink these
   known output links while removing a worktree. Do not traverse or delete
   their store targets, and retain any different or new link.
2. Create an archive ref at each selected branch's exact tip under
   `refs/archive/midnight/20261013/<original-branch-name>`. Verify the ref reads
   back to that object ID. An existing matching ref is reusable; a different
   value is a blocker. Never overwrite an archive ref.
3. Inventory untracked and ignored files in each removal candidate. Public
   evidence is recovered into the repository. Unknown or potentially private
   files retain their source worktree unless their preservation is established.
   Preserve ignored cache directories opaquely outside Git at the sibling
   `cabol-midnight-archive-20261013/ignored/<worktree-name>/<relative-cache-root>`.
   Record rename intent before moving each actual directory, reject symlinked
   roots, collisions and cross-device moves, and verify the same device/inode
   after atomic rename. Keep the archive private (mode 0700); do not read or
   publish its contents. Preserve uncertain files inside caches as well.
   Names alone do
   not classify `build/`, `SCRATCH/`, `.scratch/`, `.claude/`, `.zcode/` or `.grok/`
   as disposable: inspect their files and preserve unique notes, reports, logs
   and other continuation evidence before removal.
4. Copy only explicit public artifacts. Never commit wallet storage, seeds,
   passwords, credentials or unknown private witness/preimage data. Current
   ignored build and scratch roots in the integration checkout are not deleted.

### Phase 2 Recover the historical records with Luna

Recover these five missing result files unchanged into their original paths
under `lode/midnight-product-work-orders/`:

| File | Original commit |
| --- | --- |
| `H-digestif-native-provider-execution-result.json` | `5ed8ae22ffd6d43f8914d34f2b9eeb4818a99bb4` |
| `H-digestif-native-provider-execution-result-2.json` | `1eea2d292aa2cafcbc497c3b2b9f037904665fa2` |
| `H-wallet-replay-observation-glue-result.json` | `001eeb5dc98be177ab8a14b14ccc492162f5d80a` |
| `H-wallet-replay-observation-revise-result.json` | `6443a5262c36b389381718f56cf2d4f915fe7b75` |
| `H-wallet-replay-count-elapsed-result.json` | `b4c5d9d8db8158388b91b31c5d94fbd6fbf98946` |

They record stopped provider attempts and superseded wallet review stages. Their
status remains historical; do not convert them into present readiness claims.

Recover the 13 absent public raw supporting files from the gates-final,
gates-second and publication-review worktrees into their original dossier paths.
The other nine untracked files are identical to existing integration copies;
verify those comparisons again and preserve their source metadata in the result.

Promote the essential MRE public captures and original reviews into
`lode/critical-review/midnight-membership-reverse-eng-2026-10-04/captured/`,
preserving relative paths. Include op tables, normative C0-C3 sources and
generated IR/contract descriptors, scenario transcripts and rejection logs,
M1/M2a/M2b/M3 original reviews and reports, and original verification reports.
Preserve the original inventory unchanged; add source/destination hashes to
this task's result instead of rewriting old checksums. Exclude harness metadata,
dependency installations, compiled caches and unknown private data. Keep the
tracked 221-line `M3-ENCODER-REPORT.md` unchanged; the shorter scratch
reconstruction is a separate historical record.

Preserve G4/G5 public run logs, public proof blobs, deploy source pins and the
exact deployed G5 CABOL source in their existing dossiers. Existing G4 and R7
tracked harnesses remain unchanged. Private preimages and wallet directories
remain in existing ignored storage. Recover the September 16 ZCode Midnight
research notes as dated references after checking their contents; they establish
Minokawa context, not a prior MinoCrab implementation.

Every recovered file must match its original bytes and SHA-256. A present,
different destination is a conflict, never an overwrite. Luna commits only
named recovery files using the configured user identity and no attribution
trailers. The controller independently checks the commit paths and hashes.

### Phase 3 Reconcile the living handoff with Luna

Make `lode/MIDNIGHT_NEXT.md` the concise current continuation point. It links to
the existing deployment, product and MRE dossiers and states the native route,
its exact established examples, current limitations and next bounded task.
Replace its obsolete S1-S7/upstream-watch guidance with current facts. Git
history preserves the prior text.

Update affected statements only in:

- `lode/STATE.md`: native deployed capabilities, qualification scope, current
  map status and the reality of scratch evidence dependencies.
- `lode/CURRENT-LIMITATIONS.md`: recorded G5 completion and the superseded
  phantom map-membership premise, while retaining real remaining gates.
- `lode/GAPS.md`: close only the duplicate-wire and DATA-width issues already
  fixed by M2b; retain DATA identity/transcript and other unfinished capability.
- `lode/MIDNIGHT-PRODUCT-WORKFLOW-STATUS.json` and
  `H-remaining-gates-current.json`: distinguish historical qualified candidate
  from current native continuation and remove contradictory current pending
  summaries; preserve historical evidence objects and exact pins.
- `lode/SESSION-2026-09-30.md`: append a short pointer to the current handoff;
  keep its original dated conclusions historical.
- `USAGE.md`: correct only a demonstrably stale invocation or route description.

Do not rewrite original external reviews, recorded runs, failure logs, hashes,
test counts or receipts. Do not edit compiler source, tests, goldens, Nix pins,
public language syntax or runtime behavior. Validate Markdown links, JSON
parsing, diff whitespace, historical record preservation and the named-file
diff. Documentation-only work does not require compiler or semantic suites.

MinoCrab is an experimental direct-ZKIR Rust eDSL at
`https://github.com/sig-net/minocrab`; its inspected manifest uses ledger-v9 and
ZKIR-v3. Record a bounded future comparison of one shared contract under matching
versions. CABOL's recorded ledger-v8 deployment pins stay unchanged. Minokawa is
the LFDT project hosting Compact at `https://github.com/LFDT-Minokawa/compact`.

### Phase 4 Verify and integrate serially

The controller verifies recovered hashes and immutable historical records,
reads Luna's final documentation diff, and confirms that no executable source,
test, golden, lockfile or unrelated path changed. Integrate the named task
commits serially. If the integration branch advances, reconcile task-specific
text changes faithfully and rerun the affected document/file checks; do not
reset, stash or overwrite another task's changes.

The executable-source restriction applies to production implementations and
live tests. It expressly permits unchanged historical probe `.py`/`.mjs` files,
captured `.compact`/`.zkir` sources, public proof binaries and deployed CABOL
source under the allowlisted evidence dossiers. Those are archived inputs and
are not added to build or test declarations.

Before every shared-checkout commit or integration operation, check
`MERGE_HEAD`, `CHERRY_PICK_HEAD`, `REVERT_HEAD`, `rebase-merge`, `rebase-apply`,
`sequencer` and `index.lock` through Git's actual paths. Retain any unrelated
in-progress operation. Compare the index and working state of task paths;
never commit an independently staged change. Use explicit commit paths and
verify unrelated index entries before and after. If unrelated work advances,
stop the conflicting integration operation and continue independent recovery.

Before retirement, every selected original tip remains reachable through its
verified archive ref. Recovered public evidence must be committed in the
integration checkout. Record exact integration commits in the workflow result.

### Phase 5 Retire redundant worktrees and branch names

For each allowlisted October worktree, immediately recheck its registration,
exact branch and HEAD, locks, working state and process use. A changed HEAD,
new file, tracked edit, lock or active process retains the worktree with an
exact reason; it does not trigger a force removal or a broad cleanup.

Use a bounded complete process/open-file inventory, including cwd, executable
and open-file use. Fail on incomplete coverage of a candidate filesystem. A
precisely identified warning for an inaccessible unrelated SMB mount may be
excluded only after verifying its reported device and mount path cannot cover
any candidate; record that exclusion. Other warnings or failures retain the
candidate. Recheck after preserving ignored caches and before Git removal.

Identical or recovered public untracked files may be removed from the source
worktree only after their committed destination is hash-verified. Then use
`git worktree remove <exact-path>` without `--force`. If ignored artifacts or
Git refuse normal removal, diagnose that candidate and retain it unless the
preservation rule is satisfied. Never use `rm -rf` on a worktree.

Immediately before each source-file unlink, require its current bytes and file
type to match the preserved source record and committed destination, with
no-follow checks. Re-enumerate untracked and ignored files after those explicit
unlinks and immediately before `git worktree remove`; inspect newly appeared
files even when Git's ordinary porcelain omits them. A new unknown ignored
file retains that worktree. No removal proceeds from the original inventory
alone. Check the worktree's own in-progress Git operations as well as locks.

Delete only the redundant allowlisted October branch names once no worktree
uses them, their exact tip matches the execution snapshot and archive ref,
and the preserved source/evidence disposition is verified. Use compare-and-swap
ref deletion (`git update-ref --no-deref -d <branch-ref> <expected-object-id>`) so a newly
advanced branch cannot be deleted. This also covers cherry-picked branches
that ordinary `git branch -d` would classify as unmerged. Preserve the three
legacy field/direct/integrated branch refs as forensic archives. The support
and R12 scratch branches can be retired only after the same archive and
absorption checks.

Do not run a broad prune over the repository's other worktrees. Keep the newly
created Midnight cleanup worktree as the single active Midnight task checkout.
After integration, rename its branch to `midnight/native-zkir-next` only if that
name is free and bring it to the integrated head without disturbing dirty state.

### Phase 6 Verify the final state and hand off

Check that recovered file bytes match, required original history is reachable,
retired paths are absent from Git's worktree registry, retained paths and reasons
are complete, and unrelated refs/worktree state have not been changed by this
workflow. Validate the living handoff's relative links and structured records.
Record the exact Astra review, Luna task identities, commits, retirement counts,
remaining worktrees and any exceptions in one `RESULT.json` in this dossier.

The outcome is one active Midnight checkout and one accurate current handoff,
with original public deployment/review evidence committed and legacy proof
history recoverable. A retained active, locked or unknown-data worktree is an
explicit exception, not deleted to manufacture a clean count. No current
compiler release or fresh network qualification is claimed by this cleanup.

## Recovery and failure rules

- Resume from completed, hash-verified workflow phases. Preserve partial
  outputs and report exact failures; do not rerun successful mutation steps.
- Restore an archived branch with `git branch <restored-name> <archive-ref>`;
  recreate its checkout with `git worktree add <path> <restored-name>`.
- Restore opaque caches only into an absent destination in that recreated
  checkout, using the source-to-archive mappings in `RESULT.json`. Verify the
  recorded device/inode before reversing the rename; never overwrite a new
  cache or traverse its contents. Cache space is preserved, not reclaimed.
- A differing destination, moved source, failed comparison, active worktree or
  unexpected ref is a bounded candidate failure. Continue independent recovery
  and documentation work and retain the affected object.
- Bound file inventories and Git subprocesses. Run model workers sequentially;
  do not launch heavyweight builds or proof jobs for this document cleanup.

## Acceptance checks

1. Astra independently reviews this concrete plan; material findings are fixed
   before execution and the exact verdict is retained.
2. Luna performs the mechanical recovery and living-document work in isolation;
   actual model identity and authored commits are recorded.
3. Five missing result records and 13 raw supporting files are committed unchanged,
   or any changed source is retained with its exact exception.
4. Essential MRE capture/review material and G5 public deployment/source/proof
   evidence have durable repository locations with original provenance.
5. Current handoffs accurately distinguish deployed native capability, historical
   product qualification and the remaining map work.
6. Redundant Midnight worktrees/branches are retired through exact guarded Git
   operations; original tips remain recoverable and unrelated work stays intact.
7. Focused byte, ref, document and JSON checks pass. No semantic, release or
   network qualification claim is inferred from these checks.
