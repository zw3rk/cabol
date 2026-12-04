# contract-info.json diff — C1/C2/C3 (Map ledgers) vs C0 (Cell ledger)

Sources read (jq):
- `SCRATCH/midnight-membership-re-2026-10-04/contracts/C0-scalar-control/out/compiler/contract-info.json`
- `SCRATCH/midnight-membership-re-2026-10-04/contracts/C1-map-rw/out/compiler/contract-info.json`
- `SCRATCH/midnight-membership-re-2026-10-04/contracts/C2-member-guard/out/compiler/contract-info.json`
- `SCRATCH/midnight-membership-re-2026-10-04/contracts/C3-absent-read/out/compiler/contract-info.json`

## Common header (identical in all four)
```json
{
  "compiler-version": "0.31.1",
  "language-version": "0.23.0",
  "runtime-version": "0.16.0"
}
```
- `witnesses`: `[]` and `contracts`: `[]` in all four.
- All circuits in all four: `"pure": false, "proof": true`.

## Ledger section
### C0 (`C0-scalar-control`)
```json
[
  {
    "name": "value",
    "index": 0,
    "exported": true,
    "storage": "Cell",
    "type": {
      "type-name": "Uint",
      "maxval": 18446744073709551615
    }
  }
]
```
### C1 (`C1-map-rw`)
```json
[
  {
    "name": "m",
    "index": 0,
    "exported": true,
    "storage": "Map",
    "key": {
      "type-name": "Bytes",
      "length": 32
    },
    "value": {
      "type-name": "Uint",
      "maxval": 18446744073709551615
    }
  }
]
```
### C2 (`C2-member-guard`)
```json
[
  {
    "name": "m",
    "index": 0,
    "exported": true,
    "storage": "Map",
    "key": {
      "type-name": "Bytes",
      "length": 32
    },
    "value": {
      "type-name": "Uint",
      "maxval": 18446744073709551615
    }
  }
]
```
### C3 (`C3-absent-read`)
```json
[
  {
    "name": "m",
    "index": 0,
    "exported": true,
    "storage": "Map",
    "key": {
      "type-name": "Bytes",
      "length": 32
    },
    "value": {
      "type-name": "Uint",
      "maxval": 18446744073709551615
    }
  }
]
```

| field | C0-scalar-control | C1-map-rw | C2-member-guard | C3-absent-read |
|---|---|---|---|---|
| `name` | value | m | m | m |
| `index` | 0 | 0 | 0 | 0 |
| `exported` | true | true | true | true |
| `storage` | Cell | Map | Map | Map |
| `type` (Cell) | `Uint<64>` maxval=18446744073709551615 | n/a | n/a | n/a |
| `key` (Map) | n/a | `Bytes<32>` | `Bytes<32>` | `Bytes<32>` |
| `value` (Map) | n/a | `Uint<64>` | `Uint<64>` | `Uint<64>` |

Exact deltas:

- **C1 vs C0** — ledger: `storage` `"Map"` vs `"Cell"`; Map entries carry `key`/`value`
  object fields (`key: Bytes len 32`, `value: Uint maxval 2^64-1`) where C0 carries a
  single `type` field (`Uint maxval 2^64-1`); `name` `m` vs `value`; `index` 0 and
  `exported: true` equal in both.
- **C2 vs C0** — ledger identical to C1 vs C0 (same Map shape; name `m`).
- **C3 vs C0** — ledger identical to C1 vs C0 (same Map shape; name `m`).
- C1, C2, C3 ledger sections are byte-equal to each other
  (`diff` of the `ledger` arrays: no differences).

## Circuit list
### C0
- `write(v: {"maxval": 18446744073709551615, "type-name": "Uint"}) -> {"type-name": "Tuple", "types": []}`  (pure=False, proof=True)
- `read((none)) -> {"maxval": 18446744073709551615, "type-name": "Uint"}`  (pure=False, proof=True)
### C1
- `insert(k: {"length": 32, "type-name": "Bytes"}, v: {"maxval": 18446744073709551615, "type-name": "Uint"}) -> {"type-name": "Tuple", "types": []}`  (pure=False, proof=True)
- `read(k: {"length": 32, "type-name": "Bytes"}) -> {"maxval": 18446744073709551615, "type-name": "Uint"}`  (pure=False, proof=True)
### C2
- `guarded_insert(k: {"length": 32, "type-name": "Bytes"}, v: {"maxval": 18446744073709551615, "type-name": "Uint"}) -> {"type-name": "Tuple", "types": []}`  (pure=False, proof=True)
### C3
- `seed(k: {"length": 32, "type-name": "Bytes"}) -> {"type-name": "Tuple", "types": []}`  (pure=False, proof=True)
- `read_absent(k: {"length": 32, "type-name": "Bytes"}) -> {"maxval": 18446744073709551615, "type-name": "Uint"}`  (pure=False, proof=True)

| | C0 | C1 | C2 | C3 |
|---|---|---|---|---|
| circuit names | write, read | insert, read | guarded_insert | seed, read_absent |
| argument sets | `v:Uint<64>` / none | `k:Bytes<32>,v:Uint<64>` / `k:Bytes<32>` | `k:Bytes<32>,v:Uint<64>` | `k:Bytes<32>` / `k:Bytes<32>` |
| result types | `[]` / `Uint<64>` | `[]` / `Uint<64>` | `[]` | `[]` / `Uint<64>` |

Map-vs-C0 circuit deltas:
- C1 vs C0: `write`→`insert` gains the `k: Bytes<32>` argument; `read` gains it too.
  Result types unchanged (`[]` for the writer, `Uint<64>` for the reader).
- C2 vs C0: single circuit `guarded_insert(k, v) -> []`; argument types equal C1.insert.
- C3 vs C0: `seed(k) -> []` (only the key is an argument; the value is the literal `1`),
  `read_absent(k) -> Uint<64>` argument/result types equal C1.read.
