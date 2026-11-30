# LIMITATIONS — CU-147-plutus-apps-use-case-prism

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Present-leg continuity (OnChain S5: continuing output at script address with inline datum Active and conserved value, OnChain.hs:127-139) inexpressible - output and whole-Value introspection gaps (CBL-25); arm is weaker than source.
- Revoke-leg burn (mustMintValue inv ucToken, StateMachine.hs:74) inexpressible - mint-field introspection, whole-Value equality, and the token's cross-script policy id (hash of the authority's own policy, Credential.hs:39-56) all unexpressible; arm is weaker than source.
- credName/ucToken validator parameters are not declared on the surface; their only use is the inexpressible burn leg (CU-013 unused-parameter precedent), disclosed in banner.
- Final-state zero-value check (OnChain S3) subsumed by the reject-all Revoked arm - no acceptance change.
- CBL-30(3) default datum relocation rejected: it would re-pick the authorizing identities per output datum (trust-model change); disclosed-placeholder spelling used instead. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — exactly the trust-model case the channel is reserved for (datum relocation would re-pick the authorizing identities per output datum); the authorizing identities as declared leading Data binders with sidecar values; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Net acceptance relation: strict superset of the source's acceptances (both live arms weaker); missing datum, Revoked state, unknown action/state, and non-spending purposes reject exactly as the source.
- Off-chain client halves (machineClient/mkMachineClient, StateMachine.hs:96-113) not translated - off-chain code, out of scope.

Lane uncertainties for the reviewer: Datum encoding assumption: the stored datum is the raw IDState enum (OnChain.hs:98-100 DatumType=s), dispatched at Constr 0/1; if a deployment path instead persisted a State wrapper the payload dispatch would shift one level - flagged for review. Two surface compositions follow same-wave precedents but were flagged there too: OPTIONAL on a plain USAGE DATA item without TAG plus EVALUATE MATCHING under IS NOT OMITTED dominance (CU-014:131-136,183), and VALIDATE SIGNATURE OF over a WS VALUE SPACES placeholder (CU-084/CU-011 spelling feeding CU-014-style signature gates). Constructor numbering follows unstableMakeIsData declaration order (StateMachine.hs:118-119), reasoned from source, not re-derived by any tool. No parser/build checks were run per the ask; parse verification is controller-owned (locked forms expected rejected pre-route, A6).

## pascard

- Lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): the (Active, Revoke) burn arm is exact (authority signature plus the -1 MintsAssetExactly under the Spending cast; UserCredential pieces as typed script params authority/credSym with the '637265646e616d65' name literal and PosixTime burnQty const). Battery r32-batteries/CU-147.json with sidecar r32-batteries/CU-147.params.json (pinned pluc, default and -O1). Disclosure: PresentCredential arm dropped; the mint check runs under the Spending cast.
- (retired form, superseded r32) Lane l88 r27 (batch E2, verified centrally):
- RECORDED GAP: Fail-open (sig-only arms admit revoked-state spends and burn-less revokes); Active-state gate + credential-token burn inexpressible; located refusal, no artifact ships
- Honest guards: PresentKeepsActiveCredentialState (Active-state gate + continuing Active state) and RevokeBurnsCredentialToken (mustMintValue (inv ucToken) burn, :71-75, plus Revoked continuation); the kept SignedBy legs are the expressible conjuncts. Dropped: IDState discriminant, ucToken Value, mint field.
- UserCredential datum coarsened to {address, authority} (ucToken has no field type); credential params were validator-lifted in source; redeemer Constr 0/1 ABI kept.
- Battery refs: CU-147.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-147.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- (retired premise, superseded r32) Validator parameter UserCredential was relocated to the spending datum record (PAS-21.3): per-credential deployment configuration became per-output datum configuration — instance/trust-model change, disclosed in header — authority/credSym are typed PaymentKeyHash script params in the r32 form (probe/CU-147); no datum relocation.
- State-machine structure dropped (no state-machine, continuing-output, or state-datum form; PAS-15(3)): IDState Active/Revoked, thread token, isFinal Revoked check (StateMachine.hs:83-85), and State stateData stateValue (StateMachine.hs:69,75), have no counterpart — the state/value frames of both transitions; the artifact is a flat redeemer-dispatched spend policy, not a state machine.
- (retired premise, superseded r32) RevokeCredential burn mustMintValue (inv ucToken) (StateMachine.hs:74, a -1 of the authority's singleton, Credential.hs:66-73) was claimed inexpressible under the spending purpose (PAS-15(11)/(12); CU-084 precedent that FC04 mint forms are minting-only): the retired branch carried the authority signature only — MintsAssetExactly compiles under the Spending cast and value-checks the -1 burn exactly (probe/CU-147).
- Net acceptance relation: strictly stronger than the source — RevokeCredential exact incl. the burn (rows acc-revoke-signed-burn accepts; rej-revoke-no-burn, rej-revoke-burn-2, rej-revoke-wrong-signer, rej-revoke-from-revoked, rej-revoke-wrong-token reject — all agreeing with the source; the source burn check (MintsAssetExactly, StateMachine.hs:74) is spelled on the surface and burn-less revokes reject on both sides); PresentCredential dropped fail-closed (row FAILCLOSED-present-holder-signed-continued: source accepts, artifact rejects).
- ucToken (Value) and credName (TokenName) dropped — no Value or string/byte-array datum field types on this surface (PAS-15(10)/(12)) — so the datum does not pin which credential token the account carries.
- Redeemer ABI preserved in source order (PresentCredential=Constr 0, RevokeCredential=Constr 1, PAS-18); source catch-all rejection (StateMachine.hs:77) maps to the surface's implicit failed-require reject, no default branch spelled (none evidenced, PAS-06).
- Parse gate not run by this lane (ask forbids running parsers); shell-1 route-register forms match the CU-005 r1-ACCEPT artifact and are expected to parse — controller to verify.
- Only StateMachine.hs translated per unit scope; sibling Credential.hs mint policy (validateMint: authority signature over mint/destroy, Credential.hs:52-63) is out of this unit's pinned source path and was not rendered.

Lane uncertainties for the reviewer: Purpose attribution: the unit's file is the state-machine spending validator, so purpose: spending; the Prism system's minting policy lives in sibling Credential.hs — if the controller's row intent covers that file too, it needs its own lane/unit, not a purpose swap here. Shell 1 (CU-005-accepted precedent) chosen over shell 2 because no work order pinned one; both are sanctioned. The parse gate was not run — the ask forbids lanes from running parsers/builds; the controller must verify parsing. (retired form, superseded r32) The signers were datum-configured, so a misconfigured output datum could name an arbitrary holder/authority; that trust-model shift was inherent to the retired parameter relocation — the r32 form carries authority/credSym as script params, so no output datum picks the authorizer.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(address), SignedBy(authority); 2-arm constr dispatch. Verdict battery pairs-3.json CU-147 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 14 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-147-plutus-apps-use-case-prism.abas` with [ABAS-E2279] at line 116 (the `DIM BurnedToken AS Integer = Ctx.Mint` projection); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the RevokeCredential leg's mint-field access for the token burn per the line-1 header guard, which the DIM line itself names.
- Mint-field inspection unexpressible: RevokeCredential's mustMintValue (inv ucToken) burn (StateMachine.hs:74) is not checkable; the arm is an unshipped REJECT record after the authority-signature gate (ABA-22 rung b record; nothing ships).
- State-machine continuation-output framing unexpressible: PresentCredential's State Active / unchanged-value outcome (:69) needs output/value access (ABA-08/ABA-20), so the arm is an unshipped REJECT record (r4 A1, ABA-22 rung b; record only; nothing ships) rather than accept holder-signed UTxO-closure spends the source rejects. No accept-leg evidence is claimed.
- IDState Active/Revoked variant flattened away (no in-file type declarations, ABA-20): the source's reject-everything-from-Revoked leg (:77,:84-85) is covered structurally (no accepted Revoke means no post-revocation UTxO), not enforced.
- Validator parameter relocation (ABA-24(3)): ucAddress (:51-52) and the unwrapped credAuthority key hash (:73) move from compile-time applied constants into the decoded datum - checked parties are now datum-named (trust-model change disclosed in header notes).
- ucToken / Credential.token (Credential.hs:66-73) not carried into the datum: no Value-typed field spelling exists (value reasoning spells only through scalar-field at-least predicates, ABA-20-value-predicate.abas) and it feeds only gapped legs (CU-154 pattern).
- Companion minting policy (Credential.hs:52-63) is out of unit scope (source-path is StateMachine.hs) and not rendered in this file (MINTING CONTEXT validators spell and evaluate on this surface, probe ABA-20-minting-own.abas); it appears as context, not rendered policy.
- Off-chain client plumbing machineClient/mkMachineClient (:96-113) and makeLift/unstableMakeIsData (:115-119) are not translated (no on-chain counterpart).
- Route evidence (lane 99 r27, prebuilt checker): check and compile (default, -O 1) all refuse with [ABAS-E2279] at line 116; no artifact is produced. The earlier "parse route not run / accepted-pending-route" expectation is superseded.

Lane uncertainties for the reviewer: PresentCredential recorded r4 A1 as an unshipped rung-(b) REJECT record — the CU-138 Refund precedent does not transfer (that arm's source imposes no outcome constraint, while Present's outcome state is runner-enforced), and a holder-signed spend could close the UTxO without re-locking. Source acceptance (record, not a claim; no accept-leg evidence claimed) is stated in the file header. USES IDStateV1 reuses the sibling stand-in-schema convention ('no schema products resolve at this base'); I did not independently re-verify that claim this session. Parse route not run (forbidden by the ask; controller-owned).

## karda

- No redeemer carrier: IDAction Present|Revoke dispatch (:42-44) unexpressible (KRD-15(4)); one redeemer-blind body serves both actions.
- State datum State IDState (Active|Revoked enum plus Value payload, :36-38, :64) has no attested constrType spelling; the Active premise and Revoked-final guard (:77, :84-85) are unexpressible.
- Burn leg mustMintValue (inv ucToken) (:74) unexpressible — no tx-mint view (KRD-15(6)) and no Value type on this surface.
- Continuation legs — preserved (:69) or emptied (:75) state value and the new-state output — unexpressible; no output/value traversal views (KRD-15(5)).
- Posture fail-closed (KRD-17(b)): body is constant 0b; net acceptance relation strictly stronger — rejects every transaction, including all source-admissible spends.
- UserCredential parameter relocated into PrismDatumV1.PrismDatum (holder, authority: PubKeyHash) — disclosed instance/trust-model change; the per-parameter script address of typedValidator (:87-94) does not survive.
- credName (TokenName) and ucToken (Value) omitted from the record — no byte-array or multi-asset-Value types attested; token identity is not configurable.
- Datum reshaping: the artifact requires a Just PrismDatum on the spent UTxO where the source carried the machine state (combinator boundary, KRD-15(3)).
- Off-chain client machineClient/mkMachineClient (:96-113) has no representation — the locked surface expresses on-chain validators only.
- The separate Prism.Credential minting policy (minting purpose, different file) is outside this row and not translated.
- Syntax route not run here — forbidden by the work order; the base-commit route rejects locked forms anyway (A6 accepted-pending-route; controller re-verifies at the wave gate).

Lane uncertainties for the reviewer: Three reviewer-facing calls: (1) fail-closed vs. spelling a signature residue — each candidate (holder-only, authority-only, both-signed) admits transactions the source refuses under the attached redeemer because the burn and continuation legs are unexpressible, so KRD-17(b) was taken per the CU-138 sibling disposition for the same source family; a reviewer could prefer rung (a) with a holder gate, at the cost of a false-accept class. (2) The datum module name PrismDatumV1 and the parameter-relocation shape follow KRD-19(3) and the CU-148/CU-154 precedents; module files resolve from the installed module set (asserted by 26 sibling artifacts; no module files exist in-repo). (3) The .abas/.cabol/.clog/.pascard files sharing the unit directory are sibling language lanes' artifacts, untouched by this lane.

## cardalog

- mustMintValue (inv ucToken) token burn (source:74) has no locked-surface relation (TxInfo mint field unexposed; CU-084/CU-014/CU-016/CU-020 sweeps) — carried by clauseless carrier credential_token_burned/1; the RevokeCredential leg is permanently fail-closed (CLG-17 b).
- Validator parameters have no locked construct (CLG-19.3): ucAddress/credAuthority become clauseless deployment relations credential_holder/1 and credential_authority/1 (values fixed at deployment, no literals fabricated) — instance/trust-model disclosure: per-credential compile-time constants move to deployment configuration. R4-P2 sharpening (CLG-28/SUB-PARAM-1 landed, 2026-10-13): both relations' values are key hashes — SUB-PARAM-1 forbids identity literals in source AND sidecars — so the clauseless deployment relations remain the honest homes even under CLG-28; this accepted artifact stays byte-frozen (goal §0.7).
- credName/ucToken have no cardalog call site (they feed only the gapped burn) — no deployment fact fabricated (CU-019 no-call-site convention).
- State-machine continuation/value write-back (pinned OnChain.hs S3/S5) has no per-clause counterpart — framework mechanics described in header prose only.
- tx_redeemer_constr/1 tag dispatch is pre-lock attested (FC05/FC06 dispatch.clog), pending-route on the locked surface.
- LD-D3 directive forms (:- predicate/argument/determinism) are authority-sanctioned supplemental forms, not fixture-attested.
- Datum module credential_state_v1 is lane-declared; schema modules are not resolvable products at the base commit — artifact is accepted-pending-route (A6).
- Net acceptance relation (header, CLG-17): stronger than the source today — all clauses yield no solutions; per leg, PresentCredential is weaker once deployment values are filled (the framework's S5 continuation re-lock, OnChain.hs:137-139, is the recorded framework-mechanics gap — a holder-signed present-tagged spend that does not re-lock Active passes here and fails in the source), RevokeCredential stays fail-closed.
- No builds, parsers, or compilers were run by this lane (work order); self-checks were read-only greps plus a paren/terminator scan — the controller verifies.

Lane uncertainties for the reviewer: Constructor indices 0/1 for IDState/IDAction assume unstableMakeIsData declaration order (source:118-119); the derivation is not executable here (no builds per work order) — the same assumption was recorded and accepted at CU-135/CU-138. Framework internals (OnChain.hs mkValidator/smCheck/mkStateMachine) were read from the same pinned commit for header accuracy; the pinned unit remains StateMachine.hs only. The 'payment_key_hash' type atom in :argument directives is attested by the CLG-12 sanctioned example and wave usage (CU-014/CU-138), not by today's check route — accepted-pending-route.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=1/1 rejects=4/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-147-plutus-apps-use-case-prism_battery.py.
- Disclosure: shard-2 rewrite (batch SRC) with holder/authority sidecar instantiation disclosed; present leg live; Revoked-state coarseness disclosed (row 5); revoke fail-closed.
