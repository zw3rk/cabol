# LIMITATIONS — CU-124-plinth-faucet-validator

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Datum relocation: FaucetParams accessTokenSymbol/faucetTokenSymbol moved into the spending datum (fields 2-3) per CBL-30(3) — instance/trust-model change; the source-encoded two-field datum now rejects at the boundary decode.
- Leg 1 approximated pairwise: value-spent-of-asset(symbol, redeemer-name) replaces symbols(valueSpent) containing the symbol; stronger — an input carrying only a different name under the access symbol passes the source leg but rejects here unless the named pair also moves; never weaker (pairwise total > 0 implies symbol present).
- WS-OWN-HASH is the CBL-30(3) disclosed placeholder for the script's own hash (no self-hash binding on this surface); unresolved, the census reads 0 and every arm rejects (fail-closed). — R4-P2 (2026-10-13): this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision) (the bullet's own diagnosis); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Conservation input side folds over every spent input at the script hash (sum-input-value-at-script) instead of exactly findOwnInput; a second script input carrying the faucet token makes the relation neither uniformly weaker nor stronger (disclosed corner).
- read-output-datum-field-* probes read the FIRST output at the placeholder hash — exact only under the census=1 gate, which the source's getContinuingOutputs check imposes identically.
- checkDatum is field-wise over the four relocated fields (source FaucetDatum Eq is field-wise over two); X(28) symbol compares via EQUALS-BYTES inherit CU-123's width corner — a non-28-byte symbol compares on the PIC width.
- findOwnInput's defensive "faucet input missing" arm is not restated — unreachable for a spending validator; the SPENDING-INFO TAG 1 boundary already guarantees the own input.
- No signature check added: the source requires none (senderPkh is only a payment target; the author's own edge-case note flags this); signatories stays an opaque FILLER (A2).
- No time policy exists in the source; validity range remains FILLER and no VALIDATE TIME-RANGE is emitted (policy preservation, A2).
- Net acceptance relation (CBL-28): neither weaker nor stronger — weaker only on the multi-input conservation corner; stronger on the pairwise leg-1 probe, the unresolved WS-OWN-HASH placeholder, the probe runtime aborts, and the boundary decode of the relocated datum shape; exact on legs 2-3, the census under a resolved placeholder, and the field-wise datum equality.

Lane uncertainties for the reviewer: data-equals (src/cps/transform.ml:3601 at the base pin) is exercised by prior-wave artifacts (CU-040 .cabol:321 W1; CU-023 .cabol:260-299 and CU-007 .cabol:220-308 W2), so the unbounded-TokenName equality form is precedent-backed; CU-123's TokenName was left unchecked, this unit checks it. Mixed WHEN CONSTR bind targets (PIC X(28) + USAGE DATA) compose FC05's binds with CU-123's USAGE-DATA target idiom — flagged for review. The redeemer decodes mid-procedure (EVALUATE MATCHING) rather than at the boundary; net reject direction equals the source's unsafeFromBuiltinData abort. Git commands were forbidden, so transform.ml is verified as-read: its line 3569 matches CU-035's base-pin citation exactly, but I did not hash the pinned blob. I ran no parser/compiler (controller-owned); locked-surface forms are expected accepted-pending-route per A6.


## pascard
- Lane l88 r27 (batch F1, verified centrally):
- RECORDED GAP: Fail-open (bare accept admits token-less, no-return and datum-changing drips the source rejects); located refusal, no artifact ships
- inputHasAccessToken value symbols (FaucetValidator.hs:122-126). Honest guard SpentInputCarriesAccessToken - no value-symbol enumeration (PAS-15(6)/(12)) [CAP:INPUT-ENUM] [CAP:VALUE-SUM]
- Honest guard SenderReceivesAccessTokenAndFaucetTokens: outputHasAccessToken (:131-132) + outputHasFaucetToken (:134-135) - token-quantity floors, no per-token lookup (PAS-15(12)) [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN]
- Honest guard RemainingTokensReturnToContinuingOutputWithSameDatum: exactly-one continuing output (:137-146), remaining-tokens equality (:154-157), datum preserved (:159-175) - no output-enumeration or datum-inspection forms (PAS-15(6)/(8)/(11)) [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Battery refs: CU-124.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-124.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED)

- Whole source policy below the expressive subset: artifact is a bare accept, documented fail-open (PAS-19(c)); net acceptance relation unconditionally strictly weaker than the source; posture review-set.
- inputHasAccessToken (FaucetValidator.hs:122-126). Dropped: the artifact does not test the input value for the access token (PAS-15(6)/(12)); AuthoritySpent refused (it pins a concrete policy-and-index input the source never pins, CU-104/CU-113 precedent). [CAP:INPUT-ENUM] [CAP:VALUE-SUM]
- outputHasAccessToken (:131-132) dropped: token-quantity floor to a recipient unexpressible; only evidenced recipient form ValuePaidToAtLeast is a lovelace floor (PAS-12) and would fabricate an unstated lovelace condition; recipient is a redeemer payload (PAS-15(3)).
- outputHasFaucetToken (:134-135) dropped: same gaps as the access-token output leg.
- faucetContractGetsRemainingTokens (:148-157) dropped: subtraction and equality unevidenced (only >= evidenced, PAS-15(11)) over per-token value lookups (PAS-15(12)).
- Own-input/own-output resolution and exactly-one-continuing-output check (:137-146) dropped: no output enumeration (PAS-15(6)/(8)). [CAP:OUTPUT-SCAN] [CAP:INPUT-ENUM]
- checkDatum inline-datum continuity plus record equality (:159-169, Eq instance :99-101) dropped: no output-datum inspection, inline-vs-hash discrimination, or record equality (PAS-15(8) family; CU-012/CU-207 record). [CAP:OUTPUT-SCAN] [CAP:DATUM-NESTED]
- Spending-datum presence requirement ('No datum found', :182-186) unenforceable: no datum-consuming predicate survives, so no datum guard lowers. [CAP:DATUM-ABSENT]
- Datum ABI not carried: shell 4 states no record; faucetTokenName: TokenName untypeable (PAS-15(10)); withdrawalAmount: Integer unconsumable without invented policy (0-field vs the source's 2-field datum).
- Redeemer ABI unbound: single-constructor record payload (senderPkh, accessTokenName) cannot bind (PAS-15(3)/PAS-13); no dispatch formable without fabricating constructors (PAS-18; CU-207 record); source decode failures (unsafeFromBuiltinData, :188-190) pass here.
- FaucetParams (:82-85, applied via unsafeApplyCode :194-197) remain unconsumed: PAS-21(3) datum relocation declined per CU-113 precedent (no consuming leg; relocation would fabricate unread fields and shift trust to datum configuration); no CurrencySymbol const/field form; no symbol value fabricated.
- traceIfFalse failure labels (:171-175) dropped: no reject channel (PAS-07/PAS-15(4)).
- Eq deriving, makeLift/makeIsDataSchemaIndexed, blueprint and compile wrappers (:34-112, :178-197) untranslated as encoding/compilation plumbing, not policy.
- Parse gate not run (work order forbids parser execution); controller verifies. Expected route: script-argument surface via the plutus v3 token (product_compile.ml has_plutus, :503-541).

Lane uncertainties for the reviewer: Parser conclusions come from reading src/pascard, not execution (the work order forbids running parsers; the controller's parse gate decides). Reading parser.mly:2199 and :897-907, shell 4's bare `params Context` is a Bare_param and never enters the record surface whose PASC-E2306 (:1106-1125) demands a Context read, so the bare-accept body should parse; shell 3 was rejected because its typed `params ... of Record` form requires a Context read no faithful leg can supply. CU-207's header claims a kept-but-unread withdrawalAmount field while its body carries no record; I followed the body-honest form and recorded the datum ABI as not carried at all. The CU-124 CABOL sibling expresses more legs on a richer surface; the unit policy story (spending, no signer invented, Constr-0 redeemer) is consistent; cross-language acceptance differences are the controller's per-unit reconciliation (PAS-20).
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-124-plinth-faucet-validator agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2279] at line 90 of the .abas. Needs source guard per line-1 comment.
- Diagnostic-vs-capability: the [ABAS-E2279] diagnostic is a shape/type refusal on the DIM projection line, not a capability predicate; the gap is spent-value currency-symbol scan (Ctx.Inputs) per the header.
- Recorded gap (ABA-22 rung b): whole policy inexpressible; the unit ships no artifact (refuses at line 90), so no fail-closed posture is deployed and nothing is accepted, rejected, or fail-closed by it. The source accepts well-formed five-leg withdrawals.
- Spent-value currency-symbol scan (symbols/valueSpent, :122-126) unenforceable: no value access, no list iteration (ABA-13, ABA-08).
- Access-token return payment to redeemer's sender (valuePaidTo/valueOf >= 1, :128-132) unenforceable: no value/payment predicates (ABA-20).
- Faucet-token payout >= withdrawalAmount (:134-135) unenforceable: same value-predicate gap; withdrawalAmount is decoded but unreadable in policy.
- Remaining-balance leg (input faucet tokens - withdrawalAmount == continuing output's, :154-157) unenforceable: no own-input/continuing-output access, no value arithmetic. (probe ABA-08-ctx-outputs.abas)
- Exactly-one continuing output and findOwnInput legs, traceError "faucet input missing" / "expected exactly one faucet output" (:137-146), unenforceable: no context input/output fields (ABA-08).
- Datum-immutability leg "Cannot change datum" (:159-169) unenforceable: no datum-of-output access, no datum equality. (probe ABA-08-ctx-outputs.abas)
- Redeemer payload (senderPkh, accessTokenName) unreadable: bare SELECT CASE selection is the only sanctioned redeemer access (ABA-20), so the recipient is unverifiable.
- Lifted params accessTokenSymbol/faucetTokenSymbol relocate nowhere (consumed only by inexpressible legs; no currency-symbol literal spelling exists, ABA-16/FAM-2) — they remain compile-time lifted as in source (trust model unchanged).
- CASE ELSE covers redeemer decode failure (:188-190); unreachable for the source's own constructor.
- USES FaucetDatumV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern; no schema products resolve at base), per CU-123/CU-207.
- Parse route (dune exec adabasic -- parse) not run — forbidden by the ask; controller verifies per checklist A5/A6 (accepted-pending-route path).

Lane uncertainties for the reviewer: CASE FaucetRedeemer names the source's single record constructor (type and constructor share the name in Haskell, :105); sanction rests on the CU-207 precedent (CASE Withdraw for a single record redeemer), not on fixture/authority text — reviewer should confirm. The DIM decode leg is kept although no datum field is readable afterward; CU-123/CU-207 set that precedent. Parse route not run: the ask forbids parser/build execution, so locked-surface acceptance is review-gated (A5/A6); per the style guide the route at base 2c2700dcc rejects locked fixtures anyway.

## karda

- Leg 1 inputHasAccessToken (FaucetValidator.hs:122-126): symbols-of-valueSpent input aggregation is an unsanctioned traversal view (KRD-15(5)-(6)); recorded untranslated, no carrier.
- Leg 2 outputHasAccessToken (:128-132): valuePaidTo payee-keyed scanning and per-asset valueOf unsanctioned, and redeemer-carried senderPkh/accessTokenName have no locked-policy carrier (KRD-15(4)); recorded untranslated.
- Leg 3 outputHasFaucetToken (:134-135): same traversal gaps plus carrierless parameter faucetTokenSymbol; recorded untranslated. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Own-input/own-output machinery (:137-146): findOwnInput/getContinuingOutputs continuation inspection unsanctioned (KRD-15(5)); both traceError messages preserved verbatim in comments.
- Leg 5 faucet conservation (:148-157): continuation value reads and per-asset quantity arithmetic unsanctioned; exact integer-equality semantics recorded untranslated.
- Leg 6 checkDatum (:159-169 with Eq :99-101): continuing-output inline-datum decode and decoded-datum equality unsanctioned; inline-only, decode-failure-rejects, and fieldwise-equality semantics recorded untranslated.
- Posture KRD-17(b): body is 0b fail-closed; net acceptance relation strictly stronger - rejects every transaction, accepts nothing the source accepts and nothing it rejects.
- FaucetParams (:82-85) not relocated into the datum record - deviation from the KRD-19(3) default on the CU-006/CU-123 disposition (every consumer sits in inexpressible legs; no placeholder literals exist, KRD-12). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- FaucetRedeemer (:105-108): per-withdrawal transaction choices, so no relocation applies and no carrier exists in the locked [tx;datum] policy ABI (KRD-15(4), CU-207 disposition).
- FaucetDatumV1 field spellings beyond the fixture-attested PubKeyHash/POSIXTime (integer amount, byte-array token name) are the product datum library's implementation contract (CU-164/CU-207 precedent) - recorded gap.
- Source host plumbing (makeLift/makeIsDataSchemaIndexed :89-112, untyped wrapper :178-192, unsafeApplyCode instantiation :194-197) is replaced by the combinator and export registration, not translated.
- Source states no signature or validity-range condition (authorization is token possession), so no KRD-16 helper pin arises and, unlike CU-164, no directly expressible leg exists - no require guard is stated.

Lane uncertainties for the reviewer: FaucetDatumV1 module resolution follows the accepted CU-207 artifact, which records the identical withdrawalAmount/faucetTokenName constrType shape; if the controller installs per-unit W3 modules, shapes still match. KRD-19(3)'s datum-relocation default was declined on the CU-006/CU-123 disposition (relocation buys no enforceable check here); a controller preferring strict default application would need the datum record reshaped. Syntax route not run: the ask forbids parsers/compilers and the style guide's verification note records the base-commit route rejects locked forms (A6 accepted-pending-route); verification defers to the wave integration gate.

## cardalog

- inputHasAccessToken (FaucetValidator.hs:122-126, symbols/valueSpent/elem) inexpressible: no tx-inputs relation and no value algebra on the locked surface (CLG-15); carried by the clauseless carrier (fail-closed).
- outputHasAccessToken (:128-132, valuePaidTo/valueOf >= 1) inexpressible: redeemer payload senderPkh/accessTokenName cannot be bound (no redeemer-pattern head, CLG-15) and payee token-quantity has no attested relation (pre-lock tx_output/2 is lovelace-shaped).
- outputHasFaucetToken (:134-135) inexpressible: same payee/token-quantity gap even though the datum fields bind in the head.
- ownOutput exactly-one-continuing-output (:143-146) inexpressible: no continuing-outputs enumeration relation exists.
- faucetContractGetsRemainingTokens (:148-157) inexpressible: input-minus-output token-balance arithmetic is beyond ground comparisons (wave census; CU-164 sweep).
- checkDatum output-datum equality (:159-169) inexpressible: no output inline-datum read relation (CU-107 gap).
- ownInput findOwnInput (:137-140) not separately spelled: the spending head's schema-checked _TxOutRef carries the purpose reference; the source's 'faucet input missing' path is unreachable for spending contexts.
- Parameters accessTokenSymbol/faucetTokenSymbol have no call site (CLG-19.3 deployment-fixed; datum relocation refused as policy-changing; no hex literal fabricated).
- traceIfFalse/traceError message strings (:139, :146, :171-175, :186) dropped as off-chain diagnostics; rejection preserved via head mismatch/carrier failure.
- Accepted-pending-route per A6: locked forms not verifiable by today's check route; the lane ran no builds/parsers/compilers (controller verifies).
- Datum module faucet_datum_v1 named per the sibling convention; not a resolvable product library at the base commit.

Lane uncertainties for the reviewer: Posture choice: CU-164 (clause + clauseless carrier) vs CU-113 (no clause at all) - both reject-all. I took CU-164, the closest structural sibling (Plinth spending validator, gapped value legs), because CU-124's purpose and datum-presence gate ARE faithfully expressible, preserving more source structure than a clauseless file; net acceptance relation (CLG-17): stronger than the source - every context rejected. faucet_datum_v1 follows the sibling <datum>_v1 convention but is not a resolvable product at the base commit (accepted-pending-route, A6). Per the work order this lane ran no builds, parsers, or compilers - the controller verifies; the A6 route check was not run by this lane. Static self-checks run: header token order, foreign-syntax scan (none), paren balance 18/18.

## karda r34 battery (CU-124)

- RECORDED GAP (lane 90 r31): REJECTED access-token-held withdrawals the source ACCEPTS (FaucetValidator.hs:118-175); converted to a located
  KARD-E2905 refusal (`FaucetPaysWithdrawalAmount`), no artifact ships. Gap proof:
  r34-batteries/CU-124-plinth-faucet-validator.prefail.log (CLAIM-NOT-VERIFIED default/-O1); refusal:
  r34-batteries/CU-124-plinth-faucet-validator.log (CLAIM-VERIFIED).
