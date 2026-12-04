# P23-RED — exact PasCard ownership and byte contract

This is a test-only addendum to the complete P22 section of
`STAGE0-RED-CONTRACT-WORK-ORDERS-2026-09-18.md`. It addresses the rejection of
`a9fc712f92d174f3b2f4607d686f0cdcb4b5b364`, recorded in
`lode/critical-review/pascard-stage0-r22-red-astra-2026-09-18/REVIEW.md`
at controller commit `4df8f4ad4b58153332161448d7c8971be561b814`.
It does not accept a red candidate or open production ACLs.

- Exact production base: `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f`.
- Proposed new worktree: `/tmp/cabol-pascard-stage0-r23-luna`.
- Proposed branch: `family/pascard-stage0-r23-luna`.
- Author ACL: `Makefile` and new `tests/test_r23_red_contract.py` only.
- Preserve P22 unchanged. Its test module is absent from this production base;
  do not import it. Retained fixture bytes may be copied with their provenance.
- Add `test-r23-red` to `.PHONY` and expose only this focused module. Do not
  run the accumulated `make test`, product replay or wider qualification gates.
- Use the controller-selected author provider and a different fresh Astra
  reviewer. This design author must not review the resulting red candidate.

No frontend/test code was written and no tests or gates were run during this
design pass. Proposed variants below are not claimed native execution evidence.
The author must freeze the concrete sources, native results and base outcomes
before review. No missing API, setup/import failure, unsupported observation
hook or invalid source syntax can count as an intended semantic red.

## 1. One common harness, independent results for every leaf

Use one fixture builder and one observation path for all rows below. Reuse
unchanged compiled support units within a fixture when safe. Do not multiply
the matrix by unrelated dimensions. Each listed row and polarity has its own
stable case ID, expected source-derived obligation set and recorded result.
Native runners live outside the inventoried host so printing a witness cannot
add unrelated applications to the obligation oracle.

For an external/local origin pair, independently compile `cabol_fake.ml` with
`module Pascard = struct let compile_source x = "external:" ^ x end`.
Use a local function returning `"local:" ^ x` for the other polarity. The
host exports `result`; a separately compiled runner prints `Host.result`.
Require exact stdout, not merely exit 0. A Boolean guard can instead use a
separate external Boolean function and a local function with the opposite
Boolean result, with the host exporting an independently expected branch
string. Do not introduce an outer comparison whose obligation semantics could
hide the guard call under test.

For unresolved-external cases, retain P22's explicit distinction between the
native compilation context and Dune ownership: the external unit exists and
links natively, while the pinned `cabol_fake` library selects `Helper`, not
`Cabol_fake`. Use separate directories/stanzas for packages under ownership
test; no module may be accidentally shared between Dune stanzas. Native success
establishes the value origin, not authorization to invent a Dune export.

For each leaf, retain these observations independently, before asserting them:

1. Exact source bytes, source Git commit, selected paths, tool identities,
   ordered compiler/link/run argv, cwd, exit, stdout/stderr, and deadline.
2. `src.census.ocaml_facts(repo, pin, paths)`, including parser status and the
   real compiler-libs call/value/module rows and canonical expression trees.
3. `src.check._checker_facts(repo, pin, paths)` from a separate real inspector
   invocation. Call `src.check._required_external_call` on those fresh facts
   and the pinned **bytes**, not on producer facts.
4. `src.census.source_inventory(repo, pin, paths, producer_facts)` and its
   complete returned dependency set, or the exact production exception.
5. `src.check.validate_ownership_obligations(repo, pin, rows, checker_facts)`
   on actual returned rows, when a row exists, including all diagnostics.
6. Where applicable, both real replay byte results and the independent native
   payload, both literal-tree parses, and the exact byte-span comparisons.

Catch exceptions only to record and continue independent observations. Never
substitute success, an empty set, a repaired row or a guessed output. An
exception in the producer must not suppress the fresh checker or native result.
If no row exists, record validator status `not-run:no-producer-row`; this is
neither validator success nor a separate semantic failure. Native/setup failure
makes dependent semantic evidence invalid, with its actual reason retained.

After recording, use individual tests or continuing `subTest` boundaries for
each native, producer, checker, byte and validator assertion. A first failure
must not terminate a fixture loop or hide a later polarity. Every registry ID
must appear exactly once in the final result stream; missing IDs fail the
harness. Do not count table entries or assertion count as executed coverage.

Compare complete occurrence sets using `(path, source_sha256, start, end)` and
the existing call/dependency identity fields. Require exact count, uniqueness,
source bytes and all required obligation metadata. The expected call intervals
come from byte offsets recorded while the independent fixture source is
assembled, before any producer/checker call. A unique `bytes.index` assertion
may cross-check them. Repeated identical applications must have distinct
expected positions. Never slice a Python string with OCaml byte offsets or
reduce the oracle to a set of source snippets. Fixture-byte arithmetic is an
oracle; source-text inspection is not a substitute for executing production.

The required set is derived from the declared fixture semantics, not the first
base result or agreement between reconstructions. Native compilation/export
checks and the deliberate package context establish the expected polarity.
Do not recognize an external operation by its name alone or special-case a
qualified name, literal, directory, old report or test ID in production.

For normal supported rows require both independently correct occurrence sets
and validator `[]`. Record validator `[]` on an incorrect set as an observed
base defect, never as closure. A separate validator mutation family below
ensures validation itself remains load-bearing.

## 2. Binding and unresolved-origin pairs

`E` below is the independently compiled external function; `L` is the local
function. These are substitutions made in the frozen source fixtures, not
special names recognized by the tested code. A positive means an unresolved
external-origin obligation, not a positive native exit. Both ordinary
polarities compile, link and run successfully.

| IDs, each `/external` and `/local` | Minimal source distinction | Exact semantic requirement |
| --- | --- | --- |
| B01 direct tuple | `let (f, _) = (E, L)` versus `(L, E)`; call `f "x"` | Only the selected component controls the call obligation. |
| B02 option | `let Some f = Some E` versus `Some L`; call `f "x"` | Preserve the constructor binder; no obligation in the local case. |
| B03 record pattern | `{ compile = E; other = L }` versus reversed fields; destructure `compile` and call it | Select the field, not all values in the record. |
| B04 ordinary case | `match Some E with Some f -> f "x" | None -> "none"`, paired with `L` | Case-body application follows its own binder. |
| B05 guarded case | `match Some E_bool with Some f when f "guard" -> "yes" | _ -> "no"`, paired with `L_bool` | The guard call retains the selected origin; native branch output distinguishes the pair. |
| B06 constructor tuple | `let Some (f, _) = Some (E, L)` and swapped tuple | Do not apply an already-consumed constructor/tuple path twice. |
| B07 tuple through alias | `let pair = (E, L)`; `let alias = pair`; destructure alias and call selected component; swap components | Preserve the RHS alias and exact component. |
| B08 nested tuple | `let ((f, _), _) = ((E, L), 0)` and swapped functions | Preserve each nested path component once. |
| B09 direct array | `let [|f|] = [|E|]` versus `[|L|]` | Retain the passing direct-array control. |
| B10 array through alias | `let a = [|E|]`; `let [|f|] = a`, paired with `L` | An unresolved RHS must not become a parameter placeholder that erases origin. |
| B11 lazy binder | `let lazy f = lazy E` versus `lazy L`; call `f "x"` | Retain the already-forced binder; never use invalid `Lazy.force f`. |
| B12 function actual | `let invoke fn x = fn x`; `let result = invoke E "x"`, paired with `L` | Preserve the unresolved external actual at the application. Calling the actual is mandatory; an uncalled function definition is insufficient. |
| B13 locally defined projection name | `let fst (_, b) = b`; call `fst (L, E) "x"`, paired with `(E, L)` | Native result follows the second component. Do not assume standard `fst` semantics from spelling. |
| B14 parameter shadowing | Outer `compile = E`; invoke `let run compile = compile "x"` with `L`, then with `E` | The local actual must not inherit the outer binding; the external actual must keep its unresolved application obligation. |

For B12–B14, explicitly enumerate every actual host application, including the
outer application and the function-body call. An unresolved actual at the
outer call does not authorize inventing a particular callee identity inside
an unanalysed parameter body. Preserve the existing distinction between an
ownership obligation and a proved value-flow resolution.

Retain the small existing record paths in three more paired rows: B15 direct
projection, B16 record alias projection, B17 inherited record-update field.
Each record contains both external and local fields, and the selected field is
the only changed semantic component. B18 is R21's captured alias in a lambda:
`let run = E; let c = { compile = (fun x -> run x) }`; call `c.compile "x"`.
The external expected set contains both `run x` and the field call. Pair it
with `run = L`, whose set is empty. This is the retained producer/checker
field-lambda disagreement; do not replace it with a direct field literal.

## 3. Literal framing, bytes and source positions

L01 is a record with `note = "("` and the B15 external projection; L02 is
the identical record with the local function. Require both actual structural
decoders, inventory reconstructions and exact sets. Also run the same pair
with `note = ")"` and a quoted OCaml literal containing structural-looking
`field(...;span(...))` text. The text is payload, never an external origin or
new tree node. Native payload/call results supply the independent witness.

Exercise these existing **byte-returning** APIs separately:

```python
src.source_replay.evaluate(source, selected_slice, operation,
                           ordered_arguments, expression_tree)
src.checker_eval.evaluate(source, selected_slice, operation,
                          ordered_arguments, expression_tree)
```

Use a real compiled host whose selected application is
`String.concat "" [LITERAL]`, with no local `String` override. A separate
runner writes the actual `Host.result` with `output_string` to a binary file.
Select the real application by its independently registered byte interval;
obtain each invocation's canonical tree and ordered arguments from that
reconstruction's own inspector result. The existing `application_expression`
is available for the full application. `operation` is the authentic selected
`String.concat` operation. Do not synthesize a wire tree or rely on the
evaluator's text fallback: observe that its actual `_tree_parse` is entered,
using a transparent test-local call recorder that restores the original.

| IDs | Actual OCaml literal payload | Expected native and both evaluator bytes |
| --- | --- | --- |
| L03/control | `"A"` | `41` |
| L03/decimal | `"\255"` | `ff` |
| L03/utf8 | `"é"` in a UTF-8 source file | `c3a9` |
| L03/delimiters | `"(;):"` | `283b293a` |
| L03/escapes | `"\000\010\034\092\255"` | `000a225cff` |

Require exact returned `bytes` against both the independent expected byte
sequence and the native file. No UTF-8 replacement, Unicode normalization or
test-side repair is allowed. In particular, native `ff` by itself proves
nothing about either decoder. These APIs already return `bytes`; this contract
does not demand a new public API or prescribe an internal string representation.

Also run `source_replay._tree_parse` and `checker_eval._tree_parse` on their
actual emitted record trees for L01/L02, recording each result or exception
independently. Assert the expected record fields, selected function variable
and exact literal payload in each returned structure; absence of an exception
alone is insufficient. Do not call the producer parser twice and label one
result independent. `_checker_facts` and ownership validation still have their own
required observations; byte evaluator equality cannot replace them.

The byte hosts have no authenticated Dune owner for the native standard-library
`String.concat` reference. Their source-inventory expected set contains that
one actual call. Native availability is deliberately not a package ownership
certificate. This keeps the byte fixture's ownership expectation explicit.

L04 adds a UTF-8 comment **before** two identical `f "x"` applications in a
valid external/local pair. Register both byte intervals before inspection and
require both distinct occurrences in the external set, none in the local set.
Compare actual source-byte slices, IDs, lengths and hashes. This tests both
UTF-8 offsets and the snippet-set collapse that P22 could not detect.

## 4. Module identities and lexical order

Use B's independently compiled external unit and paired native witnesses.
Every intermediate module must have a distinguishable declaration and selected
value; comparing only the surface head and final function name is insufficient.

| IDs | Required pair |
| --- | --- |
| M01 | Outer local `P`; inner `let module P` exports E; inverse outer E/inner local. Only the inner selected value controls the call. |
| M02 | Local `P.compile`; external `P.Q.compile`; inverse values. Call `P.Q.compile`, requiring traversal through Q. |
| M03 | Local `Local.Inner.compile_source` through `module Alias = Local`; paired external member at that exact nested path. Preserve P22's authentic false local-alias obligation. |
| M04 | Two competing opens, external then local; inverse order. Call the unqualified selected value. |
| M05 | Direct local value followed by an open exposing the external value; inverse values. Select by the real declaration/open order. |
| M06 | Direct include exposes the external value; paired local include. Retain actual include edges and native calls. |
| M07 | Nonrecursive binding group: `let compile = E` then `let compile x = x and run = compile`; call `run "x"`. Pair outer local with the external new `compile`. RHS `run` uses the outer binding. |

M07 preserves the exact nonrecursive distinction from R21. It must not be
replaced by a simple nonrecursive module alias. The use of identity `x` in
this retained form is intentional; the runner's exact expected output differs
from `external:x`.

## 5. Interface, implementation and explicit wrapper views

Use actual independently compiled `.mli`/`.ml` units. For a positive exported
member, compile and execute its host against the exact selected interface and
wrapper. For a denied member, first prove the support units compile, then
require native host compilation to fail specifically because that member is
unbound in the checked view. Also compile/run a valid sibling member from the
same view. A syntax error, missing `.cmi`, wrong link order or unavailable
library invalidates the leaf; it is not the denied-member result.

Each row has `/exported` and `/denied` leaves. A denied host use is explicitly
a negative native diagnostic specimen, never a compiler-valid positive. Its
real syntax inventory must remain open with the exact disputed-call obligation;
the exported sibling has none. Both producer and checker must enforce the
same **actual view**, independently of the underlying implementation's body.

| IDs | Minimal exported/denied distinction |
| --- | --- |
| V01 implementation scope | Top-level `compile_source` versus a same-named `let` only inside another value's RHS. |
| V02 local module scope | Public module containing the member versus a `let module Private` confined to a value RHS. |
| V03 interface lexical scope | Actual `val compile_source` versus the text only inside `[@@@ocaml.doc {|val compile_source : string -> string|}]`. |
| V04 comment lexical scope | Actual value versus the text inside the valid OCaml comment `(* "*) val compile_source : string -> string " *)`. |
| V05 nested module type | Actual `module M : sig val compile_source : string -> string end` versus only `module M : sig module type T = sig val compile_source : string -> string end end`. A module type is not the module's exported value. |
| V06 nested restriction | Implementation has `Nested.compile_source`; selected nested signature exports it or only `actual`. |
| V07 include signature | `include sig val compile_source : string -> string end` versus `include sig val actual : int end`; support implementations satisfy each exact interface. |
| V08 implementation alias | Explicit `module Public = Actual` exposing the checked member versus an alias to a checked module without it. |
| V09 explicit wrapper implementation | Dune selects both Public and Hidden; wrapper source reexports Hidden or exposes only Public. Do not exclude Hidden with `(modules Public)`. |
| V10 wrapper interface | Wrapper implementation contains Public and Hidden; wrapper `.mli` exposes Hidden or hides it while keeping Public. |
| V11 same-named wrapper value | Wrapper source's own `compile_source` is exported at `Pkg.compile_source`; denied sibling exists only in the implementation or a nested nonexported scope. Never invent an extra `Pkg.Pkg` component. |
| V12 source-free wrapper | Contrast a real source-backed selected/exported member with the same Dune wrapper declaration lacking any source or authenticated generator. Native source-backed control succeeds; missing-source side remains unresolved and is an explicit refusal/absence control. |

In V12, do not count a missing module as a semantic red. Its missing native
evidence is the declared refusal premise; the semantic failure is granting
ownership to an unestablished member. Prove the contrast with a complete native
source-backed control. No native-success claim is permitted on the absent side.

For valid interfaces containing only comments/attributes/module types, freeze
the whole support source and exact compiler result before the denied host test.
The author must spell the abbreviated table signatures fully in executable
fixtures. Do not count a compiler error caused by a design abbreviation.

## 6. The four exact R21 Dune disagreements

Observe the real `ocaml_facts`/`source_inventory` and fresh checker/validator
path. Also retain the actual declarations/roots returned by
`_dune_library_declarations` and `_dune_host_roots`, and the independent
`_checker_library_index` and `_checker_dune_roots`. These existing APIs accept
the pinned repository; do not replace them with hand-built root dictionaries.

Native OCaml compilation uses the separately retained exact module/wrapper
view. A bounded native Dune **description without a build** characterizes each
configuration: freeze tool/version, `dune-project`, selected files, environment
and `dune describe rules --root <fixture> --no-config --cache=disabled -j 1`
argv, exit and streams. No `dune build`, install, copy/generator execution or
heavy gate is needed here. An unsupported Dune CLI option is setup failure;
the pinned compiler/parser must be available before the case can count.

| IDs | Disagreement specimen | Required paired control and semantic result |
| --- | --- | --- |
| D01 | `(enabled_if (not (= prefix-%{profile} known)))` | Compare with the fully literal true condition `(enabled_if (not (= prefix-dev known)))`. The former lacks an authenticated profile context and must remain open; the literal active package may establish its exact exports. Do not resolve a template merely because one description used a particular profile. |
| D02 | `(wrapped "false") (modules Public)` | Pair `(wrapped false) (modules Public)`. Native description must establish the accepted unwrapped view; both select `Public.compile_source` with no obligation. |
| D03 | `(wrapped auto) (modules Public)` | Pair supported `(wrapped true) (modules Public)` and `Pkg.Public.compile_source`. `auto` has no established supported wrapper view and must stay open. Retain native Dune acceptance/refusal explicitly; a parser rejection is a declared negative, not an OCaml-positive result. |
| D04 | `(enabled_if "true") (modules Public)` | Pair `(enabled_if true) (modules Public)`. Native description must establish the accepted active view; both authenticate the same exact member. |

If native Dune rejects a configuration presumed accepted in D02/D04, stop that
presumption **before freezing the red contract** and return the concrete
diagnostic to the controller. It cannot be counted as the intended ownership
red or changed silently after green. The design does not manufacture native
support from producer/checker agreement.

The same Dune fixture family includes one exact `/owned` versus `/excluded`
module-set pair and one internal/public dependency identity pair naming the
same actual declaration. Freeze the complete declaration table, selected module
list and full path-root set, not just a `compile_source` suffix. V09/V10 supply
the explicit interface/wrapper ownership disagreements; they must pass through
these real declaration/root APIs too.

## 7. Supported non-OCaml rows and validator mutations

Retain the R21 seven-row mixed fixture shape, with these exact paths:
`host.ml`, `notes.md`, `dune`, `grammar.mly`, `lexer.mll`, `example.pascard`,
and `empty.mli`. This was a mixed seven-row control, not seven non-OCaml source
programs. The five non-OCaml paths are opaque inventory inputs; do not claim
that a comment-only lexer/grammar is an executable source. Compile/run the
real OCaml host and compile the empty interface as applicable. The non-OCaml
rows and empty interface require empty obligation sets and measured status.
Fresh ownership validation must accept the complete genuine rows.

Retain all eighteen negatives: for each of the six rows other than `host.ml`,
separately inject (a) an external dependency copied from a genuine host row,
(b) an open baseline with no dependency, and (c) a malformed dependency.
Each mutation is applied to a fresh complete real result and must be rejected
by `validate_ownership_obligations`; native source is unchanged. Fabricated
dependencies here are deliberately invalid candidate mutations, never source
facts or a positive oracle.

On a separate direct external-call anchor whose real producer/checker set is
correct at the base, independently test omitted, duplicated, wrong-host,
wrong-span and changed-source-hash obligations. Require rejection for each and
acceptance of the unchanged anchor. Also omit just one occurrence from L04's
two equal-spelling calls, with independent result retention. Do not let a
producer's missing baseline dependency make the removal operation a no-op.

## 8. Exact base evidence, freeze and acceptance

The production base above is exactly R21. The P22 test-only tip has identical
production files. The existing immutable P22 fixture bytes establish these
reviewed outcomes on that base; preserve them as named regression anchors
while adding the missing independent pairs and observations:

| Anchor | Verified base result |
| --- | --- |
| P22 destructuring host | Both sets contain only `compile1 "tuple"@190:206`, `compile3 "record"@376:393`, `N.compile "nested"@682:700`. Both miss option `256:273`, guard `457:473`, case `483:498`, constructor-tuple `590:612`, and array alias `767:783`. Native host succeeds; validator accepts the incorrect partial row. |
| P22 interface host | Both sets falsely contain local alias `118:152` and real include export `173:208`; nested export `228:269` correctly has no obligation. Native support/host succeeds; validator accepts the false set. |
| P22 literal host | Native succeeds. Producer raises `ValueError: located expression has trailing bytes`; fresh checker set is empty instead of projection `154:181`. No producer row exists. Native runner independently writes `ff`, but P22 never compared it with either decoder. |

R21's archived report additionally identifies ordinary destructuring omissions,
local-literal false obligations, erased array aliases, incorrect local `fst`,
opposite module-identity errors, false interface/wrapper exports, the captured
field-lambda disagreement and all four Dune disagreements. Those are design
provenance, not fresh P23 observations. The R21 decoder observation for
`"\255"` is U+00AD instead of byte `ff`; UTF-8 literal bytes also decode
incorrectly. P23 must record both real evaluator **byte** outputs anew.

Do not invent an already-measured base result for a new proposed variant.
Every concrete P23 leaf must retain an actual result on this exact base:
pass, intended semantic failure, or invalid/inconclusive with its reason.
Native-positive invalid/inconclusive leaves cannot satisfy coverage. Native
denial/refusal leaves must match their explicit negative premise and have a
successful paired control. Do not accept a package merely because three
aggregate methods fail or because a supposedly expected field is absent.

Provide the default-off `PASCARD_R23_EVIDENCE_DIR` environment option for the
focused test driver. Acceptance runs must set it to a fresh retained directory.
Write the complete registry, pinned source bytes, raw native streams, actual
producer/checker facts/sets, byte payloads, validator diagnostics and a manifest
there before scratch cleanup. Evidence is generated at runtime outside the
tracked author ACL; only the Makefile/test source are committed. The receipt
must bind the author/base commits and fixture hashes. Preserve successful
controls and failed leaves alike. No ephemeral path alone is a retained result.

Use 10-second Git/description limits and 20-second native compile/link/run
limits, a bounded small inspector build, and a wall-clock limit for the whole
focused invocation. Run serially. If the complete matrix exceeds that chosen
limit, record completed leaves, report the timeout as inconclusive, and finish
the remaining named subsets serially with explicit limits. Do not weaken the
matrix or count a timeout as a semantic red. Freeze every exact command.

Acceptance requires all matrix rows and polarities, real native support for
each positive, both real reconstructions and validators, the two byte APIs,
independent occurrence/span oracles, and complete per-leaf exact-base evidence.
A different fresh Astra reviewer must accept the immutable **test-only**
commit before a new production worktree can be created from it. No production
change, new API, test expectation change after green, push or wider gate is
authorized by this addendum.
