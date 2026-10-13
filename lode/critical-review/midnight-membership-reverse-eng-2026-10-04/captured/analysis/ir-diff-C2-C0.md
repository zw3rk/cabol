# IR diff — C2-member-guard (Map ledger, assert !member + insert) vs C0-scalar-control (Cell ledger)

Compared: `SCRATCH/midnight-membership-re-2026-10-04/contracts/C2-member-guard/out/zkir/*.zkir` against `SCRATCH/midnight-membership-re-2026-10-04/contracts/C0-scalar-control/out/zkir/*.zkir` (JSON IR, not `.bzkir`).
Method: `diff` over `jq -S '.instructions'`, plus multiset deltas over canonical
JSON of each instruction. Each delta entry is marked **exclusive** (zero occurrences
in the other circuit) or a count **surplus** (present in both, more copies here);
idx = occurrences in the circuit named in the heading.

## Circuit-level summary

| | C2 | C0 |
|---|---|---|
| ledger | `{"exported": true, "index": 0, "key": {"length": 32, "type-name": "Bytes"}, "name": "m", "storage": "Map", "value": {"maxval": 18446744073709551615, "type-name": "Uint"}}` | `{"exported": true, "index": 0, "name": "value", "storage": "Cell", "type": {"maxval": 18446744073709551615, "type-name": "Uint"}}` |
| circuits | guarded_insert | write, read |
| version / do_communications_commitment | 2.0 / true (all circuits) | 2.0 / true (all circuits) |

## C2.guarded_insert vs C0.write

- header: `num_inputs` 3 vs 1; `do_communications_commitment` true vs true; `version` 2.0 vs 2.0
- instruction count: 62 vs 21
- op histogram `C2.guarded_insert`: declare_pub_input×33, load_imm×13, pi_skip×10, constrain_bits×3, public_input×1, cond_select×1, assert×1
- op histogram `C0.write`: declare_pub_input×11, load_imm×6, pi_skip×3, constrain_bits×1

### Multiset delta for C2.guarded_insert vs C0.write — only in C2.guarded_insert (Map version)
  - ×1 `{"a": 6, "b": 3, "bit": 10, "op": "cond_select"}` (**exclusive** to this circuit; idx [33])
  - ×1 `{"bits": 248, "op": "constrain_bits", "var": 1}` (**exclusive** to this circuit; idx [1])
  - ×1 `{"bits": 64, "op": "constrain_bits", "var": 2}` (**exclusive** to this circuit; idx [2])
  - ×1 `{"bits": 8, "op": "constrain_bits", "var": 0}` (**exclusive** to this circuit; idx [0])
  - ×1 `{"cond": 12, "op": "assert"}` (**exclusive** to this circuit; idx [34])
  - ×4 `{"count": 1, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [6, 25, 58, 61])
  - ×3 `{"count": 4, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [13, 32, 40])
  - ×1 `{"count": 5, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [55])
  - ×2 `{"count": 6, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [22, 47])
  - ×1 `{"guard": null, "op": "public_input"}` (**exclusive** to this circuit; idx [26])
  - ×1 `{"imm": "0D", "op": "load_imm"}` (**exclusive** to this circuit; idx [27])
  - ×1 `{"imm": "18", "op": "load_imm"}` (**exclusive** to this circuit; idx [23])
  - ×1 `{"imm": "20", "op": "load_imm"}` (**exclusive** to this circuit; idx [15])
  - ×1 `{"imm": "30", "op": "load_imm"}` (**exclusive** to this circuit; idx [4])
  - ×1 `{"imm": "50", "op": "load_imm"}` (**exclusive** to this circuit; idx [7])
  - ×1 `{"imm": "70", "op": "load_imm"}` (**exclusive** to this circuit; idx [35])
  - ×1 `{"imm": "A1", "op": "load_imm"}` (**exclusive** to this circuit; idx [59])
  - ×1 `{"op": "declare_pub_input", "var": 0}` (surplus: 2 here vs 1 in the other circuit; idx [20, 45])
  - ×1 `{"op": "declare_pub_input", "var": 10}` (**exclusive** to this circuit; idx [31])
  - ×1 `{"op": "declare_pub_input", "var": 11}` (**exclusive** to this circuit; idx [28])
  - ×1 `{"op": "declare_pub_input", "var": 13}` (**exclusive** to this circuit; idx [36])
  - ×1 `{"op": "declare_pub_input", "var": 14}` (**exclusive** to this circuit; idx [50])
  - ×1 `{"op": "declare_pub_input", "var": 15}` (**exclusive** to this circuit; idx [53])
  - ×1 `{"op": "declare_pub_input", "var": 16}` (**exclusive** to this circuit; idx [57])
  - ×1 `{"op": "declare_pub_input", "var": 17}` (**exclusive** to this circuit; idx [60])
  - ×11 `{"op": "declare_pub_input", "var": 3}` (surplus: 12 here vs 1 in the other circuit; idx [10, 11, 17, 18, 29, 30, 37, 38, 42, 43, 51, 52])
  - ×1 `{"op": "declare_pub_input", "var": 6}` (surplus: 2 here vs 1 in the other circuit; idx [12, 39])
  - ×2 `{"op": "declare_pub_input", "var": 7}` (**exclusive** to this circuit; idx [16, 41])
  - ×2 `{"op": "declare_pub_input", "var": 8}` (**exclusive** to this circuit; idx [19, 44])
  - ×1 `{"op": "declare_pub_input", "var": 9}` (**exclusive** to this circuit; idx [24])

### Multiset delta for C2.guarded_insert vs C0.write — only in C0.write
  - ×1 `{"bits": 64, "op": "constrain_bits", "var": 0}` (**exclusive** to this circuit; idx [0])
  - ×1 `{"count": 1, "guard": 1, "op": "pi_skip"}` (**exclusive** to this circuit; idx [20])
  - ×2 `{"count": 5, "guard": 1, "op": "pi_skip"}` (**exclusive** to this circuit; idx [9, 17])
  - ×3 `{"op": "declare_pub_input", "var": 1}` (surplus: 5 here vs 2 in the other circuit; idx [5, 6, 7, 13, 14])

## C2.guarded_insert vs C0.read

- header: `num_inputs` 3 vs 0; `do_communications_commitment` true vs true; `version` 2.0 vs 2.0
- instruction count: 62 vs 20
- op histogram `C2.guarded_insert`: declare_pub_input×33, load_imm×13, pi_skip×10, constrain_bits×3, public_input×1, cond_select×1, assert×1
- op histogram `C0.read`: declare_pub_input×9, load_imm×6, pi_skip×3, public_input×1, output×1

### Multiset delta for C2.guarded_insert vs C0.read — only in C2.guarded_insert (Map version)
  - ×1 `{"a": 6, "b": 3, "bit": 10, "op": "cond_select"}` (**exclusive** to this circuit; idx [33])
  - ×1 `{"bits": 248, "op": "constrain_bits", "var": 1}` (**exclusive** to this circuit; idx [1])
  - ×1 `{"bits": 64, "op": "constrain_bits", "var": 2}` (**exclusive** to this circuit; idx [2])
  - ×1 `{"bits": 8, "op": "constrain_bits", "var": 0}` (**exclusive** to this circuit; idx [0])
  - ×1 `{"cond": 12, "op": "assert"}` (**exclusive** to this circuit; idx [34])
  - ×4 `{"count": 1, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [6, 25, 58, 61])
  - ×3 `{"count": 4, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [13, 32, 40])
  - ×1 `{"count": 5, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [55])
  - ×2 `{"count": 6, "guard": 3, "op": "pi_skip"}` (**exclusive** to this circuit; idx [22, 47])
  - ×1 `{"imm": "0D", "op": "load_imm"}` (**exclusive** to this circuit; idx [27])
  - ×1 `{"imm": "10", "op": "load_imm"}` (**exclusive** to this circuit; idx [14])
  - ×1 `{"imm": "11", "op": "load_imm"}` (**exclusive** to this circuit; idx [48])
  - ×1 `{"imm": "18", "op": "load_imm"}` (**exclusive** to this circuit; idx [23])
  - ×1 `{"imm": "20", "op": "load_imm"}` (**exclusive** to this circuit; idx [15])
  - ×1 `{"imm": "70", "op": "load_imm"}` (**exclusive** to this circuit; idx [35])
  - ×1 `{"imm": "91", "op": "load_imm"}` (**exclusive** to this circuit; idx [56])
  - ×1 `{"imm": "A1", "op": "load_imm"}` (**exclusive** to this circuit; idx [59])
  - ×1 `{"op": "declare_pub_input", "var": 10}` (**exclusive** to this circuit; idx [31])
  - ×1 `{"op": "declare_pub_input", "var": 11}` (**exclusive** to this circuit; idx [28])
  - ×1 `{"op": "declare_pub_input", "var": 13}` (**exclusive** to this circuit; idx [36])
  - ×1 `{"op": "declare_pub_input", "var": 14}` (**exclusive** to this circuit; idx [50])
  - ×1 `{"op": "declare_pub_input", "var": 15}` (**exclusive** to this circuit; idx [53])
  - ×1 `{"op": "declare_pub_input", "var": 16}` (**exclusive** to this circuit; idx [57])
  - ×1 `{"op": "declare_pub_input", "var": 17}` (**exclusive** to this circuit; idx [60])
  - ×1 `{"op": "declare_pub_input", "var": 1}` (surplus: 2 here vs 1 in the other circuit; idx [21, 46])
  - ×11 `{"op": "declare_pub_input", "var": 3}` (surplus: 12 here vs 1 in the other circuit; idx [10, 11, 17, 18, 29, 30, 37, 38, 42, 43, 51, 52])
  - ×1 `{"op": "declare_pub_input", "var": 6}` (surplus: 2 here vs 1 in the other circuit; idx [12, 39])
  - ×2 `{"op": "declare_pub_input", "var": 7}` (**exclusive** to this circuit; idx [16, 41])
  - ×2 `{"op": "declare_pub_input", "var": 8}` (**exclusive** to this circuit; idx [19, 44])
  - ×1 `{"op": "declare_pub_input", "var": 9}` (**exclusive** to this circuit; idx [24])

### Multiset delta for C2.guarded_insert vs C0.read — only in C0.read
  - ×1 `{"count": 1, "guard": 0, "op": "pi_skip"}` (**exclusive** to this circuit; idx [3])
  - ×2 `{"count": 4, "guard": 0, "op": "pi_skip"}` (**exclusive** to this circuit; idx [10, 18])
  - ×1 `{"imm": "0C", "op": "load_imm"}` (**exclusive** to this circuit; idx [13])
  - ×1 `{"op": "declare_pub_input", "var": 0}` (surplus: 3 here vs 2 in the other circuit; idx [7, 8, 15])
  - ×1 `{"op": "output", "var": 4}` (**exclusive** to this circuit; idx [19])

### Structural composition of C2.guarded_insert
C2 has a single 62-instruction circuit = **member-query preamble (idx 0–34) + insert
body (idx 35–61)**. The insert body is op-for-op the C1.insert body (same imm blocks
`70 / 10 20 / 11 08 / 91 / A1`, same pi_skip counts 4/6/5/1/1) with renumbered vars
(vars 7,8 reused from the preamble; new var numbers 13–17). The preamble reuses the
C1.read read-path blocks (`01 30`, `50 00`, `10 20` with only the key) and adds two
blocks that exist in NO other circuit here: `18` + declare + `pi_skip` (idx 23–25)
and `0D` + declares (idx 27–32).

Ops `cond_select` and `assert` exist **only** in C2 (0 occurrences in C0/C1/C3):
- idx 33 `cond_select bit=10 a=6 b=3`
- idx 34 `assert cond=12` (var12 is the implicit cond_select result; not declared).
Together with the `public_input` at idx 26 this is the compiled `assert(!m.member(...))`.

Compared to C0.write, C2 additionally lacks the Cell-store imm `10` as a first block
(C0.write: `01 10 00`; C2 body starts directly at `70`).

### Where the membership boolean enters as a public input
- **C2.guarded_insert: `public_input` (guard `null`) at idx 26** — the `m.member`
  result enters here, immediately after the `18` member-query block (idx 23–25) and
  before the `0D` block (idx 27–32). It feeds `cond_select` idx 33 (`bit: 10` — the
  boolean var declared at idx 31) whose result (implicit var12) goes to `assert` idx 34.
- C0 has no `public_input` outside `read` (C0.write contains none), so this entry
  point — and the cond_select/assert guard built on it — is Map-only by construction.

