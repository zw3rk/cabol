# Verification — CU-019-cardano-foundation-template-factory-aike

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.abas:33:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.cabol:72:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.cabol:72:36: Syntax error |   72 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |             

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.clog:50:59-50:59: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateFactory | params: [Context] | body: [require; require; accept]

## R4-P2 R4P2A provenance

- Row CU-019-cardano-foundation-template-factory-aike (adabasic), R4-P2 parameterization re-expression wave (2026-10-13): NO artifact change — `CU-019-cardano-foundation-template-factory-aike.abas` byte-frozen (sha256 80c839bb5b1329da0bef630a9b5b62825e68d3746e137fbc526525f2b8d86f76 before = after); state stays accepted. LIMITATIONS.md adabasic bullets 1–2 sharpened: the parameter-spelling blocker they name is lifted by the landed ABA-35 carrier (R4-P1) — owner (PaymentKeyHash scalar) declarable with the `--params` sidecar; factory_marker_policy residually blocked (PolicyId not in the six declared parameter types); the disclosed monomorphic rendering stands as history per goal §0.7. SS1 derivation (dossier R4-parameterization-design §1 method): this is the only adabasic bullet whose recorded parameter home is instantiation (one-instance rendering); adabasic owns 0 recorded-gap rows, so LIMITATIONS sharpening is the whole lane.

## R4-P2 CU-019-cardano-foundation-template-factory-aike provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the owner/factory_marker_policy bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: owner-parameter bullet sharpened — PAS-26 + SUB-PARAM-1 sidecar now spell the sanctioned substitution channel for exactly this shape (PaymentKeyHash through SignedBy on the era-clause route; probe-measured applied instance carries the 28-byte sidecar constant, ctx-only binder). Artifact bytes NOT touched (accepted row, goal §0.7).

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2830 line 70 col 18 (FactoryDatum not declared by shape-unrecorded FactoryDatumV1, KRD-14)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.
