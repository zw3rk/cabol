# Stage 0 exit R4 RED — independent Astra review

**ACCEPT** exact RED `44bc4872c27c5b4f161c3a1926de51899d18b531`, whose parent
is `40109768544aaa19bd2efdc655902812265c97a7`.

This accepts the closed **R4-01–R4-16** correction contract only. It does not
accept GREEN or close Stage 0. No additional leaves are requested. PasCard S1,
L01–L14, the original six R3 cases, CABOL R19, and held tests retain their scope.

Authority: CURRENT STEERING; finite-red protocol; accepted Stage 0 exit design
and R3 RED; R3 GREEN rejection `87b32d97b`. Review used fresh detached clones at
the exact candidate and parent under
`/private/tmp/stage0-exit-r4-red-review-astra-20260918/`.

## Scope and intended failures

The complete diff changes only
`scripts/test/family/test_locked_surface_stage0_exit_full.py`. Removing the two
new literal constants and two new methods reproduces the parent's executable
AST exactly. L01–L14 remain byte-identical to accepted `a57d9714`. Production,
ledger, Makefile, fixtures, authorities, and frontend files are unchanged.
The 16 registry IDs equal the measured table IDs in order.

The uninstrumented full target runs eight tests: the six original tests pass,
and exactly the two new tests fail with no errors:

- **R4-01:** both retained arbitrary-label inputs falsely accept. The minimal
  dependency and the historical dependency relabeled `OTHER-OPEN-WORK` each
  reach the full production CLI, return exit 0, and print `accepted: true` for
  all 3,294 rows with empty stderr. The intended result is exit 1, empty stdout,
  and only `cardalog:docs/family-site/cardalog.html: open dependency 0 is not row-bound`.
  The authentic normalized baseline accepts; the unchanged historical-spelling
  control rejects with exactly that diagnostic. Selection is the immutable
  historical row/index, independent of the candidate label.
- **R4-02–R4-16:** all 15 submitted ledger selections differ from the literal,
  authenticated replacements. The test fails on those 15 exact data checks.
  A full ledger containing all 15 replacements reaches the production CLI and
  accepts. This is a reviewed ledger-data oracle, not a source-spelling test
  for language behavior and not a proposed generic relevance classifier.

A supplementary unchanged-result recorder retained all four focused CLI calls,
inputs, streams, and the committed control snapshot. Its parent is the fixed
R3 corpus base; each of the four control blobs equals the exact R4 candidate.
Every refreshed reference, blob, hash, and byte count authenticates. The inputs
match the author's measured documents except those fresh control identities.
No stale control, reduced census, substituted checker, synthetic event, setup
failure, or unrelated diagnostic supplies the red.

## Evidence selections

Independent enumeration reproduces all **330** non-occurrence obligations from
the immutable historical R2 row/index pairs and pinned occurrence hosts. Every
reported original excerpt, identity, question, and retained context matches Git
bytes. All 330 excerpts were inspected. The closed insufficient set is one
footer, seven incomplete shared comments, three bare `type t = {` openings,
two generic OUnit runners, and two bare `let program =` bindings: **15 total**.
The latter two were identified before this contract froze. This is a credible
complete inspection record, not a candidate-label or lexical classification rule.

All 15 replacement references, blobs, SHA-256 values, inclusive spans, and exact
excerpts authenticate. Their excerpts themselves establish these limited facts:

| Leaves | Evidence directly present in the replacement |
|---|---|
| R4-02 | The documented `cardalog compile FILE` command and options. |
| R4-03–05, R4-10–13 | Complete comments naming four concrete source references and policy spellings. |
| R4-06–07 | Record fields referencing `Checked.program`, `Cardano_relations.t`, `Reference_executor.t`, and `Fact_catalog.t`. |
| R4-08, R4-14 | Complete bindings that invoke `checked` with literal source and `to_recursive_sum_cps` with explicit arguments. |
| R4-09 | Bindings of the CardaLog executable path and its fixture source path. |
| R4-15 | The complete diagnostic record, including code, message, filename, and coordinates. |
| R4-16 | Bindings of the installed PasCard library path and concrete client source path. |

The other 315 selections remain named constructs or references with unresolved
migration impact. Neither the replacements nor their historical comments claim
that a language example compiles, that a referenced route is supported, or that
runtime semantics are qualified. Route, purpose, ABI, grammar, and runtime facts
remain unresolved. No language compilation is required for these stated facts.
The original R3 test continues to enforce citation/excerpt binding for actual
candidate questions; the R4 positive is not a replacement for that assertion.

## Independent commands

Commands ran sequentially with `PYTHONDONTWRITEBYTECODE=1`. Exact argv, working
directories, inputs, streams, and hashes are retained in the evidence bundle.

| Command | Outcome |
|---|---|
| Parent: `timeout 60 make test-locked-surface-stage0-exit-full` | Rerun exit 0; six tests pass, 36.510s. |
| Parent: `timeout 60 python3 scripts/test/family/check_locked_surface_stage0_exit.py --repo .` | Exit 0; complete submitted census accepts, 2.033s. |
| Candidate: `timeout 60 make test-locked-surface-stage0-exit-full` | Exit 2; exactly two intended failures, six controls pass, 54.517s. |
| Candidate: `timeout 60 make test-locked-surface-stage0-exit` | Exit 0; L01–L14 pass, 0.953s. |
| Candidate: `timeout 60 make test-locked-fc01-sources` | Exit 0; three tests and five fixture checks pass, 0.317s. |
| Candidate: `timeout 60 python3 -m unittest -v scripts.test.family.test_locked_surface_stage0_exit_full.FullStage0ExitRegression.test_03a_candidate_label_cannot_erase_historical_obligation scripts.test.family.test_locked_surface_stage0_exit_full.FullStage0ExitRegression.test_07_reviewed_replacements_for_exactly_15_weak_evidence_spans` with recorder | Exit 1; exactly two intended failures, four authentic CLI calls, 12.094s. |
| Five exact-base `timeout 20 python3 scripts/test/family/check_locked_surface_stage0_exit.py --repo BASE --ledger INPUT` probes | Baseline and replacement positive: 0; historical control: 1; both label bypasses: 0. Each stdout/stderr matches the author's measured bytes exactly; 0.984–1.107s each. |
| `git diff --check 40109768544aaa19bd2efdc655902812265c97a7 44bc4872c27c5b4f161c3a1926de51899d18b531` | Exit 0. Both review clones remain clean. |

The first parent full-target run hit the unchanged 60-second cap (exit 124).
It is retained as inconclusive and contributes no semantic evidence. The rerun
completed under the same cap. No Dune, corpus-wide, mutation, or language
qualification suite ran; they are outside this focused red acceptance.

## Evidence and preservation

Evidence root: `/private/tmp/stage0-exit-r4-red-review-astra-20260918/`.
The independent index binds **395 files**, including all 330 pinned sources;
repository clones/object stores are excluded. All **95** author-index files
verify. `verification.json`, `authenticated-replacements.json`, and
`recorded-verification.json` retain the independent checks.

| Artifact | SHA-256 |
|---|---|
| Author `receipt.json` | `426e371c232a2b7e5d78471e7063c16b15b18be465a40a5c87f1b4a928579e4a` |
| Author `index.json` | `cd1a2c9a79c2b24795d32cf5fa7c03b8b87bce226c6bd2650481cf39893e66d1` |
| Independent `verification.json` | `5143b0eb1418153734532a88d4813b9b4d2d17d37c6b692b2d3160b5ef84d04c` |
| Independent `recorded-verification.json` | `a3825f4e959899a01104124d8f61ebf75710f9aeee2e4ff2781e775122ee146e` |
| Independent `evidence-index.json` | `6fdea0191fa711eb9061e617ff0d670e90d0fb7fbffd1553463575b2d1a6dc01` |

Controller start: `87b32d97b10406580a29ce3bdd5eecce0f195f75` on
`integration/four-language-completion-20260908`. Only this review file is
committed. Protected files retain their exact bytes:

| Protected file | SHA-256 |
|---|---|
| Dirty `migration-ledger.json` | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |
| Untracked `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.goal` | `3c3d39c1e7a68a06379724448702465e1c0df153455bf28d29eb64014cc1a169` |
| Untracked `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` | `db1f7131522e5bed506d6d5d9f50784423cb6b16b917fd47d5142bb83d84eb51` |

No production change, held-test change, frontend change, worker dispatch, or push
was made by this review.
