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
