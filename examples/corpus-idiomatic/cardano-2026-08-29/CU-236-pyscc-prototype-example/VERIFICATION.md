# Verification — CU-236-pyscc-prototype-example

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-236-pyscc-prototype-example --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 16-row wire battery PASS at default and -O1 with dflt/O1 agreement (8 accept/accept-original, 8 reject-original, 0 gap)
- diagnostic: contract CU-236-PYSCC-CANCEL compiles clean at default and -O1

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard parse`/`check`/`compile` (default and -O1) all exit 0 on the unchanged artifact. Value battery r37-batteries/CU-236.json on original-shaped ScriptContext data (pinned pluc, default and -O1 agree): 6/6 rows match (2 accepts: rows accept-pubkeyhash-signed, accept-pubkeyhash-signed-extra-signer; 4 rejects: rows reject-wrong-signer, reject-missing-signer, reject-malformed-datum, reject-mint-purpose-twin). RESULT: CLAIM-VERIFIED FAITHFUL (r37-batteries/CU-236.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: PysccPrototypeExample | params: [ctx] | body: [require-cardano; accept]

- controller r1 gate note (corrected 2026-09-30 after the W7 r1 review of CU-133 pascard flagged the
  stale wording): this artifact's A1 header passed the r1 gate AS AUTHORED — no key-block move was
  performed on this file (an earlier version of this note wrongly claimed one).
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-236-pyscc-prototype-example: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).
- lane l88 r27 (FAITHFUL, ADDENDUM 13(3)): r27 battery CU-236.json verifies 6/6 rows at default and -O1 (2 accepts + 4 rejects) on the pinned original (OpShin/pyscc:examples/real_sc.py). R27 CLAIM-VERIFIED FAITHFUL.
- lane l88 r31 (FAITHFUL, ADDENDUM 16, review r30 B1 audit): the 6 battery rows are original-shaped (CancelDatum = Constr 0 [pubkeyhash], CancelRedeemer = Constr 0 []); no rebuild. B3e fix: the redeemer is unread on both sides (pyscc does not decode arguments) — no widening. See unit header + LIMITATIONS.md pascard section (lane l88 r31).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-236, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 16-row wire battery PASS with the approved pluc (8 accept/accept, 8 reject/reject, 0 disclosed; Wave 3d-3 tag-agnostic positional datum read)

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3a battery (re-verified Wave 3c): 6-row, 2 original accepts, 4 original rejects, 6 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-236-pyscc-prototype-example.log). Claim: FAITHFUL.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: cancel_spend/1 | clauses: 1

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## lane 90 r37 provenance

- lane 90 r37: battery schema migrated to ORIGINAL-verdict expects (no verdict change); r37 battery: 6 rows, 2/4, all MATCH, 0 wrong-accepts at both levels.
