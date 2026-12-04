# Verification — CU-017-cardano-foundation-template-escrow-aiken

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyEscrowSwap | target: PlutusV3 | validators: 1 | validator 1: Escrow (purpose: SPENDING, body items: 2)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.cabol | Contract: CU-017-ESCROW | Author: PILOT-CU-0017-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: escrow/1 | clauses: 9

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 68, column 5-line 68, column 32: unknown function `EscrowCancelRepaysBothSides`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateEscrowAiken | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-4.json CU-017: BASE-vs-HEAD agree (pinned pluc, default and -O1, 20 contexts).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-017.prefail value-proves the r22 fail-open (2 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (68:15), no artifact. R27 battery CU-017.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 K3 provenance

- CU-017-cardano-foundation-template-escrow-aiken.karda: combinator datum reference retargeted EscrowDatumV1.EscrowDatum -> EscrowDatumV1.initiation (the module's declared tag-0 record of the initiation/active_escrow sum; no single-tag spelling exists for the sum); policy reads no datum field and admits nothing, so the decode narrowing never changes acceptance; combinator comment updated; karda check now exits 0 (was KARD-E2830 at line 63).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-017-cardano-foundation-template-escrow-aiken.abas: lane `pilot-cu-0017-adabasic` -> `pilot-cu-017-adabasic`; CU-017-cardano-foundation-template-escrow-aiken.cabol: lane `pilot-cu-0017-cabol` -> `pilot-cu-017-cabol`; CU-017-cardano-foundation-template-escrow-aiken.clog: lane `pilot-cu-0017-cardalog` -> `pilot-cu-017-cardalog`; CU-017-cardano-foundation-template-escrow-aiken.karda: lane `pilot-cu-0017-karda` -> `pilot-cu-017-karda`; CU-017-cardano-foundation-template-escrow-aiken.pascard: lane `pilot-cu-0017-pascard` -> `pilot-cu-017-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
