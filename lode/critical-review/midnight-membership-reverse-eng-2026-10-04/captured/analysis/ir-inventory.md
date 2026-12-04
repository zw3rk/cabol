# zkir (JSON IR) per-circuit inventory — midnight-membership-re-2026-10-04/contracts

Files read: `contracts/{C0-scalar-control,C1-map-rw,C2-member-guard,C3-absent-read}/out/zkir/*.zkir`
(7 circuits). `.bzkir` (binary) siblings were not used. Sources for cross-reference:
`contracts/*/src/*.compact` (C0: scalar `Cell value: Uint<64>` with `write`/`read`;
C1: `Map<Bytes<32>,Uint<64>> m` with `insert`/`read`; C2: same Map with
`guarded_insert` = `assert(!m.member(disclose(k)))` + insert; C3: same Map with
`seed(k)` insert of literal 1, and `read_absent(k)` lookup).

## Header fields per circuit (ask item 3)

| circuit | version | do_communications_commitment | num_inputs | instr count |
|---|---|---|---|---|
| C0.read | 2.0 | true | 0 | 20 |
| C0.write | 2.0 | true | 1 | 21 |
| C1.insert | 2.0 | true | 3 | 34 |
| C1.read | 2.0 | true | 2 | 29 |
| C2.guarded_insert | 2.0 | true | 3 | 62 |
| C3.read_absent | 2.0 | true | 2 | 29 |
| C3.seed | 2.0 | true | 2 | 33 |

- `version` is `{major: 2, minor: 0}` and `do_communications_commitment` is `true` in
  **all seven** circuits — no delta between Cell and Map versions.
- `num_inputs` matches the field-element count of the circuit's disclosed arguments in
  every circuit: `Bytes<32>` = 2 elements (see the `constrain_bits 8` + `constrain_bits 248`
  pair at the top of every Map circuit, 8+248 = 256 bits), `Uint<64>` = 1 element
  (`constrain_bits 64`). C0.read has no arguments and `num_inputs: 0`. This is an
  observed correlation across all seven artifacts, not documented semantics.

## Op histogram per circuit

| circuit | assert | cond_select | constrain_bits | declare_pub_input | load_imm | output | pi_skip | public_input | total |
|---|---|---|---|---|---|---|---|---|---|
| C0.read | · | · | · | 9 | 6 | 1 | 3 | 1 | 20 |
| C0.write | · | · | 1 | 11 | 6 | · | 3 | · | 21 |
| C1.insert | · | · | 3 | 17 | 9 | · | 5 | · | 34 |
| C1.read | · | · | 2 | 14 | 7 | 1 | 4 | 1 | 29 |
| C2.guarded_insert | 1 | 1 | 3 | 33 | 13 | · | 10 | 1 | 62 |
| C3.read_absent | · | · | 2 | 14 | 7 | 1 | 4 | 1 | 29 |
| C3.seed | · | · | 2 | 17 | 9 | · | 5 | · | 33 |

Op set of the Cell contract (C0): `load_imm, declare_pub_input, pi_skip, constrain_bits, public_input, output`.
Ops that exist **only in Map circuits**: `cond_select`, `assert` (both only in C2.guarded_insert).

## Wiring per circuit

### C0.read  (`SCRATCH/midnight-membership-re-2026-10-04/contracts/C0-scalar-control/out/zkir/read.zkir`)
- `constrain_bits`: none
- `declare_pub_input` (9): vars var1@2, var2@6, var0@7, var0@8, var3@9, var6@14, var0@15, var5@16, var4@17
- `pi_skip` (3): idx3 guard=0 count=1; idx10 guard=0 count=4; idx18 guard=0 count=4
- `public_input`: idx11 guard=None
- `output`: idx19 var4
- `load_imm` imms in order: 01 30 50 00 08 0C

### C0.write  (`SCRATCH/midnight-membership-re-2026-10-04/contracts/C0-scalar-control/out/zkir/write.zkir`)
- `constrain_bits`: idx0 var0 bits=64
- `declare_pub_input` (11): vars var2@4, var1@5, var1@6, var1@7, var3@8, var4@12, var1@13, var1@14, var5@15, var0@16, var6@19
- `pi_skip` (3): idx9 guard=1 count=5; idx17 guard=1 count=5; idx20 guard=1 count=1
- `public_input`: none
- `output`: none
- `load_imm` imms in order: 01 10 00 11 08 91

### C1.insert  (`SCRATCH/midnight-membership-re-2026-10-04/contracts/C1-map-rw/out/zkir/insert.zkir`)
- `constrain_bits`: idx0 var0 bits=8; idx1 var1 bits=248; idx2 var2 bits=64
- `declare_pub_input` (17): vars var4@6, var3@7, var3@8, var5@9, var6@13, var3@14, var3@15, var7@16, var0@17, var1@18, var8@22, var3@23, var3@24, var9@25, var2@26, var10@29, var11@32
- `pi_skip` (5): idx10 guard=3 count=4; idx19 guard=3 count=6; idx27 guard=3 count=5; idx30 guard=3 count=1; idx33 guard=3 count=1
- `public_input`: none
- `output`: none
- `load_imm` imms in order: 01 70 00 10 20 11 08 91 A1

### C1.read  (`SCRATCH/midnight-membership-re-2026-10-04/contracts/C1-map-rw/out/zkir/read.zkir`)
- `constrain_bits`: idx0 var0 bits=8; idx1 var1 bits=248
- `declare_pub_input` (14): vars var3@4, var4@8, var2@9, var2@10, var5@11, var4@14, var2@15, var6@16, var0@17, var1@18, var9@23, var2@24, var8@25, var7@26
- `pi_skip` (4): idx5 guard=2 count=1; idx12 guard=2 count=4; idx19 guard=2 count=5; idx27 guard=2 count=4
- `public_input`: idx20 guard=None
- `output`: idx28 var7
- `load_imm` imms in order: 01 30 50 00 20 08 0C

### C2.guarded_insert  (`SCRATCH/midnight-membership-re-2026-10-04/contracts/C2-member-guard/out/zkir/guarded_insert.zkir`)
- `constrain_bits`: idx0 var0 bits=8; idx1 var1 bits=248; idx2 var2 bits=64
- `declare_pub_input` (33): vars var4@5, var5@9, var3@10, var3@11, var6@12, var7@16, var3@17, var3@18, var8@19, var0@20, var1@21, var9@24, var11@28, var3@29, var3@30, var10@31, var13@36, var3@37, var3@38, var6@39, var7@41, var3@42, var3@43, var8@44, var0@45, var1@46, var14@50, var3@51, var3@52, var15@53, var2@54, var16@57, var17@60
- `pi_skip` (10): idx6 guard=3 count=1; idx13 guard=3 count=4; idx22 guard=3 count=6; idx25 guard=3 count=1; idx32 guard=3 count=4; idx40 guard=3 count=4; idx47 guard=3 count=6; idx55 guard=3 count=5; idx58 guard=3 count=1; idx61 guard=3 count=1
- `public_input`: idx26 guard=None
- `output`: none
- `load_imm` imms in order: 01 30 50 00 10 20 18 0D 70 11 08 91 A1
- other: idx33 {"op": "cond_select", "bit": 10, "a": 6, "b": 3}; idx34 {"op": "assert", "cond": 12}

### C3.read_absent  (`SCRATCH/midnight-membership-re-2026-10-04/contracts/C3-absent-read/out/zkir/read_absent.zkir`)
- `constrain_bits`: idx0 var0 bits=8; idx1 var1 bits=248
- `declare_pub_input` (14): vars var3@4, var4@8, var2@9, var2@10, var5@11, var4@14, var2@15, var6@16, var0@17, var1@18, var9@23, var2@24, var8@25, var7@26
- `pi_skip` (4): idx5 guard=2 count=1; idx12 guard=2 count=4; idx19 guard=2 count=5; idx27 guard=2 count=4
- `public_input`: idx20 guard=None
- `output`: idx28 var7
- `load_imm` imms in order: 01 30 50 00 20 08 0C

### C3.seed  (`SCRATCH/midnight-membership-re-2026-10-04/contracts/C3-absent-read/out/zkir/seed.zkir`)
- `constrain_bits`: idx0 var0 bits=8; idx1 var1 bits=248
- `declare_pub_input` (17): vars var3@5, var2@6, var2@7, var4@8, var5@12, var2@13, var2@14, var6@15, var0@16, var1@17, var7@21, var2@22, var2@23, var8@24, var2@25, var9@28, var10@31
- `pi_skip` (5): idx9 guard=2 count=4; idx18 guard=2 count=6; idx26 guard=2 count=5; idx29 guard=2 count=1; idx32 guard=2 count=1
- `public_input`: none
- `output`: none
- `load_imm` imms in order: 01 70 00 10 20 11 08 91 A1

## Observed imm-block signatures (structural, across the 7 circuits)

The instruction stream is built of blocks that start with one or more `load_imm`
constants followed by `declare_pub_input`/`pi_skip` groups. Signatures observed:

| imm block | appears in | role evidence |
|---|---|---|
| `01 10 00` + declares | C0.write | Cell store call (only C0.write) |
| `01 30` … `50 00` … [`20` + key declares] … `public_input` … `08 0C` + declares … `output` | C0.read, C1.read, C3.read_absent (full form; the `20` block only in C1/C3). C2's preamble shares `01 30`, `50 00`, `10 20` but has neither `0C` nor `output` — its `public_input` (idx 26) is the member boolean | read/query path; `public_input` is where the read-back value enters |
| `01 70 00` + declares | C1.insert, C3.seed (first block) | insert/store-to-Map call (absent from C0) |
| `10 20` + declares(key[,value]) | C1.read, C3.read_absent, C2 preamble (key only), C1.insert, C3.seed, C2 body (key+value) | push key/value arguments of the ledger query |
| `11 08` + declares(value) | C0.write, C1.insert, C3.seed, C2 body | value write-back |
| `91` + declare + `pi_skip 1` | C0.write, C1.insert, C3.seed, C2 body | write-path epilogue (absent from all read circuits) |
| `A1` + declare + `pi_skip 1` | C1.insert, C3.seed, C2 body | Map-write epilogue (absent from C0 entirely) |
| `18` + declare, then `public_input` | C2.guarded_insert only | member-query reply; `public_input` is where the membership boolean enters |
| `0D` + declares | C2.guarded_insert only | post-member block (immediately after the member `public_input`) |

NOTE: block *roles* above are inferred from occurrence patterns across these four
compiled contracts only (e.g. `A1`/`70`/`91` occur exclusively in circuits whose
source performs `m.insert`, `18`+`public_input`+`cond_select`+`assert` occurs only
where the source performs `m.member`). `refs/FETCHED-REFERENCES.md` (read this
session) contains no zkir opcode documentation; the constants were not found in the
compiled `index.js` wrappers (grepped, 0 hits), so semantic names for the opcodes
are **not verified** against compiler sources here.
