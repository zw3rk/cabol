# Verification — CU-082-wingriders-parsing-comparison

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-082-wingriders-parsing-comparison --workdir <workdir>` (approved pluc; `--params` from CU-082-*.params.json)
- exit: 0
- mechanical state: 74-row wire battery PASS (19 accept/accept, 54 reject/reject incl. 1 purpose, 0 gap) at default and -O1, 148 runs, 0 failures
- diagnostic: contract CU-082-WINGRIDERS-POOL compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-082.json (sidecar r37-batteries/CU-082.params.json), run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 78 rows (20 accepts, 58 rejects, e.g. rows `A1 single request, key beneficiary, swap` and `A3 indices reversed [2,1], compensations in redeemer order` accept, rows `B2 duplicated index [1,1]` and `D1 ADA pool, request input short of the 4000000 oil` reject), default and -O1 agree on every row. Log: r37-batteries/CU-082.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean (controller re-gate 2026-10-02 post-revise; the r1-era E016 rejection was the designed >=2-constructor surface invariant on the superseded draft, not route prelock)
- (retired form, superseded w3d3) diagnostic: name: WingridersParsingComparison | params: [Context] | body: [accept]

- (retired form, superseded w3d3) controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
(retired form, superseded w3d3)   leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
(retired form, superseded w3d3)   canonical order and the comment terminator relocated to the prose end — comment-position edit only,
(retired form, superseded w3d3)   values verified against units.jsonl (coverage controller_fix).
- (retired form, superseded w3d3) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-2.json CU-082-wingriders-parsing-comparison: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-082.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: empty and duplicated request sets accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (165:11), no artifact. R27 battery CU-082.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-082, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 74-row dual-verdict battery PASS with the approved pluc (19 accept/accept, 55 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, `--params` sidecar), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-082-wingriders-parsing-comparison`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-082-wingriders-parsing-comparison.json: 79 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (79 MATCH + 0 DIFFs: 20 original accepts, 59 original rejects), claim FAITHFUL.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, wire cite types.ak:23-36, cites, counts) via the unit verifier.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: CU-082-wingriders-parsing-comparison.clog: ok (Spending, 13 predicate(s))
- Wave 3d-3 pass 3 battery: 74 rows, 19 original accepts, 55 original rejects, all matched, default and -O1 agree under the pinned pluc (FAITHFUL).

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4BS provenance

- 2026-10-13 (lane R4BS fix round 1, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and the remaining blockers of each bullet (ordering stays refused KARD-E2823; the redeemer stays unreachable; hash/signature/encode classes stand); artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused, goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.
