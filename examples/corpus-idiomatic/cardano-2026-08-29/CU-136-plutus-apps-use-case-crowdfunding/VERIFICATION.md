# Verification — CU-136-plutus-apps-use-case-crowdfunding

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.abas:84:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.cabol:117:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.cabol:117:36: Syntax error |  117 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                                    ^ |

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.clog:114:52-114:52: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseCrowdfunding | params: [Context] | body: [case]

## R1 L2B provenance

- CU-136-plutus-apps-use-case-crowdfunding.clog: R1 L2B (residual-closure 2026-10-05) re-declared the deployment-parameter relations campaign_deadline/1 and campaign_collection_deadline/1 as `integer::out` producers (header mode sentence updated accordingly; campaign_owner/1 stays `::in`, correctly consuming the tx_signer-bound Owner) — the artifact called them with a fresh variable, the located CLOG-E3009 In-not-bound refusal at 184:34-184:52; with no context producer for a deployment constant, `::out` is the sanctioned spelling (CLG-21/LD-D3), and the clauseless relations still carry no facts so the reject-all posture is unchanged. Route re-run: `dune exec cardalog -- check` exits 0 (cardalog.locked.manifest.v1 rendered). Sibling-language artifacts untouched.

## R4-P2 CU-136-plutus-apps-use-case-crowdfunding provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the Campaign parameters bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.
