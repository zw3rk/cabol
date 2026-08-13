VERDICT: FAIL

The R3 work order fixes all six prior blockers. One exactness blocker remains before dispatch.

BLOCKER

- The immutable four-source oracle freezes only basenames. Each basename exists at two tracked paths with identical current bytes:

  - `examples/cardalog/payment_threshold.clog`
  - `lode/language-family/packages/family-expose-2026-08-08/06-cardalog/payment_threshold.clog`

  The same ambiguity exists for `payment_rule.clog`, `payment_forbid.clog`, and `payment_bare.clog`.

  The oracle is meant to protect the shipped examples, but the work order does not require those paths. A manager could capture the package copies and still satisfy every stated digest.

REQUIRED CORRECTION

Replace the four basenames in item 11 with these exact repository-relative authorities, and require the compile command to use them verbatim:

- `examples/cardalog/payment_threshold.clog`
- `examples/cardalog/payment_rule.clog`
- `examples/cardalog/payment_forbid.clog`
- `examples/cardalog/payment_bare.clog`

Require the sorted manifest to record each exact source path and exact output path, not only basenames. No other architecture change is required.

PRIOR BLOCKERS

- Exact inferred API delta and legacy wrappers: fixed. The named signatures match the actual helper shapes. The four-file ACL can implement them without another public helper by keeping new parsing loops local.
- Trimmed diagnostics: fixed. The work order now matches `Surface.parse`, which passes trimmed text as `parse_error.raw`, and freezes messages and channels.
- Local Atomic concurrency: fixed. Exactly two function-local atomics are authorized with a deterministic barrier and `Domain.join`.
- Ignored `dune-project` provenance: fixed and verified. Both files are 590 bytes, SHA-256 `9a6558f53bc4714e3427d6df4a6b0e80cb635bf3013df665463ae07a56344526`, byte-identical, ignored at `.gitignore:18`, and contain `zarith`.
- Immutable oracle procedure: materially fixed except for the path ambiguity above. Separate read-only `before/`, manifest digest, separate `after/`, and `cmp -s` are sound.
- Synchronous dispatch, cleanup, and repairs: fixed. `--sync`, separate dispatcher/metadata results, TERM/KILL cleanup, exact-cwd scans, immutable WO attachment, and separate repair prompts match the dispatcher’s real behavior.

SEMANTIC ASSESSMENT

The architecture is feasible within the ACL:

- `TInteger` can participate in equality, deduplication, membership, unification, saturation, aggregation, witness rendering, and context injection through `term_eq` and exact projection.
- The accepted substrate has `Cps_builder.integer : span -> Z.t -> term` and direct `VInteger` to UPLC `Integer z` lowering.
- Plain, NAF, RULE, goal-threshold, host-fold, and context-injection routes can remain exact without changing selector behavior.
- The legacy wrappers can reject narrowing while retaining their current public types.
- No new semantic blocker was found.

RESIDUAL RISKS

- The manager must inspect the inferred-interface diff strictly. No extra top-level parsing or conversion helper is allowed.
- The non-narrowing review must classify `relcore.ml`’s PluC cost parser `int_of_string` as outside the legacy Surface semantic graph.
- Capture an empty exact-cwd `zcode.cjs` process scan before each attempt as part of “exactly one GLM at a time.”
- No heavyweight build or acceptance gate was run in this read-only review.

WORK ORDER

- SHA-256: `eabe8809d363eff7dc99d5a782a70e6056f83dfa1a8a4bd4b5f3ddfff0078703`
- Bytes: `17208`
- Worktree HEAD: `cbbb562a8bdfb4d09e7775314dc3c6480ae8b3ea`
- Source edits: none
- Status: only `.glm-wo/WO-C-P0A-EXACT-INTEGERS-R2.md` is untracked.
