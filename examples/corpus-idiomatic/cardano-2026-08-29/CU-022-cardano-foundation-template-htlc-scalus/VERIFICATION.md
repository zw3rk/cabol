# Verification — CU-022-cardano-foundation-template-htlc-scalus

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyHtlcSwap | target: PlutusV3 | validators: 1 | validator 1: Htlc (purpose: SPENDING, body items: 2)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.cabol | Contract: CU-022-HTLC | Author: W1-CU-0022-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: htlc_spend/1 | clauses: 4

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: ok: examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.karda

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateHtlcScalus | params: [Context] | body: [case]

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-022-cardano-foundation-template-htlc-scalus.abas: lane `w1-cu-0022-adabasic` -> `w1-cu-022-adabasic`; CU-022-cardano-foundation-template-htlc-scalus.cabol: lane `w1-cu-0022-cabol` -> `w1-cu-022-cabol`; CU-022-cardano-foundation-template-htlc-scalus.clog: lane `w1-cu-0022-cardalog` -> `w1-cu-022-cardalog`; CU-022-cardano-foundation-template-htlc-scalus.karda: lane `w1-cu-0022-karda` -> `w1-cu-022-karda`; CU-022-cardano-foundation-template-htlc-scalus.pascard: lane `w1-cu-0022-pascard` -> `w1-cu-022-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## lane 90 r36 provenance

- 2026-11-24 (lane 90 r36): artifact rewritten from the redeemer-blind spendingValidator form to the anyValidator + on[redeemer] dispatch form (Timeout Constr 0 [] with inclusive lower fence + committer signature; Reveal Constr 1 [preimage] with strict upper fence + receiver signature + sha256 preimage check against datum image; other arm rejects). Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; 12-row original-shaped battery via the pinned pluc (/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc): 11 MATCH, 1 source-accept/artifact-reject (sha256-for-sha3_256 hash deviation) at both levels, 0 wrong-accepts. LIMITATIONS.md karda section rewritten (fix bullets + disclosed deviations); header banner rewritten.

## lane 90 r37 provenance

- 2026-11-25 (lane 90 r37, review r36 B4): sha3_256 exposed on the locked surface, Reveal arm checks the source's own sha3_256 leg (sha3_256[preimage] = datum`image). Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; r37 12-row original-shaped battery via the pinned pluc: 12 MATCH (3 original-accept, 9 original-reject), 0 DIFFs, 0 wrong-accepts at both levels — class PARTIAL overturned to FAITHFUL. LIMITATIONS.md karda + karda-r37 battery sections rewritten; header banner rewritten.
