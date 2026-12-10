# Verification — CU-145-plutus-apps-use-case-multisig-state-mach

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.cabol | Contract: CU-145-MULTISIG-STATE-MACHINE | Author: W4-CU-0145-CABOL
- Wave 3f (lane w3f-cu-145-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 5 proposed rows gives 10/10 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU145.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseMultiSigStateMachine | uses: [PlutusV3] | types: 9 | routines: 11 | statements: 1
- (retired form, superseded w3f) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3f) verdict battery pairs-4.json CU-145: BASE-vs-HEAD agree (pinned pluc, default and -O1, 21 contexts).
- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-145.prefail value-proves the pre-r27 form fail-open Cancel arm (time-fence-only admits wrong-state cancels); threshold/value/state gates inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (187:15), no artifact. R27 battery CU-145.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): `pascard check` exit 0; compile exit 0 at default and -O1 (params sidecar r37-batteries/CU-145.params.json); value battery r37-batteries/CU-145.json CLAIM-VERIFIED FAITHFUL (77 rows: 24 accepts, 53 rejects) against the pinned source verdicts at default and -O1 through the pinned pluc (rows acc-propose-valid, acc-addsig-prepends, acc-cancel-at-deadline, acc-pay-partial, acc-pay-finished-all-paid, rej-propose-amount-exceeds-ada, rej-addsig-duplicate, rej-cancel-before-deadline, rej-pay-one-signature, rej-pay-finished-leaves-token, rej-finished-state, rej-purpose-minting among them). The r27 refusal record and prefail probe are retired history (superseded_by pointers in r27-batteries/).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --params <sidecar>` (battery CU-145, default and -O1) plus `python3 test/adabasic/corpus_batteries/CU-145-plutus-apps-use-case-multisig-state-mach_battery.py`
- exit: 0
- mechanical state: compiled clean at default and -O1; 46-row wire battery PASS with the approved pluc (12 accept/accept, 34 reject/reject, 0 disclosed; Wave 3f re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the w3f karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 78-row, 24 original accepts, 54 original rejects, 78 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-145-plutus-apps-use-case-multisig-state-mach.log). Rows: 78 tested. Example accept row acc-propose-valid; example reject row rej-pay-duplicate-key-counts-once.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-145-plutus-apps-use-case-multisig-state-mach.params.json` (test/cardalog/corpus_batteries/); battery: `nix develop -c python3 test/cardalog/corpus_batteries/CU-145-plutus-apps-use-case-multisig-state-mach_battery.py`
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 48-row battery PASS (13 accept / 35 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 26 predicate(s))

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Params relocation: signatories move from makeLift validator parameter ...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
