# `contract.midnight-exec.json` — schema v1 (Lane R)

Execution-facing IR for Lane E's generic JS executor. Derived from the same
backend AST + wire program that feed the ZKIR emitter (single source of
truth). Conformance source: compactc 0.31.1's executor
(`build/midnight-testnet-spike/compact-out-ref/contract/index.js`) and
`@midnight-ntwrk/compact-runtime@0.16.0` public APIs.

Design rules: JSON, `"execIrVersion": 1`, self-describing names, **no
string-embedded code** (upstream `pad(N,"…")`/literal strings are resolved
to typed values at emit time; unresolvable content fails closed per circuit
with `"unavailable"` + note, never guessed).

## Top level

| Field | Type | Meaning |
|---|---|---|
| `format` | `"cabol-midnight-exec-ir"` | artifact discriminator |
| `execIrVersion` | `1` | schema version |
| `target` | `"MIDNIGHT-ZKIR-V1"` | compiler target |
| `contract` / `compactContract` | string | source + compact contract names |
| `status` | `"ready"` \| `"partial"` | `partial` if any circuit unavailable |
| `descriptors` | array | descriptor table (§1) |
| `cells` | array | ledger cell layout (§2) |
| `circuits` | array | per-circuit programs (§3-§5) |
| `costModel` | object | gas semantics (§6) |
| `notes` | array | emit-time notes (all `unavailable` reasons surface here too) |

## §1 Type-descriptor tables

One entry per distinct compact type referenced by wires, cells, args, or
returns, plus one synthetic cell-index descriptor:

```json
{"id": "d0", "kind": "uint", "bits": 64, "max": "18446744073709551615",
 "compactType": "Uint<64>"}
{"id": "d1", "kind": "bytes", "length": 32, "compactType": "Bytes<32>"}
{"id": "d2", "kind": "boolean", "compactType": "Boolean"}
{"id": "d3", "kind": "field", "compactType": "Field"}
{"id": "dcell", "kind": "uint", "bits": 8, "max": "255",
{"id": "d4", "kind": "map", "compactType": "Map<Bytes<32>, Uint<64>>",
 "key": {"descriptor": "d1", "compactType": "Bytes<32>"},
 "value": {"descriptor": "d0", "compactType": "Uint<64>"}}
  Map descriptors (Lane M1/E1, 2026-10-04): `kind: "map"` with interned
  `key`/`value` sub-descriptor refs, mirroring compactc's contract-info
  ledger entry (`storage: "Map"` + key/value objects). Scalar kinds never
  carry `key`/`value`.

 "compactType": "Uint<8>", "synthetic": true,
 "note": "cell-index encoding (compactc _descriptor_9)"}
```

Lane E constructs: `uint` → `new CompactTypeUnsignedInteger(BigInt(max),
bits/8)`; `bytes` → `new CompactTypeBytes(length)`; `boolean` →
`CompactTypeBoolean`; `field` → `CompactTypeField`. Alignment and
`toValue`/`fromValue` then come from the runtime (identical to compactc's
descriptors). Composite tuple/Either descriptors are NOT nominal types:
hash sites carry ordered `(descriptor, wire)` input lists and Lane E
concatenates `toValue`s exactly as compactc's `_tuple_0.toValue` does
(verified: concat in input order). compactc's unused `_Either_0`/U128/
address descriptors are omitted (never referenced by any executor body).

## §2 Ledger cell layout

Cells in ledger-declaration order (= compactc's cell assignment; verified
against the managed reference: declaration order ⟺ export order ⟺ cell
index; groups are pre-flattened to leaves by the backend):

```json
{"index": 0, "name": "BOARD-STATUS", "compactName": "board_status",
 "descriptor": "d0",
 "initial": {"kind": "uint", "value": "0"}}
{"index": 1, "name": "CURRENT-MESSAGE", "compactName": "current_message",
 "descriptor": "d1",
 "initial": {"kind": "bytes", "hex": "00…00"}}
 "initial": {"kind": "map-initial"}}   (* map cell: empty-map constructor
  op marker — Lane M1/E1; the JS constructor replays push-key/push-newMap/ins
  (Lane M2a, landed 2026-10-04: map cells initialize like compactc's
  constructor init op program) *)

```

Initial-value resolution (from structured declaration operands, never strings):
integer → decimal string; string literal → UTF-8 right-padded with `0x00` to
the cell width; `LOW-VALUE(S)` → zeros; absent → type zero. Overlong literals
or non-literal operands fail the circuit closed (`unavailable` + note).

## §3 Per-circuit op programs

```json
{"sourceName": "POST-MESSAGE", "compactName": "post_message",
 "returnType": "[]", "returnDescriptor": null,
 "publicInputs": [
   {"name": "PASSING-MESSAGE", "compactName": "passing_message",
    "descriptor": "dmsg", "wire": "wire-0001", "order": 0}],
 "wires": [
   {"id": "wire-0001", "name": "passing_message", "type": "Bytes<64>",
    "descriptor": "dmsg", "role": "public-input", "storage": "linkage",
    "constant": null},
   {"id": "wire-0002", "name": "domain_separator", "type": "Bytes<10>",
    "descriptor": "dsep", "role": "constant", "storage": "working",
    "constant": {"kind": "bytes", "hex": "62626f6172643a706b3a"}}],
 "body": [ /* steps, execution order, §3.1 */ ],
 "transcriptOrder": [ /* §5 */ ],
 "status": "ready", "unavailable": null}
```

`publicInputs` order = argument declaration order. `wires` is the value
environment: Lane E binds public-input wires from circuit args (via
descriptors), constant wires from `constant`, and every other wire exactly
once as steps execute.

### §3.1 Steps (execution order; `if` nests)

`eval` — pure expression row (mirror of one wire expression row):
```json
{"step": "eval", "into": "wire-0017",
 "expr": {"kind": "reference", "wire": "wire-0003"}}
{"step": "eval", "into": "wire-0014",
 "expr": {"kind": "binary-op", "operator": "==", "operatorKind": "equal",
  "left": {"wire": "wire-0017"}, "right": {"wire": "wire-0016"}}}
```
Expr kinds: `reference{wire}`, `uint-literal{value}`, `boolean-literal{value}`,
`bytes-literal{hex}`, `pad-bytes{width, value:{wire}}`, `bytes-concat{parts:[{wire}…]}`,
`slice{source:{wire}, offset, width}`, `binary-op{operator, operatorKind, left, right}`,
`unary-op{operator, operand}`, `conditional{condition, then, else}` (JS-ternary
lazy semantics), `persistent-hash{inputs:[{wire, descriptor}…]}`.
Operand refs are always wires (literal rows bind their own wire first), so
evaluation is a single linear pass — no tree walking.

`query-read` — ledger read (one `dup`/`idx`/`popeq` program + `fromValue`):
```json
{"step": "query-read", "cell": 0, "descriptor": "d0", "into": "wire-0017"}
`query-map-read` — map read (Lane M1/E1; op program built and
executor-consumed since Lane M2a, 2026-10-04): one step carrying the map
cell, its descriptor, and the KEY WIRE (the key rides the transcript `Idx`
path as the disclosed gather-time value; the executor's op program is
dup/idx-field/idx-key/popeq with compactc-exact parameters; absent keys
fail closed exactly like compact-runtime: 'expected a cell, received null'):
{"step": "query-map-read", "cell": 0, "descriptor": "d4", "keyWire": "wire-0009", "into": "wire-0017"}
`query-map-insert` — map insert (Lane M1/E1; op program since Lane M2a):
key/value wires + the wire row's mapWrite metadata; op program
idx-pushPath/push/push/ins/ins-cached, then the local state mutation:
{"step": "query-map-insert", "cell": 0, "descriptor": "d4", "keyWire": "wire-0009",
 "valueWire": "wire-0021", "mapWrite": {…}, "disclosure": true}
```
Lane E emits exactly compactc's read program (path = index cell via `dcell`)
and binds the `popeq` result. One step per reference-to-ledger-wire row:
repeated reads re-query (matches compactc per-use-site queries).

`query-write` — ledger write (one `push`/`push`/`ins` program):
```json
{"step": "query-write", "cell": 0, "descriptor": "d0", "valueWire": "wire-0011"}
```

`fail` — unconditional `assert(false, 'CODE: reason')` (one per `reject` row,
normally inside an `if` arm, exactly as compactc emits it):
```json
{"step": "fail", "code": "BB-POST-001", "reason": "BOARD IS OCCUPIED"}
```

`witness` — host call (§4):
```json
{"step": "witness", "target": "GET-LOCAL-WITNESS",
 "compactTarget": "get_local_witness", "args": [],
 "into": "wire-0006", "returnType": "Bytes<32>",
 "returnDescriptor": "d1"}
```

`if` — structured branch (arm attribution via verified ir lockstep):
```json
{"step": "if", "conditionWire": "wire-0008",
 "then": [ /* steps */ ], "else": [ /* steps */ ]}
```

`assign` — working/witness env bind (ledger targets become `query-write`):
```json
{"step": "assign", "target": "derived_key", "targetWire": "wire-0007",
 "valueWire": "wire-0010", "disclosure": false}
```
`disclosure: true` is exec-neutral (no executor call observed in
conformance; carried for ZKIR-side fidelity).

`return` — output transcript + result:
```json
{"step": "return", "wire": "wire-0004", "returnType": "Bytes<32>",
 "descriptor": "d1"}
```
(`"wire": null` for unit returns.) Lane E sets
`partialProofData.output = {value: toValue(v), alignment}` (non-unit) or
`{value: [], alignment: []}` (unit), mirroring compactc.

Evaluation interleaving rule (normative): before each operation step, emit
the `eval` rows for its expression-closure (root expression ids +
transitive children, in wire evaluation order). This reproduces compactc's
execution order (reads observe prior writes).

Encounter rule for shared rows (normative): pure rows emit once globally
and are reused (observationally identical — pure evaluation is
gas/transcript-neutral). Ledger-reference rows emit FRESH per closure
encounter, because compactc re-queries per use site: the first encounter
uses the row's own output wire, later encounters use `wire#1`, `wire#2`,
… with downstream refs in that closure substituted. Fresh wires are
registered in `wires[]` as synthetic entries (same type/role/storage as
the template). A ledger row used twice *within* one closure (two parent
edges or two root occurrences) fails the circuit closed
(`exec-ir-shared-ledger-use`) — unobserved in golden families; the linear
body cannot place per-encounter copies for a single program point.

## §4 Witness invocation points

Each `witness` step records target, compact target, evaluated arg wires
(all observed calls are argless; the schema carries args positionally),
result wire + return descriptor, and its position in `body` (transcript
order, §5). Lane E must additionally push
`{value: toValue(v), alignment}` to `privateTranscriptOutputs` and update
`currentPrivateState`, exactly as compactc's `_get_local_witness_0`.

## §5 Transcript op ordering and public-input declaration order

`publicInputs[].order` = argument declaration order (the input transcript).
`transcriptOrder` lists every transcript-affecting step in execution order:
```json
{"seq": 0, "kind": "input", "wire": "wire-0001", "descriptor": "dmsg"}
{"seq": 1, "kind": "query-read", "cell": 0, "stepIndex": 3}
{"seq": 2, "kind": "witness", "compactTarget": "get_local_witness", "stepIndex": 6}
{"seq": 3, "kind": "query-write", "cell": 0, "stepIndex": 9}
{"seq": 4, "kind": "return", "stepIndex": 12}
```
(`query-read`/`query-write` append their program to `publicTranscript` with
`popeq` results filled, per `queryLedgerState`; `witness` appends to
`privateTranscriptOutputs`; `input`/`return` set the input/output legs.)

## §6 Gas/cost-relevant structure

No per-op cost table is needed: in compact-runtime 0.16.0, `gasCost`
(`{readTime, computeTime, bytesWritten, bytesDeleted}`) accrues
**exclusively** inside `queryLedgerState` via
`onchain-runtime-v3 CostModel.initialCostModel()` (`circuit-context.js`;
`persistentHash`, `toValue`/`fromValue`, comparisons are pure and
cost-free). Lane E reproduces compactc-identical `gasCost` by interpreting
`body` steps in order through the same runtime entry points. The artifact
records this as:

```json
"costModel": {"runtime": "@midnight-ntwrk/compact-runtime@0.16.0",
 "model": "onchain-runtime-v3 CostModel.initialCostModel",
 "accrual": "queryLedgerState-only",
 "note": "…"}
```

No `"unavailable"` here: the structure needed (ordered query programs) is
fully present.

## §7 `unavailable` policy

Anything the backend AST genuinely cannot provide fails the *circuit*
closed: `"status": "unavailable"`, `"unavailable": {"reason": …, "detail": …}`,
plus a top-level `notes[]` entry. Known triggers: unknown wire/expression/
operation kinds, unresolvable constants, ir/wire lockstep mismatch, `display`
and map ops (no executor mapping), overlong literals. The emitter never emits
a guessed program.

## Annotated example: `post_message` (bulletin board)

Contract: 3 cells (`board_status` u64 ← 0; `current_message` Bytes<64> ←
zeros; `author_public_key` Bytes<32> ← zeros). Circuit args:
`passing_message: Bytes<64>` → `wire-0001`. Descriptors: d0=u64, d1=b32,
d2=b64, d9=cell-index, dsep=b10.

Body (abridged to step kinds with wires):

1. `query-read cell 0 → wire-0017`        (reference-to-ledger row becomes
   the read: dup/idx[path 0]/popeq + fromValue)
2. `eval wire-0016 = uint 0`
3. `eval wire-0014 = (wire-0017 == wire-0016)`
4. `eval wire-0008 = !(wire-0014)`
5. `if wire-0008 { fail BB-POST-001: BOARD IS OCCUPIED } else {}`
   (compactc's `if (!equal(…)) assert(false, …)` as data)
6. `witness get_local_witness() → wire-0006` (+ privateTranscriptOutputs)
7. `eval wire-0015 = ref wire-0002`       (constant env copy)
8. `eval wire-0009 = ref wire-0006`       (witness env copy)
9. `eval wire-0010 = persistent-hash[(wire-0015,dsep),(wire-0009,d1)]`
10. `assign derived_key (wire-0007) = wire-0010`
11. `eval wire-0011 = uint 1`
12. `query-write cell 0 = wire-0011`
13. `eval wire-0012 = ref wire-0001`      (arg env copy)
14. `query-write cell 1 = wire-0012`
15. `eval wire-0013 = ref wire-0007`      (derived_key re-read for the write;
   the wire program re-references the value per use site)
16. `query-write cell 2 = wire-0013`
17. `return null` (unit)

Transcript order: input(wire-0001) → query-read(0) → witness →
query-write(0,1,2) → return. This is exactly compactc's
`_post_message_0` (index.js:274-327) as data.

## §3.1 note (Lane M2a, F2 semantics)

An `eval` step whose expr is a `reference` to a LEDGER-MAP wire binds a
non-readable cell reference, not a value: the wire exists for wiring
purposes (the field `Idx` folds into the consuming query-map-read /
query-map-insert step), and the executor's envGet rejects it as a value —
mirroring compactc, where map fields are never read as scalars.
