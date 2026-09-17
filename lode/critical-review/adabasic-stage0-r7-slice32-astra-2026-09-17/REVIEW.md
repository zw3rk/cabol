# AdaBasic Stage 0 R7 slice 32 — independent Astra review

**REJECT integration and cherry-pick.** All **137/137 focused tests** pass.
Two exact slice31 blockers remain: nested module include order and nested
functor instance identity. New runtime controls also expose incorrect identity
for shared included exceptions and incorrect functor parameter resolution.
Requiring `module_expr` on submitted module rows does not establish complete
module coverage: omitting or retagging a whole binding restores the accepted
false proof. Required AST detail still crosses the external-access boundary.
Obligations 1–8 remain open. This is neither full-report nor Stage 0 acceptance;
no integration order is approved.

Candidate: `37b01e3aa480ad84b3f8cc539f66f857d288d157`, branch
`family/adabasic-stage0-r7-slice32-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice32-luna`.
Base: `de6287338ed5b8f87987268d62c751f6bf4a564f`.
Reviewed commits: `ceab972`, `f88a1f3`, `2fbaec5`, `37b01e3`.
The range changes only `fixtures/test_slice32.py`, `lib/checker.py`,
`lib/inventory.py`, and `lib/virtual_hosts.py`.
Controller preflight HEAD: `625021b9a1f8ea2fd89eb098d99b53d9b86278ba`.

Authority read: supplied and on-disk agent instructions, the locked five-language
goal, Stage 0 work orders, Phase 8 locked AdaBasic source and checked meaning,
live state/gaps/roadmap context, and the full slice31 rejection and retained
controls. No applicable `CONTEXT.md` was found. No locked source, prior physical
source acceptance, or migration disposition is changed by this review.

Here **P** means the retained accepted **167-byte** legacy AdaBasic source literal;
**O** means `"ordinary text"` (**13 bytes**). These are substitution notation in
the snippets below. Evidence retains complete runnable sources. Runtime controls
use OCaml **5.3.0**. Fresh full checks clear both caches, independently JSON-round-trip
the report, and recompute its digest. Except for the explicitly labelled hostile
producer experiments, reports come from the unchanged producer without repaired
facts. The synthetic bundles contain 186 paths, usually one nonempty source and
185 empty paths; they are bounded controls, not a production census.

## P1 — nested export order and generative identity remain wrong

The exact slice31 nested include counterexample still prints **13**, while the
fresh checker accepts P as a `String.length` consumer with no evaluator obligation:

```ocaml
module X = struct module A = struct exception Not_found end end
module Y = struct module A = struct
  exception Not_found = Stdlib.Not_found
end end
module M = struct include Y include X end
open M
open A
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

Swapping P/O prints **167** and loses the real consumer. Qualified
`M.A.Not_found` has the same wrong pair. Reversing the includes is a passing
control. `exported_module_rows` still returns the original declaration timestamp
through recursive includes (`lib/virtual_hosts.py:829–858`), so the later include
does not determine the winner.

Nested includes of exceptions also lose their outer exposure order. With A
aliasing `Stdlib.Not_found`, B declaring a fresh exception, `First = struct
include B end`, `Last = struct include A end`, and `M = struct include Last
include First end`, opening M selects the wrong exception in both branch
polarities. The recursive exception walker overwrites `exposed_at` with the
inner include location (`lib/virtual_hosts.py:880–906`).

The exact nested generative counterexample also remains accepted and wrong:

```ocaml
module Make () = struct
  module Nested = struct exception Not_found end
end
module A = Make ()
module B = Make ()
let n = String.length
  (try raise A.Nested.Not_found with B.Nested.Not_found -> P | _ -> O)
```

It prints **13** but claims a P consumer; the branch swap prints **167** and omits
it. New controls reproduce both errors with `open A.N`, a local B application,
two nested module levels, and an application inside another functor body.
Aliases to the same instance remain a passing control.

The instance producer supplies the tuple returned by `module_identity`
(`lib/virtual_hosts.py:825`), but `module_identity` preserves an inherited instance
only when it is a string (`:586–615`). Nested module identities therefore lose
the application distinction. Direct exception identities stringify that tuple,
which explains why direct applications pass while nested applications fail.

The new instance propagation also splits exceptions that must remain shared:

```ocaml
module Base = struct exception Not_found end
module Make () = struct include Base end
module A = Make ()
module B = Make ()
let n = String.length
  (try raise A.Not_found with B.Not_found -> P | _ -> O)
```

This prints **167** but the accepted report omits P. Swapping branches prints
**13** and invents a P consumer. Comparing `A.Not_found` with `Base.Not_found`
has the same wrong pair. The walker applies the current functor instance to the
included declaration (`:900–906`), even though the declaration was allocated in
Base. Explicit exception aliases and nested module aliases to Base pass their
controls. Identity must follow allocation and preserve sharing through includes.

## P1 — parameterized functor exports ignore the argument binding

Simple empty-parameter, commented, and parenthesized applications from slice31
are repaired. A real parameter shadow remains unsound:

```ocaml
module X = struct exception Not_found = Stdlib.Not_found end
module Make (X : sig exception Not_found end) = struct include X end
module Arg = struct exception Not_found end
module M = Make (Arg)
open M
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

Runtime prints **13**, but generation and fresh checking accept P as a consumer
without an obligation. The swapped pair prints **167** and omits P. The new
module metadata stores only the callee path, not its argument bindings
(`lib/inventory.py:152–178`); export traversal resolves the include through the
ordinary declaration environment (`lib/virtual_hosts.py:792–826`). It selects
the unrelated outer X. Preserve parameter environments or emit a located
obligation; an outer declaration cannot stand in for an application argument.

Across the retained slice31 flow collector, **44** source variants run; **4**
remain wrong and accepted without an obligation. The new collector has **34**
runnable variants, including **19** wrong accepted results without an obligation.
This count includes the source-extraction loss below. Four retained duplicate
constructor variants fail OCaml's uniqueness rule and are excluded. An adjacent
first-class-module example is refused for duplicate AST nodes and is not used
as an accepted counterexample. `(Make)()` retains a located obligation; it is
not counted as a silent proof.

## P1 — required metadata is still authenticated by submitted coverage

Deleting `module_expr` alone now refuses before external access, in all tested
binding projections. The original slice31 missing-field attack is repaired.
The complete-coverage requirement is not.

Use the direct `Make ()` / `M = Make ()` / `open M` example, whose authentic
reports now pass with correct polarity. During generation only, wrap
`inventory._symbols` and either:

1. omit the entire module binding named M; or
2. change its `kind` from `module` to `binding` and remove its `module_expr`.

Remove the mock before checking. Both operations restore the false/omitted
consumer pair. All four JSON-round-tripped reports pass the unchanged fresh
checker with **one compiler-libs and one AdaBasic process**, and **zero evaluator
obligations**. Source bytes and compiler-libs AST records are unchanged. A further
control omitting all module bindings also passes both reports, demonstrating
missing coverage even where the resulting consumer polarity happens to agree.
The six complete reports are retained.

`_module_expression_errors` enumerates submitted `inventory.bindings` and skips
rows not already tagged `module` (`lib/checker.py:1652–1671`). It does not enumerate
expected module bindings from the authenticated AST. Later reconstruction then
uses that submitted inventory (`:1980–2002`). Requiring a field conditional on an
attacker-controlled row and kind does not prove completeness.

Projection authentication also remains incomplete. In either top-level
`bindings` or per-row `inventory.rows[].bindings`, changing module metadata
`node_id`, `source_path`, `kind`, or `path` passes full checking: **8/8** tested
forgeries accept. The corresponding four aggregate `inventory.bindings`
mutations refuse. The retained slice27 `path="scalar"` cases now accept in the
top-level and per-row projections as well. Authenticate every projection against
one independently derived binding set, including kind and source identity.

The exact cross-file collision is repaired: both sources separately and together
pass with distinct source-qualified metadata despite equal local node IDs. The
combined fresh check uses two AST and two AdaBasic processes. Altering the AST
parse phase to `interface` refuses at fresh replay; wrong-type phase values
refuse structurally. These controls establish the repaired physical-file join,
not complete source/binding/phase identity across the remaining obligations.

## P1 — a valid quoted comment hides the complete source program

This ordinary comment is valid OCaml:

```ocaml
module Make () = struct exception Not_found end
module M = (* "*)" *) Make ()
open M
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> O | _ -> P)
```

Runtime prints **167**. The compiler-libs inventory contains the full P constant,
but generation emits **zero programs and zero evaluator obligations**. Fresh
checking accepts with one AST process and zero AdaBasic processes. Swapping P/O
also leaves zero programs. Thus this is a source-coverage loss, not merely an
incorrect consumer edge.

The retained literal scanner ends a comment at `*)` inside the quoted comment
text (`lib/replay_primitives.py:57–79`). `_compiler_literals` then intersects AST
constants with only the scanner's returned spans (`lib/evaluator.py:258–291`),
so the authentic AST constant never becomes a program or obligation. The new
module comment stripper has the same quoted-comment limitation
(`lib/inventory.py:74–117`). Complete AST evidence must not be silently discarded
because a secondary scanner failed to enumerate its literal.

## P2 — recursive wire closure remains incomplete

The new **1,357-variant / 2,714-call** matrix exercises both public entries and
nine independent guards: source-bundle authentication, source freeze, `_raw`,
compiler-libs replay, extraction, virtual-host attachment, program-graph
validation, virtual-host verification, and `subprocess.run`.

| Family | Wire calls | Early refusals | Boundary crossings |
| --- | ---: | ---: | ---: |
| Authentic AST detail mutations | 788 | 724 | 64 |
| Argument edges and nested locations, all three projections | 1,398 | 1,398 | 0 |
| Module-expression metadata, all three projections | 528 | 504 | 24 |
| Total | 2,714 | 2,626 | 88 |

All **2,626** early refusals have **zero calls to every guard**. There are no
unexpected type exceptions. The edge checks cover unknown fields, missing
fields, nulls, wrong scalars/containers, and nested location endpoints in report
calls, inventory calls, and AST application detail. Required application detail
fields now refuse early too.

The AST crossings include **22 missing-detail mutations**: all seven
value-binding fields, function-case fields, pattern binding evidence, constant
byte/delimiter evidence, and the expression-open path. Null `module-open.path`
and `module-include.path` also cross. Eight other tested crossings are admitted
nullable/alternative AST shapes, not malformed-type findings. Authentic generic
empty expression/constant variants must stay valid; distinguishing a removed
variant witness requires complete typed evidence, not blanket rejection of `{}`.

Every one of the 32 corresponding full AST mutations refuses eventually. That
does not meet the required boundary. A separate real public-entry audit deletes
each of the seven value-binding fields. Every variant attempts
`git -C <boundary-repo> ls-tree -rz --name-only <pin>` and raises
`PermissionError: Git denied`. The malformed report reaches Git instead of
returning an early shape refusal. Required fields are still missing from the
per-kind requirements (`lib/checker.py:400–449`).

For structure metadata, omitting `path` or changing it from null to `""` crosses
in all three projections. Eight full top-level/per-row mutations accept; the
four aggregate variants refuse later. The validator does not require `path` for
these variants (`lib/checker.py:543–556`), and their unchecked projections remain
unauthenticated as described above.

The retained matrices give **430/490** early refusals for slice30 and
**728/742** for slice31. The remaining crossings include the required-detail
holes and shape-valid nullable metadata controls; do not classify them all as
malformed. Both top-level and inventory `resolution_gaps` table omissions now
refuse before all nine guards. The prior real no-bundle missing-application-callee
and unknown-argument-evidence cases now refuse with zero attempted subprocesses.

## Preserved controls and qualification limits

- All 137 focused tests pass in **3.698 seconds**, with **226** invocations of the
  unchanged tracked helper and **zero builds**. The wrapper rejects build tools
  and checks the helper path/hash at each call. Four new flow tests mostly use
  `_consumer_edges`; their success does not cover the full-report failures above.
- Direct multi-include exception ordering, direct repeated/open/local functor
  applications, and the original commented/parenthesized/empty-parameter examples
  now have correct polarity and pass fresh full checks. Original slice30 and
  slice29 repaired examples remain repaired.
- Retained slice25–slice30 flow facts, obligations, and runtime results are
  unchanged. Exact octal, Unicode, named-quoted, continued, empty, and decimal
  byte pairs pass. Wrapper, assertion, String.sub, Bytes.sub, unknown-constructor,
  signature, nullable signature-module, ASCII/non-ASCII assembly, and forged
  outer-consumer controls retain their previous outcomes. Signature binding
  evidence remains incomplete under obligation 7.
- Both A4G controls still refuse `missing independent replay`. Real zero-second
  parser timeout followed by a 30-second retry gives timeout then acceptance
  using two processes. Returned-result mutation does not poison the cache.
  Valid → altered parser → identical valid remains accept → refuse → accept.
- Cold generation and checking from a supplied frozen bundle succeed while audit
  hooks deny Git and source-repository opens. Explicit forbidden operations
  confirm both guards. Each uses one AST and two AdaBasic processes; the altered
  bundle refuses with zero processes. Repo/pin mismatch refuses before bundle
  authentication and `_raw`.
- The retained slice28 matrix has **682/682** early refusals. Slice29 has **150**
  early refusals and two valid-string alias changes that cross before refusal.
  The slice27 projection regression is recorded above, not hidden by these totals.
- The legacy positive passes and incomplete negative refuses. The exact locked
  AdaBasic fixture still refuses at line 2: `ABAS-E2101: TARGET requires a dotted
  target name`. No locked-surface support is established. Authority remains
  ordinary `VALIDATOR Claim`, explicit `SPENDING CONTEXT Ctx`, and general typed
  `DIM ClaimDatum AS VestingDatum = Ctx.Datum`, without name conventions.

All eight obligations remain open: (1) virtual-host reconstruction/provenance/
independent parser rerun; (2) complete AST evaluation and exact builder/assembly/
generated/transformed reconstruction; (3) semantic case/group/binding resolution;
(4) complete source/consumer ownership and behavior; (5) source-derived replacement
for limited legacy replay; (6) production reads-denied/no-oracle coverage;
(7) source/signature proof and complete typed dependencies; (8) bounded mutation
and full-candidate acceptance/integration gates.

The smallest next package is source-derived module coverage and projection
checking, correct allocation/sharing and nested exposure order, functor argument
binding or explicit obligations, complete constant coverage, and required AST
wire variants. Add full-generation plus fresh-check positive/negative regressions,
then rerun the 137 focused tests and these bounded controls. Obtain a fresh
immutable Astra review before any integration or broad gate.

## Commands, evidence, and immutability

Evidence:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice32-astra-review-p3xtn96i/`.
It retains collector scripts, source controls, forged reports, raw outputs,
structured results, process audits, before/after artifact hashes, and preflight.

These commands ran sequentially from the unchanged candidate; all exited **0**.
Collector exit zero means collection completed, not acceptance. Output redirections
are retained in the evidence directory.

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice32-astra-review-p3xtn96i
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 180 python3 -B "$EVIDENCE/slice31_flow.py" > "$EVIDENCE/slice31_flow.out" 2>&1
timeout --kill-after=5s 500 python3 -B "$EVIDENCE/retained_replay.py"
timeout --kill-after=5s 600 python3 -B "$EVIDENCE/later_replay.py"
timeout --kill-after=5s 180 python3 -B "$EVIDENCE/slice32_flow.py" > "$EVIDENCE/slice32_flow.out" 2>&1
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/slice32_provenance.py" > "$EVIDENCE/slice32_provenance.out" 2>&1
timeout --kill-after=5s 240 python3 -B "$EVIDENCE/slice32_wire.py" > "$EVIDENCE/slice32_wire.out" 2>&1
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice32_boundary_extra.py" > "$EVIDENCE/slice32_boundary_extra.out" 2>&1
git diff --check de62873..37b01e3
```

The focused wrapper loads `fixtures.test_slice16` through `fixtures.test_slice32`
and `fixtures.test_virtual_hosts`. `make test` was deliberately not run because
it rebuilds the tracked helper and runs full discovery. `retained_replay.py`
runs the thirteen prior slice25–slice28 collectors, each with a 60-second child
and 70-second parent bound. `later_replay.py` runs slice29 flow/schema/extra,
slice30 flow/schema/no-bundle, and slice31 schema/provenance/boundary-extra, each
with its recorded 30–120-second child bound and a ten-second parent margin.
Runtime OCaml controls have ten-second bounds. No child timed out.

| Unchanged artifact | SHA-256 |
| --- | --- |
| `ast_inventory.exe` | `65f2ae8a7768a93115e95a810300c97c69e40b6dc9dc2315405ce6c5d9657897` |
| `ast_inventory.cmi` | `34a7f94fa461db8767ce37d8780766d55dedc068e3028609d537c7beb1d8996e` |
| `ast_inventory.cmx` | `13de6f310202efd978575d0ef87e05db44999ad005dd07f7a4666855ef7ab77d` |
| `ast_inventory.o` | `81598ce2cc2c2d75a49fef6e0d3394d3bf58eb671268bd17e80aff0ed13ebfa4` |
| `ast_inventory.ml` | `b0fd98caa6d4b2909563bac286e7e7a3a201125544225313f55c79dc5bd90123` |
| AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

| Evidence output | SHA-256 |
| --- | --- |
| `focused-immutable.out` | `3179279560f49f1aa65f13260163c303b3ce0061afe8cb38240acf5442da80be` |
| `slice31_flow.out` | `b08eb9b4079aecaf4eb784d95e21ead15b0bb6d5dad8cfc26b41d49a6f004c14` |
| `slice32_flow.out` | `00e61f68b2d493caca66018ecaca23297cf541f290c7aa4fae2bc4885ce425a3` |
| `slice32_provenance.out` | `a8d73f9d552a114793ff5b007fd18791b5ebb8dbb8c096d9c249e08aa814d989` |
| `slice32_wire.out` | `f802f08ba46be6ac3223c19c99016a3b47ed35bd2c0b8c2bb5c9fb7054c12aa2` |
| `slice32_boundary_extra.out` | `4b630ea31860542bf647c8f9d27bc20c5f5fc729a3bb50ef06c88a184af01d7d` |

The candidate remains git-clean at its original HEAD. No candidate source, test,
or tracked artifact was changed. No helper rebuild, Dune, heavyweight build,
full discovery, production mutation gate, corpus gate, production census, or
integration/full gate ran. No performance claim is made.

Only this report is committed. Existing controller dirt and both untracked corpus
goal/plan files are preserved. The protected migration ledger was neither changed
nor staged; its before/after SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push or deployment was made.
