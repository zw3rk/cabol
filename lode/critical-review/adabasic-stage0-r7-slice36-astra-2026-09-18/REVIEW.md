# AdaBasic Stage 0 R7 slice 36 — independent Astra review

**REJECT integration and cherry-pick.** All **86/86 focused tests** pass. The
candidate repairs all **10 surviving slice35 failures** and all **88 retained
adjacent variants**, including the previous 42 wrong results and 28 regressions.
However, 84 additional valid OCaml variants expose **34 accepted wrong consumer
results**, including **16 new regressions** against the immutable base. Ordinary
non-call string erasure still reaches Git; erased expression-open metadata again
reaches Git. Seven valid scalar-literal controls and nine retained controls now
fail wire validation. Six malformed wire shapes now raise `TypeError` instead
of returning a refusal. Obligations 1–8 remain open. No integration order or
heavy build lease is authorized by this review.

Candidate: `59fcc649287633125bea77f96dd35ef25905ca84`, branch
`family/adabasic-stage0-r7-slice36-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice36-luna`.
Base: `204dd4ca9fdc5cb4e181003b03ca577ba1ae9494`. The one-commit range changes
only `fixtures/test_slice36.py`, `lib/checker.py`, and `lib/virtual_hosts.py`.
Controller preflight HEAD: `b2043a7a33e0f62609ae12ece46f4d516ffb2018`, branch
`integration/four-language-completion-20260908`.

Authority consulted: supplied and on-disk agent instructions, locked migration
goal, Stage 0 work orders, Phase 8 locked AdaBasic source and checked meaning,
live state/gaps/roadmap context, and the complete slice35 rejection. No applicable
`CONTEXT.md` was found. Locked source, corpus dispositions, and physical-source
acceptance are unchanged.

In the reproducers below, **P** is the retained accepted **167-byte** legacy
AdaBasic string; **O** is `"ordinary text"` (**13 bytes**). Complete runnable
sources, generated reports, process audits, and structured results are retained.
OCaml **5.3.0** provides independent runtime results. Fresh checks clear both
caches, JSON-round-trip reports, and recompute their digest. Reports come from
the unchanged producer unless explicitly labelled a hostile mutation. Synthetic
bundles contain 186 paths, normally one nonempty OCaml file and 185 empty paths.
These controls do not qualify production census or full-report acceptance.

## P1 — captured parameters select another application's argument

```ocaml
module X = struct exception E = Stdlib.Not_found end
module Outer (X : sig exception E end) = struct
  module F0 () = struct module N = X end
  module M0 = F0 ()
end
module A1 = struct exception E end
module A2 = struct exception E = Stdlib.Not_found end
module R1 = Outer (A1)
module R2 = Outer (A2)
let n = String.length
  (try raise R2.M0.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime prints **167**. Generation omits P's consumer, and fresh checking accepts
with zero evaluator obligations. Swapping P/O prints **13**, but generation
claims P and checking accepts. The base correctly accepts both reports.

The retained trace makes the cause explicit. In
`lib/virtual_hosts.py:799–818`, `resolve_functor_parameter` supplements the exact
application rows with every application whose callee path prefixes the static
source path. Resolving X under R2 produces `application_rows = [M0, R1, R2]`.
The first matching outer functor at `:819–854` returns **A1 from R1**. The active
instance still identifies R2. The source-path prefix does not identify a captured
application environment.

The paired failure occurs at nested depths **1, 2, 3, and 5**, both when A1 is
fresh/A2 is Stdlib and when those roles are reversed: **16 wrong cases**. Eight
are new regressions; eight were already wrong at the base. The corresponding
R1 controls pass. Selecting the first application is observably wrong even when
one of those controls happens to agree with it.

## P1 — enclosing body environments and allocation owners still collapse

An outer body declaration must be captured before entering an inner functor:

```ocaml
module Outer (X : sig exception E end) = struct
  module X = struct exception E = Stdlib.Not_found end
  module Inner () = struct module N = X end
  module M = Inner ()
end
module Arg = struct exception E end
module R = Outer (Arg)
let n = String.length
  (try raise R.M.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime prints **167**; generation omits P's consumer and checking accepts.
The swapped pair also fails. Using a distinct named inner parameter Y gives
the same pair, for **four new regressions**. The trace returns Arg from the
outer parameter list, then reports `local_declaration_shadow = false` at
`:909–914`: membership in the inner allocation does not account for the
captured outer body declaration. The corresponding include and body-open
controls in this matrix pass.

Conversely, an enclosing body open must not override a newly bound inner
parameter:

```ocaml
module Q = struct
  module X = struct exception E = Stdlib.Not_found end
end
module Outer () = struct
  open Q
  module Inner (X : sig exception E end) = struct module N = X end
  module Fresh = struct exception E end
  module M = Inner (Fresh)
end
module R = Outer ()
let n = String.length
  (try raise R.M.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime prints **13**; generation claims P and checking accepts. The trace first
finds the correct Fresh argument, then sets `local_open_shadow = true` and
selects Q.X. `:915–925` admits an open owned by any enclosing module context,
including the outer context before the inner parameter binder. Alias/include,
unit/named outer parameter, and both polarities give **eight wrong cases**;
the four alias cases are new regressions.

An outer allocation also remains generative when its exception is shared by
inner applications:

```ocaml
module Outer () = struct
  module Base = struct exception E end
  module Inner () = struct
    module F0 () = struct module N = Base end
    module M0 = F0 ()
  end
  module A = Inner ()
  module B = Inner ()
end
module R = Outer ()
module S = Outer ()
let n = String.length
  (try raise R.A.M0.N.E with S.B.M0.N.E -> P | _ -> O)
```

Runtime prints **13**; generation claims P and checking accepts. Traces from
both sides resolve Base to the identical uninstantiated `Outer.Base` symbol,
although their inherited instances retain distinct R and S tokens. The
allocation-membership checks at `:890–897` and `:995–999` remove an inapplicable
inner allocation without restoring the actual enclosing owner. Alias chains at
depths **1, 2, and 4**, in both polarities, give **six existing failures**. Their
same-outer-instance controls correctly match, and the tested include variants
retain the correct outer identity.

| Additional runtime family | Wrong accepted | New regressions |
| --- | ---: | ---: |
| Multiple outer applications and captured X | 16 | 8 |
| Outer body X captured through an inner alias | 4 | 4 |
| Outer body open versus inner parameter | 8 | 4 |
| Outer-local allocation through nested aliases | 6 | 0 |
| **Total** | **34** | **16** |

All **84/84** additional sources run successfully; all **84/84** generated
reports pass fresh full checking. All 34 wrong results carry **zero** evaluator
obligations. The remaining 50 variants have correct polarity. They include
unit, anonymous, repeated-name, and distinct-name inner parameter slots. An
immutable archive of the base independently reproduced the regression counts;
the archive contains the base helper, library, and Makefile, with no build.

## P2 — wire repair rejects scalar constants and misses erased variants

Each of these otherwise unused prefixes, followed by `let n = String.length P`,
is valid OCaml and runs with output **167**:

```ocaml
let unused = string_of_int 1
(* separate controls: *)
let unused = abs (-1)
let unused = Char.code 'x'
let unused = string_of_float 1.25
let unused = Int32.to_string 1l
let unused = Int64.to_string 1L
let unused = Nativeint.to_string 1n
```

All seven reports have correct P consumer facts and zero obligations. All pass
fresh checking at the base. All newly refuse before replay with
`inventory rows row 185 ast node constant detail fields`.

`lib/checker.py:283–295` adds **every** constant call argument to
`source_constant_ids`. `:534–538` then requires its detail to contain exactly
`value_bytes` and `string_delimiter`. The helper deliberately emits other
constant variants with empty detail. A call argument's generic `constant` kind
does not prove that it is a string. The adjacent positive
`let number = 1; let unused = string_of_int number` passes, as does an ordinary
string argument.

The same change newly refuses these nine retained previously accepted checks:

- slice25 flow: `payload-computed-shadow`, `local-empty-env`,
  `sub-local-invalid-argument`, `sub-stdlib-caught`;
- slice25 substring: `sub-empty-pattern-positive`, `sub-real-pattern-positive`;
- slice26 flow: `bytes-sub-empty-pattern`, `bytes-sub-real-pattern`,
  `string-shadow-payload`.

Their runtime, source, consumer, and obligation facts remain retained; the
status changes are structural refusals, not repairs to their semantics.

The original ordinary-string attack is still open:

```ocaml
module A = struct end
let other = "ordinary text"
let n = String.length (let open A in P)
```

Erase both detail fields from the AST constant for `other`. It is neither an
AdaBasic candidate nor a direct call argument, so the new join still omits it.
Both bundled and unbundled public entries cross the early boundary. The exact
retained slice35 ordinary-string attack also still crosses it. The new focused
test uses a direct `String.length "ordinary"` argument and therefore does not
cover the rejected case it purports to repair.

Erase the entire detail object from the expression-open node in the same source.
The candidate now admits it via the generic empty-expression case at `:481–484`.
This is a regression: the base refuses it before access. Both real no-bundle
attacks attempt `git -C <slice36-wire-repo> ls-tree -rz --name-only <pin>` and hit
the audit hook's `PermissionError: Git denied`. Full bundled checks later refuse
the AST mismatch after one compiler-libs replay. Later refusal does not satisfy
the required early boundary.

The opposite valid controls are now repaired: unused constraint, record,
record-field, for-loop, while-loop, and polymorphic-variant expressions all
accept. The retained directly constrained consumer also regains its explicit
unsupported-result obligation. The coercion control still refuses an AST-span
check at both revisions and is not counted as a regression.

Structure paths are repaired. `"Bogus"` and `"Stdlib"`, as well as empty and
non-string paths, now refuse early in all three binding projections. The
retained slice35 matrix improves to **38/40** guarded early refusals; only
ordinary-string erasure crosses. Required structure null remains valid.

## P2 — malformed call collections now escape as TypeError

Starting from a valid generated report, independently replace either field:

```text
inventory.calls
inventory.calls[0].argument_nodes
```

with JSON **null**, **0**, or **false**, then recompute the digest. All **six**
mutations newly raise `TypeError: '<NoneType|int|bool>' object is not iterable`
from the added loops at `lib/checker.py:288` and `:291`. The base returns a
structured shape refusal for every case. This holds with a bundle, without a
bundle, under nine external-operation guards, and in real audit-hook checks.
No external access occurs in these TypeError cases, but the checker has lost
its total malformed-input refusal behavior. String and object values still
reach the proper shape validator and refuse. Validate collection types before
traversal; missing or malformed evidence must never be treated as an empty list.

## Preserved controls and acceptance boundary

- All 10 retained slice35 survivors and all 88 retained adjacent variants now
  have correct polarity and accepted fresh reports. This includes all 42 prior
  wrong variants and all 28 prior regressions. All retained slice34 flow
  variants and its shared-alias regression pair also pass.
- Valid or-pattern controls remain accepted, including the original rejected
  source, multi-binding/reordered arms, nested patterns, and two additional
  paired-binding forms. All **35** retained full binding attacks still refuse.
  Coherent producer mutations, projection changes, forged duplicates, cross-file
  swaps, borrowed metadata, and all 12 module-expression forgeries remain refused.
- The 18 retained omission/retagging/missing-metadata entries retain zero-call
  early refusal. Metadata mismatch and the 12 additional projection mutations
  retain refusal before extract, attach, graph validation, or virtual-host proof.
- Retained early-boundary matrices: slice28 **682/682**, slice29 **150/152**,
  slice30 **490/490**, slice31 **734/742**, slice32 **2,806/2,822**, and slice33
  **108/110**. Each decrease from slice35 is the erased expression-open detail.
  Other remaining crossings include valid nullable/string alternatives;
  aggregate crossing counts alone are not findings.
- The retained source-cache sequence A → different B at the same repo/pin/path
  → A accepts with AST and AdaBasic process counts **1 → 1 → 0**. A real
  zero-second parser timeout retries successfully with two processes. Mutating
  the returned result does not poison the cache. Valid → forged parser evidence
  → identical valid remains accept → refuse → accept.
- Both A4G controls still refuse `missing independent replay`. Cold generation
  and fresh checking from a frozen bundle pass under real Git/source-read
  denial. The guards, altered-bundle refusal, and repo/pin mismatch protections
  remain intact. This is bounded synthetic evidence only.
- Quoted/nested comments, octal, Unicode, decimal/continued/empty bytes, exact
  assembly, wrappers, constructors, and signatures retain their existing facts.
  The nine scalar-argument validation regressions are listed explicitly above.
- The legacy AdaBasic positive passes and the incomplete negative refuses.
  The exact locked fixture still refuses at line 2 with
  `ABAS-E2101: TARGET requires a dotted target name`. Locked-surface support
  remains unestablished. Authority still requires ordinary `VALIDATOR Claim`,
  explicit `SPENDING CONTEXT Ctx`, and general typed `DIM` initialization.

The old focused test `test_opened_nested_module_shadows_functor_parameter` is
unchanged. Its source refers to unexported `M.X.E`; the independently retained
valid runtime controls are the semantic evidence, not that test's passing result.

All eight obligations remain open: (1) virtual-host reconstruction/provenance/
independent parser rerun; (2) complete AST evaluation and builder/assembly/
generated/transformed reconstruction; (3) semantic case/group/binding resolution;
(4) complete source/consumer ownership and behavior; (5) source-derived replacement
for limited legacy replay; (6) production reads-denied/no-oracle coverage;
(7) source/signature proof and complete typed dependencies; (8) bounded mutation
and full-candidate acceptance/integration gates.

## Smallest next package — slice 37

Preserve this immutable candidate. Freeze one isolated lane worktree and exact
ACL for a bounded repair with two separately testable parts:

1. **Application environments and allocation owners.** Replace the source-path
   search over unrelated applications with an explicit link to the actual
   application and its captured lexical environment. Preserve resolved outer
   body declarations and opens at functor definition time; bind new inner
   parameters after that environment. Resolve aliases and includes through one
   lexical lookup order. Attach each generative declaration to its actual owner
   allocation while preserving shared identities within that owner. Do not pick
   an application or infer allocation ownership from matching source spelling.
2. **Complete wire variants before traversal.** Validate call collections and
   argument-node collections before iterating. Distinguish string, integer,
   character, float, and other constant variants; require each variant's own
   complete fields. Distinguish expression opens from legal generic expressions
   so erasure cannot turn one into the other. Any necessary helper wire/schema
   edits and tracked helper rebuild must be named in the controller's next ACL
   and bounded command authority. A broad empty-detail exception or treating
   every call constant as a string repeats the verified failures.

Add paired producer/fresh-check/runtime regressions for all 34 wrong cases,
including both parameter orders and multiple applications. Retain all 84 new
runtime variants, all 88 repaired variants, all 10 previous survivors, the seven
scalar positives, nine affected retained controls, and six malformed shapes.
Require erased ordinary strings and open details to refuse before all nine
guards in both entries, with real no-bundle Git-denial probes. Preserve structure
null/path rules, valid generic expressions, or-pattern canonicalization,
provenance-before-proof, and the cache/no-oracle controls.

Run the 86 focused tests plus the new tests and the smallest retained bounded
collectors. Freeze the resulting commit for fresh independent Astra review.
Do not widen discovery or run Dune, full repository, production mutation,
corpus, integration, or other heavy gates. No heavy lease, integration,
cherry-pick, API change, locked-source change, or push is authorized here.

## Commands, artifacts, and preservation

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice36-astra-review-mp9ghf0i/`.
It contains copied retained collectors retargeted to this candidate, all new
collectors, runtime sources, complete wrong reports, raw output, structured
results, the immutable-base archive, four resolver traces, preflight, preservation
checks, and artifact hashes. Every probe helper invocation is checked against
the retained executable path and hash; audit hooks prohibit implicit builds.

The final focused wrapper ran **80 slice28–slice36 tests plus 6 virtual-host
tests**, in **3.061 seconds**, with **158** helper calls and **zero builds**.
The eight new slice36 tests are included. No full discovery ran.

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice36-astra-review-mp9ghf0i
# Working directory: immutable slice36 candidate.
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 3200 python3 -B "$EVIDENCE/all_retained.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice32_boundary_extra.py"
timeout --kill-after=5s 910 python3 -B "$EVIDENCE/run_new36.py"
timeout --kill-after=5s 450 python3 -B "$EVIDENCE/run_base36.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice36_trace.py"
git diff --check 204dd4ca9fdc5cb4e181003b03ca577ba1ae9494..59fcc649287633125bea77f96dd35ef25905ca84
```

Final commands exited **0**; collector exit success does not mean acceptance.
The retained runner has ten sequential children bounded at 60–900 seconds, with
its nested collectors bounded at 30–240 seconds. New collectors run sequentially:
slice35 flow/wire/valid at 240/120/120 seconds, then slice36 flow/wire/valid at
240/90/90 seconds. Their actual elapsed times were
11.810/3.405/1.950/14.476/3.549/2.366 seconds. The base runner replays the three
slice36 collectors with 240/90/90-second bounds; elapsed times were
16.597/4.882/3.135 seconds. OCaml runtime commands have ten-second limits. No
child timed out.

Two setup failures are preserved and excluded from semantic results. The first
focused run used the controller cwd, so the helper-path audit rejected relative
`bin/ast_inventory.exe` invocations (34 failures, no builds). Running the exact
wrapper from the candidate cwd gave 86/86. The first retained
`slice32_boundary_extra.py` child ran before its synthetic Git repository was
initialized and exited 1. The later retained collector created the repository;
the exact child then reran with exit 0. The enclosing retained runner does not
propagate child failures, so its child ledger was checked explicitly.

The writer's earlier 300-second repository-wide discovery timeout remains
**inconclusive**. It was not repeated or widened. `make test` was not run: its
recipe rebuilds the tracked helper and runs full discovery. No Dune, helper
rebuild, full lane gate, production census/mutation/corpus gate, integration, or
heavy gate ran. No performance claim is made.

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
| `focused-immutable.out` | `7cf7812b3edd81af15cf7cb502edd30728e04ea74e519ba9018bc2b67e306119` |
| `slice35_flow.out` | `f0bb51f5abe33aa99efb25e3352be2c81f4d8d0a1902381c5d339ccbd844555c` |
| `slice36_flow.out` | `19b3ff6b95a36cee2f55fe635a20a29c3563b634fffa90c1b9a38761c622ea15` |
| `slice36_wire.out` | `daf45e70b3344eba17b15f0ba8819b0e85ef27354e63f84d4e13f0f65ccc5dc2` |
| `slice36_valid.out` | `565b13696390ac4b7a87091bd90a7c0efa9c46457ff7451cbfa14feddcf73a11` |
| `slice36-base-comparison.json` | `410b50ac20cb7062b4c22b7d2c46595a96c2affdd449b8db933747415927fc1e` |

All **272 tracked candidate files** retain their preflight hashes. Candidate
HEAD and git-clean status are unchanged. The helper artifacts and AdaBasic
executable are unchanged. No candidate source, test, bytecode, or tracked
artifact was edited.

Only this report is committed with `git commit --only`. Controller dirt and the
two untracked corpus goal/plan files are preserved. The protected migration
ledger was neither changed nor staged; its before/after SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push or deployment was made.
