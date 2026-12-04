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

RECORDED GAP (lane 88 r26, review r23 B2): the unit ships no artifact. The
source datum GameState is a three-constructor variant — Initialised mph
tn s / Locked mph tn s / Finished (GameStateMachine.hs:156-165), i.e.
Constr 0/1/2 triples whose payloads the transition legs consume
(checkGuess, mustPayToAddress, mustMintCurrency, value continuation). The
r22 rewrite flattened the state to a one-field record, which the locked
tag/arity-strict cast rejects on every source-shaped datum — the real
Locked Constr-1 triple, the real Initialised triple with MintToken, and
every source-accepting Guess — while its MintToken arm was a bare
fail-open accept on non-source shapes (review r23 B2, value-proven on
source-shaped data at default and -O1). A constructor variant has no
field spelling on this surface (record fields must hold values the legs
can read), so the honest state-carrying declaration below refuses at
check time (measured: `CU-142…pascard:44:1: error: [PASC-EP-E008] the
datum record holds values the legs cannot read`; `pascard check`,
`pascard compile` default and `-O1` all exit 1, no artifact). The r22
reject-all-plus-fail-open is gone by refusal:

- Datum wire shape: the GameState variant (discriminant plus mph/tn/secret payloads) lies outside the declarable record forms; the one-field flattening is removed, not kept as a coarsening.
- The expressed Guess-leg digest check (checkGuess, :176-177,207) is kept in the refusing source as the documented policy core: the current secret would live in the datum binding, the ClearString guess rides the redeemer, same hash family.
- MintToken leg unexpressible as a whole: mint-quantity guard (mustMintCurrency mph tn 1, :199; MintsExactlyOne needs a Minting cast unusable here, ADDENDUM 6(3)), Initialised-state gate (no variant datum or comparison, PAS-15(3)/(11)), Locked-continuation same-secret/same-value (:201-205, no continuing-output datum check). [CAP:MINT] [CAP:DATUM-NESTED] [CAP:OUTPUT-SCAN]
- Guess-leg payment mustPayToAddress recipient (token mph tn 1) (:208) inexpressible — redeemer-payload recipient (PAS-13) plus policy-symbol singleton with no Value/token form (PAS-15(12)); zero-mint (:209), value continuation and Ada.isZero relock (:210-217) inexpressible (PAS-15(11)/(12)); nextSecret payload has no channel [CAP:VALUE-SUM] [CAP:MINT].
- isFinal Finished (:225-227) and the Eq GameState instance (:167-172) untranslated (no terminal-state or state-equality form); thread-token/input-shape checks untranslated (no input accessor; CU-087/CU-088 precedent). [CAP:DATUM-NESTED] [CAP:INPUT-ENUM]
- Forwarding minting policy (:240-241) not rendered — one program per file (PAS-01), no independent policy content; dual purpose disclosed in header, never swapped. [CAP:MINT]
- Token name literal "guess" (:251) and policy-symbol identity have no surface form — dropped, nothing invented.
- GameParam payeePkh/startTime (:72-77) dropped — source documents it as script-address parameterization only (:189-190); no literal invented (CU-141 precedent).
- Off-chain lock/guess endpoints, SecretArgument/escape_sha2_256 handling, runInitialise/runStep, selectList loop (:145-146, :247-263), GuessToken wrapper, covIdx (:265-266) are wallet/PAB plumbing — untranslated (PAS-15(14), A7).
- Net relation against the source: no artifact ships, so no source-shaped input is accepted — the r22 defect pair (reject-all on ledger shapes, fail-open MintToken arm) is gone by refusal.
- `pascard parse` still exits 0 (`name: PlutusAppsUseCaseGameStateMachine`, `params: [ctx]`, `body: [case]`); the refusal is at check/compile time, located at the program.

Lane uncertainties for the reviewer: the Guess leg's token-payment recipient is a redeemer payload; datum-relocating it would change the trust model (recipient pre-committed at lock time), so it stays a gap (PAS-13 bars payload binding; PAS-21(3) relocation targets validator parameters, not redeemer payloads). Route measured this session (parse/check/compile exits above).
## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-142-plutus-apps-use-case-game-state-machine.abas` with [ABAS-E2279] at line 107 (the `DIM MintedGuess AS Integer = Ctx.Mint` projection); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the MintToken leg's mint-field access per the line-1 header guard, which the DIM line itself names.
- Whole policy recorded as unshipped REJECT records (ABA-22 rung b record, CU-017/CU-141 posture; nothing ships) -- source acceptance (record, not a claim): the MintToken step from Initialised and the Guess step from Locked when the clear guess hashes to the stored digest.
- Initialised/MintToken leg (GameStateMachine.hs:198-205) inexpressible: mustMintCurrency mph tn 1 (:199) needs mint-field access, a policy-symbol projection and a token-singleton value — none sanctioned on the locked surface (ABA-20).
- Guess-leg guard checkGuess (:176-177, applied :207) inexpressible: the digest operand is a bare bytestring with no DIM carrier (ABA-03-bare-datum.abas) and the guess arrives through no readable redeemer projection; SHA2_256_EQ and byte-string equality spell only over readable operands (ABA-20-sha2-ok.abas).
- Guess redeemer payloads (Address, ClearString, HashedString, Value, :183) unreadable beyond constructor selection (ABA-20); only SELECT CASE dispatch is rendered.
- Guess-leg effects (:208-210, :213-215) inexpressible: mustPayToAddress token payment (:208), mustMintCurrency mph tn 0 pin (:209), value subtraction (:210) and the ada-part zero test selecting Finished vs Locked nextSecret (:213-215) — output, value and mint machinery all gapped. (probe ABA-08-ctx-outputs.abas)
- GameState datum (:156-165) not decoded: three-constructor sum with MintingPolicyHash/TokenName/HashedString payloads; in-file TYPEs cannot feed a DIM (probe ABA-03-nested-datum.abas) while in-file TYPEs feed WITH DATUM AS and MATCH WHEN AS (probes ABA-20-infile-type.abas, ABA-20-sha2-ok.abas), no schema module resolves at this base, byte-string payloads uncarriable (CU-141 precedent) — so no USES and no DIM; Initialised/Locked/Finished discrimination is unobservable.
- GameParam {payeePkh, startTime} (:72-77) not relocated (ABA-24(3) not triggered): documented as not used in validation (:189-190) and bound as _ in transition (:197); it parameterizes the script address only (CU-141 same-repo precedent).
- No signer or time gate added: the source transition contains no mustBeSignedBy and no validity-range check (startTime is unused on-chain), so a Ctx.Signers or Ctx.ValidityStart requirement would strengthen the policy.
- Minting purpose not rendered: the in-file forwarding mintingPolicy (:240-241) has only a MINTING boundary on-chain, which this surface cannot spell (ABA-20); artifact built as spending with the dual purpose disclosed in the header, and must not be deployed in the source's place.
- Machine runs with no thread token (SM.mkStateMachine Nothing, :225); its instance identity rides on the mint-policy hash carried inside the datum (:157,:159,:250-251) — unobservable here since the datum is not decoded.
- GameState Eq / traceIfFalse "states not equal" (:167-172) and isFinal (:226-227) are state-machine runner machinery, not rendered; since every artifact leg rejects unconditionally, Finished-finality rejection is covered by the net relation.
- Off-chain half not rendered: lock/guess endpoints (:247-263) with extractSecret/escape_sha2_256 (:249, :258-259), state-machine client (:243-244), selectList service loop (:146) and covIdx (:265-266) — client/compile plumbing with no on-chain counterpart.
- Route evidence (lane 99 r27, prebuilt checker): check and compile (default, -O 1) all refuse with [ABAS-E2279] at line 107; no artifact is produced. The earlier "parse route not run / accepted-pending-route" expectation is superseded.

Lane uncertainties for the reviewer: Parse route NOT run: the ask forbids parsers/compilers; artifact is accepted-pending-route pending controller verification (A5/A6); forms used are fixture/authority-sanctioned and match accepted siblings (CU-147 dispatch shape, CU-141 no-USES). Three choices flagged for the reviewer: (1) no USES stand-in — unlike CU-135/CU-147/CU-010, nothing in this transition is readable as a typed record and payloads (MintingPolicyHash/TokenName/HashedString) are uncarriable, per CU-141/CU-137 precedent; (2) purpose header tagged 'spending/minting (dual-purpose; built as spending)' per CU-010/CU-113/CU-116 because the in-file mintingPolicy is a pure forwarder with no own policy; (3) lane id 'w4-cu-0142-adabasic' follows the ask and accepted sibling CU-141 rather than ABA-24(2)'s 'wave-' spelling. Reviewer token left 'queued'; no self-accept.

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
