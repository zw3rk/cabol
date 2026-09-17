# AdaBasic Stage 0 R7 slice 19 — independent Astra review

**REJECT.** All 35 retained focused tests pass. Several exact slice 18 defects
are corrected. Complete checking still accepts false consumer evidence and
forged source projections. Non-ASCII comments still corrupt assembly locations.
Production generation with a call still fails its own checker. Obligation 1
remains open; obligations 2–8 remain open. This is neither full-report nor
integration acceptance.

Reviewed immutable candidate `ffe4ef0f1648ef48a55f7b5774735f03d6194f94` in
`/tmp/adabasic-stage0-r7-slice15-work`, against slice 18 `7289bbe`:
red `4ff4e39`, implementation `4ffbe7e` / `6974531`, cleanup `ffe4ef0`.
The range changes `fixtures/test_slice19.py`, `lib/checker.py`,
`lib/evaluator.py`, `lib/report.py`, and `lib/virtual_hosts.py`.
The candidate remained clean and unchanged. Controller HEAD at setup was
`78f53de5215f9bf4181fa3c60dbbb2ac36c6abe3`. Only this report is committed.

Authority read: applicable supplied and repository agent instructions; the
locked five-language goal; `STAGE0-WORK-ORDERS.md`; the Stage 0 baseline census
requirements in `IMPLEMENTATION-WORK-ORDERS.md`; Phase 8's exact AdaBasic source
and checked meaning; and the complete slice 18 rejection. No applicable
`CONTEXT.md` was found. The earlier physical duplicate-row acceptance remains
unchanged.

## P1 — unsupported AST arguments still become proven consumer edges

`virtual_hosts.py:558–580` handles application and a few textual forms, then
returns true for remaining argument kinds. The helper explicitly distinguishes
`match`, `try`, and `function`, so those kinds bypass the new bounded textual
proof. The complete checker reconstructs the same false relation.

Let `P` be the retained 167-byte legacy positive and `O` be `"ordinary text"`
(13 bytes). Real `ocaml` execution and fresh complete checks establish:

| Expression | Actual result | Claimed consumers of P | Full check |
| --- | --- | --- | --- |
| `String.length P` | 167 | `String.length` | Accept |
| `String.length (match false with true -> P \| false -> O)` | 13 | `String.length` | Accept |
| Same match with `true` | 167 | `String.length` | Accept |
| `String.length (try ignore P; O with _ -> O)` | 13 | `String.length`, `ignore` | Accept |
| `String.length (try failwith "oops" with _ -> P)` | 167 | `String.length` | Accept |
| `(fun f -> String.length (f ())) (fun () -> let unused = P in O)` | 13 | `<computed>` outer application | Accept |

These false edges have no evaluator obligation. The function case passes a
closure to the outer call, not P. The selected match/try controls show that
the missing distinction is result flow, not simply the occurrence of those
syntax forms.

The supported textual subset also drops real flows. Both
`String.length (if true then if false then O else P else O)` and
`String.length (begin ignore O; (* note *) P end)` return 167 but have no
consumer. Their full reports accept with generic unresolved-consumer gaps.
The flat first-`else` search and text handling do not establish AST semantics.

Required correction: derive result edges from exact located AST child roles.
Prove supported branches and sequence results; emit located obligations for
unsupported forms. Remove the permissive final return. Do not extend the
textual parser or function-name exclusions as a substitute for AST flow.
Retain these complete-check positive/negative pairs.

## P1 — missing virtual rows still exempt asserted projections from checking

`checker.py:165–166` skips the source-value, consumer, and assembly joins when
there is no expected virtual row. The slice 18 requirement to validate asserted
facts even when reconstruction is blocked remains unmet.

Starting from accepted complete reports, each separate mutation below still
returns `[]` after repairing the report digest:

| Canonical input | Accepted alteration |
| --- | --- |
| Physical `.abas` source | Invent embedded `source_value.host_id`, `span`, `producer_node_id`, or `value_bytes` |
| Physical `.abas` source | Replace embedded `source_value` with only its original `sha256` |
| Parenthesized concat assembly with reconstruction obligation | All five alterations above |
| Same parenthesized assembly | Invent `program.assembly_id` |
| Discarded parenthesized concat assembly | Add the real enclosing `String.length` call as its consumer |

The last control is a coherent false claim, not just an extra field:

```ocaml
let s = String.length (let unused = (String.concat "\n" [ (* P's lines *) ])
                       in "ordinary text")
```

The retained runnable fixture contains P's exact lines. Real OCaml returns 13.
The unmodified report has no consumer. Adding the real outer call's exact ID,
host, expression, hash, line, and source produces an accepted full report.
No AdaBasic subprocess runs for this blocked assembly. The obligation does
not make this invented evidence true.

Two further accepted projection escapes remain on the ordinary, fully
reconstructed concat positive:

- Replace `virtual_hosts[0].parser.diagnostic` with `"invented diagnostic"`,
  leaving its original hash. `validate_virtual_hosts` compares only selected
  parser fields and does not check the diagnostic against that hash.
- Add `producer_node_id: "invented"` to the embedded `program.assembly`.
  This extra source-evidence field is not rejected.

Required correction: define and validate every projection independently of
virtual-row availability. Apply exact variant schemas and complete canonical
joins, including missing fields, extra fields, parser payloads, and the
assembly ID link. The passing top-level assembly-table controls do not cover
the separate embedded assembly projection.

## P1 — non-ASCII comment prefixes still corrupt assembly coordinates

The new non-ASCII string-prefix control is fixed. A non-ASCII comment exposes
another coordinate error. `evaluator.py:447–448` converts positions using
comment-masked `lexical`, while `_mask_comments` replaces each character with
one ASCII space. The resulting byte count is not the original host byte count.

Both complete reports below accept:

| Prefix before the same concat | Compiler span | Program span | Program consumer |
| --- | --- | --- | --- |
| `(* e *)` plus newline | `[16,224)` | `[16,224)` | `String.concat` |
| `(* é *)` plus newline | `[17,225)` | `[16,224)` | None |

The second claimed slice starts with a space and omits the final `]`.
Its embedded producer node is null. A virtual row is nevertheless reconstructed
from the actual call, and checking accepts the inconsistent program location.
The claim is not merely an unproved parser result: AdaBasic runs once here.

Required correction: convert character positions through the original host
bytes, never through modified text. Independently join program and virtual
locations to the same AST producer and retain the ASCII/non-ASCII comment pair.

## P2 — parenthesized supported assemblies lose their exact producer

For `String.length (String.concat "\n" [ ... ])`, the compiler's concat
application span is `[22,232)`, including parentheses. Extraction emits
`[23,231)` and a null producer node because the new selection requires the
call start to equal the textual `String.concat` start (`evaluator.py:451`).
Virtual reconstruction then requires the raw operation to start with
`String.concat`, so the parenthesized operation becomes
`missing-source-operation-evidence`. Full checking accepts with zero AdaBasic
processes. A comment between `String.concat` and its arguments also leaves a
reconstruction obligation.

The earlier unparenthesized nested-discarded assembly is improved: its exact
inner span is now `[39,247)`, and only the inner producer is attached. This
does not cover the adjacent parenthesized form or a returned assembly result.

Required correction: select the producer by AST identity and callee/argument
structure, accounting for the compiler's actual node locations. Reconstruct
arguments from those nodes, not a `startswith` check on the call slice.

## P2 — production call host IDs are still missing

Unmodified production `report.generate()` on the tiny concat positive produces
an inventory call with `host_id = null/absent` and a report call with the correct
physical host. The full checker returns:

```text
call projection field host_id
report call occurrence binding
```

Adding only the inventory call's canonical host from `inventory.hosts` makes
the same report pass. `report.py` changed the report projection; it still does
not supply the required inventory projection. The new retained test calls
`_attach_calls` directly and therefore does not test this production failure.
The real no-call generate/check positive passes without repairs.

Required correction: generate the physical call host in the inventory and
retain an unmodified production generate → check test containing a real call.

## P2 — adjacent malformed assembly shapes still crash complete checking

Malformed outer bundles and the requested invalid component byte arrays now
produce structured refusals. Starting from the accepted assembly positive,
these nearby malformed evidence shapes still raise exceptions:

| Mutation | Exception |
| --- | --- |
| Component `value = 42`, valid byte array retained | `AttributeError: 'int' object has no attribute 'encode'` |
| Top-level assembly `assembly_id = []` | `TypeError: unhashable type: 'list'` |
| Embedded assembly `components = null` | `TypeError: 'NoneType' object is not iterable` |

The first occurs because the fallback argument to `dict.get` is evaluated
before the byte-array validator, even when `value_bytes` is present
(`checker.py:1000`). The other paths use unvalidated shapes in hashing and
iteration. Earlier mismatch errors do not stop later unsafe operations.

Required correction: validate table/key/component shapes before hashing,
access, encoding, or iteration; return structured errors immediately when
those operations cannot safely continue.

## Independently verified improvements and retained controls

- All 35 slice 16–19 and virtual-host focused tests pass.
- Discarded `let`, simple false branch, and discarded `begin` no longer attach
  the false outer call. Returned sequence and simple selected branch retain
  their outer consumer. Transformed arguments do not attach the outer call.
- Top-level assembly omission, duplication, invention, changed result bytes
  and hash, and changed evidence source refuse from an accepted baseline.
- Fully reconstructed assembly embedded source host/span/node/bytes, extra
  source fields, program source, source-value evidence source, and missing or
  duplicate consumer projections refuse.
- Invalid-byte and parser-failure obligation host/diagnostic mutations refuse.
  Missing, duplicate, and invented obligation rows refuse.
- Non-ASCII string prefixes now preserve the compiler span. The exact split
  separator `"\169"` with components `"CONTRACT Caf\195"` and
  `"\nEND CONTRACT"` reconstructs real OCaml's valid UTF-8 bytes. The actual
  AdaBasic diagnostic remains a language refusal, not an encoding obligation.
- Four A4G derived-transform rows survive with and without a preceding concat.
  This fixes the host-index regression. Both tiny full transformation reports
  still refuse with `missing independent replay`; this is extraction evidence,
  not full transformation acceptance.
- Outer list/string/integer bundles and malformed path/host shapes refuse.
  Byte arrays `[256]`, `[-1]`, `[true]`, and a string in place of an array refuse
  without crashing.
- Actual parser timeout 0 → timeout, timeout 30 → accepted, and returned-cache
  copy isolation pass with two real CLI processes. Complete check valid →
  altered parser → identical valid gives accept → refuse → accept. The latter
  two use the caches without poisoning the valid result.
- The retained real tiny pinned repository generates and checks successfully
  while audit hooks deny every Git subprocess and every source-repository file
  open. Fresh checking executes compiler-libs once and AdaBasic twice. This is
  bounded frozen-path evidence, not full obligation 6 closure.

## Commands, evidence, and limits

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice19-astra-review-l370mufe/`.
It retains the scripts, 125 recorded observations, raw output, actual OCaml
fixtures, and preflight identities. All semantic and projection cases use
production-generated tiny reports. Except the deliberately unmodified
production-generation controls, reports with calls receive the explicit
canonical inventory-host repair described above. Thus their positive baselines
pass before adversarial changes. No other projection repair is applied.

Each full-check probe repairs the content digest, clears compiler/parser caches,
and counts real processes, except the explicitly labelled cache sequence.
Synthetic frozen fixtures contain 186 paths with only one nonempty host.
The real tiny pinned repo remains
`6454dda56cab3235b2dc5db52161e83f0bfa95ef` from the slice 17 evidence.

In the unchanged candidate:

```sh
timeout --kill-after=5s 45 python3 -B -m unittest \
  fixtures.test_slice16 fixtures.test_slice17 fixtures.test_slice18 \
  fixtures.test_slice19 fixtures.test_virtual_hosts -v
git diff --check 7289bbe..ffe4ef0
```

Both exit 0; 35 tests run in 0.513 seconds. Direct unittest invocation avoids
the Makefile's tracked helper rebuild and historical full `test_r6` setup.

The following commands, using the evidence directory as their script location,
all exit 0 within their bounds:

```sh
timeout --kill-after=5s 60 python3 -B probe.py > probe.out 2>&1
timeout --kill-after=5s 60 python3 -B projections.py > projections.out 2>&1
timeout --kill-after=5s 60 python3 -B controls.py > controls.out 2>&1
```

These scripts record outcomes; exit 0 is not a semantic acceptance verdict.
Actual OCaml subprocesses have 10-second bounds. The scripts write their current
observations to `results.json`; retained results are separated as
`probe-results.json`, `projection-results.json`, and `control-results.json`.
The compiler helper source and executable hashes match the slice 18 review's
independently rebuilt-helper evidence; no rebuild was needed here.

| Evidence | SHA-256 |
| --- | --- |
| `probe.py` | `07a3e16ce85518cd6dc00b15584a6c709d491021db77be85269da9853c1e7eb3` |
| `probe-results.json` | `8006b9856c52ac86ea38e0e74a2a4cd086deb0b593b56feb30a71abc6cbc7a76` |
| `projections.py` | `6a1b591a3784bd0849cbbf741bd6c2542efe87c456400652a12c4861d0dec102` |
| `projection-results.json` | `e68a9a1f5b008345678cabc490fa3c0f7b2a751bfef4055421ba6d8624bf7db8` |
| `controls.py` | `a4b8e16ae18055f8e0a3aa48fb44102d3f3010ee4ed11808fad12a6bbc0eaed4` |
| `control-results.json` | `1621792e6041fd2f03ada38b9015813577e6d1f81d5914a3815068cd04c026c1` |
| Helper source | `1777390e0cd1056e4e0d7fb2893ab9023953b1d0afe2ceaf0dae4b2598b23d2a` |
| Helper executable | `eb40604f65a2f600aa9a55a1f43aa0b3160ee5301d7319d9c7c6c8b2bd30e3a7` |
| Actual AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

The reported full pinned generation timeout at 120 seconds is **inconclusive**.
It was not rerun. No full `test_r6`, broad mutation sweep, Dune, corpus,
integration, or full generation gate ran. None was authorized without a
controller lease. No performance cause is inferred from that timeout.

## Next correction and unchanged boundaries

First fix production inventory call hosts and retain a real generate/check
positive. Then replace textual containment/flow with exact AST result and
producer relations; validate all projections even for blocked virtual inputs;
use original host byte coordinates; and validate malformed shapes before use.
Add paired complete-check tests for the concrete cases above. Freeze the next
candidate and obtain fresh review before requesting a serialized broad gate.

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
