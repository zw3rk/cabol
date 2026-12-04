# AdaBasic Stage 0 R7 slice 37 — independent Astra review

**REJECT integration and cherry-pick.** All **89/89 focused tests** pass (86
retained plus three new tests). The candidate repairs all **34 slice36 wrong
cases**, preserves correct results for all **84 slice36 variants**, all **88
slice35 variants**, and all **10 earlier survivors**. However, 80 additional
valid OCaml programs expose **56 accepted wrong consumer results**, including
**four new regressions**. Erased expression-open metadata still reaches Git.
The new constant schema rejects valid literal patterns and raises `TypeError`
for malformed discriminators. Obligations 1–8 remain open. This review grants
no integration order or heavy build lease.

Candidate: `e519b3943362b91c68777da81b8219f685f13329`, branch
`family/adabasic-stage0-r7-slice37-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice37-luna`.
Base: `59fcc649287633125bea77f96dd35ef25905ca84`. Reviewed commits:
`ac0c6a7` and `e519b39`. Their eight-file range changes the helper source and
four tracked helper artifacts, `fixtures/test_slice37.py`, `lib/checker.py`,
and `lib/virtual_hosts.py`.

Controller preflight: `c8417f467f87393cbdeadecb5863ddad55c22d5c`, branch
`integration/four-language-completion-20260908`. Consulted the supplied and
on-disk agent instructions, locked migration goal, Stage 0 orders, Phase 8
AdaBasic locked source and checked meaning, live state/gaps/roadmap context,
and the complete slice36 rejection. No applicable `CONTEXT.md` was found.
Locked source, corpus dispositions, and physical-source acceptance are unchanged.

Below, **P** is the retained accepted **167-byte** legacy AdaBasic string and
**O** is `"ordinary text"` (**13 bytes**). OCaml **5.3.0** independently runs
each runtime source. Fresh checks clear both caches, JSON-round-trip reports,
and recompute their digest. Reports use the unchanged producer unless explicitly
labelled as hostile mutations. Bundles contain 186 paths, normally one nonempty
OCaml file and 185 empty paths. This is bounded synthetic evidence, not production
census or full-report acceptance.

## P1 — an enclosing declaration overrides the inner parameter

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

Runtime prints **13**. Generation claims P's consumer, and fresh checking
accepts with zero evaluator obligations. Swapping P/O prints **167**, but loses
P's consumer. Both reports are accepted. The immutable base gets this pair right.

The return trace verifies the cause. `resolve_functor_parameter` correctly
returns `Outer.Fresh`, the active `Outer.M` application, and `Outer.Inner`.
`resolve_module_reference` then sets `parameter_is_current = true` but also
`local_declaration_shadow = true`, and chooses the enclosing `Outer.X = NF`.
The new allocation-chain membership check at `lib/virtual_hosts.py:944–951`
admits an outer declaration as a shadow of the newly bound inner parameter.
The later current-parameter distinction protects opens only.

Alias and include forms, unit and named outer parameters, depths **0, 1, and 3**,
and both polarities give **24 accepted wrong cases**. Four depth-zero alias
cases are new regressions; the other 20 were already wrong. An enclosing
declaration must remain in the captured environment while the inner parameter
shadows it. Allocation membership does not establish lexical precedence.

## P1 — exported functor applications lose their captured environment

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

Runtime prints **13**; generation claims P and checking accepts without
obligations. The swapped pair also fails. The trace resolves the callee to
`Outer.Inner` carrying the **R1** instance. However, the body receives only
the **M1** allocation. `resolve_functor_parameter` at `:825–872` examines M1,
finds no parameter X on Inner, and returns `None`; it does not follow the
callee's captured R1 environment. The subsequent reference selects top-level X.
`module_export_sources` at `:1102–1108` supplies the application row identity
as the new instance without linking it to the resolved callee's captured owner.

Both argument orders, both actual outer applications, direct and aliased
exported functors, alias and include bodies, and both polarities give **32
variants**. Sixteen are wrong; all 32 pass fresh checking. All 16 failures
also exist at the base. The cases using the Stdlib argument happen to agree
with the incorrectly selected global X.

The lost environment also loses the actual allocation owner:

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
let n = String.length (try raise A.N.E with C.N.E -> P | _ -> O)
```

Runtime prints **13**; generation claims P. Both paths resolve Base to the
same uninstantiated `Outer.Base` declaration. Conversely, matching `A.N.E`
against `R.Base.E` should succeed, but reconstruction treats them as different
identities. Alias/include bodies, direct/aliased exported functors, same-owner,
cross-owner, direct-owner comparisons, and both polarities give **24 variants**:
**16 wrong**, eight correct. These failures also exist at the base.

| Additional runtime family | Variants | Wrong accepted | New regressions |
| --- | ---: | ---: | ---: |
| Outer declaration versus inner parameter | 24 | 24 | 4 |
| Exported functor captures outer parameter | 32 | 16 | 0 |
| Exported functor retains outer allocation | 24 | 16 | 0 |
| **Total** | **80** | **56** | **4** |

All 80 runtime commands exit zero and all 80 fresh reports accept. Every wrong
case has zero evaluator obligations. Eight additional alpha-renamed versions
of the four representative pairs reproduce their wrong results and accepted
reports. Complete sources, wrong reports, four resolver traces, and a separate
immutable-base replay are retained. The repair must carry declaration and
application identities explicitly; the source-path prefix tests in
`_allocation_owner_instance` at `:701–712` do not supply the missing environment.

## P2 — expression variant erasure still crosses the early boundary

```ocaml
module A = struct end
let other = "ordinary text"
let n = String.length (let open A in P)
```

Erase the expression-open node's entire `detail` object and recompute the
digest. The helper still uses generic `node_kind = "expression"` for the open.
`lib/checker.py:457–479` admits empty detail as an ordinary expression. Neither
the helper nor the checker change adds the discriminator required by slice36.

Both bundled and unbundled entries cross the nine-guard boundary: the former
calls `authenticate_source_bundle`, the latter `freeze_source_bundle`. The
real unbundled probe attempts `git -C <slice36-wire-repo> ls-tree -rz --name-only
<pin>` and hits `PermissionError: Git denied`. A full bundled check eventually
refuses after one compiler-libs replay. That later refusal does not satisfy
the required early boundary.

The same ambiguity affects `let exception E in P`: its valid report accepts,
but deleting its special expression detail crosses both early-entry boundaries
and refuses only after replay. Legal unused constraint, record, field, for-loop,
while-loop, and polymorphic-variant expressions continue to accept. They must
remain legal when the special variants become distinguishable.

Ordinary non-call string erasure is repaired. Both retained ordinary-string
attacks now refuse before all guards and make no real Git attempt. The new
mandatory string discriminator and fields cover those expression constants.

## P2 — literal-pattern schemas reject valid producers and admit erasure

Each prefix below, followed by `let n = String.length P`, is valid OCaml and
runs with output **167**:

```ocaml
let unused = function "foo" -> true | _ -> false
(* separate controls: 1, 'x', 1.25, 1l, 1L, and 1n *)
```

All seven fresh reports pass at the base. All newly refuse before replay with
`inventory rows row 185 ast node constant detail fields`. Their consumer facts
are correct and their evaluator obligations are empty.

The helper emits `bindings` plus the applicable constant variant fields for
literal patterns (`bin/ast_inventory.ml:125`). The checker requires `bindings`
at `lib/checker.py:517–519`, then compares the complete detail object against
an expression-constant field set that omits `bindings` at `:520–532`. No such
literal pattern can satisfy both requirements.

The retained collectors show **21 newly refused checks**: nine slice25 payload/
assert controls and all twelve slice26 octal, Unicode, quoted, continued,
empty, and decimal literal-pattern controls. Seven of slice36's nine affected
retained checks still refuse; `sub-local-invalid-argument` and `sub-stdlib-caught`
are repaired. The exact before/after names and errors are retained in
`retained-status-comparison.json`. These are structural refusals, not semantic
repairs. All seven scalar **expression-argument** positives from slice36 now
accept, as do its ordinary-string and variable-integer controls.

Deleting all constant fields from the string pattern while retaining
`{"bindings": []}` then **passes** wire validation: the constant branch runs
only when `constant_kind` is present, and the generic `binding-pattern-pattern`
kind does not distinguish a literal. Both guarded entries cross the early
boundary; the full check refuses after AST replay. This probe begins with a
valid producer report which this candidate wrongly refuses. It demonstrates
why adding `bindings` to the field set alone is not a complete repair.

## P2 — malformed discriminators escape as TypeError

Replace `constant_kind` with JSON `[]` or `{}` in each of the string, integer,
character, and float expression constants. All **eight mutations** raise
`TypeError: unhashable type: 'list'` or `'dict'` at
`lib/checker.py:530`, which calls `variant_fields.get(variant)` before checking
the discriminator type. This occurs with and without a bundle, under all nine
guards, and in real Git/source-denial checks. No external operation is attempted.
The immutable base returns structured refusals for all eight analogous added
fields. The other **49** malformed field/discriminator variants in this bounded
matrix refuse before all guards in both entries (**98** observations).

The previous six malformed `inventory.calls` / `argument_nodes` shapes
(`null`, `0`, `false`) are repaired: each returns a structured early refusal
without exceptions or external access. String and object collection controls
also retain refusal. Validate the new discriminator before using it as a key;
the total malformed-input contract applies to every variant.

## Preserved controls and acceptance limits

- All 84 slice36 cases, including its 34 wrong cases, now have correct polarity
  and accepted fresh reports. All 88 slice35 cases and all 82 retained slice34
  flow variants also pass. The latter contain all ten earlier survivors.
- Structure null remains valid. Empty, bogus, Stdlib, and non-string structure
  paths refuse in all three binding projections. The slice35 wire matrix is
  **40/40** guarded early refusals, with real denial probes retaining zero access.
- Valid or-pattern controls remain accepted, including the original regression,
  multi-binding/reordered arms, nested patterns, function aliases, and value
  patterns. All **35** retained binding attacks refuse. Eighteen omission/
  retagging/missing-metadata cases retain zero-call early refusal. Cross-file
  swaps, borrowed metadata, and wrong parse phase refuse. Twelve duplicate/name/
  symbol/location projection mutations refuse before all four proof operations.
- Source-cache A → different B at the same repo/pin/path → A accepts, with AST
  and AdaBasic process counts **1 → 1 → 0**. A real zero-second parser timeout
  retries successfully with two processes. Returned-result mutation does not
  poison the cache. Valid → forged parser evidence → valid remains
  accept → refuse → accept.
- Both A4G controls retain `missing independent replay`. Cold generation and
  fresh checking from a frozen bundle pass under real Git/source-read denial.
  Denial controls actually deny access; altered-bundle refusal remains intact.
  Exact assembly, byte offsets, wrappers, signatures, and comment controls retain
  their facts. Literal-pattern validation regressions are reported above.
- The legacy AdaBasic positive passes and incomplete negative refuses. The
  exact locked fixture still refuses at line 2 with `ABAS-E2101: TARGET requires
  a dotted target name`. This is the current **external frontend dependency**
  of this Stage 0 package. It does not authorize changing locked source or
  claiming locked-surface support. Authority still requires ordinary
  `VALIDATOR Claim`, explicit `SPENDING CONTEXT Ctx`, and general typed `DIM`.

The new focused identity test's name does not mean it replays the exact 34
prior failures: it uses depths 1/2 and same-owner comparisons in places where
the rejected matrix uses depths 1/2/3/5 and cross-owner comparisons. The full
independent matrices above provide that evidence. The old invalid-source
`test_opened_nested_module_shadows_functor_parameter` remains unchanged; passing
it is not a substitute for valid runtime controls.

All eight obligations remain open: (1) virtual-host reconstruction/provenance/
independent parser rerun; (2) complete AST evaluation and builder/assembly/
generated/transformed reconstruction; (3) semantic case/group/binding resolution;
(4) complete source/consumer ownership and behavior; (5) source-derived replacement
for limited legacy replay; (6) production reads-denied/no-oracle coverage;
(7) source/signature proof and complete typed dependencies; (8) bounded mutation
and full-candidate acceptance/integration gates.

## Smallest next authorization — slice 38

Preserve this immutable candidate. Freeze one isolated lane worktree and exact
ACL for these separately testable repairs:

1. Preserve the defining environment when a functor value is exported, aliased,
   and later applied. Link the new application to that captured environment;
   bind its parameters after the captured declarations/opens. A parameter must
   shadow an enclosing declaration as well as an enclosing open. Retain the
   actual allocation owner for captured generative exceptions, including direct
   owner equality and distinct outer applications. Do not infer ownership or
   precedence from source spelling or a path-prefix match.
2. Complete the helper/checker variant contract. Distinguish expression opens
   and local exceptions from ordinary generic expressions, and literal patterns
   from nonconstant patterns. Require each variant's complete fields, including
   pattern bindings. Type-check every discriminator before lookup. The next ACL
   must explicitly name any helper source/schema edits and tracked artifact
   rebuild with its bounded command; this review authorizes no build itself.

Add paired producer/fresh-check/runtime regressions for all 56 wrong cases and
their correct controls; retain all 80 new variants, the eight renamed probes,
all 84 + 88 retained variants, and the ten older survivors. Preserve both
parameter orders and multiple applications. Retain seven scalar-argument and
seven literal-pattern positives, the 21 new retained refusals, the seven still
refused retained controls, all six old malformed collections, and eight malformed
discriminators. Require ordinary-string, open, local-exception, and pattern
metadata erasure to refuse before all nine guards in both entries. Keep real
no-bundle Git-denial probes, structure null/path rules, legal generic expressions,
or-pattern canonicalization, provenance-before-proof, and cache/no-oracle controls.

Run the 89 focused tests plus new tests and the smallest retained bounded
collectors. Freeze the resulting commit for fresh independent Astra review.
Do not widen discovery or run Dune, full repository, production mutation,
corpus, integration, or other heavy gates. No API/locked-source change,
integration, cherry-pick, push, or deployment is authorized by this review.

## Commands, evidence, and preservation

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice37-astra-review-1jzpo8kx/`.
It retains retargeted prior collectors, new collectors, complete runtime sources,
wrong reports, raw outputs, structured results, the immutable base archive,
resolver traces, preflight/worktree/process snapshots, comparisons, preservation
checks, and artifact hashes. Every helper invocation is checked against its
retained path and hash. Audit hooks prohibit implicit builds.

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice37-astra-review-1jzpo8kx
# Working directory: immutable slice37 candidate.
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 910 python3 -B "$EVIDENCE/run_new36.py"
timeout --kill-after=5s 2950 python3 -B "$EVIDENCE/bounded_retained.py"
timeout --kill-after=5s 240 python3 -B "$EVIDENCE/slice37_flow.py"
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/slice37_wire.py"
timeout --kill-after=5s 240 python3 -B "$EVIDENCE/base-control37/slice37_flow.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/base-control37/slice37_patterns.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/base-control37/slice37_bad_discriminator.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice37_trace.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice37_renamed.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice37_erased_variants.py"
git diff --check 59fcc649287633125bea77f96dd35ef25905ca84..e519b3943362b91c68777da81b8219f685f13329
```

Final invocations exit **0**; collector success does not mean acceptance.
The focused wrapper runs **89 tests in 4.765 seconds**, **207 helper calls**,
and **zero builds**. `run_new36.py` has six sequential children with 90–240-second
bounds; actual times are 14.105/3.672/1.891/15.567/3.649/2.528 seconds. The
retained runner has twelve sequential children bounded at 240 seconds each,
all exiting zero in 0.299–10.054 seconds. Its explicit list is slice34 flow and
or-pattern regression; slice25 flow/sub; slice26 flow/bytes/signatures; controls;
boundaries; slice28 boundaries; slice33 provenance/coverage; slice34 extra.
OCaml runtime processes have ten-second limits. No timeout occurred.

One new wire-collector setup attempt exited 1 with a Python quoting SyntaxError
before any probe ran. It was corrected only in the external evidence directory;
the successful output is `slice37_wire-retry.out`. No candidate file changed.
No full discovery or aggregate old boundary matrix was rerun. `make test` was
skipped because it rebuilds the helper and runs full discovery. The writer's
bounded `make build` was not repeated. No Dune, helper rebuild, full lane,
production census/mutation/corpus, integration, or heavy gate ran. No performance
claim is made.

| Unchanged candidate artifact | SHA-256 |
| --- | --- |
| `ast_inventory.exe` | `ce4ddd8d7467052580345bd16dac7f46b9fb785f9f796a4ca29514848014882a` |
| `ast_inventory.cmi` | `1f1acd584f352b5b0924b31e15ac9db4b939ba963e5e739d321c79943fcaba82` |
| `ast_inventory.cmx` | `d84392cd181cb543d37fa1ac4d5a53103ced4868bc6dc0e6e8c1e0b65866e983` |
| `ast_inventory.o` | `2e66ce17335f0c8d53d87a0fe0ade4ad381486988ed2155da6ee2d2a49154bfb` |
| `ast_inventory.ml` | `67f78ff9c1e2c9900dfa4408e4999271dec1408286043be572457b848230b6da` |
| AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

| Evidence | SHA-256 |
| --- | --- |
| `focused-immutable.out` | `b462802e418a485b02da2c26b650008275202b111e73b2bed93fad910df3d798` |
| `slice36_flow.out` | `569fc95fec15c5a77ad9e8da5aefaa6ae9a4a99c1572046b0b4c15d7e5bd319a` |
| `slice37_flow.out` | `06c83d66450a60300886cc5b365f4bb54103edccd1a592515672a9a49f599780` |
| `slice37_wire-retry.out` | `608fe70b1c268afd08e8b6131780c5a08bd073e57b1831f81170a4f56659f8f8` |
| `slice37-base-comparison.json` | `7b6061c387ba364e5370032a30422794dac4f757c771136b6868e4f25da8c90f` |

All **273 tracked candidate files** retain their preflight hashes. Candidate
HEAD and git-clean status are unchanged. Helper artifacts and the AdaBasic
executable are unchanged. Only this controller report is committed with
`git commit --only`. The protected migration ledger was neither edited nor
staged; its before/after SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
The controller's unrelated dirt and two untracked corpus goal/plan files remain
preserved. No push or deployment was made.
