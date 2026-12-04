# WORK ORDER — Karda K2C public live `eval` / `cost`

> **Dispatch status:** Historical record only; not dispatchable. The shared
> lane identity below describes the completed packet and must not be reused.

You are the implementation worker in the isolated Karda worktree:

`/Users/angerman/Projects/zw3rk/cabol-karda`

Re-pin the established Karda lane only after accepted OX-G07A and OX-G07B
commits and an accepted S-02 canonical-Spending substrate tip exist. The safe
lane order is G07A, G07B, then K2C; K2C also waits independently for S-02. The
historical planning base `18edf7b4` is not a dispatch base.

Read `AGENTS.md`/`CLAUDE.md` first. There is no applicable `CONTEXT.md`. Do not edit or commit in any other worktree. Do not commit at all; the lane manager owns review and commits.

## Objective

Make the *actual public* `karda eval` and `karda cost` commands accept an additive optional live fixture route. Today they accept only `FILE` and run dummy-`Unit` semantics. Add:

```text
karda eval FILE --fixture FIXTURE.json --flagship fc01 <required fc01 options>
karda eval FILE --fixture FIXTURE.json --flagship fc03 <required fc03 options>
karda eval FILE --fixture FIXTURE.json --flagship fc05 <required fc05 options>

karda cost FILE --fixture FIXTURE.json --flagship fc01 <required fc01 options>
karda cost FILE --fixture FIXTURE.json --flagship fc03 <required fc03 options>
karda cost FILE --fixture FIXTURE.json --flagship fc05 <required fc05 options>
```

Option order can be independent. Reuse the existing live flagship configuration grammar from `Karda_tooling`: FC01, FC03, and FC05 must use their current explicit guard/bound/specialization options. Do not infer a flagship or configuration from the filename or source text.

The no-`--fixture` forms `karda eval FILE` and `karda cost FILE` must remain byte-for-byte compatible in stdout, stderr, exit code, compilation, artifacts, and dummy-`Unit` behavior. Extra options without `--fixture` must keep the current usage failure. `compile`, `plan`, and `audit-normalize` behavior must not regress. Plan/audit can expose coherent live evidence if this reduces duplication, but they cannot substitute for implementing the real `eval` and `cost` commands.

## Exact ownership / ACL

You may edit only:

- `src/karda/karda_main.ml`
- `src/karda/karda_tooling.ml`
- `src/karda/karda_tooling.mli`
- `test/karda/test_tooling_cli.ml`

Do not edit shared kernel/backend code, Dune files, examples, documentation, defaults, configured ceilings, compiler lowering, cost envelopes, or any other frontend.

## Required implementation properties

1. Use TDD. Add failing public CLI tests before or with implementation. Tests must invoke the shipped `karda` executable, not a duplicate internal-only route.
2. Validate and fully parse the fixture before reading/compiling the Karda source, running the backend serializer, or starting PluC. A malformed fixture plus malformed source must report only the fixture failure first. A marker serializer/PluC must prove no child started.
3. Use one retained live compile result per command invocation. Build it through the owning `Fc01_live`, `Fc03_live`, or `Fc05_live` path already selected by `Karda_tooling`. `eval` must call `Cabol_backend.Eval_reference.evaluate_validator_with_data` on that retained artifact. `cost` must write and pass that exact retained artifact text to PluC. Do not recompile, substitute a `Surface.compile_auto` artifact, or use a host decision oracle.
4. `eval` output uses the existing evaluator representation: print `Eval_reference.string_of_outcome` plus newline. Return 0 only for `Success(unit)`; return 1 for `Failure`, `Unsupported`, or a non-unit success. A live fixture that changes one on-chain input field must cause genuine accept versus reject in FC01, FC03, and FC05 tests.
5. `cost` invokes PluC without a shell through the accepted shared
`Cabol_backend.Pluc_process.run_contained` route used by OX-G07A. Apply the fixture ScriptContext as
`(con data ...)`. A result is measured only when the child exits 0, does not
time out or exceed its output cap, and emits exactly one complete strictly
positive in-range `({cpu: N | mem: N})` line. Print
`Measured cpu=N memory=N\n` and exit 0. Every other state must print
`Uncosted reason=<stable reason>\n` and exit 1. A cost-looking line from a
failing process is still `Uncosted`. Partial, malformed, duplicate, zero, negative,
overflow, missing executable, timeout, output-limit, temp-write, and cleanup
failures must remain honest. Do not use `Sys.command` or interpolate the
fixture into shell syntax.
6. Ensure temp files and descriptors are cleaned on every path. If cleanup fails, do not claim `Measured`. Bound process runtime and captured output with the existing hard maximums; environment overrides may only reduce those caps, never raise them.
7. Keep the fixture schema small and strict. Use this envelope, with no missing, duplicate, or unknown keys:

```json
{"flagship":"fc03","script_context":{"constructor":0,"fields":[]}}
```

The `script_context` value uses strict Plutus Data JSON with exactly one constructor per object:

- `{"constructor": INTEGER, "fields": [DATA, ...]}`
- `{"int": INTEGER}`
- `{"bytes": "even-length hexadecimal"}`
- `{"list": [DATA, ...]}`
- `{"map": [{"k": DATA, "v": DATA}, ...]}`

Integers must remain arbitrary precision until the target type requires otherwise. Reject floats/exponents, tuple/variant extensions, comments, trailing commas, multiple top-level values, control characters, invalid UTF-8, invalid `\\uXXXX`, lone/misordered surrogates, bad hex, and all schema ambiguity. Accept correct Unicode escapes, including a valid surrogate pair, and ordinary valid UTF-8 strings. Do not silently normalize malformed JSON.
8. Validate the outer ScriptContext and TxInfo structural shape needed by these
live routes. Preserve and use the accepted S-02 canonical-Spending tag/arity
guard. Do not broaden purpose support or change that policy. Reject a fixture
whose envelope flagship does not match the CLI flagship.
9. Diagnostics must be stable, command-qualified, and located at the fixture file. Use a compact `KARD-K2-E...` family if useful. Never print an internal exception/backtrace. Source/compile errors retain their current diagnostic quality after a valid fixture.
10. Concurrency must remain deterministic and free of global mutable state.

## Rejected candidate: read-only source of seams, not a patch

The rejected worktree is:

`/Users/angerman/Projects/zw3rk/cabol-karda-k2-complete-20260810`

Its uncommitted four-file diff is deliberately preserved and has SHA256 `2e8f17e31dae92ea26bea3aa4e3f51edf213ed9d780c98b9af69891fc87aa8f1`. It implemented fixture parsing, retained artifacts, evaluation, and bounded PluC only under `plan`/`audit-normalize`, so it failed the public-command requirement. You may inspect it read-only and manually reuse only sound small seams after review. Do not mutate it. Do not cherry-pick or blindly copy its 1,487-line patch. In particular, remove any unnecessary fixture `expected` field/host agreement path: public `eval` must report the observed CEK result, not a declared expectation.

## Tests / acceptance

Add focused tests for at least:

- no-fixture `eval` and `cost` exact stdout/stderr/exit parity;
- actual `eval --fixture` accept and reject for FC01, FC03, FC05;
- actual `cost --fixture` measured accept and explicit `Uncosted` reject using a fake PluC, plus one real-PluC FC03 check when available;
- the exact same retained artifact passed to PluC for positive/negative fixtures of one flagship (capture and fingerprint artifact input; only the Data arg may differ);
- invalid fixture dominance before malformed source and before any child launch;
- duplicate/unknown/missing JSON fields; strict RFC 8259 boundary; valid UTF-8 and Unicode escapes/surrogate pair; invalid escapes/surrogates;
- cost process nonzero-with-cost-line, malformed/duplicate/partial/zero/
  negative/overflow cost, timeout, flood, missing executable, temp/cleanup
  failure;
- fixture/CLI flagship mismatch and malformed ScriptContext/TxInfo outer shape;
- deterministic parallel invocations.

Run during development, with wall-clock bounds:

```bash
timeout 1200 nix develop -c dune build src/karda/karda_main.exe test/karda/test_tooling_cli.exe
timeout 1200 nix develop -c dune exec test/karda/test_tooling_cli.exe
```

Do not run the full repository gates; the manager will do that. Before returning, report:

- exact changed files;
- exact commands/results;
- public command examples and exact outputs;
- any honest limitation;
- `git diff --check` result.

Do not commit. Do not add agent attribution or trailers.
