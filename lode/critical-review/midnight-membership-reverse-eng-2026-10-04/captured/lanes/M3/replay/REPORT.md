# Lane M3/replay — transcriptOps on the map replay path (2026-10-05)

Cell 2 of the M3 extension: the map replay input gains a `transcriptOps`
top-level section carrying the **claimed** queryLedgerState op program
for the map lookup (read shape: `dup; idx field; idx key; popeq` with the
claimed value), and the backend validates the claim against what the
emitter actually binds — the replay's own `entryArguments` key and
`ledgerSnapshots` selected entry — through the cell-1 encoder
(`Transcript_repr`, `SCRATCH/.../lanes/M3/encoder/`). Claimed values are
never trusted.

## Files changed

| file | change |
|---|---|
| `src/midnight/replay_file.ml` | +481 lines: `map_read_js_source` inline fixture (:618, verbatim from `test/golden/midnight/map_read_js/map_read_js.cabol` incl. the inline-fixture leading newline), `map_read_js_ir`/`map_read_js_artifacts` (:820/:824), hex→bytes / minimal-leaf / atom-width / payload→AlignedValue converters (:1171-1254), gathered-transcript JSON renderers (:1256-1340), positive builder `map_lookup_transcript_replay_input_for` (:1342), `map_read_js_artifact_digest_errors` (:3570), generated exact-replay handler `generated_map_read_transcript_replay` (:3592), `payloadKind "map-read-transcript"` dispatch arm in `validate_generated_invalid` |
| `src/midnight/backend.ml` | +425 lines around `replay_map_lookup_evidence_validation`: `replay_transcript_hex_bytes` (:10055), `replay_transcript_minimal_leaf`/`replay_transcript_boundary_width`/`replay_transcript_aligned_value` (:10084-10150), shape classifier `replay_transcript_program_shape` (:10179: read/member/insert/init/scalar per ANALYSIS §2.1 builders), `replay_transcript_programs` (:10232: section parse + per-lookup count), `replay_transcript_program_failures` (:10285: encodability via `Transcript_repr.encode`, vocabulary, key/claimed checks), wiring in `replay_map_lookup_evidence_validation` (:10363+ per evidence row; `transcriptOpsStatus` appended to the redacted evidence row at the call site so the exported row builder keeps its frozen mli signature) |
| `test/test_midnight.ml` | +566 lines (additive): fixture/golden helpers (:74069+), `test_midnight_map_read_transcript_positive_bundle` (:74114), `test_midnight_map_read_transcript_doctored_claimed_value` (:74208), `test_midnight_map_read_transcript_absent_fails_closed` (:74268), suite `midnight_map_read_transcript_tests` (:74328), registered as `"map read transcript replay (Lane M3)"` (:75671) |
| `test/golden/midnight/map_read_js/replay.valid.json` | NEW positive bundle golden (modeled on `replay_schema_freeze/replay.valid.json`): `MAP-READ-JS` / `read_balance` / `balances`, key `000102…1f`, selected value `{"integer":"10"}`, plus `transcriptOps` = one program `[dup{n:0}; idx(field [[]] Bytes<1>); idx(key [1..31] Bytes<32>); popeq{cached:false, result [[10]] Bytes<8}]`. sha256 `95fd00df896470a64763239373e88b517fbc1d9a3b6f35ca77aa73e6dc72ce54`, byte-length 2208. Builder output == golden bytes, enforced by the digest pin in the envelope leg. |

The builder derives the claimed program from the SAME wire data as the
payload: `replay_value_for_abi_boundary` builds `entryArguments` /
`ledgerSnapshots`, and the key/claimed AlignedValues are converted from
exactly those built JSON values (the selected entry's key/value are
extracted from the built `mapEntries`, never re-derived).

## New validation semantics (backend.ml)

When a map replay input carries `transcriptOps` (array of op programs —
the gathered-transcript JSON form `Transcript_repr.of_json` parses), one
program per `mapLookupEvidence` row, in evidence order:

1. **Section shape** — not an array → `official-proof-runner-replay-transcript-ops-not-array`;
   program count ≠ evidence rows → `...-transcript-ops-lookup-count-mismatch`;
   any program unparseable → `...-transcript-ops-malformed`.
2. **Encodability + vocabulary** — the claimed opcode sequence must be
   encodable by the field_repr table (`Transcript_repr.encode`, ranges/
   path lengths/byte domains) AND match the circuit's op vocabulary: a
   ledger-map-lookup read evidence row requires exactly the read shape
   `Dup 0; Idx{cached:false,pushPath:false,[Value(field-index)]}; Idx{cached:false,pushPath:false,[Value(key)]}; Popeq{cached:false,result}`
   (the C1 §2.1 shape; member/insert/init/scalar programs are recognized
   but out of vocabulary for a read) → else
   `official-proof-runner-replay-transcript-ops-vocabulary-mismatch`.
3. **Key consistency** — the second Idx path Value must equal the
   entryArguments selected-key value converted under its ABI boundary →
   else `official-proof-runner-replay-transcript-ops-key-mismatch`.
   Comparison is at encoded-field granularity (`value_fields`), which
   canonicalizes minimal-vs-padded leaves (both sides pad to the atom
   width).
4. **Claimed value consistency** — the popeq result must equal the
   ledgerSnapshots matched-entry value under the evidence's
   selected-value boundary → else
   `official-proof-runner-replay-transcript-ops-claimed-value-mismatch`.

Status is recorded per evidence row as `transcriptOpsStatus`
(`absent` | `validated-map-read` | `malformed` | `vocabulary-mismatch` |
`key-mismatch` | `claimed-value-mismatch` | `map-read-*-unchecked`).
Payload stays redacted; the claimed program is never echoed.

**Absent transcriptOps keeps today's behavior exactly** — no new
failure codes, no new statuses beyond `absent`, and the map path stays
fail-closed at proof semantics: `readOnlyLookupEvidencePromotionStatus`
remains `blocked-official-map-membership-proof-not-lowered` (test 3
pins all three).

## Tests (additive) — verbatim results

```
$ OUNIT_RUNNER=sequential _build-mre/default/test/test_midnight.exe \
    -only-test 'Midnight backend:619:map read transcript replay (Lane M3)'
OK: Cases: 772 Skip: 769            (3 ran: positive / doctored / absent)
```

- `M3/replay map read transcript positive bundle (Lane M3)` — the golden
  validates against the live map_read_js ABI (`replay-input-valid`, zero
  failures, `transcriptOpsStatus: validated-map-read`), AND the
  generated exact-replay leg binds builder ≡ golden (sha256 status of the
  golden file) ≡ live artifacts (`map-read-js.midnight-abi.json`,
  `map-read-js.official-direct-map-evidence.json` digests) through the
  exported `Replay_file.validate_generated_invalid` with
  `payloadKind "map-read-transcript"`.
- `M3/replay doctored transcript claim rejected (Lane M3)` — popeq claim
  doctored 10 → 43 (the s2 `c1read-lie` precedent) while
  ledgerSnapshots still say 10: fails with
  `official-proof-runner-replay-transcript-ops-claimed-value-mismatch:input-adapter:mapLookupEvidence:balances`
  and status `claimed-value-mismatch`.
- `M3/replay absent transcript ops fail closed (Lane M3)` — transcriptOps
  stripped: zero transcript failure codes (behavior identical to HEAD),
  `transcriptOpsStatus: absent`, and the map promotion stays
  `blocked-official-map-membership-proof-not-lowered`.

Standing suites (same binary, verbatim):

```
Midnight backend:618:transcript repr encoder (Lane M3)   OK: Cases: 772 Skip: 767
Midnight backend:2:replay/verifier schema freeze (MZK-J-01) OK: Cases: 772 Skip: 767
  (incl. :1:MZK-J-01 digest binding completeness          OK: Cases: 772 Skip: 771)
Midnight backend:6:map membership replay policy (MZK-K)  OK: Cases: 772 Skip: 767
  (incl. :1:MZK-K map replay rejects duplicate keys       OK: Cases: 772 Skip: 771)
Midnight backend:107:official irsource lowers guarded uint subtract delta  OK (suite 249)
Midnight backend:108:official irsource blocks wide guarded uint decrement OK (suite 250)
Midnight backend:109:official irsource blocks constant uint arithmetic bounds OK (suite 251)
Midnight backend:288:official replay validates map ledger snapshots      OK: Cases: 772 Skip: 771
Midnight backend:9:machine failure replay pins (MZK-N)   OK: Cases: 772 Skip: 765
Midnight backend:11/12/13:generated ... (MZK-P)          OK (10 + 3 + 7 leaves)
Midnight backend:286:input adapter checks entry map ledger snapshots     OK
```

Full-suite result: appended below after the sequential run completed.

```
$ OUNIT_RUNNER=sequential _build-mre/default/test/test_midnight.exe
Ran: 772 tests in: 788.73 seconds.
OK
```

(769 at baseline + the 3 new Lane M3/replay tests = 772; zero failures,
zero skips beyond the standing skip set.)

## Goldens

- `test/golden/midnight/map_read_js/replay.valid.json` — NEW (allowed).
- exec/abi goldens: NOT regenerated — no emission changed
  (direct_zkir_emit.ml untouched; backend.ml changes are replay-validation
  only). `git status` confirms no existing golden modified.

## Deviations / escalations (read this)

1. **`SCRATCH/.../lanes/M3/encoder/REPORT.md` does not exist** — the task
   cited it as the cell-1 API reference, but the encoder lane directory
   is empty (cell 1 landed `src/midnight/transcript_repr.{ml,mli}`
   uncommitted without its report; the .ml header comment also cites the
   missing report). I derived the API from the reviewed .mli/.ml
   directly. The encoder report gap is outside this lane's write ACL.
2. **mli frozen (by ACL)**: `replay_file.mli` and `backend.mli` could not
   be edited. Consequences, all worked around: (a) the positive builder
   `map_lookup_transcript_replay_input_for` is a private replay_file
   binding, exercised through the exported
   `Replay_file.validate_generated_invalid` dispatch (new
   `payloadKind "map-read-transcript"` arm) instead of a direct mli
   export; (b) `redacted_map_lookup_evidence_row_json` keeps its frozen
   signature — `transcriptOpsStatus` is appended at the call site.
3. **"Absent transcriptOps still fails closed" — interpretation, not a
   new gate.** Standing test `Midnight backend:288:official replay
   validates map ledger snapshots` (additive-only ACL) pins at HEAD that
   a well-formed map replay input WITHOUT transcriptOps has ZERO
   failures and validates. Making absence a validation failure would
   break it. So "fails closed" is implemented as: absent transcriptOps
   changes nothing (no transcript codes, `absent` status) and the map
   lookup stays fail-closed exactly where it is today — proof-semantics
   promotion remains `blocked-official-map-membership-proof-not-lowered`
   (asserted verbatim in test 3). If the controller intended absence to
   be a hard validation error, that requires editing test :288 and
   lifting the mli/ACL constraints — escalated here rather than silently
   breaking a standing suite.
4. **The claimed field-index (cell) value is shape-checked but not
   value-bound.** The read program's first Idx path entry must be a
   single `Bytes<1>` atom (Uint8 cell literal, encodable), but its exact
   integer cannot be cross-checked from the ABI: the ledger cell index
   (declaration order of LEDGER-STORAGE decls, `direct_zkir_emit.ml`
   :13631-13639) is not exposed anywhere in the midnight ABI, and
   `direct_zkir_boundary.ml` (which would carry it) is outside this
   lane's write ACL. The golden pins cell 0 (the fixture's only ledger
   decl). Binding the cell value needs an ABI field (e.g. on the
   mapLookupEvidence row) — future work, controller decision.
5. **Fixture-filename sensitivity**: ABI digests embed source locations,
   so the test parses the golden `.cabol` content under the builder-side
   filename `map_read_js.generated.cabol` with the inline-fixture leading
   newline. This makes the digest binding ALSO enforce golden `.cabol`
   content ≡ replay_file inline fixture content (any drift fails the
   `artifactDigests.midnightAbi` compare).
6. **Found and fixed a real bug during golden capture**: the first
   capture showed key leaf `[241,225,…,16,0]` — the hex→bytes helper
   (initially duplicated in both replay_file.ml and backend.ml) swapped
   nibbles and mis-ordered bytes. Fixed in both copies; the golden pins
   the corrected leaf `[1..31]` (minimal big-endian of key `000102…1f`).
   Both sides using the same buggy conversion would have validated —
   the byte-level golden inspection is what caught it (doctored-value
   tests alone cannot catch symmetric encoder drift).
