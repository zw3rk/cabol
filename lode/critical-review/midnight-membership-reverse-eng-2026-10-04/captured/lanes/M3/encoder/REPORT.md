# Lane M3 / encoder cell — REPORT

**Reconstruction note (controller, 2026-10-06):** the encoder cell returned
its full report in its final message but the file never landed on disk
(empty dir at review time). Reconstructed verbatim from the cell's return;
the code + tests are the ground truth, not this file.

## Files changed
- `src/midnight/transcript_repr.mli` (new) — public API: `field = Z.t`,
  `aligned_value` (flat parallel leaf/atom lists), `path_entry`
  (Value/Stack), the 8-arm `op` type, `encode`/`encode_op`/`value_fields`,
  the five SCHEMA §3.1 program builders, `of_json`. Every doc comment
  carries its provenance.
- `src/midnight/transcript_repr.ml` (new) — encoder + builders +
  gathered-JSON parser, with the full derivation in the header comment.
- `src/midnight/dune` — `transcript_repr` added to the modules list.
- `test/test_midnight.ml` — +309 additive: 5 tests, suite
  `Midnight backend:618:transcript repr encoder (Lane M3)` at the END of
  the master list (no index shifted).

## Key derivation (all constants accounted for)
Encoder output for the C1 read =
`[30; 50; 1; 0; 50; 20; k_hi; k_lo; 0C; 08; 42]`: **01/20/08 are the atom
width tags** (Bytes<1>/Bytes<32>/Bytes<8>), 00 is the field-index magnitude,
and values are minimal big-endian magnitudes chunked MSB-first into ≤248-bit
fields (the 32-byte key = the IR's 8-bit var0 + 248-bit var1 pair). The
read.zkir load_imm multiset {01,30,50,00,20,08,0C} and insert multiset
{01,70,00,10,20,11,08,91,A1} are exact sub-multisets with zero residue;
independently corroborated by the check-body preimages (claims ride as
magnitude<<2: 42→0xa8, lie 43→0xac, 7→0x1c, member true→0x04, at exactly
the two popeq-result positions).

## Test evidence (verbatim)
```
-only-test 'Midnight backend:618'  → OK: Cases: 769 Skip: 764   (5 real cases)
-only-test 'Midnight backend:249'  → OK: Cases: 769 Skip: 768
-only-test 'Midnight backend:250'  → OK: Cases: 769 Skip: 768
-only-test 'Midnight backend:251'  → OK: Cases: 769 Skip: 768
-only-test 'Midnight backend:252'  → OK: Cases: 769 Skip: 768
```
Build green under warnings-as-errors. The read test asserts both Idx
opcodes explicitly (0x50 ×2 vs the scalar control's ×1, plus no 0x20 in
scalar), so a single-Idx encoder fails it. `of_json` is tested against
byte-exact compacted s2/s3 captures (C1 template verified equal to
`json.dumps` of the capture).

## Deviations / escalations (controller-resolved or open)
1. Size=0x04 / Eq=0x02 brief-sourced — **RESOLVED by the controller**: read
   directly from upstream ops.rs FieldRepr earlier in this campaign
   (`Eq → 0x02`, `Size → 0x04`) — confirmed correct.
2. Ckpt (0xff) unmodeled per the brief's fallback — `of_json` rejects it by
   name (tested).
3. >31-byte leaf chunk order (hi-partial first) rests on the IR's
   var0(8)/var1(248) declaration order — the symmetric 0xab key cannot
   fully disambiguate; recorded with citation.
4. `map_init_program`'s empty-map push emits no fields after 0x11 (no
   atoms; no initialState dump was captured — derived from alignment
   structure).
