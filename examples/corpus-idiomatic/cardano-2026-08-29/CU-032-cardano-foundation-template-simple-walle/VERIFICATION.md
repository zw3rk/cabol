# Verification — CU-032-cardano-foundation-template-simple-walle

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilySimpleWallet | target: PlutusV3 | validators: 1 | validator 1: MultisigWallet (purpose: SPENDING, body items: 1)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.cabol | Contract: CU-032-SIMPLE-WALLET | Author: PILOT-CU-0032-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/default/src/cardalog/cardalog_main.exe)
- exit: 0
- mechanical state: accepted-locked-check (locked module surface, CLG-21; CLG-11 aggregates route-carried since the L2A landing, residual-closure 2026-10-05; lowering remains accepted-pending-route per A6)
- manifest: entry multisig_wallet_spend/1, clauses 7, aggregates [count over owner_signed/2 at 80:5]

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: ok: examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.karda

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateSimpleWallet | params: [Context] | body: [require-cardano; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-032-cardano-foundation-template-simple-walle: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).

## R1 L2A provenance

- CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.clog: header provenance lines updated — the CLG-11 aggregate forms (count/2, sum/3) are route-carried on the locked check route since the L2A aggregate landing (residual-closure 2026-10-05); the stale pre-landing "pending-route" claims were corrected. Clause bodies unchanged. Route: `cardalog check` exit 0.
- LIMITATIONS.md: cardalog-section gap bullets updated — the CLG-11 aggregate (and locked-surface route) claims now record the route-carried status from the L2A landing; historical lane-uncertainty paragraphs left as written.
- VERIFICATION.md: cardalog section re-gated at the L2A HEAD (exit 0, manifest recorded); prior parse-rejected-route-prelock state superseded.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-032-cardano-foundation-template-simple-walle.abas: lane `pilot-cu-0032-adabasic` -> `pilot-cu-032-adabasic`; CU-032-cardano-foundation-template-simple-walle.cabol: lane `pilot-cu-0032-cabol` -> `pilot-cu-032-cabol`; CU-032-cardano-foundation-template-simple-walle.clog: lane `pilot-cu-0032-cardalog` -> `pilot-cu-032-cardalog`; CU-032-cardano-foundation-template-simple-walle.karda: lane `pilot-cu-0032-karda` -> `pilot-cu-032-karda`; CU-032-cardano-foundation-template-simple-walle.pascard: lane `pilot-cu-0032-pascard` -> `pilot-cu-032-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## lane 90 r37 provenance

- lane 90 r37 (review r36 B4): r37 battery carries the ORIGINAL's verdict in `expect`: 8 rows, 5 original accepts, 3 original rejects, 7 MATCH + 1 disclosed DIFF (source-built-no-required-signers: witness-signed source-built spend accepted by the source's vkey-witness authorization, rejected at the signatories gate), 0 wrong-accepts at both levels.

## lane 90 r36 provenance

- 2026-11-24 (lane 90 r36): artifact rewritten from the datum-requiring spendingValidator form to the datumless anyValidator form (explicit Spending cast, no datum decode, no redeemer dispatch, owner pinned as instance 0x literal). Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; 7-row original-shaped battery via the pinned pluc (/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc): 7 MATCH at both levels, 0 wrong-accepts. LIMITATIONS.md karda section rewritten (fix bullets + disclosed deviations); header banner rewritten.
