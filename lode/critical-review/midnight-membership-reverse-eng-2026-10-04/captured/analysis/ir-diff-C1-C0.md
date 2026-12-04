# IR diff — C1-map-rw (Map<Bytes<32>,Uint<64>> ledger) vs C0-scalar-control (Cell Uint<64> ledger)

Compared: `SCRATCH/midnight-membership-re-2026-10-04/contracts/C1-map-rw/out/zkir/*.zkir` against `SCRATCH/midnight-membership-re-2026-10-04/contracts/C0-scalar-control/out/zkir/*.zkir` (JSON IR, not `.bzkir`).
Method: `diff` over `jq -S '.instructions'`, plus multiset deltas over canonical
JSON of each instruction. Each delta entry is marked **exclusive** (zero occurrences
in the other circuit) or a count **surplus** (present in both, more copies here);
idx = occurrences in the circuit named in the heading.

## Circuit-level summary

| | C1 | C0 |
|---|---|---|
| ledger | `{"exported": true, "index": 0, "key": {"length": 32, "type-name": "Bytes"}, "name": "m", "storage": "Map", "value": {"maxval": 18446744073709551615, "type-name": "Uint"}}` | `{"exported": true, "index": 0, "name": "value", "storage": "Cell", "type": {"maxval": 18446744073709551615, "type-name": "Uint"}}` |
| circuits | insert, read | write, read |
| version / do_communications_commitment | 2.0 / true (all circuits) | 2.0 / true (all circuits) |

## C1.insert vs C0.write

- header: `num_inputs` 3 vs 1; `do_communications_commitment` true vs true; `version` 2.0 vs 2.0
- instruction count: 34 vs 21
- op histogram `C1.insert`: declare_pub_input×17, load_imm×9, pi_skip×5, constrain_bits×3
- op histogram `C0.write`: declare_pub_input×11, load_imm×6, pi_skip×3, constrain_bits×1

### Multiset delta for C1.insert vs C0.write — only in C1.insert (Map version)
  - ×1 `{"bits": 248, "op": "constrain_bits", "var": 1}` (**exclusive** to this circuit; idx [1])
  - ×1 `{"bits": 64, "op": "constrain_bits", "var": 2}` (**exclusive** to this circuit; idx [2])
  - ×1 `{"bits": 8, "op": "constrain_bits", "var": 0}` (**exclusive** to this circuit; idx [0])
  - ×2 `{"count": 1, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [30, 33])
  - ×1 `{"count": 4, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [10])
  - ×1 `{"count": 5, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [27])
  - ×1 `{"count": 6, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [19])
  - ×1 `{"imm": "20", "op": "load_imm"}` (**exclusive** to this circuit; idx [12])
  - ×1 `{"imm": "70", "op": "load_imm"}` (**exclusive** to this circuit; idx [4])
  - ×1 `{"imm": "A1", "op": "load_imm"}` (**exclusive** to this circuit; idx [31])
  - ×1 `{"op": "declare_pub_input", "var": 10}` (**exclusive** to this circuit; idx [29])
  - ×1 `{"op": "declare_pub_input", "var": 11}` (**exclusive** to this circuit; idx [32])
  - ×5 `{"op": "declare_pub_input", "var": 3}` (surplus: 6 here vs 1 in the other circuit; idx [7, 8, 14, 15, 23, 24])
  - ×1 `{"op": "declare_pub_input", "var": 7}` (**exclusive** to this circuit; idx [16])
  - ×1 `{"op": "declare_pub_input", "var": 8}` (**exclusive** to this circuit; idx [22])
  - ×1 `{"op": "declare_pub_input", "var": 9}` (**exclusive** to this circuit; idx [25])

### Multiset delta for C1.insert vs C0.write — only in C0.write
  - ×1 `{"bits": 64, "op": "constrain_bits", "var": 0}` (**exclusive** to this circuit; idx [0])
  - ×1 `{"count": 1, "guard": 1, "op": "pi_skip"}` (**exclusive** to this circuit; idx [20])
  - ×2 `{"count": 5, "guard": 1, "op": "pi_skip"}` (**exclusive** to this circuit; idx [9, 17])
  - ×4 `{"op": "declare_pub_input", "var": 1}` (surplus: 5 here vs 1 in the other circuit; idx [5, 6, 7, 13, 14])

## C1.read vs C0.read

- header: `num_inputs` 2 vs 0; `do_communications_commitment` true vs true; `version` 2.0 vs 2.0
- instruction count: 29 vs 20
- op histogram `C1.read`: declare_pub_input×14, load_imm×7, pi_skip×4, constrain_bits×2, public_input×1, output×1
- op histogram `C0.read`: declare_pub_input×9, load_imm×6, pi_skip×3, public_input×1, output×1

### Multiset delta for C1.read vs C0.read — only in C1.read (Map version)
  - ×1 `{"bits": 248, "op": "constrain_bits", "var": 1}` (**exclusive** to this circuit; idx [1])
  - ×1 `{"bits": 8, "op": "constrain_bits", "var": 0}` (**exclusive** to this circuit; idx [0])
  - ×1 `{"count": 1, "guard": 2, "op": "pi_skip"}` (**exclusive** to this circuit; idx [5])
  - ×2 `{"count": 4, "guard": 2, "op": "pi_skip"}` (**exclusive** to this circuit; idx [12, 27])
  - ×1 `{"count": 5, "guard": 2, "op": "pi_skip"}` (**exclusive** to this circuit; idx [19])
  - ×1 `{"imm": "20", "op": "load_imm"}` (**exclusive** to this circuit; idx [13])
  - ×3 `{"op": "declare_pub_input", "var": 2}` (surplus: 4 here vs 1 in the other circuit; idx [9, 10, 15, 24])
  - ×1 `{"op": "declare_pub_input", "var": 4}` (surplus: 2 here vs 1 in the other circuit; idx [8, 14])
  - ×1 `{"op": "declare_pub_input", "var": 7}` (**exclusive** to this circuit; idx [26])
  - ×1 `{"op": "declare_pub_input", "var": 8}` (**exclusive** to this circuit; idx [25])
  - ×1 `{"op": "declare_pub_input", "var": 9}` (**exclusive** to this circuit; idx [23])
  - ×1 `{"op": "output", "var": 7}` (**exclusive** to this circuit; idx [28])

### Multiset delta for C1.read vs C0.read — only in C0.read
  - ×1 `{"count": 1, "guard": 0, "op": "pi_skip"}` (**exclusive** to this circuit; idx [3])
  - ×2 `{"count": 4, "guard": 0, "op": "pi_skip"}` (**exclusive** to this circuit; idx [10, 18])
  - ×2 `{"op": "declare_pub_input", "var": 0}` (surplus: 3 here vs 1 in the other circuit; idx [7, 8, 15])
  - ×1 `{"op": "output", "var": 4}` (**exclusive** to this circuit; idx [19])

### Structural alignment (C1.read vs C0.read — same circuit name)
`diff` of the two instruction lists shows C1.read keeps the whole C0.read backbone
and inserts Map-only pieces:

- Common backbone blocks: `01 30` → declares → `50 00` → declares → (`20` block, C1 only)
  → `public_input` (guard null) → `08 0C` → declares → `output`.
- Map-only at the top: `constrain_bits var0 bits=8` + `constrain_bits var1 bits=248`
  (the disclosed `k: Bytes<32>` split into two field elements; 8+248 = 256 bits).
- Map-only block: extra `load_imm "20"` + declares of the key vars (4,2,6,0,1) +
  `pi_skip guard=2 count=5` before the `public_input`.
- Every `pi_skip` carries `guard = num_inputs` (2) in C1.read vs `guard = 0` in C0.read.
- Tail `declare_pub_input` var numbers renumber (e.g. output var 7 vs 4); op-for-op
  the tail structure is identical.

### Where the read value enters as a public input
- **C1.read: `public_input` (guard `null`) at idx 20** — the looked-up value enters
  the circuit here from the public-input stream. The `output var 7` at idx 28 emits
  the typed variable declared at idx 26 (var7) after the `08 0C` reply block.
- **C0.read: same structure at `public_input` idx 11 → `output var 4` idx 19**
  (var4 declared idx 17). Relative to the circuit tail, the entry point is the same
  instruction; only indices/var numbers shift because of the Map-only blocks above.

