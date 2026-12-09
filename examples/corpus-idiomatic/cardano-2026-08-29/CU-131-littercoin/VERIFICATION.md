# Verification — CU-131-littercoin

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-131-littercoin --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 65-row wire battery PASS (15 accept/accept, 50 reject/reject, 0 disclosed) at default and -O1
- diagnostic: contract CU-131-LITTERCOIN compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-131.json CLAIM-VERIFIED FAITHFUL (65/65 rows: 15 accepts e.g. acc-addada-honest, acc-mint-honest, acc-burn-honest; 50 rejects e.g. rej-addada-rewards-too-few, rej-mint-lc-reaches-ada, rej-burn-merchant-outputs-swapped; pinned pluc, default and -O1 agree; r37-batteries/CU-131.log).
- (superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (superseded w3d3) exit: 0
- (superseded w3d3) mechanical state: parsed-clean
- (superseded w3d3) diagnostic: name: Littercoin | params: [Context] | body: [case]
- (superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d3) verdict battery pairs-3.json CU-131: BASE-vs-HEAD agree (pinned pluc, default and -O1, 15 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-131.prefail value-proves the pre-r27 form fail-open (addAda/mint/burn arms accept on signature alone); thread-token/value legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (111:15), no artifact. R27 battery CU-131.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-131, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 65-row dual-verdict battery PASS with the approved pluc (15 accept/accept, 50 reject/reject, 0 disclosed; Wave 3d-3)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen `karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 continuation 2 battery: 67-row battery: 17 original accepts, 50 original rejects, 67 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-131-littercoin.log). Rows: 67 tested. Example accept row acc-burn-honest; example reject row rej-burn-withdraw-mismatch; example row acc-burn-third-merchant-output-repeats-first.
- (retired form, superseded w3d3c2) The prior located refusal gap is retired.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1]` (battery CU-131, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 38-row wire battery PASS with the approved pluc (8 accept/accept, 30 reject/reject, 0 disclosed)


## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH is the CBL-30(3) disclosed placeholder (VALUE SPACES) stan...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## compile-examples provenance

- 2026-10-15 (lane family/compile-examples): WS-OWNER-PKH usage re-spelled `USAGE BYTE-STRING` (was `USAGE PAYMENT-KEY-HASH`, which expands the picture to X(56) at parse and cannot carry the 28-byte OWNER_PKH literal, lcValidator.hl:54-55); same spelling as the sibling WS-TT-MPH/WS-LC-MPH/WS-MERCH-MPH constants. LIMITATIONS.md cabol bullet added. Artifact now compiles at -O 1.

## Lane 59 C1 value-level cells (2026-11-04, branch family/cabol-corpus-backlog-20261104)

- Classification: (a) — the earlier `Type mismatch: Expected data constant` (lane-45 N5) came from inputs that were not ledger-shaped; no defect. The reviewer-built contexts carried the spent datum as `Constr 0 [Constr 0 [I 0, I 0]]`; the source wire (SOURCE.md, deploy/lc-datum-init.json, Helios 0.12.12 struct encoding) is a bare list, here `List [I 2000000, I 2]` Just-wrapped. Bisected on main 859baa83d: swapping only the datum to the reviewer's Constr shape reproduces the fault; swapping only txId to `Constr 0 [B #00]` or only treasury-donation to `I 0` does not. With ledger-shaped contexts every arm reaches the script's own error term on main and on the branch, at -O 1 and default.
- Route: `_build/default/src/cabol.exe` compile at -O 1 and default, applied with the fixed pluc (/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc). Ledger-shaped V3 contexts (Conway 16-field TxInfo; Spending `Constr 1 [TxOutRef, datum]`; redeemer `Constr 0/1/2` per deploy/redeemer-val-*.json; owner `b9abcf68…7682`). WS-OWN-HASH is an unresolved deployment placeholder, so the census reads 0 and every arm stops at the census gate — the banner's disclosed fail-closed posture.
- Captures: `.../scratchpad/takeover/corpback/r1/cells131/` (`<case>.arg`, `<case>.<O1|default>.out`, `unit.<O1|def>.uplc`). Accept stdout is `(program 1.1.0 (con unit ()))`; rc 6 is rejection. No context accepts (total reject, as disclosed); no wrong accept observed.
- O1 and default agree on all 6 rows (sites below are O1; default sites sit at the same gates):

| case | exit | output |
| --- | --- | --- |
| addada/shaped (redeemer `Constr 0 []`, Just-list datum, continuing output) | 6 | `unit.O1.uplc:2400:69: Evaluation error: Encountered error term` (census gate; placeholder unresolved) |
| mint/owner/shaped (redeemer `Constr 1 []`, owner-signed) | 6 | `unit.O1.uplc:2400:69: Evaluation error: Encountered error term` (census gate) |
| burn/owner/shaped (redeemer `Constr 2 [pkh, tn]`, owner-signed) | 6 | `unit.O1.uplc:2400:69: Evaluation error: Encountered error term` (census gate) |
| no-datum (`Constr 1 []` datum) | 6 | `unit.O1.uplc:2209:69: Evaluation error: Encountered error term` (datum-required gate) |
| unknown-redeemer (`Constr 7 []`) | 6 | `unit.O1.uplc:2400:69: Evaluation error: Encountered error term` |
| wrong-purpose-minting (Minting ScriptInfo) | 6 | `unit.O1.uplc:2724:69: Evaluation error: Encountered error term` (boundary gate) |
