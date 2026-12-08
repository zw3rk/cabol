# Verification — CU-144-plutus-apps-use-case-multisig

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-144, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 23-row original-shaped wire battery PASS with the approved pluc (7 accept/accept, 16 reject/reject, 0 disclosed; Wave 3d-2 OPEN tag-shape); every row is cited to MultiSig.hs lines and carries the original's verdict.

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.cabol | Contract: CU-144-MULTISIG | Author: W1-CU-0144-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/default/src/cardalog/cardalog_main.exe)
- exit: 0
- mechanical state: accepted-locked-check (locked module surface, CLG-21; CLG-11 aggregates route-carried since the L2A landing, residual-closure 2026-10-05; lowering remains accepted-pending-route per A6)
- manifest: entry multisig_spend/1, clauses 3, aggregates [count over multisig_present/2 at 108:5]

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`, one compile per deployment sidecar), executed via the frozen w3d3c2 karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 15-row, 6 original accepts, 9 original rejects, 15 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-144-plutus-apps-use-case-multisig.log). Rows: 15 tested. Example accept row dup-acc-s1-only-counts-two-positions; example reject row rej-nonunit-redeemer.
- Deployment sidecars: r36-batteries/CU-144.params.json (2-of-[A,B,C]), CU-144-dup.params.json ([A,A,B], min 2), CU-144-m0.params.json (min 0).

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard parse` exit 0 (`name: PlutusAppsUseCaseMultiSig`); `pascard check` exit 0; `pascard compile` default and `pascard compile -O 1` exit 0 with artifacts under each of the three deployment sidecars (r37-batteries/CU-144.params.json, CU-144-dup.params.json, CU-144-m0.params.json). Value battery r37-batteries/CU-144.json on original-shaped ScriptContext data (pinned pluc, default and -O1 agree): 15/15 rows match (6 accepts: rows acc-2of3-s1s2, acc-2of3-s2s3-plus-foreign, acc-3of3, dup-acc-s1-only-counts-two-positions, dup-acc-A-and-B, m0-acc-unsigned; 9 rejects: rows rej-1of3, rej-1of3-duplicated-signatory-entry, rej-foreign-only, rej-unsigned, rej-nonunit-datum, rej-mint-purpose-twin, rej-nonunit-redeemer, dup-rej-B-only, m0-rej-mint-twin). RESULT: CLAIM-VERIFIED FAITHFUL (r37-batteries/CU-144.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseMultiSig | params: [Context] | body: [require; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-144-plutus-apps-use-case-multisig: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-144.prefail value-proves the pre-r27 form vacuous (zero-key placeholder rejects every source-shaped spend; n-of-m threshold inexpressible); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (84:11), no artifact. R27 battery CU-144.json: CLAIM-VERIFIED RECORDED-GAP.
- lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 with each of the three sidecars (MAIN worktree CLI, artifacts to /tmp). Battery r32-batteries/CU-144.json: spec.py 10 rows (9 OK + 1 DISCLOSED nonunit-redeemer), spec-dup.py 3 rows, spec-m0.py 2 rows; probe run logs show all-OK except the single DISCLOSED-DIFF at default and -O1.

## R1 C1 provenance

- Threshold scan membership test re-spelled to the bare-identifier form `IF SIGNATORY CONTAINS MULTISIG-SIGNATORY(WS-IDX)` (FC03 canonical CONTAINS + counted PERFORM, CBL-17 exception; the qualified spelling does not parse) — N-of-M semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R1 L2A provenance

- CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.clog: header provenance lines updated — the CLG-11 aggregate forms (count/2, sum/3) are route-carried on the locked check route since the L2A aggregate landing (residual-closure 2026-10-05); the stale pre-landing "pending-route" claims were corrected. Clause bodies unchanged. Route: `cardalog check` exit 0.
- LIMITATIONS.md: cardalog-section gap bullets updated — the CLG-11 aggregate (and locked-surface route) claims now record the route-carried status from the L2A landing; historical lane-uncertainty paragraphs left as written.
- VERIFICATION.md: cardalog section re-gated at the L2A HEAD (exit 0, manifest recorded); prior parse-rejected-route-prelock state superseded.

## R4-P2 CU-144-plutus-apps-use-case-multisig provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the MultiSig parameter bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-144-plutus-apps-use-case-multisig.cabol: lane `w1-cu-0144-cabol` -> `w1-cu-144-cabol`; CU-144-plutus-apps-use-case-multisig.clog: lane `w1-cu-0144-cardalog` -> `w1-cu-144-cardalog`; CU-144-plutus-apps-use-case-multisig.karda: lane `w1-cu-0144-karda` -> `w1-cu-144-karda`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## lane 90 r37 provenance

- lane 90 r37 (review r36 B4): r37 battery carries the ORIGINAL's verdict in `expect`: 17 rows, 9 original accepts, 8 original rejects, all MATCH except disclosed DIFFs, 0 ledger-reachable wrong-accepts at both levels.

## lane 90 r36 provenance

- 2026-11-24 (lane 90 r36, batch W-A): artifact rewritten from the spendingValidator form to
  the anyValidator + Spending-cast + on[redeemer] form (Unit = Constr 0 [] runs the N-of-M
  count idiom with the verbatim >= and message; other arm rejects "bad redeemer").
  Gates run by this lane: `karda compile` exit 0 at default and -O1 (UPLC byte-identical to the
  verified probe); 13-row original-shaped battery via pluc (reviewer args, default and -O1):
  12 MATCH, 0 wrong-accepts, 1 decoder-leniency source-accept rejected (disclosed PARTIAL
  corner). LIMITATIONS.md karda section updated (redeemer-gate/net-relation bullets); header
  banner rewritten.
