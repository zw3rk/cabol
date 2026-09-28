# Verification — CU-016-cardano-foundation-template-editable-nft

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock (re-gated post w3-r1-revise 2026-09-28)
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.cabol:208:36: examples/corpus-idiomatic/cardano-2026-08-29/

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard, snapshot copy)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateEditableNft

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock (re-gated post w3-r1-revise 2026-09-28)
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.abas:80:1: [ABAS-E2101] TARGET requires a dotted target nam

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock (re-gated post w3-r1-revise 2026-09-28)
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.clog:103:59-103:59: inval
