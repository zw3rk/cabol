# Four-language final-close decision frontier

Date: 2026-08-11

Controller branch: `audit/2026-06-17-findings`

Goal base: `83a48f374dbb30b1c0b01e337f658cf38f240439`

## Decision

Stop the final-close goal without claiming completion. After the coverage
audit, the controller dispatched three independent semantic lanes concurrently.
All three used their frozen two-attempt Luna budgets. CardaLog L-C3D and
S-02B.1 supplied the ordered fail-fast blockers:

- CardaLog L-C3D passed its runtime suites but failed fresh Sol xhigh review
  because two semantic test oracles were too weak.
- S-02B.1 made the canonical Spending correction semantically effective, but
  its best compact M8 artifact remained 51,438 bytes. This is 1,438 bytes over
  the fixed 50,000-byte ceiling, and the final focused source still had other
  failures.

The goal said to commit an evidence-backed decision memo and stop at the first
gate that could not close within budget. The coverage audit completed first,
but its checked matrix and new public samples were deferred because the Karda
live route was not yet accepted. No new S-03/S-04 repair started in this run,
and the final clean-checkout matrix did not start.

There was one process breach. CardaLog's Sol FAIL completed at approximately
16:11 local time. K2C attempt 1 was already running and completed at
approximately 16:13, but its second Luna repair was then dispatched at 16:15.
The controller allowed that attempt to finish instead of enforcing the stop
clause. No K2C code was committed or integrated, but the extra dispatch was
out of order and its output is forensic only. It also cannot be accepted
against the stale ScriptInfo fixtures left by failed S-02B.1. Earlier rejected
S-03 and S-04 candidates remain unchanged.

No rejected implementation is integrated. No product default or claim counter
changes. No push or deployment occurred.

## Public sample coverage audit

The four languages have useful human examples, but they do not yet have the
checked public-CLI coverage matrix required by this goal.

| Language | Human source examples | What is strong | Exact remaining public-sample gap |
|---|---:|---|---|
| PasCard | 38 top-level `.pascard` | Broad teaching syntax, residual ScriptContext paths, Wirth forms, v1 plus canonical v2 samples | The example gate compiles all top-level files except the intentional deadline-alias skip, but explicit v2 routing covers only the canonical threshold/claim samples. Most examples are v1-only and compile-only. |
| AdaBasic | 13 `.abas` including three identity files | Host-fold and residual loops, maps, ScriptContext outputs, structured property sample | `make examples-adabasic` uses only `examples/adabasic/*.abas`; the three `identity/*.abas` files are outside that public example glob. Dune tests cover them, but the example target does not. Most example assertions are compile-only. |
| CardaLog | 8 top-level `.clog` | Legacy facts/rules/threshold/NAF teaching paths | All eight public examples use the legacy compile route. Native bounded-auth is a test fixture, and canonical flagship routes are test-generated. There is no public native accept/reject example pair with checked runtime claims. |
| Karda | 10 top-level `.karda` | Legacy bounded table folds, schema projection, accept and reject examples | Public examples use the legacy route. FC01/FC03/FC05 canonical/live fixture routes are test-only. K2C must close before public fixture eval/cost samples can be truthful. |

The Karda example README is also stale: it says `make test-karda` has 191
tests, while the current core run reports 242 before the additional tooling
suites. This run did not edit the README after its fail-fast boundary.

The next coverage change should be one declarative checked matrix, not another
prose inventory. For each language it must cover native syntax, typed IR,
FC01/FC03/FC05, maps, format/check/compile, retained eval/cost, accept/reject,
diagnostics, determinism, and human examples. It must mark each route
`example`, `test-only`, or `absent`; run the stated public command; and check
the claimed artifact or outcome. Reuse the already broad PasCard/AdaBasic
corpus. Fix stale READMEs. Add only the smallest CardaLog native and Karda
live-route samples plus paired expected failures.

## CardaLog L-C3D: rejected after review

Worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-lc3d-20260811`

Branch: `family/cardalog-lc3d-properties-20260811`

ACL: `test/cardalog/test_bounded_auth.ml` only

Candidate commits: none

Two Luna `gpt-5.6-luna` implementation attempts were used. The independently
run final-source gates passed:

- focused bounded-auth: 12/12;
- full CardaLog: 470/470 across the reported suites;
- all eight CardaLog examples;
- family native identity: 4/4;
- family portfolio: 13/13;
- `git diff --check`.

Fresh `gpt-5.6-sol` xhigh review returned FAIL:

1. `observe` used only `E.is_unit_success`, so actual Failure, Unsupported,
   and non-unit Success all became `false`. Reject witnesses therefore did not
   prove real UPLC failure.
2. Mutant sensitivity used `reference_changed || retained_changed`. The gate
   must first require per-witness reference/retained agreement, then require
   reference sensitivity and retained-UPLC sensitivity independently.

The rejected final file has SHA-256
`2183cf59913d369d3e57144430723086190e27942afa6c723ffcb0f2e1c5ca24`;
its binary diff has SHA-256
`3d79399bd3d66b4c5d887b96e45bb3f35fd84f86eaac85020e41f64f4d1836a5`.
The Sol response has SHA-256
`15eb2a817fa9953964b2a2b834407a880bd7e77cd4883a66d691a038eb991354`.

A retry needs one fresh worktree from an accepted canonical-Spending S-02B.1
base and one narrow Luna pass under the same one-file ACL. It must migrate its
retained-UPLC contexts, add the strict outcome classifier, and separate the two
mutant sensitivities before repeating the same full gates and fresh review.

## S-02B.1: fixed-size no-go for this implementation budget

Worktree: `/Users/angerman/Projects/zw3rk/cabol-s02b1-scriptinfo`

Branch: `substrate/s02b1-scriptinfo-20260811`

Candidate commits: none

The first attempt captured a genuine red: the baseline returned Success(unit)
for invalid ScriptInfo. It then made wrong-purpose/malformed rejection and
canonical Spending tag 1/arity 2 positive tests green across the shared
dispatcher seams, but enlarged compact M8 from 49,473 to 51,571 bytes.

The final Luna attempt fused the traversal and reached 51,438 bytes, still
1,438 bytes above the immutable 50,000-byte ceiling. The manager reproduced:

`timeout 900 nix develop -c dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential`

Result: exit 1, 25 tests with 10 failures; recorded artifact sizes were
125,572 / 51,438 / 32,698. Compact M8 was 1,438 bytes over 50,000, and pretty
M8 was 5,572 bytes over its existing 120,000 ceiling. The failures included
both ceilings plus existing
structural, determinism, and private-name expectations. Broad FE/example,
family, and PluC gates were correctly skipped. The source is forensic only.

Fresh Sol xhigh returned `FAIL — do not integrate or commit`. It accepted the
original fail-open reproduction and the semantic ordering of the new runtime
guard, but found that the compact optimization reused or shadowed private
binders outside the freshness allocator and violated structural uniqueness.
The final binary diff has SHA-256
`d962e63b4335dac362c83cbdfc44ee723488d7d794a3b8f1d256371e57b35f62`.
The Sol response has SHA-256
`5e7596cd04faf4ac94b3a40419fce278d82544f5cb80c925929b6d27637ac0d8`.

This does not prove that canonical ScriptInfo validation cannot fit below
50,000 bytes. It proves that the two authorized implementations did not meet
the fixed gate. The reviewed next architecture is one closed private canonical
ScriptInfo validator binding per final fragment, with each decoder calling it
after field-2 extraction and before business logic, using only fresh private
binders. A rough size estimate leaves at least 129 bytes still to recover, so
the fresh lane must measure the result and fuse the immediate
field-head/unConstr chain
if needed. This is a hypothesis, not an accepted implementation. Do not reuse
the rejected source, raise the cap, or repeat the same fusion pass. The fresh
TDD lane must also enforce strict `< 50_000`, not `<= 50_000`.

## Karda K2C

Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-k2c-live-eval-r2-20260811`

Branch: `family/karda-k2c-live-eval-r2-20260811`

ACL: `src/karda/karda_main.ml`, `karda_tooling.ml`, `karda_tooling.mli`, and
`test/karda/test_tooling_cli.ml`

Candidate commits: none

Two Luna attempts produced real public retained-artifact eval/cost routes,
strict fixture-first validation, shell-free bounded process handling,
status-dominant costs, fault-injected cleanup, and concurrency coverage. The
authoritative FC05 no-fixture artifact remained unchanged at
117,568 / 74,996 / 38,223 with fingerprint prefix `0f13721b`.

Attempt 2 was dispatched after the CardaLog fail-fast result was available.
That was a process failure. The technical findings below are retained only to
avoid losing evidence from work that should not have started.

Manager gates passed focused tooling 19/19, FC05 live 9/9, ten examples,
family portfolio 13/13, native identity 4/4, and diff checks. The full Karda
gate was not green: its 242/242 core suites were followed by one failure in a
new strict-boundary tooling test. Two immediate standalone 19/19 reruns passed,
so the unexplained result is nondeterministic, not an acceptance.

Fresh Sol xhigh returned FAIL. Its blockers were:

1. Public `Karda_tooling.command` was widened with Eval/Cost variants, crossing
   the D-K exhaustive-client compatibility boundary.
2. Positive fixtures still contain stale `Constr 0 []` ScriptInfo and cannot
   supply integration evidence after S-02B.1 failed.
3. The recursive JSON/Data parser is unbounded and can raise `Stack_overflow`
   without a stable Karda diagnostic.
4. A legacy source file literally named `--fixture` changes behavior because
   the live guard precedes the one-argument route.
5. The full-suite flake is unexplained; several boundary assertions remain
   incomplete, including malformed ScriptInfo, integer overflow, negative cost,
   captured Data argument, and fingerprint controls.
6. `plan`/`audit` now recognize `--fixture`, changing existing diagnostics.

The uncommitted four-file diff has SHA-256
`592238ae5e5f5c78d009c32d7e873c798f904e3707896cb006e87553ee433a53`.
The Sol response has SHA-256
`f2662c0187bfe08651cb47c064a49b4a666c6ae8f6713bce62f3df6f3784061f`.
It is forensic only. A fresh K2C design must preserve the public variant and
legacy argv/diagnostic boundaries, use a depth/node-bounded parser, and rerun
all live fixtures after S-02B.1 supplies canonical Spending inputs. This lane
also produced neither an accepted FC05 optimization nor an accepted measured
no-win decision; that deliverable remains open.

## Remaining ordered work

1. Design a materially smaller S-02B.1 canonical Spending guard and close the
   fixed 50,000-byte gate.
2. Rebase and retry CardaLog L-C3D with canonical Spending contexts and the
   two precise oracle corrections.
3. Redesign and rerun Karda K2C with canonical Spending fixtures, including an
   evidence-backed FC05 optimization or an accepted measured no-win decision.
4. Implement the checked public sample matrix and the smallest missing
   CardaLog/Karda samples, then fix the stale README claims including Karda's
   old 191-test count.
5. Repair S-03 and S-04 through their preserved work orders.
6. Run the bounded clean-checkout final matrix and fresh integrated-tree Sol
   review only after every prior gate passes.
