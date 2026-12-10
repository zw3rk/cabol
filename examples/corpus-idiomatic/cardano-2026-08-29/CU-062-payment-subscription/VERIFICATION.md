# Verification — CU-062-payment-subscription

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-062-payment-subscription --workdir <workdir>` (compiles with `--params` from the unit sidecar at default -O3 and -O1; approved pluc; the default compile takes about 12 minutes on a loaded host)
- exit: 0 (`rows: 518 failures: 0`)
- mechanical state: 259-row original-wire battery PASS (47 accept/accept, 212 reject/reject, 0 disclosed gap) at default and -O1, expect_cabol == expect_original on every row
- diagnostic: contract CU-062-PAYMENT-SUBSCRIPTION compiles clean at default and -O1 with the params sidecar applied

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard parse`, `check` and `compile` (default and -O1) exit 0 (script parameters via r37-batteries/CU-062.params.json). Battery r37-batteries/CU-062.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 259 rows (47 accepts, 212 rejects, e.g. rows init-subscription-with-a-token-fee-and-three-installments and terminate-burns-one-payment-token accept, rows init-start-before-the-validity-upper-bound and extend-spent-datum-is-penalty reject), default and -O1 agree on every row. Log: r37-batteries/CU-062.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean (controller re-gate 2026-09-30)
- (retired form, superseded w3d3) diagnostic: name: PaymentSubscription | params: [Context] | body: [case]

- (retired form, superseded w3d3) controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-062: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-062.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted Extend and MerchantWithdraw spends; the nobody key admits no witness); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (172:11), no artifact. R27 battery CU-062.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-062, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 259-row dual-verdict battery PASS with the approved pluc (47 accept/accept, 212 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, sidecar r36-batteries/CU-062-payment-subscription.params.json), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-062-payment-subscription`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-062-payment-subscription.json: 271 rows, 271 MATCH + 0 disclosed DIFFs (55 original accepts, 216 original rejects), the artifact verdict equals the pluc verdict at default and -O1 on every row, claim FAITHFUL. Example accept row init-subscription-with-an-ada-fee; example reject row init-service-token-absent; the three retired range rows (negative installment time, installment times above 2^62, a head installment above 2^62 in an Extend) now MATCH via the exact indexed forRange step. 259 of the rows are the sibling-lane original-shaped battery (every verdict re-derived against validation.ak, utils.ak and types.ak and matched by this independent artifact), 12 are new fold-carry and range probes.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, wire cite lib/payment-subscription/common/types.ak:51-54, cites, counts) via the unit verifier.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-062, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 259-row wire battery PASS with the approved pluc (47 accept/accept, 212 reject/reject, 0 disclosed)

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-SERVICE-HASH/WS-ACCOUNT-HASH (validator parameters service_policy_i...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## R4 R4MV provenance

- 2026-10-13 (lane R4MV): pascard LIMITATIONS bullet sharpened — MintsAssetExactly (PAS-27) landed the exact-quantity read incl. negative quantities; the named residual is the PAS-01 purpose split + token-possession legs; artifact bytes untouched (accepted row, byte-frozen; route re-run `dune exec pascard -- parse` exit 0).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-062-payment-subscription.cabol: purpose `minting+spending` -> `minting/spending`; CU-062-payment-subscription.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34, CBL-42 → CBL-44, KRD-30 → KRD-31.
