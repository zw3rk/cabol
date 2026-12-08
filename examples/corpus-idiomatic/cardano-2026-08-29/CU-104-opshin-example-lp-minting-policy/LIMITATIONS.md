# LIMITATIONS — CU-104-opshin-example-lp-minting-policy

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Net acceptance: artifact accepts nothing — strictly stronger than the source (fail-closed, CBL-28(b)); the source accepts LP mints/burns whose every minted name carries its pool NFT (exactly one unit) first among the scanned inputs.
- Minted-name enumeration (source lines 29-30) inexpressible: no map-name intrinsic (CBL-25); the inner per-policy token map is reachable only as a loop-bound raw Data value and no reviewed artifact iterates one.
- Per-input exact-1 probe (source lines 5-8, 14-16) inexpressible — R4PI 2026-10-13 sharpen: the index operand is no longer literal-only (CALL "value-of-nth-input-asset ix policy name", CBL-31/32, reads inputs[ix] at any runtime index, fail-closed); the probe stays unexpressible as a per-input quantification because it needs to enumerate ALL inputs and there is still no input-count intrinsic to bound the walk (CBL-25)
- value-spent-of-asset sum substitute refused (A2): incomparable acceptance — accepts 2+(-1)=1 splits the source rejects, rejects 1+1 spreads the source accepts, and is blind to the missing-entry KeyError strictness.
- Source scan-order strictness (first probed input lacking the entry errors the validator; inputs after the ==1 match are never probed) unexpressible — folded into the same per-input gap.
- Parameter pool_nft_cs -> WS-POOL-NFT-CS PIC X(28) VALUE SPACES (CBL-30(3)): a minting policy has no datum to relocate it to, so deployment-time substitution replaces opshin's apply_parameters currying (instance/trust-model change, disclosed in banner). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — POOL-NFT-CS as a declared leading Data binder with the pool NFT currency symbol applied from the sidecar (deployment-time substitution replacing opshin's apply_parameters currying, now with a sanctioned spelling); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- A non-canonical empty token map under the own policy would reject here where the source accepts vacuously (unreachable via ledger-canonical mint values; CU-084 precedent claim reused).
- No parse/build run by this lane (lane law; controller verifies the route) — accepted-pending-route status is the controller's to confirm.

Lane uncertainties for the reviewer: No parse/build was run (lane law: controller verifies; the ask forbids running compilers). Conformance is argued from reviewed precedents: byte-locked LOCK, Phase 8 FC01 fixture, style guide incl. v1.1, CU-084 (r2-accepted), CU-095/CU-201 (same wave). The PERFORM VARYING map line reaches col 74, byte-shape identical to the accepted CU-084:98; if the route enforces col 72, both need the same fix. A nested PERFORM VARYING over a loop-bound MAP-OF-declared WORKING-STORAGE item might make the minted-name enumeration expressible (src/cps/transform_perform.ml requires a MAP-OF-declared name); no reviewed artifact uses that form, so I did not build the spine on it — flagged for the reviewer. CU-084's 'serializers emit no empty token maps' claim is reused for the presence gate's corner behavior.

## pascard

- Lane w3c (2026-12-08, FAITHFUL): the Wave 3c-2 compositional surface renders the opshin LP policy over the original wire ABI: the pool NFT PolicyId is the sole script parameter PoolNftCs, valued by the deployment sidecar r37-batteries/CU-104-opshin-example-lp-minting-policy.params.json, and the minting ScriptInfo constr 0 [own policy] is taken through the `as TMintingScript` cast, so any other purpose fails closed like the source `assert False` (row rej-spending-purpose). The per-name backing scan folds Tx.Mint entries under the own policy and, for each, scans Tx.Inputs in order with InAsset of PoolNftCs and the minted token name: quantity one ends the scan, a present quantity other than one continues it, an absent entry rejects like the opshin dict subscript (rows acc-single-name-backed, acc-two-names-one-input, acc-two-names-two-inputs, acc-qty-two-then-backed, acc-burn-name-backed, acc-foreign-mint-ignored and acc-later-input-not-probed accept; rows rej-no-nft-input, rej-nft-wrong-name, rej-nft-qty-two-only, rej-second-name-unbacked, rej-ada-input-before-nft, rej-no-inputs, rej-empty-mint and rej-only-foreign-mint reject). Live battery r37-batteries/CU-104.json: 16 rows, CLAIM-VERIFIED FAITHFUL at default and -O1 with zero fail-open rows. The source message 'Invalid purpose' is dropped (PAS-15(4)); the source has no signers, deadlines, outputs, or datum and none is added.
- (retired form, superseded w3c) Lane l88 r27 RECORDED-GAP: the locked-surface corpus form was a bare accept that admitted every unbacked LP mint, so it refused instead of shipping the fail-open guard; retired by the FAITHFUL rewrite above (r27-batteries/CU-104.retired.pascard keeps the form for the prefail probe).

## adabasic

- FAITHFUL (Wave 3d-2 open-world re-expression, ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Lp MINTING CONTEXT Ctx` with the `SpendsPoolNft` helper) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling (refused with [ABAS-E2107]) is replaced. The Wave 3d-2 battery has 16 original-shaped rows: 7 accept/accept, 9 reject/reject, 0 disclosed, at default and -O1 (approved pluc).
- `has_nft` (lp_minting_policy.py:5-8) is the positional double subscript `value[pool_nft_cs][pool_nft_tn] == 1`: the artifact renders the opshin missing-key raise as `Missed` (a probed input whose pool policy or token name is absent rejects) and a present-but-unequal quantity as a continued scan. `spends_pool_nft` (:11-17) is the ordered scan that returns True at the first backing input: the artifact's `Backed` flag skips the remaining inputs, so later inputs are never probed exactly as the source never probes them. The validator (:20-31) pins the pool NFT policy as its sole script `PARAMETER PoolNft`, takes the own symbol from the Minting `Ctx.Subject` (any other purpose fails the MINTING dispatch like the source `assert False`, :27), and asserts the scan for every minted name under the own symbol (:29-31) with at least one such entry (a missing own symbol rejects, :29, as do empty and foreign-only mints). The minted quantities are never read — a burn of a backed name passes (:29-31) — and the redeemer is not read.
- The source message 'Invalid purpose' (:27) is dropped; the source reads no signers, deadlines, outputs, or datum and none is added. A present-but-empty inner token map under the own symbol (ledger-non-canonical) would pass the source loop vacuously but is rejected here; it is not fed.

## karda

- Wave 3d-3 continuation 2 (FAITHFUL, 2026-12-08): the unit is `PlutusV3.minting[`data; lp]`. The pool NFT policy (the script parameter pool_nft_cs, lp_minting_policy.py:20-21) is the deployment parameter `pool: PlutusV3.param[`bytes28]`, applied from the `--params` sidecar `r36-batteries/CU-104-opshin-example-lp-minting-policy.params.json`; the redeemer is any Data and is never read; non-minting purposes reject (the source assert False, line 27, row rej-spending-purpose).
- Minted names (line 29): the names are the keys of the own-policy entry of the mint field (`tx.mintdata @ own`); an absent own entry rejects (rows rej-empty-mint, rej-only-foreign-mint) and foreign entries are never read (rows acc-foreign-mint-ignored, acc-foreign-then-own-multi-name). The same per-name scan runs for every name through an each lambda over the decoded own-policy map, with no bound on the number of names (rows acc-two-names-one-input, acc-two-names-two-inputs, acc-three-names-one-input, acc-three-names-three-inputs, acc-four-names-one-input, acc-six-names-one-input, rej-second-name-unbacked, rej-three-names-third-unbacked, rej-six-names-last-unbacked).
- Pool NFT scan (lines 5-17, 30-31): the source scans the inputs in order with strict subscripts, erroring at the first input that lacks the pool entry or the name and succeeding at the first input whose quantity is exactly 1 (other quantities are skipped). The artifact reads q = `tx.in.asset . (pool; name)` per input (an absent entry reads 0) and accepts iff there is a hit (q = 1) and the first non-skipped input (q = 1 or q = 0) is a hit, by indexing the q = 1 vector at the first row where q = 1 or q = 0. No hit rejects (rows rej-nft-qty-two-only, rej-no-nft-input, rej-nft-wrong-name, rej-no-inputs); no error accepts (rows acc-qty-two-then-backed, acc-later-input-not-probed); the first non-skipped input decides (rows acc-hit-before-error, rej-error-before-hit, rej-ada-input-before-nft, acc-two-hits-one-error-after, acc-skip-two-then-hit-then-error, rej-error-then-two-hits, acc-multi-hit-multi-error). A value entry stored with an explicit zero quantity (ledger-non-canonical) reads as absent.
- A burn is a name too and the quantity is never read, as in the source (row acc-burn-name-backed).
- Net acceptance relation: 29-row original-shaped battery, 16 original accepts, 13 original rejects, 29 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1 (with the sidecar); `karda check` exit 0.

## cardalog

- Minting-purpose narrowing (source :24-27) inexpressible: no minting-purpose constructor in the locked head schema (would-be minting_script/1 unattested in every canonical .clog); under reject-all no context of any purpose is accepted.
- tx mint field (TxInfo field 4) unexposed: minted-names enumeration tx.mint[own_symbol].keys() (source :29) has no locked relation.
- tx inputs field (field 0) unexposed: spends_pool_nft input scan (source :11-17, :31) has no locked relation.
- Resolved-output value lookup with exact quantity == 1 (source :5-8) inexpressible: no value/asset relation on the locked surface.
- Universal quantification over minted LP names (source :30-31) inexpressible: forall/2 excluded (CLG-15).
- Whole policy inexpressible, so CLG-17 rung (b) reject-all: lp_mint/1 declared with no clause; net acceptance relation strictly stronger than the source — every context rejects where the source conditionally accepts an NFT-backed LP mint; nothing is accepted where the source rejects.
- Parameter pool_nft_cs (PolicyId, source :20-21): deployment-applied, no locked parameter syntax, no cardalog call site (feeds only gapped value checks), no hex literal fabricated (CLG-19.3; CU-019/CU-095 disposition).
- Source has no redeemer (opshin 2-arg minting shape = parameter + context, per pinned-snapshot parameterized.py:10 / nft_minting_policy.py:10): no tag facts kept, unlike CU-052/CU-095 which had redeemer tags — nothing dropped.
- The source's vacuous empty-minted-names accept also rejects in the artifact (disclosed strictly-stronger direction).
- No datum module imported: a minting policy receives no spent datum and the source declares none (CU-084/CU-201/CU-095 precedent).
- No traversal_bound declared: no clause enumerates signatories; unused bounds are located errors (LD-D2, CLG-13); no LD-D3 directives because there are no user-defined relations.
- Arity mapping: the source's two-argument applied shape (parameter, context) maps onto export_validator's one ground context argument (LD-D1); the parameter rides in deployment configuration — nominal arity change, not semantic (CU-084 disposition).
- Check route not run (lane forbidden from running parsers/compilers): accepted-pending-route per A6 on the recorded HARNESS.md 2026-09-22 baseline; controller verifies.

Lane uncertainties for the reviewer: The opshin arity convention (2-arg minting = applied parameter + context, no redeemer) is reconstructed from sibling examples in the same pinned snapshot (parameterized.py:10, nft_minting_policy.py:10), not from opshin docs; it matches the source's own code (pool_nft_cs_raw is used only as a PolicyId). Plutus invocation semantics (a minting policy runs only when its symbol appears in mint, so minted_names is nonempty in practice) is standard behavior, not pinned by the source file; the artifact rejects the vacuous empty-mint case too either way. Posture: the binding v1.1 CLG-17 ladder (rung b) was followed over the superseded pre-v1.1 pilot accept-posture (CU-201); reviewers adjudicate. The cardalog check route was NOT run — this lane is forbidden from running parsers/compilers; A6 pending-route status rests on the recorded HARNESS.md 2026-09-22 baseline; the controller verifies.

## R4-MO map-operations posture (2026-10-13, lane R4MO)

- The "no map-name intrinsic (CBL-25)" bullet sharpens: keyed reads over
  the loop-bound raw-Data inner token map LANDED (R4-MO ship) —
  `map-value-of-key` takes any raw Data map operand, so the inner
  per-policy token map (reachable as a loop-bound raw Data value) is
  keyed-read surface (`test_mo_mint_shape_accepts_single_token_policy`).
- The minted-name ENUMERATION (source lines 29-30) stays the residual:
  enumerating the inner map's keys needs the loop-bound map iteration
  statement (PERFORM VARYING over a map-valued expression — the CU-084
  named form), not a lookup.
- No artifact byte change — correct posture (accepted row byte-frozen).
