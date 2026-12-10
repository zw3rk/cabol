# Verification — CU-165-plinth-plutarch-comparison-sundaeswap-nf

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.cabol | Contract: CU-165-SETTINGS-NFT | Author: W7-CU-0165-CABOL
- Wave 3f (lane w3f-cu-165-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 4 proposed rows gives 8/8 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU165.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: PlinthPlutarchComparisonSundaeswapNf | params: [Context] | body: [require; require; accept]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-5.json CU-165: BASE-vs-HEAD agree (pinned pluc, default and -O1, 11 contexts).
- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-165.prefail value-proves the pre-r27 form refusal: honest guard inexpressible; located E008 diagnostic, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (129:11), no artifact. R27 battery CU-165.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (artifacts shipped, params sidecar r37-batteries/CU-165.params.json); value battery r37-batteries/CU-165.json CLAIM-VERIFIED FAITHFUL (21 rows: 5 accepts, 16 rejects; rows acc-mint-valid, acc-redeemer-ignored, acc-mint-extra-inputs, acc-mint-valid-after-foreign-outputs, acc-mint-inline-first-then-datumless, rej-mint-qty-two, rej-mint-burn, rej-mint-wrong-name, rej-mint-two-tokens, rej-mint-extra-policy, rej-mint-empty-policy-entry, rej-mint-empty, rej-mint-foreign-policy-only, rej-boot-missing-index, rej-boot-missing-txid, rej-no-settings-output, rej-settings-output-datum-hash, rej-settings-output-no-datum, rej-first-settings-output-datum-less, rej-spending-no-datum, rej-rewarding-purpose) through the pinned pluc; runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-165.json above.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --param ...` (battery CU-165, default and -O1) plus `python3 test/adabasic/corpus_batteries/CU-165-plinth-plutarch-comparison-sundaeswap-nf_battery.py`
- exit: 0
- mechanical state: compiled clean at default and -O1; 13-row wire battery PASS with the approved pluc (2 accept/accept, 11 reject/reject, 0 disclosed; Wave 3f re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 79-row, 25 original accepts, 54 original rejects, 78 MATCH + 1 disclosed DIFF, default and -O1 agree under the pinned pluc (r36-batteries/CU-165-plinth-plutarch-comparison-sundaeswap-nf.log). Rows: 79 tested. Example accept row ms-atleast-2of3-two-sign-accept; example reject row treasury-update-extensions-change-reject; disclosed DIFF row ms-over-bound-nesting-diff (multisig nested four composite levels deep). Verdicts follow mkSettingsValidator (Settings.hs:294-422).
- (retired form, superseded w3f) the earlier refusal record is withdrawn.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-165-plinth-plutarch-comparison-sundaeswap-nf.params.json` (test/cardalog/corpus_batteries/)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 54-row battery PASS (12 accept / 38 reject / 4 disclosed fail-closed; dflt/-O1 agree)
- diagnostic: ok (multi:Spending+Minting, 8 predicate(s))

## R1 C1 provenance

- INSPECT target `TX-INPUT` is a reserved word (src/parser/lexer.mll:300): declared inputs field renamed `TX-INPUTS` with `FIELD-INDEX INPUTS` (CBL-11/GAP-M9), census spelled as the FC04 canonical `INSPECT TX-INPUTS TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO` (GAP-H8 outRef projection) — semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-165-plinth-plutarch-comparison-sundaeswap-nf.cabol: purpose `spending+minting` -> `spending/minting`; CU-165-plinth-plutarch-comparison-sundaeswap-nf.clog: purpose `spending+minting` -> `spending/minting`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## compile-examples provenance

- 2026-10-15 (lane family/compile-examples): SELECT UTXO-REFERENCE literal pins the disclosed all-zero txid + index 0 instantiation stand-in (banner updated); the TO_BE_FILLED_BY_COMPILER spelling is refused (slot needs hash#index) and the source carries no fixed value (pure PTxOutRef parameter, Settings.hs 382, 409; upstream file hash-verified). Same stand-in as the unit's pascard artifact; deployment re-pins. LIMITATIONS.md cabol bullet refreshed. Artifact now compiles at -O 1.
