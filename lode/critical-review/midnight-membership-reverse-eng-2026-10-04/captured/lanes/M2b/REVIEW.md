# Lane M2b REVIEW — E3 transcript binding + two emission bugs + JS accessors

**Reviewer:** independent senior OCaml reviewer (GLM-5.3, fresh context, not an
author of any M2b cell). **Date:** 2026-10-05. **Subject:** the uncommitted
working-tree lane (5 source files, `test/test_midnight.ml` +364/−527, 9
regenerated goldens, 2 new golden families) before merge.

**Method.** Read `ANALYSIS.md` §2.1–2.3, `analysis/op-tables.md`, `LANES.md`
§"E2 + E3" and §"The two known emission bugs", the four cell REPORTs, and the
C1/C0 reference IR under `SCRATCH/.../contracts/*/out/zkir/`. Read the full
diffs of `direct_zkir_emit.ml` (1501 diff lines), `direct_zkir_draft.ml`,
`midnight_js_package.ml`, `mzkr_readiness_inventory.ml`, and all 24 hunks of
`test_midnight.ml`. Re-rendered four circuits MYSELF via the scratch harness
`transcript/render_one.exe` (parse → `Midnight_ir.lower_program` →
`Direct_zkir_emit.render_official_text`; rebuilt in `_build-mre`, exit 0 — not
the test binary) and compared per-op groups against the C1 reference IR.
Recomputed all pinned digests by two independent methods. Ran 22 targeted
suite cases. No git mutations, no docker, no network. All commands listed in
the checks-run list at the end.

## 1. IR transcript-op fidelity (check 1) — per-shape verdicts

Reference = `contracts/C1-map-rw/out/zkir/{read,insert}.zkir` (compactc
0.31.1). I decoded its group structure (per op: load_imm'd immediates +
`declare_pub_input` per field + one `pi_skip` with the field count):

| op | C1 reference fields | our render (read_balance / update_balance) | verdict |
|---|---|---|---|
| `dup` | `[30]`, 1 declare | `[30]`, 1 declare | **match** |
| `idx` field path | `[50, 01, 01, 00]` (alignment 1, byteLen 01 for the Uint<8> field index, value 0), 4 declares | `[50, 01, 01, 00]` (imm order `00 01 01` then op `50`; declares 8,6,7,5), 4 declares + pi_skip 4 | **match** |
| `idx` key-as-Value | `[50, 01, 20, k0, k1]`, 5 declares | `[50, 01, 20, var0, var1]` — the key's two input-leg vars ([1;31] chunks of Bytes<32>), 5 declares + pi_skip 5 | **match** |
| `popeq` | `[0C, 01, 08, result]`, 4 declares | `[0C, 01, 08, var3]`, 4 declares + pi_skip 4 | **match** |
| insert `idx{pushPath}` | `[70, 01, 01, 00]`, 4 | `[70, 01, 01, 00]`, 4 | **match** |
| insert `push` key | `[10, 01, 01, 20, k0, k1]`, 6 | same, 6 | **match** |
| insert `push` value | `[11, 01, 01, 08, v]`, 5 | same, 5 | **match** |
| `ins` / `ins{cached}` | `[91]`, 1 / `[A1]`, 1 | same | **match** |

Opcodes per ANALYSIS §2.2 (dup 0x30, idx 0x50/0x70, popeq 0x0C, push
0x10/0x11, ins 0x91/0xA1) all correct; `num_inputs` is the input leg only
(read_balance 2 = key chunks; map_insert_twice 5 = 2+2 key chunks + value;
map_insert_abi 3) — same treatment as the C1 reference, where transcript vars
ride declare/pi_skip, not `num_inputs`.

Two deviations from the compactc byte stream, both inherited from the proven
Lane S scalar emitter (I rendered `ledger_read_abi` to confirm: identical
early `public_input`, `constrain_bits` on the claimed result, per-position
`load_imm 01` immediates, copy/output epilogue): (a) compactc CSE-shares the
constant `01` var and the repeated `0x50` var across groups; we mint fresh
immediates per position — the field SEQUENCE per op and the pi_skip grouping
are identical, and the proof binds to values, not var identity; (b) our
global mechanics (`public_input` placement, extra `constrain_bits` on the
claimed result, `copy`/`output` tail) are the already-shipped candidate
convention. No lane-introduced shape deviation found.

Reads-before-writes: our prologue/epilogue split cannot represent a read
textually after a write, and instead of emitting a misordered program the
walk fail-closes (`official-irsource-query-order-interleaved`, surfaced at
`direct_zkir_emit.ml:12610`) — verified rendering `map_read_js`:
`insert_and_read` not-ready on exactly that token, `read_balance` Ready with
empty blockers. This is the honest choice given the emission architecture.

## 2. Phantom retirement completeness (check 2)

- Grep of the post-lane emitter for
  `map_lookup_selected_entry_commitment` / `map_lookup_membership_proof` /
  `map_lookup_selected_value_membership_binding`: remaining occurrences are
  (i) the ctx hashtables (nothing fills them — the three `Hashtbl.replace`
  sites were deleted in `initialize_proof_inputs`), (ii) payload-derived
  collectors and `*_bound` helpers with **zero callers**, (iii) two assertion
  emitters with zero callers, retained only because the hand-written
  `direct_zkir_emit.mli` still exports them (`:1379`, `:1385`, plus
  `map_lookup_semantic_blockers` `:1338`) — documented by the retirement
  comment at `:8474-8481`. See finding 1.
- Rendered evidence JSON (`mapLookupEvidenceLowering`) for transcript-bound
  circuits contains ZERO phantom field names (grep = 0) and reports real
  state: `transcriptBound`, `mapReadKeyDisclosed`, `mapWireLedgerBacked`,
  `candidateBlockers: []`, `requiredEvidence = [disclosed-key;
  claimed-value-public-input; duplicate-key-rejection]`,
  `adapterBoundEvidence = [duplicate-key-rejection]`.
- `ir_source_ready` = TRUE for the plain map read (my render:
  `officialIrSourceJsonCandidateReadyCircuitCount: 1` for map_read_js,
  read_balance Ready/blockers []), and blockers remain for genuinely
  unsupported shapes: `insert_and_read` → query-order-interleaved (rendered);
  `map_data_insert` → `data-boundary-semantics-not-lowered` +
  `type-unsupported` + `map-transcript-value-unbound` (rendered);
  LINKAGE pure circuit → `map-lookup-transcript-unbound` +
  `wire-memory-unbound` (pinned by the re-pinned suite 313, green).
- `uses_exotic_inputs` no longer forces map circuits legacy; a shape that
  cannot bind fails closed in lowering (`map_lookup_transcript_unbound_blocker`
  at `:8250`) rather than silently staying on the legacy path. The legacy
  adapter-grouped insert outputs are still emitted for non-transcript
  circuits (`if not ctx.transcript_binding_model` gate at `:8899+`).

## 3. The test deletions (+364/−527) — center of gravity (check 3)

All 24 hunks read. `git diff | grep '^-let test_\|^+let test_'` shows 4 new
tests, 2 in-place renames/rewrites, **zero outright deletions**.
Classification:

**(a) MZK-K restructure** — suite renamed `map membership stays blocked
(MZK-K)` → `map membership replay policy (MZK-K)`
(`test_midnight.ml:73787` label + `midnight_map_blocked_state_tests`
registration). First test renamed
`test_midnight_map_lookup_emitter_stays_not_ready` →
`..._binds_transcript_read` and re-pinned to the new truth (Ready + candidate
present + transcript evidence + duplicate-KEY policy pins) while KEEPING the
`single map-lookup instruction (no per-entry unroll)` = 1 assertion
(`:67050`). The policy core is intact and green (I ran the suite):
`MZK-K map replay rejects duplicate keys` (`test_midnight_map_replay_rejects_duplicate_keys`
`:67053`, still asserts `replay_input_valid = false` on duplicate snapshot
keys), `MZK-K map replay failure blocks runner invocation` (`:67114`),
iteration-scoping and undeclared-base tests unchanged.

**(b) Deletions of dead phantom-field assertions** — the ~170 deleted lines
in `test_midnight_cli_summary_projects_map_lookup_evidence` (hunks @2543–2639),
`test_midnight_map_lookup_boundary_records_selected_evidence` (@48733/@48765),
and `test_midnight_linkage_map_lookup_is_pure_direct_ready` (@49691/@49726)
each pin a JSON field that no longer exists in the emitter — I verified every
deleted field name (`mapSnapshotCommitment*`, `selectedEntryCommitment*`,
`membershipProof*`, `selectedValueMembershipBinding*`, `mapRoot*`,
`scalarMapInput`, `mapBoundaryIsScalarized`) was removed from
`map_lookup_lowering_evidence_json` / the summary projection in the emit
diff. Keeping them is mechanically impossible. Every deletion block has a
replacement pinning the new surface (transcriptBound/mechanism/op-program/
public-input-order/key-disclosed/ledger-backed/requiredEvidence ×3/
duplicate-key policy incl. the failure code, which is NEW vs the old
linkage test). Net: no live assertion lost without a replacement; several
replacements are stronger (e.g. blockedRowCount 1→0 is accompanied by
positive pins of the ready state).

**(b′) Legacy-output assertions** — `test_midnight_direct_handoff_allows_disclosed_map_insert`
(@32761) drops `outputKind: map-ledger-write-key/value`,
`mapStructuredOutputPolicy`, `mapOutputSemanticsStatus` pins because under
transcript binding the emitter no longer produces structured key/value proof
outputs (verified in the emit diff: both `emit_map_insert_field_outputs`
calls gated on `not ctx.transcript_binding_model`). Replaced with
num_inputs=2 + the five insert op immediates (70/10/11/91/A1) — pins the new
mechanism instead of the retired one.

**(c) Regeneration mechanics** — bzkir pinned digests (@73446, both values
recomputed by me from the regenerated goldens: MATCH), executor pins
(@73505, all three recomputed: MATCH), package goldens, skip-set update
(@45159: `read_balance` REMOVED from the cross-check skip — the lock now
applies, which is a strengthening; `map_data_insert` ADDED with a written
rationale).

**FU1 flip** (@70344/@70356) is the prescribed BUG-1 semantic change: the old
test pinned the bug (`blocked = [("balances","map-handle")]`, no `@v`); the
new test pins `versioned = [("balances",2)]`, `blocked = []`, wire-table
membership of `balances`/`balances@v1`/`balances@v2`, and no dangling wires —
strictly more assertions than the old one. The MZK-N blocked-candidates test
(@72563) switches its premise program from the LEDGER (now Ready) to the
LINKAGE map lookup (still fail-closed), preserving its subject — legitimate,
comment-documented.

**No weakening found.** The two new behavioral tests are strong:
`test_midnight_map_insert_twice_versions_per_generation` asserts the draft
marker, the @v wire names, no `official-duplicate-output-wire` anywhere in
draft OR official text, Ready + empty blockers, and exactly one `91` and one
`A1` load_imm per generation; `test_midnight_map_data_insert_field_widening`
asserts the BUG-2 token ABSENT and the honest residual blockers PRESENT with
not-ready.

## 4. The two emission bugs vs the DEMO REPORT prescriptions (check 4)

- **BUG 1** (`official-duplicate-output-wire`): implemented exactly as
  DEMO REPORT item 2 prescribes — per-generation identity like assignments
  (`<name>@v<N>`), map target versions on its ledger row
  (`version_inventory_of_circuit`: `nested>0 || top>0` → `branch-write`
  fail-closed; no base row → `undeclared-value`; non-ledger →
  `non-working-storage` — mirroring the assign path's storage checks).
  Verified in three ways: my render of `map_insert_twice` shows two insert
  programs with DISTINCT key vars (6,7 vs 9,10) sharing the one value var 8;
  the FU1 + new family tests; both render Ready with no duplicate-wire token.
  The duplicate-KEY policy stays as the same-key guard (backend
  `reject-duplicate-normalized-map-output-keys-v1` untouched; replay-adapter
  rejection still enforced and green). Gap: see finding 2.
- **BUG 2** (`official-irsource-map-insert-value-type-unsupported`): the
  widening routes `map_insert_type_width_blocker`/`_widths` (and the
  map-lookup key/value width checks) through
  `field_byte_widths_for_identity_type` (Field → `Ok [32]`) instead of the
  narrow scalar table — exactly the "Field identity path" LANES.md names.
  Verified by render: `map_data_insert` no longer emits the value-type token
  and honestly fail-closes on the three DATA-identity blockers, which the
  new test pins. The general `field_byte_widths_for_type` stays narrow
  (scoping comment intact).
- **JS accessors** (controller-approved scope): the bundled
  `package.index.js.golden` diff shows `mapMemberProgram` (dup; idx;
  push{storage:false,Cell(key)}; 'member'; popeq{cached:true}),
  `mapSizeProgram`, `mapIsEmptyProgram` (+'size'/'eq' + Uint<64> 0n cell),
  and the zero-op `[Symbol.iterator]` — each matching the C1 capture rows in
  op-tables.md verbatim, with compactc's exact arg-count guard messages.
  `lookup` is deliberately not exposed (documented, matches the ask's
  surface).

## 5. The controller-approved digest edit (check 5)

`executor_source_digests` diff is EXACTLY three string substitutions (git
diff on `midnight_js_package.ml` shows only the three pin lines; the
remainder of that file's diff is the accessor cell's own edit). I recomputed
each sha256 from the embedded literals myself, twice, with independent
methods: (1) python `hashlib` over the `{|...|}` literals extracted by named
binding with the OCaml first-`|}`-termination rule; (2) the scratch OCaml
probe `digest_probe.exe`. Both: descriptors
`5720b3c6…`, runner `af4e9e78…`, contract `e8e56e39…` — all MATCH the
applied pins and the accessor cell's REPORT §2d. The test-side
`midnight_package_executor_pins` carries the same three values with a
provenance comment.

## 6. Golden honesty (check 6)

- `map_insert_abi` bzkir ×2: sha256 of the working-tree goldens
  (`3bae38a3…`, `aa22c133…`) MATCH the re-pinned `midnight_bzkir_pinned_digests`;
  suite 612 (serializer matches golden) green.
- `mzk_p_replay` ×3 (incl. the proof-spoof and fail-closed fixtures): the
  diffs move ONLY the `officialDirectMapLookupEvidence` byteLength
  (51971→65935) + contentDigest (`af9a80ee…`→`4a655701…`) pair, identical in
  all three — no other churn. I recomputed the artifact digest independently
  (`evidence_digest.exe`: byteLength 65935, sha256 `4a655701…`) — MATCH.
  The new evidence artifact embeds the Ready candidate with the REAL
  transcript program (phantom fields retired — grep of my read_balance
  render = 0 phantom fields), so the proof-spoof fixtures now guard the
  honest surface, which is exactly where phantom-retirement scrutiny
  matters.
- `privacy_bulletin_board` + `pure_hash_commitment` package goldens ×4: diffs
  are the accessor code (bundled runner/contract additions), the
  descriptors comment, and the digest lines (`executorDigestSha256`,
  `digestSha256`, `entrypointDigestSha256`); no unrelated churn.
- The 2 new families: exec goldens render-consistent (exec-layer `ready` for
  both — the DATA family's ir-source not-readiness is a different layer and
  is pinned by the dedicated test); ABI goldens byte-pinned by suites 257/258
  (green).
- `map_read_js` goldens unchanged — verified expected: its exec golden pins
  the exec-IR layer only (`transcriptOrder` steps from M2a); the ir-source
  flip lives in the zkir candidate, which that family does not golden.
- `git status test/golden/midnight` shows exactly the 9 changed + 2 new
  families; no existing exec/ABI golden moved (matches the bugs cell's
  prediction that no registered family has >1 insert per circuit).

## 7. Spot suites (check 7)

Controller ran the full 764 green; I spot-checked 22 cases across 6
invocations (current names via `-list-test`; indices confirmed: 249/250/251,
252–254, 257/258, 615, 614, 612, MZK-K suite 6, MZK-R 14:1, FU1 18:9, and
the six re-pinned suites 24/151/290/313/10:7). All `OK`, zero failures.

## Findings

1. **[minor] Dead-but-exported phantom vocabulary remains.**
   `direct_zkir_emit.ml` keeps, with zero callers: the two assertion emitters
   (`:8483`, `:8533`), the three ctx hashtables (`:4134-4188`, nothing fills
   them), the `*_bound` helpers (`:8432-8475`), the phantom input collectors'
   only consumers, and `map_lookup_semantic_blockers` (`:8226`) — all because
   the hand-written `direct_zkir_emit.mli` still exports them (`:926`, `:929`,
   `:1108-1115`, `:1338`, `:1362-1385`). The retirement comment
   (`:8474-8481`) honestly assigns the drop to a follow-up cell. Nothing
   feeds emitted JSON (verified by render grep), so this is hygiene, not
   correctness — but the exports invite resurrection. Fix: follow-up cell
   drops the .mli declarations + bodies in one sweep.
2. **[minor] The DEMO REPORT's BUG-1 verification recipe is half-landed.**
   Item 2 asked to verify post-fix with "an invariant key → expect the KEY
   policy, not the wire error" AND a distinct-keys variant. The
   distinct-keys variant landed (`map_insert_twice` + test). The same-key
   two-insert circuit variant is NOT pinned anywhere: such a circuit now
   lowers Ready with two transcript insert programs and no emit-time
   same-key rejection; the KEY policy fires only at the replay adapter
   (MZK-K duplicate-snapshot test, green) and at proof-output level for
   non-transcript circuits. The bugs cell documents this as deliberate
   (bugs/REPORT.md "Kept intact by design"). Semantically defensible (onchain
   `Ins` overwrite is deterministic, and compactc's own guard is a source-level
   assert), but the prescription's leg deserves either a follow-up test or an
   explicit GAPS.md entry.
3. **[minor] Evidence-row `transcriptBound` is shape-level.** It derives from
   `static_blockers = []` (types/roles/key-disclosure), not from actual
   emission, so a row can read `transcriptBound: true` /
   `loweringStatus: "transcript-bound-map-read"` while the candidate
   fail-closes (LINKAGE pure circuit: row true, candidate blocked on
   `official-irsource-map-lookup-transcript-unbound`). The truth is adjacent
   (`candidateBlockers` in the same row; ready flag at candidate level) and
   the code comment documents the split, but the field name alone can
   mislead a row-only reader. Suggest renaming (e.g. `transcriptEligible`)
   or adding a candidate-level mirror in a follow-up.
4. **[minor] Reconstructed transcript/REPORT.md has one numeric drift.**
   §2b claims `map_insert_abi/update_balance` "42 instructions, num_inputs
   2"; my render measures 43 instructions and num_inputs 3 (key 2 chunks +
   value 1 — the fixture takes two linkage args). Cell-attested report only;
   no code or golden impact (the bzkir digest pins the real bytes). Worth a
   one-line correction since that report is the lane's provenance record.
5. **[minor] Stray untracked files at repo root.** `72---` (contains
   `---CODEWIDTH`) and `72-count---` (contains `---COMMENTWIDTH`) look like
   editor/sed artifacts; `_build-m2b1/`, `_build-m2b2/`, `_build-mre/` are
   build dirs and `.zcodeignore` is session tooling. None are part of the
   lane diff, but `72---`/`72-count---` should be deleted before commit so
   they don't ride along.

## Impossible to verify here

- Actual `/check` + `/prove` acceptance and onchain verify-mode replay of the
  NEW map read/insert candidates (no proof-server/network in this review;
  the lane's readiness claims rest on op-shape fidelity to the capture,
  which I verified group-for-group, plus the plan's established Lane S
  mechanism). This matches the WO's gating model (DETERMINATION E6: full
  un-gating needs the E4/E5 legs, still open).
- `scripts/test/midnight_unlowered_guard.sh` against the lane state — same
  stale-`_build_midnight` harness limitation the finisher reported; no
  verdict claimed by them either.

## Checks run (command → decisive outcome)

```
direnv exec . dune build -j 1 --build-dir _build-mre SCRATCH/.../transcript/render_one.exe   → exit 0
render_one.exe test/golden/midnight/map_read_js/map_read_js.cabol
  → read_balance Ready, blockers [], num_inputs 2; per-op groups = C1 reference (table in §1)
render_one.exe test/golden/midnight/map_insert_twice/map_insert_twice.cabol
  → Ready, 83 instrs, num_inputs 5, 2×(70/10/11/91/A1) with distinct key vars 6,7|9,10
render_one.exe test/golden/midnight/map_data_insert/map_data_insert.cabol
  → not-ready; blockers = data-boundary + type-unsupported + map-transcript-value-unbound;
    value-type-unsupported token ABSENT
render_one.exe test/golden/midnight/map_insert_abi/map_insert_abi.cabol
  → Ready, 43 instrs, num_inputs 3, single insert program (C1-exact)
render_one.exe test/golden/midnight/ledger_read_abi/ledger_read_abi.cabol
  → Lane S scalar pattern identical global mechanics (calibration)
python3 hashlib over {|...|} literals (first-|} rule) → 3× MATCH vs pins
SCRATCH/.../transcript/digest_probe.exe  → 3× MATCH (second method)
shasum -a 256 map_insert_abi/*.bzkir.golden → MATCH re-pinned digests
SCRATCH/.../transcript/evidence_digest.exe → byteLength 65935, sha256 4a655701… = fixture pins
grep phantom field names in read_balance render → 0 occurrences
OUNIT_RUNNER=sequential _build-mre/default/test/test_midnight.exe -only-test 249/250/251
  → OK: Cases: 764 Skip: 761
  … 252/253/254/257/258 → OK: Skip: 759
  … MZK-K suite(5) + MZK-R live pins + FU1:9 → OK: Skip: 757
  … 615 package emitted → OK: Skip: 763
  … 24/151/290/313/MZK-N:7/614 re-pinned → OK: Skip: 758
  … 612 bzkir serializer matches golden → OK: Skip: 763
direnv exec . dune build -j 1 --build-dir _build-mre test/test_midnight.exe → exit 0
```

## Verdict

The lane does what its cells claim, the emission is capture-faithful where it
claims to be and fail-closed where it cannot be, the deletions are all
accounted for (retired fields, conditionalized legacy story, regeneration
mechanics, or the two prescribed semantic flips with stronger replacements),
the digest exception matches its approval exactly, and the goldens carry only
lane consequences. All findings are minor hygiene/documentation items, none
blocking merge.

VERDICT: ACCEPT

1. [minor] Dead-but-exported phantom vocabulary in `direct_zkir_emit.ml`/`.mli`
   (finding 1 above) — drop `.mli` declarations + bodies in the named
   follow-up cell.
2. [minor] DEMO BUG-1 "invariant-key variant" verification leg not pinned
   (finding 2) — add a follow-up test or a GAPS.md entry recording that the
   same-key guard lives at the replay adapter/proof-output layer only.
3. [minor] Evidence-row `transcriptBound` semantics can read true while the
   candidate fail-closes (finding 3) — consider rename or a candidate-level
   mirror; code comment already documents the split.
4. [minor] Correct `transcript/REPORT.md` §2b numbers (43 instrs / num_inputs
   3, not 42/2) — one-line provenance fix.
5. [minor] Delete stray untracked `72---` / `72-count---` before committing
   the lane.
