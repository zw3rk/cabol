# AdaBasic Stage 0 R7 slice 34 — independent Astra review

**REJECT integration and cherry-pick.** All **151/151 slice16–slice34 tests** and
**6/6 virtual-host tests** pass. The exact slice33 flow examples are repaired,
but adjacent allocation and parameter cases still produce accepted wrong consumer
proofs. A previously passing shared-alias pair regresses. Required AST variants
still reach Git, and complete binding authentication now rejects a valid
or-pattern declaration. Obligations 1–8 remain open. This is neither full-report
nor Stage 0 acceptance; no integration order is approved.

Candidate: `4a8cea34eba6ac4f2ca54d58c60ed28cbae077d5`, branch
`family/adabasic-stage0-r7-slice34-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice34-luna`.
Base: `1ed9ad53e844f31f0248a66ccac4354401a7aacd`.
Reviewed commits: `d30c8d8`, `d7baf07`, `b1a549c`, `4a8cea3`.
The range changes only `fixtures/test_slice34.py`, `lib/checker.py`,
`lib/evaluator.py`, `lib/inventory.py`, `lib/replay_primitives.py`, and
`lib/virtual_hosts.py`. Controller preflight HEAD:
`ba5e228493d84095c7b16c2177a62d339dc3ff40`.

Authority consulted: supplied and on-disk agent instructions, the locked
five-language goal and Stage 0 work orders, Phase 8 locked AdaBasic source and
checked meaning, live state/gaps/roadmap context, and the complete slice33
rejection with retained controls. No applicable `CONTEXT.md` was found. No
locked source, physical-source acceptance, or migration disposition is changed.

Below **P** denotes the retained accepted **167-byte** legacy AdaBasic source
literal; **O** denotes `"ordinary text"` (**13 bytes**). Evidence includes complete
runnable sources. OCaml **5.3.0** supplies the independent runtime result. Fresh
checks clear both caches, independently JSON-round-trip reports, and recompute
the report digest. Except for labelled hostile-producer experiments, reports
come from the unchanged producer without repaired facts. Synthetic bundles have
186 paths, normally one nonempty OCaml source and 185 empty paths. These are
bounded controls, not a production census.

## P1 — nested exports still confuse allocation with sharing

The exact slice33 two-level direct nesting, local include, sibling alias, and
same-instance Base controls now have correct polarity. New direct generative
controls at depths **1, 2, 3, and 5** also pass. That repair is incomplete across
aliases and includes.

The retained slice32 shared-alias pair now regresses:

```ocaml
module Base = struct exception E end
module Make () = struct module N = Base end
module A = Make ()
module B = Make ()
let n = String.length (try raise A.N.E with B.N.E -> P | _ -> O)
```

Both aliases refer to the same outer exception. Runtime prints **167**, but the
report omits the P consumer. Swapping P/O prints **13**, but the report claims P.
Both full fresh checks accept with **zero evaluator obligations**. Comparing
`A.N.E` directly with `Base.E` also gives the wrong pair. Retained slice32 reports
show that this shared-alias case passed at the base.

One extra nested structure restores the opposite allocation error:

```ocaml
module Make () = struct
  module Base = struct exception E end
  module N0 = struct module N = Base end
end
module A = Make ()
module B = Make ()
let n = String.length (try raise A.N0.N.E with B.N0.N.E -> P | _ -> O)
```

Runtime prints **13**; the report claims P and passes. The swapped pair prints
**167** and loses the real consumer. A same-instance handler `A.Base.E` is also
misclassified in both directions. Both local alias forms recur with nested structure
depths **1, 2, 3, and 5**. An outer shared Base exposed through a nested include
also acquires false per-instance identity at all four depths. These new nested
alias/include controls account for **24** wrong accepted reports without
obligations.

Two distinct propagation gaps are visible in the implementation:

- `exported_module_rows` returns direct children using only its explicit
  `module_instance` argument (`lib/virtual_hosts.py:975–984`). It does not recover
  an instance carried by `identity`. The alias branch then uses only the row's
  instance or the function's inherited argument (`:881–884`), losing the active
  qualified lookup's instance at the next alias.
- The non-alias branch adopts `instance_of(parent_identity)` before checking
  whether the selected declaration belongs to that allocation (`:888–894`).
  Resolving an outer Base from an instantiated body can therefore attach the
  body's instance to an already shared module. Clearing `export_instance` later
  does not remove an instance already embedded in the resolved target identity.

The new flow matrix contains **82 runnable variants**; **42** produce accepted
wrong polarity with no obligations. Together with the retained shared-alias
regression, that is **44** silent wrong results. This count excludes explicit
obligations, refused reports, and invalid OCaml sources.

## P1 — parameter identity is still positional and lexically incomplete

The exact second-parameter and direct body-shadow cases from slice33 are fixed.
The following valid nested declaration must also shadow the parameter:

```ocaml
module Make (X : sig exception E end) = struct
  module N = struct
    module X = struct exception E end
    include X
  end
end
module Arg = struct exception E = Stdlib.Not_found end
module M = Make (Arg)
let n = String.length
  (try raise M.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime prints **13**; generation claims P and fresh checking accepts. The branch
swap prints **167** and omits P. The shadow test checks only immediate functor
owner paths (`lib/virtual_hosts.py:840–851`), so a deeper declaration is ignored.
A body `open Q` that exports a fresh module X has the same paired failure: the
parameter is selected before open exports are collected (`:857–867`).

Further paired controls all run successfully, pass fresh checking, and have no
obligations:

| Case | Lost distinction |
| --- | --- |
| `Make (X : sig module Y : sig end end) (Z : sig exception E end)` | Metadata treats signature member Y as a parameter. Z indexes a nonexistent third argument and resolution selects an unrelated outer Z. |
| `Make () (Y : sig exception E end)` | The argument list retains the unit slot; the parameter list omits it. Y resolves through the wrong position and falls back to an outer Y. |
| `Make (_ : sig end) (Y : sig exception E end)` | The anonymous parameter slot is likewise omitted. |
| `Make (X : sig exception E end) (X : sig exception E end)` | Both names are retained, but `parameters.index(name)` selects the first argument even though the later parameter shadows it. |
| Three parameters, with the third exported through `module A = Z; module N = struct module K = A end` | The nested alias loses the parameter environment and resolves an outer Z. |
| Parameter captured by a nested functor and exposed by an inner application | The outer argument environment is lost and an unrelated outer X is selected. |

The parameter collector scans each group's entire text with a name/colon regex
(`lib/inventory.py:166–171`, copied independently in the checker), rather than
retaining actual parameter positions and scopes. Runtime resolution uses the
first equal name and a single application identity
(`lib/virtual_hosts.py:761–795`). Authenticating this metadata does not make its
semantic interpretation correct.

The original slice33 nested-signature control still carries a located
`unsupported-try-handler` obligation. Adding an otherwise legal outer Z turns
that uncertainty into the silent wrong pair above. Ordinary named parameters,
the exact inner alias/include cases, a functor alias, and repeated applications
to one shared argument retain correct polarity in the tested controls.

## P2 — required wire variants still cross the external boundary

Missing application `arguments`, missing structure `path`, and null
module-open/module-include paths now refuse before every guarded boundary.
However, erasing both string constant fields, or erasing the path detail of an
expression-open node, still passes structural validation. The helper uses the
same generic kind for other variants that legitimately have empty detail; the
wire format still cannot authenticate which variant is present.

The retained matrices now report:

| Matrix | Public-entry calls | Early refusals | Boundary crossings |
| --- | ---: | ---: | ---: |
| Slice32 AST details, argument edges, and module metadata | 2,822 | 2,794 | 28 |
| Slice33 required application fields and erased variants | 110 | 106 | 4 |

Every early refusal has zero calls to source-bundle authentication, source
freezing, `_raw`, compiler-libs replay, extraction, virtual-host attachment,
program-graph validation, virtual-host verification, and `subprocess.run`.
Some remaining crossings are valid nullable/string alternatives, not malformed
type findings. The erased open/string variants are actual missing evidence.

Real no-bundle checks for both erasures still attempt:

```text
git -C <wire-boundary-repo> ls-tree -rz --name-only <pin>
```

The audit hook raises `PermissionError: Git denied`, instead of receiving an
early refusal. `lib/checker.py:451–453` accepts the erased expression variant;
`:497–503` checks only whether one constant field is present without the other.
Complete typed variants remain necessary.

Also, replacing a structure's required null path with `""` passes the boundary
in each of the three binding projections. All three real no-bundle checks
attempt Git. Full bundled checks eventually refuse after one AST process and
before AdaBasic. Missing the path is repaired; its variant-specific value is
still not validated at the early boundary.

## P2 — duplicate rejection now rejects valid source

This ordinary source runs without warnings and prints **167**:

```ocaml
type choice = A of int | B of int
let f = function A x | B x -> x
let n = String.length P
```

Its authentic report has the correct P consumer and zero evaluator obligations.
Slice34 refuses it after one AST process with:

```text
inventory duplicate binding projection
inventory row src/adabasic/probe.ml duplicate binding projection
report duplicate binding projection
```

Replacing the function with `function A x -> x | B x -> x` passes. Both complete
reports pass on the immutable slice33 base. Three additional valid or-pattern
controls also refuse at slice34.

The helper concatenates names from the two or-pattern arms; the producer emits
those repeated names at the shared pattern location. The new checker derives
the same rows, then rejects any duplicate dictionary unconditionally
(`lib/checker.py:1973–1985`). This should be repaired in the canonical binding
model while preserving rejection of injected duplicate rows. It must not be
handled by removing duplicate authentication.

## Repairs and preserved controls

- All **32 runnable slice33 flow variants** now have either correct polarity or
  the retained explicit nested-signature obligation. The six quoted-comment
  variants preserve their source constants; no authentic P constant disappears.
  Nested comments containing quoted strings and a non-ASCII named delimiter also
  retain correct source and consumer evidence in the direct-source controls.
- All **35** slice33 full binding attacks refuse: eight coherent producer
  mutations, 24 independent field mutations across three projections, and three
  duplicate rows with changed names. Cross-file symbol swaps and metadata
  borrowing refuse. All 12 retained module-expression identity forgeries refuse.
  The 18 omission/retagging/missing-metadata public-entry checks still refuse with
  zero calls to all nine guards.
- All three retained metadata-mismatch checks now make **zero** calls to
  `extract`, `attach_virtual_hosts`, `validate_program_graph`, and
  `verify_virtual_hosts`. Twelve additional independently JSON-separated
  projection mutations likewise stop before those four proof operations.
- Anonymous top-level modules, anonymous local modules, and `Make ((Arg))` now
  pass their complete positive controls. A parenthesized callee remains a
  located unsupported-flow obligation when its exception export must be
  resolved; a separate unaffected direct consumer passes.
- Source-sensitive caching passes: valid source A → different valid source B
  under the same repo/pin/path → identical A all accept, with AST process counts
  **1 → 1 → 0**. The AdaBasic counts are also **1 → 1 → 0**. Real zero-second
  parser timeout followed by retry still gives timeout then acceptance with two
  processes. Returned-result mutation does not poison the cache. Valid → forged
  parser evidence → identical valid remains accept → refuse → accept.
- Retained slice25–slice30 flow facts, runtime results, and obligations are
  unchanged. This includes exact octal, Unicode, named-quoted, continued, empty,
  and decimal byte controls; wrapper/assertion and String.sub/Bytes.sub cases;
  constructor and signature cases; ASCII/non-ASCII assembly; and forged outer
  consumer refusal. Signature proof remains incomplete under obligation 7.
- The 44 valid retained slice31 flow variants retain correct polarity; four
  invalid duplicate-constructor variants are excluded. Of the 34 retained
  slice32 variants, the shared-alias pair is the new silent regression. The
  deeper direct pair is repaired. The first-class-module pair still refuses for
  duplicate AST nodes, and the parenthesized-callee case remains obligated.
- Retained early-refusal matrices: slice28 **682/682**, slice29 **150/152**,
  slice30 **490/490**, slice31 **728/742**. Remaining crossings include valid
  alternatives and the variant gaps described above. Both `resolution_gaps`
  omissions and the missing-callee/unknown-argument-evidence controls retain
  zero-call refusal.
- Both A4G controls still refuse `missing independent replay`. Cold generation
  and checking from a frozen bundle succeed while audit hooks deny Git and
  source-repository reads. Explicit forbidden operations confirm the guards.
  Altered bundle contents and repo/pin mismatches refuse before external work.
  These synthetic controls do not qualify production reads-denied/no-oracle
  coverage.
- The legacy positive passes and incomplete negative refuses. The exact locked
  AdaBasic fixture still refuses at line 2: `ABAS-E2101: TARGET requires a dotted
  target name`. Locked-surface support is not established. The authority remains
  ordinary `VALIDATOR Claim`, explicit `SPENDING CONTEXT Ctx`, and general typed
  `DIM ClaimDatum AS VestingDatum = Ctx.Datum`, without name conventions.

All eight obligations remain open: (1) virtual-host reconstruction/provenance/
independent parser rerun; (2) complete AST evaluation and exact builder/assembly/
generated/transformed reconstruction; (3) semantic case/group/binding resolution;
(4) complete source/consumer ownership and behavior; (5) source-derived replacement
for limited legacy replay; (6) production reads-denied/no-oracle coverage;
(7) source/signature proof and complete typed dependencies; (8) bounded mutation
and full-candidate acceptance/integration gates.

The next bounded package needs stable allocation and lexical parameter
environments through all nested exports, complete typed wire variants before
external access, and canonical or-pattern binding identity. Keep the successful
binding authentication and provenance-before-proof checks. Add paired full
producer/fresh-check regressions for these counterexamples. Obtain a fresh
immutable Astra review before integration or a broad gate.

## Commands, evidence, and cleanliness

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice34-astra-review-jqeq0yha/`.
It contains adapted retained collectors, new collectors, complete runnable
sources, selected full reports, raw output, structured results, process audits,
base comparisons, preflight, and before/after artifact hashes.

The focused wrapper ran **157 tests in 4.276 seconds**, with **264** invocations
of the unchanged tracked helper and **zero builds**. Its audit hook rejects
build tools and verifies helper path/hash on every invocation. `make test` was
not run because it rebuilds the tracked helper and invokes full discovery.
The same build prohibition and helper hash guard apply to the probe collectors.

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice34-astra-review-jqeq0yha
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 700 python3 -B "$EVIDENCE/review_replay.py"
timeout --kill-after=5s 180 python3 -B "$EVIDENCE/slice34_flow.py"
timeout --kill-after=5s 500 python3 -B "$EVIDENCE/retained_replay.py"
timeout --kill-after=5s 600 python3 -B "$EVIDENCE/later_replay.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice32_boundary_extra.py"
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/slice33_provenance.py"
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/slice33_wire.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice33_coverage.py"
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/slice34_extra.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice34_regression.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/base-control/slice34_regression.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice34_wire_extra.py"
git diff --check 1ed9ad5..4a8cea3
```

All completed collectors and `git diff --check` exited **0**; collector success
means collection completed, not acceptance. One retained collector initially
exited **1** because `review_replay.py` ran before the prerequisite synthetic
`boundary-repo` existed. After `retained_replay.py` created that repository, the
exact collector was rerun successfully; both outputs are retained. No child
hit its timeout. OCaml runtime checks have ten-second bounds. The retained
runner has 13 sequential children with 60-second bounds; the later runner has
nine with 30–120-second bounds. The review runner records each child's status
and uses 60–240-second bounds. No heavyweight gate ran concurrently or at all.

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
| `focused-immutable.out` | `6c6041307c4270bf97791c678bbef517a5d44f276e129f957958f4caff4eccda` |
| `slice33_provenance.out` | `a4d82b3a2991e64848d79d590880d036c0756e9ac194a6f4b26828b70ac52fd1` |
| `slice33_wire.out` | `ac8c52754bb6bc8e13d82cb6a950f072d45faaf41c3ec9af87382fdfa8fb1dbd` |
| `slice34_flow.out` | `d99adb45a06ca250ee1d97ae045e529d4c12d5b88fe70516dd0dd2e00745426c` |
| `slice34_extra.out` | `878e45178240ec2c93d4375bfdabb5a053caceef041033adc3db7880f3683281` |
| `slice34_regression.out` | `e09027892976544e58db944c7bbd01c7e161662abc12a43cfbdc605b8e1c64dd` |
| `slice34_wire_extra.out` | `c1eeac0b09e8b020cdf62fb3a004dbd8741414f619a9bc6ece2ac997ea78036d` |

The candidate is git-clean at its original HEAD. No candidate source, test, or
tracked artifact changed. One test-count import omitted `-B` and generated 20
untracked fixture `.pyc` files; only those reviewer-generated files were moved
to the evidence directory, restoring the preflight state. The cleanup manifest
is retained. No helper rebuild, Dune, heavyweight build, full discovery,
production mutation gate, corpus gate, production census, integration, or full
gate ran. No performance claim is made.

Only this report is committed with `git commit --only`. Existing controller dirt
and both untracked corpus goal/plan files are preserved. The protected migration
ledger was neither changed nor staged; its before/after SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push or deployment was made.
