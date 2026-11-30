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
- Lane l88 r27 (batch E1, verified centrally):
- RECORDED GAP: Fail-open (execute/cancelEarly arms accept on lower-bound/signature alone); located refusal, no artifact ships
- Execute honest guard ExecuteBurnsOptionTokensAndPaysPrice: option-token burn and NFT retention (option.ak:179-184), price payment via payment_sufficient (option.ak:214-222); no burn/payment-amount spelling on this entry. [CAP:MINT] [CAP:VALUE-SUM]
- Retrieve honest guard RetrieveBurnsNftAndPaysSeller: NFT burn, seller signature, lower bound 6000 at/after end 5000, payment to seller key (option.ak:270-288); no NFT-burn spelling. [CAP:MINT] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- CancelEarly honest guard CancelEarlyBurnsDepositBeforeCutoff: deposit/NFT burns before the cutoff (option.ak:314-318); no burn spelling.
- Battery refs: CU-132.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-132.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Dual-validator source rendered as one subject: option_mint (option.ak:351-429, minting) is a disclosed dropped subject (I-6/PAS-01 single file; hub logic: option_mint takes spend's hash, option.ak:349-351) — its full mint/burn policy is unrendered; purpose preserved in header only.
- Upper-bound validity over per-instance literals ships as EndsBefore (CU-136 precedent); the valid_until_at_most legs target datum-driven cutoffs, so Execute ub<=end. valid_until_at_most (option.ak:63-68,172-177). before_cutoff valid_until_at_most cancel_cutoff (option.ak:304-305, PAS-15(11)). CancelEarly cutoff stays unrendered (session grep census of all 12 FC examples + all accepted corpus artifacts: only StartsAfter/StartsAtOrAfter instantiated for datum-keyed fences) — NEW capability gap.
- CancelEarly before_cutoff additionally needs the opd_cancel_cutoff - 1 arithmetic (option.ak:304-305) — PAS-15(11), doubly inexpressible. [CAP:ARITH]
- Execute burn-quantity leg (option.ak:179-181) dropped: mint reads [CAP:MINT] with ==/-amount negation [CAP:ARITH] (PAS-11/PAS-15(12)/(11)); Execute redeemer payload amount: Int binds via constr (CU-022 precedent) with the amount use needing mint reads — constructor kept bare, Constr 0 position preserved (PAS-18).
- Execute NFT-in-continuing-output, unchanged-datum, deposit/ADA accounting legs (option.ak:183-212) dropped: output scans PAS-15(6), Value ops PAS-15(12), other-output datum decode PAS-15(8)/(3).
- Execute payment_sufficient cross-multiplication (option.ak:214-222) dropped: PAS-15(11) arithmetic.
- Execute fee_ok leg (option.ak:224-253) dropped: reference-input scan, Option lookup, fee division, output fold — PAS-15(6)/(8)/(11); fee_config_nft parameter consequently unconsumed.
- Retrieve funds_to_seller (option.ak:278-288) dropped: output scan + payment-credential read (PAS-15(6)/(10)); ValuePaidToAtLeast deliberately NOT substituted (source pins no amount — CU-104 don't-fabricate precedent).
- Retrieve/CancelEarly nft_burnt and CancelEarly unsold_tokens_burnt incl. min-ADA/lovelace branch (option.ak:270-271,307-318) dropped: mint reads (PAS-11/PAS-15(12)), value arithmetic (PAS-15(11)).
- Datum ABI: 9-field OptionDatum flattens to 4 surface-typed fields (PAS-15(10) blocks ref/token/deposit/payment/price); acceptance relation stated on the re-spelled ABI — source-shaped 9-field datums fail the decode (CU-048 wording).
- Field rename end -> endAt (end is a keyword on this Pascal-shaped surface) — recorded deviation; cancelCutoff declared unread (CU-041 unread-field convention); seller_key ByteArray coarsened to PaymentKeyHash (CU-041/CU-048 nominal mapping).
- Validator parameters nft_policy_id, fee_config_nft (spend) recorded unconsumed, not relocated/instantiated (every consuming leg is a dropped leg; no policy-id literal fabricated — CU-048/CU-104 precedent; the PAS-21(3) 56-zero placeholder is the wrong shape for a 64-hex policy id).
- option_min_ada = 3_000_000 and ADA sentinels ada_policy_id/ada_asset_name recorded in header, not declared (readers are dropped legs; ByteArray has no surface form).
- has_required_sigs (option.ak:100-119). Dead code in the source (never called; fee-config signatories unchecked on this path) — recorded, not translated; no policy impact.
- expected_token_name sha2_256(output_index_byte || tx_id) (option.ak:41-47) untranslated: hash over an OutputReference feeding asset-class identity, not a redeemer payload — PAS-13 bounds Redeemer.Sha256 to payload checks; its consumers are dropped legs.
- Trace/error strings dropped: a failed require aborts silently, no reject channel (PAS-07).
- Fail line 'expected exactly one deposit output' (option.ak:74). The sibling 'fee config not in reference inputs' (:231) aborts the same way.
- Net acceptance relation vs source option_spend, on the artifact's re-spelled ABI: strictly weaker on every branch — Execute keeps lb>=start only; Retrieve drops nft_burnt and funds_to_seller; CancelEarly keeps SignedBy only; no compensating strengthening exists (PAS-19 record).
- Time fences pinned by the source's own helpers: valid_from_at_least is literal Finite(lb) -> lb >= t (option.ak:55-60) -> inclusive StartsAtOrAfter (PAS-16), not vodka's strict valid_after; the types.ak:62 'after end has passed' comment was not followed over the code.

Lane uncertainties for the reviewer: Parse gate NOT run: the ask forbids running parsers/builds (controller verifies via `dune exec pascard -- parse`); shell-2 and body forms mirror accepted CU-048/CU-041/CU-055 artifacts, but parseability is unverified by me. StartsAtOrAfter's behavior for a non-finite validity lower bound is unspecified in the registers. The source _ -> False arm (option.ak:58-59). Covers non-finite bounds, so the mapping is asserted for finite bounds. The helper yields False there for non-finite bounds. Field naming: camelCase per PAS-16-cited CU-041 (lockUntil); CU-048 kept source snake_case (requested_lovelace) — a reviewer could prefer source spelling; end->endAt is forced by the keyword collision. Row-subject choice (spend rendered, mint dropped) needs controller cross-language reconciliation; sibling CU-132 lanes may have rendered both validators. Sibling types.ak cited for ABI facts only, not part of the pinned source-path.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: StartsAtOrAfter(start), SignedBy(sellerKey), StartsAtOrAfter(endAt); 3-arm constr dispatch. Verdict battery pairs-3.json CU-132 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.
## adabasic

- option_mint (MINTING, option.ak:351-429) has no locked boundary — carried by header unrendered, never re-headed as spending (ABA-20)
- All three spend arms fail closed: net acceptance relation is strictly stronger — artifact accepts nothing, source accepts passing Execute/Retrieve/CancelEarly
- Execute: token-burn, NFT-continuity, unchanged-datum, deposit/ADA-cap, price-payment, and fee legs inexpressible (tx output/value/mint/reference-input access, iteration, arithmetic, redeemer payload; ABA-08/13/20)
- Execute validity window: only the lower-bound half spelled; upper-bound half (valid_until_at_most, :63-68, :177) has no surface spelling (ABA-20 full-interval gap)
- Retrieve: NFT-burn and seller-payout legs inexpressible (exact-burn and payout addressing exceed own-policy at-least inspection, ABA-20-minting-own.abas, and output/address access).
- CancelEarly: remaining-token burn and NFT burn inexpressible (exact-burn mint access, min-ADA arithmetic); the cutoff upper-bound fence spells (ABA-21-validity-end-fence.abas) but cannot stand alone without the burn co-legs.
- sha2_256 token-name/NFT-class derivation (:45-47, :152-156) exceeds the sha2 shape that spells (probe ABA-20-sha2-ok.abas): the derivations need hashing-then-slicing the surface cannot feed
- Validator parameters nft_policy_id/fee_config_nft/spend_hash are not rendered: PARAMETER declarations exist in the legacy shell (probe ABA-13-foreach-ok.abas declares PARAMETERs) but cannot be consumed in a SPENDING CONTEXT body (probe ABA-20-param-select.abas); datum relocation would change the trust model and Integer/key CONSTs spell as values (probes ABA-16-const-int.abas, ABA-16-const-key.abas) but no const literal is invented for the pins (FAM-2) — recorded gap
- ADA sentinel empty-bytestring comparison spells (probe ABA-16-empty-sentinel.abas) and the option_min_ada Integer CONST spells (probe ABA-16-const-int.abas); the literals are unrepresented because no consuming leg renders them
- OptionFeeConfigDatum has no USES schema; in-file TYPEs cannot feed a DIM (probes ABA-03-flat-record.abas, ABA-03-nested-datum.abas) while in-file TYPEs spell for WITH DATUM AS and MATCH WHEN AS (probes ABA-20-infile-type.abas, ABA-20-sha2-ok.abas)
- Source's has_required_sigs (:101-119) is dead in the file — fee-config signatories unchecked on its own path; noted, not replicated
- Execute redeemer payload amount unbindable; bare CASE selection only (ABA-20 row 2)
- Datum field spelling: source `end` -> EndBy (bare PascalCase `End` is the case-insensitive END keyword, ABA-18, and cannot carry a field access) — R1 A1 rename, spelling only, no policy change

Lane uncertainties for the reviewer: 1-ms open-bound slack inherited from the pinned LD-A3 effective-bound spelling (Ctx.ValidityStart open -> t+1) vs the source's raw lb >= t (option.ak:57); inert for ledger-emitted closed bounds, analog of the CU-117 review N-5 note. The units.jsonl CC-0132 reason claims the Execute/Retrieve/CancelEarly logic 'expressible' — true for other surfaces, not for locked adabasic; my per-language disclosure governs. OptionDatumV1 schema resolves to nothing at base (accepted stand-in convention; controller provisions at verification). Source line refs spot-checked against my full read, not machine-verified; parse gate not run (forbidden to lanes; controller verifies).

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-132-cardano-options-catalyst-milestone.abas:135:26 (ledger diagnostic; r29 B4 record).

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
