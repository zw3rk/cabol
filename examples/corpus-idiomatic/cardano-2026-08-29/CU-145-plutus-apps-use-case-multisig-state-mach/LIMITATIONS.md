# LIMITATIONS — CU-145-plutus-apps-use-case-multisig-state-mach

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Net acceptance relation (CBL-28): every arm enforces its full expressible prefix decision-for-decision then rejects on the keyed gaps - the artifact accepts nothing the source conditionally accepts (strictly stronger); non-spending purposes reject at the TAG 1 boundary (LD-C3, CBL-04).
- isValidProposal (source 164-165) untranslated: the redeemer-borne amount Value has no decomposition probe - keyed fail-closed reject in VALIDATE-PROPOSE.
- not (containsPk pk pks) double-sign guard (206) untranslated: datum-borne list Data has no scan/length primitive (CBL-25) - keyed reject in VALIDATE-ADD-SIGNATURE.
- proposalAccepted threshold (173-179) untranslated: same list-scan gap - keyed reject in VALIDATE-PAY; mspRequiredSigs (90-91) therefore gets no declared placeholder (no consumer; CU-138 no-consumer law).
- mustPayToAddress value leg (228; V2.hs 109-125) untranslated: datum-borne amount Value undecomposable - keyed reject in VALIDATE-PAY.
- Finished-vs-Holding selection (232-234) and its S3/S5 tails untranslated: rides on the ada component of currentValue - amount (CU-142 Guess-arm gap class) - keyed reject in VALIDATE-PAY.
- S5 whole-datum continuation equality (V2.hs 119-120) approximated: continuation Constr tag unprobeable (CU-142 gap), [] (201) and pk:pks (210) list fields and the field-less Holding payload (218) unassertable - arms reject keyed after field-wise Payment checks.
- State-value legs enforced on the lovelace component only (CU-040 ADA-only gap class); non-ada components unchecked.
- Params relocation: signatories move from makeLift validator parameter to WORKING-STORAGE deployment constants, capacity 5 (source admits any m; a count above 5 is a deployment error, fail-closed) - instance/trust-model change per CBL-30(3). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — the signatory set as declared leading Data binders with sidecar values; the capacity-5 pin stands as a recorded artifact deviation; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- ==1 input census strengthens the source's findOwnInput read to a single state UTxO (CU-040/CU-142 recorded note).
- read-output-datum-field-* reads the FIRST output at the script; the source accepts the inline-datum restatement at any output to the script address (V2.hs 119-120 with 63-74).
- Off-chain scope dropped: MultiSigSchema, client, contract endpoints (144-149, 259-275) are wallet drivers; proposalExpired/valuePreserved/valuePaid (167-192) are unexported and unused by transition (smCheck always-true, OnChain.hs 94) - no policy legs, cited not silenced.
- Locked-surface artifact: expected to be rejected by the current pre-lock parser route (A6, accepted-pending-route); parse not run here per the ask - controller verifies.

Lane uncertainties for the reviewer: Four surface compositions are flagged in the banner for senior review: positive IF FUNCTION EQUALS-BYTES (only the negated form is byte-attested), VALIDATE SIGNATURE OF on a WORKING-STORAGE bind target (WS lift verified at src/cps/transform_validate.ml:172-186), WS-level OCCURS deployment tables (CU-138 precedent), and chained data-constr-field-int on an EVALUATE MATCHING bind target (CU-088 chaining shape). Locked-surface forms (USAGE DATA TAG linkage, qualified verbs, IS AT OR AFTER) are expected to fail the current pre-lock route (style-guide A6; LOCK reproduces 'Unknown keyword 0'); per the ask I ran no parser/build — the controller verifies and records the diagnostic. The time-fence verbs are decision-exact under both bound moods including the infinite cases (verb error coincides with the source's containment rejection); both groundings cite the pinned Interval.hs/ValidityInterval.hs lines in the banner. Reviewer token left 'queued' per A11/A12.

## pascard

- Validator params mspSignatories/mspRequiredSigs (:87-92) have no surface form; datum relocation not taken (set-typed datum field unevidenced, CU-144/CU-061 evidence, Phase 8 LD-P2); rendered as the PAS-21(3) 56-zero const placeholder standing in for the whole signatory/threshold policy.
- ProposePayment leg: isValidProposal (Value.leq, :164-165) inexpressible (PAS-15(11)/(12)); branch fail-closed on the placeholder (bare accept barred per the CU-061 bar); source-admitted proposes are rejected — liveness loss.
- AddSignature leg: isSignatory membership, containsPk duplicate check, and mustBeSignedBy over the redeemer payload (no channel, PAS-13) all inexpressible; branch fail-closed on the placeholder.
- Pay leg threshold proposalAccepted (:176-179, count over collected list intersected with param signatories) inexpressible (PAS-15(9)/(10)); branch fail-closed on the placeholder.
- Pay leg mustPayToAddress exact amount (:228) rendered as ValuePaidToAtLeast (no exact-equality form; PAS-12 bars inventing one) — recorded coarsening.
- Pay leg validity fence lessThan (paymentDeadline - 1) (:225-227) — exclusive upper bound (ValidityInterval.hs:78-82, 103-106) plus - 1 arithmetic (PAS-15(11)) — dropped: no Ends* predicate exists on this surface (recorded CU-135/CU-136 gap); no Starts* stand-in spelled.
- Pay leg value math newValue = currentValue - paymentAmount (:229) and the Ada.isZero Finished/Holding relock (:232-234) need arithmetic, Value ops, and if/else (PAS-15(5)/(11)/(12)) — dropped.
- MSState variant flattened to a record: state discriminant, per-state field presence, collected-signature list, terminal isFinal (:244-246), and Eq Payment/Eq MSState instances (:82-84, :107-112) dropped (PAS-15(3)/(9); CU-142 precedent).
- Generic SM substrate (input-state decode, transition-defined check, continuing-output datum equality, value conservation) has no input accessor — fail-open residual on the Cancel branch (CU-087/CU-088/CU-142 precedent).
- Dead source helpers proposalExpired (:167-171), valuePreserved (:181-186), valuePaid (:188-192) — defined but unused in this module (grep-verified against export list :20-30 and transition body) — not translated.
- Off-chain PAB contract (client, lock/propose-payment/add-signature/cancel-payment/pay endpoints, runInitialise/runStep, MultiSigSchema, :144-149, 259-275) is host plumbing, not on-chain policy — not translated (PAS-15(14)).
- Net acceptance relation: neither weaker nor stronger — ProposePayment/AddSignature/Pay branches strictly stronger (reject everything, including source-valid txs), Cancel branch weaker by the dropped substrate (mixed directions recorded per PAS-19).
- Parse gate not run per the ask (controller verifies); artifact is shell-2 route-register matching accepted CU-061/CU-144, expected to parse on today's route.

Lane uncertainties for the reviewer: (1) mustValidateInTimeRange has an on-chain containment reading (r within tx validity, TxConstraints.hs:344-345) versus the client emitting validity = r; I follow the accepted CU-136 family precedent for this exact helper (from-bound renders as StartsAtOrAfter; upper edge recorded as gap). Under the containment reading the Cancel fence would be incomparable at the lower edge rather than matching — a reviewer could prefer that framing. (2) ProposePayment's fail-closed posture applies the CU-061 bar (bare accept admits unverified machine-UTxO consumption) to a leg whose own demanded evidence is a value comparison; CU-061's review pinned that posture for threshold legs specifically. (3) Parse gate not run (ask reserves verification for the controller); the shell-2 form matches accepted CU-061/CU-144 and is expected to parse.

## adabasic

- All four transition legs fail closed (ABA-22 rung b): no source leg is expressible on the locked surface, so the validator accepts nothing (strictly stronger than the source; net relation stated in the artifact's provenance comments).
- ProposePayment leg (:197-204): Value.leq guard over the redeemer's Payment payload and the machine's locked value unspellable — value predicates pre-lock (ABA-20), payload binding beyond constructor selection unattested (ABA-20).
- AddSignature leg (:205-213): parameter-list membership ANDed with negated already-collected membership unspellable — no AND/OR (ABA-20), no traversal (ABA-13); mustBeSignedBy (:207) has no spelling and list append (:210) is gapped.
- Cancel leg (:214-221): unguarded but validity-bounded from the datum-carried deadline (:215) — deadline unreadable and full validity interval has no locked spelling (ABA-20), so the leg cannot accept without dropping its fence.
- Pay leg (:222-237): n-of-m signature-count threshold (:176-179) inexpressible (CU-144 same-repo precedent: no loops, count, or threshold logic); mustPayToAddress (:228) pre-lock (ABA-20); value subtraction (:229) and ada zero-test (:232-235) gapped.
- State datum (MSState :95-103 in the generic runner State pair) not decoded: no USES and no DIM; the Holding/CollectingSignatures/Finished leg discrimination is unobservable (CU-142 precedent).
- Redeemer payloads (ProposePayment's Payment, AddSignature's key hash) unreadable beyond constructor selection (ABA-20).
- Params {mspSignatories, mspRequiredSigs} (:87-92) not relocated into a datum (ABA-24(3)): the datum position carries the runner's State datum and relocation recovers nothing (traversal/count/AND gaps) — CU-144 precedent for identical Params.
- Generic state-machine runner machinery (thread token Nothing :244, continuity checks outside the pinned file) is not rendered; only the transition policy entry is spelled.
- proposalExpired (:169-171), valuePreserved (:185-186), valuePaid (:191-192) are defined but never applied in the module — recorded so no leg invents a use for them.
- Off-chain half (client :259-275, endpoints lock/propose-payment/add-signature/cancel-payment/pay) has no on-chain counterpart on this surface.
- Parse route dune exec adabasic -- parse NOT run (forbidden by the ask; controller-owned) — no compile or semantic-equivalence claim is made.

Lane uncertainties for the reviewer: Parse route not run (ask forbids parsers/builds; controller verifies): locked-surface conformance is argued from the locked fixture, Phase 8 LD-A3/LD-A4, and W4 precedents CU-142/CU-144 — pending controller A5/A6 checklist and senior review. Two source-spelling readings rest on standard plutus definitions outside the pinned file: ValidityInterval.from = lower bound at the deadline (Cancel valid at/after it) and lessThan = exclusive upper bound (Pay's ':225'); the artifact describes them with the source's own wording rather than adjudicating internals. The generic state-machine runner's continuity checks live outside the pinned file; the artifact renders the transition policy entry only and claims no equivalence with the runner's internals.

## karda

- No redeemer reaches a locked policy (KRD-15(4)): the ProposePayment/AddSignature/Cancel/Pay dispatch and the redeemer-carried Payment payload and signer key have no carrier; one redeemer-blind body serves all inputs.
- Posture KRD-17(b) fail-closed: body is 0b; net acceptance relation strictly stronger — the artifact rejects every transaction, accepting nothing the source accepts and nothing it rejects.
- Cancel fence (ValidityInterval.from deadline :215, inclusive) and Pay fence (ValidityInterval.lessThan deadline-1 :225, exclusive upper bound) contradict over the same CollectingSignatures state; either alone is unsound redeemer-blind (the CU-138 refund-signer argument).
- Pay's fence additionally needs an unsanctioned upper-bound validity view (KRD-15(5)/(6)); only tx[`validity;`from] is documented; Cancel's would spell >= (KRD-16) but its deadline sits behind the datum sum the module owns.
- ProposePayment guard compares the redeemer-carried amount against the machine's tracked value (:164-165, Value.leq) — no sanctioned value-locked-at-own-address view (KRD-15(5)).
- Pay payout legs (mustPayToAddress :228, value drop :229, Ada-zero finish test :232-234) are output/value traversal — unsanctioned (KRD-15(5)).
- AddSignature signer leg (mustBeSignedBy pk :207 over the datum collected list) is expressible in form but redeemer-carried and arm-specific — spelled alone unsound, so not held.
- Params (mspSignatories list + mspRequiredSigs integer, :87-92) has no locked construct; KRD-19(3) relocation declined per the CU-135/CU-138/CU-149 disposition (buys no enforceable check; source datum is a state sum, not ()); recorded gap, no unresolved symbol, no fabricated literal (KRD-12).
- Datum stand-in MSStateV1: single-tag constrType mirrors the payload-bearing CollectingSignatures state (fields paymentAmount, paymentRecipient, paymentDeadline, coined collectedSignatures per the CU-149 coinage); the Holding/CollectingSignatures/Finished sum has no single-tag spelling and the payload-free seed state Holding cannot be the record; spends additionally require the constructor-wrapped record (recorded deviation, CU-142 disposition).
- Datum field types whole-Value, full-Address and PubKeyHash-list have no attested locked field spelling (only PubKeyHash and POSIXTime are attested) — the module record owns them, gaps recorded (CU-144 list-typed / CU-135 Address precedents).
- Off-chain machinery has no representation: contract :262-275 (lock/propose-payment/add-signature/cancel-payment/pay endpoints), state-machine client :259-260, MultiSigSchema :144-149 — the locked surface expresses on-chain validators only.
- Dead source helpers proposalExpired/valuePreserved/valuePaid (:167-192, unreferenced and unexported; verified by grep over the pinned repo copy) translated nowhere; value preservation is enforced by library machinery (OnChain.hs:137-139).

Lane uncertainties for the reviewer: Syntax route NOT run: the ask forbids parsers/compilers; locked-form conformance is by construction from the fixture skeleton and the accepted CU-138/CU-142/CU-144/CU-149 shells; A6 accepted-pending-route verification belongs to the controller's integration gate. Datum-module field-type spellings (whole-Value amount, full-Address recipient, PubKeyHash list) follow the CU-135/CU-144 implementation-contract convention; the installed module set's exact resolution is controller-owned and the 0b body is insensitive to it. Source observation recorded: the Finished-with-non-Ada-leftover branch (:232-234) is machinery-rejected by the final-state zero check (OnChain.hs:129-130) — stated in the artifact's transitions record as a source-level fact, no artifact impact.

## cardalog

- All four transition legs are CLG-17(b) fail-closed via declared clauseless carriers: the artifact accepts no context — net acceptance relation is stronger than the source (stated in header per CLG-17).
- Redeemer payloads (ProposePayment's Payment, AddSignature's key hash) are unreachable — no redeemer-pattern clause head exists on the locked surface (CLG-15).
- isValidProposal (amount <= locked value): proposal amount is redeemer payload and the spent state UTXO's own value has no attested read — carried, not approximated.
- AddSignature's freshness guard is negation over the datum's collected-signature list — negation unattested (CLG-15) and datum-list membership/enumeration has no attested relation — carried.
- Pay's proposalAccepted count (deployed signatories present in the datum list >= mspRequiredSigs) — datum-list enumeration gapped; count/2 would be pre-lock-only anyway (CLG-11) — carried.
- Pay's mustValidateInTimeRange(ValidityInterval.lessThan (deadline - 1)) is an upper-bound fence; only the lower-bound validity view is attested — carried, not approximated with tx_validity_start.
- Pay's mustPayToAddress with valuePaid's exact vl == valuePaidTo equality — exact multi-asset output check, no attested relation (CU-123/CU-135 declined-partial precedent) — carried.
- Pay's newValue = currentValue - amount with the Finished-when-Ada-zero / Holding continuation and value preservation — value arithmetic + own-value inspection gapped (CU-142 record) — carried.
- Cancel's Holding relock with preserved value (generic state-machine machinery, no thread token) has no own-output/value-preservation relation — carried; only the deadline fence is expressed.
- Validator Params (signatory set, required count) has no locked validator-parameter syntax; datum relocation rejected as a trust-model change (CU-144 reasoning) and deployment relations have no reachable call site, so none is declared and no key/threshold literal is fabricated (CLG-19.3 no-call-site posture).
- traversal_bound/2 omitted: the only tx-signature check (mustBeSignedBy, line 207) consumes an unreachable redeemer key, so no tx_signer/2 goal exists — an unused bound would be a located error (LD-D2).
- proposalExpired (167-171), valuePreserved (181-186), valuePaid (188-192) have no call sites in the pinned source (grepped this session) — vestigial, not translated as policy.
- Off-chain PAB logic (schema 144-149, contract loop 262-275, client 259-260, errors 131-142) is out of scope — no on-chain locked-surface counterpart (CU-148 convention).
- tx_redeemer_constr/1 tag dispatch (pre-lock attested), LD-D3 directive forms (authority-sanctioned supplemental), and the lane-declared datum module make this an accepted-pending-route artifact per A6; per the work order this lane ran no builds, parsers, or compilers — the controller verifies.

Lane uncertainties for the reviewer: The datum module multisig_state_v1 is lane-declared pending resolvable schema products (A6) and not written in this artifact; its Collected list field is assumed schema-representable — the artifact only binds it as a named ignore, so no list syntax is exercised. Plutus lessThan's exact bound polarity is irrelevant here (the check rides a carrier; recorded only as an upper-bound fence, never approximated). Whether the controller wants a shared datum-module product for the three plutus-apps state machines (CU-135/CU-142 used distinct modules) is a controller-level reconciliation; I kept the unit-distinct convention. Reviewer-token text and lane id follow the ask and the CU-142 W4 precedent.
