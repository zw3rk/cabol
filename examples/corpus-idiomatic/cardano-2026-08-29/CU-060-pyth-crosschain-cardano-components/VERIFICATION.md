# Verification — CU-060-pyth-crosschain-cardano-components

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.cabol | Contract: CU-060-PYTH-PRICE | Author: W5-CU-060-CABOL

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-060.json (sidecar r37-batteries/CU-060.params.json), run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 73 rows (22 accepts, 51 rejects, e.g. rows `single real price accepts` and `register credential certificate accepts` accept, rows `signer window that is an integer rejects` and `one message with a corrupted signature rejects` reject), default and -O1 agree on every row. Log: r37-batteries/CU-060.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean (re-gated post w5-r1-revise 2026-09-30)
- (retired form, superseded w3d3) diagnostic: name: PythCrosschainCardanoComponents | params: [Context] | body: [accept]
- (retired form, superseded w3d3) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-2.json CU-060-pyth-crosschain-cardano-components: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-060.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows on spending plus 2 reject-of-accept rows on the withdraw/publish paths); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (139:11), no artifact. R27 battery CU-060.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-060, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 73-row dual-verdict battery PASS with the approved pluc (22 accept/accept, 51 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` with `--params` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-060-pyth-crosschain-cardano-components`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-060-pyth-crosschain-cardano-components.json: 73 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (73 MATCH + 0 DIFFs: 22 original accepts, 51 original rejects), claim FAITHFUL.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, cites, counts) via the unit verifier.

## cardalog

- 2026-12-09 (Wave 3d-3 pass 3): FAITHFUL. `cardalog check` exit 0 (multi: Certifying+Rewarding, 24 predicates); battery test/cardalog/corpus_batteries/CU-060-pyth-crosschain-cardano-components_battery.py: 73 rows, 22 accept / 51 reject, disclosed=0, dflt_o1_agree=True with the pinned pluc.
- Fixtures: the source's own test_signed_price and test_signer_pubkey (pyth_price.ak:81-85) plus PyNaCl ed25519 messages over deterministic seeds.
- The earlier locked-surface reject-all record (route: locked-surface, clauses: 0) is superseded and lives in git history.

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4BS provenance

- 2026-10-13 (lane R4BS fix round 1, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and the remaining blockers of each bullet (ordering stays refused KARD-E2823; the redeemer stays unreachable; hash/signature/encode classes stand); artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused, goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-060-pyth-crosschain-cardano-components.cabol: purpose `rewarding+certifying` -> `rewarding/certifying`; CU-060-pyth-crosschain-cardano-components.clog: purpose `certifying+rewarding` -> `certifying/rewarding`; CU-060-pyth-crosschain-cardano-components.karda: purpose `certifying+rewarding (publish/withdraw endpoints; no locked combinator for either -- no entry registered)` -> `certifying/rewarding (publish/withdraw endpoints; no locked combinator for either -- no entry registered)`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34, CBL-42 → CBL-44, KRD-30 → KRD-31.
