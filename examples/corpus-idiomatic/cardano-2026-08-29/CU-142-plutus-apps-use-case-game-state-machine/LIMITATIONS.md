# LIMITATIONS — CU-142-plutus-apps-use-case-game-state-machine

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Continuation-datum GameState tag uncheckable: no probe returns an output's whole inline datum and Initialised/Locked share the payload shape [mph,tn,digest] - MINT-TOKEN arm fails closed keyed to this (a Constr-0 forgery would otherwise re-open MintToken token minting)
- Non-ada continuation value components unchecked: no probe enumerates a Value's asset map (per-(policy,name) reads only; CU-040 ADA-only gap class) - MINT-TOKEN arm fails closed keyed
- Guess-arm Finished-vs-Locked branch selection inexpressible: takenOut is a redeemer-supplied Value no probe decomposes (CU-137 map gap), so the ada component of oldValue - takenOut (213-215) is unreadable - arm fails closed after the common prefix
- S3 whole-value-zero tail (OnChain.hs 129-130) and Locked-branch continuation legs consequently unexpressed (recorded, not silently dropped)
- Token delivery to ScriptCredential recipients: pkh probe matches PubKeyCredential only, so that sub-case rejects - strengthening (source pays any stated address, 208)
- value-paid-to-pubkey ignores the staking credential where the source's valuePaidTo matches the full address (V2.hs 124) - narrower on staking variants
- == 1 input census strengthens the source (source reads findOwnInput per input, OnChain.hs 118; sum probes would overcount multi-input spends)
- read-output-datum-field-* reads the FIRST output at the script; the source accepts the inline-datum restatement at ANY output (V2.hs 122-124)
- WS-OWN-HASH is the CU-084/CU-040 disclosed deployment placeholder (no self-hash binding); if unresolved, censuses read 0 and every arm rejects
- The guess token's 'who may guess' role is off-chain arrangement: the on-chain transition never checks token possession (faithful to source 191-219; module haddock intent 21-22 is not an on-chain leg)
- Forwarding minting policy (240-241) is framework boilerplate whose forwarding check has no on-chain form here; the mint legs it gates are enforced inside the spending validation (L9); purpose recorded as spending (A9), non-spending rejects at TAG 1 (LD-C3)
- Off-chain endpoints/schema/error types/covIdx (145-146, 246-266) dropped per the campaign's on-chain subject rule, disclosed not silenced
- Net acceptance relation (CBL-28): artifact accepts nothing where the source conditionally accepts - strictly stronger; parse intentionally not run (work order forbids compilers/parsers; controller verifies)

Lane uncertainties for the reviewer: Parse NOT run - the work order forbids running parsers/compilers; the controller verifies (style-guide A6 says locked-surface forms are expected to be rejected by the pre-lock route regardless). The bind-unwrap/no-truncation semantics and the CALL table were verified in the working tree at HEAD (src/cps/transform.ml 3955-4053, 2590-2641; transform_expr.ml 1150), not at the campaign base pin 2c2700dcc. Flagged-for-review compositions (used because CU-135, an accepted artifact, uses them): EVALUATE MATCHING on WORKING-STORAGE bind targets, nested EVALUATE inside WHEN branches, empty bind lists `()` on fieldless constructors, and a nominal PIC X(64) width for the arbitrary-length guess (PIC selects the unwrap only; full bytes are kept and hashed). Branch-selection semantics of the source (ada part of oldValue - takenOut, 210-215) were read from the pinned source and cross-checked against the framework sources in the same pinned repo.

## pascard

- Lane w3d3 (FAITHFUL, 2026-12-09, Wave 3d-3): the r26 refusal form is retired and the unit ships an artifact on the original wire shape. GameState is declared as the three-constructor variant (Initialised mph tn hash = Constr 0, Locked mph tn hash = Constr 1, Finished = Constr 2, GameStateMachine.hs:156-165) and GameInput as MintToken = Constr 0 | Guess address clear hash value = Constr 1 (:180-184); both decode strictly. Rendered in full: (Initialised, MintToken) (mustMintCurrency mph tn 1, the S5 value half over the whole spent Value summed over the outputs at the spent input's whole address, and the S5 datum half: SOME output carries Locked mph tn s inline), (Locked, Guess) (sha2_256 preimage, the guess token paid to the recipient's whole address, Finished-vs-Locked on the Ada part of oldValue - taken, then S3 isZero of the whole new value or S5 coverage plus the Locked next-secret datum), the redeemer Value walked in full, the zero-mint constraint as mempty (no mint condition), and the forwarding minting policy (an input sits at the validator hash, a deployment parameter valued from r37-batteries/CU-142.params.json) through multi-purpose `case ctx.ScriptInfo of`. Every other (state, input) pair rejects (:219). Battery r37-batteries/CU-142.json: 67 rows (26 accepts, 41 rejects), CLAIM-VERIFIED FAITHFUL at default and -O1 under the pinned pluc.
- Spending datum encoding (lane w3d3): the spent datum is the machine state GameState, not the GameParam record (:72-77), because the state machine's datum type is its state (GameStateMachine = SM.StateMachine GameState GameInput, :221; DatumType (StateMachine s i) = s, plutus-contract StateMachine/OnChain.hs:98-100). The rows therefore carry Constr 0 [mph, tn, hash] for Initialised and Constr 1 [mph, tn, hash] for Locked, the three-field wire shapes of the variant (:156-165), exactly as the artifact decodes them; Finished is Constr 2 []. GameParam is never on the spending datum.
- Disclosed out-of-battery corners (lane w3d3): the state-machine framework validator (plutus-contract StateMachine/OnChain.hs:107-141) and the constraint checker (Ledger.Tx.Constraints.OnChain.V2) are plutus-apps library code outside the pinned blob and are read as their documented meaning (family oracle assumption of CU-146/CU-147); the policy-id and token-name fields are plain Bytes (the source newtypes carry no length bound); a redeemer Value with duplicate policy or token entries is summed per entry where a normalised Value cannot contain them; GameParam (:72-77) is not read on chain (:189-190); off-chain endpoints, schema, errors, GuessToken and covIdx (:145-146, :243-266) are wallet plumbing and are not rendered.
- (retired form, superseded w3d3) RECORDED GAP (lane 88 r26, review r23 B2): the unit ships no artifact. The
- (retired form, superseded w3d3) source datum GameState is a three-constructor variant — Initialised mph
- (retired form, superseded w3d3) tn s / Locked mph tn s / Finished (GameStateMachine.hs:156-165), i.e.
- (retired form, superseded w3d3) Constr 0/1/2 triples whose payloads the transition legs consume
- (retired form, superseded w3d3) (checkGuess, mustPayToAddress, mustMintCurrency, value continuation). The
- (retired form, superseded w3d3) r22 rewrite flattened the state to a one-field record, which the locked
- (retired form, superseded w3d3) tag/arity-strict cast rejects on every source-shaped datum — the real
- (retired form, superseded w3d3) Locked Constr-1 triple, the real Initialised triple with MintToken, and
- (retired form, superseded w3d3) every source-accepting Guess — while its MintToken arm was a bare
- (retired form, superseded w3d3) fail-open accept on non-source shapes (review r23 B2, value-proven on
- (retired form, superseded w3d3) source-shaped data at default and -O1). A constructor variant has no
- (retired form, superseded w3d3) field spelling on this surface (record fields must hold values the legs
- (retired form, superseded w3d3) can read), so the honest state-carrying declaration below refuses at
- (retired form, superseded w3d3) check time (measured: `CU-142…pascard:44:1: error: [PASC-EP-E008] the
- (retired form, superseded w3d3) datum record holds values the legs cannot read`; `pascard check`,
- (retired form, superseded w3d3) `pascard compile` default and `-O1` all exit 1, no artifact). The r22
- (retired form, superseded w3d3) reject-all-plus-fail-open is gone by refusal:
- (retired form, superseded w3d3) Datum wire shape: the GameState variant (discriminant plus mph/tn/secret payloads) lies outside the declarable record forms; the one-field flattening is removed, not kept as a coarsening.
- (retired form, superseded w3d3) The expressed Guess-leg digest check (checkGuess, :176-177,207) is kept in the refusing source as the documented policy core: the current secret would live in the datum binding, the ClearString guess rides the redeemer, same hash family.
- (retired form, superseded w3d3) MintToken leg unexpressible as a whole: mint-quantity guard (mustMintCurrency mph tn 1, :199; MintsExactlyOne needs a Minting cast unusable here, ADDENDUM 6(3)), Initialised-state gate (no variant datum or comparison, PAS-15(3)/(11)), Locked-continuation same-secret/same-value (:201-205, no continuing-output datum check). [CAP:MINT] [CAP:DATUM-NESTED] [CAP:OUTPUT-SCAN]
- (retired form, superseded w3d3) Guess-leg payment mustPayToAddress recipient (token mph tn 1) (:208) inexpressible — redeemer-payload recipient (PAS-13) plus policy-symbol singleton with no Value/token form (PAS-15(12)); zero-mint (:209), value continuation and Ada.isZero relock (:210-217) inexpressible (PAS-15(11)/(12)); nextSecret payload has no channel [CAP:VALUE-SUM] [CAP:MINT].
- (retired form, superseded w3d3) isFinal Finished (:225-227) and the Eq GameState instance (:167-172) untranslated (no terminal-state or state-equality form); thread-token/input-shape checks untranslated (no input accessor; CU-087/CU-088 precedent). [CAP:DATUM-NESTED] [CAP:INPUT-ENUM]
- (retired form, superseded w3d3) Forwarding minting policy (:240-241) not rendered — one program per file (PAS-01), no independent policy content; dual purpose disclosed in header, never swapped. [CAP:MINT]
- (retired form, superseded w3d3) Token name literal "guess" (:251) and policy-symbol identity have no surface form — dropped, nothing invented.
- (retired form, superseded w3d3) GameParam payeePkh/startTime (:72-77) dropped — source documents it as script-address parameterization only (:189-190); no literal invented (CU-141 precedent).
- (retired form, superseded w3d3) Off-chain lock/guess endpoints, SecretArgument/escape_sha2_256 handling, runInitialise/runStep, selectList loop (:145-146, :247-263), GuessToken wrapper, covIdx (:265-266) are wallet/PAB plumbing — untranslated (PAS-15(14), A7).
- (retired form, superseded w3d3) Net relation against the source: no artifact ships, so no source-shaped input is accepted — the r22 defect pair (reject-all on ledger shapes, fail-open MintToken arm) is gone by refusal.
- (retired form, superseded w3d3) `pascard parse` still exits 0 (`name: PlutusAppsUseCaseGameStateMachine`, `params: [ctx]`, `body: [case]`); the refusal is at check/compile time, located at the program.
- (retired form, superseded w3d3) Lane uncertainties for the reviewer: the Guess leg's token-payment recipient is a redeemer payload; datum-relocating it would change the trust model (recipient pre-committed at lock time), so it stays a gap (PAS-13 bars payload binding; PAS-21(3) relocation targets validator parameters, not redeemer payloads). Route measured this session (parse/check/compile exits above).

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-142-plutus-apps-use-case-game-state-machine.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2103] at CU-142-plutus-apps-use-case-game-state-machine.abas:20:16 (expected end of line, found 'AS').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-03-zero-field-datum.abas (ABA-03), ABA-20-function-helper.abas (ABA-20), ABA-20-infile-type.abas (ABA-20), ABA-20-minting-own.abas (ABA-20), ABA-20-sha2-ok.abas (ABA-20).

## karda

- No redeemer reaches the locked policy (KRD-15(4)/(6)): the MintToken/Guess dispatch and the redeemer-carried recipient, guess, next secret, and taken-out value have no carrier; one redeemer-blind body serves both inputs (CU-135/138/141/149 precedent).
- checkGuess (:176-177) untranslatable: sha2_256 has no sanctioned locked spelling (KRD-15(5), pre-lock sha256' retired) and its inputs are redeemer/datum byte strings — doubly out of reach.
- Mint obligations untranslatable and contradictory redeemer-blind: MintToken requires exactly 1 token minted (:199), Guess exactly 0 (:209); the tx mint view is not sanctioned (KRD-15(6)).
- Output/value legs untranslatable (KRD-15(5)): the token payment to the recipient (:208), the machine-value drop (:210), and the Ada-zero Finished test (:213-215) need unsanctioned output/value/whole-Value views.
- Initialised/Locked state discrimination is state+redeemer dispatch (KRD-15(4)); the machinery's constraint re-lock and final-state zero check are library code (OnChain.hs:117-145), replaced by the combinator.
- Net acceptance relation: strictly stronger — the artifact rejects every transaction; it accepts nothing the source accepts and nothing it rejects (KRD-17(b) fail closed, stated in-artifact).
- mintingPolicy (:240-241) is a library forwarding policy built from the validator hash (Ledger/Typed/Scripts.hs:27-29) with no authored conjunct: a minting combinator is sanctioned since KRD-27 (R3-MK lane, merged 2026-10-08), but no entry is stated for it (recorded gap stands, CU-084/CU-201 no-export posture); purpose stays spending (CU-084 ruling).
- GameState's three-constructor sum has no multi-constructor constrType spelling: GameStateV1 declares a single tag-0 secretHash record, the module owns the tag distinction and the mph/tn payload shapes, and no byte-string field spelling is attested (CU-149/CU-141/CU-023 convention).
- GameParam (:72-77) unused in validation stays at the boundary, not relocated into the datum and not left an unresolved symbol (KRD-19(3), CU-141 precedent); no identity or time literal fabricated (KRD-12). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Off-chain machinery (lock :247-252, guess :255-263, client :243-244, contract :145-146, token helper :152-153, covIdx :265-266) has no representation on the locked surface — untranslated by campaign convention.
- No syntax route check run this session (interlock: controller verifies; the campaign-base route rejects locked forms per the style guide's verification note) — accepted-pending-route (A6).

Lane uncertainties for the reviewer: Purpose token read as spending per the CU-084 forwarder ruling (authored logic checked at spending; the forwarder has no authored conjunct) — if a reviewer instead reads the file as dual-purpose, only the header token changes; the disclosure paragraph stands. GameStateV1 is declared 'resolved from the installed module set' per the CU-141/CU-149 convention; grep found no datum-module files in-tree, so the module's byte-string field spelling is nominal until the integration gate installs it. No route check was run this session: the ask forbids running parsers/compilers (controller verifies), and the style guide's verification note records the campaign-base route rejecting locked forms — conformance is A6 accepted-pending-route, deferred to the wave integration gate. Sibling-language files (.abas/.clog/.pascard) already existed in the unit directory from parallel lanes; cross-language consistency is controller-reconciled (KRD-18).

## cardalog

- Reject-all posture (CLG-17 b): both transition legs fail-closed via declared-no-clause carriers; net acceptance strictly stronger than the source - every admissible context rejects, including every context the source accepts.
- Guess-token mint mustMintCurrency mph tn 1 (199) unexpressible: the tx mint field exposes no locked relation (CU-108/CU-084/CU-137 recorded reading); carried by guess_token_minted/1.
- checkGuess sha2_256 preimage proof (207, 176-177) unexpressible twice over: the preimage is redeemer payload, unreachable without a redeemer-pattern clause head (CLG-15; CU-024 record), and sha256_eq/2 is pre-lock FC06 surface only; carried by guess_preimage_proven/1.
- mustPayToAddress guessTokenRecipient (token mph tn) (208) unexpressible: no output/value relation; exact singleton-token payment not partially spelled (CU-123/CU-135 declined-partial precedent); carried by guess_settlement_honoured/1.
- Guess-token burn mustMintCurrency mph tn 0 (209) unexpressible: same mint-field gap; carried by guess_settlement_honoured/1.
- Value extraction newValue = oldValue - takenOut (210, 216) unexpressible: no value arithmetic relation; carried by guess_settlement_honoured/1.
- Finished-vs-Locked continuation choice on ADA-component-zero newValue (213-215) unexpressible: lovelace-only value inspection has no relation (CU-026 record); carried by guess_settlement_honoured/1.
- GameParam (payee 73, start time 75) has no on-chain consumer (189-190, transition arg _, 197): neither relocated into the datum nor given a deployment relation - no-call-site disclosure (CLG-19.3, CU-019/CU-137 posture).
- Datum policy-id field is this validator's own forwarding policy hash (250) - self-reference with no locked construct; token-name field is endpoint-fixed "guess" (251); both kept named ignores feeding only gapped checks.
- Minting half of the dual purpose (mintingPolicy, 240-241; forwarding doc Typed.hs:128-132) has no attested purpose head on the locked surface; disclosed, never approximated by a spending head or every-purpose ignore (CU-137/CU-084 disposition); header records minting+spending.
- Datum module game_state_v1 is lane-declared pending resolvable schema products (A6, CLG-15); tag dispatch over tx_redeemer_constr/1 (CLG-08/09) and the LD-D3 directive forms (CLG-12) are pre-lock-attested/authority-sanctioned pending-route forms.
- Locked-form artifact accepted-pending-route per A6: no check/parse/build/compile run in-lane per the work order; the controller verifies the route.

Lane uncertainties for the reviewer: 1. Finished-state ledger fate: this machine has no thread token (mkStateMachine Nothing, 225), unlike CU-135/CU-149's token-pinned machines, so a Finished-datum UTXO could exist under address identification; I mirrored the sibling convention (Finished declared, no head), citing the catch-all (219) and isFinal (226-227). Under the reject-all posture no context is accepted either way, so the choice cannot weaken the source. 2. The datum's mph field equals the validator's own forwarding policy hash (250) - a self-reference with no locked construct; if the controller prefers a deployment-relation spelling for it, that is a header-level revision. 3. Net acceptance relation (CLG-17): strictly stronger than the source - reject-all; stated in the header. Checks run: shasum -a 256 matched 379c88ce...fa12a; static scans (header tokens, forbidden forms, parens 151/151, tabs). NOT run: any cardalog check/parse/build/compile - prohibited by the work order; the controller verifies the route.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The MintToken/Guess transition legs (GameStateMachine.hs:197-219). Value-proven by r31
  battery CU-142-plutus-apps-use-case-game-state-machine.prefail (the pre-gap artifact REJECTS the source-accept-shaped accept-mint-token
  row, CLAIM-NOT-VERIFIED at default and -O1, pinned pluc). Mint/output traversal and redeemer carriage cannot be restored on
  the locked surface, so the artifact now refuses: the honest guard StateMachineTransitionHolds[tx;datum]
  spells the source check with an inexpressible operand, and `karda check` / `karda compile`
  refuse with the located KARD-E2905 diagnostic (converted examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.karda line 192); no artifact
  ships. Battery CU-142-plutus-apps-use-case-game-state-machine.json re-verifies the refusal (CLAIM-VERIFIED). The PARTIAL
  rejection-subset reading of this unit is superseded.
