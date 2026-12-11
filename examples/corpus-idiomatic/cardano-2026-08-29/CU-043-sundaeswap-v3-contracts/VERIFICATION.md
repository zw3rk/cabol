# Verification — CU-043-sundaeswap-v3-contracts

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-043-sundaeswap-v3-contracts` (compile default and -O1, pinned pluc per row, rc 0 = ACCEPT / rc 6 = REJECT)
- exit: 0, failures: 0
- rows: 2 per level (0 ACCEPT, 2 REJECT), expect_cabol == expect_original on every row
- uplc sha256 default: 6a26ac470b57ea250ac09ab6749fe2df0d843af2457e18e4aaa0b0befa525d52
- uplc sha256 -O1: 6769bef72f967deeb17c7452e0533ff552a7e0284e64daea834d9eee78ed82ee
- artifact byte-identical (RECORDED GAP as recorded; no .cabol change this wave)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: SundaeswapV3Contracts | params: [Context] | body: [case]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-043: BASE-vs-HEAD agree (pinned pluc, default and -O1, 15 contexts).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-043.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted authorized scoop; the authorized-scooper leg is inexpressible); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (74:15), no artifact. R27 battery CU-043.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-043-sundaeswap-v3-contracts.abas:18:1: error: [ABAS-E2109]

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3f karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 49-row, 9 original accepts, 40 original rejects, 48 MATCH + 1 disclosed DIFF, default and -O1 agree under the pinned pluc (r36-batteries/CU-043-sundaeswap-v3-contracts.log). Example accept row manage-update-fees-accept; example reject row createpool-lp-not-sqrt; the disclosed DIFF row is diff-poolscoop-donation-batch-accepted (PoolScoop is not modelled and rejects where the source accepts a donation batch).
- (retired form, superseded w3f) the earlier exit 1 / KARD-E2826 refusal record is withdrawn.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: pool/1 | clauses: 2

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): no artifact change — correct posture. The market-open require's datum key `marketOpen` is outside the installed PoolDatumV1 declared set {identifier, assets, circulatingLp, bidFeesPer10Thousand, askFeesPer10Thousand, feeManager} (the record leaves banner positions 7/8 unnamed); renaming to a declared field would substitute a different policy slot, so the row is recorded-gap: KRD-06's located refusal stands, LIMITATIONS.md karda section sharpened with the blocking form and the unblocking controller decision.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Settings authentication re-keyed from the (settings_policy_id, "settin...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2826 line 300 (marketOpen outside installed PoolDatumV1 declared set)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4BS provenance

- 2026-10-13 (lane R4BS fix round 1, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and the remaining blockers of each bullet (ordering stays refused KARD-E2823; the redeemer stays unreachable; hash/signature/encode classes stand); artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused, goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## R4 R4MV provenance

- 2026-10-13 (lane R4MV): cabol LIMITATIONS bullet sharpened — the mint-census probes (CBL-42) close the fail-open extra-entry corner of the recorded per-name restatement; artifact bytes untouched (accepted row, goal §0.7); route re-run `dune exec cabol -- parse` exit 0.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-043-sundaeswap-v3-contracts.cabol: purpose `spending+minting+rewarding` -> `spending/minting/rewarding`; CU-043-sundaeswap-v3-contracts.clog: purpose `spending+minting` -> `spending/minting`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34, CBL-42 → CBL-44, KRD-30 → KRD-31.

## compile-examples provenance

- 2026-10-15 (lane family/compile-examples): one-token source fix in the cabol artifact (:681): the nested bare `APPEND-BYTES(...)` call spelled `FUNCTION APPEND-BYTES(...)` — the grammar's only function-call form is `FUNCTION name(args)` (parser.mly), a bare `NAME(...)` parses as an array subscript on an undeclared name and died as `[BE-CPS-WF] Free variable: APPEND-BYTES`. Meaning unchanged (same builtin, same operands); the artifact now compiles at -O 1.

## pascard w4c2b provenance

- 2026-12-11 (lane w4c2b): the pascard artifact
  (CU-043-sundaeswap-v3-contracts.pascard deployed with
  r37-batteries/CU-043.params.json) renders the pinned pool
  multivalidator: PoolScoop over all five order kinds and Strategy
  (acc-scoop-donation, acc-scoop-swap-offer-full, acc-scoop-swap-bid,
  acc-scoop-swap-partial-takes, acc-scoop-deposit, acc-scoop-withdraw,
  acc-scoop-record, acc-scoop-strategy-signature,
  acc-scoop-strategy-script, acc-scoop-order-datum-by-hash,
  acc-scoop-two-orders; rejects rej-scoop-market-closed,
  rej-scoop-unauthorized-scooper, rej-scoop-order-missing,
  rej-scoop-fee-undercollected, rej-scoop-max-fee-too-low,
  rej-scoop-swap-overpaid, rej-scoop-datum-changed,
  rej-scoop-duplicate-order), Manage (acc-manage-withdraw-fees,
  acc-manage-update-fees; rej-manage-wrong-pool-input,
  rej-manage-no-withdrawal), CreatePool / MintLP / BurnPool
  (acc-createpool-token-pair, acc-createpool-ada-pair,
  acc-mintlp-valid, acc-burnpool-valid; rej-createpool-lp-not-sqrt,
  rej-createpool-assets-unordered, rej-createpool-fee-too-low,
  rej-createpool-wrong-identifier, rej-createpool-stake-without-inline,
  rej-mintlp-nft-minted, rej-burnpool-extra-mint) and the purpose gate
  (rej-purpose-certifying). Battery r37-batteries/CU-043.json
  (35 rows: 17 accepts, 18 rejects) verifies CLAIM-VERIFIED
  FAITHFUL at default (-O3) and -O1 under the pinned pluc; see
  r37-batteries/CU-043.log. Verdicts were derived from the pinned
  validators/pool.ak, lib/types/{pool,settings,order}.ak,
  lib/calculation/{process,swap,deposit,withdrawal,donation,record,strategy,shared}.ak
  and lib/shared.ak at the pinned commit, with the expected takes
  computed by the same integer formulas (bid/ask 30/10000, base fee
  1000, simple fee 200, strategy fee 500, pool_creation_fee 10000).
