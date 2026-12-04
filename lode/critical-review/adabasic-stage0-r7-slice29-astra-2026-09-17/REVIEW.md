# AdaBasic Stage 0 R7 slice 29 — independent Astra review

**REJECT integration and cherry-pick.** All **111/111 focused tests** pass.
The exact slice28 ancestor-open, expression-open priority, and enclosing-module
counterexamples are repaired. Adjacent runnable cases still produce accepted
false consumer proofs and omit real consumers without an obligation. Recursive
wire validation still admits malformed records past the source boundary and
now throws `TypeError` for some malformed binding kinds. Obligation 1 remains
open; obligations 2–8 remain open. This is neither full-report nor Stage 0
acceptance. No integration order is approved.

Candidate: `25483a0f989b76c981b7c89e5a3c2f7875b85c2c`, branch
`family/adabasic-stage0-r7-slice29-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice29-luna`.
Base: `278b6b4e0c1cd90cb56468c7972a2d6ec31a2ad3`.
Reviewed commits, in order: `acfcc05`, `0a2044f`, `bf0ccc5`, `5cb2d6d`,
`b20716d`, `25483a0`. The range changes only `fixtures/test_slice29.py`,
`lib/checker.py`, and `lib/virtual_hosts.py`. Controller preflight HEAD was
`01a3ea492473e158c21fd47dc09a81073629cfcf`.

Authority read: supplied/on-disk agent instructions, the locked five-language
goal, Stage 0 work orders and baseline-census requirements, the Phase 8 locked
AdaBasic source and checked meaning, and the complete slice28 rejection.
No applicable `CONTEXT.md` was found. This review changes no locked authority,
prior physical-source acceptance, or migration disposition.

In the examples below, **P** is the retained accepted **167-byte** legacy
AdaBasic program and **O** is `"ordinary text"` (**13 bytes**). The retained
scripts and source files contain their complete bytes. Every counterexample
shown below runs successfully on OCaml **5.3.0**. Both caches are cleared before
each full check. Production generation and a fresh `check()` accept every
semantic counterexample, with one compiler-libs process and one AdaBasic
process per check. No consumer claim is repaired into the submitted report.

## P1 — module exports still lack open-occurrence priority

This prints **13**, but its accepted report claims a P consumer at
`String.length`, without a consumer-flow obligation:

```ocaml
module A = struct exception Not_found end
module M = struct
  module A = struct exception Not_found = Stdlib.Not_found end
end
open M
open A
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> O | _ -> P)
```

Swapping P and O prints **167** and loses the consumer without an obligation.
The later `open M` must supply the A used by `open A`. Instead,
`resolve_module_reference` searches opened exports only when there are no
direct declaration candidates (`lib/virtual_hosts.py:711`). The earlier root A
therefore wins over the later open.

The same defect changes an alias's captured declaration identity:

```ocaml
module A = struct exception Not_found end
module X = A
module M = struct
  module A = struct exception Not_found = Stdlib.Not_found end
end
open M
module Y = A
let n = String.length
  (try raise Y.Not_found with X.Not_found -> P | _ -> O)
```

This also prints **13** while claiming P's consumer; the branch swap prints
**167** and omits it. X and Y capture different modules in the real program.

Even without a direct A, multiple opens use the wrong order:

```ocaml
module First = struct
  module A = struct exception Not_found = Stdlib.Not_found end
end
module Second = struct
  module A = struct exception Not_found end
end
open Second
open First
open A
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> O | _ -> P)
```

This prints **13** and invents P's consumer; its branch swap prints **167** and
omits it. The resolver collects exports from both opens but discards each
open's position and owner (`:712–717`), then chooses the module declared latest
in the source (`:725`). The correct winner comes from the last applicable open,
which need not export the latest declared module.

## P1 — expression opens do not contribute module exports

This prints **13**, but the report claims P's consumer with no obligation:

```ocaml
module M = struct module A = struct exception Not_found end end
let n = String.length
  (try (let open M in let open A in raise Not_found)
   with Stdlib.Not_found -> P | _ -> O)
```

The branch swap prints **167** and omits that consumer. The module lookup used
to resolve the second local open ignores the first local open:
`visible_open_targets` admits only `module-open` nodes (`:785–787`), while
expression opens have kind `expression`. The unresolved A disappears from the
exception environment, and unqualified `Not_found` falls through to Stdlib.

A direct A plus `let open M in raise A.Not_found` also has wrong 13/167
polarity when M exports a different A. With no direct A, the tested qualified
expression-open form retains an obligation instead; that particular limitation
is honest. It does not excuse the accepted false proofs above.

Required correction: use one occurrence environment for module and exception
lookup. Preserve lexical depth, declaration/open occurrence order, expression
scope, and captured alias identity. Module exports must participate in the
same ordered lookup as direct declarations. An unresolved relevant open must
not silently prove standard-library identity.

## P2 — malformed binding kinds escape the structured refusal boundary

For either report or inventory calls, replace `binding.kind` with `[]`, `{}`,
`[{}]`, or a nested object, independently JSON-round-trip the report, and
recompute `content_sha256`. `check()` raises:

```text
TypeError: unhashable type: 'list'
TypeError: unhashable type: 'dict'
```

The new validator records the bad string type but continues into set membership
at `lib/checker.py:480–484`. It must stop or branch on a valid scalar type before
that operation. Guards confirm zero source accesses and zero subprocesses for
these exceptions, but an uncaught exception is not a structured refusal.
The exact behavior occurs for genuine unresolved, lexical-declaration, and
qualified-declaration bindings in both projections.

## P2 — the recursive schema and public entry boundary remain incomplete

The new independent schema controls start from an accepted generated report.
Each mutation gets an independent JSON round trip and recomputed digest. Guards
on `checker._raw` and `subprocess.run` count boundary crossings. Removing those
guards and clearing both caches provides the full-check result below. These
controls contain two program instances, so their full checks invoke **one AST
and two AdaBasic processes**.

| Mutation | Guarded boundary result | Full check |
| --- | --- | --- |
| Required unresolved binding `name` or `question` becomes null | One source access | Refuses after 1/2 processes |
| Required declaration `symbol_id`, `name`, `qualified_path`, or `module` becomes null, where present | One source access | Refuses after 1/2 processes |
| Binding becomes `{kind: "external-primitive"}` | One source access | Refuses after 1/2 processes |
| Add an alias field to an unresolved or lexical-declaration binding | One source access | Refuses after 1/2 processes |
| Remove program `consumer_provenance` or virtual-host `consumer` | One source access | Refuses after 1/2 processes |
| Remove the exception AST's entire `detail` map | One source access | Refuses after 1/2 processes |
| Add unknown deeply nested evidence/alias data to exception detail or a location endpoint | One source access | Refuses after 1/2 processes |
| Remove any of `path`, `start_line`, `end_line`, `detail` from a resolution-gap evidence source, in either projection | One source access | **Accepts**, after 1/2 processes |

The shared binding validator still permits null for every scalar other than
`kind` (`:500–503`). Its common allowed-field union is not a closed schema for
each producer variant, and its `external-primitive` branch has no required
fields. Consumer containers remain optional in the shape pass. Exception-name
validation runs only when `detail` is present (`:267–281`). AST detail and
location records have no closed permitted-field sets. Resolution-gap evidence
still calls the source validator without `strict=True` (`:614`, `:748`), so a
nonempty partial map passes. Later replay comparison does not supply an early
wire boundary; the last row also lacks later rejection.

The public no-bundle entry has a separate ordering problem. `check()` freezes
the source repository at `:1662` before `_wire_shape_errors` at `:1674`.
A malformed consumer record therefore attempts `git ls-tree` before reporting
its shape error. In the retained tiny repository, a Git-denial audit hook
observes that exact command and raises `PermissionError: Git denied`.
A separate mocked freeze guard also records one freeze access. Validate the
report shape before source freezing as well as before `_raw` and parser work.

The retained slice28 matrix runs **682 guarded mutations**: 658 structured
early refusals, 16 source-boundary crossings, and eight type exceptions. The
new slice29 matrix runs **151 guarded mutations**: 88 structured early
refusals, 39 source-boundary crossings, and 24 type exceptions. Every early
refusal in both matrices has zero source accesses and zero subprocesses.
These counts describe observations, not distinct bugs. Valid string changes
to an authentic qualified alias remain semantic comparisons. The table above
identifies the unsupported or missing-shape failures.

## Repaired and preserved behavior

- The exact slice27/slice28 top-level ancestor-open pair now has correct
  polarity. Its alias-capture pair is also correct. Expression opens now shadow
  own/enclosing exceptions correctly. Deep enclosing-module opens, top-level
  `open M; open A`, and an expression open after a top-level open all pass their
  retained pairs.
- Retained declaration-over-open, open occurrence order for exception names,
  later nested declarations, sibling isolation, local exception isolation,
  Stdlib distinction, and direct/nested/local module alias cases remain
  correct. New multiple-ancestor and enclosing-open controls also pass. This
  does not cover the competing module-export failures above.
- Empty and partial program/virtual-consumer source maps, unknown consumer
  evidence/alias/alternate/scope fields, empty/malformed whole call bindings,
  unknown nested binding-scope fields, missing scope fields, and null/invalid/
  empty exception names now refuse before source access or subprocesses in
  the tested projections. Nullable module-signature names remain accepted.
- All twelve exact byte-pattern controls (six pairs) for octal, Unicode, named quoted,
  continued, empty, and decimal-byte strings retain their prior results.
  Parenthesized payloads, lazy/comment wrappers, true/false assertions,
  String.sub payloads, and constructor shadows also preserve their results.
  Bytes.sub, unknown constructors, and a raising assertion condition retain
  located obligations. The retained slice25/slice26 semantic observations
  compare equal to the previous review's outputs.
- Ordinary, nested/functor, and nullable-name signatures remain accepted.
  The nested functor still has module-declaration AST nodes with no binding
  rows. That obligation 7 limit remains open.
- Own/enclosing module values and local module-initializer effects retain
  tested obligations. Exact ASCII/non-ASCII assembly spans are preserved.
  A forged discarded outer consumer refuses. Both A4G controls still refuse
  `missing independent replay`.
- A real zero-second parser timeout followed by a 30-second retry gives
  timeout then acceptance, with two processes. Returned-result mutation does
  not poison the cache. Full valid → altered parser → identical valid checking
  remains accept → refuse → accept.
- Cold generation and fresh checking of the tiny repository at
  `6454dda56cab3235b2dc5db52161e83f0bfa95ef` succeed with a supplied frozen bundle
  while audit hooks deny all Git subprocesses and source-repository opens.
  Explicit attempted reads prove both guards active. Generation and checking
  each invoke the AST helper once and AdaBasic twice. An altered frozen bundle
  refuses with zero subprocesses. This does not close production-wide
  reads-denied coverage or the malformed no-bundle ordering finding.
- The legacy positive passes and incomplete negative refuses. The exact
  locked fixture still refuses on line 2 with
  `ABAS-E2101: TARGET requires a dotted target name`. Locked support is not
  established. The authority requires ordinary `VALIDATOR Claim`, explicit
  `SPENDING CONTEXT Ctx`, and general typed
  `DIM ClaimDatum AS VestingDatum = Ctx.Datum`, without hidden name meanings.

## Commands, evidence, and immutability

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice29-astra-review-miakpq_0/`.
It retains source controls, exact scripts, raw output, summaries, subprocess
audit, preflight/worktree/process state, and before/after hashes. Tiny generated
reports use a frozen synthetic bundle with one nonempty source and 185 empty
paths; they are not production census generation.

The following commands ran from the unchanged candidate. Here `EVIDENCE` is
the exact directory above; every command exited **0**:

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice29-astra-review-miakpq_0
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 500 python3 -B "$EVIDENCE/retained_replay.py"
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/slice29_flow.py"
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/slice29_schema.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice29_extra.py"
git diff --check 278b6b4..25483a0
```

The focused command loads `fixtures.test_slice16` through
`fixtures.test_slice29` plus `fixtures.test_virtual_hosts`: **111 tests**, zero
failures/errors, **5.296 seconds**, **174 tracked-helper invocations**, zero
build invocations. The immutable wrapper rejects build tools and checks the
helper path and hash at each invocation. The total is the prior **102** tests
plus **nine** new tests.

`retained_replay.py` runs `slice26_flow`, `slice26_schema`,
`slice26_bytes_signatures`, `slice25_flow`, `slice25_schema`, `slice25_sub`,
`controls`, `slice27_flow`, `slice27_schema`, `boundaries`, `slice28_flow`,
`slice28_schema`, and `slice28_boundaries` sequentially. Every child has a
60-second timeout and 70-second parent bound; runtime OCaml controls have
ten-second bounds. Collector exit 0 means collection completed, not that the
observed candidate passed review.

Four retained slice27 controls use duplicate module names and fail OCaml
validation; they remain excluded from semantic conclusions. Two initial new
deep-enclosing controls incorrectly refer to M while M is being defined and
are also excluded. Their corrected `valid-deep-enclosing-open-export` pair
runs successfully and passes. Every reported P1 case is runnable.

All tracked helper bytes and source remain unchanged before/after review and
equal the slice28 reviewed values. No helper rebuild was needed or performed.

| Artifact | SHA-256 |
| --- | --- |
| `ast_inventory.cmi` | `34a7f94fa461db8767ce37d8780766d55dedc068e3028609d537c7beb1d8996e` |
| `ast_inventory.cmx` | `13de6f310202efd978575d0ef87e05db44999ad005dd07f7a4666855ef7ab77d` |
| `ast_inventory.exe` | `65f2ae8a7768a93115e95a810300c97c69e40b6dc9dc2315405ce6c5d9657897` |
| `ast_inventory.o` | `81598ce2cc2c2d75a49fef6e0d3394d3bf58eb671268bd17e80aff0ed13ebfa4` |
| `ast_inventory.ml` | `b0fd98caa6d4b2909563bac286e7e7a3a201125544225313f55c79dc5bd90123` |
| AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

| Evidence output | SHA-256 |
| --- | --- |
| `focused-immutable.out` | `1d83c21987bbc881c36c82598890c4cd3f1c950ce0dc9046e9dadad10b33009c` |
| `slice27_flow.out` | `1db1ee961ff00c9674e6f4d907926984a2df348dc7a358d9cd4c82421ebf9db1` |
| `slice28_flow.out` | `57edf188ec64fa2b0b6cf93d41131da4f08fd11d7cb35a25b329d66b1dfe7fa6` |
| `slice28_schema.out` | `934c176b4d3385e1a46ae805f349996cd08ecca7cc46f01e9e451c34c4c1c330` |
| `slice29_flow.out` | `fe5c1ed233293436171a14397a85a90e402aaeeac560fb1324f7b8c8b9f0ee54` |
| `slice29_schema.out` | `bce58c96d493a3921dd1f187429f7f1241107fcfb1f5819b52c93bb42dde4361` |
| `slice29_extra.out` | `b06064d9e8ea022d22fc47037111ea18b43d99be32e4407ac755a7eeb908b7a5` |

The candidate remains git-clean at the original HEAD. No source, test, or
tracked artifact was modified there. No Dune, helper build, heavyweight
campaign build, full test discovery, broad mutation, corpus, production
generation, or integration/full gate ran. No performance claim is made.

## Required next package and residual obligations

Repair the ordered occurrence environment and closed producer-specific wire
schema in the isolated owning worktree. Add positive and negative regressions
for the runnable cases, including declaration/open precedence, competing opens
in reversed declaration order, expression-open module exports, and aliases
captured through those environments. Make all malformed-wire refusals total
and verify them before both source freezing and reconstruction. Preserve the
repaired exact controls and obtain fresh immutable review before integration
or any broad gate. The smallest useful next gate is those paired regressions
plus the 111 focused tests and the bounded boundary controls above.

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

Only this report is committed. Existing controller dirt and untracked files
are preserved. The protected migration ledger was neither modified nor staged;
its SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push or deployment was made.
