# WORK ORDER — R7-FOLLOWUP-2: compact emitter Uint arithmetic typing (compactc 0.31.1 rejects emitted `.compact`)

**Date:** 2026-10-01 · **Implementor:** mus · **Controller:** kimi ·
**No commits** (working tree only; controller commits after verification).

## The defect (CURRENT-LIMITATIONS §8, found by R7 WO §11)

The compact emitter ascribes the declared Working type (`Uint<64>`) to SSA
const re-bindings bound to `+` results. compactc 0.31.1 range inference
computes a wider actual type and rejects all three R7 families:

| Family | compactc 0.31.1 result |
|--------|------------------------|
| `r7_dyn_varying` | exit 255: `line 17 char 9: mismatch between actual type Uint<0..36893488147419103231> and declared type Uint<64> of const binding` |
| `r7_dyn_until` | exit 255: `line 10 char 9: ... Uint<0..18446744073709551617> ...` |
| `r7_dyn_if_defer` | exit 255: `line 12 char 9: ... Uint<0..18446744073709551617> ...` |

The annotation-strip probe (R7 EVIDENCE §11) showed removing `: Uint<64>`
moves the failure to the `return` (`actual return type
Uint<0..18446744073709552128> vs declared Uint<64>`) — ascription tweaks
alone are insufficient; the emitter needs a real typing strategy for
arithmetic.

Emission mechanics: `src/midnight/compact_gen.ml` `render_local_binding`
(~lines 397-407) emits `const <name>__<n>: <type> = <rhs>;` with `<type>`
from `type_annotation` (~line 369) = the declaration's declared
`compact_type`. PIC digit information is available at the IR layer
(DEF-E-09, `src/midnight/midnight_ir.ml` ~1929-1973 already validates
numeric pictures against the `Uint<64>` range).

Pre-existing and orthogonal to the R7 stale-sample fix (`.compact` bytes
identical pre/post `d87cf8601`). R7 is plausibly the first Uint-arithmetic
`.compact` ever fed to compactc (the bulletin board has no Uint arithmetic).

**Blocks:** ZKIR-side convergence evidence for the R7 loop families, and
therefore ZKIR-side closure of the Lane V flip gate (a). The R7 closure
today is exec-side only.

## Mission

1. **Root-cause + upstream idiom study.** Confirm the exact emission sites
   (file:line) that ascribe types to (a) SSA const re-bindings, (b) `return`
   expressions, (c) any other Uint-arithmetic-bearing positions in the three
   R7 families' `.compact`. Then consult the PINNED upstream Compact tooling
   (compactc 0.31.1 — same binary you used in the R7 WO §11 leg; record the
   exact path + version output) for the intended idiom for accumulators /
   arithmetic that stays inside a declared range: narrowed range types
   (`Uint<0..N>` from PIC digits), explicit casts, wraparound operators, or
   restructure. **Cite upstream file/section for whatever idiom you adopt.**
   If no upstream-sanctioned idiom preserves the required semantics, STOP
   and report the options with trade-offs — do not invent a silent semantic
   change.
2. **Semantics decision (surface, don't hide).** Decide explicitly what
   CABOL promises for Midnight numeric overflow (COBOL PIC truncation to
   declared digits? checked reject?) and record it. Check what the CABOL
   surface documents and what the Plutus backend does for size overflow, and
   mirror it. The chosen `.compact` shape must implement exactly that
   semantics — no silent wrap, no silent reject, unless that IS the
   documented semantics.
3. **Implement the typing strategy** in the emitter (`compact_gen.ml` /
   `midnight_ir.ml` type plumbing as needed). Hard requirements:
   - compactc 0.31.1 ACCEPTS all three regenerated R7 `.compact` files
     (exit 0; verbatim output in evidence).
   - Byte-identity: every non-Uint-arithmetic family's `.compact` stays
     byte-identical — `privacy_bulletin_board` above all (it is the Lane V
     parity basis). Enumerate every changed `.compact` golden; each change
     must be attributable to the new typing strategy.
   - Exec-IR and plan/draft/wire artifacts byte-identical unless the
     strategy legitimately changes them (justify per file).
4. **ZKIR-side convergence evidence (the leg R7 could not run).** With
   compactc-accepted layouts, run the ladder: compactc compile → zkir
   keygen → local proof-server 8.0.3 `/check` + `/prove` per case. The
   protocol is already scripted at
   `build/midnight-direct/r7/ladder/r7-rehearse.mjs` (Lane P pattern;
   recreate if stale). Produce the convergence matrix ZKIR-side:
   zero-iteration `[9,1,5]→0`, normal `[1,1,5]→15`, guard `99999` →
   PERFORM-UNROLL-LIMIT (assert NO `/prove` request), across
   varying/until/if-defer, plus trap and replacing cases per the R7 §8
   matrix. Local proof-server only (docker per the established recipe);
   stop containers when done; no testnet/preprod.
5. **Suite green** under default and `CABOL_MIDNIGHT_IR_MINOR=0`
   (test-31 WO-excepted convention stands).

## Boundaries

- Allowed writes: `src/midnight/**`, `test/test_midnight.ml`,
  `test/golden/midnight/**`, dossier dir, `build/midnight-direct/**`
  scratch.
- If the correct strategy requires changes OUTSIDE `src/midnight` (shared
  type plumbing consumed by the Plutus/UPLC line), STOP and report — the
  controller coordinates that change.
- No commits. Dossier:
  `lode/critical-review/midnight-r7-followup2-compact-typing-2026-10-01/EVIDENCE.md`.
- `migration-ledger.json` and other in-tree dirt belong to other campaigns —
  never stage, never touch.
- Load discipline: `dune build -j 1`, hold above 40 5-min avg; docker
  containers stopped when done.
- This gates ZKIR-side closure of flip gate (a) — precision over speed. If
  the honest answer is "no semantics-preserving idiom exists in Compact
  0.31.1", that IS an acceptable verdict: report it with the upstream
  citations.

## Acceptance (controller verifies HARD)

- compactc 0.31.1 exit 0 on all three regenerated R7 `.compact` files
  (verbatim output in evidence), or an honest negative verdict with
  upstream citations.
- Adopted idiom cited to pinned upstream sources; overflow-semantics
  decision recorded and matched to CABOL's documented behavior.
- Byte-identity audit: every changed golden enumerated; bulletin-board
  `.compact` proven byte-identical.
- ZKIR-side convergence matrix through real proof-server 8.0.3 matching the
  R7 §8 exec-side matrix case-for-case (or honest negative).
- Suite green both configs.
