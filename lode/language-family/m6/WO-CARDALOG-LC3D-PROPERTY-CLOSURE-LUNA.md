# CardaLog L-C3D — semantic property closure on the accepted lane

> **Dispatch status:** Historical record only; not dispatchable. The shared
> lane identity below describes the completed packet and must not be reused.

This work order is prepared for the CardaLog GLM lane. Re-pin its base to the
then-current reviewed lane tip before dispatch; the planning base is
`f1153f91`.

## Fresh lane

Use the established isolated lane:

- worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog`
- branch: `family/cardalog-dev`
- planning base: `f1153f91`

Do not reuse, reset, clean, merge, or commit from these preserved rejected
worktrees:

- `/Users/angerman/Projects/zw3rk/cabol-cardalog-lc3`
- `/Users/angerman/Projects/zw3rk/cabol-cardalog-lc3b`
- `/Users/angerman/Projects/zw3rk/cabol-cardalog-lc3c`

They are read-only evidence. Inspect them when useful, but implement cleanly
from the accepted base. Do not cherry-pick `66e157de7` or `f21d25b08`.

## Role, ACL, and hard limits

You are the implementation workhorse. A middle-manager will inspect every
line, run independent gates, and obtain a fresh Sol xhigh review.

Write only:

- `test/cardalog/test_bounded_auth.ml`

Do not modify production code, interfaces, fixtures, Dune, Makefile, examples,
documentation, CLI behavior, default/no-flag routing, `--native bounded-auth`,
flagship routes, UPLC lowering, evaluation, cost, map policy, or output names.
Do not commit or push unless the manager explicitly asks after review. Do not
add attribution trailers.

This is a test-only property closure. If a property exposes a production defect,
stop and report the smallest counterexample. Do not widen the ACL or fix the
product in this lane.

## Why the older candidates were rejected

The accepted base already has useful bounded-auth tests, but its test named
`alpha-and-safe-ordering` compiles only an alpha-renamed source and a reordered
version of that same renamed source. It never compares the original source with
the alpha-renamed source. Exact UPLC-text equality is also the wrong oracle for
semantic invariance because harmless source order and source-map changes may
change artifacts.

Rejected L-C3b (`f21d25b08`) added strong duplicate/bound/reference cases and
passed 15/15 focused tests, but parts of its property proof remained weak:

- ordering variants were compared mainly to another compiled UPLC result, not
  independently to the reference executor with explicit expected outcomes;
- the NAF-first sentinel depended on exact source text;
- the parallel mutation test treated different plan/UPLC bytes as proof of
  different semantics;
- the alpha test still did not compare original versus alpha-renamed source.

Rejected L-C3c improved the semantic oracle but did not compile. At its line
214, a local `candidate` parameter lacked the explicit `B.candidate` type needed
for OCaml record-field disambiguation before `candidate.scheduled_goals`. That
is a test-only annotation failure, not a product defect. Do not reproduce it:
annotate record-heavy helper parameters explicitly.

## Required TDD seam

Use the existing independent paths in the test file:

1. parse/check/build with `B.build`;
2. compile the returned `B.candidate` with `C.compile`;
3. observe the retained UPLC with
   `C.evaluate compiled (expected_context signers)` and
   an exact `Cabol_backend.Eval_reference` classifier that distinguishes Unit
   success, Failure, Unsupported, integer success, and Boolean/non-Unit
   success; replacing it with `is_unit_success` must fail a mutation control;
4. independently analyze the same source and runtime signers through
   `Cabol_cardalog.Cardano_relations.analyze_source`, then execute it with
   `Cabol_cardalog.Reference_executor.execute`;
5. read the derived relation named by the candidate and reduce it to a Boolean
   authorization observation.

Build one small helper that returns both the reference observation and retained
UPLC observation. Every admitted semantic variant must use both paths. Give it
explicit types, especially `(candidate : B.candidate)` and
`(goal : P.scheduled_goal)`.

Do not manufacture a failing product test when the behavior already works.
For characterization properties, use positive invariance checks plus separate
negative sensitivity controls in the same green test. A semantically changed
allow/deny table must change at least one reference witness and at least one
retained witness, with explicit mutant expectations; this proves both oracles
are non-vacuous.

## Required property matrix

### A. True alpha-renaming

- Render the original one-variable authorization family and at least one
  capture-free alpha-renamed form (`Key` versus `Candidate`, for example).
- Compile the original and renamed forms. Do not compare only two renamed forms.
- Parse/check both and structurally prove the rule variable changed. Do not use
  an exact source substring as the proof.
- For an explicit witness matrix containing both accept and reject cases,
  require:
  - reference equals expected;
  - retained UPLC equals expected;
  - reference equals retained UPLC;
  - original observations equal alpha-renamed observations.
- Add a non-alpha semantic mutant, such as blocking or removing `alice`, and
  require separate reference and retained witnesses to differ from baseline as
  specified in G.

### B. Declaratively valid statement and goal ordering

Use a small structured renderer, not repeated exact-template substitutions.
Cover at least:

- declarations first;
- facts and rule interleaved;
- facts/rule before declarations, where the checked declarative language allows
  use before declaration;
- all six permutations of the allow, `tx_signatory`, and negated deny goals.

For every admitted variant:

- build and compile twice;
- require same-source plan/artifact/metrics/map/fingerprint determinism;
- run the full independent reference-versus-retained-UPLC witness matrix;
- structurally check the scheduled goals contain exactly one allow, one
  `tx_signatory`, and one negated deny goal;
- require the scheduled negated goal's input variable to be bound before it
  runs.

Do not require distinct source permutations to have byte-identical UPLC,
fingerprints, source maps, spans, or whole plans. Those are not the semantic
property. Do not sort away schedule evidence and then call the result plan
determinism.

At least one generated source must place the negated goal first in source order
and still compile because a safe schedule exists. Prove that source order
structurally from the checked rule, not with an exact string search.

### C. Unsafe negation

- Mutate the negated deny goal to use a variable that no positive goal can bind.
- Require rejection with `CLOG-E2301`.
- Require the error span to be the structurally located unbound variable span.
- Check useful message fragments (`blocked_member` or the rendered deny name and
  the unbound variable), but do not pin the entire diagnostic template.
- Keep the existing same-stratum negative-cycle rejection coverage.
- Do not confuse a textually NAF-first but schedulable rule with unsafe negation.

### D. Duplicate and actual bound policy

Characterize the actual intended finite policy with generated facts:

- duplicate allow fact: `CLOG-LC2-E-DUPLICATE-FACT`, second fact span;
- duplicate deny fact: same code and second fact span;
- cross-table overlap remains admissible and deny wins in both reference and
  retained UPLC;
- zero allow rows reject with `CLOG-LC2-E-BOUND`;
- one allow row accepts;
- zero deny rows accept;
- one and eight eligible derived rows accept;
- nine total allow facts with one blocked overlap and eight eligible derived
  rows accept;
- more than eight eligible derived rows reject with `CLOG-E2615`;
- nine unique deny rows are accepted when at least one allow authority remains
  eligible; require `bounds.deny >= 9` and require that eligible signer to
  accept in both reference and retained execution;
- eight runtime signers are handled according to the policy and a ninth signer
  returns exact `Eval_reference.Failure`.

The input allow/deny capacity is derived from the actual source table (with a
default of eight); it is not a universal eight-row input ceiling. The retained
derived relation and runtime signers remain bounded at eight. Characterize
those distinct facts and do not rewrite production semantics from this
test-only lane.

### E. Plan determinism

For each exact source, two independent `B.build` + `C.compile` runs must agree on
the candidate, retained plan, artifacts, metrics, program text, source-map
locations, residual mode, and fingerprint. This is same-input determinism.

For semantically equivalent but textually different sources, assert semantic
observations and safety evidence only. Do not use exact-template or byte identity
as the oracle.

Keep one parallel two-source build check, but prove each result against explicit
reference/UPLC observations. Merely asserting that two plans or UPLC strings are
different is vacuous.

### F. Reference versus retained UPLC

Use an explicit matrix with both truth values, including at least:

- no signers: reject;
- allowed signer: accept;
- blocked signer: reject;
- unlisted signer: reject;
- mixed unlisted plus allowed: accept;
- duplicate allowed signer: accept under Set semantics;
- duplicate blocked signer: reject.

Run it for every alpha/order variant, not only the canonical fixture. Assert at
least one accept and one reject observation overall, and use the semantic mutant
from A to prove sensitivity.

### G. Independent mutant sensitivity

For the non-alpha allow/deny mutant, assert the two sensitivities separately:

```text
exists witness where reference(base) <> reference(mutant)
exists witness where retained(base) <> retained(mutant)
```

For every mutant witness, require mutant reference = explicit mutant expected
= mutant retained. The expected mutant table is written independently of both
executors. Never combine the reference and retained sensitivity assertions with
`||`, and never accept “at least one path changed” as the property.

## Avoid false proof

Reject your own candidate if any of these are true:

- the original source is never compared with its alpha-renamed form;
- a label substring decides whether a property is checked;
- exact source text, exact UPLC text, fingerprint inequality, or plan inequality
  is used as a semantic oracle across different sources;
- reference and retained UPLC are not both evaluated for every admitted variant;
- all witness outcomes have the same truth value;
- the semantic mutant does not independently change both a reference
  observation and a retained observation;
- NAF-first acceptance is called unsafe-negation coverage;
- a callback uses `candidate.scheduled_goals` without a clear `B.candidate`
  annotation;
- existing tests are weakened or removed to obtain green output.

Prefer a concise table-driven corpus over hundreds of repetitive assertions.
Less code is better when it proves the same matrix.

## Bounded implementation gates

Run in the fresh L-C3D worktree:

```bash
timeout 600 nix develop -c dune build test/cardalog/test_bounded_auth.exe
timeout 600 nix develop -c dune exec test/cardalog/test_bounded_auth.exe
timeout 1200 nix develop -c make test-cardalog
timeout 600 nix develop -c make examples-cardalog
git diff --check
git status --short --branch
```

The first compile-only gate is mandatory. It must catch record annotation errors
before a full lane build. Record the exact focused test count and outcomes.

The reviewing middle-manager must independently rerun:

```bash
timeout 600 nix develop -c dune build test/cardalog/test_bounded_auth.exe
timeout 600 nix develop -c dune exec test/cardalog/test_bounded_auth.exe
timeout 1200 nix develop -c make test-cardalog
timeout 600 nix develop -c make examples-cardalog
timeout 600 nix develop -c make test-family-native-identity
timeout 600 nix develop -c make test-family-portfolio
```

After controller integration, run the project-wide bounded gate:

```bash
timeout 1800 nix develop -c make test
```

No Lake/Lean work is part of this lane.

## Manager review checklist

- ancestry is exactly based on the reviewed tip pinned by the middle-manager;
- changed path is exactly `test/cardalog/test_bounded_auth.ml`;
- rejected candidates remain untouched;
- no production/default/route/CLI/output change;
- no exact-template semantic assertions;
- original-versus-alpha proof is real and structural;
- statement/goal variants are all executed, not merely constructed;
- safe NAF scheduling and truly unsafe negation are distinct;
- duplicate and zero/one/eight/over-eight derived-bound policies have positive
  and negative cases, including the admitted nine-total/eight-eligible case;
- same-source determinism is exact; cross-source equivalence is semantic;
- every admitted variant compares independent reference and retained UPLC;
- accept and reject cases plus separate reference and retained mutant
  sensitivity prevent vacuity; no `reference_changed || retained_changed`;
- all record-field callbacks have explicit types where OCaml needs them;
- focused compile, focused run, full CardaLog, examples, family gates, and final
  controller test report exact commands and outcomes;
- `git diff --check` is clean and no commit/PR trailers identify an agent;
- a fresh cleared-context Sol xhigh review reports PASS before integration.

Return a concise implementation summary, exact test evidence, changed paths,
commit (only if authorized), and any production counterexample. Never present a
green test-only candidate as a product fix.
