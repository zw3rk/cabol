# AdaBasic Stage 0 R7 slice 33 — independent Astra review

**REJECT integration and cherry-pick.** All **145/145 focused tests** pass.
Most exact slice32 examples are repaired, but its two-level nested functor
counterexample still gives an accepted wrong consumer proof. New controls expose
incorrect allocation/sharing, functor parameter scope, and quoted-comment source
coverage. Complete module binding identity remains unauthenticated: changing an
authentic binding's name, alias, or declaration position restores the accepted
false proof without changing its AST or `module_expr`. Required wire fields still
reach Git, and known metadata mismatches still reach proof reconstruction.
Obligations 1–8 remain open. This is neither full-report nor Stage 0 acceptance;
no integration order is approved.

Candidate: `1ed9ad53e844f31f0248a66ccac4354401a7aacd`, branch
`family/adabasic-stage0-r7-slice33-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice33-luna`.
Base: `37b01e3aa480ad84b3f8cc539f66f857d288d157`.
Reviewed commits: `deab49e`, `463b7c8`, `aff8de5`, `1ed9ad5`.
The range changes only `fixtures/test_slice33.py`, `lib/checker.py`,
`lib/evaluator.py`, `lib/inventory.py`, `lib/replay_primitives.py`, and
`lib/virtual_hosts.py`. Recorded controller preflight HEAD:
`d929f74a714e7512c5590130ef6c236dc58083de`.

Authority read: supplied and on-disk agent instructions, the locked five-language
goal and Stage 0 work orders, Phase 8 locked AdaBasic source and checked meaning,
live state/gaps/roadmap context, and the complete slice32 rejection and retained
controls. No applicable `CONTEXT.md` was found. No locked source, prior physical
source acceptance, or migration disposition changes in this review.

Below **P** means the retained accepted **167-byte** legacy AdaBasic source
literal; **O** means `"ordinary text"` (**13 bytes**). These are substitution
notation; evidence contains complete runnable sources. Runtime controls use
OCaml **5.3.0**. Fresh full checks clear both caches, independently JSON-round-trip
the report, and recompute its digest. Except for explicitly labelled hostile
producer experiments, reports come from the unchanged producer without repaired
facts. Synthetic bundles contain 186 paths, normally one nonempty OCaml source
and 185 empty paths. These are bounded controls, not a production census.

## P1 — nested allocation identity is still lost

The retained slice32 two-level counterexample still prints **13**, but generation
and fresh checking accept P as a `String.length` consumer without an obligation:

```ocaml
module Make () = struct
  module N = struct module K = struct exception Not_found end end
end
module A = Make ()
module B = Make ()
let n = String.length
  (try raise A.N.K.Not_found with B.N.K.Not_found -> P | _ -> O)
```

The branch swap prints **167** and loses the real consumer. The first nested
module retains its instance, but `exported_module_rows` does not recover that
instance from `identity` when returning direct child rows
(`lib/virtual_hosts.py:912–922`). It applies only the explicit `module_instance`
argument, which is absent during the next qualified lookup.

Allocation inside a functor is also confused with sharing outside it:

```ocaml
module Make () = struct
  module Base = struct exception E end
  module N = struct include Base end
end
module A = Make ()
module B = Make ()
let n = String.length (try raise A.N.E with B.N.E -> P | _ -> O)
```

This prints **13** and claims P; the branch swap prints **167** and omits P.
Changing the handler to `A.Base.E` prints **167**, but now the checker omits P;
its branch swap invents P. Replacing `module N = struct include Base end` with
`module N = Base` also conflates the distinct A/B allocations. All six reports
pass fresh checks with no evaluator obligation.

The new sharing rule clears the instance when the target's textual module path
does not start with the current module path (`lib/virtual_hosts.py:868–871`,
`:890–893`). A sibling `Make.Base` does not start with `Make.N.`, although both
belong to the same functor allocation. Allocation ownership must survive aliases,
includes, and every nested lookup; textual containment is insufficient.

## P1 — parameter resolution still violates lexical scope

The exact slice32 outer-X shadow example is repaired. A later declaration inside
the body must also shadow the parameter:

```ocaml
module Make (X : sig exception Not_found end) = struct
  module X = struct exception Not_found end
  include X
end
module Arg = struct exception Not_found = Stdlib.Not_found end
module M = Make (Arg)
open M
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

Runtime prints **13**; the accepted report claims P. The swapped pair prints
**167** and omits P. `resolve_module_reference` selects a resolved parameter
before comparing the located declarations it has collected
(`lib/virtual_hosts.py:788–795`).

Two more paired, runnable controls pass full checking with wrong polarity and
zero obligations:

- `Make (X : sig end) (Y : sig exception Not_found end)` includes Y, a fresh
  argument is supplied for Y, and an outer Y aliases `Stdlib.Not_found`.
  The checker selects the outer Y. Metadata scans only the first parameter group
  (`lib/inventory.py:161–174`, `lib/checker.py:121–137`).
- `Make (X : sig exception Not_found end) = struct module N = X end`, instantiated
  with a fresh Arg and opened as `M.N`, resolves to an unrelated outer X that
  aliases `Stdlib.Not_found`. Parameter identity is not carried through that
  nested alias lookup (`lib/virtual_hosts.py:824–829`). A nested include of X is
  a passing adjacent control.

Across the retained slice31 flow collector, all **44 runnable variants** now
retain correct consumer polarity; four invalid duplicate-constructor sources are
excluded. Of the **34** retained slice32 variants, **two** remain wrong, accepted,
and without obligations: the deeper-nesting pair above. The new **32 runnable
variants** include **15** wrong accepted results without obligations, including
the source losses below. `(Make)()` and two more complex nested/parameter cases
retain located obligations and are not counted as silent proofs. A retained
first-class-module pair refuses for duplicate AST nodes and is also excluded.

## P1 — coverage authenticates keys but not module bindings

Omitting or retagging a complete M binding now refuses. The new independent
matrix exercises omission, retagging, and missing metadata in each of the three
binding projections through both public entries: **18/18 early refusals**, with
**zero calls to all nine guards**. The six retained hostile-producer omission and
retagging reports also refuse before any AST or AdaBasic subprocess.

The remaining attack preserves those keys and metadata. Start from:

```ocaml
module M = struct exception Not_found end
open M
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

During generation only, wrap `inventory._symbols` and change the M binding's
`alias` from null to `"Stdlib"`. Remove the mock before checking. Neither source
bytes, compiler-libs AST, nor `module_expr` changes. Runtime selects O, but the
report claims P and passes the unchanged fresh checker with **one AST and one
AdaBasic process**, with **zero evaluator obligations**. The swapped pair also
passes and loses the real P consumer. Changing `name` to `"Invisible"` or
`declared_at` to `99999` independently produces the same wrong accepted pair.
All six complete reports are retained.

Further full checks accept:

- **24/24** independent mutations of `name`, `alias`, `declared_at`, `symbol_id`,
  `recursive`, `source_node`, `rhs_end`, or `scope_end`, spread across top-level,
  aggregate, and per-row bindings;
- **3/3** duplicate module rows with the same path/node metadata and a different
  name, one in each projection;
- both coherent producer mutations of `symbol_id`; and
- a swap of module `symbol_id` values between two physical files that have equal
  local AST node IDs.

These last identity-only controls need not change consumer polarity to violate
the requested binding correspondence. `_wire_shape_errors` compares sets of
`(path, node_id)` (`lib/checker.py:1096–1141`), losing multiplicity. The later
authentication compares only `module_expr` with the located source fragment
(`:1773–1800`). It never derives and authenticates the complete binding row.
Consumer reconstruction then uses that submitted binding inventory.

All **12** retained `module_expr` identity-field forgeries now refuse across all
projections. The original cross-file collision remains repaired: each source and
the combined report pass, using one/one and two/two AST/AdaBasic processes.
Cross-file metadata borrowing refuses. Changing the implementation AST's parse
phase to `interface` refuses at fresh replay, and wrong-type phase values refuse
structurally. These repairs do not authenticate the accepted cross-file symbol
swap or the binding fields above.

Even detected metadata mismatches do not stop proof work. Altering only
`module_expr.node_id` in each projection produces a provenance refusal, but each
full check calls `extract`, `attach_virtual_hosts`, `validate_program_graph`, and
`verify_virtual_hosts` **once each**. The errors appended at `lib/checker.py:2112`
are not returned before reconstruction begins at `:2125`.

## P1 — quoted strings in comments still hide complete source programs

The exact slice32 `(* "*)" *)` comment is repaired. This other ordinary OCaml
comment remains valid and unsound:

```ocaml
(* {| " |} *)
let n = String.length (try raise Stdlib.Not_found with
  Stdlib.Not_found -> P | _ -> O)
```

Runtime prints **167**. Compiler-libs records the full P constant. Generation
emits **zero programs and zero evaluator obligations**, and fresh checking
accepts with **one AST and zero AdaBasic processes**. `{note| " |note}` in the
comment gives the same loss. Putting the quoted comment between `=` and
`Make ()` also loses the source. Both branch polarities of these three forms
emit zero programs; three of the six controls actually consume P.

`scan_literals` understands ordinary quotes inside comments but not OCaml quoted
strings (`lib/replay_primitives.py:106–125`). It treats the quote inside `{| |}`
as an opening ordinary string and never returns to source code. The new comment
mask has the same missing quoted-string state (`:20–70`). `_compiler_literals`
still intersects authoritative AST constants with that scanner's spans
(`lib/evaluator.py:249–285`), silently discarding unmatched constants. The three
retained full reports each contain **one** authentic P constant and **zero**
programs. Complete AST source coverage needs an explicit invariant, not reliance
on an incomplete secondary lexer.

## P2 — required wire variants remain open

The retained slice32 matrix expands with the new parameter metadata to
**1,411 variants / 2,822 public-entry calls**:

| Family | Calls | Early refusals | Boundary crossings |
| --- | ---: | ---: | ---: |
| Authentic AST detail mutations | 788 | 766 | 22 |
| Argument edges and nested locations, all three projections | 1,398 | 1,398 | 0 |
| Module-expression metadata, all three projections | 636 | 612 | 24 |
| Total | 2,822 | 2,776 | 46 |

Every early refusal has zero calls to source-bundle authentication, source
freezing, `_raw`, compiler-libs replay, extraction, virtual-host attachment,
program-graph validation, virtual-host verification, and `subprocess.run`.
No unexpected type exception occurs in the guarded matrix. Required
value-binding, function-case, and binding-pattern details now refuse early;
deleting either string byte/delimiter field also refuses. All seven actual
no-bundle value-binding omissions now refuse with zero attempted subprocesses.

Remaining malformed shapes include null `module-open.path` and
`module-include.path`, and missing structure metadata `path`. The helper emits
a string, including `"<computed>"`, for both open/include paths; null is not its
alternative shape. Some other crossings are valid nullable/string alternatives,
such as an anonymous module name, not malformed-type findings. All **23** full
mutations corresponding to the retained matrix's boundary-crossing variants
eventually refuse. That does not meet the requested early boundary.

A new **55-variant / 110-call** matrix adds complete functor application metadata
and variant erasure: **90** early refusals and **20** crossings. Missing
`module_expr.arguments` crosses in every binding projection; malformed present
argument lists and missing `parameters` refuse. Deleting both constant fields or
the expression-open path also crosses. Generic non-string constants and generic
expressions legitimately carry `{}`; distinguishing their variants needs complete
typed evidence, not blanket rejection of empty detail.

Actual no-bundle calls for missing functor arguments, both null open/include
paths, erased string detail, and erased expression-open detail each attempt:

```text
git -C <wire-boundary-repo> ls-tree -rz --name-only <pin>
```

The audit hook raises `PermissionError: Git denied` instead of receiving an early
shape refusal. Required-field checks remain conditional or nullable in
`lib/checker.py:475–486` and `:615–633`.

## P2 — valid-source regressions

Two paired source controls expose over-rejection:

1. `module _ = struct end` followed by `String.length P` runs and prints 167,
   but its authentic report now refuses all three module-coverage checks before
   any parser process. The named-module counterpart passes. Coverage requires a
   binding for every `module-binding` AST node, while the producer correctly
   creates no named symbol for the anonymous binding. This also regresses the
   retained slice25 anonymous-module control.
2. `module M = Make ((Arg))` runs with correct polarity, and the producer derives
   the argument path `Arg`, but fresh checking rejects both branch polarities for
   module-expression provenance. The producer strips argument parentheses
   (`lib/inventory.py:188–194`); the checker's copy does not
   (`lib/checker.py:145–152`). The ordinary `Make (Arg)` control passes.

## Preserved controls and qualification limits

- **145/145 focused tests pass in 7.125 seconds**, with **239** invocations of the
  unchanged tracked helper and **zero builds**. The wrapper rejects build tools
  and checks helper path/hash at every call. The four new flow tests mostly use
  `_consumer_edges`; their success does not cover the full-report failures above.
- Nested/multiple include exposure order, both qualified and opened, is repaired.
  Direct, open, and local repeated functor applications and one-level nested
  applications retain correct polarity. Top-level Base exceptions remain shared
  through includes and aliases. The original commented, parenthesized-RHS, and
  empty-parameter controls remain repaired.
- Retained slice25–slice30 flow facts, obligations, and runtime results are
  unchanged. Exact octal, Unicode, named-quoted, continued, empty, and decimal
  byte pairs pass. Wrapper, assertion, String.sub, Bytes.sub, unknown-constructor,
  signature, nullable signature-module, ASCII/non-ASCII assembly, and forged
  outer-consumer controls retain their previous outcomes. Signature binding
  evidence remains incomplete under obligation 7. The anonymous-module regression
  is recorded above rather than hidden by this preservation statement.
- Both A4G controls still refuse `missing independent replay`. Real zero-second
  parser timeout followed by a 30-second retry gives timeout then acceptance using
  two processes. Returned-result mutation does not poison the cache. Valid →
  altered parser → identical valid remains accept → refuse → accept.
- Cold generation and checking from a supplied frozen bundle succeed while audit
  hooks deny Git and source-repository opens. Explicit forbidden operations
  confirm both guards. Each uses one AST and two AdaBasic processes; an altered
  bundle refuses with zero processes. Repo/pin mismatch refuses before bundle
  authentication and `_raw`. These are retained synthetic controls, not production
  reads-denied/no-oracle qualification.
- Retained early-refusal matrices: slice28 **682/682**; slice29 **150/152**, with
  two valid-string alias changes crossing before refusal; slice30 **486/490**;
  slice31 **728/742**. The remaining slice30/31 crossings include variant/metadata
  gaps and valid alternatives. Both `resolution_gaps` table omissions and the
  original missing-callee/unknown-argument-evidence cases retain zero-call refusal.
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

The next bounded package must derive and authenticate complete module bindings,
including multiplicity and every projection; preserve allocation and parameter
environments through nested exports; account for every AST source constant; close
required wire variants before external access; and refuse provenance errors
before proof. Add full-generation plus fresh-check paired regressions, preserving
valid anonymous modules and parenthesized arguments. Obtain a fresh immutable
Astra review before integration or a broad gate.

## Commands, evidence, and immutability

Evidence:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice33-astra-review-8_r2en1o/`.
It retains collector scripts, runnable sources, complete selected and hostile
reports, raw outputs, structured results, process audits, before/after artifact
hashes, preflight, and comparison with the retained slice32 results.

These bounded commands ran sequentially against the unchanged candidate and all
exited **0**. Collector exit zero means collection completed, not acceptance.
Redirections are retained in the evidence directory.

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice33-astra-review-8_r2en1o
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 500 python3 -B "$EVIDENCE/retained_replay.py"
timeout --kill-after=5s 600 python3 -B "$EVIDENCE/later_replay.py"
timeout --kill-after=5s 700 python3 -B "$EVIDENCE/review_replay.py"
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/slice33_provenance.py" > "$EVIDENCE/slice33_provenance.out" 2>&1
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/slice33_wire.py" > "$EVIDENCE/slice33_wire.out" 2>&1
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice33_coverage.py" > "$EVIDENCE/slice33_coverage.out" 2>&1
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/retain_reports.py" > "$EVIDENCE/retain_reports.out" 2>&1
git diff --check 37b01e3..1ed9ad5
```

The focused wrapper loads `fixtures.test_slice16` through `fixtures.test_slice33`
and `fixtures.test_virtual_hosts`. `make test` was deliberately not run because it
rebuilds the tracked helper and runs full discovery. The retained runner executes
13 slice25–slice28 collectors with 60-second child/70-second parent bounds. The
later runner executes nine slice29–slice31 collectors with recorded 30–120-second
child bounds and ten-second parent margins. The review runner executes slice31
flow, slice32 flow/provenance/wire/boundary-extra, and slice33 flow with respective
180/180/90/240/60/180-second child bounds. Runtime OCaml controls have ten-second
bounds. No child timed out. `retain_reports.py` preserves full reports for already
tested sources and records the authoritative AST-constant/program counts.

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
| `focused-immutable.out` | `0b998393300390adcdfa68a74c95323efa5fa496858bfa12c98b623e9aa09582` |
| `slice32_flow.out` | `d33fa3aa53acc85e4dfc1ca1777d1b1f4087c0712d3aaedcf0f90c8c0052c2e2` |
| `slice32_wire.out` | `110786baff5dc1e19c852e18bd18fb971345122ff18edc64a26f83200c9c4ee1` |
| `slice33_flow.out` | `252ce7ee5e052ab9ba4a018187bd580d755d7451f8fa391fd953af059cce92fb` |
| `slice33_provenance.out` | `e127165fb0a9b769066f50329120171548d4bcfe91f769b3085c7baa4fb475e8` |
| `slice33_wire.out` | `d99937cfa9c9c4094abb0096a933964058aa8e983fe7a278b37fd5e865f44d16` |
| `slice33_coverage.out` | `0cfaee040d2e888e8d43cb046e2d083d9a1dcc51d34bea45c16c87ee975e95a1` |

The candidate remains git-clean at its original HEAD. No candidate source, test,
or tracked artifact was changed. No helper rebuild, Dune, heavyweight build, full
discovery, production mutation gate, corpus gate, production census, integration,
or full gate ran. No performance claim is made.

Only this report is committed, using `git commit --only`. Existing controller
dirt and both untracked corpus goal/plan files are preserved. The protected
migration ledger was neither changed nor staged; its before/after SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push or deployment was made.
