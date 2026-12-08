# Verification — CU-089-validity-range-handling

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-089, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 33-row wire battery PASS with the approved pluc (23 accept/accept, 8 reject/reject, 2 disclosed: infinite-sign probes unreachable on the ledger)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol | Contract: CU-089-VALIDITY-RANGE | Author: W1-CU-0089-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: normalize_time_range/1 | clauses: 6

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: KARD-E2832 line 1, column 1-line 1, column 1: the locked module form applies a purpose combinator (KRD-03): name:PlutusV3.spendingValidator[Module.Type; policy]; or name:PlutusV3.rewardingValidator[Module.Type; policy]; or name:PlutusV3.mintingValidator[Module.Type; policy]; or name:PlutusV3.certifyingValidator[Module.Type; policy]; or name:PlutusV3.votingValidator[Module.Type; policy]; or name:PlutusV3.proposingValidator[Module.Type; policy]; or name:PlutusV3.validator[policy]; or name:PlutusV3.anyValidator[policy]; — this artifact applies none

## pascard

- lane w3d3: `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-089.json CLAIM-VERIFIED FAITHFUL (40/40 rows: 21 accepts, 19 rejects, 0 DIFFs; rows acc-always and rej-redeemer-integer): the full normalize_time_range classifier (all arms, resolve_lower/resolve_upper, lower>=upper InvalidRange) observed through the redeemer-claim harness.
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- (retired form, superseded w3d2) diagnostic: name: ValidityRangeHandling | params: [ctx] | body: [accept]
- (retired form, superseded w3d2) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d2) lane l88 r27 (PARTIAL, total-module exception, ADDENDUM 13(3)): r27 battery CU-089.json on the pinned original (validity-range-normalization.ak — a total classifier defining no rejection): 5/5 shape rows accept at default and -O1 (ClosedRange/FromNegInf/ToPosInf/Always/InvalidRange-as-value), preserving the source's totality; no reject rows can exist. Differences disclosed in the header + LIMITATIONS.md (unit where the source returns values; malformed-context rejection is out-of-domain strictness). R27 CLAIM-VERIFIED PARTIAL.
- (retired form, superseded w3d2) lane l88 r31 (PARTIAL, ADDENDUM 16, review r30 B3a): audit confirms the 5 battery rows are original-shaped (source ValidityRange encoding); no rebuild. Real-claim fix: the artifact is a purpose-pinned accept-all SPENDING validator (accepts every spending tx regardless of range — fail-open vs InvalidRange consumers — and rejects every non-spending purpose via the cast); the retired "aborts for none / neither stronger nor weaker" wording was false. See unit header + LIMITATIONS.md pascard section (lane l88 r31). (battery rows accept-closed-range, accept-from-neg-inf, accept-to-pos-inf, accept-always, accept-invalid-range-value — all accept, agreeing with the source).
- (retired form, superseded w3d2) verdict battery pairs-2.json CU-089-validity-range-handling: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01; fix round per the round-1
  lane review's F1): docs-only posture record — LIMITATIONS.md gained the
  "R4-P3 CC-0238 posture" section (re-derivation posture for this unit's
  CC-0238 higher-order-callback bullets: why no locked surface carries the
  function-typed form, the closest sanctioned spelling per language with
  register citations, the future-campaign unblocking condition, and the
  named-reason adjudication of the unit's in/out mesh edges). No artifact,
  test, ledger, or register byte was touched by this lane.
  

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-089-validity-range-handling.cabol: lane `w1-cu-0089-cabol` -> `w1-cu-089-cabol`; CU-089-validity-range-handling.clog: lane `w1-cu-0089-cardalog` -> `w1-cu-089-cardalog`; CU-089-validity-range-handling.pascard: lane `w1-cu-0089-pascard` -> `w1-cu-089-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
