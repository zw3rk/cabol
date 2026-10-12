# Verification — CU-039-cardano-foundation-template-vault-aiken

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.abas:45:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.cabol:91:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.cabol:91:36: Syntax error |   91 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                 

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.clog:84:58-84:58: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateVault | params: [Context] | body: [case]

## R4-P2 CU-039 provenance (lane R4P2L, 2026-10-13)

- The cardalog artifact was re-expressed per CLG-28/SUB-PARAM-1: the
  `vault_wait_time/1` `:- predicate/argument/determinism` out/semidet triple
  became the declared deployment fact `:- param(vault_wait_time/1).`; the
  `vault_owner/1` declaration and every clause are untouched (its key-hash
  value is identity — SUB-PARAM-1/FAM-2 forbid it in sidecars, so the
  clauseless deployment relation stays); header comment blocks updated to
  match. Row state stays recorded-gap: the check route still refuses at the
  infix `+` in `From > WaitTime + LockTime` (CLOG-LC2-E-PARSE, artifact
  :185, the R1 L1 verified sole blocker — re-verified this lane: with the
  comparison reduced to `From > LockTime` the module checks clean, exit 0,
  manifest `declared_params: ["vault_wait_time/1"]`).
- New file `CU-039-cardano-foundation-template-vault-aiken.deployment.json`
  next to the artifact: `{"params":[{"name":"vault_wait_time","data":"190e10"}]}`
  (representative deployment sample 3600 slots; the source fixes no default —
  vault.py:244-249 applies per deployment; hex machine-validated through the
  shared apply path — a fee-lock cabol compile with this data value emitted
  the applied instance containing `(con data (i 3600))`). The check route
  reads no sidecar; the sidecar is the compile-time deployment input.
- LIMITATIONS.md cardalog section: three bullets sharpened (net-acceptance
  wording, the validator-parameters bullet rewritten to the CLG-28 posture,
  the LD-D3 declaration bullet updated to seven declared + one param), and
  artifact line references in the _SpentDatum bullet re-anchored (+7 shift).
- No other unit files touched; other-language artifacts and sections
  untouched; row state unchanged (recorded-gap).
