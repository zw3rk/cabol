# Verification — CU-018-cardano-foundation-template-escrow-scalu

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-018, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 44-row wire battery PASS with the approved pluc (10 accept/accept, 34 reject/reject, 0 disclosed)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-018-cardano-foundation-template-escrow-scalu --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 44-row wire battery PASS at default and -O1 with dflt/O1 agreement (10 accept/accept-original, 34 reject-original, 0 gap)
- diagnostic: contract CU-018-ESCROW compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.clog:184:35-184:35: invalid character '+'

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3a battery: 43-row, 11 original accepts, 32 original rejects, 43 MATCH, default and -O1 agree under the pinned pluc (r36-batteries/CU-018-cardano-foundation-template-escrow-scalu.log).

## pascard

- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateEscrowScalu | uses: [PlutusV3]
- lane w3a (Wave 3A FAITHFUL, 2026-12-07): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1. Live battery r37-batteries/CU-018.json: CLAIM-VERIFIED FAITHFUL, 39 rows through the pinned pluc at both levels (8 accepts matched, e.g. row acc-deposit-buyer-funds; 31 rejects matched, e.g. row rej-pay-seller-excess; no disclosed difference).
- (retired form, superseded w3a) lane l88 r27: the r27 refusal and prefail battery CU-018.prefail.json target the retired form.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
