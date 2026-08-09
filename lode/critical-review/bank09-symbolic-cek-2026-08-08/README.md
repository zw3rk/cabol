# Bank-09 Wave-10 symbolic CEK — deferred evidence closeout

**Date:** 2026-08-08

**Classification:** **DEFERRED**

**Controller branch:** `audit/2026-06-17-findings`

**Goal base:** `8ef92f55464169db818ca57c8eb092d2bfcc4d4c`

Wave-10 tested whether proof-carrying symbolic naming could make the exact
bank-09 CEK proposition tractable. It did not reach the hypothesis test. The
synthetic prerequisite failed its resource-containment and acceptance gates,
so H1 remains **deferred, not falsified**, and H2 was correctly skipped.

## Decision

No Stage-1A implementation is accepted or merged. There is no bank-09 named
root equality, exact 3x2 congruence theorem, `.prop`/`.exec` bridge, or symbolic
CEK soundness result. The only durable output is this evidence boundary.

The earliest failure is the resource prerequisite. The proposed wrapper does
not prove that it finds and kills a descendant after that descendant escapes
the original process group, and exception paths after process launch are not
fail-closed. Its self-test covers only an in-group child. Independent review
also counted eight pre-launch wrapper ledger records against a cap of six. The
last record contains three sequential Lean invocations, all reached, so the
literal heavyweight-command count is ten: nine launched Lake/Lean commands
plus one pre-launch empty-executable failure. Recorded wrapper elapsed time was
6.795200542 seconds, below the 900-second aggregate-time cap, but the command
cap had already failed.

The generated Lean core is also unaccepted:

- its successful core olean predates the final source; the post-failure source
  was neither built nor checked;
- the final equality construction has the wrong `Eq`/`Eq.refl` shape;
- `addDecl` exceptions are collapsed into semantic rejection rather than the
  required specific kernel-check reason;
- negatives use separately named mutant functions instead of holding the
  generated root/name/hash fixed;
- the advertised shared-node theorem is the tautology `node = node` and does
  not prove dependency from the generated root;
- provenance/import, complete-dependency, alpha/reordering determinism, and
  authoritative `collectAxioms` gates are absent; and
- candidate selection may reselect size-one free variables, so the 128-node
  loop lacks a demonstrated progress invariant.

These defects are enough to reject Stage 1A independently of any bank-09
scaling question. They do not show that symbolic naming cannot work.

## Stage 0 anchor

A stale cached `Prepared.olean` was rejected because it belonged to a different
fixture. The controller observed an ordinary clean `Optimize.main` build of
`CabolBlaster.Prepared` hit its hard 300-second wall-clock cap. That timeout's
raw transcript was not retained and is not claimed as dossier-contained raw
evidence. A fresh specialized, independently generated bank-09 anchor did
build. Its exact source, oleans, Lake traces, manifests, and losslessly
compressed body representation are preserved in `evidence/stage0/`; the
separate inspection facts below are controller-observed where the inspection
transcript itself was not retained:

- proposition:
  `CabolBlaster.Prepared.applied_bank_09_twin_bank_double_satisfaction_defect.prop`
- type:
  `CardanoLedgerApi.V3.ScriptContext → PlutusCore.UPLC.CekMachine.State`
- tree size / approximate depth: `13645` / `146`
- body representation: `4456457` bytes,
  SHA-256 `5b9034e68bee672fbb71030e8b4e6afc5878cdb8c8c9875b0dc2d0063ab35917`
- `Prepared.olean`: SHA-256
  `9385d35f3abef00429e19e6b52075c8f0953c6d2ee8734794e0bb2df1ba76005`
- anchor axioms: `propext`, `Classical.choice`, `Quot.sound`
- witness axioms: `propext`, `Quot.sound`
- frozen baseline allowlist: `propext`, `Classical.choice`, `Quot.sound`
- pinned revisions: PlutusCore
  `0cc9b4604afc33eb3df9c1d44faeeadf63044869`, Blaster
  `402f6d22c1fc42e6e26255faac77e15b2450e4ab`, CardanoLedgerApi
  `577e3eb03b5be09354cfdb1c0d0c12e9e16541a0`, Lean `4.24.0`

This is an anchor only. It is not an accepted named-root theorem or a product
closure result.

## Luna dispatch and disposition

The prescribed Luna workhorse was dispatched through its primary Copilot
adapter with model `gpt-5.6-luna`, implementation mode, and high effort. That
adapter exited 1 immediately because its monthly quota was exhausted. The
same work order was then dispatched through the available Codex Luna adapter;
it ran to completion and honestly returned `PARTIAL/FAIL`, with no commit.

The failed worktree remains separate at
`/Users/angerman/Projects/zw3rk/cabol-w10-symcek-core` on branch
`blaster/harden-w10-symbolic-cek-core`. Its untracked files are preserved under
`evidence/failed-source/` for diagnosis only. They are not product code and
must not be copied or merged as an implementation.

## Gate outcome

| Gate | Outcome |
|---|---|
| Stage 0 exact independent anchor | PASS, specialized anchor only |
| Stage 1A escaped-PGID containment | FAIL / untested by self-test |
| Stage 1A heavyweight command cap | FAIL: 8 wrapper records; 10 literal commands |
| Stage 1A accepted proof-carrying core | FAIL |
| H1 bank-09 named-root equality | SKIPPED after Stage 1A failure |
| H1 exact 3x2 theorem | SKIPPED |
| H2 symbolic CEK soundness | SKIPPED by fail-fast law |

## Smallest next prerequisite

Any future retry must start from a fresh Stage 1A and spend its first bounded
commands on two red/green wrapper tests: an actual descendant that calls
`setsid`/changes process group, and an injected wrapper exception after launch.
Both must demonstrate descendant cleanup before any Lean fixture or bank-09
command is permitted. Then rebuild the synthetic root from scratch under a
strict six-command ledger, with fixed-root negatives, provenance checks,
root-dependency evidence, determinism, and authoritative axiom collection.

## Evidence integrity

`evidence/DIGESTS.txt` records SHA-256 and byte count for every exact evidence
file. `evidence/stage0/controller-observations.json` distinguishes preserved
raw artifacts/traces from controller-observed facts whose transcripts were not
retained. The fallback Luna stderr is stored losslessly as gzip; its uncompressed
source was 4,107,456 bytes with SHA-256
`3372737c14c2d9a72786651c013d2f2b75efe3c448abd758e0a69d3a61deb377`.
Model responses are process evidence, not formal proof evidence.

## Claim boundary

- `productClosed`: `24/24 unchanged`
- `universalLiftRebuild`: `6/7 unchanged`
- `bank09UniversalLift`: `trusted-digest-only`
- `freeLeaf`: `hard-deferred-by-proof`
- symbolic CEK engine: `toy-only; no accepted engine`
- `.prop`/`.exec` bridge: `absent`
- `newValidOrFalsifiedClaim`: `false`
