**ACCEPT — both P2 findings are resolved.**

Reviewed immutable range `eb5d7948773c16b75d1ce53b7d28bd905e0c683a..0ff38d6a4a4538457deaf6cf43e4b5ddf640f7c6`: two commits, four files.

1. **Exact univar address — resolved.** `schema.py:137` admits the `univar` element. Fresh compiler observations confirm owner `structure/4/binding/0`, constructor `value_binding`, field `constraint/univar/0/name`, type binding `a`, and span `[140,141,false]`. The positive certificate preserves that owner and passes strict decoding. The paired invented-owner reference fails exactly `FOREIGN_KEY: nodes`. I independently confirmed that the invented list-element node is absent from the fresh parse. This is structural coverage; it does not claim semantic qualification of this fixture.

2. **CompilerCopy relabeling — resolved.** `compiler_environments.py:49` identifies occurrences by `(owner, field)`, after resolving the exact parsed binding. The set resets for each environment, so legitimate reuse across environments remains possible. Honest `Source`/`CompilerCopy` entries pass. Relabeling the copy as `Source` fails exactly `COMPILER_COPY_REQUIRED`, including when a different witness key aliases the same occurrence. An independent probe confirmed both mutations pass the immutable baseline validator and fail the candidate validator.

No overfitting or new trust gap found in these changes. The guard contains no fixture names, hard-coded positions, or witness-key identity assumption. Existing ordered-observation and explicit-copy source checks remain intact.

Verification from `test/family/host_evidence/h1_contract`, each invocation wrapped in `subprocess.run(..., check=True, timeout=45)`:

- `python3 -B -m unittest -v test_univar_boundary test_compiler_environments test_source_schema test_typed_associations` — **17 passed**, 2.447s.
- `python3 -B -m unittest -v test_source_semantics test_stage2_authority` — **9 passed**, 5.599s.
- Independent fresh-observation/baseline-comparison probe — **passed**, exit 0; compiler subprocesses retain 10-second limits.
- `git diff --check eb5d7948773c16b75d1ce53b7d28bd905e0c683a..0ff38d6a4a4538457deaf6cf43e4b5ddf640f7c6` — exit **0**.
- Final `git status --short` — empty.
- Final `git rev-parse HEAD` — `0ff38d6a4a4538457deaf6cf43e4b5ddf640f7c6`.

No edits, commits, Dune/full/heavy gates, or Stage 2 advancement. Acceptance covers these two corrections only; existing partial-coverage and product-qualification limits remain.
