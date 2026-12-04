# AdaBasic Stage 0 R7 slice 20 — independent Astra review

**REJECT.** All 43 focused tests pass. The production call-host defect,
non-ASCII comment coordinates, parenthesized producer location, and several
projection defects are corrected. Complete checking still accepts false
consumer relations, forged evidence on blocked assemblies, and extra source
projections. Some malformed assembly shapes still crash. Obligation 1 remains
open; obligations 2–8 remain open. This is neither full-report nor integration
acceptance.

Reviewed immutable candidate `9200aae2f07f835bd010c1bbca18af604fc5a807` in
`/tmp/adabasic-stage0-r7-slice15-work`, against slice 19 `ffe4ef0`:
red `75d5622`, implementation `9200aae`. The range changes
`fixtures/test_slice20.py`, `lib/checker.py`, `lib/evaluator.py`,
`lib/inventory.py`, `lib/report.py`, and `lib/virtual_hosts.py`.
The candidate remained clean and unchanged. Controller HEAD at setup was
`a7803fbae69427779a1bf48cf2698c1f50b27bab`. Only this report is committed.

Authority read: supplied global and repository agent instructions; the locked
five-language goal; `STAGE0-WORK-ORDERS.md`; Stage 0 baseline census requirements
in `IMPLEMENTATION-WORK-ORDERS.md`; the exact Phase 8 AdaBasic fixture and its
checked meaning; and the complete slice 19 rejection. No applicable
`CONTEXT.md` was found. The earlier physical duplicate-row acceptance remains
unchanged.

## P1 — AST traversal still proves false result edges

The new traversal uses compiler-libs child locations, but the proof rules still
infer semantics from text prefixes and generic node categories. The independent
checker reconstructs the same false edges.

Let `P` be the retained 167-byte legacy AdaBasic positive and `O` be
`"ordinary text"` (13 bytes). All rows below are actual runnable OCaml fixtures.
Every full report accepts. Every false row claims that `String.length` consumes
P even though the real result is 13. No located flow obligation accompanies
these false rows.

| Argument to `String.length` | Actual length | Claimed P consumer |
| --- | --- | --- |
| `match true with true when true -> P \| _ -> O` | 167 | Yes; positive control |
| `match true with true when false -> P \| _ -> O` | 13 | Yes; false |
| `match true with _ -> O \| true -> P` | 13 | Yes; false |
| `match true with true -> O \| true -> P \| false -> O` | 13 | Yes; false |
| `match true && false with true -> P \| false -> O` | 13 | Yes; false |
| `if true && false then P else O` | 13 | Yes; false |
| `try failwith "oops" with Invalid_argument _ -> P \| _ -> O` | 13 | Yes; false |
| `try failwith "oops" with _ -> O \| Failure _ -> P` | 13 | Yes; false |
| `try failwith "oops" with Failure _ when false -> P \| _ -> O` | 13 | Yes; false |
| `let failwith _ = O in try failwith "oops" with _ -> P` | 13 | Yes; false |

The causes are directly visible in `virtual_hosts.py`:

- Lines 525–536 and 546–548 treat the leading token `true` as the entire
  condition or scrutinee. The actual condition AST is not evaluated.
- Lines 549–565 do not select the first matching, enabled case. They ignore
  guards, overwrite an earlier match, and prefer a later named pattern over
  an earlier wildcard. Case enumeration also includes nested descendant cases.
- Lines 566–579 union handler result flows after a textual `failwith`/`raise`
  prefix. They do not prove the raised exception, selected handler, handler
  guard, or resolved identity of the raising function.

The generic `expression` rule at lines 537–539 is also unsound: it treats the
last child as the result for every other expression variant. `Array.length
[|O; P|]` returns 2 but claims that Array.length consumes P's string bytes;
`fst (13, P)` returns 13 but claims the analogous edge. Both full reports
accept with an `unsupported-expression-result` obligation **and** the false
proven edge. `(try String.length (failwith "oops"; P) with _ -> 13)` similarly
claims an outer consumer that is never called. An obligation does not make an
asserted relation true.

Required correction: emit exact AST variants and child roles from the helper.
Use a conservative result proof that distinguishes a proven result, proven
non-flow, and an unresolved result. Select ordered cases only with proved
scrutinee, pattern, and guard facts; select handlers only with proved exception
and binding facts. Unsupported evaluation must produce a located obligation
without a proven consumer edge. Do not replace these rules with more text
prefixes or name exclusions. Retain paired complete-check tests, including the
actual OCaml controls above.

## P1 — blocked virtual reconstruction still exempts consumers and assembly IDs

Unconditional embedded source-value checking is fixed. The separate consumer
and assembly joins still sit below the no-virtual-row `continue` in
`checker.py:186–189`.

A comment between `String.concat` and its arguments still blocks independent
operation reconstruction. The scanner evaluates masked text; the virtual
reconstructor calls the textual evaluator on original text. The following
retained fixture yields one assembly, zero virtual rows, and
`missing-source-operation-evidence`:

```ocaml
let n = String.length
  (let unused = (String.concat (* é *) "\n" [ (* P's exact lines *) ])
   in "ordinary text")
```

The actual fixture contains P's complete lines and returns 13 in OCaml.
Its unmodified report accepts. Each separate alteration below also accepts
with a repaired report digest and fresh checker caches:

- Replace its consumer list with the real enclosing String.length call's exact
  ID, physical host, expression, expression hash, line, and source.
- Replace `program.assembly_id` with `"invented"`.
- Add `producer_node_id: "invented"` to its embedded assembly.

These full checks run the real AST helper and no AdaBasic subprocess, because
source-operation reconstruction is blocked. Changing the embedded source-value
host now correctly refuses on the same baseline. The partial correction does
not close the other projections.

Required correction: reconstruct and validate each asserted consumer and
assembly relation independently of virtual-row availability. Reconstruct
assembly arguments from their located AST nodes so ordinary comments do not
block the supported operation. Keep the blocked case as a checker control even
after that reconstruction is supported.

## P1 — extra and newly introduced projections remain unchecked

Starting from a fully reconstructed, accepted concat report, all of these
separate changes still return an empty error list:

- Add an invented producer node or evidence source to `program.assembly`.
- Forge or remove the new top-level `program.producer_node_id`.
- Add `diagnostics: ["invented"]` or `source_sha256: "invented"` to the
  top-level virtual host's parser result.

The embedded assembly comparison at `checker.py:193–208` still selects fields
rather than validating its complete schema. The program provenance field list
at lines 129–133 omits the newly emitted producer field. The virtual parser
comparison at `virtual_hosts.py:1076–1078` visits only expected fields and
explicitly skips `diagnostics`; extra submitted fields remain free claims.

The original altered `parser.diagnostic` case and removing that field now
refuse. Top-level assembly-table omission, duplication, invention, result
mutation, and source mutation also refuse. Those improvements do not validate
the distinct embedded and parser projections above.

Required correction: define exact schemas for every evidence variant, compare
complete canonical projections, and validate all asserted producer identities.
Reject unknown evidence fields or remove them from the accepted wire format.
Retain these complete-check mutations, not only direct helper unit tests.

## P2 — returned assemblies and nested unsupported results remain incomplete

Parenthesized concat producer identity is now retained and independently
reconstructed. Its result flow still depends on a syntactic wrapper:

| Expression | Actual result | Assembly consumers | Full check |
| --- | --- | --- | --- |
| `String.length ((String.concat "\n" [P's lines]))` | 167 | Only String.concat | Accept |
| Same argument wrapped in `let a = 1 in ...` | 167 | String.length and String.concat | Accept |

`virtual_hosts.py:598–601` skips every direct application argument before
`flows` can recognize that its node is the exact assembly producer. This is
correct for a distinct transformation of P, but incorrect when the argument
is the source-producing application itself. The ordinary transformed control
`String.length (String.sub P 0 3)` correctly has no outer P consumer.

Located unsupported-flow coverage is not recursive. A direct
`match (Sys.opaque_identity true) with true -> P | false -> O` emits an
`unsupported-match-result` obligation. Wrapping the unresolved match in
`let a = true in match a with ...` loses the located obligation entirely,
although both expressions return P and lack a consumer edge. The outer `let`
is exempted at lines 627–629. A generic callback-resolution gap does not identify
the unsupported nested result that needs proof.

Required correction: test producer identity before excluding applications;
follow the exact result path recursively and propagate its located obligations.
Keep paired direct/wrapped producer and direct/nested unsupported controls.

## P2 — complete checking still crashes on malformed embedded assemblies

The prior malformed component `value = 42`, top-level `assembly_id = []`, and
embedded `components = null` cases now return structured refusals. Invalid
byte arrays `[256]`, `[-1]`, `[true]`, and a string also refuse without crashing.

Two nearby shapes still raise exceptions from an accepted complete report:

| Alteration | Full-check result |
| --- | --- |
| `program.assembly = 42` | `AttributeError: 'int' object has no attribute 'get'` |
| `program.assembly = [1]` | `AttributeError: 'list' object has no attribute 'get'` |
| `program.assembly = []` or `null` | Structured refusal; positive control |

`validate_program_graph` accesses the embedded assembly at lines 195–201 before
the later shape guard in `check`. Required correction: validate object and
component shapes before every join/access path, returning structured errors
before unsafe operations. Add complete-check positive/negative controls.

## Independently verified improvements and retained controls

- All 43 slice 16–20 and virtual-host focused tests pass.
- Unmodified production `generate()` with a real concat call now passes full
  `check()`. Inventory and report calls carry the same physical host ID. Fresh
  checking executes the real AST helper once and AdaBasic once. The no-call
  generation/check control also passes.
- The simple selected/discarded match and try cases from slice 19 are corrected.
  Discarded let, begin, false branch, and closure no longer attach the false
  outer call. Returned sequence, simple selected branch, nested selected if,
  and commented returned sequence retain the real consumer.
- ASCII comment prefix `(* e *)` gives producer/program bytes `[16,224)`;
  non-ASCII prefix `(* é *)` gives `[17,225)`. Both now match the exact compiler
  application. Non-ASCII string-prefix controls remain correct.
- Parenthesized concat retains its exact AST producer and reconstructs. The
  discarded parenthesized concat's forged outer consumer now refuses when a
  virtual row exists. Nested discarded concat retains its exact inner producer.
- Physical `.abas` and parenthesized assembly embedded source host/span/node/
  bytes mutations and byte-field omissions now refuse. Extra source fields,
  source evidence changes, and ordinary omitted/duplicate consumer rows refuse.
- Exact split-byte separator reconstruction still agrees with OCaml. The
  resulting AdaBasic parser refusal is a language diagnostic, not an encoding
  obligation. Invalid-byte/parser obligations refuse changed host/diagnostic,
  missing, duplicate, and invented rows.
- Four A4G derived-transform rows survive both with and without a preceding
  concat. Both full reports still refuse with `missing independent replay`;
  this is extraction evidence, not transformation acceptance.
- The real parser timeout control returns timeout at 0 seconds, then accepted
  at 30 seconds. Returned-cache copy isolation passes with two actual CLI
  processes. Full check valid → altered parser → identical valid gives accept
  → refuse → accept, without cache poisoning.
- The retained tiny pinned repository generates and checks while audit hooks
  deny every Git subprocess and every source-repository file open. Fresh
  checking executes compiler-libs once and AdaBasic twice. The pinned commit is
  `6454dda56cab3235b2dc5db52161e83f0bfa95ef`. This is bounded frozen-path evidence,
  not full obligation 6 closure.

## Commands, evidence, and limits

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice20-astra-review-vrea9q4b/`.
It retains the scripts, 181 observations, raw script output, actual runnable
OCaml fixtures, and preflight identities. Tiny synthetic bundles contain 186
paths with one nonempty host. Reports use production generation. No host repair
is needed: the retained explicitly labelled repair control only reassigns the
already correct inventory host. Every adversarial full check repairs the
content digest and clears compiler/parser caches, except the labelled cache
sequence. Process counts are retained in each full-check observation.

In the unchanged candidate:

```sh
timeout --kill-after=5s 45 python3 -B -m unittest \
  fixtures.test_slice16 fixtures.test_slice17 fixtures.test_slice18 \
  fixtures.test_slice19 fixtures.test_slice20 fixtures.test_virtual_hosts -v
git diff --check ffe4ef0..9200aae
```

Both exit 0; 43 tests run in 1.362 seconds. Direct unittest invocation avoids
the Makefile's tracked helper rebuild and historical full `test_r6` setup.

Each following command exits 0 within its bound, using the evidence directory
as the script location and retaining corresponding `*.out` files:

```sh
timeout --kill-after=5s 60 python3 -B probe.py > probe.out 2>&1
timeout --kill-after=5s 60 python3 -B semantic.py > semantic.out 2>&1
timeout --kill-after=5s 60 python3 -B projections.py > projections.out 2>&1
timeout --kill-after=5s 60 python3 -B controls.py > controls.out 2>&1
timeout --kill-after=5s 60 python3 -B adjacent.py > adjacent.out 2>&1
```

These scripts record outcomes; exit 0 does not mean acceptance. Actual OCaml
subprocesses have 10-second bounds. The scripts write `results.json`; each
completed run was preserved separately before the next run.

| Evidence | SHA-256 |
| --- | --- |
| `probe.py` | `f18777634ce499f47e723acc07b3d36d0d8717ac385a61434d99df5dd12f8a14` |
| `probe-results.json` | `be0040a1e97b7c40391df95a6d43279e0d1928b0690a63695f3ceefc6d95172c` |
| `semantic.py` | `d7e02187c528f67d297d9a12e070cf15484809cac220d9bc05b14f7325b768c6` |
| `semantic-results.json` | `c2145d958118c48f090f137d853f44199c520d52832c18a0ebe8ec40fcd6ed05` |
| `projections.py` | `6a1b591a3784bd0849cbbf741bd6c2542efe87c456400652a12c4861d0dec102` |
| `projection-results.json` | `d26358350d74114c31ffe45f771092452158c12fde76fe4bddded80d61a04ac8` |
| `controls.py` | `a4b8e16ae18055f8e0a3aa48fb44102d3f3010ee4ed11808fad12a6bbc0eaed4` |
| `control-results.json` | `bc7319d5a54152b291a827dbc79277ed2114053a21a84f3c7bba2dd8c86f048a` |
| `adjacent.py` | `acb199194b6abd4d2f73de26d44dfaf49dd8347281ba9920ab77a1113732025d` |
| `adjacent-results.json` | `b5693a6e0fb7962876c5920a393ae9a161e0aa6ea7aed0b72194ccab48450abf` |
| Helper source | `1777390e0cd1056e4e0d7fb2893ab9023953b1d0afe2ceaf0dae4b2598b23d2a` |
| Helper executable | `eb40604f65a2f600aa9a55a1f43aa0b3160ee5301d7319d9c7c6c8b2bd30e3a7` |
| Actual AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

The helper source/executable hashes match the prior review's independently
rebuilt-helper evidence. No helper rebuild was needed.

The reported heavy real generation timeout at **45 seconds is inconclusive**.
It was not rerun. No full `test_r6`, broad mutation sweep, Dune, corpus,
integration, or full generation gate ran; none was leased. No performance cause
is inferred. The next useful check is the bounded paired full-check regression
suite for these specific findings on a new frozen candidate, before any broad
gate is requested.

## Next correction and unchanged boundaries

Replace generic/textual result rules with exact AST variant and result facts,
including conservative unresolved outcomes. Close every projection independently
of parser or reconstruction success. Validate shapes before graph joins. Retain
the concrete paired full-check fixtures, freeze the next candidate, and obtain
fresh independent review before requesting a serialized broad gate.

The locked target remains ordinary `VALIDATOR Claim`, explicit
`SPENDING CONTEXT Ctx`, and general typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Declarations and resolved types
supply meaning, never names. Actual CLI controls accept the legacy positive,
refuse the incomplete negative, and refuse the exact locked fixture at line 2:
`ABAS-E2101: TARGET requires a dotted target name`. This does not revise the
lock or qualify locked-language support.

All eight obligations remain explicit:

1. Virtual-host reconstruction, provenance, and independent parser rerun:
   rejected by this review.
2. Full AST evaluation and exact source reconstruction for builders,
   assemblies, generated inputs, and transformed inputs.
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
