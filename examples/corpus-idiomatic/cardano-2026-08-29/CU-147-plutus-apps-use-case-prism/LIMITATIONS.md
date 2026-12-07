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
- Net acceptance relation (parameters resolved): strict superset of the source's acceptances (both live arms weaker); missing datum, Revoked state, unknown action/state, and non-spending purposes reject exactly as the source. As-shipped the WS-HOLDER-KEY/WS-AUTHORITY-KEY deployment placeholders are unresolved VALUE SPACES, so both signature legs fail closed and the artifact accepts nothing (strictly stronger as-shipped) - the recorded battery verdicts bind this posture.
- Off-chain client halves (machineClient/mkMachineClient, StateMachine.hs:96-113) not translated - off-chain code, out of scope.

Lane uncertainties for the reviewer: Datum encoding assumption: the stored datum is the raw IDState enum (OnChain.hs:98-100 DatumType=s), dispatched at Constr 0/1; if a deployment path instead persisted a State wrapper the payload dispatch would shift one level - flagged for review. Two surface compositions follow same-wave precedents but were flagged there too: OPTIONAL on a plain USAGE DATA item without TAG plus EVALUATE MATCHING under IS NOT OMITTED dominance (CU-014:131-136,183), and VALIDATE SIGNATURE OF over a WS VALUE SPACES placeholder (CU-084/CU-011 spelling feeding CU-014-style signature gates). Constructor numbering follows unstableMakeIsData declaration order (StateMachine.hs:118-119), reasoned from source, not re-derived by any tool. No parser/build checks were run per the ask; parse verification is controller-owned (locked forms expected rejected pre-route, A6).

## pascard

- Lane w3a (2026-12-07, Wave 3A PARTIAL, ADDENDUM 13(3)): the retired-verb form (refused with [PASC-EP-E011] since Wave 2: SpendsAssetExactly/MintsAssetExactly) is replaced by a compositional rendering of the (Active, RevokeCredential) transition (StateMachine.hs:71-75). The UserCredential pieces authority, credSym and credName (StateMachine.hs:49-60, Credential.hs:66-73) are typed script parameters Authority / CredSym / CredName valued from the deployment sidecar r37-batteries/CU-147.params.json. The burn is read from the flattened Tx.Mint entries: the entries of the credential token must sum to -1. Battery r37-batteries/CU-147.json value-proves 14 rows at default and -O1 with the pinned pluc: 2 accepts match the source (rows acc-revoke-signed-burn, acc-revoke-signed-by-several) and all 11 source-rejects are rejected (rows rej-revoke-no-burn, rej-revoke-burn-2, rej-revoke-mint-plus-1, rej-revoke-wrong-token-name, rej-revoke-wrong-policy, rej-revoke-wrong-signer, rej-revoke-unsigned, rej-revoke-from-revoked, rej-unknown-redeemer, rej-datum-absent, rej-mint-purpose-twin), with no fail-open row.
- Disclosed difference F1 (fail-closed): (Active, PresentCredential) (StateMachine.hs:66-69, holder signs and the Active state is kept in a continuing output) is not rendered; it rejects where the source accepts (row FAILCLOSED-present-holder-signed-continued). The continuing-output rule belongs to the plutus-apps state-machine library (mkValidator), which is not in the pinned file.
- Oracle assumption: the semantics of mustBeSignedBy (membership among the signatories) and mustMintValue (the minted quantity of the token equals the required one) are those of the plutus-apps constraint resolver, which is not part of the pinned StateMachine.hs; the battery uses only rows whose verdict does not depend on whether other assets may be minted alongside.
- (retired form, superseded w3a) the r32 PARTIAL form used the retired verbs; the r32 battery covered the pre-Wave-2 surface and is no longer a live claim.

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-147-plutus-apps-use-case-prism.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2103] at CU-147-plutus-apps-use-case-prism.abas:19:24 (expected end of line, found 'AS').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-20-function-helper.abas (ABA-20), ABA-20-minting-own.abas (ABA-20), ABA-20-value-predicate.abas (ABA-20).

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

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. redeemer dispatch, the burn check and state/continuation legs are inexpressible on the locked surface, so the pre-gap form rejected every source-shaped input including the holder-signed PresentCredential the source accepts (value-proven: r34 battery CU-147-plutus-apps-use-case-prism.prefail, CLAIM-NOT-VERIFIED, default and -O1). The legs cannot be restored on the locked surface (no redeemer dispatch or continuation views); converted to the located KARD-E2905 refusal (HolderSignedPresentCredential[tx;datum]), no artifact ships. Battery CU-147-plutus-apps-use-case-prism.prefail value-proves the gap (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc) and battery CU-147-plutus-apps-use-case-prism.json re-verifies the refusal (CLAIM-VERIFIED). The r31 PARTIAL classification (reject-only subset) is superseded.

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
