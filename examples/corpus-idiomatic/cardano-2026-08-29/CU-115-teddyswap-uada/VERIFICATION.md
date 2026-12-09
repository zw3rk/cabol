# Verification — CU-115-teddyswap-uada

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-115-teddyswap-uada --workdir <workdir>` (approved pluc; `--params` from CU-115-teddyswap-uada.params.json)
- exit: 0
- mechanical state: 86-row wire battery PASS (30 accept/accept, 53 reject/reject, 3 purpose reject/reject, 0 gap) at default and -O1, 172 runs, 0 failures
- diagnostic: contract CU-115-TEDDYSWAP-UADA compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard parse`, `check` and `compile` (default and -O1) exit 0 (script parameter via r37-batteries/CU-115.params.json). Battery r37-batteries/CU-115.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 77 rows (26 accepts, 51 rejects, e.g. rows mint-withdrawal-present and reward-payout-index-1-last-output accept, rows mint-withdrawal-absent and reward-redeemer-withdraw reject), default and -O1 agree on every row. Log: r37-batteries/CU-115.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean (controller re-gate 2026-09-30)
- (retired form, superseded w3d3) diagnostic: name: TeddySwapUada | params: [Context] | body: [case]

- (retired form, superseded w3d3) controller r1 gate note (corrected 2026-09-30 after the W7 r1 review of CU-133 pascard flagged the
  stale wording): this artifact's A1 header passed the r1 gate AS AUTHORED — no key-block move was
  performed on this file (an earlier version of this note wrongly claimed one).
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-115: BASE-vs-HEAD agree (pinned pluc, default and -O1, 12 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-115.prefail value-proves the pre-r27 form fail-open (guard-free arms accept withdraw-less/NFT-less spends and wrong-arm redeemers); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (124:15), no artifact. R27 battery CU-115.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-115, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 86-row dual-verdict battery PASS with the approved pluc (30 accept/accept, 56 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, `--params` sidecar), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-115-teddyswap-uada`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-115-teddyswap-uada.json: 77 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (77 MATCH + 0 DIFFs: 26 original accepts, 51 original rejects), claim FAITHFUL.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, wire cite util.py:36-45, cites, counts) via the unit verifier.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: uada_staking/1 | clauses: 4

## M3 EP-CABOL purpose:29 evaluation (2026-11-04, lane 48 r8)

- V3 fix: the cabol rewarding leg took the own hash as field 0 of the
  V3 Credential payload (one unwrap, arm-agnostic) — V2->V3 translation:
  StakingCredential wrapper removed by the ledger. Source StakingPtr
  assert has no V3 counterpart (LIMITATIONS.md).
- Maintained test: test/test_ep_purpose.ml `test_m3_cu115_rewarding`
  (`EP-CABOL purpose:29:m3-cu115-rewarding`), ledger-shaped contexts:
- accept: zero-census rewarding (no script-credential movement, empty mint,
  zero-minimum/Nothing fee datum skips the payout)
- accept: valid withdraw/mint-equality (5 lovelace locked at the own
  script credential, nothing unlocked, exactly 5 uADA minted under the
  own hash)
- reject: spending subject via the same entry (boundary decode)
- reject: unequal quantity (same census, 3 uADA minted)
- reject: wrong own hash (payload names a credential with 5 lovelace
  unlocked, nothing locked, no mint — mint-equality fails)

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Fee-params addressing changed: read from the FIRST reference input at ...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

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

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-115-teddyswap-uada.cabol: purpose `minting+spending+rewarding` -> `minting/spending/rewarding`; CU-115-teddyswap-uada.clog: purpose `minting+spending+rewarding` -> `minting/spending/rewarding`; CU-115-teddyswap-uada.karda: purpose `minting+spending+rewarding (one tri-purpose script; no locked combinator for minting or rewarding -- no entry registered)` -> `minting/spending/rewarding (one tri-purpose script; no locked combinator for minting or rewarding -- no entry registered)`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
