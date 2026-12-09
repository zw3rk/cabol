# Verification — CU-106-opshin-example-micropayments

- date: 2026-09-26 (W2 authoring gate)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-106, default and -O1)
- exit: 0
- mechanical state: 37-row wire battery PASS with the approved pluc at default and -O1 (16 accept/accept, 21 reject/reject, 0 disclosed)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-106-opshin-example-micropayments`
- exit: 0 (rows: 74 failures: 0 = 37 battery rows x default -O3 and -O1, approved pluc)
- mechanical state: compiled clean; 37 rows (16 ACCEPT / 20 REJECT wire rows, 1 purpose row), expect_cabol == expect_original on every row, 0 gap rows

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: micropayments/1 | clauses: 5

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the refrozen Wave 3d-3 continuation 2 compiler
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 59-row, 25 original accepts, 34 original rejects, 59 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-106-opshin-example-micropayments.log). Rows: 59 tested.

## pascard

- lane w3d3: `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-106.json CLAIM-VERIFIED FAITHFUL (66 rows by source verdict: 22 accepts, 44 rejects; 66 agree, 0 diffs; row div-micro-huge-nonce-str accepts the 26-digit nonce 10**25, row rej-micro-replay-nonce-equal rejects); both TearDown and Micropayments arms, real Ed25519 signatures over str(amount)+str(nonce).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- (retired form, superseded w3d2) diagnostic: name: OpshinExampleMicropayments | params: [Context] | body: [case]
- (retired form, superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d2) verdict battery pairs-4.json CU-106: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).
- (retired form, superseded w3d2) lane l88 r27 (PARTIAL, ADDENDUM 13(3)): superseded — r27 battery CU-106.json on the pinned original (micropayments.py:85-107): 6/6 subset rows matched at default and -O1 on distinct-key datums only; the subset missed the same-key case the source rejects (B1), so the PARTIAL claim is withdrawn.
- (retired form, superseded w3d2) lane l88 r30 (RECORDED GAP): r30 refusal battery corpus-idiomatic/cardano-2026-08-29/r30-batteries/CU-106.json — `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown predicate 'KeysDiffer' and no artifact is written (CLAIM-VERIFIED RECORDED-GAP). Retired-form gap proof: r30 same-key wire probes corpus-idiomatic/cardano-2026-08-29/r30-batteries/cu106_samekey.r30.log (same-key TearDown accepted by the retired form, rejected by the source, both levels).
- (retired form, superseded w3d2) lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): the TearDown arm spelled with `if D.alice = D.bob` and the `or` disjunction compiles; `pascard parse` and `pascard check` exit 0 (params [ctx]). R32 battery r32-batteries/CU-106.json verifies all 14 rows at default and -O1 with the pinned pluc (TearDown exact incl the same-key accept/reject pair; 3 FC rows where the source accepts and the artifact rejects; 1 DISCLOSED redeemer-extra-field row whose verdicts match; datum-wrong-arity and mint-purpose twins reject). The r27 PARTIAL-withdrawal and r30 refusal history stay recorded above (superseded).

## R1 C1 provenance

- Teardown membership guard re-spelled to the bare-identifier OR-of-parties form `IF SIGNATORY CONTAINS PUBKEYHASH-ALICE OF PAYMENT-CHANNEL OR SIGNATORY CONTAINS PUBKEYHASH-BOB OF PAYMENT-CHANNEL` (the CU-017-attested shape; the qualified spelling does not parse) — either-party-may-teardown semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH is the CBL-30(3) disclosed placeholder (TO_BE_FILLED_BY_CO...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
