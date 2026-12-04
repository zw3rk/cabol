verdict: REVISE
# Independent census re-baseline review
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: Claude Sonnet 5.5

## Scope

Reviewed `git log --oneline bdd24438b..HEAD` and the complete diff on `family/census-rebaseline`: `9f034e061` and `8b11ac4ef`. Independent probes used temporary copies or in-memory copies. Only this dossier was written in the worktree; no commit.

## A. Assertions

No semantic assertion weakened. The old FE-gap test only required at least one mismatch among FC01/FC02/FC07; it did **not** assert a level. The new test retains the positive mismatch guard, selects every mismatching policy, and additionally requires its declared cells to be at most L2. Comparing recorded evidence with checker-owned expectations: `b7c25c655` has FC01=28, FC02=12, FC05=48, FC06=4, FC07=12 mismatches; `233e4386c` and HEAD have only FC05=48, FC06=4. Copies raising FC05/AdaBasic to L3 or L4 each fail the new level assertion; a copy removing all mismatches fails the retained positive guard.

The old preview test supplied live evidence, assuming it was stale, and required `ValueError` matching `stale observed source`. The new test supplies a temporary copy with one source root replaced by 64 zeros. The rejection assertion and render call are AST-identical. The repaired test passes normally; disabling the freshness comparison in a temporary renderer copy makes it fail with `AssertionError: ValueError not raised`.

## B. Scope exclusion

Consistent with the checker's C32 description and generated report: eight policies across four frontends, canonical ports/public samples and native/historical showcases. The CU corpus has separate translation/parse-state ownership in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` and its campaign harness. All 620 excluded sources have entries in that ledger (775 rows across five languages); none was a pinned census row at base.

Executed the base `source_paths` function extracted from its AST and the new function against the same real tracked tree: **774 -> 154**, removed exactly the 620 `examples/corpus-idiomatic/` frontend files (155 per extension), added zero. Retained trees: family=61, adabasic=19, pascard=48, cardalog=17, karda=9. No other exclusion. The new comment's reference to a report “corpus note” does not resolve in either report version.

## C. Pins and recorded facts

Manifest comparison changes only source-000's byte count and SHA-256. The old 104-byte digest matches `59c13f228^`; the new 95-byte digest `14cf1f5d7844525fcbab442c6231b9da7391474f7d040055b6bc90c907ae325f` matches both the real file and `59c13f228`. That ancestor removed `SPENDING` from `VALIDATOR Main` in the reviewed explicit-purpose AdaBasic lane (review provenance: `explicit-purpose-2026-10-12/DECISION.md`, AdaBasic status row).

Using the supplied `takeover/bin3/adabasic`, `check`, `explain`, `compile ... -o <temporary>/always_accept.uplc --source-map`, and two `eval` calls all exit 0. Explain reports “no purpose”; UPLC is `(program 1.1.0 (lam ctx_0 (con unit ())))`; both evaluations return `Success(unit)`, including changed signer/time. The row remains a true-to-form frontend sample, no family policy/variant, unqualified, L0/census-only; no ABI qualification is claimed.

The count/ID test repairs follow existing `233e4386c`: 153 -> 154 sources, CardaLog showcases 16 -> 17, dispatch/port IDs 085/086 -> 086/087. Base already has those 154 rows. The two reviewed commits add no source or qualification.

## D. Moved notes

No prose lost, but **not byte-identical**. Base contains four appended note sections (W1, W2, Q-R, W3), not five. Original block: 2,761 bytes; moved block: 2,765 bytes. Equality holds only after replacing the four `### Gap-closure` headings with their original `## Gap-closure` headings. All remaining bytes match.

## E. Requested checks

All commands used `PYTHONDONTWRITEBYTECODE=1` to avoid worktree caches. Tails:

| Command | Exit | Tail |
| --- | --- | --- |
| `make test-family-contract-coverage-audit` | 0 | `family contract coverage audit: PASS`<br>`inventory=154 sources, aiken=15, equality-groups=0, implementations=40, cells=32`<br>`semantic=77, abi=54, total=131, declared=L0=32` |
| `make check-family-contract-coverage-generated` | 0 | `generated family contract coverage: PASS` |
| `python3 scripts/test/family/check_family_contract_coverage.py --self-test` | 0 | `family contract coverage self-tests: PASS` |
| `python3 -m unittest -q scripts/test/family/test_family_contract_coverage.py` | 0 | `Ran 45 tests in 5.452s`<br>`OK` |
| `python3 -m unittest -q scripts/test/family/test_qualification_preview.py` | 1 | `ModuleNotFoundError: No module named 'check_family_contract_coverage'`<br>`Ran 1 test in 0.000s`<br>`FAILED (errors=1)` |

The exact preview invocation fails identically on base files copied to a temporary tree. Rerunning with `PYTHONPATH=scripts/test/family` exits 0: `Ran 6 tests in 0.569s`, `OK`. This pre-existing import setup failure is not an assertion failure or a required change for this batch. `git diff --check bdd24438b..HEAD` passes.

## F. Change boundary

Exactly 26 changed files: 20 family documents (changes confined to generated blocks), two language-family documents, checker, two test files, and census JSON. No compiler source, example source, locked fixture, migration ledger, evidence file, or review record changed. Initial worktree was clean.

## Findings: exact required changes

1. In `lode/language-family/GAP-CLOSURE-STATUS.md`, restore the four note headings at lines 224, 237, 247, 261 from `###` to their original `##`; remove “ (heading level lowered)” from line 222. The relocated block must equal the original appended block byte-for-byte, as required by D.
2. In `scripts/test/family/check_family_contract_coverage.py:1162`, replace `(see FAMILY-CONTRACT-COVERAGE.md, corpus note)` with a reference to the actual separate ledger, `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`.

No executable correction required.

## What I did not check

No dune, lake, build, full lane-dispatch target, completeness command, whole-family compiler qualification, or corpus route sweep. Historical campaign claims in the moved notes were checked for preservation, not requalified. Compiler probes used the supplied binary; its build provenance was not independently certified.
