# LIMITATIONS — CU-132-cardano-options-catalyst-milestone

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- option_mint (option.ak 351-429) not rendered: one purpose per locked TAG 1 boundary; minting invocations reject at the boundary decode; its policy is summarized in the banner (CU-050/CU-055 convention)
- Own input by oref (option.ak 159-162) has no oref-keyed probe; spelled as count-tx-inputs-at-script==1 census, strengthening the two-own-inputs corner the source's per-oref lookup tolerates (CU-007:100-102 convention)
- find_fee_config NFT-membership keying (option.ak 79-98) replaced by address-keyed WS-FEE-REF-HASH read-reference-input-datum-field-* probe: a reference input at that address WITHOUT the fee NFT is read where the source fails (fail-open corner; fee arithmetic exact)
- Fee sentinel (fees disabled, option.ak 33-35, 226-228) unrepresentable: empty/empty asset class cannot be spelled as a PIC X VALUE SPACES placeholder; until deployment fills WS-FEE-POL/WS-FEE-NAME the artifact always takes the fee leg and rejects (fail-closed)
- Source time helpers compare RAW bounds ignoring the closure flag (option.ak 55-68); VALIDATE TIME-RANGE honors closure — one millisecond weaker on strict lower/upper bounds; exact on closed bounds; non-finite bounds reject on both sides
- same_datum (option.ak 186-194) spelled as nine per-field reads; the input datum's 9-arity is enforced at the boundary decode, the output datum's arity beyond field 8 is not
- funds_to_seller (option.ak 279-288) spelled as value-paid-to-pubkey(seller, lovelace)>0 proxy — equivalent under the ledger min-UTxO invariant (CU-007:83-89 proxy)
- has_required_sigs (option.ak 101-119) is dead code in the pinned source (no call site) and is not rendered
- Fee-config signatories/req_signatories (types.ak 74-77) authorize config updates this validator never reads; the reference-datum probes read only fields 2-4
- Address probes key on the payment credential: an output at the same credential carrying a staking credential counts in the censuses where the source's full-address equality excludes it (CU-113 address-matching corner)
- Validator parameters (nft_policy_id, fee_config_nft, own script hash, fee-config ref address) take VALUE SPACES disclosed placeholders per CBL-30(3); unresolved, the censuses read 0 and/or the fee leg rejects (fail-closed) — R4-P2 (2026-10-13): the nft policy id, fee-config nft and fee-config ref address are external configuration — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS; the own script hash component — this placeholder is the script's OWN identity (hash/policy id) — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- No builds, parsers, or compilers were run per lane law; source hash verified via shasum -a 256 (matches fd2a8709...db25b); all grammar spellings matched against parser.mly and accepted prior artifacts, not against a live parse

Lane uncertainties for the reviewer: Subject choice: CU-055 (same repo family) rendered the spend validator; CU-113 chose mint when spend identity was inexpressible. Here spend identity is placeholder-expressible (WS-OWN-HASH) and the spend validator carries the full state machine, so spend is the CBL-29 strongest-subject pick — the controller reconciles cross-language consistency for CC-0132. read-reference-input-datum-field-* is in the shipped registry (src/cps/transform.ml:3629-3631) but has no prior corpus use. cons-bytestring with a qualified INTEGER linkage operand (vs CU-113's literal 119) is grammar-supported but unparse-verified — the lane law forbids running the parser; route verification is the controller's. IS AT OR AFTER is locked-surface pending-route per A6 (parser.mly:1869-1876 has only IS AFTER/IS BEFORE), as in 12 accepted artifacts.

## pascard
- Lane w3f (FAITHFUL, 2026-12-09): the r27 refusal form is retired and the unit ships an artifact on the original wire shape. OptionDatum (Constr 0 with nine fields in source order: ref, token, start, end, cancel_cutoff, deposit, payment, price, seller_key, types.ak:31-52), OptionRedeemer (Execute {amount} = Constr 0, Retrieve = Constr 1, CancelEarly = Constr 2, types.ak:58-65) and the mint redeemer OutputReference decode strictly; the three deployment parameters (nft_policy_id, fee_config_nft, spend_hash) come from r37-batteries/CU-132.params.json. Rendered in full: Execute (option.ak:168-264) as the seven-leg conjunction (raw validity bounds, rows acc-execute-window-edges, acc-execute-raw-open-bounds, rej-execute-before-start, rej-execute-unbounded-upper; burn of exactly -amount, rows rej-execute-burn-short, rej-execute-burn-excess, acc-execute-negative-amount; NFT in the single deposit output, rows rej-execute-nft-missing-from-deposit, rej-execute-no-deposit-output, rej-execute-two-deposit-outputs; unchanged datum, rows rej-execute-datum-changed, rej-execute-datum-hash; deposit and ADA taken, rows rej-execute-deposit-over-taken, rej-execute-token-pair-ada-taken; cross-multiplied price, rows acc-execute-exact-price, rej-execute-underpaid-by-one; protocol fee from the first fee-config reference input with floor division, rows acc-execute-first-fee-config-wins, acc-execute-fee-floor-division, rej-execute-fee-underpaid, rej-execute-no-fee-config-reference), Retrieve (:269-296, rows acc-retrieve, rej-retrieve-before-end, rej-retrieve-nft-not-burnt, rej-retrieve-seller-key-as-script), CancelEarly (:301-326, rows acc-cancel-early, rej-cancel-early-at-cutoff, rej-cancel-early-partial-burn, acc-cancel-early-ada-deposit, rej-cancel-early-ada-deposit-ignores-min-ada) and option_mint (:351-429, rows acc-mint-valid, acc-burn-only, rej-mint-input-not-consumed, rej-mint-two-deposit-outputs, rej-mint-datum-wrong-ref, rej-mint-nft-missing, rej-mint-deposit-insufficient, rej-mint-ada-deposit-min-ada-not-excluded). Every other purpose rejects (:330-332, row rej-purpose-rewarding).
- Battery refs: r37-batteries/CU-132.json ({N} rows: {A} accepts, {R} rejects; runner reports CLAIM-VERIFIED {CLS} at default and -O1 under the pinned pluc).
- Disclosed corners: the battery deployment is the fee-enabled configuration, so the ADA-sentinel branch of fee_ok (:225-229) is rendered but not exercised by a row; the fee-config datum is read field by field (numerator, denominator, fee address) and its unread signatories and req_signatories fields are not type-checked (malformed unread data ignored, the decoding-strictness disclosure); the raw validity bounds are decoded together at entry; spend and mint parameters share one parameter list; the Aiken `/` is floor division and is rendered as MulDiv, which truncates toward zero in this backend: the verdict is the same because a non-exact negative quotient is below the non-negative fee_paid either way (no battery row needs the difference); has_required_sigs (:100-119) is dead source code and is not rendered; require/error message strings are dropped (no message channel); the NFT and option token names use ConsByte of the output index (an index above 255 aborts as in the source).
- (retired form, superseded w3f) Lane l88 r27 (batch E1, verified centrally):
- (retired form, superseded w3f) RECORDED GAP: Fail-open (execute/cancelEarly arms accept on lower-bound/signature alone); located refusal, no artifact ships
- (retired form, superseded w3f) Execute honest guard ExecuteBurnsOptionTokensAndPaysPrice: option-token burn and NFT retention (option.ak:179-184), price payment via payment_sufficient (option.ak:214-222); no burn/payment-amount spelling on this entry. [CAP:MINT] [CAP:VALUE-SUM]
- (retired form, superseded w3f) Retrieve honest guard RetrieveBurnsNftAndPaysSeller: NFT burn, seller signature, lower bound 6000 at/after end 5000, payment to seller key (option.ak:270-288); no NFT-burn spelling. [CAP:MINT] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- (retired form, superseded w3f) CancelEarly honest guard CancelEarlyBurnsDepositBeforeCutoff: deposit/NFT burns before the cutoff (option.ak:314-318); no burn spelling.
- (retired form, superseded w3f) Battery refs: CU-132.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-132.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- (retired form, superseded w3f) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- (retired form, superseded w3f) `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- (retired form, superseded w3f) Dual-validator source rendered as one subject: option_mint (option.ak:351-429, minting) is a disclosed dropped subject (I-6/PAS-01 single file; hub logic: option_mint takes spend's hash, option.ak:349-351) — its full mint/burn policy is unrendered; purpose preserved in header only.
- (retired form, superseded w3f) Upper-bound validity over per-instance literals ships as EndsBefore (CU-136 precedent); the valid_until_at_most legs target datum-driven cutoffs, so Execute ub<=end. valid_until_at_most (option.ak:63-68,172-177). before_cutoff valid_until_at_most cancel_cutoff (option.ak:304-305, PAS-15(11)). CancelEarly cutoff stays unrendered (session grep census of all 12 FC examples + all accepted corpus artifacts: only StartsAfter/StartsAtOrAfter instantiated for datum-keyed fences) — NEW capability gap.
- before_cutoff via valid_until_at_most over opd_cancel_cutoff (option.ak:304-305) (retired form, superseded w3f) — PAS-15(11), doubly inexpressible. [CAP:ARITH]
- (retired form, superseded w3f) Execute burn-quantity leg (option.ak:179-181) dropped: mint reads [CAP:MINT] with ==/-amount negation [CAP:ARITH] (PAS-11/PAS-15(12)/(11)); Execute redeemer payload amount: Int binds via constr (CU-022 precedent) with the amount use needing mint reads — constructor kept bare, Constr 0 position preserved (PAS-18).
- (retired form, superseded w3f) Execute NFT-in-continuing-output, unchanged-datum, deposit/ADA accounting legs (option.ak:183-212) dropped: output scans PAS-15(6), Value ops PAS-15(12), other-output datum decode PAS-15(8)/(3).
- (retired form, superseded w3f) Execute payment_sufficient cross-multiplication (option.ak:214-222) dropped: PAS-15(11) arithmetic.
- (retired form, superseded w3f) Execute fee_ok leg (option.ak:224-253) dropped: reference-input scan, Option lookup, fee division, output fold — PAS-15(6)/(8)/(11); fee_config_nft parameter consequently unconsumed.
- (retired form, superseded w3f) Retrieve funds_to_seller (option.ak:278-288) dropped: output scan + payment-credential read (PAS-15(6)/(10)); ValuePaidToAtLeast deliberately NOT substituted (source pins no amount — CU-104 don't-fabricate precedent).
- (retired form, superseded w3f) Retrieve/CancelEarly nft_burnt and CancelEarly unsold_tokens_burnt incl. min-ADA/lovelace branch (option.ak:270-271,307-318) dropped: mint reads (PAS-11/PAS-15(12)), value arithmetic (PAS-15(11)).
- (retired form, superseded w3f) Datum ABI: 9-field OptionDatum flattens to 4 surface-typed fields (PAS-15(10) blocks ref/token/deposit/payment/price); acceptance relation stated on the re-spelled ABI — source-shaped 9-field datums fail the decode (CU-048 wording).
- (retired form, superseded w3f) Field rename end -> endAt (end is a keyword on this Pascal-shaped surface) — recorded deviation; cancelCutoff declared unread (CU-041 unread-field convention); seller_key ByteArray coarsened to PaymentKeyHash (CU-041/CU-048 nominal mapping).
- (retired form, superseded w3f) Validator parameters nft_policy_id, fee_config_nft (spend) recorded unconsumed, not relocated/instantiated (every consuming leg is a dropped leg; no policy-id literal fabricated — CU-048/CU-104 precedent; the PAS-21(3) 56-zero placeholder is the wrong shape for a 64-hex policy id).
- (retired form, superseded w3f) option_min_ada = 3_000_000 and ADA sentinels ada_policy_id/ada_asset_name recorded in header, not declared (readers are dropped legs; ByteArray has no surface form).
- has_required_sigs over authorised tx_sigs (option.ak:100-119) (retired form, superseded w3f). Dead code in the source (never called; fee-config signatories unchecked on this path) — recorded, not translated; no policy impact.
- (retired form, superseded w3f) expected_token_name sha2_256(output_index_byte || tx_id) (option.ak:41-47) untranslated: hash over an OutputReference feeding asset-class identity, not a redeemer payload — PAS-13 bounds Redeemer.Sha256 to payload checks; its consumers are dropped legs.
- (retired form, superseded w3f) Trace/error strings dropped: a failed require aborts silently, no reject channel (PAS-07).
- Fail 'expected exactly one deposit output' (option.ak:74) (retired form, superseded w3f). The sibling 'fee config not in reference inputs' (:231) aborts the same way.
- (retired form, superseded w3f) Net acceptance relation vs source option_spend, on the artifact's re-spelled ABI: strictly weaker on every branch — Execute keeps lb>=start only; Retrieve drops nft_burnt and funds_to_seller; CancelEarly keeps SignedBy only; no compensating strengthening exists (PAS-19 record).
- (retired form, superseded w3f) Time fences pinned by the source's own helpers: valid_from_at_least is literal Finite(lb) -> lb >= t (option.ak:55-60) -> inclusive StartsAtOrAfter (PAS-16), not vodka's strict valid_after; the types.ak:62 'after end has passed' comment was not followed over the code.

- (retired form, superseded w3f) Lane uncertainties for the reviewer: Parse gate NOT run: the ask forbids running parsers/builds (controller verifies via `dune exec pascard -- parse`); shell-2 and body forms mirror accepted CU-048/CU-041/CU-055 artifacts, but parseability is unverified by me. StartsAtOrAfter's behavior for a non-finite validity lower bound is unspecified in the registers. The source _ -> False arm (option.ak:58-59). Covers non-finite bounds, so the mapping is asserted for finite bounds. The helper yields False there for non-finite bounds. Field naming: camelCase per PAS-16-cited CU-041 (lockUntil); CU-048 kept source snake_case (requested_lovelace) — a reviewer could prefer source spelling; end->endAt is forced by the keyword collision. Row-subject choice (spend rendered, mint dropped) needs controller cross-language reconciliation; sibling CU-132 lanes may have rendered both validators. Sibling types.ak cited for ABI facts only, not part of the pinned source-path.
- (retired form, superseded w3f) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: StartsAtOrAfter(start), SignedBy(sellerKey), StartsAtOrAfter(endAt); 3-arm constr dispatch. Verdict battery pairs-3.json CU-132 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.

## adabasic

- Wave 3f re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR OptionSpend SPENDING CONTEXT Ctx` for the `option_spend` validator, option.ak:131-333) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling and its recorded refusal are replaced. Result: FAITHFUL, 46 battery rows (12 accept/accept, 34 reject/reject, 0 disclosed; approved pluc, default and -O1 agree).
- Rendered legs, the whole `option_spend` script: the strict `OptionDatum` decode (option.ak:138-150, geniusyield/options/types.ak) and the three redeemer arms with every conjunct. Execute (:168-264): exactly one deposit output at the whole own address (:71-76), raw finite window bounds with the closure flag unread (:54-68, :174-177), the option tokens burnt by `amount` (:180-181), the NFT (policy parameter, name sha2_256 of the reference index byte and transaction id, :45-47) once in the deposit (:184), the deposit datum an inline `OptionDatum` equal to the input datum (:187-194), the deposit taken at most `amount` and lovelace taken only when a side is ADA (:196-212), the payment at least price times amount by cross multiplication (:214-222) and the protocol fee from the fee-config reference input (first input holding the fee NFT, inline `OptionFeeConfigDatum`, floor-divided fee, paid to the fee address, :224-253). Retrieve (:269-296): NFT burnt, seller key signs, window starts at or after `end`, some output pays the seller key. CancelEarly (:301-326): seller signs, upper bound at most `cancel_cutoff - 1`, the unsold deposit (lovelace above the 3 ADA minimum when the deposit is ADA) and the NFT burnt. The fallback `else` handler fails, so other purposes reject (:330-332). The mint validator `option_mint` (option.ak:351-427) is a separate script with its own parameters and is the disclosed dropped alternative.
- The `fee_config_nft` asset class is applied as its two fields `FeeNftPolicy` and `FeeNftName` (compile-time PARAMETERs bound through the `--params` sidecar together with `NftPolicyId`). Integer division is floor division (the battery fee rows use positive operands). Not battery-witnessed: the deployment with the ADA sentinel (both fee fields empty), where the fee leg is skipped. Fail-open audit: no battery row where the original rejects and the artifact accepts.

## karda

- option_mint (:351-429) is carried as contract, not as code: a minting combinator is sanctioned on the locked surface (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); no entry exported (recorded gap stands, CU-084/CU-201/CU-055 no-export posture) — re-derivation against the landed boundary is open, not pursued in this lane.
- Redeemer dispatch is unstatable: no redeemer reaches the policy (KRD-15(4),(6)), so Execute/Retrieve/CancelEarly exist only as obligation comments
- Posture KRD-17(b) fail-closed: policy states no rule (0b) because the three arms have disjoint obligations with no common conjunct beyond datum presence
- Net acceptance relation: spending face strictly stronger (rejects every spend, accepts nothing the source accepts); minting face states nothing, no relation exists there
- tx mint view unattested (KRD-15(6)): all burn/quantity legs (:180-181, :270-271, :314-318, :357-358, :413-414) unstatable
- Ledger traversal/inspection views unattested (KRD-15(5)): find_deposit (:71-76), own/deposit value reads, same_datum (:187-194), reference-input fee lookup (:79-98, :230), fee-address output fold (:238-249), VerificationKey credential check (:279-288), script-address construction (:364-369) unstatable
- Validity upper bound has no sanctioned view (CU-089 precedent; CU-006/CU-138 recorded the same): valid_until_at_most legs (:63-68, :173-177 right conjunct, :305) unstatable
- sha2_256 byte derivation (:45-47) is pre-lock sha256' vocabulary only (KRD-15(5)): the option-token/NFT name derivation is unstatable
- Integer arithmetic beyond + unattested (* / -): cross-multiplication (:221-222), fee division (:236-237), deposit/lovelace deltas (:197-204, :308-313) unstatable (CU-110/CU-089 arithmetic record)
- Validator parameters nft_policy_id/fee_config_nft (spend) and nft_policy_id/spend_hash (mint) have no combinator form (KRD-19(3)); not relocated into the datum (would reshape the nine-field datum, CU-006/CU-123 disposition); no placeholder literals exist (KRD-12); documentation-only. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Datum-module spellings beyond PubKeyHash/POSIXTime (OutputReference ref, AssetClass token/deposit/payment, Rational price) are module-owned (adjudicated CU-011/CU-019/CU-144 convention); gap recorded
- option_min_ada 3_000_000 (:30) and the ADA sentinel (:33-35) survive only as obligation-comment contract; no constant form is stated on this surface
- has_required_sigs (:101-119) is dead code in the source (no call site); faithfully not translated
- No syntax/compile check run per the ask (no builds/parsers/compilers); locked-form verification remains A6 accepted-pending-route at the controller's integration gate

Lane uncertainties for the reviewer: Source hash verified by running shasum -a 256 on the pinned file (output fd2a8709...88db25b, matches the ask). No syntax/compile check was run (ask forbids it; the campaign base route rejects the locked fixture per the style-guide verification note), so verification is A6 accepted-pending-route at the integration gate. Nuances: (1) the source's valid_from_at_least (:55-60) tests the raw lower bound >= t on both closed and open arms; over the effective view that is F >= t closed but F > t open - the arms do not collapse to one sanctioned comparison (the KRD-16 one-tick question, vodka/opshin style); moot here since no fence is rendered, but stated in prose. (2) find_fee_config (:79-98) returns the FIRST matching reference input, not a uniqueness-checked one; prose-faithful. (3) OptionDatum/OptionRedeemer/OptionFeeConfigDatum/Rational live in geniusyield/options/types outside the pinned path; OptionFeeConfigDatum's fields (numerator/denominator/fee_address) are taken from use sites (:233-249).

## cardalog

- option_mint (minting purpose) has no clause and no boundary: no minting head constructor exists and a spending_script head would swap the purpose (CU-201/CU-051/CU-056); strictly stronger there (CLG-17 net relation in header)
- Execute redeemer payload amount: Int unreadable (redeemer-pattern heads unattested, CLG-15); tag facts stay bare, tokens_burnt==-amount (:180-181) unexpressible
- tx mint field unexposed: tokens_burnt (:180-181), nft_burnt (:270-271, :317-318), unsold_tokens_burnt (:314-315), option_mint minted_amount/check_token_name (:357-358, :413-414)
- value algebra unexposed: nft_in_deposit (:184), deposit/ADA-taken rules (:196-212), payment flux (:215-217), fee_paid fold (:238-249), without_min_ada/has_nft/deposit_sufficient (:399-411)
- continuing-output discovery and whole-datum equality unexpressible: find_deposit (:71-76, :169, :385), same_datum (:187-194), check_deposit_datum (:389-396)
- reference inputs unexposed: whole fee branch (:225-253) with OptionFeeConfigDatum (types.ak:72-82)
- no upper-bound validity relation: Execute upper arm (:174-176), CancelEarly before_cutoff (:305)
- sha2_256/byte-concat token-name derivation (:45-47) has no construct; NFT/option asset-class derivations (:152-156, :371-378) gapped
- output payment_credential read and script-address construction unexposed: funds_to_seller (:279-288), validator_address (:364-369)
- fee_due multiplication/division over computed flux (:236-237) beyond ground comparisons unattested
- parameters nft_policy_id/fee_config_nft/spend_hash recorded, not relocated/instantiated; no hex literals fabricated (CLG-10/CLG-19.3)
- constants option_min_ada=3_000_000 (:30) and ADA sentinels (:33-35) feed only gapped checks; recorded in header, no dead facts
- dead source helper has_required_sigs (:101-119) not translated: no policy leg in the pinned file
- redeemer dispatch rides pre-lock tx_redeemer_constr - pending-route (A6)
- datum module option_datum_v1 stand-in unresolvable at base commit (A6)
- LD-D3 directive forms authority-sanctioned supplemental, not fixture-attested (CLG-12)
- whole artifact accepted-pending-route per A6; lane ran no builds/parsers/compilers - controller verifies route
- net acceptance: weaker than source on all three option_spend legs; strictly stronger on option_mint

Lane uncertainties for the reviewer: 1. OptionRedeemer Constr indices 0/1/2 assume Aiken declaration order (types.ak:58-65; CU-056/CU-089 convention) - the pinned file does not print indices. 2. tx_validity_start/2 behavior when the tx has no finite lower bound is unpinned by the locked fixture; the source helper yields False for non-finite (:55-60), and the clauses assume the relation fails (fail-closed) - if it instead succeeds unbounded, Execute/Retrieve would be weaker than stated. 3. seller_key typed pkh in the option_datum_v1 stand-in per CU-041/CU-017; module unresolvable at base commit. 4. is_ada (:336-338) is defined after use (Aiken hoisting); treated as ordinary helper. 5. has_required_sigs (:101-119) is dead in the pinned file; treated as out-of-policy scaffolding, disclosed.

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #3: - find_fee_config NFT-membership keying (option.ak 79-98) replaced by address-keyed WS-FEE-REF-HASH read-reference-input-datum-field-* probe: a reference input at that address WITHOUT the fee NFT is read where the source fails (fail-open corner; fee arithmetic exact)
- pascard #7: - Execute fee_ok leg (option.ak:224-253) dropped: reference-input scan, Option lookup, fee division, output fold — PAS-15(6)/(8)/(11); fee_config_nft parameter consequently unconsumed.
- pascard #16: - Trace/error strings dropped ('expected exactly one deposit output' option.ak:74, 'fee config not in reference inputs' :231): a failed require aborts silently, no reject channel (PAS-07).
- adabasic #3: - Execute: token-burn, NFT-continuity, unchanged-datum, deposit/ADA-cap, price-payment, and fee legs inexpressible (tx output/value/mint/reference-input access, iteration, arithmetic, redeemer payload; ABA-08/13/20)
- karda #6: - Ledger traversal/inspection views unattested (KRD-15(5)): find_deposit (:71-76), own/deposit value reads, same_datum (:187-194), reference-input fee lookup (:79-98, :230), fee-address output fold (:238-249), VerificationKey credential check (:279-288), script-address construction (:364-369) unstatable
- cardalog #6: - reference inputs unexposed: whole fee branch (:225-253) with OptionFeeConfigDatum (types.ak:72-82)

Per-language terminal state of the class in this unit (ship-or-record,
WO-R4C-RI; the class = presence/count/fold over the reference-input set):

- cabol — census form LANDED this wave: presence/count
  `count-tx-reference-inputs` / `count-tx-reference-inputs-at-script`
  join the existing fold (`sum-reference-input-value-of-asset`), reads
  (`read-reference-input-datum-field-{int,bytes,data}`) and the
  token-keyed `SELECT ... REFERENCE-INPUT ... CONTAINING ASSET`
  selection (CBL-44 proposal; value-level tests in
  test/test_call_cps.ml). This artifact keeps its recorded posture and
  its bytes; the reference-input census legs of the bullets above are
  surface-expressible as of this landing, and every other named
  co-blocker stands as recorded.
- karda — census form LANDED this wave: the `reference_inputs`
  checked-view domain (KRD-31 proposal) —
  ``tx[`reference_inputs;`count_at(party)]``,
  ``tx[`reference_inputs;`lovelace_at(party)]``,
  ``tx[`reference_inputs;`asset_at(party;cs;tn)]``, and the party-less
  fold ``tx[`reference_inputs;`asset(cs;tn)]`` (read, never spent).
  Reference-input DATUM reads stay recorded (the datum views are
  outputs-only; unblocking: the datum-view extension over the
  reference side). This artifact keeps its recorded posture and its
  bytes; other named co-blockers stand as recorded.
- pascard — RECORDED: the missing form is a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`); the teaching fixture hard-codes
  the reference-input side empty (field 1 of
  `Sc_fixture.data_txinfo_stub`, src/kernel/sc_fixture.ml) and the
  shared kernel builder is outside a lane's ACL, so the form cannot be
  value-verified this wave. Unblocking: the fixture parameter
  (substrate item) plus the predicate-family extension.
- adabasic — RECORDED: ABA-08 pins context access to
  `Ctx.Signers`/`Ctx.ValidityStart`; the missing form is an ABA-25-family
  REQUIRE predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); the same shared
  Sc_fixture unblocking as pascard applies.
- cardalog — RECORDED: the missing form is the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.

## r31 (lane 94 r31, B5)
- Class: RECORDED-GAP (E3102 at :169 stands), rows=0.
- Re-verified on the locked compiler (agent verify_CU-132.py): check passes, compile refuses dflt/-O1; sha2_256 token-name derivation + reference-input fee config + cross-multiplication gate all three legs, so no artifact (legs would over-accept).

## r34 battery appendix (lane 90 r31, recorded gap)

- Value battery r34-batteries/CU-132-cardano-options-catalyst-milestone.prefail.log run against the pre-gap in-repo form: CLAIM-NOT-VERIFIED at default and -O1 (the gap proof; the pre-gap form rejected every spend (0b), including the seller-signed Retrieve the source accepts).
- Converted form refuses: r34 battery r34-batteries/CU-132-cardano-options-catalyst-milestone.log (expect_compiles false, refusal KARD-E2905 unknown function `OptionRetrieveChecks`) CLAIM-VERIFIED; no artifact ships at check/compile default/-O1.
- Missing surface: mint/output/reference-input/upper-bound traversal (NFT burn, seller payout, fee config).
