# Verification — CU-162-plinth-plutarch-comparison-guardrail-pro

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-162-plinth-plutarch-comparison-guardrail-pro --compile-timeout 1200` (approved pluc, `--params` sidecar CU-162-...params.json)
- exit: 0
- mechanical state: 70-row wire battery PASS (27 accept/accept, 43 reject/reject, 0 disclosed) at default and -O1, `rows: 140 failures: 0`
- diagnostic: contract CU-162-GUARDRAIL compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard parse`, `check` and `compile` (default and -O1, with --params r37-batteries/CU-162.params.json) exit 0. Battery r37-batteries/CU-162.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 70 rows (27 accepts, 43 rejects, e.g. rows acc-id1-in-range, acc-id3-rational-unnormalised, acc-ids-1-3-8, acc-id14-three-levels and acc-treasury-withdrawals accept, rows rej-id1-below-min, rej-id4-extra-actual, rej-ids-descending, rej-id99-beyond, rej-info-action and rej-purpose-spending reject), default and -O1 verdicts agree with the source verdict on every row, zero MISMATCH.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: PlinthPlutarchComparisonGuardrailPro | params: [Context] | body: [require; accept]
- (retired form, superseded w3d3) controller r1 gate fix (2026-09-29): 2026-09-29 r1 gate: controller header-layout fix — moved the 12-key provenance block to the file top (A1 begins-with rule) and unwrapped the purpose value; pins unchanged (verified from the fixed header); purpose continuation joined (pascard plain-indent variant)
- (retired form, superseded w3d3) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-2.json CU-162-plinth-plutarch-comparison-guardrail-pro: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-162.prefail value-proves the pre-r27 form refusal: honest guard inexpressible; located E008 diagnostic, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (114:11), no artifact. R27 battery CU-162.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --params <sidecar>` (battery CU-162, default and -O1)
- exit: 0
- mechanical state: 70-row wire battery PASS with the approved pluc at default and -O1 (27 accept/accept, 43 reject/reject, 0 disclosed)

## karda

- command: `karda check` and `karda compile --params r36-batteries/CU-162-plinth-plutarch-comparison-guardrail-pro.params.json` (and the wide sidecar r36-batteries/CU-162-wide.params.json for five rows) at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-162-plinth-plutarch-comparison-guardrail-pro`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-162-plinth-plutarch-comparison-guardrail-pro.json: 77-row, 32 original accepts, 45 original rejects, 77 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc, claim FAITHFUL. Rows: 77 tested. Example accept row acc-id14-three-levels; example reject row rej-ids-descending; the four retired unrolling-bound rows (three-element lists, two-element third level, four nested levels) now MATCH via the forRange walks and the five-level unrolling.
- checker: `scripts/test/family/check_karda_corpus_records.py --check --units CU-162-plinth-plutarch-comparison-guardrail-pro` (original-sha, cites, counts).

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-162, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 70-row wire battery PASS with the approved pluc (27 accept/accept, 43 reject/reject, 0 disclosed)

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4 R4MO provenance

Lane R4MO (map operations census class, 2026-10-13) appended a
`## R4-MO map-operations posture` section to this unit's LIMITATIONS.md
(no artifact bytes changed — accepted rows stay byte-frozen): the
per-bullet sharpening of the map-operations class posture against the
landed cabol keyed datum-map probes (`map-value-of-key`,
`map-contains-key`, `map-entry-count`, `data-as-integer`,
`data-as-bytestring`, src/cps/transform.ml) and the standing residuals
named per bullet (loop-bound map iteration; votes view). Value-level
evidence: the R4-MO block in test/test_call_cps.ml (13 tests, concrete V3
fixtures through the reference evaluator).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
