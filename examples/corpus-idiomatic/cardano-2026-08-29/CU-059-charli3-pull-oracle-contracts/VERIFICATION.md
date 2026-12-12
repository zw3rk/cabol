# Verification — CU-059-charli3-pull-oracle-contracts

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-059-charli3-pull-oracle-contracts` (compile default and -O1, pinned pluc per row, rc 0 = ACCEPT / rc 6 = REJECT)
- exit: 0, failures: 0
- rows: 2 per level (0 ACCEPT, 2 REJECT), expect_cabol == expect_original on every row
- uplc sha256 default: 14aa6d1c1d802e191ce8b3ea48ca580f9db6b8e51acb22bacf865b287c8243f6
- uplc sha256 -O1: e5589e20e19c3065eb428df72ebb94bbb9c808d651cef4971e6a05d9df899b5f
- artifact byte-identical (RECORDED GAP as recorded; no .cabol change this wave)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: Charli3PullOracleContracts | params: [Context] | body: [case]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-059: BASE-vs-HEAD agree (pinned pluc, default and -O1, 21 contexts).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-059.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted aggregate and settings actions; the zero-key witness admits no signature); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (207:15), no artifact. R27 battery CU-059.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-059-charli3-pull-oracle-contracts.abas:20:19: error: [ABAS-E2103]

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 239, column 5-line 239, column 41: unknown function `NodeMultisigAuthorizesSettingsUpdate`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

- Lane w4c3 (Wave 4c-3 FAITHFUL): `_build/default/src/pascard/pascard_main.exe check CU-059-charli3-pull-oracle-contracts.pascard` exit 0; compile at default and -O1 with --params r37-batteries/CU-059.params.json exit 0; live battery r37-batteries/CU-059.json via scripts/test/pascard/run_battery.py (pinned pluc, 25 rows: rows acc-aggregate-odd-median, acc-aggregate-rate-conversion, acc-aggregate-single-node and acc-aggregate-divergency-outlier accept at default and -O1; rows rej-aggregate-wrong-median, rej-aggregate-missing-signer, rej-aggregate-outlier-rewarded and rej-aggregate-msg-on-reward-account reject at default and -O1): RESULT CLAIM-VERIFIED FAITHFUL.
- Gate 4c (BF-11/BF-12, CU-059): `_build/default/src/pascard/pascard_main.exe check CU-059-charli3-pull-oracle-contracts.pascard` exit 0; compile at default and -O1 with --params r37-batteries/CU-059.params.json exit 0; live battery r37-batteries/CU-059.json via scripts/test/pascard/run_battery.py (pinned pluc, 42 rows: rows acc-aggregate-odd-median, acc-aggmsg-continuation, acc-redeem-node, acc-redeem-platform, acc-manage-update, acc-manage-pause, acc-manage-remove, acc-scaledown-aggstate, acc-scaledown-empty-reward and acc-dismiss-rewards accept at default and -O1; rows rej-aggmsg-value-changed, rej-redeem-node-amount, rej-manage-remove-too-early, rej-scaledown-unexpired, rej-dismiss-too-early and rej-aggregate-msg-on-reward-account reject at default and -O1): RESULT CLAIM-VERIFIED FAITHFUL.
- Gate 4c BF-3 (CU-059 ArmRedeem ordered distribution equality + ArmAggMsg decode): `pascard check` exit 0; compile at default and -O1 with --params r37-batteries/CU-059.params.json exit 0; live battery r37-batteries/CU-059.json via scripts/test/pascard/run_battery.py (pinned pluc, 44 rows: the six oracle_manager (redeemer, datum) arms render with only the companion oracle_nfts mint validator disclosed outside this spending entry; rows rej-redeem-platform-duplicate-key and rej-redeem-node-reordered-dist reject at default and -O1 — PlatformCollect now requires entry-for-entry ledger-order equality with the spent nodes_to_rewards (core/checks.ak:729) and NodeCollect requires the exact first-entry remove_reward_entry remainder in order (core/checks.ak:644-706), and ArmAggMsg decodes the co-spent OdvAggregate AggregateMessage payload as TPairsBI with full key/value validation (core/checks.ak:90-91)): RESULT CLAIM-VERIFIED FAITHFUL.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: oracle_validator/1 | clauses: 9

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## R4PI provenance

- 2026-10-13 (lane R4PI, branch family/r4pi-res01, residual-closure R4 positional-io census class): cabol LIMITATIONS bullets sharpened in place (2): 'find_node_by_signature ... arm 3' and 'auth_by_nft platform-authority leg' — the stale 'value-of-output-asset N is a compile-time literal' / 'no per-input policy-existence probes' claims updated to name the landed runtime-index carriers (CALL "value-of-nth-{input,output}-asset", CBL-31/32; value-pinned by the R4PI concrete-CEK tests); the accepted artifact keeps its census restatement as history (byte-frozen, goal §0.7); remainder (address reads, value-map decomposition) stays recorded under the credential/value classes.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-059-charli3-pull-oracle-contracts.cabol: purpose `spending+minting` -> `spending/minting`; CU-059-charli3-pull-oracle-contracts.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
