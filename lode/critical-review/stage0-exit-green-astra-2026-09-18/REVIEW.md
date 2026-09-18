# Stage 0 exit GREEN — independent Astra review

**REJECT** candidate `81f149d87027029a75ba4d03c4661cb78877cbbc`, including
`074db5af682b3b2c88ca078c4fc3c62a0fa7af2a`, against accepted red parent
`a57d97140483521548a7b16696d2404a63ec10ad`.

All **14 frozen leaves pass**. This review neither reopens the accepted red nor
adds leaves. The defects below concern the production full-census obligations
already stated in `STAGE0-EXIT-FINITE-RED-DESIGN-2026-09-18.md`: no fixture-scope
CLI override, current physical discovery, exact membership, authorized control
ownership, and source-bound open dependencies.

Authority order: CURRENT STEERING in the five-language goal; finite-red protocol;
accepted finite-red design; remaining goal and Phase 8 authority. S1, CABOL R19,
the held-test packet, and all language semantics remain outside this change.

## Blocking findings

1. **The production CLI accepts a one-row fixture as full closure.**
   `scripts/test/family/check_locked_surface_stage0_exit.py:402` selects fixture
   validation solely from a candidate document's `stage0_exit_census` key.
   `main` calls this dispatch without a full-scope restriction at line 426.
   Passing the unchanged L03 input through `--ledger` exits **0** and prints
   `accepted: true`, `rows: 1`, with null closure counts/provenance. The design
   explicitly reserves these small envelopes for the callable test seam and
   forbids a candidate-selected production scope. Preserve the callable leaf
   behavior; require the normal CLI to authenticate the full closure.

2. **Physical and control membership are not enforced.**
   The full checker derives only the old pinned tree at lines 312–339. It never
   compares current physical discovery. In a separate disposable probe clone,
   adding and tracking `src/stage0_review_unowned.mli` still produces exit **0**.
   Changing `src/backend/residual_c01.mli` also leaves acceptance unchanged.
   Moreover, the checker looks up rows by ID without validating their `path`.
   Changing only `shared:.envrc`'s path to `Makefile` leaves 3,294 IDs but only
   3,293 distinct paths and still exits **0**. At lines 381–395, an empty
   `control_paths` list also passes; required control membership, owner,
   disposition and open impact are not checked. Enforce actual path identity,
   current closure and the exact authorized control set. The candidate's three
   control records have correct blob/SHA values, but their evidence references
   say only `working-tree:`; bind them to real committed provenance as required
   by the design.

3. **Deleting an R2 dependency's ID disables all obligation validation.**
   At `scripts/test/family/check_locked_surface_stage0_exit.py:163`, a dependency
   without a nonempty `id` is skipped. Replacing the normalized dependency on
   `cardalog:docs/family-site/cardalog.html` with `{}` still exits **0** on the
   full CLI. Historical spelling must not provide a bypass for the 406 records
   that this package must normalize. Authenticate those records and reject lost
   row binding, provenance or required fields.

4. **330 normalized R2 questions do not cite a source construct or edge.**
   The 406 old values are preserved, and 76 occurrence-host obligations include
   real occurrence IDs/spans. The other **330** questions are one identical
   template with only language and path substituted. They refer to “its recorded
   source/build/reference edge” without identifying that edge. Examples are
   `migration-ledger.json:124854`
   (`cardalog:docs/family-site/cardalog.html#r2-0`) and line 152586
   (`pascard:examples/family/contracts/FC01-vesting/pascard/claim.pascard#r2-0`).
   The accepted 406-dependency rule explicitly requires the relevant actual
   construct/edge and unresolved fields. A path/hash makes the document identity
   exact, but does not supply that missing evidence. Complete these existing
   obligations from pinned source evidence, preserving unknown semantic facts.

The reproductions are inspection probes of these accepted requirements, not a
new semantic leaf matrix. No production file or frozen test was edited.

## Independent checks

A fresh `git clone --no-hardlinks --no-checkout` of the controller was checked
out detached at the exact candidate under:
`/private/tmp/stage0-exit-green-review-astra-20260918/repo`.
It remained clean. Physical mutation probes used a second clone, `probe-repo`.

These commands ran sequentially in the clean clone with
`PYTHONDONTWRITEBYTECODE=1`. No heavyweight language build ran.

| Exact command | Exit and outcome | Seconds |
|---|---|---:|
| `timeout 60 make test-locked-surface-stage0-exit` | 0; L01–L14 pass, receipts match the author's leaves | 1.167 |
| `timeout 60 make test-locked-fc01-sources` | 0; three tests and five fixture comparisons pass | 0.597 |
| `timeout 60 python3 -m unittest -q scripts/test/family/test_locked_surface_migration_ledger.py` | 0; unchanged 61 tests pass | 45.570 |
| `timeout 60 python3 scripts/test/family/check_locked_surface_stage0_exit.py --repo .` | 0; submitted full ledger accepts | 4.173 |
| `timeout 60 make audit-locked-surface-migration-stage0` | 2; strict/open, 8,376 stderr lines | 0.875 |
| `timeout 60 make audit-locked-surface-migration-ledger` | 2; strict/open, 33,797 stderr lines | 1.008 |
| `git diff --check a57d97140483521548a7b16696d2404a63ec10ad HEAD` | 0 | 0.473 |
| `git status --porcelain=v1` | 0; empty before and after | — |

Every CLI probe has a 60-second cap. The one-row fixture, duplicate path, empty
controls, unbound R2, newly tracked consumer and current-source drift all falsely
accept. As a positive enforcement control, changing a new row's `old_sha256`
to zeroes correctly rejects with exit 1. `check_full_cli.py` and
`cli-probes.json` retain exact mutations, argv, exits, streams and timing.

Portability passes: an OS sandbox denied reads of the entire external
`/private/tmp/stage0-exit-finite-red-design-20260918` directory. A direct manifest
read failed with `PermissionError`; both the focused target and full CLI still
passed. No shared evidence was renamed, deleted or changed.

## Verified candidate facts

The independent verifier rebuilt the source-root union from actual Git objects,
then compared exact sets and all source identities with the authenticated
manifest. It confirmed **3,294 paths = 2,282 historical + 1,012 additions**, pinned
to `caa84da9093edd1ffbfffd49c20704b1cf8b72c0`. Every submitted path has an owner
and disposition; the two new control paths are also present in control metadata.

All historical row fields retain their exact values except the intended **406
open dependencies**: 171 CardaLog and 235 PasCard. Each retains its complete
prior value, stable row/index ID and owner. All **3,294 baselines remain open**.
New rows preserve the manifest's source-derived inclusion evidence and leave
route, purpose, ABI, grammar and runtime facts unresolved. No source-name
semantic inference or hidden generated semantic oracle was found.

The unchanged authority/catalog bytes authenticate **866 occurrence records
across 76 host rows**. Every occurrence retains the matching enrolled host path
and row ID. The candidate's new-source byte count, SHA-256, Git blob and pinned
reference all match; the final added-identity fix is effective.

The full diff is only the Makefile checker binding, new dedicated checker and
ledger. The old checker, all old tests, L01–L14, frontends, authority/catalog,
fixtures and held packet are unchanged. Broad failure semantics remain strict;
both fresh broad stderr streams match the supplied GREEN evidence byte-for-byte.
They do not establish final migration closure.

The ledger grows from **10,818,856 to 22,541,729 bytes**. The new rows carry the
accepted manifest's inclusion witnesses verbatim in `baseline_evidence`; these
account for 5,887,756 bytes in compact JSON alone. Prior dependency detail is
also intentionally retained. Size alone is not a rejection reason under this
design. The mechanical verifier provides reviewable set/field comparisons.

## Retained evidence and preservation

Independent evidence: `/private/tmp/stage0-exit-green-review-astra-20260918/`.
The index binds 64 files, including all command records, transcripts, mutation
inputs, verifier code/results, immutable-checkout snapshots and controller
preservation hashes. Repository object stores are excluded from the file index.

| Artifact | SHA-256 |
|---|---|
| Supplied GREEN `receipt.json` | `34e70f532073e4912fec0cd00004e4c615f320387bc8d95167ee76bcd35338c8` |
| Supplied GREEN `evidence-index.json` | `5e71a5f54394f314b62113c5c12a65abdc6b653aed81d638e799ee56c7d7415f` |
| Accepted `closure-manifest.json` | `4ad95f1ff51fd937d1a516b7a2b76750025c8c7c9c2c766626e71080fc5a9c23` |
| Independent `commands.json` | `4c7223db9654651400c32c691e0be4fc10089c7925b7c75740f9d35d80839988` |
| Independent `cli-probes.json` | `60625c483873fe8adc9be2c1a5fc077a82a2bb56f7b2214c4195aeba5234ae41` |
| Independent `verification.json` | `3ded5fc1b18b9c4e4f25c4ee382481124f3958555800ef6accf8f4b19462ea66` |
| Independent `evidence-index.json` | `62c627a1f301cf0e365a68f15637f7e14578346bb214fa28002e511fc3cdaa7e` |

All 14 files in the supplied GREEN evidence index passed byte-count/SHA checks.
The controller branch was `integration/four-language-completion-20260908` at
`5314a29f7c7de6ea369167fb5f253006674764e5` before this review-only commit.
The dirty controller ledger and both untracked
`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.{goal,plan}` retain their original
bytes. Only this new review file is staged and committed. Nothing was pushed.
