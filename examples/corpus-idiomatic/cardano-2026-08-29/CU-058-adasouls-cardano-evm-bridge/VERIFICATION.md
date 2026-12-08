# Verification — CU-058-adasouls-cardano-evm-bridge

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.cabol | Contract: CU-058-BRIDGE | Author: W7-CU-0058-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: AdasoulsCardanoEvmBridge | params: [Context] | body: [require; accept]

- controller r1 gate note (corrected 2026-09-30 after the W7 r1 review of CU-133 pascard flagged the
  stale wording): this artifact's A1 header passed the r1 gate AS AUTHORED — no key-block move was
  performed on this file (an earlier version of this note wrongly claimed one).
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-058-adasouls-cardano-evm-bridge: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (12 contexts; verdict-2-20261113.txt).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-058.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted owner-signed matching-hash bridge spend; the zero-key witness admits no signature); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (89:11), no artifact. R27 battery CU-058.json: CLAIM-VERIFIED RECORDED-GAP.
- lane l88 r32 (FAITHFUL, ADDENDUM 16, review r31 B1): the payload-equality leg compiles; r32 battery r32-batteries/CU-058.json verifies 11/11 original-shaped rows at default and -O1 with the pinned pluc (2 accepts + 9 rejects: matching-hash signed spends; cosigned-mismatch, unsigned, wrong-signer, attacker-redeemer, no-datum, datum-int-field, redeemer-tag1, redeemer-int-field, and mint rejects; rows acc-owner-signed-matching, acc-owner-among-signers, rej-cosigned-mismatch, rej-unsigned, rej-wrong-signer, rej-attacker-redeemer-and-signer, rej-no-datum, rej-datum-int-field, rej-redeemer-tag1, rej-redeemer-int-field, rej-mint-purpose-twin). `pascard parse` and `pascard check` exit 0 (params [ctx]). No dropped or narrowed leg; the r27 refusal and vacuous-form history stay recorded above (superseded).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-058, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 17-row original-shaped wire battery PASS with the approved pluc (5 accept/accept, 12 reject/reject, 0 disclosed); every row is cited to bridge.ak lines and carries the original's verdict.

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`) via `_build/default/src/karda/karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- mechanical state: compiled-clean
- diagnostic: clean (the open-world route replaces the v0.1.0 refusal gap)
- battery: 12-row original-shaped battery via the pinned pluc, 2 original accepts, 10 original rejects, 12 MATCH + 0 disclosed DIFFs, 0 wrong-accepts, default and -O1 agree (r36-batteries/CU-058-adasouls-cardano-evm-bridge.log). Claim: FAITHFUL.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: bridge_spend/1 | clauses: 1


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
