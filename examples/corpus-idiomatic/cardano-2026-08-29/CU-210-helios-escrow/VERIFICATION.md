# Verification — CU-210-helios-escrow

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact>` (battery CU, default and -O1)-210
- exit: 0
- mechanical state: compiled clean at default and -O1; 76-row wire battery PASS with the approved pluc (33 accept/accept, 43 reject/reject, 0 disclosed; Wave 3d-3 re-expression)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.cabol | Contract: CU-210-HELIOS-ESCROW | Author: W2-CU-210-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: escrow_contract/1 | clauses: 16

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 150, column 5-line 150, column 28: unknown function `EscrowPathValueLegsHold`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-210.json CLAIM-VERIFIED FAITHFUL (73/73 rows: 33 accepts e.g. acc-cancel-benefactor-in-window, acc-complete-payout-300-ada-fee-zero, acc-recycle-honest; 40 rejects e.g. rej-cancel-fee-below-min, rej-complete-fee-over, rej-recycle-one-year-exactly; pinned pluc, default and -O1 agree; r37-batteries/CU-210.log).
- (superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (superseded w3d3) exit: 0
- (superseded w3d3) mechanical state: parsed-clean
- (superseded w3d3) diagnostic: name: HeliosEscrow | params: [Context] | body: [case]
- (superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d3) verdict battery pairs-3.json CU-210: BASE-vs-HEAD agree (pinned pluc, default and -O1, 18 contexts).
- (superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-210.prefail value-proves the pre-r27 form fail-open (past-window cancels, payout-less collects, young-UTxO recycles pass); upper-bound/refund/fee/age legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (134:15), no artifact. R27 battery CU-210.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 C1 provenance

- Both cancel-window membership tests re-spelled to the bare-identifier form (`IF SIGNATORY CONTAINS BENEFACTOR-PKH OF ESCROW-DATUM` / `... BENEFICIARY-PKH OF ESCROW-DATUM`; the qualified spelling does not parse). All three cancel branches reject either way, so the fail-closed posture and the per-leg reject messages are unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## compile-examples provenance

- 2026-10-15 (lane family/compile-examples): WS-TREASURY-PKH usage re-spelled `USAGE BYTE-STRING` (was `USAGE PAYMENT-KEY-HASH`, which expands the picture to X(56) at parse and cannot carry the 28-byte TREASURY_PKH literal, EscrowContract.hl:32-33); literal bytes and consumer unchanged. LIMITATIONS.md cabol bullet added. Artifact now compiles at -O 1.
