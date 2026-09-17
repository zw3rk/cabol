# AdaBasic Stage 0 R7 slice 27 — independent Astra review

**REJECT integration and cherry-pick.** The immutable candidate passes **94/94
focused tests**, and a fresh bounded build reproduces all four tracked helper
artifacts byte for byte. The highlighted slice26 scope cases are repaired, but
the retained later-declaration control regresses. Independent runnable controls
still produce accepted false consumer proofs and omit real consumers without
an obligation. Recursive wire validation remains incomplete. Obligation 1
remains open; obligations 2–8 remain open. This is neither full-report nor
Stage 0 acceptance. No integration order is approved.

Candidate: `c003a358356d82979082a559b0992efe6521dd47`, branch
`family/adabasic-stage0-r7-slice27-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice27-luna`.
Base: `2ec652ffde2a7c8b4752ffca408a58a3d8b6ed04`.
Reviewed commits, in order: `745a637`, `27038cd`, `b40eb29`, `592a1c2`,
`c003a35`. The range changes `fixtures/test_slice27.py`, `lib/checker.py`,
`lib/virtual_hosts.py`, and the four `bin/ast_inventory` compiler products.
The helper source is unchanged from slice26. Controller preflight HEAD was
`2a8d86a38ac98778838798befce266f79cfaa435`.

Authority read: supplied/on-disk agent instructions, the locked five-language
goal, Stage 0 work orders and baseline-census requirements, the Phase 8
AdaBasic locked source and checked meaning, and the complete slice26 rejection.
No applicable `CONTEXT.md` was found. This review changes no source authority,
locked fixture, prior physical-source acceptance, or migration disposition.

Below, **P** denotes the retained accepted **167-byte** legacy AdaBasic program;
**O** is `"ordinary text"` (**13 bytes**). Evidence retains complete source bytes.
Every semantic counterexample printed below runs successfully on OCaml 5.3.0.
Production generation and fresh complete `check()` accept each report, with
one compiler-libs process and one AdaBasic process. Both caches are cleared
before each complete check. No consumer claims are repaired into these reports.

## P1 — open precedence regresses for a later declaration

This prints **13**, but its accepted report claims a P consumer at
`String.length`, with no unresolved consumer-flow obligation:

```ocaml
module M = struct exception Not_found end
open M
exception Not_found
let n = String.length
  (try raise Not_found with M.Not_found -> P | _ -> O)
```

Swapping P and O prints **167**, but the report omits P's consumer, again
without an obligation. The original `local-decl-over-open` control is also
retained in slice26 evidence: the prior source-built result correctly had no
edge; the same control now has a false edge. This is a regression, not just
an unimplemented adjacent case.

`exception_identity_for_name` ranks every top-level declaration as zero
(`lib/virtual_hosts.py:753–754`), while an opened declaration receives the
open's byte offset (`:749–750`). Therefore even an earlier open outranks a
later top-level declaration. Ordering opens by occurrence fixes one direction
of shadowing but does not implement source-order environments.

## P1 — enclosing and expression scopes still fall through to Stdlib

This prints **13**, but the accepted report claims a P consumer without an
obligation:

```ocaml
module M = struct exception Not_found end
open M
module N = struct
  let n = String.length
    (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
end
let n = N.n
```

The same false result occurs when `open M` is moved inside N, or when the
exception itself is declared in an enclosing module:

```ocaml
module M = struct
  exception Not_found
  module N = struct
    let n = String.length
      (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
  end
end
let n = M.N.n
```

For all three controls, swapping P and O prints **167** and loses the real
consumer without an obligation. Sibling opens are now isolated in the tested
top-level and nested cases, but an enclosing open must remain visible.

`open_is_visible` requires equal immediate structure paths (`:682–685`),
excluding an ancestor open. Module resolution restricts its first segment to
one immediate parent identity (`:628–644`), so an open inside N cannot find
the outer M. Unqualified exception lookup admits only the immediate module
or opened modules (`:746–752`), excluding enclosing module declarations. The
Stdlib fallback then supplies a false identity (`:770–771`).

A local expression open also produces a false proof:

```ocaml
module M = struct exception Not_found end
let n = String.length
  (try (let open M in raise Not_found)
   with Stdlib.Not_found -> P | _ -> O)
```

It prints **13**, yet the report claims P's consumer. Its paired branch swap
prints **167** and loses that edge. This is distinct from the retained
`let open M in 1` isolation control, which still passes.

## P1 — aliases do not preserve the complete declaration environment

An exception alias inside a module resolves at its use site's lexical context:

```ocaml
module M = struct
  exception Not_found
  exception E = Not_found
end
let n = String.length
  (try raise M.E with Stdlib.Not_found -> P | _ -> O)
```

Actual result: **13**. Accepted report: P consumer, no obligation. The branch
swap prints **167**, but loses that consumer without an obligation. Alias
recursion uses the declaration's position while retaining `reference_node`
from the use (`:758–761`); it does not switch to the declaration environment.

A valid local module shadow also defeats the nested-alias proof:

```ocaml
module M = struct
  module N = struct exception E end
  module A = N
  let n =
    let module N = struct exception E end in
    String.length (try raise A.E with N.E -> P | _ -> O)
end
let n = M.n
```

Actual result: **13**. Accepted report: P consumer, no obligation. Swapping
the branches prints **167**, but loses P's consumer. The emitted binding
inventory has M, the original N, and A, but no local N binding. The helper
tags `Pexp_letmodule` as generic `expression` (`bin/ast_inventory.ml:16–22`),
so the resolver chooses the earlier N. A missing local-module identity must
not be treated as proof that the earlier declaration remains visible.

The exact outer-rebinding slice26 case now passes: an alias to the earlier
M preserves its nested N identity across a later top-level M declaration.
The retained simple nested alias and direct alias cases also pass. An alias
inside N referring to an outer M instead yields an explicit obligation and
no edge. Own-module string and Boolean values remain unresolved in the
tested controls; they retain obligations and invent no edge. These are honest
limits, not complete lexical resolution.

Required correction: reconstruct the environment at each occurrence. Include
all enclosing structures, local module/open scopes, source-order declarations,
and alias capture. Follow nested members through captured parent identities.
When the source records cannot establish identity, retain a located obligation
instead of selecting Stdlib or an earlier same-spelled declaration.

## P2 — recursive wire validation still differs between projections

All mutations use independent JSON serialization and a recomputed report
digest. Complete checks clear both caches. AST/CLI counts below are observed
subprocesses reached during checking, not generation.

| Mutation | Result | AST/CLI |
| --- | --- | --- |
| Binding `alias`, `exception_identity`, or `path` set to a list, mapping, Boolean, or integer in all three binding projections | Refused before reconstruction | 0/0 |
| Inventory call source/binding evidence `path`, `start_line`, or `detail` set to incompatible null/scalar/list/mapping values | Refused before reconstruction | 0/0 |
| Aggregate/per-host malformed binding locations, IDs, recursive flags; AST recursive/ordinal incompatible types | Refused before reconstruction | 0/0 |
| Report-call `binding.alias` or `binding.symbol_id` set to `[]`, `42`, or `{}` | Refused only after reconstruction | 1/1 |
| Report-call `binding.evidence` set to `null`, `42`, or `[]` | Refused only after reconstruction | 1/1 |
| Report-call nested binding evidence `path`, `start_line`, or `detail` set to incompatible null/scalar/list/mapping values | Refused only after reconstruction | 1/1 |
| Program consumer `source.path`, `source.start_line`, or `source.detail` set to incompatible null/scalar/list/mapping values | Refused only after reconstruction | 1/1 |
| Added binding `unsupported_field` with null, Boolean, integer, string, list, mapping, or list-of-mapping value, independently in each projection | **Accepted** | 1/1 |
| Added `unsupported_field = []` in top-level or inventory resolution-gap evidence | **Accepted** | 1/1 |
| Top-level resolution-gap `evidence_source = {}` | **Accepted** | 1/1 |
| Top-level `resolution_gaps = [{}]`; added program scope/outcome fields from slice26 | Refused before reconstruction | 0/0 |
| Exception AST `detail.name = null` | Refused only after reconstruction | 1/1 |

The bounded new wire script records 303 observations, including its baseline:
161 early refusals, 88 refusals after reconstruction, and 54 acceptances.
These totals include valid-type changes and unchanged controls; **they are
not 54 independent schema defects**. In particular, a valid integer line or
ordinal is a semantic comparison, not a malformed wire type. Null aliases
and nullable module-name variants need producer-specific treatment.

The new shared binding validator still accepts unknown fields
(`lib/checker.py:360–377`). `evidence_source` checks only fields that happen
to be present and has no closed field set (`:474–483`). Program consumers
only require `source` to be a mapping (`:579`). Report-call bindings and
callee resolution similarly stop at the outer mapping (`:732–733`), bypassing
the recursive validator used for inventory calls. A guard at the first
post-wire source access confirms that these malformed nested projections
pass `_wire_shape_errors`; the repaired per-host binding alias refuses
before that guard is reached.

Nulling or inventing a string alias in any binding projection, and the retained
invented string parameter `node_id`, still accept. Those are semantic binding
proof limits under obligation 3, separate from malformed-type rejection.
Removing top-level resolution gaps also still accepts. Full binding and gap
projection authentication remains open.

Use the same producer-specific recursive validators for every projection,
with required fields, genuine nullable variants, and explicit permitted fields.
Do not rely on later replay comparison to establish the wire boundary.

## Preserved behavior and bounded controls

- The exact slice26 open-order, sibling-open, own-module exception, later-open,
  and outer-alias/nested-member pairs now produce the correct 167/13 result
  and consumer polarity, with no unresolved obligation.
- The twelve exact-byte pairs for octal, Unicode, named quoted, continued,
  empty, and decimal-byte string patterns still run and select correctly.
  Parenthesized payloads and corrected lazy comment wrappers also pass.
  `assert true` and `assert false` retain their tested polarity. A raising
  assertion condition remains an explicit obligation.
- Ordinary, nested/functor, and nullable-name module signatures pass wire
  checking. The nested functor signature still emits module declarations
  without binding rows: `_symbols` still expects scalar module-declaration
  detail (`lib/inventory.py:188`). This does not close obligation 7.
- Authentic String.sub payload and constructor-shadow controls retain their
  behavior. Bytes.sub controls retain an `unsupported-try-handler` obligation
  and no invented consumer. Unknown `Missing` constructors likewise retain
  obligations; those intentionally unbound sources are not runtime proofs.
- Tiny concat reports, ASCII/non-ASCII comment spans, and discarded assemblies
  retain their checks. Forging the discarded outer consumer refuses. Both
  retained A4G transform controls still refuse `missing independent replay`.
  Builder and full source reconstruction obligations remain open.
- The real zero-second parser timeout followed by a 30-second retry produces
  timeout then acceptance, with two processes. Mutating the returned result
  does not poison the cached result. Complete checking remains valid → altered
  parser → identical valid: accept → refuse → accept.
- Cold generation and fresh checking of the tiny repository at
  `6454dda56cab3235b2dc5db52161e83f0bfa95ef` succeed while audit hooks deny
  every Git subprocess and source-repository file open. Explicit attempted
  Git and file reads prove both guards are active. Generation and checking
  each invoke compiler-libs once and AdaBasic twice. An altered frozen bundle
  refuses without either subprocess. This bounded control does not close the
  full production reads-denied obligation.
- The retained CLI accepts the legacy positive and refuses the incomplete
  negative. The exact locked fixture still refuses at line 2 with
  `ABAS-E2101: TARGET requires a dotted target name`. Locked support is not
  established: authority requires ordinary `VALIDATOR Claim`, explicit
  `SPENDING CONTEXT Ctx`, and general typed
  `DIM ClaimDatum AS VestingDatum = Ctx.Datum`, with no hidden name meanings.

## Immutable replay, commands, and provenance

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice27-astra-review-2lpu14c5/`.
It retains sources, scripts, preflight state, raw outputs, subprocess audit,
build comparison, hashes, and 611 raw observations. Observation-collector
exit status records successful collection, not acceptance of the candidate.

The direct focused run in the unchanged candidate used:

```sh
timeout --kill-after=5s 60 python3 -B -m unittest \
  fixtures.test_slice16 fixtures.test_slice17 fixtures.test_slice18 \
  fixtures.test_slice19 fixtures.test_slice20 fixtures.test_slice21 \
  fixtures.test_slice22 fixtures.test_slice23 fixtures.test_slice24 \
  fixtures.test_slice25 fixtures.test_slice26 fixtures.test_slice27 \
  fixtures.test_virtual_hosts -v
```

Result: **94/94 pass**, exit 0, **4.489 seconds**. The explicit immutable-replay
audit then ran the same 94 tests with an audit hook that rejects build tools
and verifies the path and SHA-256 of every helper invocation:

```sh
timeout --kill-after=5s 60 python3 -B EVIDENCE/immutable_focused.py
```

Result: **94/94 pass**, exit 0, **5.626 seconds**; **146 tracked-helper
invocations, zero build invocations**. Both runs use the candidate's tracked
helper directly. Neither implicitly rebuilds it.

The fresh build ran only in `EVIDENCE/fresh-build`, containing copies of the
frozen Makefile and helper source:

```sh
make build
# recipe: timeout 120 ocamlfind ocamlopt \
#   -package compiler-libs.common,yojson -linkpkg \
#   -o bin/ast_inventory.exe bin/ast_inventory.ml
```

The review also applied a 130-second parent subprocess bound. Build exit 0.
Every output matches the candidate's tracked bytes:

| Artifact | SHA-256, tracked and fresh |
| --- | --- |
| `ast_inventory.cmi` | `98acff857c636015ca5f528386904be6cc08bf53e000f8044552e19254f34ca8` |
| `ast_inventory.cmx` | `58a95bfa891797166d3a9b35c609193d3179dd97c5915d3ec29d7a57d4b34723` |
| `ast_inventory.exe` | `29bf17dc7e986ed7b1f46c39b2e4fef2c73cb1c27b88d9d25fb3e966eeef36a3` |
| `ast_inventory.o` | `9d0a7574383bb85bd7ff61e09fbe70c4010e1753f11923b7c1b4c1b18d5f3b29` |

Helper source SHA-256:
`1019f60a308b095bbece42a4640914d142163311c30a01205068a9e8c01125c9`.
AdaBasic executable SHA-256:
`311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af`.
The candidate remains git-clean at its original HEAD; all helper hashes are
unchanged after review. `git diff --check 2ec652f..c003a35` exits 0.

Additional commands, from the unchanged candidate:

```sh
timeout --kill-after=5s 500 python3 -B EVIDENCE/runner.py
timeout --kill-after=5s 90 python3 -B EVIDENCE/slice27_flow.py
timeout --kill-after=5s 120 python3 -B EVIDENCE/slice27_schema.py
timeout --kill-after=5s 90 python3 -B EVIDENCE/boundaries.py
```

All final commands exit 0. `runner.py` sequentially runs the retained
`slice26_flow`, `slice26_schema`, `slice26_bytes_signatures`, `slice25_flow`,
`slice25_schema`, `slice25_sub`, and `controls` scripts, each with a 60-second
timeout and 70-second parent bound. Runtime OCaml controls have ten-second
bounds. These are tiny source/report controls, not the broad mutation gate.

Four initial nested-module controls in `slice27_flow` used duplicate module
names in a structure and failed OCaml validation. They and their complete
checks are excluded from semantic conclusions. The valid `let module` pair
in `boundaries.py` supplies the decisive local-shadow evidence. The first
boundary script stopped while trying to JSON-serialize a byte-bearing frozen
bundle; its partial output and script are retained. The corrected script uses
`deepcopy` for that internal bundle and passes. Submitted report mutations
still use independent JSON serialization. Neither harness correction changed
the candidate or its tests.

| Evidence output | SHA-256 |
| --- | --- |
| `slice27_flow.out` | `229813e5140ea18ef455abeb528986b750de93fb3600b0fc930a5ca92bb65a0e` |
| `slice27_schema.out` | `7fb785ae653d834c7e8b88dd7a83151b69960c7c772ae9b504040a919f0ce3a2` |
| `boundaries.out` | `5a55ca5619c1cf7c2561893f33b4e13e9a646ee6a886899b14c334e9d5d2de38` |
| `focused-immutable.out` | `ac447b1097fc3050e5100f0835036d1cfa8f4d3b712645c0990232508d76c590` |

No heavyweight campaign build, Dune, full generation, giant `test_r6`, corpus,
broad mutation, or integration gate ran. The broad Makefile `test` target was
skipped because it discovers historical `test_r6`; the specified focused suite
and isolated helper build were run explicitly. Prior broad-gate timeouts
remain inconclusive. No performance claim is made.

## Required next package and residual obligations

Repair the occurrence environments and recursive schema in the owning isolated
worktree. Add paired tests for the runnable counterexamples, preserve the
tracked-helper reproducibility, and obtain fresh immutable review before
integration or a broad gate. The passing focused count does not override
accepted false proofs.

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
