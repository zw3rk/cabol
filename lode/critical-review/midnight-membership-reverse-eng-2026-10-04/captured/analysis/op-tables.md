# Op tables — gather ops emitted by compactc 0.31.1 (midnight-membership re, 2026-10-04)

Extracted from the four compiled contracts under
`SCRATCH/midnight-membership-re-2026-10-04/contracts/*/out/contract/index.js`
(compactc **0.31.1**, language **0.23.0**, runtime **0.16.0** — per each
contract's `out/compiler/contract-info.json`). Every `__compactRuntime.queryLedgerState`
call site is tabulated. Coverage was verified by running, from the repo root:

```
grep -n "queryLedgerState" SCRATCH/midnight-membership-re-2026-10-04/contracts/*/out/contract/index.js
# C0: 154,172,185,214   C1: 173,192,212,251,273,299,328
# C2: 135,154,171,210,232,258,287   C3: 165,185,205,244,266,292,321   (4/7/7/7 sites)
grep -n "{ dup:\|{ idx:\|{ popeq:\|{ push:\|{ ins:" …            (every op object listed)
grep -n "'size'" / "'member'" / "'eq'" …                          (bare-string ops: accessors + C2 guard only)
```

All parameters below are verbatim from the emitted JS (whitespace-collapsed).
Machine-readable version: `op-tables.json` (same directory).

## Descriptor legend (per contract, from `index.js` header)

| Contract | Descriptor | Verbatim definition | Type |
|---|---|---|---|
| C0 | `_descriptor_0` | `new __compactRuntime.CompactTypeUnsignedInteger(18446744073709551615n, 8)` | `Uint<64>` |
| C0/C1/C2/C3 | `_descriptor_6` | `new __compactRuntime.CompactTypeUnsignedInteger(255n, 1)` | `Uint<8>` (ledger field-index literal `0n`) |
| C1/C2/C3 | `_descriptor_0` | `new __compactRuntime.CompactTypeBytes(32)` | `Bytes<32>` |
| C1/C2/C3 | `_descriptor_1` | `new __compactRuntime.CompactTypeUnsignedInteger(18446744073709551615n, 8)` | `Uint<64>` |

All four contracts declare their ledger field at **index 0**: C0 `value: Uint<64>` (Cell);
C1/C2/C3 `m: Map<Bytes<32>, Uint<64>>`.

## Initial state (constructor / `initialState`)

All state starts as `StateValue.newArray().arrayPush(StateValue.newNull())`, then one
`queryLedgerState` block seeds the single ledger field (all at array index 0 of the state array):

**Scalar cell (C0, `index.js:154-163`)** — `push key; push value cell; ins`:

| # | op | verbatim parameters |
|---|---|---|
| 1 | `push` | `{ storage: false, value: StateValue.newCell({ value: _descriptor_6.toValue(0n), … }).encode() }` — key cell, `Uint<8>` literal `0n` |
| 2 | `push` | `{ storage: true, value: StateValue.newCell({ value: _descriptor_0.toValue(0n), … }).encode() }` — value cell, `Uint<64>` literal `0n` |
| 3 | `ins` | `{ cached: false, n: 1 }` |

**Map field (C1 `index.js:176-183`, C2 `index.js:138-145`, C3 `index.js:168-175` — byte-identical in all three)** — `push key; push empty map; ins`:

| # | op | verbatim parameters |
|---|---|---|
| 1 | `push` | `{ storage: false, value: StateValue.newCell({ value: _descriptor_6.toValue(0n), … }).encode() }` — key cell, `Uint<8>` literal `0n` |
| 2 | `push` | `{ storage: true, value: StateValue.newMap(new StateMap()).encode() }` — empty `StateMap` |
| 3 | `ins` | `{ cached: false, n: 1 }` |

So the map-vs-scalar difference at construction is only the pushed storage operand:
a `Uint<64>` **cell** `0n` for the scalar ledger field vs. an **empty `newMap()`** for the
map field. Neither initial-state shape is in the controller prototype list (recorded as
new shapes / anomalies 1 and 4 in `op-tables.json`).

---

## C0-scalar-control (`ledger value: Uint<64>`) — `out/contract/index.js`

### Circuit `write` (`_write_0`, index.js:172-181) — shape: **scalar write (ANOMALY: not in controller shape list)**

| # | op | verbatim parameters |
|---|---|---|
| 1 | `push` | `{ storage: false, value: newCell({ value: _descriptor_6.toValue(0n)…}).encode() }` — key cell `Uint<8>` `0n` |
| 2 | `push` | `{ storage: true, value: newCell({ value: _descriptor_0.toValue(v_0)…}).encode() }` — value cell `Uint<64>` = arg `v_0` |
| 3 | `ins` | `{ cached: false, n: 1 }` |

One-liner: **push; push; ins{cached:false,n:1}** — *no* `idx{pushPath:true}` prefix and *no*
trailing `ins{cached:true}`, unlike the map insert shape.

### Circuit `read` (`_read_0`, index.js:185-196) — shape: **scalar read ✓ (matches controller prototype)**

| # | op | verbatim parameters |
|---|---|---|
| 1 | `dup` | `{ n: 0 }` |
| 2 | `idx` | `{ cached: false, pushPath: false, path: [{ tag: 'value', value: { value: _descriptor_6.toValue(0n), alignment: … } }] }` — field index `0n` (`Uint<8>`) |
| 3 | `popeq` | `{ cached: false, result: undefined }` |

One-liner: **dup{n:0}; idx{path:[value 0n]}; popeq{cached:false}**

### Accessor `ledger().value` getter (index.js:214-225) — *accessor* — shape: **scalar read ✓**

Ops identical to circuit `read` (dup{n:0}; idx{path:[value 0n]}; popeq{cached:false}), at
index.js:217 / 218-223 / 224-225. Result decoded `_descriptor_0.fromValue(...).value`.

---

## C1-map-rw (`ledger m: Map<Bytes<32>, Uint<64>>`) — `out/contract/index.js`

### Circuit `insert` (`_insert_0`, index.js:192-208) — shape: **insert ✓ (matches controller prototype)**

| # | op | verbatim parameters |
|---|---|---|
| 1 | `idx` | `{ cached: false, pushPath: true, path: [{ tag: 'value', value: { value: _descriptor_6.toValue(0n), … } }] }` — field index `0n` |
| 2 | `push` | `{ storage: false, value: newCell({ value: _descriptor_0.toValue(k_0)…}).encode() }` — key cell `Bytes<32>` = arg `k_0` |
| 3 | `push` | `{ storage: true, value: newCell({ value: _descriptor_1.toValue(v_0)…}).encode() }` — value cell `Uint<64>` = arg `v_0` |
| 4 | `ins` | `{ cached: false, n: 1 }` |
| 5 | `ins` | `{ cached: true, n: 1 }` |

One-liner: **idx{pushPath:true,path:[value 0n]}; push{key}; push{value}; ins{cached:false,n:1}; ins{cached:true,n:1}**

### Circuit `read` (`_read_0`, index.js:212-229) — shape: **map read ✓ (matches controller prototype)**

| # | op | verbatim parameters |
|---|---|---|
| 1 | `dup` | `{ n: 0 }` |
| 2 | `idx` | `{ cached: false, pushPath: false, path: [{ tag: 'value', value: { value: _descriptor_6.toValue(0n), … } }] }` — field index `0n` |
| 3 | `idx` | `{ cached: false, pushPath: false, path: [{ tag: 'value', value: { value: _descriptor_0.toValue(k_0), … } }] }` — key = arg `k_0` (`Bytes<32>`) |
| 4 | `popeq` | `{ cached: false, result: undefined }` |

One-liner: **dup{n:0}; idx{path:[value 0n]}; idx{path:[value k_0]}; popeq{cached:false}**

### Accessors for map `m` (auto-generated, `ledger()` at index.js:232-356) — *accessors*

**`m.isEmpty` (index.js:251-267) — ANOMALY: new shape**

| # | op | verbatim parameters |
|---|---|---|
| 1 | `dup` | `{ n: 0 }` |
| 2 | `idx` | `{ cached: false, pushPath: false, path: [value 0n] }` |
| 3 | `'size'` | bare string op |
| 4 | `push` | `{ storage: false, value: newCell({ value: _descriptor_1.toValue(0n)…}).encode() }` — `Uint<64>` `0n` |
| 5 | `'eq'` | bare string op |
| 6 | `popeq` | `{ cached: true, result: undefined }` |

**`m.size` (index.js:273-285) — ANOMALY: new shape**

| # | op | verbatim parameters |
|---|---|---|
| 1 | `dup` | `{ n: 0 }` |
| 2 | `idx` | `{ cached: false, pushPath: false, path: [value 0n] }` |
| 3 | `'size'` | bare string op |
| 4 | `popeq` | `{ cached: true, result: undefined }` |

**`m.member` (index.js:299-314) — shape: member check ✓ (matches controller prototype)**

| # | op | verbatim parameters |
|---|---|---|
| 1 | `dup` | `{ n: 0 }` |
| 2 | `idx` | `{ cached: false, pushPath: false, path: [value 0n] }` |
| 3 | `push` | `{ storage: false, value: newCell({ value: _descriptor_0.toValue(key_0)…}).encode() }` — key cell = accessor arg `key_0` |
| 4 | `'member'` | bare string op |
| 5 | `popeq` | `{ cached: true, result: undefined }` |

**`m.lookup` (index.js:328-345) — shape: map read ✓** — op SEQUENCE identical
to circuit `read` (dup{n:0}; idx{path:[value 0n]}; idx{path:[value key_0]};
popeq{cached:false}); not byte-identical (accessor binds argument `key_0`,
circuit binds `k_0`) — corrected per reviews/verify-op-tables.md.

**`m[Symbol.iterator]` ("iter", index.js:347-353) — ANOMALY: zero transcript ops** — reads
`state.asArray()[0]` / `.asMap()` directly instead of calling `queryLedgerState`.

---

## C2-member-guard (`ledger m: Map<Bytes<32>, Uint<64>>`) — `out/contract/index.js`

### Circuit `guarded_insert` (`_guarded_insert_0`, index.js:153-189) — TWO queryLedgerState blocks

**Block 1/2 — member guard (index.js:154-170) — shape: member check ✓ (matches controller prototype)**
Wrapped verbatim in `__compactRuntime.assert(!_descriptor_2.fromValue( <this block> ).value, 'key exists')`
— the `!` negation happens in JS around the call, not as a transcript op.

| # | op | verbatim parameters |
|---|---|---|
| 1 | `dup` | `{ n: 0 }` |
| 2 | `idx` | `{ cached: false, pushPath: false, path: [value 0n] }` |
| 3 | `push` | `{ storage: false, value: newCell({ value: _descriptor_0.toValue(k_0)…}).encode() }` — key cell = arg `k_0` |
| 4 | `'member'` | bare string op (index.js:167) |
| 5 | `popeq` | `{ cached: true, result: undefined }` |

**Block 2/2 — insert (index.js:171-187) — shape: insert ✓** — ops byte-identical to C1
`insert`: idx{cached:false, pushPath:true, path:[value 0n]}; push{storage:false, key k_0};
push{storage:true, value v_0}; ins{cached:false,n:1}; ins{cached:true,n:1}.

One-liner: **dup; idx; push; 'member'; popeq{cached:true} ‖ idx; push; push; ins{cached:false}; ins{cached:true}**

### Accessors for map `m` (auto-generated, index.js:204-314) — *accessors*

Byte-identical to the C1 accessor set (same lines shifted):
`m.isEmpty` (210-226, ANOMALY shape with `'size'`+`'eq'`),
`m.size` (232-244, ANOMALY shape with `'size'`),
`m.member` (258-273, member check ✓),
`m.lookup` (287-304, map read ✓),
`m[Symbol.iterator]` (306-312, **zero ops** — direct `state.asArray()[0]` read).

---

## C3-absent-read (`ledger m: Map<Bytes<32>, Uint<64>>`) — `out/contract/index.js`

### Circuit `seed` (`_seed_0`, index.js:185-201) — shape: **insert ✓ (matches controller prototype)**

| # | op | verbatim parameters |
|---|---|---|
| 1 | `idx` | `{ cached: false, pushPath: true, path: [value 0n] }` |
| 2 | `push` | `{ storage: false, value: newCell({ value: _descriptor_0.toValue(k_0)…}).encode() }` — key cell = arg `k_0` |
| 3 | `push` | `{ storage: true, value: newCell({ value: _descriptor_1.toValue(tmp_0)…}).encode() }` — value cell = constant `tmp_0 = 1n` (index.js:184) |
| 4 | `ins` | `{ cached: false, n: 1 }` |
| 5 | `ins` | `{ cached: true, n: 1 }` |

One-liner: **idx{pushPath:true,path:[value 0n]}; push{key}; push{value 1n}; ins{cached:false,n:1}; ins{cached:true,n:1}**

### Circuit `read_absent` (`_read_absent_0`, index.js:205-222) — shape: **map read ✓**

| # | op | verbatim parameters |
|---|---|---|
| 1 | `dup` | `{ n: 0 }` |
| 2 | `idx` | `{ cached: false, pushPath: false, path: [value 0n] }` |
| 3 | `idx` | `{ cached: false, pushPath: false, path: [value k_0] }` — key = arg `k_0` (`Bytes<32>`) |
| 4 | `popeq` | `{ cached: false, result: undefined }` |

One-liner: **dup{n:0}; idx{path:[value 0n]}; idx{path:[value k_0]}; popeq{cached:false}**

### Accessors for map `m` (auto-generated, index.js:238-348) — *accessors*

Byte-identical to the C1 accessor set:
`m.isEmpty` (244-260, ANOMALY shape), `m.size` (266-278, ANOMALY shape),
`m.member` (292-307, member check ✓), `m.lookup` (321-338, map read ✓),
`m[Symbol.iterator]` (340-346, **zero ops**).

---

## Shape classification vs. the controller prototype list

| Prototype shape | Found? | Instances (index.js line refs) |
|---|---|---|
| map read = dup; idx{path:[field]}; idx{path:[key]}; popeq{cached:false} | ✓ exact | C1 read 215-229; C3 read_absent 208-222; C1/C2/C3 `lookup` 331-345 / 290-304 / 324-338 |
| member check = dup; idx{path:[field]}; push{storage:false,key}; 'member'; popeq{cached:true} | ✓ exact | C2 guard block 157-169; C1/C2/C3 `member` 302-314 / 261-273 / 295-307 |
| insert = idx{pushPath:true,path:[field]}; push key; push value; ins{cached:false}; ins{cached:true} | ✓ exact | C1 insert 195-208; C2 block 2 174-187; C3 seed 188-201 |
| scalar read = dup; idx{path:[field]}; popeq | ✓ exact | C0 read 188-196; C0 `ledger().value` 217-225 |

Shapes **not** in the prototype list (see anomalies in `op-tables.json`):

1. **Scalar write** (C0 `write`, 172-181): `push{storage:false,key}; push{storage:true,value}; ins{cached:false,n:1}` — no `idx{pushPath:true}`, no `ins{cached:true}`.
2. **Initial-state scalar cell** (C0, 154-163): `push key 0n; push value cell 0n; ins{cached:false,n:1}`.
3. **Initial-state map field** (C1/C2/C3): `push key 0n; push newMap(); ins{cached:false,n:1}`.
4. **`size` accessor** (C1/C2/C3): `dup; idx{path:[field]}; 'size'; popeq{cached:true}` — new bare-string op `'size'`.
5. **`isEmpty` accessor** (C1/C2/C3): `dup; idx{path:[field]}; 'size'; push{storage:false, cell Uint<64> 0n}; 'eq'; popeq{cached:true}` — new bare-string ops `'size'` and `'eq'`.
6. **`iter` accessor** (C1/C2/C3 `[Symbol.iterator]`): emits **no transcript ops**; reads `state.asArray()[0].asMap()` directly.

Cross-cutting invariants observed in all 28 blocks: ledger field index is always `0n`
encoded as `Uint<8>` (`_descriptor_6.toValue(0n)`); `dup` is always `n:0`; every `idx` is
`cached:false` (with explicit `pushPath`); `popeq` is `cached:false` for value-producing
lookups and `cached:true` for boolean/accessor results (member/size/isEmpty/C2 guard);
every map `insert` ends `ins{cached:false,n:1}` then `ins{cached:true,n:1}` while the
scalar write has only `ins{cached:false,n:1}`; the C2 `assert(!…)` negation is JS wrapper
code around the unmodified member-check transcript (no assert/not op exists).
