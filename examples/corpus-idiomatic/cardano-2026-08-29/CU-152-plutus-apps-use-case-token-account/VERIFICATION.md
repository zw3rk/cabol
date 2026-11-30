# Verification — CU-152-plutus-apps-use-case-token-account

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyTokenAccount | target: PlutusV3 | validators: 1 | validator 1: Account (purpose: SPENDING, body items: 1)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.cabol | Contract: CU-152-TOKEN-ACCOUNT | Author: W2-CU-152-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: account_spend/1 | clauses: 1

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 123, column 125-line 123, column 147: unknown function `InputsHoldAccountToken`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseTokenAccount | params: [Context] | body: [accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-152-plutus-apps-use-case-token-account: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).
- lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): rewritten artifact — `pascard check` exit 0; `pascard compile` (default and -O1) exit 0 with sidecar r32-batteries/CU-152.params.json, artifacts to /tmp. Battery r32-batteries/CU-152.json: 10 rows (9 accept/reject + 1 DISCLOSED redeemer-unread). The r27 refusal and fail-open history stays recorded below (superseded).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3), superseded r32): r27 battery CU-152.prefail value-proves the pre-r27 form fail-open (bare accept admits token-less spends the source rejects); param-held currency/token unnameable; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (53:11), no artifact. R27 battery CU-152.json: CLAIM-VERIFIED RECORDED-GAP.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
