# Verification — CU-033-cardano-foundation-template-storage-aike

- date: 2026-09-26 (W2 authoring gate)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-033, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 11-row wire battery PASS with the approved pluc (11 reject/reject, 0 disclosed)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-033-cardano-foundation-template-storage-aike`
- exit: 0 (rows: 22 failures: 0 = 11 battery rows x default -O3 and -O1, approved pluc)
- mechanical state: compiled clean; 11 rows, 0 ACCEPT / 11 REJECT, expect_cabol == expect_original on every row, 0 gap rows
- note: no accept row exists (source accepts nothing), so the ledger class stays RECORDED GAP by the >=1-accept rule

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1]` (test/cardalog/corpus_batteries/CU-033-cardano-foundation-template-storage-aike_battery.py)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 8-row battery PASS (0 accept / 8 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 1 predicate(s))

## karda

- command: `karda check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 0
- Wave 3c battery: 8-row, 0 original accepts, 8 original rejects, 8 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-033-cardano-foundation-template-storage-aike.log). Claim: FAITHFUL.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateStorage | params: [ctx] | body: [require-cardano; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-033-cardano-foundation-template-storage-aike: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).
- lane l88 r27 (FAITHFUL, vacuous source, ADDENDUM 13(3)): r27 battery CU-033.json on the pinned original (storage.ak:11-12 — spend arm is an unconditional hard fail): 3/3 rows match at default and -O1 (0 accepts can exist; 3 rejects). The unit enforces the guard exactly via the documented fail-closed zero-key device (battery rows reject-spend-owner-signed, reject-spend-unsigned, reject-spend-attacker-signed — r27-batteries/CU-033.json, all reject); no artifact change. R27 CLAIM-VERIFIED FAITHFUL.
- lane l88 r31 (FAITHFUL, ADDENDUM 16, review r30 B1 audit): the 3 battery rows are original-shaped (spend always fails, storage.ak:11-12; _datum discarded by the source); no rebuild. Date-note: header date 2026-09-24 vs SOURCE translation date 2026-09-26 record different events; both kept.

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: 56-zero fail-closed device bullet sharpened — PAS-26 channel reaches this shape but the accept-nothing relation is the recorded policy; substitution changes it, preservation requires a never-witnessed sidecar key. Artifact bytes NOT touched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
