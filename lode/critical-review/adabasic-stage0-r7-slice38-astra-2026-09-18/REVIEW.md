# AdaBasic Stage 0 R7 slice 38 — independent Astra review

**REJECT integration and cherry-pick.** The candidate retains all **56 accepted
wrong identity results** from slice37. The focused suite has **87 passes and
seven failures out of 94 tests**: both new identity tests and **five retained
expression-open/local-exception tests** fail. Literal-pattern positives and
malformed constant discriminators are repaired. Literal-pattern metadata erasure
still reaches Git, and missing local-exception alias metadata is a new early
boundary regression. Obligations 1–8 remain open. No heavy build, integration,
or product acceptance is granted.

Candidate: `c2d95887d785b77c1df6509990837e37e36948c7`, branch
`family/adabasic-stage0-r7-slice38-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice38-luna`.
Base: `e519b3943362b91c68777da81b8219f685f13329`. Reviewed commits:
`e2f2353dd53ca8a8b50a5dac5e8db378eb5d23a0` and
`c2d95887d785b77c1df6509990837e37e36948c7`.

The seven-file range changes the helper source and four tracked helper artifacts,
`lib/checker.py`, and the new `fixtures/test_slice38.py`. **No resolver or evaluator
implementation changed.** The reported experimental resolver is absent from this
range. Its reported recursion failure is not an independently reproduced result.
The conclusions below concern the frozen, retained candidate.

Controller preflight: `e5fe9345bab910a7aa09c78caa8595ba484c9d39`, branch
`integration/four-language-completion-20260908`. Consulted the supplied and on-disk
agent rules, locked migration goal, Stage 0 orders, Phase 8 authority and AdaBasic
checked meaning, live state/readiness context, and the complete slice37 rejection.
No applicable `CONTEXT.md` was found. Locked source and corpus dispositions are
unchanged.

## P1 — all three rejected identity families remain wrong

The independent collector uses **P**, the same accepted **167-byte** legacy
AdaBasic string retained in slice37, and **O**, `"ordinary text"` (**13 bytes**).
OCaml **5.3.0** executes each complete source independently. Generation uses the
unaltered producer. Fresh checking clears both caches, JSON-round-trips the
report, and recomputes its digest. Every row below has zero evaluator obligations.

| Retained runtime family | Cases | Wrong consumer result | Fresh checks accepted |
| --- | ---: | ---: | ---: |
| Enclosing declaration versus inner parameter | 24 | 24 | 24 |
| Exported functor captures outer parameter | 32 | 16 | 32 |
| Exported functor retains outer allocation | 24 | 16 | 24 |
| **Total** | **80** | **56** | **80** |
| Eight independently renamed probes | 8 | 8 | 8 |

Every runtime exits zero. Both polarities, alias/include bodies, relevant nesting
depths, direct/aliased exported functors, both argument orders, and both actual
outer applications remain represented. The 24 correct controls in the 80-case
matrix also retain their results. None of these red cases is an incorrect test.

### An enclosing declaration still overrides the newly bound parameter

```ocaml
module NF = struct exception E = Stdlib.Not_found end
module Outer () = struct
  module X = NF
  module Inner (X : sig exception E end) = struct module N = X end
  module Fresh = struct exception E end
  module M = Inner (Fresh)
end
module R = Outer ()
let n = String.length
  (try raise R.M.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime returns 13; the producer claims P's consumer. Swapping P/O returns 167
but loses that consumer. The fresh trace again shows `resolve_functor_parameter`
returning `Outer.Fresh`, the `Outer.M` application in R, and `Outer.Inner`.
`resolve_module_reference` then sets both `parameter_is_current = true` and
`local_declaration_shadow = true` and resolves X to NF.

The fault is `lib/virtual_hosts.py:944–951`: `_belongs_to_instance` proves that
the enclosing declaration belongs to some captured allocation, then that fact
is used as proof that the declaration shadows the inner parameter. Allocation
membership does not establish lexical precedence. The inner parameter must
shadow the enclosing X; later declarations or opens in its own body can shadow
the parameter. A blanket preference for parameters would break those controls.
All 24 depth-0/1/3, alias/include, unit/named-outer, and polarity cases remain wrong.

### An exported functor loses its defining environment when applied

```ocaml
module X = struct exception E = Stdlib.Not_found end
module Outer (X : sig exception E end) = struct
  module Inner () = struct module N = X end
end
module A1 = struct exception E end
module A2 = struct exception E = Stdlib.Not_found end
module R1 = Outer (A1)
module R2 = Outer (A2)
module M1 = R1.Inner ()
module M2 = R2.Inner ()
let n = String.length
  (try raise M1.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime returns 13; the report claims P. The callee reference resolves correctly
to `Outer.Inner` carrying R1. However, `module_export_sources` at `:1102–1108`
returns M1 as the new application instance without retaining a link to R1's
captured environment. `resolve_functor_parameter` at `:825–872` sees only M1,
finds no X parameter on Inner, and returns `None`. Lookup then selects global X.
The argument that happens to alias Stdlib masks the error; swapping the actual
arguments and selecting either result makes that distinction observable.

### Captured declarations lose their actual allocation owner

```ocaml
module Outer () = struct
  module Base = struct exception E end
  module Inner () = struct module N = Base end
end
module R = Outer ()
module S = Outer ()
module A = R.Inner ()
module B = R.Inner ()
module C = S.Inner ()
```

`A.N.E` and `B.N.E` must be the same exception as `R.Base.E`; `C.N.E` must differ.
The fresh traces resolve Base through both A and C to the same **uninstantiated**
`Outer.Base` declaration. Cross-owner equality is wrongly accepted, while direct
owner equality with `R.Base.E` is wrongly lost. Sixteen of the 24 paired cases
remain wrong. Source path equality cannot represent generative allocation, and
stamping every captured declaration with the inner application's allocation
would also be wrong.

## P1 — new helper variants break retained expression semantics

`bin/ast_inventory.ml:26–29` now emits `expression-open` and
`expression-local-exception`. The tracked executable really emits those kinds.
The unchanged consumers in `lib/virtual_hosts.py` still dispatch on `expression`:

| Consumer | Relevant location | Consequence |
| --- | --- | --- |
| `scope_path_for` | `:744–753` | Its generic-expression scope classification was not audited with the producer change. |
| `open_is_visible` | `:1236–1243` | The expression-only open scope rule does not recognize the new kind. |
| `visible_open_targets` | `:1267` | New expression opens are skipped. |
| `local_open_events` | `:1302` | The same opens are absent from local lookup events. |
| `result` | `:1861–1868`, `:2022–2025` | Local exception bodies fall through to an unsupported result. |
| `raises` | `:2137–2149` | New expression wrappers lose their child-effect traversal. |

Five **unchanged** focused tests fail:

- slice28 `test_expression_open_is_scoped_to_its_expression`;
- slice28 `test_local_exception_declaration_shadows_open_without_obligation`;
- slice29 `test_expression_open_shadows_enclosing_exception`;
- slice30 `test_expression_open_alias_captures_the_opened_module_identity`;
- slice30 `test_nested_expression_opens_share_module_occurrence_environment`.

The independent `slice38_regressions.py` collector runs both polarities of these
five semantic families with P and O. All ten sources are valid OCaml and return
the expected 13 or 167. At the immutable base, all ten have correct consumer
polarity, no obligations, and accepted fresh checks. At this candidate, the five
P-returning cases lose their consumer, **all ten gain obligations**, and all ten
fresh checks still accept their reports. The obligations are
`unsupported-try-handler` or `unsupported-expression-local-exception-result`.
This is a verified loss of supported reconstruction, distinct from the 56 silent
identity errors above.

For example, `try (let open M in raise Not_found) with ...` no longer propagates
the enclosed raise through the renamed wrapper. Merely adding the new kind to
open lookup does not repair effect traversal. Conversely, restoring traversal
without restoring scoped lookup would select the wrong exception. The helper,
schema, expression result/effect rules, and lexical consumers require one
coordinated change. Reverting to ambiguous generic kinds would reopen erasure.

## P2 — literal-pattern erasure survives; missing alias is a new wire hole

The literal-pattern producer remains `binding-pattern-pattern`
(`bin/ast_inventory.ml:30–34`, `:124–132`). The checker enters its constant branch
only if `constant_kind` exists (`lib/checker.py:513–516`). Starting with an accepted
report for an unused `function "foo" -> true | _ -> false`, replacing the literal
detail with `{"bindings": []}` still passes wire validation. A literal needs a
discriminator that remains mandatory when its payload is erased.

For a valid local exception, the new checker branch at `:466–472` validates the
name and true `local_exception` flag but does not require `alias`.
`detail_allowed` rejects extra keys; it does not require every allowed key.
The `required_detail` map at `:498–509` omits the new expression kinds.
Removing only `alias` therefore passes wire validation. A separate paired probe
without any literal pattern verifies that the base accepts the authentic producer
and rejects this omission early; this candidate accepts the authentic producer
but admits the omission across the boundary.

Both attacks have these independently observed outcomes:

| Entry/probe | Literal-pattern payload erased | Local-exception alias omitted |
| --- | --- | --- |
| Supplied bundle, nine guards | Calls `authenticate_source_bundle` | Calls `authenticate_source_bundle` |
| No bundle, nine guards | Calls `freeze_source_bundle` | Calls `freeze_source_bundle` |
| Real Git/source-read denial | Attempts `git … ls-tree -rz --name-only <pin>`; `PermissionError: Git denied` | Same |
| Full supplied-bundle check | Refuses after one compiler-libs replay | Refuses after one compiler-libs replay |

The later diagnostic is `compiler-libs AST evidence mismatch src/adabasic/probe.ml`.
It does not satisfy the early boundary. The real probes use a newly retained
minimal Git repository, not a nonexistent synthetic path.

The following wire repairs do work:

- Entire expression-open and local-exception detail erasure now refuses before
  all nine guards, with and without a bundle. Real denial probes make no Git
  attempt. Ordinary-string detail erasure remains repaired.
- All **seven literal-pattern positives** now execute and pass fresh checking.
  All seven scalar argument variants and the retained legal generic expression,
  ordinary-string, and variable-integer controls remain accepted.
- All **57 malformed scalar-field/discriminator mutations** produce structured
  early refusals in both entries: **114 observations**, with zero guard calls.
  This includes all eight former list/dictionary discriminator `TypeError`s.
  Their eight real denial probes also refuse without external access.
- The six prior `null`/`0`/`false` call/argument collection mutations, plus string
  and object controls, retain early refusal. The updated slice36 wire collector
  has **26/26** guarded early refusals and zero real Git attempts.
- The **21 new literal-pattern refusals** introduced by slice37 and the **seven
  older retained refusals** still present there all become accepted again.
  The exact 28 before/after names are in `retained-status-comparison.json`.

## Test fidelity and limits

The two-line diff in `c2d9588` is one changed assertion input:

```diff
- expected = _runtime(source) == str(len(P)).encode()
+ expected = _runtime(source) == str(len(P_VALUE)).encode()
```

This correction is **semantically valid**, not test weakening. P contains the
**26 bytes of an OCaml string literal**, including quotes and the escaped newline.
`P_VALUE` contains the **23 decoded runtime bytes**. `String.length` returns 23
or 13 in these tests, never 26. The old comparison classified every case as
nonflow and could mask false negatives. The corrected comparison keeps the
runtime oracle independent and correctly exposes both polarities. No test that
existed at the base was edited; all retained tests keep their assertions.

The new tests are useful red characterizations but do not supply complete
acceptance evidence:

- `test_all_80_variants_match_independent_runtime_and_checker` stops at the first
  mismatch; the independent collector above actually runs all 80.
- `test_eight_alpha_renamed_controls_remain_paired` supplies eight positive
  versions of one owner-equality shape, renaming only the outer result. It does
  not run the eight retained renamed probes from four representative pairs,
  does not check each report, and stops at its first failure. The independent
  retained eight-probe collector covers the requested cases; all eight remain
  wrong and accepted.
- `test_expression_variant_erasure_refuses_early` asserts only final refusal.
  It installs no early-access guards and does not exercise the no-bundle entry.
  Its expression-open source also leaves A undeclared, so it is not a valid
  runtime positive. The review uses declared modules and guards both entries.
- The small `CONTRACT P` string is sufficient to test OCaml consumer selection;
  it does not establish a valid AdaBasic product. The retained 167-byte P and
  separate compiler controls supply that stronger positive evidence.

## Preserved controls and acceptance boundary

All **84 slice36**, **88 slice35**, and **82 slice34** runtime cases have correct
polarity and accepted fresh reports. The 82 include all **ten older survivors**.
The eight retained renamed failures and five new expression families are reported
separately above. Collector exit zero does not mean the candidate is accepted.

Structure null remains valid; empty, bogus, Stdlib, and non-string structure paths
refuse in all three binding projections. The retained slice35 wire matrix gives
**40/40** guarded early refusals. Or-pattern and reordered/multi-binding/nested
controls remain valid. All 35 binding attacks refuse; all 18 omission/retagging/
missing-metadata cases stop early; cross-file metadata swaps and wrong parse phase
refuse. Twelve projection mutations still stop before the proof operations.

Source-cache A → changed B at the same repo/pin/path → A retains helper and
AdaBasic process counts **1 → 1 → 0**. A real zero-second parser timeout retries
successfully with two processes. Returned-result mutation does not poison the
cache. Valid → forged parser evidence → valid remains accept → refuse → accept.
Cold frozen-bundle generation and fresh checking pass under real Git/source-read
denial; the denial controls actually deny access and altered bundles still
refuse. Both A4G controls retain `missing independent replay`. Assembly, source
offset, signature, wrapper, and comment controls retain their evidence. The
pre-existing unused-coercion control still refuses with `invalid AST span`.

The accepted legacy AdaBasic control passes. The unchanged locked FC01 fixture
still exits 1 at line 2 with **`ABAS-E2101: TARGET requires a dotted target name`**.
This remains the external frontend dependency. It does not authorize changing
`TARGET PlutusV3`, ordinary `VALIDATOR Claim`, `SPENDING CONTEXT Ctx`, or general
typed `DIM` initialization. No source migration or product qualification occurred.

All eight obligations remain open: (1) virtual-host reconstruction/provenance/
independent parser rerun; (2) complete AST evaluation and builder/assembly/
generated/transformed reconstruction; (3) semantic case/group/binding resolution;
(4) complete source/consumer ownership and behavior; (5) source-derived replacement
for limited legacy replay; (6) production reads-denied/no-oracle coverage;
(7) source/signature proof and complete typed dependencies; (8) bounded mutation
and full-candidate acceptance/integration gates.

## Exact next package proposed — slice39

Preserve slice38 unchanged. Freeze one isolated task worktree at this candidate,
with these separately committed repairs and a fresh Astra review. This is a
proposed next work order, not an integration order or an implicit build lease.

**39A — close the variant contract and restore its consumers.** Add paired tests
in `fixtures/test_slice39.py`. Retain the new expression discriminators; give
literal patterns an explicit constant kind. Require complete per-variant detail,
including pattern bindings and the explicitly nullable local-exception alias.
Validate discriminator types before lookup. Update scoped-open lookup, local
scope classification, result selection, and effect traversal for the exact
producer variants. Audit every generic-expression consumer listed above; do not
replace source-derived semantics with token or identifier matching. Keep legal
generic expressions and nonliteral patterns valid. Cover producer → generation
→ fresh checking → OCaml runtime, both polarities, and erasure before all nine
guards in both entries. Preserve the seven existing failing assertions.

**39B — represent module values, lexical environments, and applications separately.**
The repair needs explicit identities, not another path-prefix condition:

1. A declaration retains its immutable source declaration ID and structural
   lexical-scope parent. A resolved module value retains its actual instance and
   exported declaration/value references. Source names serve ordinary lookup;
   source path strings are diagnostic labels, not owner or precedence evidence.
2. A functor value contains its definition declaration ID and a **captured
   environment ID**. Export and alias operations preserve that value. Applying
   `R.Inner` must keep the captured environment from R, even at a top-level call.
3. An application has its own stable allocation ID and records the resolved
   functor value, actual arguments, and caller evaluation context. Resolve actual
   arguments in the caller's environment. Evaluate the body in the functor's
   captured environment extended by parameter bindings in declared slot order,
   then by body declarations and opens in source order. Anonymous/unit slots
   still consume arguments; later equal-name parameters shadow earlier ones.
4. Lexical lookup selects the innermost visible frame before comparing source
   order within that frame. Inner parameters shadow captured outer declarations
   and opens; later body declarations/opens shadow the parameter. Captured
   outer parameters remain available to nested closures.
5. Allocate each generative exception in its **defining evaluated body**. An alias
   or include preserves the referred value's allocation. Thus A/B below R share
   R.Base, C below S has S.Base, and an exception newly declared in Inner itself
   remains fresh for each Inner application.
6. Store environment, module-value, and application links by stable IDs in a
   finite reconstruction graph. Create/memoize an application identity once per
   source application and caller evaluation instance, independent of queries on
   its exports. Resolving an owner must follow stored links, not invoke general
   lookup to reconstruct its own identity. This removes the current conceptual
   cycle through `_instance_owner_paths` → `resolve_module_reference` → allocation
   ownership. Do not recursively serialize an already instantiated identity
   into another `inst:` string until it happens to compare equal. A recursion
   guard alone is not a semantic repair and must not silently drop exports.

This is a bounded replacement of the module/exception resolution machinery used
by `_ast_flow_analysis`, not a general OCaml interpreter rewrite. The reverted
experiment supplies no reviewed implementation to reuse. Keep its failure notes
if they exist; do not claim its root cause beyond retained evidence.

Proposed exact write ACL: `lib/virtual_hosts.py`, `lib/checker.py`,
`bin/ast_inventory.ml`, `bin/ast_inventory.{cmi,cmx,o,exe}`,
`fixtures/test_slice39.py`, and the named focused target in `Makefile`.
If a separate internal module keeps the implementation small, explicitly add
`lib/module_environments.py` to the frozen order before work starts. Existing
fixture assertions, public APIs, pinned inputs, census outputs, logs/receipts,
locked source, migration ledger, other frontend trees, and controller state are
outside this ACL. The helper source/artifact change requires the controller to
schedule the existing bounded command explicitly:

```sh
timeout 120 ocamlfind ocamlopt -package compiler-libs.common,yojson -linkpkg \
  -o bin/ast_inventory.exe bin/ast_inventory.ml
```

Add a documented focused Make target that runs the named slice28–slice39 modules
and `fixtures.test_virtual_hosts`, without implicit build or broad discovery.
Its timeout can follow the existing 300-second focused-test bound. Run the
retained **80 + 8 + 84 + 88 + 82** runtime matrices, all 94 current focused tests
plus new tests, and the ten new expression controls. Add same-caller/different-
captured-closure and different-caller/same-captured-closure cases so those two
links cannot be conflated. Include direct owners, inner generative declarations,
alias/include exports, parameter orders, and source renaming. Every formerly
supported case must have correct polarity, accepted fresh checking, and no new
obligation. Retain all wire, no-bundle Git denial, pattern/scalar, or-pattern,
provenance-before-proof, cache, and no-oracle controls above.

Freeze the resulting candidate for independent review. No broad discovery,
Dune/full lane build, production census/mutation/corpus, integration, cherry-pick,
push, or deployment is part of that bounded semantic gate.

## Commands, evidence, and preservation

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice38-astra-review-x44ykjz9/`.
It retains the collectors, complete runtime sources, wrong reports, raw outputs,
structured results, four fresh resolver traces, immutable-base controls,
preflight/worktree/process snapshots, comparisons, and preservation hashes.
Prior collectors were copied there. Retargeting changes paths/helper hashes;
two wire selectors were updated for the new expression discriminators so the
same erasure attacks still run. No old evidence was overwritten. Every helper
invocation is checked against its retained path/hash. Audit hooks prohibit
implicit builds.

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice38-astra-review-x44ykjz9
# Working directory: immutable slice38 candidate.
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 240 python3 -B "$EVIDENCE/slice37_flow.py"
timeout --kill-after=5s 910 python3 -B "$EVIDENCE/run_new36.py"
timeout --kill-after=5s 2950 python3 -B "$EVIDENCE/bounded_retained.py"
timeout --kill-after=5s 660 python3 -B "$EVIDENCE/run_followup.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/alias_field.py"
git diff --check e519b3943362b91c68777da81b8219f685f13329..c2d95887d785b77c1df6509990837e37e36948c7
# Working directory: immutable slice37 base.
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/base-control/immutable_focused.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/base-control/alias_field.py"
```

The candidate focused wrapper exits **1**: 94 tests, seven failures, zero errors,
**4.587 seconds**, 230 helper calls, zero builds. The correctly located base
wrapper exits **0**: 89 tests, zero failures/errors, **4.284 seconds**, 207 helper
calls, zero builds. `git diff --check` passes. Runtime processes have ten-second
limits; no campaign collector times out.

`run_new36.py` runs six sequential children with 90–240-second limits, all exit 0
in 1.823–13.676 seconds. `bounded_retained.py` runs twelve named sequential
children with 240-second limits, all exit 0 in 0.451–16.002 seconds. These are
the same bounded flow/provenance/cache/signature/byte controls named in slice37.
The follow-up runner executes six new/retained wire, renamed, trace, and
runtime collectors plus two base controls, each bounded at 60 or 90 seconds.

One **review harness invocation error** is retained: the follow-up runner first
ran the base focused wrapper from the candidate working directory. Tests with
relative helper paths hit the audit's immutable-artifact path assertion, causing
36 harness failures and runner exit 1. This is not a base semantic result.
The raw evidence is preserved as `base-control/wrong-cwd-*`. Rerunning from the
verified base working directory gives 89/89 passes as above. All other follow-up
children exit 0. The candidate's seven real failures are separate and unchanged.

The exact locked-fixture command and exit-1 diagnostic are in
`locked-fixture.json`; it invokes the retained AdaBasic executable with `check`
and a 20-second wall-clock limit. `make test` was skipped because it rebuilds the
helper and runs full discovery. No helper build, Dune, full lane, production
mutation/census/corpus, integration, or heavyweight gate ran. No performance
claim is made.

| Unchanged candidate file/tool | SHA-256 |
| --- | --- |
| `bin/ast_inventory.ml` | `83f3a6b75837c7161fc794eefaf519cdcbe57c1098443743d0777a61e2c43f43` |
| `bin/ast_inventory.exe` | `a62006b65b5886a2afdb55a44175ee6a9a33d95330bdf0326aab8dc5638e78d5` |
| `bin/ast_inventory.cmi` | `2b84d5c1a1fee4083ce7bf410374f383ee34f583d8e1c7bd4e6a40de564aafcd` |
| `bin/ast_inventory.cmx` | `2e9b5de9e08b0559bf1581c94ecb91c4e2296146a5ba36c6d5e3f474fab3125c` |
| `bin/ast_inventory.o` | `ec088c1d919c264caff5edd04ef5c1c8ca1d1790baecde78c8389e907c6d569a` |
| Retained AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

The helper source and tracked executable agree on the changed discriminators,
constant details, and still-generic literal-pattern kind in the producer probes.
The `.cmi`/`.cmx` inspection is retained. All four artifact bytes match the frozen
commit; no stale executable explains the failures. This source/protocol inspection
is not a reproducible-build proof; rebuilding was expressly excluded.

All **274 tracked candidate files** retain their preflight hashes. Candidate HEAD
and clean status remain unchanged, as do the base controls' HEAD/clean status and
the retained AdaBasic executable. Only this controller report is committed with
`git commit --only`. The protected migration ledger was neither edited nor staged;
its before/after SHA-256 is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
The controller's unrelated dirt and two untracked corpus goal/plan files remain
preserved. No push or deployment was made.
