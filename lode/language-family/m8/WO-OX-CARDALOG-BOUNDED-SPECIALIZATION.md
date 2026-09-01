# WORK ORDER — CardaLog / make the bounded-specialization boundary honest

**Lane:** `cardalog`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog-bounded-specialization-r1`
**Branch:** `family/cardalog-bounded-specialization-r1`
**ACL (write only):** `src/cardalog`, `test/cardalog`, `examples/cardalog`
**Test target:** `make test-cardalog`
**Planning base:** `f1153f91`; re-pin the reviewed lane tip before dispatch
**Dispatch state:** blocked on the exact product choices below

## Required product freeze

Do not dispatch until the user accepts all four items:

1. Product architecture: rich checked Horn remains host/reference semantics;
   retained on-chain code is limited to admitted exact bounded
   specializations, not a generic Datalog engine.
2. Exact public vocabulary: `bounded-specialization`; exact JSON key; whether
   each existing `.v1` schema gains a required additive field or receives a
   new schema version; exact CLI success text; and stdout/stderr placement.
   Recommendation for the spelling only: JSON value
   `bounded-specialization` and CLI text
   `stamp=[RESIDUAL-SC:BOUNDED-SPECIALIZATION] ok`.
3. Stable refusal code for valid rich source without an admitted
   specialization. Recommendation: `CLOG-E2801`.
4. Located-route mechanism: preserve the filename through an additive optional
   `?filename` library argument or an equivalent public CLI preflight. Stop
   before an installed API break.

## Goal

Make every public CardaLog route state whether it is a bounded specialization,
and give any other valid rich Count/Sum Horn source one stable located refusal.
Remove the false instruction to use the legacy no-selector route as a general
compiler. Preserve exact flagship and bounded-auth semantics and bytes.

## Acceptance (must all hold)

1. Start with valid rich Count and Sum sources that parse, type-check, plan, and
   run in the public reference executor but have no admitted retained
   specialization. The no-selector library reports/raises the frozen located
   refusal; the public CLI exits nonzero. Both identify the aggregate span with
   the frozen code, actual filename, one-based line/column, and
   `bounded-specialization`. Stdout is empty and no UPLC/map is created or an
   existing sentinel overwritten.
2. An edited source on each `--flagship fc01|fc03|fc05` route fails at its first
   differing source line/byte. It must not recommend the no-selector “general”
   route.
3. Exact canonical flagships and bounded-auth retain byte-identical raw source,
   source maps, pretty/compact UPLC, fingerprint, `compile_artifact`, and
   retained vectors. CPU/memory values and runtime classification remain
   exact; approved JSON serialization can differ only by the frozen
   specialization field/schema change. The adjacent legacy line DSL remains
   byte-identical.
4. Stamp exactly the public surfaces frozen by the decision: flagship plan
   JSON; bounded plan, manifest/check, explain, eval, and cost JSON;
   flagship/native CLI success records; and public docs. Do not stamp raw
   formatted source, raw source maps, UPLC, compact UPLC, fingerprints, or the
   installed OCaml `compile_artifact` record. “Compile record” means the CLI
   compile success record only. Do not invent an FE “receipt”; shared family
   receipt schemas are controller-owned and require a separate integration
   slice only where they actually carry CardaLog route kind.
5. Update the public interface comments, example README, and existing audit
   docs. Remove the stale “smoke skeleton,” false general-route advice, and
   stale fixed-eight input-table wording. Distinguish default capacity from the
   derived eligible-row/runtime bound.
6. Tests pin exact JSON keys/values, CLI text, diagnostic code/location,
   no-write-on-error, artifact byte identity, and installed API compatibility.
   Use fresh fixtures for every mutation.
7. Run the exact bounded gate below. Commit when green.

```sh
timeout 600 nix develop -c dune build test/cardalog/test_tooling_cli.exe test/cardalog/test_cardalog.exe
timeout 600 nix develop -c dune exec test/cardalog/test_tooling_cli.exe
timeout 600 nix develop -c dune exec test/cardalog/test_cardalog.exe
timeout 1200 nix develop -c make test-cardalog
timeout 600 nix develop -c make examples-cardalog
timeout 600 nix develop -c make test-family-native-identity
timeout 600 nix develop -c make test-family-portfolio
git diff --check
```

## Non-goals

- Generic checked-Horn/aggregate retained lowering
- An on-chain Prolog/Datalog engine
- Comparison operator expansion, L-C3D, LSP, or external sign-off
- Controller-owned family receipt/census changes
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the frozen decision text, initial red and final green commands, exact
code/location/JSON table, artifact identity evidence, commit hash, changed
paths, and final `git status --short` output.
