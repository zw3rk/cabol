# Lane M3 REPORT — `transcript_repr`: typed op programs + field_repr encoder

**Date:** 2026-10-05. **ACL used:** `src/midnight/transcript_repr.{ml,mli}`
(new), `src/midnight/dune` (modules list, one line), `test/test_midnight.ml`
(additive tests + suite registration), this report dir.
**Normative inputs:** ANALYSIS.md §2.1/§2.2,
`SCRATCH/.../analysis/op-tables.json`, C1 `read.zkir`/`insert.zkir`,
C0 `read.zkir`, gathered transcripts s1/s2/s3, the serialized check-body
preimages under `SCRATCH/.../scenarios/`, exec-IR `SCHEMA.md` §3.1.

## 1. Value-representation design choice (documented, per the ask)

`field = Z.t` (canonical non-negative magnitude) — composes with
`zkir_binary_emit.ml`, the midnight lane's existing Zarith usage.

`aligned_value = { leaves : int list list; atoms : shape_atom list }`
models the wire AlignedValue as **flat parallel lists**: one minimal
big-endian byte-magnitude leaf per alignment atom (`shape_atom = Bytes of
int`). Rationale:

- every captured gather (s1/s2/s3 transcripts) has exactly this flat
  1:1 shape — `{value: [[..]], alignment: [{tag: atom, ..}]}` — including
  multi-atom circuit inputs (`insert` input = `[b32-leaf; b8-leaf]` vs
  `[atom bytes 32; atom bytes 8]`);
- **booleans ride as `Bytes 1` atoms** (s3 C2 capture: the member popeq
  result alignment is `atom bytes 1`, value `[[]]` = false) — so one atom
  kind covers every observed value;
- leaf byte-vectors are **minimal** (leading zeros stripped; the C1/C2
  captures carry `[[]]` for the Uint8-zero field index) — the wire width
  lives in the alignment, not the leaf.

Known limitation (documented in the .mli): a nested pair/either
alignment tree is not representable; no captured artifact needs it.

**Encoding of one atom:** `field(byte-width)` followed by the leaf's
magnitude padded to the width and chunked **most-significant-first into
≤31-byte (248-bit) fields**. A `Bytes<32>` leaf therefore encodes as
`[field 32; field(hi 1 byte); field(lo 31 bytes)]` — exactly the IR's
8-bit var0 + 248-bit var1 key decomposition, in that order
(`read.zkir` constrain_bits var0 8 / var1 248).

## 2. Constant derivations (every constant accounted for)

### 2.1 Opcodes (ANALYSIS §2.2, verbatim from upstream ops.rs FieldRepr)

| op | encoding |
|---|---|
| Popeq | 0x0c / 0x0d cached, then result fields |
| Push | 0x10 / 0x11 storage, then value fields |
| Member | 0x18 |
| Dup n | 0x30+n (n ≤ 15) |
| Idx | 0x50 + 0x10·cached + 0x20·pushPath + (len−1), len ≤ 16, then per-entry fields (Value → its fields; Stack → nothing) |
| Ins | 0x90+n / 0xa0+n cached (n ≤ 15) |
| Size | 0x04 — **brief-sourced**, see §5 |
| Eq | 0x02 — **brief-sourced**, see §5 |
| Ckpt | 0xff upstream — **not modeled**; `of_json` rejects `ckpt` by name (both the bare string and the object form) |

### 2.2 The role of every constant in the C1 read.zkir multiset {01,30,50,00,20,08,0C}

C1 read program `[Dup 0; Idx(field); Idx(key); Popeq]` encodes to:

```
30 | 50 01 00 | 50 20 k_hi k_lo | 0C 08 r
```

- `30` — Dup 0 opcode (0x30|0).
- `50` (×2 in the encoder output; the IR CSEs the second away) — Idx
  opcode, base arm (no cache, no pushPath), path length 1 → +(1−1).
- `01` — the **width tag of the field-index entry's Bytes<1> atom** (the
  brief's "count/entry tag": it is the atom width; because every
  gather's field-index entry and the CSE pool share it, one load_imm
  covers it).
- `00` — the field-index entry's **magnitude** (Uint8 literal 0).
- `20` — the key entry's **Bytes<32> width tag** (32 decimal).
- (key bytes: 32 × 0xab ride as public inputs, not load_imm: the hi
  1-byte chunk binds var0, the lo 31-byte chunk var1.)
- `0C` — Popeq opcode, uncached.
- `08` — the claimed result's **Bytes<8> width tag**.
- (claim: 42 rides as a public input.)

**The IR pin holds:** the load_imm multiset is a strict sub-multiset of
the encoder output `{30, 50, 50, 01, 00, 20, k_hi, k_lo, 0C, 08, 42}`
and the opcode bytes 30/50/0C all occur (asserted in the test).

Cross-check C0 scalar read (`[Dup; Idx(field); Popeq]`): encoder output
`{30, 50, 01, 00, 0C, 08, 7}` — the C0 `read.zkir` multiset is
{01,30,50,00,08,0C} (no `20`: no key). Exact match, no residue.

### 2.3 Insert multiset {01,70,00,10,20,11,08,91,A1}

C1 insert program encodes to:

```
70 01 00 | 10 20 k_hi k_lo | 11 08 v | 91 | A1
```

- `70` — Idx pushPath arm; `01`/`00` — field-index entry as above.
- `10`/`11` — Push key (non-storage) / Push value (storage).
- `20` — key width tag; `08` — value width tag; key/value bytes as
  public inputs.
- `91` = Ins{cached=false, n=1}; `A1` = Ins{cached=true, n=1} — the
  write-back into the state array.

Sub-multiset assertion passes with zero residue (test 2).

### 2.4 Independent corroboration from the serialized check-bodies

The `/check` request bodies (bincode-style serialized ProofPreimage)
contain the claimed popeq values as **value-bits followed by two zero
pad bits**: honest C1 read claim 42 → byte `a8` (=101010·00), the
doctored c1read-lie claim 43 → `ac`, C0 claim 7 → `1c`, member-lie true
vs honest false → `04` vs `00` (the honest-vs-lie byte diffs land at
exactly the two popeq-result positions, transcript inputs and outputs —
matching ANALYSIS §2.2 "claimed values ride BOTH"). This confirms the
field VALUES are unpadded magnitudes and the claimed-result shape is
width-tag + magnitude. The full preimage bit-stream format itself is
upstream serializer territory and was NOT reverse-engineered further
(out of scope; the IR is the binding pin).

## 3. Exec-IR step helpers (SCHEMA §3.1 vocabulary)

- `scalar_read_program ~cell ~claimed` — `query-read` (C0 shape).
- `map_read_program ~cell ~key ~claimed` — `query-map-read` (C1 shape;
  the key wire's disclosed value rides the second Idx path).
- `map_insert_program ~cell ~key ~value` — `query-map-insert` (C1 shape).
- `map_init_program ~cell` — the map-initial cell constructor triple;
  the empty map has no atoms so its Push emits `0x11` alone.
- `member_program ~cell ~key ~claimed` — the member guard (ANALYSIS §2.1
  C2 row; **no exec-IR step kind exists yet** — derived from the op
  tables, noted for Lane E when a `query-map-member` step lands).
- `field_index_value cell` — the Uint<8> field-index entry (minimal
  leaf: `[[]]` for 0, matching the captures).
- `of_json` — parses the gathered `queryLedgerState` op arrays (the
  dumpOps form of transcript.json), including the bare string ops
  `member`/`size`/`eq`; rejects `ckpt` explicitly (0xff unmodelable
  here), unknown string ops by name, unclaimed popeq results
  (`result: undefined`/null), and non-cell push values.

## 4. Test evidence (verbatim)

Build:

```
$ direnv exec . dune build -j 1 --build-dir _build-mre test/test_midnight.exe
(no output — clean, warnings-as-errors active)
```

New suite (`-list-test` positions 765–769, suite `Midnight backend:618`):

```
Midnight backend:618:transcript repr encoder (Lane M3):0:M3 transcript map read pins two idx ops (Lane M3)
Midnight backend:618:transcript repr encoder (Lane M3):1:M3 transcript insert and init programs (Lane M3)
Midnight backend:618:transcript repr encoder (Lane M3):2:M3 transcript member program cached popeq (Lane M3)
Midnight backend:618:transcript repr encoder (Lane M3):3:M3 transcript edge cases and bounds (Lane M3)
Midnight backend:618:transcript repr encoder (Lane M3):4:M3 transcript of_json gathers and rejects ckpt (Lane M3)
```

Runs (sequential OUnit runner):

```
$ OUNIT_RUNNER=sequential _build-mre/default/test/test_midnight.exe -only-test 'Midnight backend:618'
Ran: 769 tests in: 0.06 seconds.
OK: Cases: 769 Skip: 764        (5 cases ran — Cases > Skip, selector is real)

$ ... -only-test 'Midnight backend:249'   Ran: 769 tests in: 4.91 seconds. OK: Cases: 769 Skip: 768
$ ... -only-test 'Midnight backend:250'   Ran: 769 tests in: 7.95 seconds. OK: Cases: 769 Skip: 768
$ ... -only-test 'Midnight backend:251'   Ran: 769 tests in: 20.63 seconds. OK: Cases: 769 Skip: 768
$ ... -only-test 'Midnight backend:252'   Ran: 769 tests in: 1.07 seconds. OK: Cases: 769 Skip: 768
```

Test 1 pinning detail (the ask's CRITICAL property): the read test
asserts the exact 11-field output `30 50 1 0 50 20 k_hi k_lo 0C 08 42`
AND explicitly that `0x50` occurs **twice** (both Idx ops), that the
scalar control program emits `0x50` exactly **once** and no `0x20` key
width tag — an encoder emitting the scalar single-Idx shape for a map
read fails these assertions — AND that the read.zkir load_imm multiset
plus the opcode bytes {30,50,0C} are sub-multisets of the output.

Test 2: insert exact 12-field output + insert.zkir multiset sub-multiset
+ init = `[10 1 0 11 91]`. Test 3: member = `30 50 1 0 10 20 k_hi k_lo
18 0D 1 b` (cached popeq 0x0D; uncached 0x0c asserted absent; claim-false
variant from the s3 capture). Test 4: Dup 0→0x30, Ins cached n=1→0xA1,
n/len bounds raise Invalid_argument, Stack-only Idx caps at 0x5f, all
four Idx arms, Size/Eq, malformed-value rejections. Test 5: of_json on
the **byte-exact compacted s2 C1 read capture** (verified equal to
`json.dumps(transcript.json read, separators=(',',':'))` with the key
array templated) equals the builder's encoding; the byte-exact s3
C2 guarded 10-op capture equals member+insert builders composed;
ckpt (string + object) rejected by name; unknown op named; unclaimed
popeq rejected; `size`/`eq` parse to their typed arms.

## 5. Deviations / flagged items

1. **Size = 0x04 / Eq = 0x02 are brief-sourced, not artifact-confirmed.**
   ANALYSIS §2.2's verbatim ops.rs quote does not enumerate them (they
   appear in op-tables.json only as bare `"size"`/`"eq"` string ops in
   the auto-generated accessors, always under a cached popeq). The
   typed arms and opcodes follow the M3 brief; a controller pass over
   upstream `ops.rs` should confirm the two bytes. No disagreement with
   any artifact — the artifacts are silent on these two constants.
2. **Ckpt (0xff):** not modeled (the ask's "else document and make
   of_json reject it explicitly" branch). `of_json` rejects both
   `"ckpt"` and `{"ckpt": …}` with an error naming ckpt; tested.
3. **Chunk order for >31-byte leaves** (hi-partial first) rests on the
   IR's var0(8)/var1(248) declaration order for the 32-byte key; the
   byte values in the public inputs are identical either way for the
   symmetric 0xab key, so this is the one derivation point the C1
   artifacts cannot fully disambiguate. Recorded as the chosen reading
   with its citation.
4. **`map_init_program`'s empty-map push emits no fields after 0x11**
   (no atoms). compactc pushes `StateValue.newMap(new StateMap
   ()).encode()`; the captured transcripts do not include an
   initialState dump, so the empty-map wire form is derived from the
   alignment structure (no atoms → no fields), consistent with the
   brief's init test shape `(0x10; 0x11 map; 0x91)`.
5. Pre-existing working-tree state, not this lane's: `WO-MAP-EMISSION-
   E1-E6.md` shows as modified in `git status` from controller work
   before this lane started; this lane touched none of it.
6. Full-suite run not performed (out of lane scope per resource
   control); the required gates — build, the new suite, standing
   249/250/251 (+ 252) — are all green above.
