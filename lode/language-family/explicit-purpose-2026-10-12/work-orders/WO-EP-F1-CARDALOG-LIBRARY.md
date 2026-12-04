# WORK ORDER — EP-F1: CardaLog as a compiler with a standard library

You implement this alone, in your own worktree, and hand back a branch that
builds and a short report. A reviewer reads your work afterwards.

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-ep-cardalog-lib`
- Branch: `family/ep-cardalog-lib`
- Authority: `lode/language-family/explicit-purpose-2026-10-12/DECISION.md`,
  sections "Standard library, not compiler", "What EP-F1 needs" and "The
  declaration syntax". Read them first.

## Goal

CardaLog is a logic language for Cardano validators. Its locked surface is
checked by a program that hard-codes the Plutus schema and the meaning of
every imported relation, and `cardalog compile` refuses every locked module
(`CLOG-LOCKED-ROUTE`). Older surfaces compile only when a program matches
one of a list of shapes.

Make the locked surface a real language: a small compiler that lowers any
well-typed clause, and a standard library, written in CardaLog, that holds
the schema and the relations.

## Read before you write

1. `test/family/locked_fc01/family_vesting_claim.clog` — the locked fixture.
   It must compile at the end of milestone 2. Never edit it.
2. `src/cardalog/locked_surface.mli` and `.ml` — the reader and checker for
   locked modules. It returns only a `summary`; there is no typed program.
   The hard-coded lists are `imported_relations` and `schema_constructors`
   (around `:758-808`). The head pattern walk starts around `:1028`.
3. `src/cardalog/planner.mli`, `checked.mli` — modes, strata, a mode-safe
   goal order for the older typed surface. Reuse the ideas or the code.
4. `src/cardalog/cardano_relations.mli` — the older surface's relation
   registry. Its comments say what each relation means.
5. `src/cardalog/bounded_auth_cps.ml` (180 lines) — a small, complete example
   of building CPS and calling the shared backend (`Cabol_backend.Cps_builder`,
   `Residual_sc_fragment`, `Compile`).
6. `src/cardalog/family_ports.ml` — today's shape matchers and helper-rule
   unfolding. A reference for behaviour, not a design to extend.
7. `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
   — the style guide. Rule CLG-25 stages the lowering with relation meanings
   pinned in a compiler table. The decision record replaces that step: the
   meanings go into library clauses.

## What you test against

No executor reads a locked module. `reference_executor` runs the older typed
surface on fact tables, not on a script context. It is not an oracle for a
compiled artifact. Take expected verdicts from these sources:

1. **Cases you write by hand** from the ledger's meaning, on concrete V3
   contexts. Existing tests under `test/cardalog` and
   `test/family/test_c01_agreement.ml` show how to build a context and call
   `Cabol_backend.Eval_reference.evaluate_validator_with_data`.
2. **Today's shape matchers.** The older-surface port of the same policy
   compiles today (for the fixture: `examples/family/contracts/FC01-vesting/cardalog/`).
   Its artifact must give the same verdict on the same contexts. The style
   guide says the relations' on-chain meaning exists only inside these hand
   ports, so they are the reference for behaviour. Rule CLG-25 lists the
   subtle points: infinite validity bounds, script credentials where a key
   hash is expected, output-datum variants, own-script-hash derivation.
3. **Optional: the locked CABOL fixture** `family_vesting_claim.cabol` is the
   same contract. If the two artifacts differ on a context, record the case
   in the report. Do not change CABOL.

## Milestones

Each milestone ends with a tree that builds, tests that pass, and a commit.
Finish them in order. If one is blocked, record why and stop there.

**Before you change code,** build at the base and record the exit code and
first diagnostic code of `cardalog check` for the fixture and for each of the
154 `.clog` files under `examples/corpus-idiomatic/`. The binary of
2026-10-08 gave 140 accepted and 14 refused with `CLOG-LC2-E-PARSE`. After
every milestone this list is unchanged.

### M1 — Library files and declarations

- **Modules resolve.** `:- use_module(name).` finds `name.clog`: first beside
  the importing file, then in the library shipped with the compiler. Keep the
  library sources in `src/cardalog/lib/`. Ship them so that `cardalog` works
  from any directory and when installed. Embedding the text in the binary at
  build time is the simplest way.
- **Data declarations.** `:- constructor(Type, Index, Term).` as decided: the
  index is written, a type is closed in its module, fields are positional,
  type parameters are allowed (`maybe(T)`).
- **Named types with no on-chain wrapper.** Use
  `:- scalar(Name, bytes).` and `:- scalar(Name, integer).` This spelling is
  provisional; keep it in one place so it is cheap to rename. The typed
  constant `pkh/1` becomes an instance of this.
- **The schema moves.** Write `cardano_plutus_v3.clog` with `script_context`,
  all six script-info shapes at the ledger's indices (minting 0, spending 1,
  rewarding 2, certifying 3, voting 4, proposing 5;
  `src/kernel/script_context.mli`), `maybe` (`just` 0, `nothing` 1;
  `src/common/plutus_v3.ml:134-138`) and the scalar types. The checker reads
  these declarations. Delete `schema_constructors`.
- **Relation signatures move.** Declare the imported relations in the library
  with the existing directives (`:- predicate/1`, `:- argument/4`,
  `:- determinism/2`). In M1 their meaning may stay in the compiler: mark
  each as a compiler primitive in one table.
- **Datum modules.** The checker has no datum schemas today. It infers field
  types from use and pins no constructor index. The corpus imports 79 datum
  modules that exist nowhere. Do not write them. The rule:
  - An import that resolves to a file takes its types and indices from it.
  - An import that resolves to no file keeps today's `check` behaviour.
    `compile` refuses that program with a located error on the import.
  - Write `vesting_datum_v1.clog` for the fixture and ship it in the library.
    The fixture's directory is pinned and must not gain a file. Take the
    constructor index and field types from the family's FC01 schema (the
    older FC01 port and the CABOL fixture), not from a guess.
- **Purpose forms.** With the schema declared, a validator states its purpose
  by what it unifies the script info with:
  - `main(_).` checks. Its body may not call a context relation.
  - A script info that is a variable or `_` checks, as today. The body may
    read the transaction and the redeemer, and nothing purpose-specific.
  - Each of the six script-info shapes checks with the right arity and is
    refused with a wrong one. Today only `spending_script/2` is accepted.
  - A head shape and a body relation that require different purposes (for
    example `spending_script(...)` with `mint_policy_id`) are refused with a
    located error.

  This is items 1 to 4 of `WO-EP-CARDALOG.md`; that order then keeps only its
  item 5.

Check: the baseline list is unchanged, and each purpose form has an accept
and a reject test.

### M2 — General lowering: the fixture compiles

- **A typed program.** Make the checker return the clauses with resolved
  types, modes and determinism, not only the summary.
- **Lowering.** Compile the exported validator to CPS:
  - a head pattern decodes the context, checks each constructor index from
    the declarations, and binds the fields; a mismatch rejects;
  - a test goal (`semidet`) becomes a test;
  - a goal over a bounded collection becomes a membership test when its
    arguments are bound, and a bounded search when they are not, within the
    declared `:- traversal_bound`;
  - a helper relation is inlined; there is no recursion.
- **The refusal goes.** `cardalog compile` lowers a locked module when every
  goal is lowerable. Otherwise it refuses with a located error that names the
  first goal it cannot lower. `CLOG-LOCKED-ROUTE` no longer covers a whole
  module.
- **Wrong purpose rejects.** A validator whose head names one script-info
  shape must reject every other shape and a malformed script info. A head
  with `_` or a variable there accepts in any role.

Check: the locked fixture compiles. Evaluate the artifact on concrete V3
contexts: accept when signed and at or after the deadline; reject when
unsigned, too early, the datum is absent, the datum has another constructor
index, the script info is malformed, and for each of the five other purposes.
Compare every verdict with the older FC01 port's artifact.

Only `compile` is required. `cost` and `map` should work where the artifact
gives them for free. `plan`, `eval`, `explain` and `format` may keep refusing
locked modules. Tests in `test/cardalog/test_locked_route.ml` pin the old
refusal for all seven commands. Change only the assertions that this
milestone makes false, and list each in the report.

### M3 — Relation meanings move into the library

- **Primitives.** Add one declaration that says "this relation is that
  built-in", with modes and determinism, for example
  `:- primitive(Name/Arity, Builtin).` (provisional spelling). The compiler's
  table then holds only primitives: Plutus Data access, comparisons,
  arithmetic, hashes, signature checks.
- **Lists and maps.** Add `list(T)` and `map(K, V)` with a bounded membership
  primitive and a lookup primitive. Traversal bounds apply to them.
- **Clauses.** Rewrite the imported relations as library clauses over the
  schema and the primitives, one family at a time: signers, validity, outputs
  and values, own-script identity, output datums, rewarding, minting,
  governance. The table to empty is `imported_relations`
  (`src/cardalog/locked_surface.ml:758`).

Check each family with hand-written cases. Where a shape matcher in
`family_ports.ml` covers the same policy, compare accept and reject verdicts
with its artifact, and record the UPLC text size of both. Measure only; do
not tune.

### M4 — Completeness

- Aggregates `count/2` and `sum/3` lower as folds.
- Ground negation lowers where the reference executor supports it.
- The build fingerprint of an artifact includes a hash of the library text.

## Rules

- **Write only here:** `src/cardalog/`, `test/cardalog/`, and your report
  `lode/language-family/explicit-purpose-2026-10-12/lanes/EP-F1-REPORT.md`.
  If you need a helper that belongs in `src/backend` or `src/kernel`, write
  it in `src/cardalog` and name it in the report.
- **Do not change:** the locked fixtures, any corpus `.clog` file, the style
  guide, or another language's code.
- **Older surfaces keep working.** Every existing test under `test/cardalog`
  passes, except the assertions you list as intended changes. Never weaken an
  assertion to hide a failure.
- **Tests first.** For each behaviour write the failing test, then the code.
  Every new check has an accept case and a reject case.
- **Less code.** Prefer the direct solution. New code goes into new modules
  of at most about 1,000 lines each. `locked_surface.ml` has 2,277 lines: do
  not grow it; move out what you rework. `src/cardalog/dune` lists its
  modules by name, so add each new module there.
- **Builds.** This host is shared and heavily loaded (load near 90 on 10
  cores), so a first build in a new worktree is slow. Use `dune build -j 1`
  only. Put `timeout` in front of every build or test command. Run one heavy
  command at a time. Build one target while you work, for example
  `timeout 3600 dune build -j 1 src/cardalog/cardalog_main.exe`. The lane's
  test command is
  `OUNIT_RUNNER=sequential timeout 3600 dune build -j 1 @test/cardalog/runtest --force`;
  run it at the end of a milestone, not after every edit. A timeout under
  load is not a test failure: rerun the smallest affected test once. Do not
  run the whole repository's tests. Never run `lake` or `lean`. Never signal
  a process you did not start.
- **Git.** Commit after each working step, on this branch only. Your sandbox
  cannot reach the signing key, so commit with
  `git -c commit.gpgsign=false commit`. The controller signs the branch
  afterwards. Never push. No attribution trailers in commit messages. Do not
  touch other branches or worktrees.
- **Sandbox.** You can write only inside this worktree. `dune`, `ocaml` and
  `git` are on the PATH. Install nothing. If a tool is missing, record it and
  continue with what does not need it.
- **Diagnostics** are located and carry stable codes. Use one new code range
  and list the codes in the report.
- **No ceremony.** One report, at most 100 lines: per milestone what works,
  what is refused, each changed assertion, the commands you ran with their
  results, and open problems. No evidence folders, checksum files, ledgers or
  extra documents.
- **Stuck twice, shrink.** If two attempts at one step fail, make the step
  smaller, write down the concrete blocker, and continue with what does not
  depend on it.

## Out of scope

- Strict `<` and infix arithmetic on the locked surface. That is a pending
  decision.
- Retiring the shape matchers or the older surfaces.
- Role branching beyond what head patterns already give.
- Any other language.

## Hand back

The branch builds, the lane tests pass, and the report says how far you got.
M1 and M2 are the minimum useful result. M3 and M4 as far as you reach.
