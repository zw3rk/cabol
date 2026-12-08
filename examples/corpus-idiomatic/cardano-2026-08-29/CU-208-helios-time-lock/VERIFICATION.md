# Verification — CU-208-helios-time-lock

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-208, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 20-row original-shaped wire battery PASS with the approved pluc (9 accept/accept, 11 reject/reject, 0 disclosed); every row is cited to validator.hl lines and carries the original's verdict.

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.cabol | Contract: CU-208-HELIOS-TIME-LOCK | Author: W1-CU-0208-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: time_lock/1 | clauses: 2

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r36, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 52, column 5-line 52, column 27: unknown function `ListDatumTimeLockHolds`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: HeliosTimeLock | params: [Context] | body: [require; require; accept]
- lane l88 r2 port: superseded — `pascard check` exited 0 at port time; the lane l88 r28 bullet below records the current state (check/compile exit 1, located E008, no artifact).
- verdict battery pairs-3.json CU-208: BASE-vs-HEAD agree (pinned pluc, default and -O1, 11 contexts).
- lane l88 r27 (PARTIAL, ADDENDUM 13(3)): superseded — r27 battery CU-208.json verified the beneficiary arm on Constr-0-decoded datums only (7/7 rows at default and -O1); Constr 0 is not the source wire shape (Helios reads List), so that battery did not cover source-shaped data.
- lane l88 r28 (RECORDED GAP): r28 wire probes corpus-idiomatic/cardano-2026-08-29/r28-batteries/cu208_wire.r28.log value-prove the retired r27 artifact wire-wrong on the pinned original's shapes (validator.hl main): it accepts a Constr-0 datum the source rejects (row A, both levels) and rejects List-datums the source accepts (rows B/C, both levels); row D agrees. The body now spells both arms' honest guards; the owner arm's StartsBefore trips the located [PASC-EP-E008] (109:11), so `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with no artifact. R28 refusal battery: CLAIM-VERIFIED RECORDED-GAP.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-208-helios-time-lock.abas: lane `w1-cu-0208-adabasic` -> `w1-cu-208-adabasic`; CU-208-helios-time-lock.cabol: lane `w1-cu-0208-cabol` -> `w1-cu-208-cabol`; CU-208-helios-time-lock.clog: lane `w1-cu-0208-cardalog` -> `w1-cu-208-cardalog`; CU-208-helios-time-lock.karda: lane `w1-cu-0208-karda` -> `w1-cu-208-karda`; CU-208-helios-time-lock.pascard: lane `w1-cu-0208-pascard` -> `w1-cu-208-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
