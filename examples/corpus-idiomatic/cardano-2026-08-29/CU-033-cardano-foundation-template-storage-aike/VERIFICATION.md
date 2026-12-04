# Verification — CU-033-cardano-foundation-template-storage-aike

- date: 2026-09-26 (W2 authoring gate)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyStorageRegistry | target: PlutusV3 | validators: 1 | validator 1: Storage (purpose: SPENDING, body items: 1)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.cabol | Contract: CU-033-STORAGE | Author: W2-CU-033-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: storage/1 | clauses: 0

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: KARD-E2830 line 58, column 19-line 58, column 32: type RegistryDatum is not declared by the imported module RegistryDatumV1 (RegistryDatumV1): the module's constrType records declare no recorded shape (the module is name-resolvable, shape-unrecorded) (KRD-14)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateStorage | params: [ctx] | body: [require-cardano; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-033-cardano-foundation-template-storage-aike: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).
- lane l88 r27 (FAITHFUL, vacuous source, ADDENDUM 13(3)): r27 battery CU-033.json on the pinned original (storage.ak:11-12 — spend arm is an unconditional hard fail): 3/3 rows match at default and -O1 (0 accepts can exist; 3 rejects). The unit enforces the guard exactly via the documented fail-closed zero-key device (battery rows reject-spend-owner-signed, reject-spend-unsigned, reject-spend-attacker-signed — r27-batteries/CU-033.json, all reject); no artifact change. R27 CLAIM-VERIFIED FAITHFUL.
- lane l88 r31 (FAITHFUL, ADDENDUM 16, review r30 B1 audit): the 3 battery rows are original-shaped (spend always fails, storage.ak:11-12; _datum discarded by the source); no rebuild. Date-note: header date 2026-09-24 vs SOURCE translation date 2026-09-26 record different events; both kept.

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: 56-zero fail-closed device bullet sharpened — PAS-26 channel reaches this shape but the accept-nothing relation is the recorded policy; substitution changes it, preservation requires a never-witnessed sidecar key. Artifact bytes NOT touched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
