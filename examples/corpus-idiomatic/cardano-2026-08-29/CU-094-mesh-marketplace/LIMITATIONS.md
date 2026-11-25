# LIMITATIONS — CU-094-mesh-marketplace

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Buy arm fails closed: all three source checks (exactly-one script input marketplace.ak:33-39; seller proceeds >= price + spent-UTxO lovelace :41-45; owner fee >= price*fee_bp/10000 :46-50) are inexpressible (no tx input/output/value inspection, iteration, or arithmetic on the locked surface); strictly stronger on Buy.
- Close arm fails closed: source resolves the payment key from the Address-typed seller (address_pub_key :54) then key_signed (:55); the surface has no address-to-key resolution and Ctx.Signers is LIST OF PaymentKeyHash, so the membership leg cannot be spelled without an invented coercion; strictly stronger on Close.
- Validator parameters owner (Address) and fee_percentage_basis_point (Int) are not relocated into the datum (only consumers are the inexpressible Buy legs; datum fields would be dead payload, CU-031 precedent, ABA-24(3)); the script-hash-time pinning trust model is not representable on this surface.
- Whole-policy fail-closed posture (ABA-22 rung b; CU-011/CU-017 precedent): the artifact accepts nothing; net relation strictly stronger than the source.
- USES MarketplaceDatumV1 is a campaign datum-module stand-in (no schema products resolve at base 2c2700dcc); its shape mirrors the source datum, not a repo schema.
- CASE ELSE REJECT "unsupported redeemer" added for explicit totality; unreachable in the source (two-variant match is total), so no acceptance change.
- Datum fields Policy/TokenName appear in the schema but are read by no statement; faithful to the source, which never reads them on-chain.
- Parse route not executed (work order forbids running parsers); accepted-pending-route verification is controller-owned.

Lane uncertainties for the reviewer: Source sha256 re-verified this session (shasum -a 256; matched b710742b...bba2a8). Net acceptance relation (stated in the artifact header per ABA-22): strictly stronger; the artifact accepts nothing, the source accepts well-formed Buys and seller-signed Closes; the typed DIM mirrors the source's own expect Some(datum), so datum presence adds no tightening. Parameter non-relocation follows CU-031's wallet_script_hash precedent; if the controller prefers the ABA-24(3) relocation default even for unread fields, MarketplaceDatumV1 would gain Owner/FeePercentageBasisPoint; flagged for sibling-language reconciliation (no other CU-094 language artifacts existed on disk when written). Parse route NOT run: the work order forbids running parsers/compilers; verification is controller-owned (locked-surface artifacts verify accepted-pending-route per checklist A5/A6 at this base anyway). Reviewer left queued per ABA-24(1); lane id follows the ask (w2-cu-0094-adabasic).

## cabol

- Buy leg fails closed: REJECT BECAUSE "BUY PAYMENT VERIFICATION NOT EXPRESSIBLE" - the exactly-one-script-input count (inputs_at), proceeds check (get_all_value_to/value_geq of price + lovelace_of(own value)) and fee check (price * fee_percentage_basis_point / 10000 to owner) need opaque input/output list traversal, value introspection, whole-address equality and runtime list counts, all CBL-25 gaps; net acceptance relation: strictly stronger than the source (banner states the sentence).
- find_input own-input existence check not expressed: ledger-tautological for a valid Spend context, so no on-chain acceptance delta.
- Validator parameters owner (Address) and fee_percentage_basis_point (Int) not declared anywhere (CBL-30(3) deviation): datum relocation would add fields the Phase-8 arity law rejects and change the trust model; a placeholder would have no expressible consumer since both feed only the gapped fee leg.
- Deep-typed SELLER accepts only VerificationKey payment credentials: script-credential-seller listings reject at LINKAGE decode on both legs; source rejects them on Close (address_pub_key expect) but tolerates them on the Buy path - disclosed strengthening, part of the strictly-stronger net relation.
- Datum policy/tokenName left opaque USAGE DATA (variable-length ByteArray, unused by policy) rather than a fixed-width PIC pin, which would have strengthened the decode beyond the source types.
- Parser/compile not run (ask forbids); per the style guide's A6 caveat the locked forms are expected to be rejected by the pre-lock route - artifact is offered as accepted-pending-route; all static checks (token order, 16-position TX-INFO, column discipline <=72, distinct REJECT literals, no tabs/foreign syntax) were run here and passed.

Lane uncertainties for the reviewer: Two spellings are grammatical on the locked surface but unexercised by LOCK and the accepted sibling set: (1) the deep-typed seller Address (TAG nesting to a level-06 PAYMENT-KEY-HASH leaf, extending LOCK's SPENDING-REF mechanism by one constr level) and (2) the three-link qualified reference `SELLER-PKH OF SELLER OF MARKETPLACE-DATUM` (GRAMMAR:191 `{ OF <identifier> }` allows chains; LOCK/CU-047 only refer to direct children). The controller's parse verdict on these two forms is the main open risk; if rejected, the fallback is the CU-017 reject-all shape (opaque SELLER, Close gapped). Second-order: deep typing makes script-payment-credential-seller datums reject at decode even on the Buy path, where source Buy tolerates them - a disclosed strengthening. Parameters owner/fee_percentage_basis_point are undeclared (CBL-30(3) deviation, reasoned in the banner); reviewer may prefer the VALUE SPACES placeholder form.

## cardalog

- Buy-leg exactly-one-input-from-script check (inputs_at matches [_], ak:35-39) has no locked-surface relation — recorded capability gap (CLG-15); Buy accepts without it.
- Buy-leg seller-proceeds check (get_all_value_to |> value_geq(from_lovelace(price + lovelace_of(own value))), ak:41-45) has no locked output-sum relation or aggregate — recorded gap; Buy accepts without it.
- Buy-leg owner-fee check (price * fee_percentage_basis_point / 10000, ak:46-50) has no locked arithmetic relation — recorded gap; Buy accepts without it.
- Net acceptance relation (CLG-17): weaker than the source on the Buy leg — a Buy-tag spend over any present well-formed datum is accepted with none of the source's payment guarantees; equal on Close.
- Validator parameters owner: Address and fee_percentage_basis_point: Int have no locked construct and feed only gapped checks — no cardalog call site (CU-019 marker-policy precedent); datum relocation would change the trust model and no literal is fabricated.
- Datum seller Address typed as payment key hash (address_pub_key expect-Some reduction, CU-017 precedent) fail-closes Buy legs whose datum seller is not a plain pubkey address, which the source checks only on the Close path (ak:54) — a recorded fail-closed tightening.
- Redeemer tag dispatch over tx_redeemer_constr and the datum schema module are pending-route on the locked surface (CLG-15, A6); artifact not compiler-verified per lane law (prohibited; controller verifies).

Lane uncertainties for the reviewer: Datum module named marketplace_datum_v1 / constructor marketplace_datum/4 follows the sibling convention (escrow_datum_v1, auction_datum_v1, vesting_params_v1); the actual schema module is a product-owned library not resolvable at the base commit (A6). Header date (2026-09-24) and lane id (w2-cu-0094-cardalog) taken verbatim from the ask, overriding the CLG-19.2 wave- prefix convention. reviewer token left 'queued' per A11/A12; the controller fills it after senior review — never self-accepted. No compiler/parser run: the ask prohibits builds/parsers for this lane; the controller owns verification. Under the style guide's HARNESS.md baseline (2026-09-22) the tag-dispatch and datum-module locked forms are expected to be accepted-pending-route, not route-verified.

## karda

- Redeemer dispatch Buy/Close has no locked-surface form (KRD-15(4),(6)); the Close signer guard applies to every spend, Buy included.
- Buy legs dropped as inexpressible (KRD-15(5)): exactly-one-script-input check (ak:33-39), seller proceeds >= price + spent-output lovelace (ak:41-45), owner fee >= price*fee_percentage_basis_point/10000 (ak:46-50) — no sanctioned TxInfo inputs/outputs/value views.
- Net acceptance relation: neither weaker nor stronger — rejects unsigned correctly paying buys the source accepts; admits seller-signed unpaid spends under any redeemer.
- Validator parameters owner and fee_percentage_basis_point relocated into the datum record (KRD-19(3)) — instance/trust-model change; fee configuration moves to output-datum configuration.
- Datum field seller narrowed Address -> PubKeyHash; script-payment-seller listings are unrepresentable as datums (source Close already fails them via the address_pub_key expect, ak:54).
- Datum fields price/policy/tokenName/owner use unattested locked spellings (bare integer, byte-array) owned by the module record per the CU-011/CU-019/CU-144 convention; datum ABI fidelity rests on that module record.
- In-policy legs read only datum`seller; owner, fee_percentage_basis_point, price, policy, tokenName are declared for datum-shape fidelity and are unread by policy.
- vodka_* helpers absent from snapshot; their semantics are inferred from call sites, not their source.
- No time/validity-range leg exists in the source; none rendered (KRD-16 n/a).
- Syntax route not run (lane law: no parsers/builds; controller verifies) — accepted-pending-route per style-guide Verification note; base-commit karda route rejects the locked fixture.

Lane uncertainties for the reviewer: vodka_* helper bodies (address_pub_key, key_signed, inputs_at, get_all_value_to, value_geq, from_lovelace, lovelace_of) are outside the corpus snapshot; semantics inferred from names and call sites — W2-selection.md:76 flags this as gap-recorded at work-order time. Aiken fee rounding (price*bp/10000 integer division) is moot since the fee leg is dropped. No CU-094 sibling artifacts exist in any other language yet (find over examples/corpus-idiomatic returned none), so cross-language reconciliation of the seller narrowing and parameter relocation is pending (KRD-18). Syntax check not run — the ask forbids parsers/builds; per the style guide's Verification note the base-commit route rejects the locked surface, so the artifact stands accepted-pending-route (A6) for the controller's wave gate.

## pascard
- Lane l88 r27 (batch C6, verified centrally):
- RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. fail-open Buy arm: the corpus Buy drops the one-script-input condition, the proceeds step-up over the spent input's Lovelace, and the owner fee leg (marketplace.ak:35-50) -- a fee-less double-spend Buy the source rejects is accepted; the unit refuses instead of shipping the divergent corpus form.
- exactly-one-script-input condition (inputs_at == [_], :35-39) inexpressible -- no input enumeration or counting (PAS-15(6)) [CAP:INPUT-ENUM].
- proceeds step-up over the spent script input's Lovelace (:41-45) inexpressible -- no own-input value access (PAS-15(8) FindOutput family) [CAP:VALUE-SUM].
- owner fee leg (value to owner >= price * fee_bp / 10000, :46-50) inexpressible -- needs integer * and / (PAS-15(11)) plus the owner parameter, which ships as a typed script parameter (CU-148/PAS-26) but is not instantiated here (CU-029 non-instantiation precedent); no fee literal fabricated.
- datum policy/tokenName ByteArray fields dropped -- the source validator never reads them (zero behavioral impact); seller/owner Address retyped PaymentKeyHash (Close already restricted to pubkey sellers via address_pub_key).
- Honest guard: require(MarketplaceBuyFullyPaid(ctx.TxInfo, D.seller, D.price)) in the Buy arm spells the source's full Buy proceeds-plus-fee check (:35-50); no key is fabricated.
- faithful Close arm (SignedBy seller for key_signed, :53-56) kept byte-identical -- the refusal trips only on the Buy arm gate.
- parse stays exit 0 (route-sweep compatibility); no artifact is written by check or compile.
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- Buy proceeds floor weakened to Datum.price: no own-input value access on this surface (find_input own-input lookup, PAS-15(8) FindOutput family; Lovelace extraction); source demands price + spent-input Lovelace. [CAP:INPUT-ENUM] [CAP:VALUE-SUM]
- Buy exactly-one-script-input condition (inputs_at(tx.inputs, own_address) == [_], marketplace.ak:35-39) dropped: no input enumeration or counting (PAS-15(6)). [CAP:INPUT-ENUM]
- Buy owner-fee leg (value to owner >= price * fee_bp / 10000, marketplace.ak:46-50) dropped — fail-open on fee: requires integer * and / (PAS-15(11)) plus the owner parameter; net Buy acceptance strictly weaker than source (stated in header per PAS-19).
- Validator parameters owner: Address and fee_percentage_basis_point: Int have no script-parameter form (CU-029 precedent); recorded in header, not instantiated — no key hash or fee literal fabricated (CU-047 precedent); datum relocation of owner was rejected because it would hand the seller control of the fee destination.
- Datum fields policy and tokenName (ByteArray) dropped: ByteArray field types stay unevidenced (PAS-04) and the source validator never reads them — zero behavioral impact; datum ABI narrowed 4 -> 2 fields with seller/price positions preserved.
- seller/owner retyped Address -> PaymentKeyHash: stake/script-address sellers unexpressible; source expect Some(address_pub_key) already restricted Close to pubkey-address sellers, which the field typing makes structural.
- Close leg matches the source exactly on expressible datums; header states the net relation (Close exact, Buy strictly weaker) per PAS-19.
- Source has no validity-interval constraint; none added.
- Parse gate not run by this lane (forbidden); controller owns verification.

Lane uncertainties for the reviewer: Parse gate NOT run: the ask forbids parsers/builds for this lane, so `dune exec pascard -- parse` verification is controller-owned; as a route-register shell-1 artifact it is expected to parse (style-guide parse-gate note) but that is unverified here. The header claims only missing-datum rejection at the implicit binding; behavior on a source-shaped datum carrying the dropped trailing policy/tokenName fields is unexercised on this surface. ValuePaidToAtLeast-as-aggregate mirrors the FC05/CU-005 precedent mapping of get_all_value_to; no semantic-equivalence proof is claimed (non-goal). Source sha256 verified this session via `shasum -a 256` (matched b710742b…b2a8); base-commit, dates, and lane id are from the ask.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(seller); 2-arm constr dispatch. Verdict battery pairs-4.json CU-094 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.
