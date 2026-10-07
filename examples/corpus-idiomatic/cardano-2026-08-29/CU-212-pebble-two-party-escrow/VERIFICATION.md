# Verification — CU-212-pebble-two-party-escrow

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.abas:104:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.cabol:185:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.cabol:185:36: Syntax error |  185 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                                    ^ | Error: Unknown keyword '0' | Did you me

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.clog:162:42-162:42: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PebbleTwoPartyEscrow | params: [Context] | body: [case]

## R1 L2B provenance

- CU-212-pebble-two-party-escrow.clog: R1 L2B (residual-closure 2026-10-05) reordered each clause body so the signer key is bound from the context (tx_signer/2) BEFORE the escrow_buyer/escrow_seller deployment-filter goal (accept 242:19-242:25 was the located CLOG-E3009 In-not-bound refusal; refund and settle carried the same fresh-key shape behind the first error). Declared modes unchanged — ::in filters over a bound key exactly as the artifact header documents (the class card's bind-from-context fix; the CU-136 campaign_owner/1 pattern). Clauseless relations still carry no facts, so the unsatisfiable-until-deployment posture is unchanged. Route re-run: `dune exec cardalog -- check` exits 0 (cardalog.locked.manifest.v1 rendered). Sibling-language artifacts untouched.
