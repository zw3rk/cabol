# WORK ORDER — PasCard / deterministic property and fuzz corpus

**Lane:** `pascard`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-pascard-property-fuzz-r1`
**Branch:** `family/pascard-property-fuzz-r1`
**ACL (write only):** `src/pascard`, `test/pascard`
**Test target:** `make test-pascard`
**Planning base:** `f1153f91`

## Goal

Replace PasCard's static parse-error list with a bounded, reproducible property
layer over the shipped Wirth parser/check/compiler and retained evaluator. Keep
the existing corpus. Add typed valid generation, malformed-source generation,
typed ScriptContext generation, and a separate malformed-Data layer.

Start only after `WO-OX-PASCARD-MENHIR-CONFLICT.md` and the final accepted
E05/E10/E11 correctness slices, including `WO-OX-PASCARD-SUBRANGES.md`. That
subrange slice owns real v1 filename propagation through `compile_file`, which
this property gate consumes. Re-pin the dispatch base to the reviewed combined
lane tip.

## Acceptance (must all hold)

1. Add a dedicated PasCard property test executable with fixed documented
   seeds, explicit case/step limits, useful printers and shrinking, and a hard
   test timeout. Print the seed on failure and commit every minimized
   counterexample as a normal regression fixture before closing a discovered
   defect. A timeout is a distinct test failure, not a semantic rejection.
2. Generate small well-typed `Pascard.Ast.program` values across declarations,
   scalar expressions, `if`/`case`, functions, purpose, datum/redeemer binding,
   and bounded collections. Format them through `Pascard.Pretty.wirth_program`,
   parse through the shipped Wirth parser, and require normalized AST/schema
   identity. Compile the formatted source through `Pascard.compile_file` and
   the public `pascard check`/`compile --source-map` CLI. Do not construct a
   second parser, checker, formatter, or compiler in the test.
3. For accepted generated source, compile twice from fresh state and require
   byte-identical UPLC, map, fingerprint, diagnostics, and output-presence
   facts. Normalize only the documented source path field; do not discard
   source locations or semantic fields.
4. Generate one bounded source mutation at a time from accepted source:
   delimiter removal, truncated declaration/body, duplicate or unknown name,
   wrong arity/type, empty/reversed/overflow bound, non-exhaustive or duplicate
   variant arm, mixed purpose, and schema mismatch. Exercise both the library
   and CLI. Each mutation must fail without an exception, with a stable code
   and useful exact filename/line/column, and leave no UPLC/map/Flat/CBOR
   output. Keep malformed token-stream generation separate from typed source.
5. Generate synthetic, ledger-shaped V3 models for at least signer, validity,
   nested-Map Value, datum, redeemer, and Spending/Minting purpose-dependent
   policies. Encode them through `Cabol_kernel.Sc_fixture`; this is synthetic
   fixture evidence, not live-chain evidence. Ordinary semantic properties use
   `Map_ada` and must not select `Teaching_constr`. Evaluate the same retained
   artifact on a positive case and a one-field opposite-verdict mutation;
   require reference = expected = retained for every witness. Freeze the
   independent host/reference path by family: `Pascard.Host_eval` for AST
   semantics, `Pascard.Host_codec` for schema values,
   `Cabol_kernel.Sc_predicates` only for signer, real-interval, real-address,
   and nested-Map projections that its current API actually supports,
   `Cabol_kernel.Value` and `Cabol_kernel.Interval` for pure host algebra, and
   `Cabol_kernel.Script_context` tag/layout functions for purpose. Host_eval,
   Host_codec, Value, and Interval compute independent semantic expectations;
   they do not prove wire decoding. Expected/reference computation must not
   call `Eval_reference`, reuse compiled CPS/UPLC, inspect the retained verdict,
   or derive its answer from generated artifact bytes.
6. In a separate malformed-Data property, corrupt each consumed outer tag,
   field arity, list tail, Maybe, credential/address, Value-map, datum, and
   redeemer shape. Every case must fail closed as `Reject`/evaluation failure,
   never `Accept`, `Unsupported`, a host exception, or a timeout. Do not use
   arbitrary raw Data as the oracle for ordinary semantic properties.
7. Prove the properties discriminate: add test-only mutants for at least one
   parser acceptance boundary and one runtime policy comparison. The property
   gate must kill both while the unmutated implementation passes. The runtime
   mutant changes only the retained comparison; the independent host/reference
   oracle and expected witness remain byte-for-byte unchanged. Do not ship a
   runtime mutation switch in the installed package.
8. Keep the existing static error corpus and exact regressions. Add the
   property executable to the ordinary PasCard Dune alias so
   `timeout 1200 make test-pascard` runs it and remains green. Commit when
   green.

## Non-goals

- Treating random raw Data as a valid ledger context
- Replacing exact unit, golden, retained-vector, or CLI tests with fuzzing
- Claiming exhaustive proof from a finite generated corpus
- PasCard default-v2 migration or new public syntax
- Shared kernel/backend/substrate changes
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the initial red and final green commands, test counts, exact seeds and
limits, killed-mutant evidence, persisted reproducers, commit hash, changed
paths, and final `git status --short` output.
