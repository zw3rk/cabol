# Verification — CU-135-plutus-apps-use-case-auction

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `nix develop -c python3 test/adabasic/corpus_batteries/CU-135-plutus-apps-use-case-auction_battery.py` (`adabasic check`, then `adabasic compile` default and `-O 1`, with `--params` sidecar)
- exit: 0
- mechanical state: 30-row wire battery, 8 accept/accept, 22 reject/reject, disclosed 0, dflt and -O1 agree
- diagnostic: `BATTERY-RESULT: CU-135-plutus-apps-use-case-auction PASS rows=30 b=8 d=22 disclosed=0 dflt_o1_agree=True`

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-135-plutus-apps-use-case-auction --workdir <workdir>` (approved pluc; `--params` from CU-135-plutus-apps-use-case-auction.params.json)
- exit: 0
- mechanical state: 30-row wire battery PASS (8 accept/accept, 21 reject/reject, 1 purpose reject/reject, 0 gap) at default and -O1, 60 runs, 0 failures
- diagnostic: contract CU-135-PLUTUS-AUCTION compiles clean at default and -O1

## cardalog

- command: `cardalog check` and `cardalog compile` (default and `-O 1`) with `--params test/cardalog/corpus_batteries/CU-135-plutus-apps-use-case-auction.params.json`, then `CU-135-plutus-apps-use-case-auction_battery.py` under pinned pluc
- exit: 0
- mechanical state: faithful
- diagnostic: BATTERY-RESULT PASS rows=30 b=8 d=22 disclosed=0 dflt_o1_agree=True

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, sidecar `r36-batteries/CU-135-plutus-apps-use-case-auction.params.json`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-135-plutus-apps-use-case-auction`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-135-plutus-apps-use-case-auction.json: 30 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (30 MATCH + 0 DIFFs: 8 original accepts, 22 original rejects), claim FAITHFUL. Rows reuse the Wave 3d-3 CardaLog original-shaped contexts (test/cardalog/corpus_batteries).
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, wire cite Auction.hs:80-82, cites, counts) via the unit verifier.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseAuction | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-4.json CU-135: BASE-vs-HEAD agree (pinned pluc, default and -O1, 19 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-135.prefail value-proves the pre-r27 form fail-open (low/late bids accept on payback alone); outbid/relock legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (83:15), no artifact. R27 battery CU-135.json: CLAIM-VERIFIED RECORDED-GAP.

## R4-P2 CU-135-plutus-apps-use-case-auction provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the ThreadToken/AuctionParams bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Validator parameters relocated to deployment placeholders (CBL-30(3)):...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
