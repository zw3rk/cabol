# Sample-parity native execution-binding schema v3 review

Review base: controller commit `deeaad35c67677c3b11666487144d4654325fd52`.

## Decision

The checker is stricter than the goal in the wrong dimension. It correctly requires exact shared FC01/03/05 ScriptContext/Data vector identity, but incorrectly applies the same path/length/SHA rule to language-specific native showcases.

The smallest sound correction is schema v3 with a typed *execution binding*, not a flat `runtime_input` file:

```json
{
  "program_source": {"path":"…","length":123,"sha256":"…"},
  "input":
    {"kind":"file","path":"…","length":456,"sha256":"…"}
    | {"kind":"arguments","argv":["--tx-signer","alice"]}
    | {"kind":"unit","cli_tokens":["--input-unit"]}
}
```

This product is better than a flat `file|source|arguments|unit` sum: source identity is always explicit, while the runtime input remains typed. It models the preserved findings exactly:

- FC01/03/05: language-specific `program_source` plus exact shared `file` input.
- CardaLog native: the same bounded-auth source plus distinct `arguments` (`alice` / `mallory` or blocked `bob`).
- PasCard native: distinct positive/negative human Wirth sources plus explicit `unit` entry. The outcome driver is honestly the source; Unit is the evaluator entry, not a fabricated shared fixture.
- AdaBasic/Karda can later choose the input variant their real public routes consume.

## Why this is fail-closed

1. Keep vector IDs, ordered 3/4/5/2 portfolios, outcomes, evidence fields, strict exits, diagnostics, artifact evidence and determinism unchanged.
2. Require every positive/negative probe to use `{program_source}` exactly once plus `{runtime_binding}` exactly once. `render_argv` expands file to one path, arguments to exact argv tokens, and Unit to explicit route tokens. No hidden vector ID or force-accept/reject token may differ outside the binding.
3. Require all vector probes in one sample to have the same normalized argv skeleton, selector and version. The only allowed semantic differences are the typed execution bindings. Thus an ignored or ceremonial file or argument makes positive and negative runs produce the same result and the existing exact outcome probes fail. PasCard differs through the exact source component, which the public compile/evidence route must consume and byte-bind.
4. Require a live `runtime_input` output observation to capture the route’s canonical execution-binding digest/value. The checker computes the canonical value itself. It must not trust a manifest digest alone.
5. Require distinct complete execution-binding identities for the native positive/negative pair. For FC cells, retain distinct per-vector files and cross-language equality of `(path,length,sha256)` by `(FC,vector_id)`.
6. Add missing-unit/missing-binding command controls. For file/arguments, add a swapped-binding runtime control or enforce the identical-skeleton invariant plus the already-live opposite-outcome runs. A fake `--force-reject`, ignored filename, or vector-specific selector must fail schema/self-tests.
7. Unit is allowed only with an explicit CLI token and with distinct full bindings, normally distinct program sources. It must never be represented by a fake family JSON file.
8. Fresh Sol xhigh must inspect that each FE route truly parses and applies its binding; the matrix cannot prove semantic consumption from echoed output alone.

## Exact checker seams

- `schema.version`: 2 to 3; v2 must fail explicitly rather than be silently accepted.
- Add `FC_CELLS = ("FC01","FC03","FC05")` and a frozen `execution_binding_semantics` block in the manifest.
- Replace `validate_distinct_runtime_inputs` with `validate_distinct_execution_bindings`.
- Replace `bind_canonical_runtime_inputs` with `bind_canonical_fc_file_inputs`, called only for FC cells; native bindings are intentionally not compared across languages.
- Extend `validate_example_probe(..., category, sample_sources)` to validate the binding, live source/input facts, exact placeholders, selector/version, and normalized argv skeleton.
- Replace token-by-token `render` with `render_argv`, because argument bindings splice multiple exact tokens.
- In `run_example_probes`, stop using `source_paths[0]` for every vector. Select and recheck each probe’s `program_source` before and after its run. Keep the primary source for invalid-source/determinism only where declared.
- In `run_example_probe`, do not add runtime input files to the private output-file inventory. Current v2 logic treats `runtime_input` as `FILE_EVIDENCE`, then compares that repository input path with files in `output_dir`; a future example would be impossible or misclassified. Remove `runtime_input` from `FILE_EVIDENCE`, add it to typed live output/binding evidence, and verify input files separately before and after.
- Preserve public CLI prefix enforcement. Relax only the hardcoded runtime selector name if needed: allow exact declared public runtime roles `eval` or `evidence`, never arbitrary commands; `argv[5]` must equal the declared selector.
- Keep public determinism/compile command equality and exact output-file inventory unchanged.

## Required schema-v3 mutation tests

- Native binding divergence across languages is accepted; FC file divergence is rejected.
- Missing or duplicate `{program_source}` or `{runtime_binding}` is rejected.
- Arguments placed outside the binding or a different argv skeleton are rejected.
- An identical complete native positive/negative binding is rejected.
- A fake shared JSON file for PasCard Unit is rejected.
- Unit without explicit CLI tokens is rejected.
- Input file/source live length or SHA mutation is rejected before and after execution.
- A binding receipt mismatch is rejected.
- A reused FC path or byte sequence is rejected.
- Vector-specific `--force-accept`/`--force-reject` is rejected by skeleton equality.
- A repository input file is not counted as a generated output.
- A v2 manifest is rejected, duplicate keys are rejected, and a generated Markdown mismatch is rejected.
- Audit remains GREEN and completeness remains RED with exactly 16 test-only cells.

## Compatibility and claim effect

- This is an internal schema break with an explicit version bump. The current v2 inventory is migrated mechanically; existing Make target names and inventory probes remain.
- It does not promote any cell, change any FE/runtime claim, weaken shared FC vectors, or bypass S-02B.1. Expected post-change state is still 0 `example`, 16 `test-only`, and completeness RED.
- It strengthens the future boundary by binding each native outcome to the actual source and typed input while removing only the unintended cross-language native-byte identity rule.
- It unblocks a future CardaLog native FE lane contractually. PasCard remains implementation-DEFERRED for its ten Sol blockers even after the matrix contract is fixed.

## Budget and authority

A new Luna controller-matrix attempt needs explicit expanded budget. The active goal froze “two for the controller matrix”; the preserved dossier records both attempts as consumed. Schema v3 is materially different, but that does not reset the numeric cap.

The recommended authorization is one additional 2,400-second Luna controller-matrix attempt, with manager repairs allowed but no second dispatch unless separately approved, plus a fresh Sol xhigh review.

No paste-ready Luna work order is supplied because that additional attempt is not authorized yet.

The PasCard language lane also consumed both authorized Luna attempts. The later CardaLog lane likewise consumed both authorized attempts after this review was requested. Further implementation in either lane needs a separate explicit budget increase.

No files were edited and no dispatch, commit, build, or heavyweight command was run during this review.
