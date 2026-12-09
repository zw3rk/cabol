# Verification — CU-163-plinth-plutarch-comparison-crowdfund-spe

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-163-plinth-plutarch-comparison-crowdfund-spe --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 108-row wire battery PASS (37 accept/accept, 71 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-163-CROWDFUND compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1; value battery r37-batteries/CU-163.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 108 rows (37 accepts, 71 rejects, e.g. rows acc-donate-new-donor, acc-withdraw-at-deadline and acc-reclaim-first-donor accept, rows rej-donate-non-donor-swap, rej-withdraw-pot-below-goal and rej-reclaim-signer-entry-stays reject), default and -O1 agree on every row. Log: r37-batteries/CU-163.log

- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean (controller re-gate 2026-09-30)
- (retired form, superseded w3d3) diagnostic: name: PlinthPlutarchComparisonCrowdfund | params: [Context] | body: [case]

- (retired form, superseded w3d3) controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-163: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-163.prefail value-proves the pre-r27 form refusal: honest guard inexpressible; located E008 diagnostic, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (141:15), no artifact. R27 battery CU-163.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-163-plinth-plutarch-comparison-crowdfund-spe.abas:18:1: error: [ABAS-E2109]

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-163-plinth-plutarch-comparison-crowdfund-spe`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-163-plinth-plutarch-comparison-crowdfund-spe.json: 108 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (108 MATCH + 0 DIFFs: 37 original accepts, 71 original rejects), claim FAITHFUL. The rows are the 108-row PasCard sibling battery (r37-batteries/CU-163.json) re-encoded with the original's datum and redeemer cites.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, wire cite Crowdfund.hs:201-209, cites, counts) via the unit verifier. The `.prefail.*` gap-proof files are retained untouched.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1]` (battery CU-163, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 108-row wire battery PASS with the approved pluc (37 accept/accept, 71 reject/reject, 0 disclosed)

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): `.karda` datum read `datum`recipient` renamed to the imported record's declared field `datum`beneficiary` (same position-0 PubKeyHash slot; the installed CrowdfundDatumV1 record is the mined CU-011 canonical and this unit's own record names that position `recipient`) — fixes KARD-E2826 at line 158; banner module paragraph updated; `karda check` now exits 0.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
