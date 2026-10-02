# CONTROLLER-VERIFY — independent verification of LANE 6 (renderers root-cause)

**Date:** 2026-10-02 · **Verifier:** kimi (controller) · checks run
independently on the implementor's uncommitted tree.

## Verdict: ACCEPT — committed by controller.

## Independent checks

1. **Root-cause evidence, commit-level (controller's own bisect).**
   - `git log -S '0000000000000020'` → the big-endian expectation was
     introduced by `05ba5618b` (2026-07-06, "test(midnight): generate
     length replay ownership") — as the dossier claims.
   - `git show 2a4e131b5` (Lane S, 2026-10-01) touched
     `decimal_to_fixed_width_bytes` in `src/midnight/direct_zkir_emit.ml`
     carrying the LE contract comment ("integer immediates must be
     little-endian. Big-endian here would misparse (e.g. u64 1 as
     2^56)") — the producer flip is real and correctly reasoned.
   - Crux authority verified at the pin:
     `implementer/midnight-r4/upstream/ledger/zkir/src/ir.rs:194` —
     `field_deser` deserializes `Fr` via `Fr::from_le_bytes`, with
     `LoadImm.imm` bound to `field_deser` (:324). A BE `...0020`
     would decode as 2^59, not 32. The renderer (LE) is correct; the
     expectation (BE) was stale. **Fix landed on the convicted side**
     (expectation), with a why-LE comment preventing silent re-drift.

2. **Diff reviewed (21 lines, as disclosed):** two immediates re-pinned
   to LE (`0300000000000000`, `2000000000000000`) + contract comment;
   two `~backend_mode:Compact_managed_zkir` pins on the
   direct-comparison compile calls + FLIP comment (LANE-1 shape;
   semantically right — the scenarios exercise the managed leg).
   Temporary debug instrumentation fully reverted (nothing in the
   diff).

3. **Property harness (controller's own runs):**
   - `generated-model-positive-renderers`: ok at default AND at
     `--seed 51888`.
   - `midnight-direct-comparison-machine-schema`: ok through
     iteration 118, including iteration 117
     `disclosed-bytes-missing-managed-proof-reference` — the exact
     flip-fallout scenario, now green.
   - Full harness (881 s): every property ok until the dossier's §5
     STOP signature reproduced exactly —
     `midnight-proof-runner-replay-schema` iteration 72,
     `verified-ledger-vector-success`: "compileResult.hasErrors
     expected false ... but got true". Iterations 69–71 ok. No
     renderers or comparison failure anywhere in the run. The second
     cause is confirmed pre-existing and independent (the lane's
     controls: lexer-revert, lane-stash, flip-pin — accepted on the
     strength of my own reproduction).

4. **Docs:** the implementor's GAPS.md RESOLVED edit is accurate and
   correctly scoped (does not close the second cause). The controller
   added a new OPEN GAPS.md entry for
   `midnight-proof-runner-replay-schema` iteration 72 with the ranked
   suspect list (mock-delegation drift prime) — the follow-up WO is
   recommended in the campaign's closing report.

## Campaign note

With this commit all six lanes of the flip+verify campaign are
verified and landed: L1 flip (`9a3b2a4ec`), L2 parity (`cf2ec98e7`),
L3 R7 native STOP (`de5aa9a59`), L4 lexer (`f9d5a469e`), L5 divide
(`ce87ef3ea`), L6 this lane.
