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

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-032.prefail value-proves the r22 fail-open (1 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E005] (48:44), no artifact. R27 battery CU-032.json: CLAIM-VERIFIED RECORDED-GAP.
- lane l88 r34 (PARTIAL, ADDENDUM 16, review r33 B2): the owner and m-of-n legs spelled over `PaymentKeyHash`/`Integer` parameters compile; `pascard parse` and `pascard check` exit 0 (params [ctx, owner, o1, o2, o3, required]). R34 battery r32-batteries/CU-032.json verifies 9/9 owner rows under sidecar 1 (required=4 kills the mof legs, incl. the o1+o2 and o1+o2+o3 cross-sign rejects) plus 8 mof rows under sidecar 2 (owner=nobody zero key kills the owner leg but for one disclosed nobody-signs row, incl. the o1-only cross-sign reject) at default and -O1 with the pinned pluc. The r27 refusal and fail-open history stay recorded above (superseded); the r32 combined-deployment battery is superseded by the r34 neutralized deployments.
- lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1, superseded r34): the owner and m-of-n legs spelled over `PaymentKeyHash`/`Integer` parameters compile; `pascard parse` and `pascard check` exit 0 (params [ctx, owner, o1, o2, o3, required]). R32 battery r32-batteries/CU-032.json verifies 7/7 owner rows under sidecar 1 (mof disjunct false throughout) plus 6/6 mof rows under sidecar 2 (owner disjunct false throughout) at default and -O1 with the pinned pluc. The r32 sidecars left the other leg live in each deployment.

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
