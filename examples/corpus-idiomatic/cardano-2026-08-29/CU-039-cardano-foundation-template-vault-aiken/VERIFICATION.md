# Verification — CU-039-cardano-foundation-template-vault-aiken

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-039, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 59-row wire battery PASS with the approved pluc (24 accept/accept, 35 reject/reject, 0 disclosed; Wave 3d-3: FINALIZE-only datum read from the resolved spent input, positional OPEN WithdrawDatum, redeemer dispatched on UN_CONSTR_TAG)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.cabol | Contract: CU-039-VAULT | Author: W1-CU-0039-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.clog:185:21-185:21: invalid character '+'

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3d3c2 karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3c2 battery: 46-row, 18 original accepts, 28 original rejects, 46 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-039-cardano-foundation-template-vault-aiken.log). Rows: 46 tested. Example accept row acc-withdraw-reschedule; example reject row rej-withdraw-lock-equals-bound. Every verdict was re-derived from vault.ak:30-103 and agrees with an independent Python transcription of the handler on all 46 rows.
- (retired form, superseded w3d3c2) the earlier PARTIAL battery over the relocated owner/waitTime datum is replaced by this battery.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateVault | params: [Context] | body: [case]
- (superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-3.json CU-039: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).

- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-039.prefail value-proves the r22 form is vacuous (rejects the source-accepted owner-signed FINALIZE at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E005] (71:44), no artifact. R27 battery CU-039.json: CLAIM-VERIFIED RECORDED-GAP.
- (superseded w3d3) lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1 (`--params corpus-idiomatic/cardano-2026-08-29/r37-batteries/CU-039.params.json`); value battery r37-batteries/CU-039.json CLAIM-VERIFIED PARTIAL (42 rows: 18 original accepts, 24 original rejects; 41 MATCH + 1 disclosed fail-closed DIFF: FINALIZE of a datum-hash UTxO with a witness datum, row disclosed-finalize-hash-datum-utxo; accept rows such as acc-withdraw-datumless-drain and reject rows such as rej-withdraw-lock-equals-bound match the source; pinned pluc, default and -O1 agree).
- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1 (`--params corpus-idiomatic/cardano-2026-08-29/r37-batteries/CU-039.params.json`); value battery r37-batteries/CU-039.json CLAIM-VERIFIED FAITHFUL (46 rows: 18 accepts and 28 rejects match the source, no disclosed difference; datum-hash rows acc-finalize-hash-datum-utxo, rej-finalize-hash-datum-unsupplied, rej-finalize-hash-datum-other-hash, rej-finalize-hash-datum-in-cooldown and rej-finalize-hash-datum-malformed pin the ScriptInfo-datum rule; accept rows such as acc-withdraw-datumless-drain and reject rows such as rej-withdraw-lock-equals-bound match the source; pinned pluc, default and -O1 agree; log r37-batteries/CU-039.log).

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

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-039-cardano-foundation-template-vault-aiken.abas: lane `w1-cu-0039-adabasic` -> `w1-cu-039-adabasic`; CU-039-cardano-foundation-template-vault-aiken.cabol: lane `w1-cu-0039-cabol` -> `w1-cu-039-cabol`; CU-039-cardano-foundation-template-vault-aiken.clog: lane `w1-cu-0039-cardalog` -> `w1-cu-039-cardalog`; CU-039-cardano-foundation-template-vault-aiken.karda: lane `w1-cu-0039-karda` -> `w1-cu-039-karda`; CU-039-cardano-foundation-template-vault-aiken.pascard: lane `w1-cu-0039-pascard` -> `w1-cu-039-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## lane 90 r37 provenance

- 2026-11-25 (lane 90 r37, review r36 B4): record corrected — the source's field reads accept tag-1 and extra-field WithdrawDatum variants, so 2 new DIFF rows join the battery (source-accept, artifact-reject, fail-closed). r37 battery carries the ORIGINAL's verdict in `expect`: 13 rows, 4 original accepts, 9 original rejects, 9 MATCH + 4 disclosed DIFFs, 0 wrong-accepts at both levels. Header, LIMITATIONS.md karda + karda-r37 sections updated; ledger recounts from original verdicts. Claim: PARTIAL.

## lane 90 r36 provenance

- 2026-11-24 (lane 90 r36): artifact rewritten from the redeemer-blind FINALIZE-only spendingValidator form (prior RECORDED-GAP) to the anyValidator + Spending-cast + on[redeemer] dispatch form (WITHDRAW/CANCEL arms fail closed; FINALIZE arm with owner + cool-down fence; other arm rejects). Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; 11-row battery via pluc: 9 MATCH + 2 disclosed DIFFs at both levels, 0 wrong-accepts. LIMITATIONS.md karda section and battery section updated; header banner rewritten. Claim: PARTIAL.
