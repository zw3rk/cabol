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

## Independent-review rejection of the second implementation

A fresh GPT-5.6-sol xhigh review rejected `b2c6ec6ca..299b75b49` on
2026-08-29. Do not merge that range unchanged. The focused and full CardaLog
gates were green, but the public `compile` route could still emit an unrelated
custodian artifact after the typed route rejected the source.
The verbatim review is retained at
`lode/critical-review/ox-h11-cardalog-prolog-nongoals-review-2026-08-29.md`.

Repair and retain regressions for all of these defects:

1. Once the typed route owns a source and returns a checked, planner, or
   bounded-auth error, public `compile` must not pass that source to a looser
   recognizer that can ignore rejected statements. Preserve a structured
   error value containing at least phase, code, span, and message until the
   CLI boundary. Do not decide fallback from a formatted string.
2. The following source must fail both public `check` and `compile`. It must
   write no UPLC or map and emit no success stamp. At `299b75b49`, `check`
   returned `CLOG-LC2-E-SHAPE`, but `compile` returned success and emitted a
   custodian artifact that discarded the recursive and negated semantics:

   ```prolog
   pred tx_signatory(payment_key_hash::out) is nondet.
   pred custodian(payment_key_hash::in) is semidet.
   pred blocked_member(payment_key_hash::in) is semidet.
   pred path(payment_key_hash::out) is semidet.
   custodian(cust).
   path(Key) :- path(Key), tx_signatory(Key), not blocked_member(Key).
   ```
3. Planner errors must dominate every retained compile route. Add the negative
   self-cycle below. At `299b75b49`, `check` returned `CLOG-E2201`, while
   `compile` emitted UPLC and a map:

   ```prolog
   pred tx_signatory(payment_key_hash::out) is nondet.
   pred custodian(payment_key_hash::in) is semidet.
   pred path(payment_key_hash::out) is semidet.
   custodian(cust).
   path(Key) :- tx_signatory(Key), not path(Key).
   ```
4. `auth_rule_family` is not a sufficient ownership test. A positive
   `tx_signatory` goal plus one negated goal does not prove the full
   bounded-auth shape. Do not exempt recursion until the exact candidate has
   passed the semantic checks that justify bounded-auth diagnostic precedence.
5. Repair `--family-diagnostic`. H11 failures currently produce empty output
   because the CLI reruns an unrelated surface compiler and converts the
   exception to `[]`. Both public `check` and `compile` must emit the actual
   structured failure. Tests must assert code, path, complete span, stage,
   notes, and related evidence rather than reparsing human text.
6. Keep bare `=` on the existing generic refusal, but preserve its stable
   code, source path, and exact span through public `compile`; do not replace
   it with the current unstructured `cardalog surface line ...` message.
7. The hostile-filename success regression must exercise a real successful
   fallback route. The retained bounded-auth comparison does not test
   fallback, and the retained typed-Horn fallback case fails under both
   filenames. Compare route, artifact bytes, map semantics, and diagnostics
   for `control.clog` and `Prolog meta-call.clog` using the same valid fallback
   source.
8. Audit the custodian and other fallback recognizers. They must validate the
   whole checked program and must not ignore the rule head, extra goals,
   recursion, negation, or unrelated statements. Prefer the singular typed
   ownership rule from item 1 over adding more string-based suppression.

The final invariant is stronger than an H11-code filter: positive recursion
and planner-cycle errors must dominate every retained public compile route.
Every public refusal must have empty success stdout and leave all requested
artifacts absent.

## Independent-review rejection of the third implementation

A third fresh GPT-5.6-sol xhigh review rejected the full
`b2c6ec6ca..5a9c8f31c` range on 2026-08-29. Do not merge that range unchanged.
The historical recursion miscompiles are repaired, but the public fallback
still accepts non-exact programs and can emit UPLC that ignores source
statements. The full review is preserved verbatim in
`lode/critical-review/ox-h11-cardalog-prolog-nongoals-review-2026-08-29.md`.

Commit new failing tests before the next implementation repair. Retain these
requirements:

1. Validate the complete checked statement inventory. An exact supported
   custodian source followed by `?- custodian(cust).` must not compile. A
   canonical FC05 dispatch source followed by an unrelated `ghost`
   declaration must not compile. Cover extra declarations, facts, rules, and
   queries for every retained family recognizer. Do not silently filter an
   unconsumed `Checked.statement_form`.
2. Validate exact declaration semantics, not only predicate-name sets. Modes,
   argument types and arity, determinism, and multiplicity must match the
   residual program that will be emitted. The review's noncanonical
   `tx_output(... ) is semidet` paid-sum program must not compile.
3. Narrow the bounded-auth recursion exemption to a candidate that has passed
   the complete exact bounded-auth semantic shape. A derived rule containing
   an additional self-call such as `eligible(Other)` must retain
   `CLOG-E2815`; it must not become a specialization miss.
4. A successful fallback artifact must contain a valid, decodable Source Map
   v3 with the actual input source and meaningful semantic locations. Empty
   string/default map substitution is a compiler failure, not success. The
   hostile-filename regression must decode and validate both maps, not only
   compare empty strings.
5. Preserve diagnostics as structured values across the Surface/family
   boundary. `--family-diagnostic` must emit schema, actual code, source path,
   phase/stage, complete span, notes, and related evidence where applicable.
   It must not collapse an actual family error such as `CLOG-E2780` into
   human-only `CLOG-SURFACE` at a different span. Tests must assert every
   required JSON field rather than ignore the residual object.
6. For each negative public compile probe, assert nonzero exit, empty success
   stdout, no success stamp, and absence of every requested UPLC/map/Flat/CBOR
   artifact. Keep the two already repaired historical miscompile regressions.

The next review range starts at `5a9c8f31c`. Request another fresh cleared
review only after the new RED and GREEN commits and every focused/full gate
pass.

## Independent-review rejection of the fourth implementation

A fourth fresh GPT-5.6-sol xhigh review rejected the full
`b2c6ec6ca..7575104ad` range on 2026-08-29. Do not merge that range unchanged.
The focused H11, full CardaLog, and native-identity gates pass, but the family
portfolio is red. The full review is preserved verbatim in
`lode/critical-review/ox-h11-cardalog-prolog-nongoals-review-2026-08-29.md`.

Commit new failing tests before the next implementation repair. Retain all
prior regressions and close these new blockers:

1. Restore the exact shipped standalone FC05 cancel source without weakening
   whole-program inventory checks. `fc05_cancel(Pkh) :- custodian(Pkh),
   tx_signatory(Pkh).` must compile through an exact typed route. Nearby head
   names, reordered or extra goals, declarations, facts, rules, and queries
   must still fail. Run `make test-family-portfolio` before claiming green.
2. Delete every decision based on scanning formatted diagnostic messages.
   Adding a comment such as `% CLOG-E2780` must not change the route, code,
   span, stream, or artifact result. Preserve structured Surface/family errors
   and select precedence by typed phase/code values only.
3. Audit every source-controlled `Z.to_int` in CardaLog recognizers. Replace
   unchecked conversions with explicit range/domain checks that return a
   stable located CardaLog diagnostic and no artifacts. The exact oversized
   `shared_valid_from` review probe must never raise `Z.Overflow`.
4. Follow the approved D-DIAG protocol exactly. A
   `cabol.family.diagnostic/v1` record has the closed authoritative schema
   implemented by `Family_diagnostic_v1`: `schema`, `code`, and complete
   `span`, with no additional `path`, `phase`, or `notes` keys. The source path
   remains an input to the compiler diagnostic but is not a v1 JSON field.
   Test output with the authoritative strict decoder and D3 consumer, not an
   ad-hoc permissive JSON parser.
5. Do not fabricate a generated position at line 1 to make an empty map look
   nonempty. Every retained fallback must either emit real named semantic
   sites from its lowering or fail compilation. Require exact input-source
   provenance; basename equality is insufficient.
6. Preserve the two historical recursion fixes, complete statement and
   declaration inventory, term-identity guards, exact family diagnostics,
   hostile-filename invariance, empty failure stdout, and no-artifact rules.

The next cleared review range starts at `7575104ad`. Request another review
only after a new trailer-free RED commit, a separate trailer-free GREEN
commit, focused H11, full CardaLog, native identity, and family portfolio all
pass from a clean ACL-compliant worktree.

## Independent-review rejection of the fifth implementation

A fifth fresh GPT-5.6-sol xhigh review rejected the full
`b2c6ec6ca..c9cacc625` range on 2026-08-30. Do not merge that range unchanged.
All requested gates and the semantic mutation probes pass, but the successful
fallback Source Map v3 describes a different generated document from the
UPLC file that the compiler writes. The full review is preserved verbatim in
`lode/critical-review/ox-h11-cardalog-prolog-nongoals-review-2026-08-29.md`.

Commit a new failing regression before the repair. Retain every prior
regression and close this blocker:

1. Emit UPLC text and mappings as one coherent artifact. Never attach mappings
   generated for discarded text to `arts.uplc_text`. Prefer compiling the
   residual program once with genuine per-lowering `source_map_locs` and
   `emit_source_map = true`. If post-generation remains necessary, publish
   the exact `uplc_text` returned by that generation step and recompute every
   derived fingerprint from those bytes.
2. Decode the emitted map in the regression. Assert every generated mapping
   coordinate is within the exact emitted UPLC text, including its actual
   line length. A decodable map is not sufficient.
3. Pin meaningful semantic mappings for the shipped standalone FC05 cancel
   source and the two-rule signer-count fallback. Do not satisfy this with a
   single propagated rule-head span. At minimum, prove that stable semantic
   names land on the generated builtins they describe and on exact source
   spans from the input file.
4. Retain exact source provenance, hostile-filename invariance, deterministic
   output, complete statement/declaration/term-identity validation, checked
   integer conversion, strict D-DIAG schema, and all no-artifact failures.

The next cleared review range starts at `c9cacc625`. Request another review
only after a new trailer-free RED commit, a separate trailer-free GREEN
commit, focused H11, full CardaLog, native identity, and family portfolio all
pass from a clean ACL-compliant worktree.
