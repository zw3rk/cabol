# Stage 0 exit GREEN correction — independent Astra review

**REJECT** candidate `f785618b7e666b5975073f74eb109b35ef5b40ce`.
Reviewed the full range from accepted red
`a57d97140483521548a7b16696d2404a63ec10ad` and the correction range from
`81f149d87027029a75ba4d03c4661cb78877cbbc` in a fresh, detached clone.

Authority: CURRENT STEERING; finite-red protocol; accepted finite-red design;
`STAGE0-EXIT-GREEN-CORRECTION-2026-09-18.md` at `ee0bc3a04`; remaining goal and
Phase 8 authority. This review does not reopen the accepted red or add finite
leaves. The findings below reproduce remaining parts of the four authorized
production-gate defects. Stage 1 remains closed.

## Remaining blockers

1. **Physical identities remain separable from their rows and immutable pins.**
   `check_locked_surface_stage0_exit.py:397` checks the path set, but the loop at
   line 407 never compares each row's `path` with its expected path. Swapping
   only the paths of `shared:.envrc` and `shared:Makefile` preserves the unique
   set and the full CLI still exits **0**, `accepted: true`.
   At line 469, current bytes are compared only with the mutable index. Changing
   `src/backend/residual_c01.mli` rejects while unstaged, but `git add` of those
   same bytes makes the full CLI exit **0** without changing any ledger pin.
   Enforce the exact ID/path binding and compare current identities with the
   authenticated immutable identities, including the authorized control updates.
   Evidence: `cli-probes.json`, cases `swapped-paths`, `worktree-source-drift`,
   and `staged-source-drift`.

2. **Normalized R2 validation still has a historical-spelling bypass and does
   not authenticate provenance.** At checker lines 187–190, a missing ID is
   accepted when the candidate supplies another nonempty work-package label.
   Replacing the dependency on `cardalog:docs/family-site/cardalog.html` with
   its exact `prior_dependency_detail` exits **0**. This removes the normalized
   ID, row binding, question, and source provenance together. The expected 406
   records must be identified from the pinned historical rows and indices,
   rather than from the candidate's classification. Separately, setting only
   `evidence_source` to `unrelated:not-a-git-source`, or only the stable ID to
   `some-other-row#r2-9`, also exits **0**. Nonempty strings do not authenticate
   the required row-specific ID and Git/source binding.
   Evidence: `r2-prior-spelling`, `r2-forged-evidence`, and `r2-wrong-id`.

3. **All 330 non-occurrence questions still lack an actual construct or edge.**
   The mechanical comparison proves that every correction is the old rejected
   template followed only by `Pinned evidence edge: <old_blob_reference>.`.
   Replacing language, path, and that reference produces one identical template
   for all 330 records. A Git reference to the same whole file adds identity,
   not the required source construct or source/build/reference relationship.
   This includes the previously cited CardaLog HTML and PasCard FC01 claim
   records. Their pinned source bytes are retained independently for inspection.
   The checker also treats the row's hash as an evidence token at lines 306–309;
   replacing the entire question with that hash exits **0**.
   Evidence: `non-occurrence-questions.json`, `verification.json`, and
   `r2-question-only-hash`. Complete these existing obligations from actual
   pinned source evidence while preserving unresolved semantic fields.

The unchanged baseline accepts. The fixed cases now reject with exit 1: the
L03 fixture through the production CLI, a duplicate path, newly tracked source,
unstaged source drift, missing controls, deleted control owner/disposition/open
impact, uncommitted or nonexistent control provenance, an empty R2 record,
each individually deleted required R2 field, and an altered added-row hash.
The 26 retained CLI probes inspect the accepted requirements; they are not a
new semantic leaf registry.

## Correction-red evidence is masked

At exact correction-red commit `d656594457903a91388d5051e502c9e9dbdaa681`,
`timeout 60 make test-locked-surface-stage0-exit-full` exits 2 with **two**
failures: fixture scope and empty controls. The other five tests pass solely
because the newly changed Makefile no longer matches the ledger's control pin.
Their production stderr is exactly:

```text
authorized control path identity drifted: Makefile
```

A recording wrapper returned every subprocess result unchanged and retained
all seven input documents and diagnostics in `red-call-diagnostics.json`.
There was no timeout, import failure, or missing fixture. The broad
`assertNotEqual(returncode, 0)` at test line 57 accepts this unrelated failure.
The author's retained run reports four failures and does not reproduce the
immutable red commit. The correction regressions therefore do not establish
all four intended defects without a fixture artifact. The accepted L01–L14
inputs and assertions remain untouched.

## Independent validation

All commands below ran sequentially with `PYTHONDONTWRITEBYTECODE=1` in
`/private/tmp/stage0-exit-green-r2-review-astra-20260918/repo`.

| Exact command | Exit / result | Seconds |
|---|---|---:|
| `timeout 60 make test-locked-surface-stage0-exit` | 0; L01–L14 pass | 0.908 |
| `timeout 60 make test-locked-surface-stage0-exit-full` | 0; seven tests pass | 34.372 |
| `timeout 60 make test-locked-fc01-sources` | 0; three tests and five fixtures pass | 0.386 |
| `timeout 60 python3 -m unittest -q scripts/test/family/test_locked_surface_migration_ledger.py` | 0; unchanged 61 tests pass | 35.054 |
| `timeout 60 python3 scripts/test/family/check_locked_surface_stage0_exit.py --repo .` | 0; submitted ledger accepts | 3.363 |
| `timeout 60 make audit-locked-surface-migration-stage0` | 2; strict/open, 8,376 stderr lines | 0.740 |
| `timeout 60 make audit-locked-surface-migration-ledger` | 2; strict/open, 33,797 stderr lines | 0.777 |
| `git diff --check a57d97140483521548a7b16696d2404a63ec10ad HEAD` | 0 | 0.167 |
| `git status --porcelain=v1` | 0; empty after checks | — |

Both broad stderr streams match the author's final evidence byte-for-byte.
They do not establish final migration closure. No heavyweight build ran.

Portability passes: an OS sandbox denied all reads under the external
`/private/tmp/stage0-exit-finite-red-design-20260918` evidence directory. A
control read failed with `PermissionError`; the frozen target and full CLI
both passed under that same sandbox, each with a 60-second cap.

## Verified preservation and scope

The independent verifier used Git archives, the authenticated manifest, and
object-level JSON comparisons. It confirms:

- **3,294 unique paths = 2,282 historical + 1,012 additions**, with all manifest
  source SHA-256 values, byte counts, Git blobs, and references matching.
- All historical fields remain equal except the intended **406** normalized
  dependencies: 171 CardaLog and 235 PasCard. Their complete old values remain
  in `prior_dependency_detail`; current records have the required fields and
  correct stable IDs, owners, and source pins. This does not cure the gate
  bypasses above.
- All **3,294 baselines remain open**. The 1,012 additions preserve the
  manifest's inclusion witnesses and open impact obligations. No new route,
  purpose, ABI, grammar, runtime, or impact facts were inferred from names.
- **866 unchanged occurrence records across 76 hosts**, with exact host/row
  bindings and unchanged authority/catalog bytes. The 76 occurrence obligations
  preserve their IDs and citations.
- The exact four control records have controller ownership, supported-positive
  dispositions, open impacts, and real commit/path/blob/SHA provenance.
- The ledger is now one line, **17,514,418 bytes**, versus 22,541,729 in the prior
  candidate. Parsing with duplicate-key detection found none. Structural
  comparison found no semantic loss from minification: only the 330 question
  suffixes and authorized closure-control metadata change in the correction.
- Both reviewed ranges contain exactly the four authorized paths: Makefile,
  ledger, dedicated checker, and new full-CLI regression. Makefile changes only
  bind these focused targets. Frozen L01–L14, old tests/checker, frontends,
  authorities/catalog, fixtures, and held material are byte-for-byte unchanged.
  No hidden semantic oracle was found.

## Evidence and controller preservation

Independent evidence: `/private/tmp/stage0-exit-green-r2-review-astra-20260918/`.
The index binds 138 files, including exact inputs, commands, streams, probes,
verifier code/results, sandbox profile, and preservation records; clones and
Git object stores are excluded. All 14 artifacts in the supplied index verified.

| Artifact | SHA-256 |
|---|---|
| Author `receipt.json` | `707c2c655e3e9cd414eda73a783da0e72efd590998d46b48d3f03e56ce9fea82` |
| Author `index.json` | `1f26847e9499ca503f6672bb36e1b5075b23bc479eee012298c1a8da924b8803` |
| Independent `commands.json` | `1ff43811b9a55e38090d24648e003dfd0a0eadc0658ed13e4a2b8c97a6e8d8d2` |
| Independent `cli-probes.json` | `5a290df036231a5a96c995ee857139d013eee9e3febd6a69d91ef9f500aec58c` |
| Independent `verification.json` | `0e8431b1ea510897806f2ebc9fa88e72247aae0514fa4a30ed0b2220eddbf931` |
| Independent `evidence-index.json` | `55f01bea7d03e408a54c60ae76737a5c5f07396b0afb243d5665acdc2e4f9624` |

The controller started at `ee0bc3a04ea7ad8c8b147dddd29f85a68c1d5ce8` on
`integration/four-language-completion-20260908`. Its dirty ledger and both
untracked `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.{goal,plan}` retain
identical bytes and hashes. Both immutable review clones remain clean. Only
this new review file is staged and committed. Nothing was pushed.
