# IR diff — C3-absent-read (Map ledger, seed + lookup of absent key) vs C0-scalar-control (Cell ledger)

Compared: `SCRATCH/midnight-membership-re-2026-10-04/contracts/C3-absent-read/out/zkir/*.zkir` against `SCRATCH/midnight-membership-re-2026-10-04/contracts/C0-scalar-control/out/zkir/*.zkir` (JSON IR, not `.bzkir`).
Method: `diff` over `jq -S '.instructions'`, plus multiset deltas over canonical
JSON of each instruction. Each delta entry is marked **exclusive** (zero occurrences
in the other circuit) or a count **surplus** (present in both, more copies here);
idx = occurrences in the circuit named in the heading.

## Circuit-level summary

| | C3 | C0 |
|---|---|---|
| ledger | `{"exported": true, "index": 0, "key": {"length": 32, "type-name": "Bytes"}, "name": "m", "storage": "Map", "value": {"maxval": 18446744073709551615, "type-name": "Uint"}}` | `{"exported": true, "index": 0, "name": "value", "storage": "Cell", "type": {"maxval": 18446744073709551615, "type-name": "Uint"}}` |
| circuits | seed, read_absent | write, read |
| version / do_communications_commitment | 2.0 / true (all circuits) | 2.0 / true (all circuits) |

## C3.seed vs C0.write

- header: `num_inputs` 2 vs 1; `do_communications_commitment` true vs true; `version` 2.0 vs 2.0
- instruction count: 33 vs 21
- op histogram `C3.seed`: declare_pub_input×17, load_imm×9, pi_skip×5, constrain_bits×2
- op histogram `C0.write`: declare_pub_input×11, load_imm×6, pi_skip×3, constrain_bits×1

### Multiset delta for C3.seed vs C0.write — only in C3.seed (Map version)
  - ×1 `{"bits": 248, "op": "constrain_bits", "var": 1}` (**exclusive** to this circuit; idx [1])
  - ×1 `{"bits": 8, "op": "constrain_bits", "var": 0}` (**exclusive** to this circuit; idx [0])
  - ×2 `{"count": 1, "guard": 2, "op": "pi_skip"}` (**exclusive** to this circuit; idx [29, 32])
  - ×1 `{"count": 4, "guard": 2, "op": "pi_skip"}` (**exclusive** to this circuit; idx [9])
  - ×1 `{"count": 5, "guard": 2, "op": "pi_skip"}` (**exclusive** to this circuit; idx [26])
  - ×1 `{"count": 6, "guard": 2, "op": "pi_skip"}` (**exclusive** to this circuit; idx [18])
  - ×1 `{"imm": "20", "op": "load_imm"}` (**exclusive** to this circuit; idx [11])
  - ×1 `{"imm": "70", "op": "load_imm"}` (**exclusive** to this circuit; idx [3])
  - ×1 `{"imm": "A1", "op": "load_imm"}` (**exclusive** to this circuit; idx [30])
  - ×1 `{"op": "declare_pub_input", "var": 10}` (**exclusive** to this circuit; idx [31])
  - ×6 `{"op": "declare_pub_input", "var": 2}` (surplus: 7 here vs 1 in the other circuit; idx [6, 7, 13, 14, 22, 23, 25])
  - ×1 `{"op": "declare_pub_input", "var": 7}` (**exclusive** to this circuit; idx [21])
  - ×1 `{"op": "declare_pub_input", "var": 8}` (**exclusive** to this circuit; idx [24])
  - ×1 `{"op": "declare_pub_input", "var": 9}` (**exclusive** to this circuit; idx [28])

### Multiset delta for C3.seed vs C0.write — only in C0.write
  - ×1 `{"bits": 64, "op": "constrain_bits", "var": 0}` (**exclusive** to this circuit; idx [0])
  - ×1 `{"count": 1, "guard": 1, "op": "pi_skip"}` (**exclusive** to this circuit; idx [20])
  - ×2 `{"count": 5, "guard": 1, "op": "pi_skip"}` (**exclusive** to this circuit; idx [9, 17])
  - ×4 `{"op": "declare_pub_input", "var": 1}` (surplus: 5 here vs 1 in the other circuit; idx [5, 6, 7, 13, 14])

## C3.read_absent vs C0.read

- header: `num_inputs` 2 vs 0; `do_communications_commitment` true vs true; `version` 2.0 vs 2.0
- instruction count: 29 vs 20
- op histogram `C3.read_absent`: declare_pub_input×14, load_imm×7, pi_skip×4, constrain_bits×2, public_input×1, output×1
- op histogram `C0.read`: declare_pub_input×9, load_imm×6, pi_skip×3, public_input×1, output×1

### Multiset delta for C3.read_absent vs C0.read — only in C3.read_absent (Map version)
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

### Multiset delta for C3.read_absent vs C0.read — only in C0.read
  - ×1 `{"count": 1, "guard": 0, "op": "pi_skip"}` (**exclusive** to this circuit; idx [3])
  - ×2 `{"count": 4, "guard": 0, "op": "pi_skip"}` (**exclusive** to this circuit; idx [10, 18])
  - ×2 `{"op": "declare_pub_input", "var": 0}` (surplus: 3 here vs 1 in the other circuit; idx [7, 8, 15])
  - ×1 `{"op": "output", "var": 4}` (**exclusive** to this circuit; idx [19])

### Structural notes
- **C3.read_absent is byte-identical to C1.read** — verified: `diff` of
  `jq -S .instructions` and of `jq -S 'del(.instructions)'` both report no differences
  (`contracts/C1-map-rw/out/zkir/read.zkir` vs `contracts/C3-absent-read/out/zkir/read_absent.zkir`).
  The IR is independent of whether the looked-up key is present at runtime.
- **C3.seed vs C1.insert** (both Map writes) differ only by: C1.insert has the extra
  `constrain_bits var2 bits=64` (its `v` argument is disclosed; C3.seed inserts the
  literal `1`), which shifts all later `declare_pub_input` var numbers by 1, and
  `pi_skip` guard 3 vs 2 (= num_inputs). No other differences (`diff` run this session).
- C3.seed vs C0.write: same Map-write signature as C1.insert — `70 / 10 20 / 11 08 /
  91 / A1` imm blocks and `constrain_bits 8 + 248` at the top, all absent from C0.

### Where the read value enters as a public input
- **C3.read_absent: `public_input` (guard `null`) at idx 20**, consumed by
  `output var 7` at idx 28 (var7 declared idx 26) — identical to C1.read.
- **C0.read: `public_input` idx 11 → `output var 4` idx 19.**

