# Stage 0 exit R4 GREEN — independent Astra review

**ACCEPT** exact candidate `3e79511947909f8ace3d108ae8aa730f8d9345b7`, comprising
production correction `fb870f551100c3349ff93c1472b7cd3e0e69daf0` and its ledger
binding commit, directly after accepted RED
`44bc4872c27c5b4f161c3a1926de51899d18b531`.

This accepts the closed R4-01–R4-16 contract and the focused Stage 0 exit
candidate. It does not claim corpus migration or language runtime qualification.
No extra leaves were added. PasCard S1, CABOL R19, held tests, and the accepted
L01–L14 remain unchanged. No candidate integration or Stage 1 work was performed
by this reviewer.

Authority: CURRENT STEERING; finite-red protocol; accepted R4 RED review
`936853ab5`; prior R3 GREEN rejection `87b32d97b`. Review used a fresh detached
clone at the exact immutable candidate under
`/private/tmp/stage0-exit-r4-green-review-astra-20260918/repo`.

## Findings and scope

The two GREEN commits form the exact expected ancestry. Their combined diff
contains only the dedicated Stage 0 checker and migration ledger. The full
regression test is byte-identical to accepted RED; L01–L14 are byte-identical
to accepted `a57d9714`. The Makefile, frontend code, old tests, locked fixtures,
authorities, and held material are unchanged.

**R4-01 passes.** `_check_r2_obligations` selects the immutable historical
row/index before reading candidate labels. A missing ID now emits the row-bound
error instead of silently skipping the selected obligation. Existing checks
then enforce its stable ID, owner, row binding, expected work package, and
pinned provenance; the general row check enforces the other required fields.
The correction also removes the early evidence-validation skip for mismatched
IDs. There is no new spelling classifier or exception. The earlier row-level
label exemptions cannot bypass the independently selected historical
obligation.

Both retained arbitrary-label inputs now reach the complete production CLI and
return exit 1, empty stdout, and exactly one line:

```
cardalog:docs/family-site/cardalog.html: open dependency 0 is not row-bound
```

The exact historical-spelling control returns exit 1 with empty stdout and the
same diagnostic repeated twice: the general row check and the historical
obligation check both report it. The accepted test specifies the diagnostic
**set**, which remains exactly the intended set. The duplicate is recorded
rather than hidden or treated as an additional contract leaf. Both the authentic
baseline and the all-15 replacement positive return the complete 3,294-row
`accepted: true` response with empty stderr.

**R4-02–R4-16 pass.** Each of the 15 submitted `pinned_evidence` objects equals
its accepted literal oracle. Each reference, Git blob, SHA-256, inclusive span,
and exact excerpt authenticates against the historical Git bytes. Every actual
candidate question cites the correct span and quotes its exact excerpt while
leaving route, purpose, ABI, grammar, and runtime facts unresolved. The complete
comments, named type relationships, concrete calls, executable/fixture paths,
and diagnostic record are the accepted evidence selections. No new relevance
classifier or claim of language validity was introduced.

## Independent preservation checks

A separate verifier reconstructs the physical union from a Git archive and the
accepted closure manifest, rather than trusting the candidate's row labels.
It confirms:

- 3,294 unique paths and exact row-ID/path bindings: 2,282 historical rows plus
  1,012 additions. All manifest identities and inclusion witnesses authenticate.
- Every row retains an owner, disposition, exact open dependency, and open
  baseline status. All historical fields outside authorized dependencies remain
  equal to the immutable historical ledger.
- All 406 historical R2 row/index obligations retain their required identity,
  ownership, provenance, and original dependency details. All 330 non-occurrence
  spans authenticate. The remaining 76 hosts retain all 866 occurrences and
  their unchanged authority/catalog bytes.
- Relative to accepted RED, the entire ledger equals the original document
  with only the 15 reviewed evidence/question replacements and four authorized
  control identity/provenance updates. No other ledger fact changed.
- All four controls have controller ownership, supported-positive dispositions,
  row-bound open impacts, authentic current hashes, and committed provenance.
- The review clone remains clean. `git diff --check` passes.

The author's receipt and index hashes match the supplied values. Every one of
its 19 indexed files authenticates. Author timing/timeout output is not used as
substitute CLI or semantic evidence; this review retains its own streams.

## Commands and outcomes

Commands ran sequentially with `PYTHONDONTWRITEBYTECODE=1`. Each listed gate
had a 60-second wall-clock cap. Exact argv, working directories, streams,
durations, and hashes are in `commands.json` and `cli-probes.json`.

| Command | Outcome | Seconds |
|---|---|---:|
| `timeout 60 make test-locked-surface-stage0-exit-full`, first run | 124; inconclusive timeout, retained | 60.061 |
| Each of the eight `FullStage0ExitRegression` methods via `timeout 60 python3 -m unittest -v ...` | Eight exits 0; every original case passes individually | 9.010–31.745 |
| `timeout 60 make test-locked-surface-stage0-exit-full`, single retry | 0; all eight tests pass | 49.452 |
| `timeout 60 make test-locked-surface-stage0-exit` | 0; L01–L14 pass | 0.729 |
| `timeout 60 make test-locked-fc01-sources` | 0; three tests and five fixture checks pass | 0.315 |
| `timeout 60 python3 -m unittest -q scripts/test/family/test_locked_surface_migration_ledger.py` | 0; all 61 tests pass | 28.430 |
| `timeout 60 python3 scripts/test/family/check_locked_surface_stage0_exit.py --repo .` | 0; complete submitted ledger accepts | 1.335 |
| Five `timeout 60 python3 scripts/test/family/check_locked_surface_stage0_exit.py --repo . --ledger INPUT` probes | Baseline/all-15 positive: 0; historical spelling/both label cases: 1; intended streams as described above | 1.173–1.947 |
| `timeout 60 make audit-locked-surface-migration-stage0` | 2; recorded strict/open dependencies, 8,376 stderr lines | 0.657 |
| `timeout 60 make audit-locked-surface-migration-ledger` | 2; recorded strict/open dependencies, 33,797 stderr lines | 0.670 |
| `PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 /private/tmp/stage0-exit-r4-green-review-astra-20260918/verify.py` | 0; independent identity/preservation/ACL verification passes | — |
| `git diff --check 44bc4872c27c5b4f161c3a1926de51899d18b531 HEAD` | 0; no output | — |
| `git status --porcelain=v1` in review clone | 0; empty | — |

Both broad audit stderr streams are byte-identical to the independent R3 review
streams, which were previously verified against the author's evidence. No new
broad-audit failure was introduced. These open audits do not establish final
migration closure. No Dune, mutation, corpus-wide, or frontend qualification
suite ran; those are outside this focused acceptance.

## Evidence and controller preservation

Independent evidence root:
`/private/tmp/stage0-exit-r4-green-review-astra-20260918/`.
Its index binds 61 files and excludes repository clones/object stores.

| Artifact | SHA-256 |
|---|---|
| Author `receipt.json` | `583d260b10c0483d61f9865c10e93c056837b862eb49ab9c3b00a3050577ccc1` |
| Author `sha256.json` index | `4d621fe633df527f046ea6a650c7e45a2bfa3bcbffd01fc50aa088b57287d98a` |
| Independent `commands.json` | `c055fd9f7aef765b8baf83e23b3d2ed851963eff4fc82e74790c27c9ed3dfb5e` |
| Independent `verification.json` | `543edde39ac14f9338049bd2f64542156fc8de5edaf8838acc1fc0a65ae36ec9` |
| Independent `authenticated-replacements.json` | `927d38a31c98ea1d79d05c9e67000689c931864323f9d08769c914060aca037b` |
| Independent `cli-probes.json` | `869cc08521d4281f071e8ef1b5c38aeaa09739094c9efa7d6b30b7568aed96e3` |
| Independent `evidence-index.json` | `5c2393d009171331e6b28ff0ec98c2715eea655791d87ab9d01ea8359173ca10` |

Controller start: `936853ab5fa9cd9e50dc657d8177935ba839a051` on
`integration/four-language-completion-20260908`. Only this review file is
committed. The protected files retain these exact hashes:

| Protected file | SHA-256 |
|---|---|
| Dirty `migration-ledger.json` | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |
| Untracked `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.goal` | `3c3d39c1e7a68a06379724448702465e1c0df153455bf28d29eb64014cc1a169` |
| Untracked `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` | `db1f7131522e5bed506d6d5d9f50784423cb6b16b917fd47d5142bb83d84eb51` |

No production edit, candidate integration, worker dispatch, held-test change,
Stage 1 work, or push was made by this review.
