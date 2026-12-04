# Karda R5 — tabular dialect retired, implemented in-controller

Date: 2026-08-16

Controller branch: `audit/2026-06-17-findings`

Base before this round: `0661e19a`

Authority: `lode/language-family/m6/WO-KARDA-NO-TABLE-R5.md` (frozen spec), and
the user-approved breaking decision in
`GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal`.

## Why the controller implemented this

The R5 work order requires a GLM frontend worker in an isolated Karda worktree
and says the controller must not edit Karda frontend paths. Both offload routes
were dead:

- ZCode/GLM returned **HTTP 401 invalid x-api-key**
  (see [`karda-no-table-r5-2026-08-14`](../karda-no-table-r5-2026-08-14/README.md));
- the codex account was **rate-limited until 2026-08-20**.

The user then instructed, verbatim: *"Don't use zcode. Just do everything
yourself with opus!"* That is an explicit, recorded authorization to override
the worker law for this task. It is an exception, **not** a repeat of the
2026-08-06 in-controller regression and not a precedent; `CLAUDE.md` records
the same thing at the point of the law.

Consequently the R5 acceptance clauses that depend on the offload process are
**not satisfied and are not claimed**: no dispatcher evidence, no
requested-vs-served model identity, no independent Luna manager reproduction,
and no fresh Sol xhigh reviewer. Everything below is single-agent work verified
by executed gates.

## What shipped

| Commit | Change |
|--------|--------|
| `4c8fd3c5` | `Migration` — the single owner of `KARD-E1008` |
| `82486dda` | boundary wired into `compile_auto` + CLI; examples and tests converted |
| `d184243a` | table parser, compiler, and `Table` API removed from the package |
| `258cde64` | C32 census reconciled with the retired dialect |
| `de76976e`, `e7f05357` | sample parity evidence repointed |
| `3239a29a` | family test gates repaired for a clean tree |
| `862ca9ff` | FC00 given a real array-language source, `&/ ()` |

### The boundary

`src/karda/migration.ml` is the sole owner of `KARD-E1008`, so the library and
the CLI cannot drift on the code or the message body. Detection is token- and
statement-aware, never a substring scan:

- `#`, `%`, `//` comments and string literal contents may mention retired words;
- an identifier that merely contains one (`table_total`, `TABLETOP`) is a name;
- retired forms are statement-leading `TABLE`, `ROW`, `SCHEMA`, `THRESHOLD`,
  `CONSTRAINT`, any non-vector `ASSERT`, and `SUM ( col )` anywhere.

`ASSERT <value> IN SIGNERS` stays valid for **any** credential. Canonical Karda
sums with `+/`, so `SUM(col)` is unambiguous.

`Surface.compile_auto` decides this first and fails closed. There is no
fallback into the table parser, so a malformed array program keeps its own
located array diagnostic — `array_showcase_malformed.karda` reports
`karda vector VALID-LOWER: need int`, never `KARD-E1008`. `compile`, `eval`,
and `cost` share that one boundary; the legacy table eval summary is gone.

### Unreachable, not merely refused

The table AST, parser, resolver, pretty printer, eval summary, and compiler
were deleted from `Surface` (586 lines), and the host `Table` IR left the build
and the facade. `table.ml` remains on disk as dormant, unbuilt migration
material; nothing but the facade ever referenced it. A **clean rebuild from an
empty `_build`** produces and installs no `Table` artifact. Two permanent
regressions now guard this instead of a one-off check.

`Array_core` and `Array_ir` are untouched, including internal data-model names
containing `table` or `row`.

## Gates executed

| Gate | Exit |
|------|------|
| `make test-karda` | 0 |
| `make examples-karda` | 0 |
| `make test-family-native-identity` | 0 |
| `make test-family-contract-coverage-audit` / `-self-test` / `check-...-generated` | 0 |
| `make test-family-contract-coverage` | 2 — honest RED, `EXPECTED-INCOMPLETE L0=32` |
| `make test-language-sample-parity-audit` / `-self-test` / `check-...-generated` | 0 |
| `make test-language-sample-parity` | 2 — intentionally RED, `non_example_cells=16`, unchanged |
| clean `dune build @install` from empty `_build` | 0 |
| `git diff --check` | clean |

The R5 suite (`test/karda/test_karda_migration.ml`, 19 tests) covers all seven
retired forms across `compile`, `eval`, and `cost` with non-zero exit, pure
stdout, no artifact written, and a diagnostic carrying the real path, line, and
column; the malformed-mate control; the installed-artifact and facade checks;
and directory scans proving no shipped example or family Karda source uses a
retired token.

Former positives were converted, not deleted, with inputs preserved: the
`compile_auto` TABLE equivalence, the empty-source legacy diagnostic, vector
whole-source strictness, the W5-009 CLI eval summary, K4 CLI compile, and the
tooling-cli legacy compile/eval/cost parity pair. 41 legacy-table test
functions and 8 `Table` host-IR functions were removed with the surface they
tested.

## Census reconciliation, and a correction it forced

Inventory is derived from tracked sources, so it moved: 115 sources to 109,
Karda 19 to 13, frontend 107 to 101. `karda_boundary` flipped from
`public_parser_accepts_table_syntax: true` ("observed blocker; parser
retirement not proven") to `false`.

The census classifier had frozen the signer exemption to the literal `"ben"`
fixture. That disagreed with the shipped language, which accepts
`ASSERT <value> IN SIGNERS` for any credential. The census now matches, which
reclassified four sources from `deprecated` to `frontend` — FC01 refund, FC02
`port_signer_only`, FC05 cancel, and `examples/karda/vault_s3_cancel` — none of
which was ever tabular. Two self-test assertions encoding the old exemption
were corrected rather than deleted; the discriminating negatives (trailing
token, table-form `ASSERT`, `ASSERT x IN TABLE`) all remain.

The C32 **semantic lock is untouched**: `EXPECTED_SEMANTIC_ROOT` still matches
and all 76 semantic and 54 ABI rows still observe their expected outcomes.
Inventory is not part of that root.

## FC00 × Karda: emptied, then refilled with real array syntax

FC00's Karda source was written in the tabular dialect. The work order forbids a
placeholder or a renamed rejected file, so it was first **removed and not
replaced**, leaving the cell with no source at all.

**2026-08-17 follow-up:** it now has a genuine array-language source. FC00 is
written `&/ ()` — the and-reduction of an empty guard vector, vacuously true,
the K identity `&/() = 1`. Every other Karda leg is a guard, so this is the
existing conjunction model at its zero case rather than a new concept. The user
chose this spelling over an `ACCEPT` keyword and over letting an empty file
accept.

Accepting must be written down: an empty or comment-only source still fails
closed, so no validator can begin accepting by omission. `&/ ()` constrains
nothing, so mixing it with a guard is refused in either source order, and a
duplicate is refused.

The backend builder is `Residual_sc_pred.compile_accept_all`, the same
unit-halt program the legs compiler already built internally.

**Labelling caveat, deliberate:** FC00 makes no ScriptContext decision — it
never reads the context, and the compiler says so with an unused-`ctx` warning
and a missing-error-case warning. It still stamps `[RESIDUAL-SC]`, because that
stamp distinguishes "the on-chain program produces the outcome" from a
host-folded constant, and there is no stamp for "no decision at all". Adding a
fourth `residual_mode` would ripple through every exhaustive match and every
language's pinned evidence, so it was not done. The `.mli`, the example, and
the examples README all state the limitation rather than letting the stamp
imply more. **Open question for review:** whether a distinct stamp is worth
that ripple.

The census counts moved 109 → 110 sources, Karda 13 → 14. The cell stays L0.

## Pre-existing failures found here, and what became of them

None were caused by this round: `git diff --name-only 0661e19a..HEAD` over each
suite's complete dependency set was empty when they were found.

**`test_c01_agreement` and `test_portfolio` — fixed (`3239a29a`).** Both were
broken the same two ways. Their data paths resolved through
`Filename.dirname` applied three times to `Sys.argv.(0)`, which carries no
directory under `dune test`, so the root silently became `"."` while the cwd
was inside `_build`. And neither stanza declared its data, so dune never copied
it; they passed only when run from the repository root against a build tree
left dirty by earlier runs. Both now search upward for the directory that
actually holds their data and fail loudly with the searched locations, and both
declare their trees.

`test_c01_agreement` had a third defect: it applied a dummy `Unit` to fixtures
that declare a LINKAGE SECTION, so the emitted V3 preamble died in
`unConstrData` before reaching the body. The accept assertions failed honestly;
the reject assertions **passed for the wrong reason**, since a decode crash is
also a Failure. Both now evaluate against a real Spending ScriptContext.
Verified from an empty `_build`.

**`flagship-envelope`, `threshold-v2`, `tooling-cli` — flaky under load, not
broken.** All three pass in isolation and fail only under `make test`'s
parallelism, always around the external `pluc` binary timing out or dying
(`signal -11`, `signal -7`). `Karda_tooling.serializer_timeout_seconds` caps
the configurable timeout at its 5-second default, so a loaded machine cannot
raise it — only lower it. Not chased here; the cap looks like the thing to fix.

**Blaster theorem annotations — stable, pre-existing, untouched.** 6 golden-text
assertions of 473 fail in the Lean theorem generator. Identical in every full
run, including the first one taken before any change in this session, and
`test/test_blaster_theorem.ml` last changed 2026-08-03. Either the generator
drifted or the goldens are stale; deciding which is a Blaster-subsystem
investigation, not language-family work, and it is left untouched rather than
guessed at.

After the repairs, `make test` shows no failure outside that Blaster subsystem.

## Still open

- R5's process clauses: independent manager reproduction and a fresh Sol xhigh
  reviewer of the complete diff.
- Whether `[RESIDUAL-SC]` should be split so a no-decision route like FC00 is
  not labelled as a ScriptContext decision.
- The `pluc` serializer timeout cap, which makes three suites flaky under load.
- The 6 Blaster theorem-annotation goldens.
- ~~Spending S-02 closure and the separate Minting boundary~~ — **done
  2026-08-17**. Remaining: FC00–FC07 L1–L3
  across four languages; L4 publication and visual QA; the final 32-cell audit.

Nothing was pushed or deployed.
