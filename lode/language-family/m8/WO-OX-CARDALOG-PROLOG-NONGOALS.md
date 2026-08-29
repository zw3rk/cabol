# Work order — OX-H11 CardaLog Prolog non-goals

## Objective

Close OX-H11 with direct, retained evidence that CardaLog does not implement
Prolog control, dynamic-database, meta-call, cyclic-term, or unbounded-search
semantics. Keep the canonical typed Horn/Datalog surface and its finite,
declarative behavior.

## Ownership and base

- Work only in the assigned isolated CardaLog worktree.
- Base is the controller `master` commit named by the dispatcher.
- Write ACL: `src/cardalog/**`, `test/cardalog/**`.
- Do not edit other frontends, substrate, examples, frozen vectors, or `lode/`.
- Do not push. Do not add attribution trailers.

## Semantic law

The language does not provide Prolog cut, `assert`/`asserta`/`assertz`,
`retract`, meta-call (`call/1`), cyclic terms, order-dependent DFS, or
unbounded search.

Do not implement this with a substring scanner or a blanket predicate-name
blacklist. An ordinary declared relation whose name contains `assert`,
`retract`, or `call` is legal and has no magic behavior. Reject the prohibited
construct or unsupported semantic shape through the parser/typed AST/planner
at the earliest correct phase. A positive recursive typed-Horn program may be
parsed and planned when the existing language permits that; the product route
must still refuse any unbounded on-chain or DFS execution claim with a stable,
located diagnostic.

## TDD requirements

Commit the failing tests before the implementation if a code change is
required. Add direct cases for:

1. cut in a rule body (`!`);
2. dynamic-database-shaped `assert`/`asserta`/`assertz` and `retract` uses;
3. meta-call-shaped `call/1`;
4. a cyclic/self-containing compound-term shape;
5. a positive recursive path rule that must not reach an unbounded public
   compiler/evaluator route;
6. adjacent legal acyclic typed-Horn rules and legal identifiers such as
   `assertion`, `retracted_value`, and `callback_allowed`.

Exercise the strongest applicable sequence for each case:

- `Syntax.parse`;
- checked/planner APIs when parsing succeeds;
- public `cardalog check` and `cardalog compile` subprocesses.

For every public rejection require:

- nonzero exit;
- an exact stable diagnostic code and correct source path/span;
- empty success stdout;
- no requested UPLC, map, Flat, or CBOR artifact;
- no fallback route stamp.

Do not change a valid existing test to accept wrong behavior. Do not reserve an
ordinary relation name merely because Prolog gives that name special meaning.
If the current grammar makes one requested distinction impossible without a
new language decision, stop and report that exact case while completing the
unambiguous cases.

## Verification

Run with wall-clock bounds:

```sh
timeout 600 nix develop -c dune build @test/cardalog/runtest --force
timeout 1200 nix develop -c make test-cardalog
git diff --check
```

Report the exact commands, exits, test counts, commit range, and any residual
semantic decision. The final worktree must be clean.

## Independent-review rejection of the first implementation

GPT-5.6-sol xhigh rejected `aaf551c6e..bfc88431a` on 2026-08-29. Do not merge
that range unchanged. Repair and test all of these defects before requesting a
new cleared review:

1. Fallback suppression must use typed phase/error information. It must never
   scan a formatted diagnostic that includes user-controlled paths or source
   text. The same valid source named `control.clog` and
   `Prolog meta-call.clog` must take the same compile route and produce the
   same artifact.
2. Classify prohibited calls by exact semantic shape, including arity. An
   undeclared `call/2` must not claim to be prohibited `call/1`; the same rule
   applies to `assert`, `asserta`, `assertz`, and `retract`.
3. Recursion refusal must not disappear because an unrelated
   `tx_signatory` declaration exists. Do not invent bounds or discard planner
   errors while deciding whether the public route would claim unbounded
   execution.
4. Add declared exact-name legal controls for both `assert` and `call`. Take
   all four dynamic-database spellings through the public `check` and
   `compile` routes, not only the checked API.
5. Parse the public structured diagnostic exactly. Assert its code, path,
   line, and column as fields. A substring occurrence of a code or line number
   is insufficient. Add the hostile-filename regression from item 1.

The first review confirmed that bare `=` must remain the generic located
invalid-character refusal until OX-H05 decides comparison/unification syntax.
Do not introduce `CLOG-E2814` as part of H11.
