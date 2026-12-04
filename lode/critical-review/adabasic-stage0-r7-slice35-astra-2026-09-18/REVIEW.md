# AdaBasic Stage 0 R7 slice 35 — independent Astra review

**REJECT integration and cherry-pick.** All **166/166 focused tests** pass.
The patch repairs **34 of the 44** previously accepted wrong consumer cases,
but **10 remain**. An additional 88 valid OCaml variants expose **42 accepted
wrong results**, including **28 new regressions** against the immutable base.
Required wire evidence still reaches Git, and six valid-source controls newly
fail structural validation. Or-pattern canonicalization is repaired. Obligations
1–8 remain open. This is neither full-report nor Stage 0 acceptance; no
integration order is approved.

Candidate: `204dd4ca9fdc5cb4e181003b03ca577ba1ae9494`, branch
`family/adabasic-stage0-r7-slice35-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice35-luna`.
Base: `4a8cea34eba6ac4f2ca54d58c60ed28cbae077d5`.
Reviewed commits, in order: `4f61b99`, `337e24d`, `e6dfa0c`, `9990450`,
`74b67c8`, `bd81fff`, `204dd4c`. The range changes only
`fixtures/test_slice35.py`, `lib/checker.py`, `lib/inventory.py`, and
`lib/virtual_hosts.py`. Controller preflight HEAD:
`66c656e061458b31c74876bed49c2140a2c35fa4`.

Authority consulted: supplied and on-disk agent instructions, locked
five-language goal and Stage 0 work orders, Phase 8 locked AdaBasic source and
checked meaning, live state/gaps/roadmap context, and the complete slice34
rejection with retained controls. No applicable `CONTEXT.md` was found. This
review changes no locked source, physical-source acceptance, or migration
disposition.

Below **P** denotes the retained accepted **167-byte** legacy AdaBasic literal;
**O** denotes `"ordinary text"` (**13 bytes**). Complete runnable sources and
selected complete reports are retained. OCaml **5.3.0** supplies independent
runtime results. Full fresh checks clear both caches, JSON-round-trip reports,
and recompute their digest. Except for labelled hostile-producer controls,
reports come from the unchanged producer, without repaired facts. Synthetic
bundles contain 186 paths, normally one nonempty OCaml source and 185 empty
paths. These are bounded controls, not production census evidence.

## P1 — shared allocation and captured parameters remain wrong

The exact slice34 shared outer include still fails at depths **1, 2, 3, and 5**:

```ocaml
module Base = struct exception E end
module Make () = struct
  module N0 = struct module N = struct include Base end end
end
module A = Make ()
module B = Make ()
let n = String.length (try raise A.N0.N.E with B.N0.N.E -> P | _ -> O)
```

Runtime prints **167** because both exports share Base.E. Generation omits P's
consumer, and fresh checking accepts with zero evaluator obligations. Swapping
P/O prints **13**, but generation claims P and checking accepts. These are eight
of the ten surviving slice34 failures.

The retained nested capture accounts for the other two:

```ocaml
module X = struct exception E = Stdlib.Not_found end
module Outer (X : sig exception E end) = struct
  module Inner () = struct include X end
  module N = Inner ()
end
module Arg = struct exception E end
module M = Outer (Arg)
let n = String.length (try raise M.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime prints **13**; generation claims P. The swapped source prints **167**
and loses P's consumer. Both fresh checks accept without obligations.

Return-value traces on the unchanged implementation verify the causes:

- `resolve_module_reference` stamps the parent instance onto the selected
  non-alias declaration (`lib/virtual_hosts.py:935–942`), even when that
  declaration is outer Base. `module_export_sources` clears the separate
  `export_instance` (`:974–982`), but its target already contains A's or B's
  instance. The retained traces show two instantiated identities for one Base.
- `resolve_functor_parameter` searches the current application and returns
  `None` when that functor does not declare X (`:780–819`). It does not search
  the captured outer parameter environment. The trace resolves the include's X
  to the unrelated top-level X. Passing an outer instance while resolving an
  explicit argument does not repair captured names absent from the inner
  parameter list.

An adjacent shared-alias control also fails when an inaccessible declaration
has the same name:

```ocaml
module Base = struct exception E end
module Make () = struct
  module Hidden = struct module Base = struct exception E end end
  module N = Base
end
module A = Make ()
module B = Make ()
let n = String.length (try raise A.N.E with B.N.E -> P | _ -> O)
```

Runtime prints **167**, but P loses its consumer. `_local_alias` scans every
module row for the name Base (`:668–678`), without lexical visibility. Its trace
returns true because of Hidden.Base, suppressing removal of an incorrect
instance from the actual outer Base target (`:917–932`). The swapped pair,
an inaccessible nested-functor declaration, and include variants reproduce the
error. No spelling-based locality test can replace resolved declaration identity.

## P1 — the new alias shortcut and open precedence introduce regressions

This valid direct body shadow now selects the functor argument instead:

```ocaml
module Make (X : sig exception E end) = struct
  module X = struct exception E end
  module N = X
end
module Arg = struct exception E = Stdlib.Not_found end
module M = Make (Arg)
let n = String.length (try raise M.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime prints **13**; the candidate claims P and accepts. Swapping the branches
reverses the same error. Both sources have correct accepted reports at the base.
The new alias branch calls `resolve_functor_parameter` directly, then uses
`parameter_target or resolve_module_reference(...)` (`:913–921`). The returned
argument bypasses the lexical shadow checks in the general resolver. Traces
show N resolving to Arg even though `_local_alias` also identifies a local X.

Conversely, an open outside the functor now incorrectly overrides its parameter:

```ocaml
module Q = struct module X = struct exception E = Stdlib.Not_found end end
open Q
module Make (X : sig exception E end) = struct
  module N = struct include X end
end
module Arg = struct exception E end
module M = Make (Arg)
let n = String.length (try raise M.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime prints **13**; the candidate claims P and accepts. The new
`open_shadow` condition treats any visible open exporting X as a shadow
(`:865–870`), including an open in the enclosing scope before the parameter.
The trace finds the correct argument, discards it, then chooses Q.X.

The additional matrix contains **88 valid, runnable variants**. All full checks
accept, all have zero evaluator obligations, and **42** have wrong polarity:

| Adjacent family | Wrong accepted variants |
| --- | ---: |
| Body X shadows parameter, then alias N = X; depths 0, 1, 2, 4, 7 | 10 |
| Body open exports X, then alias N = X; the same depths | 10 |
| Outer open exports X, then parameter included through N; the same depths | 10 |
| Captured outer parameter through inner alias, with unit or distinct named inner parameter | 4 |
| Inaccessible same-name declaration with alias/include; two enclosing forms | 8 |

Immutable-base generation and fresh checking prove **28** of those failures are
new regressions: all ten direct-shadow aliases, all ten outer-open includes,
and eight nested body-open aliases. The remaining fourteen were already wrong.
Generative allocation chains of depths 1–3 and their same-instance controls,
inner parameter shadowing, and the other 46 variants retain correct polarity.

The new test `test_opened_nested_module_shadows_functor_parameter` does not
validate OCaml behavior: its exact source raises `M.X.E`, although `include X`
exports E and no module X. Independent execution exits **2**, `Unbound module
"M.X"`. The test passing is not evidence for that source's semantic correctness.

## P2 — incomplete wire variants still reach Git and reject valid source

All **110/110** retained slice33 public-entry boundary cases now refuse early.
This includes erasing the candidate string detail, erasing expression-open
detail, and removing structure paths. The three empty-structure-path controls
also now refuse before Git.

The adjacent failures remain:

1. Erase both fields from the AST constant for an ordinary string in a report
   that also contains P. The report's candidate-derived `source_constant_ids`
   omits that constant (`lib/checker.py:278–282`), so its empty detail passes
   `:519–523`. Full bundled checking later refuses after one AST replay; both
   guarded public entries cross the early boundary.
2. Replace a structure's required null path with `"Bogus"` or `"Stdlib"` in
   each of the three binding projections. `:685–688` admits any nonempty string
   for structures. All six pass the early boundary and later fail provenance.

All seven real no-bundle checks attempt:

```text
git -C <slice35-wire-repo> ls-tree -rz --name-only <pin>
```

The audit hook raises `PermissionError: Git denied`, instead of receiving an
early refusal. The additional matrix contains 40 guarded public-entry calls:
**26 early refusals, 14 boundary crossings**. Every early refusal has zero
calls to authentication, freezing, `_raw`, compiler-libs replay, extraction,
virtual-host attachment, program-graph validation, virtual-host verification,
and `subprocess.run`. Empty/non-string structure paths and candidate-string
erasure retain zero-call refusal. Structure null is a valid positive value.

The expression-open repair is also too broad. The helper emits generic
`expression` with empty detail for many legitimate variants
(`bin/ast_inventory.ml:15–23, 100`). Rejecting every such node
(`lib/checker.py:467–470`) newly refuses these six no-obligation positive controls:

```ocaml
let unused = (1 : int)
(* or an unused record, record field, for loop, while loop, or polymorphic variant *)
let n = String.length P
```

Every source runs and prints **167**, has the correct P consumer, and passes full
checking at the immutable base. Every candidate report refuses
`inventory rows row 185 ast node expression detail fields` before AST replay.
A separate directly constrained consumer is also newly refused; its base report
carried an explicit unsupported-result obligation. The object/coercion probe
already failed an AST-span check at the base and is excluded from regression
counts. Complete typed variants are necessary; another generic-kind exception
or blanket rejection will repeat this problem.

## Repairs and preserved controls

- The retained 44 silent wrong cases are fully replayed: 32/42 in the slice34
  matrix are repaired, and the retained shared-alias pair from slice32 is
  repaired. The ten survivors are listed above. Named parameter positions,
  unit/anonymous slots, repeated-name shadowing, nested-signature slots,
  direct include shadowing, and the three-parameter nested alias controls pass.
  The original slice33 nested-signature pair now has correct polarity without
  its former unsupported-handler obligation.
- The exact rejected or-pattern, three other retained or-pattern controls, and
  three added multi-binding/nested/reordered-arm variants now accept. Binding
  projections canonicalize repeated symbol identities. All **35** retained
  full binding attacks still refuse, including coherent producer changes,
  independent projection mutations, and forged duplicates. Cross-file swaps,
  borrowed metadata, and all 12 retained module-expression forgeries refuse.
- All 18 retained omission/retagging/missing-metadata checks refuse with zero
  calls to the nine guards. The three retained metadata-mismatch controls and
  twelve additional projection mutations stop before all four proof operations.
  Canonicalization has not removed complete projection authentication.
- The retained slice25–slice31 flow facts, runtime results, obligations, and
  check statuses are unchanged. These include quoted/nested comments, octal,
  Unicode, decimal/continued/empty bytes, exact assembly, String.sub/Bytes.sub,
  wrapper/assertion, constructor, and signature controls. The six slice33
  quoted-comment variants and the nested/non-ASCII-delimiter controls preserve
  their source constants and consumer evidence.
- Retained boundary matrices: slice28 **682/682**, slice29 **150/152**, slice30
  **490/490**, slice31 **736/742**, and slice32 **2,808/2,822** early refusals.
  Remaining crossings include legitimate nullable/string alternatives; counts
  alone are not findings. Both resolution-gap omissions and missing-callee/
  unknown-argument controls retain zero-call refusal.
- Cache controls pass. Source A → different B at the same repo/pin/path → A
  accepts with AST and AdaBasic process counts **1 → 1 → 0**. A real zero-second
  parser timeout followed by retry gives timeout then acceptance with two
  processes; returned-result mutation cannot poison the cache. Valid → forged
  parser evidence → identical valid remains accept → refuse → accept.
- Both A4G controls still refuse `missing independent replay`. Cold generation
  and checking from a frozen bundle succeed while real audit hooks deny Git
  and source-repository reads. Explicit forbidden operations confirm the
  guards. Altered bundle contents and repo/pin mismatches refuse. These bounded
  synthetic checks do not qualify production reads-denied/no-oracle coverage.
- The legacy positive passes and incomplete negative refuses. The exact locked
  AdaBasic fixture still refuses at line 2 with `ABAS-E2101: TARGET requires a
  dotted target name`. Locked-surface support remains unestablished. Authority
  remains ordinary `VALIDATOR Claim`, explicit `SPENDING CONTEXT Ctx`, and
  general typed `DIM ClaimDatum AS VestingDatum = Ctx.Datum`, without name rules.

All eight obligations remain open: (1) virtual-host reconstruction/provenance/
independent parser rerun; (2) complete AST evaluation and exact builder/assembly/
generated/transformed reconstruction; (3) semantic case/group/binding resolution;
(4) complete source/consumer ownership and behavior; (5) source-derived replacement
for limited legacy replay; (6) production reads-denied/no-oracle coverage;
(7) source/signature proof and complete typed dependencies; (8) bounded mutation
and full-candidate acceptance/integration gates.

The smallest next slice must fix the verified allocation and environment
failures together: use the resolved declaration's allocation, preserve captured
parameter environments, and apply one lexical lookup order to aliases, includes,
and opens. Do not infer locality from a matching name or let a parameter shortcut
bypass body declarations. Add paired producer/fresh-check regressions for every
survivor and new failure, with valid OCaml runtime controls. Complete the wire
variant tags/required fields, including ordinary strings and legitimate generic
expressions; structures must require a null path before external access. Keep
the successful binding canonicalization and provenance-before-proof checks.
Obtain a fresh immutable Astra review before integration or broader gates.

## Commands, evidence, and cleanliness

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice35-astra-review-bn1xxjf5/`.
It contains retained and new collectors, complete runnable sources, full failing
reports, raw outputs, structured results, immutable-base comparisons, five
resolver traces, process audits, preflight, and artifact hashes.

The immutable wrapper ran **160 slice16–slice35 tests plus 6 virtual-host tests**
in **6.111 seconds**, with **277** helper invocations and **zero builds**. Audit
hooks reject build tools and verify the helper's path and hash on every
invocation. Probe collectors enforce the same prohibition. `make test` was not
run because it rebuilds the tracked helper and performs full discovery.

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice35-astra-review-bn1xxjf5
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 3200 python3 -B "$EVIDENCE/all_retained.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice32_boundary_extra.py"
timeout --kill-after=5s 510 python3 -B "$EVIDENCE/run_new.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice35_trace.py"
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/base-control/slice35_valid.py"
timeout --kill-after=5s 240 python3 -B "$EVIDENCE/base-control/slice35_flow.py"
git diff --check 4a8cea3..204dd4c
```

Final collector runs and `git diff --check` exited **0**; collection success is
not acceptance. The retained runner has ten sequential children with explicit
60–900-second limits; its nested runners bound each collector to 30–240 seconds.
The new runner has three sequential children, bounded at 240/120/120 seconds.
OCaml runtime probes have ten-second limits. No child reached its timeout.

Two evidence-setup failures were preserved and corrected. The first retained
`slice32_boundary_extra.py` child exited 1 because its synthetic `boundary-repo`
was not yet created; the later runner created it and the exact child reran with
exit 0. The initial base archive omitted Makefile, causing generation exceptions;
the archive was completed from `4a8cea3`, and both base collectors then completed
without exceptions. Neither failed setup is counted as semantic evidence.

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
| `focused-immutable.out` | `ac71c621f84d39ce5fafba4731d16a74901067daa9ba45397d9dd010c9ab1c24` |
| `slice34_flow.out` | `09b2c81a09e60ecde619571e31273919b159d84904791f68a03ddb97fc9a6665` |
| `slice35_flow.out` | `88c9e67d655a888c483636e719948a4af8fd3b45f45ba35db6311b899f6080bc` |
| `slice35_wire.out` | `772b4575e57dc17df0533462eb3a6641524923461421c5f0552eff9f6dd09418` |
| `slice35_valid.out` | `01c2ec7e0e76a885f5509e28db65011b28370d29c77d4511a5897e38eda6db3d` |
| `slice33_provenance.out` | `a4d82b3a2991e64848d79d590880d036c0756e9ac194a6f4b26828b70ac52fd1` |

The candidate is git-clean at its original HEAD. No candidate source, test,
bytecode, or tracked artifact changed. No helper rebuild, Dune, heavyweight
build, full discovery, production mutation gate, corpus gate, production census,
integration, or full gate ran. No performance claim is made.

Only this report is committed with `git commit --only`. Existing controller dirt
and both untracked corpus goal/plan files are preserved. The protected migration
ledger was neither changed nor staged; its before/after SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push or deployment was made.
