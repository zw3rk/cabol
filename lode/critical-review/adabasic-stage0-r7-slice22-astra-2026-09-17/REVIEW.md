# AdaBasic Stage 0 R7 slice 22 — independent Astra review

**REJECT.** All 58 focused tests pass. The exact slice 21 reproductions are
corrected, including unknown let-bound obligations, tuple/array wrappers,
commented component bindings, invented literal/concat construction facts, and
the previously reported malformed shapes. Nearby complete checks still accept
false consumer proofs and forged call projections. Nested malformed shapes
still crash. Obligation 1 remains open; obligations 2–8 remain open. This is
neither full-report nor integration acceptance.

Reviewed immutable candidate `e1bd65ecdcf302d9c19359136be12a8e96357fd3` in
`/tmp/adabasic-stage0-r7-slice15-work`, based on slice 21 `1c3f364`:
red `20e05a7`, fixes `2d6b273` and `e1bd65e`. The range changes
`fixtures/test_slice22.py`, `lib/checker.py`, `lib/virtual_hosts.py`, the
compiler-libs helper source, and its four tracked build products. The candidate
remained clean and unchanged. Controller HEAD at preflight was
`0595657081e02ede3b867dd5dd39828ce7b81ae6`. Only this report is committed.

Authority read: supplied and on-disk global/project agent instructions; the
locked five-language goal; `STAGE0-WORK-ORDERS.md`; the Stage 0 baseline census
rules in `IMPLEMENTATION-WORK-ORDERS.md`; the Phase 8 AdaBasic fixture and its
checked meaning; and the complete slice 21 rejection. No applicable
`CONTEXT.md` was found. Earlier physical duplicate-row acceptance is unchanged.

## P1 — effect analysis still proves consumers after expressions that raise

The helper now distinguishes `if`, `sequence`, `tuple`, and `array`. This closes
the direct wrapper cases. However, `raises` in `virtual_hosts.py:823–885` is
still separate from result selection and treats unsupported constructs as
normal completion. A nested `try` always returns `no`; `match`, tuples, arrays,
and constructors fall through to `no` without evaluating their children.
The call-name allowlist also declares `String.sub` and `String.map` nonraising
without proving their arguments or callbacks safe.

Let P be the retained 167-byte accepted legacy AdaBasic source and O be
`"ordinary text"` (13 bytes). Every following runnable OCaml control exits 0
and prints **13**. Every freshly generated complete report accepts and claims a
String.length consumer of P, with **no unresolved-consumer-flow obligation**.

```ocaml
try String.length
  ((try failwith "oops" with Not_found -> ()); P)
with _ -> 13

try String.length
  ((try failwith "oops" with Failure _ -> failwith "again"); P)
with _ -> 13

try String.length
  ((match true with true -> failwith "oops" | false -> ()); P)
with _ -> 13

try String.length (let _ = Some (failwith "oops") in P) with _ -> 13
try String.length (let _ = (failwith "oops", 1) in P) with _ -> 13
try String.length (let _ = [|failwith "oops"|] in P) with _ -> 13
try String.length (let _ = String.sub "" 0 1 in P) with _ -> 13
```

In these controls String.length is never called. The paired String.sub control
with `"x"` in place of `""` returns 167 and correctly retains the consumer.

Application effects also evaluate arguments in source order before classifying
the callee (`virtual_hosts.py:837–855`). This invents exceptions from skipped
short-circuit operands and chooses the wrong exception when multiple ordinary
arguments raise:

```ocaml
String.length
  (try ignore (false && failwith "oops"); O with Failure _ -> P)
String.length
  (try ignore (true || failwith "oops"); O with Failure _ -> P)
String.length
  (try (fun _ _ -> ()) (failwith "left") (failwith "right"); O
   with Failure "left" -> P | _ -> O)
```

All three print 13 and all three complete reports accept the false P consumer
without a flow obligation. The last observation binds to the actual OCaml
interpreter used here; the checker must not assume an evaluation order that
its evidence does not establish. A preceding match on `Sys.opaque_identity`
also passes straight through to a proven P consumer without an obligation,
although that match can raise.

Required correction: use one compositional result/effect analysis. It must
represent normal completion, exceptions, and unknown effects together, follow
selected branches and handlers, evaluate constructor/container children, and
respect primitive short-circuit semantics. Do not classify unsupported nodes
or calls as nonraising. Use a located obligation when evaluation order,
callee identity, arguments, or effects cannot be proved.

## P1 — patterns, exception values, and local bindings still use textual names

These are separate complete-check false proofs. All listed controls exit 0 and
print 13; all reports accept a String.length consumer of P without a flow
obligation.

| Source expression or setup | Why P is not consumed |
| --- | --- |
| `String.length (match false with (true as x) -> P \| _ -> O)` | Alias preserves the inner `true` pattern; it is not a wildcard. |
| `String.length (try failwith "oops" with (Not_found as x) -> P \| _ -> O)` | The aliased constructor does not match Failure. |
| `String.length (try failwith "\111ops" with Failure "oops" -> O \| _ -> P)` | The decoded payload is `oops`; the earlier handler wins. |
| Same with `failwith {\|oops\|}` | Raw and ordinary string forms have the same decoded payload. |
| Same with `let msg = "oops" in failwith msg` | The payload is the bound value, not the identifier text. |
| `String.length (try failwith "oops" with Stdlib.Failure _ -> O \| _ -> P)` | The qualified earlier constructor is the actual exception. |
| Precede `try failwith "oops" with Failure _ -> P \| _ -> O` with `exception Failure of string` | The local constructor differs from the one raised by Stdlib.failwith. |
| Precede `try failwith "oops" with Oops _ -> O \| _ -> P` with `exception Oops = Failure` | Constructor aliases preserve exception identity. |
| Precede `String.length (let a = true and b = a in if b then P else O)` with `let a = false` | The simultaneous binding's RHS reads the outer `a`. |
| `String.length (let a = true in match false with a -> if a then P else O)` | The case variable shadows the outer `a` and is false. |

There is also a completeness failure: reversing P and O in the first alias
control returns 167, but the accepted report has no P consumer and no located
flow obligation.

Verified causes:

- `virtual_hosts.py:563–564` collapses every alias pattern to `_`, discarding
  the inner match. The pattern helper emits bindings but does not emit the
  complete resolved constructor and constant meaning needed here.
- Lines 600–625 compare exception constructor names and payload source text.
  Lines 843–845 likewise take failwith's argument text as its payload. The
  decoded compiler constant bytes are not used to establish payload equality.
  A qualified or aliased constructor is declared unequal from its spelling.
- Lines 683–690 and 639–640 resolve local values by identifier text. Lines
  694–726 update the environment after each binding even within a simultaneous
  group. Lines 783 and 812 enter case bodies without extending or shadowing
  that environment with the case's bindings.

The docstring's claim that text never chooses a case or exception handler is
therefore false. Adding four exact expression tags is useful but does not
provide an exact pattern, exception, or binding evaluator.

Required correction: emit and consume exact AST child roles, decoded constants,
resolved constructor identities, and declaration identities. Match alias and
or patterns structurally. Apply simultaneous-binding visibility and case
bindings correctly. Unknown earlier patterns must stop selection with an
obligation. Retain the actual OCaml controls as paired **complete-check**
regressions; helper-only `_consumer_edges` assertions do not test the evidence
acceptance boundary.

## P1 — the report call projection accepts forged or missing binding evidence

Starting from an accepted production concat report, each separate mutation
below still produces an empty full-check error list:

- Set `calls[0].binding` to `42`.
- Set it to `{"kind":"declaration","symbol_id":"invented"}`.
- Remove `calls[0].binding`.
- Set `callee_kind` to `"invented"`.
- Set `structural_path` to `["invented"]`.
- Set `callee_resolution` to `{"kind":"invented"}`.
- Add `evidence_source = {"path":"invented"}` to that call.

The independent inventory call remains unchanged. Fresh checking executes
compiler-libs once and AdaBasic once for every accepted altered report.

`checker.py:1131–1145` compares only a subset of report-call fields against the
inventory. It omits the binding, callee kind, structural path, and resolution
projection, and does not reject unknown fields. The new shape pass only checks
the report call ID and the outer argument list (`checker.py:192–198`).

Required correction: define the exact report-call schema and join every
evidence-bearing field to its independently reconstructed counterpart. Missing
and invented binding evidence must refuse, just as extra consumer and virtual
evidence already does. These are schema/provenance mutations, not requests to
close the deferred whole-program semantic census.

## P2 — incomplete nested schemas still allow exceptions before refusal

The seven slice 21 shape reproductions now return structured refusals, as do
null/scalar assembly and consumer rows. However, 21 nearby shape mutations of
one accepted production concat report still throw exceptions:

| Altered field | Result |
| --- | --- |
| `rows = null`, `typed_products = null`, `gaps = null` | TypeError: None is not iterable |
| `rows = [42]` | AttributeError on `.get` |
| `rows[0].path = []`, `inventory.hosts[0].path = []` | TypeError: unhashable list |
| `inventory.rows[0].ast = null` | AttributeError on `.get` |
| `inventory.rows[0].ast = {"occurrences":[42]}` | AttributeError on `.get` |
| `inventory.calls = [null]`, `inventory.counts = null` | AttributeError on `.get` |
| `inventory.calls[0].id = []` | TypeError: unhashable list |
| `programs[0].value = 42` | AttributeError on `.encode` |
| `programs[0].consumer_provenance[0].call_id = []` | TypeError: unhashable list |
| `programs[0].consumer_provenance[0].expression = null` | AttributeError on `.encode` |
| `source_values[0].value = null` | AttributeError on `.encode` |
| `source_values[0].bytes = []`, `source_values[0].sha256 = []` | TypeError: unhashable list |
| `calls[0].path = []`, `typed_products[0].product_id = []` | TypeError: unhashable list |
| `projection = null`, `projection.row_ids = [[]]` | AttributeError on `.get`; TypeError: unhashable list |

Every test repairs the content digest and clears the compiler/parser caches.
The valid baseline accepts. The exact old host_span, occurrence key, virtual
ID, null consumer, scalar consumer, null source table, and null program table
mutations all refuse before compiler/parser subprocesses run.

`_wire_shape_errors` does not validate all top-level tables and nested values.
It checks inventory table containers but not their rows and nodes, and consumer
row mappings but not the fields later hashed or encoded. `check()` still
continues through reconstruction and graph access after other validation
errors. The repr fallback for malformed graph keys remains in place.

Required correction: validate every reachable wire variant, key, list element,
text, byte count, and nested projection before using it. Stop unsafe processing
on shape refusal. A refusal found earlier must not be followed by an exception
in a later loop. Keep the fixed cases alongside these adjacent full-check cases.

## Independently verified corrections and retained controls

- All 58 slice 16–22 and virtual-host focused tests pass. The patch whitespace
  check also passes.
- Every original slice 21 false-edge reproduction now has the correct edge or
  a located obligation: direct never-returning sequences and let initializers;
  exception payload mismatch; unselected raising branches; `raise (failwith
  ...)`; earlier/or patterns; shadowed `&&`, `||`, and failwith; and fst/begin
  tuple and array wrappers. Unsupported constrained earlier patterns remain
  unresolved instead of selecting a later case.
- Direct, nested, and let-bound unknown matches retain
  `unsupported-match-scrutinee`; known aliases and local Boolean bindings flow
  correctly in the simple controls.
- Both plain and non-ASCII-commented component bindings now reconstruct the
  assembly and retain String.concat and String.length. Their previous
  `missing-source-operation-evidence` disappears. Reconstruction still uses
  `_env_bytes(_mask_comments(text), ...)`; this confirms the reported comment
  fix, not complete AST-derived assembly evaluation.
- Invented `program.evidence_source` and `program.construction` on concat,
  and invented construction/assembly IDs on literal programs, now refuse.
  Null invented construction/assembly IDs on literals also refuse. Extra
  virtual, embedded, consumer, assembly, source-value, and parser projections
  from the retained controls refuse. The historical parser-only
  `diagnostics: []` exception remains explicitly allowed.
- A tiny labelled-builder control remains refused with `builder invocation
  chain`; its construction mutations do not make it pass. No builder acceptance
  is claimed. Both A4G controls retain four derived rows and still refuse with
  `missing independent replay`.
- Production generate → fresh check accepts the real concat and no-call
  controls without host repair. Direct and let-returned concat retain both
  producer and outer consumer; discarded concat retains only its own call.
  A forged outer consumer refuses.
- ASCII and non-ASCII comment/string prefix spans still match the compiler
  locations and original host bytes. Split-byte separators still match actual
  OCaml output. Invalid byte arrays and altered/omitted/duplicate/invented
  parser and encoding obligations refuse.
- A real zero-second parser timeout does not poison a later 30-second parse.
  Mutating a returned parser result does not poison the cache. Two actual CLI
  processes run. Complete check valid → altered parser → identical valid
  remains accept → refuse → accept.
- The retained tiny repository at
  `6454dda56cab3235b2dc5db52161e83f0bfa95ef` generates and checks while audit
  hooks deny every Git subprocess and every source-repository file open.
  Fresh check runs compiler-libs once and AdaBasic twice. This is bounded
  frozen-path evidence, not full obligation 6 closure.

## Commands, evidence, and limits

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice22-astra-review-s6s5t_kw/`.
It retains identities, scripts, raw probe outputs, runnable OCaml sources,
process counts, and **368 observations**. The eight prior scripts were copied
unchanged. Three new scripts provide adjacent semantic, schema, and projection
checks. Synthetic bundles have 186 paths and one nonempty host. All source
reports use production generation. Adversarial full checks repair the content
digest and clear both caches, except the explicitly labelled cache sequence.
Each accepted new semantic/projection check launches compiler-libs once and
AdaBasic once.

In the unchanged candidate:

```sh
timeout --kill-after=5s 45 python3 -B -m unittest \
  fixtures.test_slice16 fixtures.test_slice17 fixtures.test_slice18 \
  fixtures.test_slice19 fixtures.test_slice20 fixtures.test_slice21 \
  fixtures.test_slice22 fixtures.test_virtual_hosts -v
git diff --check 1c3f364..e1bd65e
```

Both exit 0; 58 tests run in 1.785 seconds. Direct unittest avoids the Makefile's
tracked helper rebuild and historical full `test_r6` setup.

Each of the following 11 scripts runs sequentially with its absolute evidence
path and corresponding output path:

```sh
timeout --kill-after=5s 60 python3 -B SCRIPT.py > SCRIPT.out 2>&1
```

All exit 0 within the bound. Script success records observations; it does not
mean the candidate passed. The contained OCaml controls use a ten-second
subprocess bound. Each result file is saved as `SCRIPT-results.json`.

| Script | Observations | Results SHA-256 |
| --- | --- | --- |
| `probe.py` | 40 | `67e91d8d476e2e853f2b056aae72ab2d8718fbd791ce04db96331009746df047` |
| `semantic.py` | 38 | `4055b7e485804bfd2c2e387f38fad818dd2b3aa6d7a5d0af374254447b076251` |
| `projections.py` | 62 | `5cac0af4c983cf420b0cc77a25ff4258a0139b193cf78045347f604bfff50801` |
| `controls.py` | 23 | `d9697b200705b09c2b5ce7cab715fb53fce60022b42434a48dab57db2705300c` |
| `adjacent.py` | 18 | `0b243d14cc31c8cc4235b03b412da11ea939e30252d4691fcb697bf228cae2dd` |
| `new_flow.py` | 34 | `82d8fd870bfb1b798a5c7b9b9b75857b6397d22c8c97657928bd1bcf3dce2864` |
| `new_projection.py` | 13 | `604ba8c7c2087c8be763183340bbd08195892385cede21d8b2e247d27bcaeddc` |
| `residual.py` | 26 | `02ca7426d46479402efa958bc4162f9653d5484d36fae114db7a8fc9da850d1f` |
| `nearby_flow.py` | 48 | `c2c337fffb62467db1ca0ffc390b7d0935dda8c27cdc3debb734a987436bb3e7` |
| `nearby_schema.py` | 52 | `e18c5c6947c835ae879f00acb993dfaabc02c8d64e9d35fb5dfa4f8fa6b99f61` |
| `projection_residual.py` | 14 | `3a146cc4108a453071af25dc3f8802f2aa6fc345b9b3f00b902429c8c4f29b33` |

New script SHA-256 values:

- `nearby_flow.py`: `b727039fd984e9a72e8b06763be8e57ef3cb6f30cb350958d0842d1699f89226`.
- `nearby_schema.py`: `d421731e78b305c8ca13ac5aa079049c00246f477d4ef90fa055525735260adf`.
- `projection_residual.py`: `ba72100a343f8c81a6c46864be02213ba38a33aa9d881c113f72918754758da8`.

Helper source SHA-256:
`cff9252812d362161db3fcbc4050738f210af3acc2757b6702a681c98d8b7a3a`.
Helper executable SHA-256:
`e5eae53d457ca80807157a34ed17217651bd0a9b77edf91e2c6e63efa6e2a6ff`.
Actual AdaBasic executable SHA-256:
`311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af`.
The tracked helper was used without rebuilding or changing the candidate.

No heavyweight build lease was requested or used. No full generation, full
`test_r6`, broad mutation gate, Dune, corpus, or integration gate ran. The
earlier heavyweight generation timeout remains inconclusive. No performance
cause is inferred. The next useful gate is the paired bounded complete-check
suite for the findings above on a newly frozen candidate.

## Next correction and unchanged boundaries

Complete the AST result/effect and binding proof before adding more textual
exceptions. Check exact nested schemas and complete report-call projections
before graph access. Preserve every unresolved fact as an obligation. Freeze
the corrected candidate and obtain fresh independent review before a serialized
broad gate.

The locked target remains ordinary `VALIDATOR Claim`, explicit
`SPENDING CONTEXT Ctx`, and general typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Declarations and resolved types
supply meaning; names do not. Actual CLI controls accept the legacy positive,
refuse the incomplete negative, and refuse the exact locked fixture at line 2:
`ABAS-E2101: TARGET requires a dotted target name`. This does not revise the
lock or qualify locked-language support.

All eight obligations remain explicit:

1. Virtual-host reconstruction, provenance, and independent parser rerun:
   rejected by this review.
2. Full AST evaluation and exact reconstruction of builders, assemblies,
   generated inputs and transformed inputs.
3. Semantic case/group and binding resolution beyond reviewed physical edges.
4. Complete source/consumer ownership and behavior classification.
5. Replacement of limited legacy replay assumptions with source-derived proof.
6. Reads-denied/no-oracle coverage across production generation and checking.
7. Producer source/signature proof and the complete typed dependency graph.
8. Complete bounded mutation and full-candidate acceptance/integration gates.

The protected migration ledger was already dirty. It was never altered or
staged. Its before/after SHA-256 is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.
