# Verification — CU-019-cardano-foundation-template-factory-aike

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-019, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 38-row wire battery PASS with the approved pluc (9 accept/accept, 29 reject/reject, 0 disclosed)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-019-cardano-foundation-template-factory-aike`
- exit: 0 (rows: 76 failures: 0 = 38 battery rows x default -O3 and -O1, approved pluc, `--params` sidecar `CU-019-*.params.json`)
- mechanical state: compiled clean; 38 rows (9 ACCEPT / 27 REJECT wire rows, 2 purpose rows), expect_cabol == expect_original on every row, 0 gap rows

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-019, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 35-row wire battery PASS with the approved pluc (9 accept/accept, 26 reject/reject, 0 disclosed)

## karda

- Wave 3d-3 (open-world re-expression): `PlutusV3.spending[FactoryRedeemer; factory]` with the owner/marker instance literals and the membership folds over the spent input, the continuing output, the mint and the signatories, plus the spent-value strictness by raw Value key enumeration (`tx.in.val` outer keys exactly ADA+marker, marker token keys exactly the marker name). No datum codec is stated, the source ignores its Option<FactoryDatum> datum (factory.ak:23).
- Net acceptance relation: the decision is the source's own CreateProduct check, conjunct by conjunct. 38-row original-shaped battery, 9 original accepts, 29 original rejects, 38 MATCH + 0 disclosed DIFFs, 0 missed accepts at default and -O1. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-3 battery: 38-row, 9 original accepts, 29 original rejects, 38 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-019-cardano-foundation-template-factory-aike.log).

## pascard

- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1 (with the Owner/MarkerPolicy sidecar r37-batteries/CU-019.params.json); value battery r37-batteries/CU-019.json CLAIM-VERIFIED FAITHFUL (42/42 rows: 11 accepts, 31 rejects; pinned pluc, default and -O1). Supersedes the r27 refusal battery CU-019.json (retired history).
- (retired form, superseded w3d2) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d2) exit: 0
- (retired form, superseded w3d2) mechanical state: parsed-clean
- (retired form, superseded w3d2) diagnostic: name: CardanoFoundationTemplateFactory | params: [ctx] | body: [require-cardano; require-cardano; accept]
- (retired form, superseded w3d2) command: `dune exec pascard -- check <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d2) exit: 1
- (retired form, superseded w3d2) diagnostic: CU-019-cardano-foundation-template-factory-aike.pascard:64:41: error: [PASC-EP-E008] 'MintsAssetExactly' needs a PaymentKeyHash const or parameter (the redeemer reads as bytes here)
- (retired form, superseded w3d2) `pascard compile` default and `pascard compile -O 1` exit 1, no artifact (same 64:41 diagnostic)
- (retired form, superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-019.json re-verifies the refusal (CLAIM-VERIFIED RECORDED-GAP): parse exit 0, check and compile (default, -O1) exit 1 with the same located diagnostic, no artifact.

## R4-P2 R4P2A provenance

- Row CU-019-cardano-foundation-template-factory-aike (adabasic), R4-P2 parameterization re-expression wave (2026-10-13): NO artifact change — `CU-019-cardano-foundation-template-factory-aike.abas` byte-frozen (sha256 80c839bb5b1329da0bef630a9b5b62825e68d3746e137fbc526525f2b8d86f76 before = after); state stays accepted. LIMITATIONS.md adabasic bullets 1–2 sharpened: the parameter-spelling blocker they name is lifted by the landed ABA-35 carrier (R4-P1) — owner (PaymentKeyHash scalar) declarable with the `--params` sidecar; factory_marker_policy residually blocked (PolicyId not in the six declared parameter types); the disclosed monomorphic rendering stands as history per goal §0.7. SS1 derivation (dossier R4-parameterization-design §1 method): this is the only adabasic bullet whose recorded parameter home is instantiation (one-instance rendering); adabasic owns 0 recorded-gap rows, so LIMITATIONS sharpening is the whole lane.

## R4-P2 CU-019-cardano-foundation-template-factory-aike provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the owner/factory_marker_policy bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: owner-parameter bullet sharpened — PAS-26 + SUB-PARAM-1 sidecar now spell the sanctioned substitution channel for exactly this shape (PaymentKeyHash through SignedBy on the era-clause route; probe-measured applied instance carries the 28-byte sidecar constant, ctx-only binder). Artifact bytes NOT touched (accepted row, goal §0.7).

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2830 line 70 col 18 (FactoryDatum not declared by shape-unrecorded FactoryDatumV1, KRD-14)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-019-cardano-foundation-template-factory-aike.abas: lane `pilot-cu-0019-adabasic` -> `pilot-cu-019-adabasic`; CU-019-cardano-foundation-template-factory-aike.cabol: lane `pilot-cu-0019-cabol` -> `pilot-cu-019-cabol`; CU-019-cardano-foundation-template-factory-aike.clog: lane `pilot-cu-0019-cardalog` -> `pilot-cu-019-cardalog`; CU-019-cardano-foundation-template-factory-aike.karda: lane `pilot-cu-0019-karda` -> `pilot-cu-019-karda`; CU-019-cardano-foundation-template-factory-aike.pascard: lane `pilot-cu-0019-pascard` -> `pilot-cu-019-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## Lane 88 r26 provenance

- 2026-11-24 (lane 88 r26, review r23 B2): recorded gap. The r22 rewrite's fail-open (owner-signed no-mint and quantity-2 accepts, both source-rejected) is closed by refusal: the mint guard is inexpressible on the locked surface (redeemer-carried policy vs key-gated policy slot; MintsExactlyOne needs an unusable Minting cast). Artifact bytes CHANGED (the rewrite refuses; no artifact ships — the r22 accepted-row bytes are history). Header, LIMITATIONS.md pascard section, and coverage.jsonl row updated to recorded-gap with the live 64:41 refusal.
