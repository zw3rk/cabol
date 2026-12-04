# Stage 0 exit R3 RED — independent Astra review

**ACCEPT** regression RED `16e22e3fcb5bd9d961de47ae4838e33f2358169c`,
whose exact parent is rejected GREEN
`f785618b7e666b5975073f74eb109b35ef5b40ce`.

This accepts only the six bounded correction regressions. It does not accept
production GREEN or Stage 0 completion. Stage 1 remains closed. Accepted
L01–L14, PasCard S1, CABOL R19, and held material remain unchanged.

Authority: CURRENT STEERING; finite-red protocol principles; the accepted
Stage 0 exit design; correction order `ee0bc3a04`; rejections `bad0c21b8` and
`b0483e6cd`, especially the latter's retained reproductions. No additional
leaf or semantic case is required by this review.

## Exact scope and isolation

Review ran in a fresh detached clone at the exact RED commit:
`/private/tmp/stage0-exit-r3-red-review-astra-20260918/repo`.
The complete parent-to-candidate diff contains only:

- `scripts/test/family/test_locked_surface_stage0_exit_full.py`: the six
  correction regressions and their controls.
- `Makefile`: one recipe line adds `timeout 60` to the existing full-CLI target.

The dedicated production checker, migration ledger, broad checker, existing
61-test suite, fixtures, authorities, and every other path are byte-identical
to `f785618b`. The L01–L14 file is also byte-identical to accepted RED
`a57d97140483521548a7b16696d2404a63ec10ad`. No production edit or hidden oracle
change is present. The candidate stayed clean.

The harness checks out the immutable base in a disposable clone, copies only
the four authorized controls, and commits their actual bytes. Its input ledger
changes only those control identities and their committed provenance before
applying each named mutation. The independent recorder retains that commit in
`control-snapshot.bundle`. Its parent, all four blobs, SHA-256 values, byte
counts, and Git references authenticate. The baseline therefore has no stale
Makefile or test-control mismatch.

## Six failures reach the intended defects

The exact uninstrumented target exits 2 with **six assertion failures and no
errors**. A second completed run records all 11 real checker calls without
changing their arguments, outputs, or results. Every false accept below exits
0, prints the full-census `accepted: true` response, and has empty stderr.

| Existing regression | Independent observation |
|---|---|
| 01: exact ID/path binding | Swapping only the `.envrc` and `Makefile` row paths falsely accepts. |
| 02: immutable source pin | Unstaged source drift rejects with exactly `current tracked physical identity drifted: src/backend/residual_c01.mli`; staging the identical bytes falsely accepts. The HEAD blob remains unchanged. |
| 03: historical R2 spelling | Replacing the selected obligation with its exact immutable historical dependency falsely accepts, bypassing normalization. |
| 04: R2 provenance | Changing only `evidence_source` to `unrelated:not-a-git-source` falsely accepts. |
| 05: stable R2 ID | Changing only the ID to `some-other-row#r2-9` falsely accepts. |
| 06: actual pinned evidence | All 330 selected obligations lack structured evidence. Hash-only, rejected whole-file-template, and jointly forged excerpt/question inputs each falsely accept. |

The clean baseline and authentic-span control both accept with empty stderr.
The drift mutation is restored before subsequent calls. Input comparisons
prove each named mutation is exact; the swapped-path, historical-spelling,
forged-provenance, and wrong-ID documents match the prior review's retained
inputs apart from refreshed control metadata. The staged mutation also uses
the prior review's exact bytes.

Negative assertions require exit **1**, empty stdout, and the complete expected
diagnostic set. An unrelated nonzero exit cannot satisfy them. No completed
acceptance run has a setup failure, missing module/tool, timeout, authority
failure, or stale-control diagnostic masking a defect. Regression 06 reports
333 evidence failures: the 330 missing objects plus its three false-accept
checks. These are one existing regression, not 333 new leaves.

## Generic structured evidence contract

The non-occurrence set comes from immutable historical R2 row/index pairs and
the pinned occurrence authority, independently of candidate labels or
`occurrence_ids`. Independent enumeration confirms **406** historical R2
obligations, of which **330** are non-occurrence obligations. All 330 currently
lack `pinned_evidence`; every referenced historical Git source authenticates
against its stored blob, SHA-256, and byte count.

The structural oracle is generic. It binds evidence to the historical row,
stable dependency ID, immutable Git reference, blob, and SHA-256. It requires
a valid inclusive line span, an exact nonempty excerpt from those Git bytes,
and a question containing both the exact citation and excerpt. Its four kinds
are source construct, source edge, build edge, and reference edge. There is no
path/name whitelist or inferred semantic fact in this oracle. The fixed paths
in the probes identify the already-reviewed mutations and authentic controls.

Both authentic controls were independently checked against the pinned bytes:

- CardaLog HTML line 42 contains the actual `cardalog compile FILE` command
  reference, including its options and HTML line ending.
- PasCard FC01 claim lines 8–9 contain the actual `require` statements for
  `Context.Tx.SignedBy(Datum.beneficiary)` and
  `Context.Validity.StartsAtOrAfter(Datum.deadline)`.

The forged control changes `cardalog compile` to `forged compile` in both the
excerpt and question. Their local agreement therefore cannot conceal their
disagreement with the immutable span. The hash-only control retains authentic
structured evidence but removes the question's source binding. The template
control reinstates the exact rejected question without structured evidence.

All 330 historical rows retain every field outside the authorized dependency
normalization, and their prior dependency details remain intact. The controls
keep route, purpose, ABI, grammar, and runtime meaning unresolved. Evidence
classification and the relevance of each eventual construct/edge remain
review obligations; this structural contract does not claim language or
runtime qualification.

## Independent commands

Commands ran sequentially with `PYTHONDONTWRITEBYTECODE=1`.

| Exact command | Exit / result | Seconds |
|---|---|---:|
| `timeout 60 make test-locked-surface-stage0-exit-full` | 2; exactly six intended failures | 54.697 |
| Same command, with unchanged-result recorder through `PYTHONPATH` | 2; same six failures, all 11 calls retained | 47.573 |
| `timeout 60 make test-locked-surface-stage0-exit` | 0; L01–L14 pass | 0.749 |
| `timeout 60 make test-locked-fc01-sources` | 0; three tests and five fixture checks pass | 0.282 |
| `timeout 60 python3 -m unittest -q scripts/test/family/test_locked_surface_migration_ledger.py` | 0; unchanged 61 tests pass | 25.793 |
| `timeout 60 python3 /private/tmp/stage0-exit-r3-red-review-astra-20260918/verify.py` | 0; independent identities, spans, exact mutations, controls, and preservation checks pass | — |
| `git diff --check f785618b7e666b5975073f74eb109b35ef5b40ce 16e22e3fcb5bd9d961de47ae4838e33f2358169c` | 0; clean | — |
| `git status --porcelain=v1` in the candidate clone | 0; empty | — |

The first recorder attempt performed additional per-call Git/status reads and
hit the 60-second cap after seven calls. It is retained under
`recorder-timeout/` as inconclusive reviewer instrumentation evidence. It is
not counted as semantic RED. The lighter recorder completed under the same
cap; the uninstrumented run also completed. No heavyweight build ran.

## Evidence and controller preservation

Independent evidence: `/private/tmp/stage0-exit-r3-red-review-astra-20260918/`.
Its index binds 79 files, including exact inputs, checker streams, command
records, Git snapshot, independent verifier, source-span evidence, and the
inconclusive recorder attempt; the clone/object store is excluded. All **161**
files in the author's supplied index verified.

| Artifact | SHA-256 |
|---|---|
| Author `receipt.json` | `7bc052a303e93de4d1280e9a01505eff175dc65b9fefb4b017146a5c373aea69` |
| Author `index.json` | `8bbdc2800bf9ece6decfdd7b1f7284bce7a6fd355bbe4a6ed2e43233a370151a` |
| Independent `commands.json` | `294bd7b065f9b605e2154115e9d8aa3ce98885047d54a612b30d0377149ef5fb` |
| Independent `calls.json` | `763037624615ac70be016180dcb993cf8176fa90235bba4d8abd7749c835c804` |
| Independent `verification.json` | `8e4d33ee8ca0b2e09620f158cb011bbd0a6dd10ec6a316a4daaf44a0102298bb` |
| Independent `evidence-index.json` | `094f1123908bb90fdc6ac59ef0a64913ec771fc7469f6e4f1d13607af9a34a0f` |

The controller started at `b0483e6cd37642e18efd176e6979a876afff107b` on
`integration/four-language-completion-20260908`. Its dirty migration ledger
and both untracked `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.{goal,plan}`
retain identical bytes and hashes. Only this new review file is committed.
Nothing was pushed.
