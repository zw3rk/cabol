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
- Lane l88 r27 (batch C6, verified centrally):
- RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. fail-open bare accept: the corpus body accepts every source-rejected unbacked LP mint (the per-name spends_pool_nft loop, lp_minting_policy.py:30-31) -- the corpus LIMITATIONS' recorded PAS-19(c) posture is superseded by the r27 fail-open bar; the unit refuses instead of shipping the divergent corpus form.
- minted-name iteration, mint-field lookup tx.mint[own_symbol], per-input value-membership scan, and quantity == 1 have no surface form (PAS-15(6)/(11)/(12)); invented mint accessors barred (PAS-11).
- evidenced guards deliberately not reused: MintsExactlyOne would fabricate a one-shot quantity condition the source never states; AuthoritySpent would pin a reference the source never pins.
- pool_nft_cs parameter has no surface form (no datum channel under minting, no PolicyId const); unconsumed, nothing fabricated.
- purpose leg held structurally by the declared minting purpose (the ‘Invalid purpose’ assert rides on the structural purpose check).
- Honest guard: require(EachMintedLpSpendsPoolNft(ctx.TxInfo)) spells the source's per-name pool-NFT backing check (:11-17,30-31); no key is fabricated (PAS-21(3)).
- parse stays exit 0 (route-sweep compatibility); no artifact is written by check or compile.
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- Mint-backing core inexpressible: minted-name iteration (PAS-15(6)), mint-field lookup tx.mint[own_symbol] (PAS-15(12); PAS-11 forbids invented mint accessors/OwnPolicyId), per-input value-membership scan with early return (PAS-15(7)/(8)/(6)), and quantity == 1 (PAS-15(11)) have no surface form; the body is a bare accept.
- Documented fail-open (PAS-19(c), CU-084 precedent): net acceptance relation vs the source is weaker - every source-accepted minting tx passes and non-minting never reaches the program (structural match of the isinstance/assert-False leg), but source-rejected unbacked LP mints also pass.
- Evidenced mint guards deliberately not reused: MintsExactlyOne() would fabricate a one-shot quantity condition the source never states (rejecting source-valid multi-name mints, accepting unbacked single mints); AuthoritySpent pins a concrete (txid,index) reference the source never pins.
- Policy parameter pool_nft_cs (PolicyId) has no surface form: the minting endpoint carries no datum for PAS-21(3) relocation and no PolicyId const/identity type is evidenced (PAS-15(10)); parameter unconsumed, nothing fabricated.
- The minted-name == pool-NFT-token-name dynamic equality has no binding form on this surface. [CAP:CONCAT]
- Source error string 'Invalid purpose' dropped: no reject channel exists (PAS-07); the purpose leg is held structurally by the declared purpose.
- Parse gate not run (ask forbids parsers/compilers; controller verifies): shell 4 spelling is byte-shape identical to accepted CU-084/CU-201 but unverified on today's route.

Lane uncertainties for the reviewer: Program name OpshinExampleLpMintingPolicy derived from the unit slug per PAS-14 (CU-201/CU-084 precedent: numeric prefix dropped); no work order pinned it. OpShin normalizes Value dicts; whether a zero-quantity entry could appear in tx.mint[own_symbol].keys() is opshin-runtime-dependent - translated as written (every key must be backed); the source has no zero-quantity special case. Parse gate NOT run: the ask forbids running parsers/compilers (controller verifies); shell 4 spelling is byte-shape identical to accepted CU-084/CU-201 (route-register, expected to parse) but unverified on today's route. The net acceptance relation is stated in the artifact header and limitations; whether the controller also restates it in the unit's LIMITATIONS.md is controller-owned. Sibling .abas/.clog/.karda artifacts in the unit directory are other lanes' work, untouched; PAS-20 subject consistency needs no reconciliation here (the source has exactly one policy).
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (minting-purpose-gated accept-all). Verdict battery pairs-2.json CU-104-opshin-example-lp-minting-policy agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 10 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2279] at line 19 of the .abas. Needs source guard per line-1 comment.
- Diagnostic-vs-capability: the [ABAS-E2279] diagnostic is a shape/type refusal on the DIM projection line, not a capability predicate; the gap is tx.mint enumeration + input scan per the header.
- Purpose deviation: source is a MINTING policy; MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas) but this file renders no minting arm, so the artifact is declared at the spending boundary and must not be deployed as a substitute (CU-201 pattern).
- Recorded gap (ABA-22): whole policy inexpressible; the unit ships no artifact (refuses at line 19), so no reject-all posture is deployed and nothing is accepted, rejected, or fail-closed by it. The source conditionally accepts NFT-backed LP mints and burns.
- Redeemer binding gap: the pool-NFT policy-id redeemer (raw Anything -> PolicyId) cannot be bound; only LD-A4 variant SELECT CASE REDEEMER is sanctioned and no policy-id literal spelling exists (FAM-2 open decision). (probe ABA-08-redeemer-key-view.abas)
- Mint-access gap: no context projection for tx.mint / own-symbol token-name enumeration (inventing Ctx fields is forbidden by ABA-08).
- Iteration gap: loops over minted names and tx.inputs are inexpressible (ABA-13).
- Input/value gap: no tx-input resolution, no resolved.value[cs][tn] lookup, no quantity == 1 comparison; value/payment predicates are pre-lock only (ABA-20).
- Source scan-order/KeyError strictness (opshin compiles dict indexing to a KeyError trace error at the pinned commit, opshin/compiler.py:1083-1106; first probed input lacking the entry errors the validator; inputs after the ==1 match are never probed) unexpressible — folded into the same input/value gap.
- No redeemer relocation to a datum (ABA-24(3)): source has no datum schema (no USES/DIM) and using the redeemer would still require the missing mint/input/value machinery.
- The source's purpose assert (isinstance Minting, 'Invalid purpose') has no rendering: no script-purpose value is exposed to test (MINTING CONTEXT spells per probe ABA-20-minting-own.abas, but the purpose assert has no rendering).
- Parse route not run by this lane per work order (no builds/parsers); controller owns the A5/A6 parse verification.

Lane uncertainties for the reviewer: minted_names (tx.mint[own_symbol].keys()) covers burn entries — burn entries are negative-quantity map entries, so keys() enumerates them; dict indexing raises rather than defaulting (opshin compiles dict[key] to a KeyError trace error at the pinned commit, opshin/compiler.py:1083-1106), so has_nft errors on a missing entry and the input scan is order-strict: first probed input lacking the entry errors the validator, and inputs after the ==1 match are never probed. The artifact comment says 'present in the mint... burns included' and describes the exact-one probe under that strict scan. Since the whole policy is a recorded gap, no rendered form depends on that nuance. Header spacing follows CU-112 (no blank line before CONTRACT; ABA-02 'immediately before'); CU-084/CU-201 use a blank line, both reviewed precedents. dune exec adabasic -- parse was NOT run by this lane: the work order forbids running parsers/builds, so no A5/A6 route diagnostic is reproduced here and the controller owns that check. The unit directory already contained the sibling lane's .karda artifact (18:44, before my write); untouched.


## karda

- A minting combinator is sanctioned on the locked surface (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); pure minting policy takes the no-export posture: no entry stated, exportValidator withheld (recorded gap stands, CU-201 disposition, KRD-17) — open improvement (R3-MK report §5: the mint view keyed by the own policy is now hostable; token-name enumeration, input traversal and the parameter-keyed two-level lookup still block), not pursued in this lane.
- Minting-purpose discrimination and current-policy hash (purpose.policy_id, source lines 23-27) have no locked construct - kept as contract (LP-PURPOSE), not code.
- tx.mint view keyed by the current policy plus token-name key enumeration (source line 29) is unsanctioned (KRD-15(6)) - kept as contract (LP-MINTED-NAMES).
- tx.mint[own_symbol] subscript semantics (source line 29): an absent own_symbol raises KeyError (opshin dict subscript, pinned opshin/compiler.py:1083-1106) rather than reading as absent/empty; the script is invoked only when its symbol appears in mint, so the vacuous accept holds only for a present-but-empty inner token map (ledger-non-canonical).
- tx.inputs traversal is pre-lock only (KRD-15(5)) - the existential at-least-one input scan (source lines 11-17) is kept as contract.
- Resolved-output Value nested map lookup value[pool_nft_cs][name] with arbitrary parameter keys is unattested (KRD-15(5)) - the quantity exactly ==1 check (line 8) is kept as contract.
- Source scan-order strictness (first probed input lacking the entry errors the validator via KeyError on the plain dict subscript; inputs after the ==1 match are never probed) unexpressible - kept as contract with the order/error strictness recorded.
- Parameter pool_nft_cs (Anything -> PolicyId, source line 21) has no locked destination: no frozen identity-literal spelling (KRD-12/KRD-19(3)) and datum-module relocation impossible on a minting path - left a named contract parameter (instance/trust-model deviation).
- Net acceptance relation: the artifact deploys nothing and accepts nothing; the source's relation is preserved as stated contract - neither weakened into a surrogate nor restated as a spending validator (purpose not swapped).
- No syntax route run (ask forbids parsers/compilers; controller verifies); artifact contains zero code surface - comments only.

Lane uncertainties for the reviewer: Provenance verified by my own run: shasum -a 256 of the read-only source matched 5747b066...59d972d exactly. Authority readings spot-checked directly in PHASE8-DESIGN-ACTIONS.html (Karda actions section, sed lines 860-990 and 1260-1300): frozen extension list, spending-only guard in spendingValidatorApply, open identity-literal decision. The syntax route (dune exec karda -- check) was NOT run: the ask forbids running parsers/compilers; the artifact also contains no code, only slash comments, so route acceptance would exercise comment surface only (style-guide verification note defers locked-form artifacts to A6 accepted-pending-route at the integration gate). One semantic judgment: I read opshin tx.mint[own_symbol].keys() as including burnt negative entries and empty-mint passing vacuously, grounded in the opshin Value dict model, not executed. Whether senior review prefers an explicit reject-all lambda over this no-export form is left open; both are permitted KRD-17 postures.


## karda — Lane 90 r18 rewrite (2026-11-22, lane l90-r18-cu-104-karda)

- Locked rewrite landed: anyValidator with the Minting purpose cast (own policy id from the ScriptInfo; R3 purpose blocker retired). LP-PURPOSE is stated as code (the cast + m`currencySymbol; the strict-subscript corner is subsumed by walking only existing rows). The module is refused at the LP-MINTED-NAMES enumeration: `karda check` exits 1 with the located `KARD-E2827 line 92 ... unknown TxInfo view `tx[`mint;`names]`` (the recorded-gap note's enumeration need: scalar views and censuses exist, but no name enumeration over the inner map). The recorded gap stays a gap; nothing is fabricated.
- LP-POOL-NFT rides unchecked behind the refusal: the per-input resolved-output value access (ctx`tx[`inputs;`value]) would surface KARD-E2827 (only txid/index are declared inputs keys), and the parameter key pool_nft_cs would surface KARD-E2821 (identity values unsanctioned in source AND sidecar, KRD-12/SUB-PARAM-1; FAM-2 unchanged; no params block on the locked route). No concrete key pinned (that would invent a deployment). No weaker surrogate.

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

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused (comment-only KRD-17 gap recording; karda vector: empty at route selection). Blocking form (updated): the minting purpose has its combinator (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); of the three legs the mint view keyed by the own policy is now sanctioned (R3-MK report §5) while token-name enumeration over it, input traversal with resolved-output value access, and the parameter-keyed two-level lookup stay unsanctioned. Unblocks at the enumeration/traversal/lookup legs (the R3-purposes half retired with KRD-27). R4-P2 parameterization finding: the census parameter pool_nft_cs (Anything -> PolicyId, source line 21) is identity-valued — KRD-12/SUB-PARAM-1 forbid identity values in source AND sidecar (FAM-2 unchanged); the opshin 2-arg 'parameter + context' shape is the (a) class KRD-29 serves, but no integer-valued parameter exists here and every consuming leg is one of the unsanctioned views above.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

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
