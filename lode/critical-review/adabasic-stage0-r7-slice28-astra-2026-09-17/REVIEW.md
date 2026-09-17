# AdaBasic Stage 0 R7 slice 28 — independent Astra review

**REJECT integration and cherry-pick.** The immutable candidate passes **102/102
focused tests**, and a fresh isolated build reproduces all four tracked helper
artifacts byte for byte. Several slice27 failures are repaired. The exact
slice27 top-level ancestor-open blocker remains, and adjacent runnable cases
still produce accepted false consumer proofs and omit real consumers without
an obligation. Recursive wire validation still permits malformed records to
reach source reconstruction and subprocesses. Obligation 1 remains open;
obligations 2–8 remain open. This is neither full-report nor Stage 0 acceptance.
No integration order is approved.

Candidate: `278b6b4e0c1cd90cb56468c7972a2d6ec31a2ad3`, branch
`family/adabasic-stage0-r7-slice28-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice28-luna`.
Base: `c003a358356d82979082a559b0992efe6521dd47`.
Reviewed commits, in order: `a8ff420`, `8e96e76`, `069a380`, `1f738e0`,
`4dc178d`, `278b6b4`. The range changes `fixtures/test_slice28.py`,
`lib/{checker,inventory,virtual_hosts}.py`, the compiler-libs helper source,
and its four tracked compiler products. Controller preflight HEAD was
`9f73edc6b1cf2abe7c18ab4a40121562d1f7ae90`.

Authority read: supplied/on-disk agent instructions, the locked five-language
goal, Stage 0 work orders and baseline-census requirements, the Phase 8
AdaBasic locked source and checked meaning, and the complete slice27 rejection.
No applicable `CONTEXT.md` was found. This review changes no locked authority,
prior physical-source acceptance, or migration disposition.

In the examples below, **P** is the retained accepted **167-byte** legacy
AdaBasic program; **O** is `"ordinary text"` (**13 bytes**). Evidence includes
their complete source bytes. Every semantic counterexample below runs
successfully on OCaml 5.3.0. Production generation and a fresh complete
`check()` accept the generated report, using one compiler-libs process and one
AdaBasic process per check. Both caches are cleared before each check. No
consumer claim is repaired into the submitted report.

## P1 — the exact top-level ancestor-open blocker remains

This prints **13**, but the accepted report claims a P consumer at
`String.length`, with no unresolved consumer-flow obligation:

```ocaml
module M = struct exception Not_found end
open M
module N = struct
  let n = String.length
    (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
end
let n = N.n
```

Swapping P and O prints **167**, but the report omits that consumer without an
obligation. These are the exact retained `ancestor-open-select/exclude` cases
from slice27, not an untested extension of the review scope.

`open_is_visible` permits an enclosing open when it has a module owner, but
still requires equal immediate structure paths for a top-level open
(`lib/virtual_hosts.py:742–750`). It therefore hides `open M` from N. The
unqualified lookup then falls through to the standard-library identity
(`:894–895`). The new ancestor-open unit test covers an open inside a module;
it does not cover the retained top-level case.

This also breaks alias capture through that environment:

```ocaml
module M = struct exception Not_found end
open M
module N = struct exception E = Not_found end
exception Not_found
let n = String.length
  (try raise N.E with M.Not_found -> P | _ -> O)
```

It prints **167** and loses P's consumer without an obligation. The branch
swap prints **13** and invents that consumer. Changing alias recursion to use
the declaration node repairs the direct declaration case but cannot repair a
declaration environment that has already discarded its enclosing open.

## P1 — expression opens are assigned the wrong lexical priority

This prints **13**, but the accepted report claims P's consumer without an
obligation:

```ocaml
module M = struct exception Not_found end
module N = struct
  exception Not_found
  let n = String.length
    (try (let open M in raise Not_found)
     with M.Not_found -> O | _ -> P)
end
let n = N.n
```

The branch swap prints **167** and loses P's consumer. The same pair fails
when the `let n` is moved into a nested module Q inside N. OCaml's local open
must shadow the enclosing exception in both cases.

`local_open_events` returns only target identity and position (`:771–792`).
The exception resolver reconstructs the owner by searching only
`module-open` nodes (`:858–865`). A local expression open has kind
`expression`, so its owner remains `None`; it is considered only in the root
context (`:866–871`). An enclosing exception wins first. A located local open
needs its own occurrence scope and priority; treating it as a root open is
not a lexical environment.

## P1 — module lookup loses enclosing scopes and earlier opens

Both of these print **13** while their accepted reports claim P's consumer,
without an obligation. Their branch swaps print **167** and lose that edge.

```ocaml
module M = struct
  module A = struct exception Not_found end
  module N = struct
    module Q = struct
      open A
      let n = String.length
        (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
    end
  end
end
let n = M.N.Q.n
```

```ocaml
module M = struct module A = struct exception Not_found end end
open M
open A
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

Replacing the second example's `open A` with
`try (let open A in raise Not_found) ...` has the same failure.

Open resolution passes one parent identity into `resolve_module_reference`
(`:763–766`, `:786–789`). A supplied parent restricts the first segment to
that one parent (`:682–683`), excluding more distant enclosing declarations.
Separately, the module resolver only searches module binding rows; it does
not include names exposed by preceding opens (`:680–699`). Both unresolved
opens disappear from the candidate environment. The exception lookup then
selects Stdlib instead of retaining a located uncertainty.

Required correction for these P1 findings: construct the source-order
environment at each occurrence, including every enclosing structure,
expression open, local binding, and captured alias. Resolve a module's first
segment in that environment and later segments through its captured export
identity. A failed lookup in a potentially relevant open must not silently
establish Stdlib identity.

## P2 — recursive validation still stops before required fields and nested variants

All submitted mutations use independent JSON serialization and a recomputed
report digest. A guard on `checker._raw` detects the first post-wire source
access. The relevant malformed records pass `_wire_shape_errors`, trip that
guard, and invoke **one AST and one AdaBasic subprocess** when checked without
the guard. Event counts describe checking only, not generation.

| Mutation | Boundary result | Full check AST/CLI |
| --- | --- | --- |
| Prior malformed binding aliases/IDs and evidence path/line/detail types, across inventory and report projections | Early refusal | 0/0 |
| Prior unknown binding fields or unknown fields inside evidence-source maps | Early refusal | 0/0 |
| Empty program-consumer source `{}` or top-level gap evidence `{}` | Early refusal | 0/0 |
| Remove any of `path`, `start_line`, `end_line`, `detail` from program-consumer source | Reaches source access | 1/1, then refusal |
| Replace consumer source with `{path: PATH}`, `{lines: "x"}`, `{detail: "x"}`, or `{byte_start: 0}` | Reaches source access | 1/1, then refusal |
| Empty report-call or inventory-call `binding = {}` | Reaches source access | 1/1, then refusal |
| Add consumer `evidence`, `alias`, `alternate`, or `unsupported_field` with null/scalar/list/nested-map values | Reaches source access | Tested list variants: 1/1, then refusal |
| Add nested `binding.scope.evidence` to genuine declaration bindings in report or inventory calls, with null/list/nested-map values | Reaches source access | 1/1, then refusal |
| Exception AST `detail.name = null` | Reaches source access | 1/1, then refusal |

The consumer's evidence validator is called without `strict=True`
(`lib/checker.py:619–620`). Its new empty-map check (`:493–494`) therefore
rejects `{}` while accepting nonempty partial maps. Consumer records have no
closed permitted-field set (`:611–620`), so alternate nested evidence is not
validated at all. The shared binding-evidence validator allows every field to
be absent or null (`:473–476`) and does not close the nested scope record
(`:477–482`). AST detail-name validation still treats an exception name as
nullable, although the exception producer always emits a string (`:272–274`).

The new bounded wire script performs **682 guarded mutations**: 598 early
refusals and 84 passes to source access. It additionally records one accepted
baseline and 23 full refusals. These are shape probes, not 84 distinct defects:
some added string/null aliases are legitimate wire types and require semantic
comparison. The table above identifies the actual missing/unsupported-shape
failures. A separate genuine-declaration control confirms the nested-scope
failure without manufacturing the scope field itself.

The retained 303-observation slice27 script now records 270 early refusals,
15 refusals after reconstruction, and 18 acceptances. Valid integer changes
are semantic comparisons. Nullable module-name/alias variants must remain
producer-specific. Unauthenticated string/null binding aliases and exception
identities, invented string parameter node IDs, and removed top-level
resolution gaps still accept; those remain obligation 3 semantic limits.

Use closed producer-specific variants with required fields, authentic
nullability, and shared recursive validation in every projection. Validate
consumer records themselves as well as their source maps. Later replay
comparison is not an early wire boundary.

## Repaired and preserved behavior

- The exact later top-level declaration and local declaration-over-open cases
  now have correct 167/13 polarity with no obligation. Open occurrence order,
  later nested declarations, sibling-open isolation, and the retained simple
  local-open isolation controls also pass.
- The exact open-inside-N, enclosing exception, direct exception-alias
  declaration capture, top-level alias capture, and valid local-module shadow
  pairs from slice27 now pass. The prior outer-module alias with nested-member
  identity remains correct. New local module aliases, nested members through
  those aliases, and local exception scope-isolation pairs also pass.
- Own-module and enclosing-module string/Boolean values remain unresolved in
  tested cases, with located obligations and no invented consumer. The alias
  inside N to an outer module, the new local module containing such an alias,
  and module-initializer exception effects likewise retain obligations. These
  are honest limits, not complete lexical evaluation.
- All twelve exact byte-pattern controls for octal, Unicode, named quoted,
  continued, empty, and decimal-byte strings retain their correct polarity.
  Parenthesized payloads, corrected lazy/comment wrappers, and true/false
  assertions remain correct. A raising assertion condition retains an
  obligation. Authentic String.sub payload and constructor-shadow controls
  retain their behavior. Bytes.sub and unknown constructors retain obligations.
- Ordinary, nested/functor, and nullable-name module signatures pass. The
  nested functor still emits module declarations without corresponding
  binding rows: `_symbols` expects scalar module-declaration detail
  (`lib/inventory.py:189`). Obligation 7 remains open.
- Tiny concatenation, ASCII/non-ASCII spans, and discarded assemblies retain
  their checks. A forged discarded outer consumer refuses. Both retained A4G
  transform controls still refuse `missing independent replay`.
- The real zero-second parser timeout followed by a 30-second retry yields
  timeout then acceptance, with two processes. Returned-result mutation does
  not poison the cache. Complete valid → altered parser → identical valid
  checking remains accept → refuse → accept.
- Cold generation and fresh checking of the tiny repository at
  `6454dda56cab3235b2dc5db52161e83f0bfa95ef` both succeed while hooks deny every
  Git subprocess and source-repository
  file open. Explicit attempted reads prove both guards active. Generation
  and checking each invoke compiler-libs once and AdaBasic twice. An altered
  frozen bundle refuses with zero subprocesses. This tiny control does not
  close the full production reads-denied obligation.
- The legacy positive still passes and incomplete negative still refuses.
  The exact locked fixture still refuses on line 2 with
  `ABAS-E2101: TARGET requires a dotted target name`. Locked support is not
  established. Authority still requires ordinary `VALIDATOR Claim`, explicit
  `SPENDING CONTEXT Ctx`, and general typed
  `DIM ClaimDatum AS VestingDatum = Ctx.Datum`, without hidden name meanings.

## Immutable replay, exact commands, and provenance

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice28-astra-review-398_kppz/`.
It retains source controls, scripts, raw outputs, preflight/worktree/process
state, subprocess audit, helper-build comparison, and hashes.

The requested focused count of 96 is stale. The frozen tree contains **102**
tests across `fixtures.test_slice16` through `fixtures.test_slice28` plus
`fixtures.test_virtual_hosts`. All ran once through the immutable replay
wrapper, which rejects build tools and verifies every helper path and SHA-256:

```sh
timeout --kill-after=5s 60 python3 -B EVIDENCE/immutable_focused.py
```

Result: **102/102 pass**, exit 0, **7.281 seconds**; **161 tracked-helper
invocations and zero build invocations**. No implicit helper build occurred.

The fresh build used only copied helper source and Makefile under
`EVIDENCE/fresh-build`, with a 130-second parent subprocess bound:

```sh
make build
# recipe: timeout 120 ocamlfind ocamlopt \
#   -package compiler-libs.common,yojson -linkpkg \
#   -o bin/ast_inventory.exe bin/ast_inventory.ml
```

Build exit 0 in 1.216 seconds. All tracked and rebuilt hashes match:

| Artifact | SHA-256, tracked and fresh |
| --- | --- |
| `ast_inventory.cmi` | `34a7f94fa461db8767ce37d8780766d55dedc068e3028609d537c7beb1d8996e` |
| `ast_inventory.cmx` | `13de6f310202efd978575d0ef87e05db44999ad005dd07f7a4666855ef7ab77d` |
| `ast_inventory.exe` | `65f2ae8a7768a93115e95a810300c97c69e40b6dc9dc2315405ce6c5d9657897` |
| `ast_inventory.o` | `81598ce2cc2c2d75a49fef6e0d3394d3bf58eb671268bd17e80aff0ed13ebfa4` |

Helper-source SHA-256:
`b0fd98caa6d4b2909563bac286e7e7a3a201125544225313f55c79dc5bd90123`.
AdaBasic executable SHA-256:
`311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af`.

Additional commands from the unchanged candidate, all exit 0:

```sh
timeout --kill-after=5s 500 python3 -B EVIDENCE/runner.py
timeout --kill-after=5s 250 python3 -B EVIDENCE/runner27.py
timeout --kill-after=5s 90 python3 -B EVIDENCE/slice28_flow.py
timeout --kill-after=5s 120 python3 -B EVIDENCE/slice28_schema.py
timeout --kill-after=5s 60 python3 -B EVIDENCE/slice28_boundaries.py
git diff --check c003a35..278b6b4
```

The first runner executes retained `slice26_flow`, `slice26_schema`,
`slice26_bytes_signatures`, `slice25_flow`, `slice25_schema`, `slice25_sub`,
and `controls`, sequentially. The second executes `slice27_flow`,
`slice27_schema`, and `boundaries`, sequentially. Each child has a 60-second
timeout and 70-second parent bound. Runtime OCaml controls have ten-second
bounds. Collector exit 0 means observations were collected successfully; it
does not mean the observed candidate behavior passed review.

The four retained slice27 nested-module cases that use duplicate module names
within a structure still fail OCaml validation and are excluded from semantic
conclusions. Their raw results remain for provenance. The valid local-module
shadow pair and all new slice28 semantic counterexamples compile and run.

| Evidence output | SHA-256 |
| --- | --- |
| `slice27_flow.out` | `e4aca66d9c33520b5b422b9896e67ccef0be5e9d74989d7ece4db38664f75236` |
| `slice28_flow.out` | `4c5f355295b1894eacbd2996f1f43eb85fae7342796c52df9c39b0f4bdf5d3b4` |
| `slice28_schema.out` | `1d783c5fca18925b160970dcefeaa4f81495392e3cec1bf61b2fab808768c7e5` |
| `slice28_boundaries.out` | `9b94bb3b15d5428e2b85c23e4e51922889e7179f3aeaf063ac9feb17e6d87735` |
| `focused-immutable.out` | `ec3d7d8424ab035ab82ca4645f48fe3a950070c95724e84a7d96af53b5a3faf8` |

The candidate remains git-clean at the original HEAD. Every tracked helper
hash is unchanged after review. No source, test, or tracked artifact was
modified in the candidate.

No Dune, heavyweight campaign build, full discovery, broad mutation, corpus,
full generation, or integration gate ran. The writer's unauthorized
`make test` discovery timeout at 300 seconds is **inconclusive** and supplies
no acceptance evidence. It was not repeated. Only the tiny helper compilation,
focused suite, and bounded source/report controls ran. No performance claim is
made.

## Required next package and residual obligations

Repair the complete occurrence environment and producer-specific recursive
wire schema in the isolated owning worktree. Add paired tests for every
runnable counterexample above, including the unchanged prior ancestor-open
case. Preserve tracked-helper reproducibility and obtain fresh immutable
review before integration or a broad gate. Passing focused totals do not
override accepted false proofs.

All eight obligations remain explicit:

1. Virtual-host reconstruction, provenance, and independent parser rerun:
   rejected by this review.
2. Full AST evaluation and exact reconstruction of builders, assemblies,
   generated inputs, and transformed inputs.
3. Semantic case/group and binding resolution beyond reviewed physical edges.
4. Complete source/consumer ownership and behavior classification.
5. Replacement of limited legacy replay assumptions with source-derived proof.
6. Reads-denied/no-oracle coverage across production generation and checking.
7. Producer source/signature proof and the complete typed dependency graph.
8. Complete bounded mutation and full-candidate acceptance/integration gates.

Only this report is committed. The protected migration ledger was already
dirty and was neither modified nor staged. Its SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push or deployment was made.
