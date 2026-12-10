# Verification — CU-159-cardano-open-oracle-protocol

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.cabol | Contract: CU-159-FS-MINTING-POLICY | Author: W5-CU-0159-CABOL
- Wave 3f (lane w3f-cu-159-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 4 proposed rows gives 8/8 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU159.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoOpenOracleProtocol | params: [Context] | body: [accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-159-cardano-open-oracle-protocol: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).
- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-159.prefail value-proves the pre-r27 form fail-open (bare accept admits unsigned/early/auth-less spends); Fs basket gates inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (48:11), no artifact. R27 battery CU-159.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (artifacts shipped); value battery r37-batteries/CU-159.json CLAIM-VERIFIED FAITHFUL (17 rows: 6 accepts, 11 rejects; rows acc-burn-singleton, acc-burn-quantity-5, acc-burn-with-other-mint, acc-own-among-other-inputs, acc-no-datum, acc-inline-datum-ignored, rej-burn-too-little, rej-burn-too-much, rej-no-burn, rej-mint-positive-instead, rej-burn-other-token, rej-burn-other-policy, rej-ada-only-input, rej-two-policies, rej-two-token-names, rej-own-input-missing, rej-minting-purpose) through the pinned pluc; runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-159.json above.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --param ...` (battery CU-159, default and -O1) plus `python3 test/adabasic/corpus_batteries/CU-159-cardano-open-oracle-protocol_battery.py`
- exit: 0
- mechanical state: compiled clean at default and -O1; 24-row wire battery PASS with the approved pluc (6 accept/accept, 18 reject/reject, 0 disclosed; Wave 3f re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen w3f karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 25-row, 12 original accepts, 13 original rejects, 25 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-159-cardano-open-oracle-protocol.log). Example accept row acc-burn-single-token; example reject row rej-burn-too-few. Verdicts were derived from Plutus.hs:39-43 and Aux.hs:419-453, not from the artifact.
- (retired form, superseded w3f) the earlier exit 1 / KARD-E2905 refusal record is withdrawn.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1]` (test/cardalog/corpus_batteries/CU-159-cardano-open-oracle-protocol_battery.py)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 25-row battery PASS (12 accept / 13 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 1 predicate(s))

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-159-cardano-open-oracle-protocol.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifact; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
