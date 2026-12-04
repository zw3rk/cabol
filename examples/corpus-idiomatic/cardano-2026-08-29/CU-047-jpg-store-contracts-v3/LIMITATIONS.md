# LIMITATIONS — CU-047-jpg-store-contracts-v3

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Buy redeemer leg fails closed: REJECT "buy cannot be verified" — every check it owes is inexpressible on the locked surface (probe ABA-08-ctx-outputs.abas); net relation strictly stronger than source on Buy (source accepts correctly-paying buys, artifact rejects all).
- blake2b_256(serialise_data(out_ref)) inline datum-tag construction: no blake2b_256-predicate spelling on the locked surface (SHA2_256_EQ spells, probe ABA-20-sha2-ok.abas; blake2b_256 has none, gap).
- find_payout_outputs offset-drop and its skip-10 budget heuristic: no general iteration on the locked surface (bounded sanctioned-body scans spell, probe ABA-13-foreach-ok.abas; general loop bodies refused, probe ABA-13-foreach.abas).
- Per-payout output checks (datum order, address equality, first-output inline datum tag, NoDatum on the rest, ada-only single-asset value, quantity >= amount, amount > 0): no per-output address/value decomposition or exact pins (asset predicates INPUTS_/OUTPUTS_PAY_ASSET_AT_LEAST(policy, name, min)
spell, probe ABA-20-value-predicate.abas, but not these pins;
ABA-08/gap table).
- Hardcoded marketplace address (payment ScriptCredential 84cc25ea.., inline stake ScriptCredential 2c967f4b..): no script-credential address literal spelling (key-hash CONSTs spell per probe ABA-20-keyhash-eq.abas, but these are script hashes;
ABA-16/FAM-2 open decision) — recorded, not spelled.
- Authorizer key hashes (15df89fe.., 53391eba..) and the can_have_discount OR-membership discount branch: no key-hash literals (CONSTs spell, probe ABA-20-keyhash-eq.abas) and no
boolean AND/OR combinations over readable operands (AND/OR spell, probe
ABA-20-or-and.abas, but the fee legs stay unreadable); branch dropped, and with it the non-discount fee path.
- Marketplace fee approximation payouts_sum*50/49/50 and the quantity >= fee check: Int arithmetic spells (probes
ABA-20-let-arith.abas, ABA-20-int-mod.abas) but the fee pins over decomposed
outputs do not (unsanctioned construct, ABA-20).
- Redeemer payload payout_outputs_offset: record fields bind only under MATCH Ctx.REDEEMER WHEN AS (probe ABA-20-sha2-ok.abas reads preimage that way), which this SPENDING CONTEXT + SELECT CASE arm cannot use — no redeemer-field access beyond bare SELECT CASE here (the scalar key view spells per probe ABA-08-redeemer-key-view.abas, record-field reads do not); moot under the fail-closed Buy arm.
- CASE ELSE REJECT "unsupported redeemer" is a defensive totality arm; the source's two-variant match is total with no else arm — unreachable in the source.
- Datum type rendered as USES AskDatumV1 schema stub; List<Payout> (nested address+amount struct) not declarable in-file (gap); only Owner is read — the payouts list is never consulted because Buy rejects.
- Source expect Spend(out_ref) = purpose is covered by construction by SPENDING CONTEXT (purpose preserved: spending, never swapped).

Lane uncertainties for the reviewer: CASE arms kept in source order (Buy first), mirroring the Aiken match. Names (FamilyJpgStoreAsk / VALIDATOR Ask / AskDatumV1 / local Listing) follow ABA-17 and accepted siblings CU-007/CU-017/CU-041; a reviewer may rephrase. No validity-range or time-fence helper exists in this source, so ABA-21's pinned mappings are not exercised. Parse route NOT run: lane law forbids running parsers/builds; the artifact uses only fixture/authority-sanctioned forms, so a pre-lock-route rejection would be expected and handled as accepted-pending-route by the controller (A5/A6). The AskDatumV1 schema stub cannot express the nested List<Payout> datum (in-file TYPE declarations exist on this base, but no list-of-records spelling exists for the nested payouts); only Owner is load-bearing here.

- Check and compile (default and -O1) refuse with [ABAS-E2287] at CU-047-jpg-store-contracts-v3.abas:71:20 (ledger diagnostic; r29 B4 record).

## cabol

- Buy leg fails closed: find_payout_outputs/check_payouts/check_marketplace_payout and fee arithmetic sum*50/49/50 not restatable — no dynamic list-of-records spelling, no value-map introspection, no output-datum extraction, no whole-address equality (CBL-25); net acceptance relation strictly stronger than source (every source-accepted Buy rejected, WithdrawOrUpdate identical). — R5 waiver CAP-10: list-of-records needs a record type plus traversal, not a value probe; no CALL spelling can express it, so the gap carries an explicit structured waiver in B.CAP_WAIVERS (checker CR-013 + DEBT.md) instead of a probe program.
- Authorizer discount (any of 2 hardcoded PKHs among extra_signatories) unexpressible — dynamic-signatory membership beyond VALIDATE SIGNATURE is a CBL-25 gap and there is no boolean-valued signature test to OR two gates; authorizer keys documented in banner only.
- Redeemer payout_outputs_offset is dispatched on but has no expressible use (output slicing gap); field documented in banner/redeemer comment.
- Datum payouts list declared opaque USAGE DATA — no list-of-records traversal spelling; Payout/Address/amount structure documented in banner only.
- datum_tag (blake2b_256 of serialise_data of the spending out-ref) not computed — grammar §6 catalogues BLAKE2B-256/SERIALISE-DATA but no construct reaches an output's datum field to compare against it.
- Non-spending script purposes reject at the TAG 1 boundary decode (LD-C3 one purpose per LINKAGE); matches the source's `expect Spend` but the source text expresses it as a runtime expect, not a boundary shape.
- No parse or compile verification was run (forbidden by the work order); the controller owns the re-parse sweep.

Lane uncertainties for the reviewer: Parser/compile NOT run — lane law forbids it; conformance argued from LOCK/Phase 8/style guide, and locked forms (USAGE DATA TAG, OCCURS DYNAMIC, EVALUATE MATCHING, VALIDATE … USING) are expected to fail today's pre-lock route (style-guide A6) — controller should reproduce the diagnostic and mark accepted-pending-route. Empty bind `WHEN CONSTR 0 ()` follows accepted CU-005:119; if review prefers a named bind, `WS-BUY-OFFSET PIC S9(18) USAGE COMP-5` relocation is mechanical. Lane token written `w2-cu-0047-cabol` exactly as the ask specifies although CBL-30(2) prefers a `wave-` prefix — the ask wins. Provenance banner lines exceed col 72 (sha256/commit), matching accepted CU-005's banner. date token uses the ask's 2026-09-24, not today. Checks run: `shasum -a 256` on the source (match), grep/awk structural checks on the artifact (token order 1-12, col-7 stars, Area A cols, no tabs).

## cardalog

- Buy leg fail-closed (CLG-17(b)): buy_tag(0) fact kept, no clause selects it; net acceptance strictly stronger than source - WithdrawOrUpdate leg matches exactly, Buy always rejects, nothing accepted that the source rejects.
- Gap: double-satisfaction datum tag blake2b_256(serialise_data(out_ref)) as InlineDatum (ask.ak:45-50) - no hash/serialise relation on the locked surface (CLG-15; only pre-lock sha256_eq/2, a different shape).
- Gap: find_payout_outputs offset skip-10 list walk (utils.ak:23-44) - no list drop/tail relations or recursion; Buy redeemer payload payout_outputs_offset also unreadable (redeemer-pattern heads unattested, CLG-09/CLG-15).
- Gap: check_payouts pairwise in-order output<->payout verification (utils.ak:198-280) - address equality, first output datum == datum tag, rest NoDatum, single ADA-only asset, quantity >= amount_lovelace > 0 - no output/address/value/output-datum relations; pairwise correspondence beyond sum/3 (CLG-11/CLG-15).
- Deviation: authorizer membership (ask.ak:59-61, constants.ak:17-22, pkh 15df89fe62968415bac4de9d8576da39c34db4717f46332572aca3eb / 53391ebae9fa352a1108e2769df9baf0d3efcab0f49404bd6ac56bd4) is expressible in isolation but its branch body is not, so it is documented in comments, not enforced.
- Gap: marketplace fee arithmetic payouts_sum * 50 / 49 / 50 (ask.ak:76) - multiplication/division unattested on the locked surface (CLG-15).
- Gap: check_marketplace_payout (utils.ak:81-108) - hardcoded marketplace script-credential address (constants.ak:4-15: payment 84cc25ea4c29951d40b443b95bbc5676bc425470f96376d1984af9ab, inline stake 2c967f4bd28944b06462e13c5e3f5d5fa6e03f8567569438cd833e6d), datum-tag equality, ADA-only quantity >= fee - no address/output relations (CLG-15).
- Pending-route: tag dispatch over tx_redeemer_constr is pre-lock attested (FC05/FC06), not locked-fixture attested (CLG-08/CLG-09, CLG-15); the CLG-12 `predicate/argument/determinism` directive forms used for the new relations are authority-sanctioned supplemental forms, also not fixture-attested.
- Pending-route (A6): datum module ask_datum_v1 named per sibling convention (CU-017 escrow_datum_v1, CU-041 vesting_datum_v1) but schema modules are not resolvable products at the base commit; payouts carried as an opaque list position (no per-element payout schema attested).
- Non-policy source not translated: utils.ak test blocks and library helpers are off-chain scaffolding; only the on-chain policy of validators/ask.ak is rendered.
- Source has no validity-interval constraint; none added (CLG-16 not applicable - no time-fence helper in this unit).
- No parse/compile check run - prohibited by the work order (controller verifies); locked-surface artifact is accepted-pending-route per the style guide.

Lane uncertainties for the reviewer: Aiken constructor tags assumed declaration order (Buy=0, WithdrawOrUpdate=1), the convention of accepted CU-017/CU-005. Aiken's `datum: Datum` spend annotation read as requiring a present, shape-checked datum, hence the just(...) head; Nothing is head failure (CLG-03). Aiken's `when redeemer is` dispatch emulated via tag facts since redeemer-pattern heads are unattested (CLG-09/CLG-15) - moot for Buy, which has no clause. Judgment call: the authorizer-membership condition (ask.ak:59-61) is individually expressible, but no expressible conjunction is sufficient for Buy, so any succeeding Buy clause would be fail-open; CLG-17(b) fail-closed chosen and the two authorizer pkh constants recorded in comments only, avoiding dead assertions. Checks run this session: shasum -a 256 of the source (matches), header-token and excluded-syntax scans. No parse/compile run - prohibited by the work order; the controller verifies.

## karda

- Redeemer dispatch (Buy vs WithdrawOrUpdate, ask.ak:41-94) untranslated: the locked policy ABI is [tx;datum] with no redeemer argument and no in-policy constructor dispatch (KRD-15 item 4); the per-decision-path artifact idiom is unavailable under the one-file interlock I-6.
- Buy leg wholly untranslated: payout_outputs_offset (ask.ak:27), find_payout_outputs drop-N output selection (utils.ak:23-44), and check_payouts per-output matching — address equality, pure-ADA value, datum-tag/NoDatum envelope, quantity>=amount (utils.ak:198-280) — all need redeemer/output/value access absent from the locked surface (KRD-15 item 5); net effect is fail-closed on that leg (all non-owner-signed Buys reject).
- datum_tag = InlineDatum(blake2b_256(serialise_data(out_ref))) (ask.ak:46-50) untranslatable: no hash/serialise builtins are sanctioned on the locked surface, and the spending output reference is consumed by the combinator, not exposed to the policy.
- Fee-discount leg untranslated: constants.authorizers() are two hardcoded VerificationKeyHash literals (constants.ak:17-22); no sanctioned identity-literal spelling exists (KRD-12, KRD-15 item 1), so 'any authorizer signed' cannot be stated.
- Marketplace-fee approximation payouts_sum*50/49/50 (ask.ak:76) and check_marketplace_payout's hardcoded marketplace address comparison (utils.ak:81-108; constants.ak:4-15) untranslated: arithmetic over an uncomputable sum, no address checked view, no script-hash literals.
- Owner-signature guard applied unconditionally (no dispatch): preserves the WithdrawOrUpdate policy exactly (ask.ak:91-93) and strengthens the Buy leg with an owner veto the source lacks, while owner-signed unverified spends accept that the source rejects — net acceptance relation vs the source: neither weaker nor stronger (KRD-17).
- Datum payouts list is declared in the datum module but unread by the policy: no element-wise traversal of a list of records exists on this surface (List<Payout>).
- ListingDatumV1 datum module does not exist as a resolvable product at base commit; imported per the locked KRD-14 convention (as the fixture imports VestingDatumV1); creating it is library-layer work outside this one-file lane.
- Lib-level constants marketplace_pct=20 and min_payout=1000000 (constants.ak:24-26) are unused by ask.ak and intentionally not translated (no invented policy).
- Parse gate not run by this lane (L-4; the ask forbids builds/parsers/compilers); locked-surface forms are expected to be rejected by the pre-lock route (HARNESS.md baseline evidence) — A6 accepted-pending-route candidate for controller verification and wave integration re-parse.

Lane uncertainties for the reviewer: Posture: kept the single expressible guard (WithdrawOrUpdate owner signature, KRD-17 rung a, CU-005 pilot precedent) rather than reject-all/no-export; a reviewer may prefer reject-all since the marketplace-dominant Buy leg is wholly untranslated, and the unconditional guard gives the owner a liveness veto over Buys the source does not have. ListingDatumV1 is my coinage following the sibling convention (VestingDatumV1, AuctionDatumV1); the module does not resolve at base commit, so the controller owns its constrType record (payouts: list of {address, amount_lovelace}; owner: PubKeyHash) or re-pins the name. Parse gate not run by this lane (L-4; the ask forbids builds/parsers) — expect A6 accepted-pending-route per HARNESS.md baseline evidence (route rejects even the locked fixture).

## pascard
- Lane l88 r27 (batch C3, verified centrally):
- Corpus form is fail-open on Buy: the constr-0 arm is bare accept while the
  source Buy arm demands the payout-verification policy (find_payout_outputs
  slicing, per-payout address/datum/value checks, payout summation, the
  marketplace-fee approximation payouts_sum*50/49/50, authorizer-discount
  branch — ask.ak Buy arm with utils.ak check_payouts/check_marketplace_
  payout). A Buy naming no payout outputs is accepted here and rejected by
  the source — value-proven on source-shaped data at default and -O1
  (r27 battery CU-047.prefail: reject-buy-no-payouts).
- Honest guard: `require(JpgPayoutsVerified(ctx.TxInfo, ctx.Redeemer))`
  spelling the source's payout leg (outputs, offset payload, datum tag);
  output slicing, value operations, datum-tag hashing and the fee arithmetic
  sit below the expressive subset (PAS-15(6)/(11)/(12)), so it trips the
  located unknown-predicate refusal (PASC-EP-E008) and no artifact ships.
  The Cancel arm (owner signature) is kept as the expressible subset.
- Net acceptance: the proposed file compiles nothing (refusal); the corpus
  form is neither weaker nor stronger than the source (Buy strictly weaker,
  WithdrawOrUpdate fail-closed on source-shaped datums per the recorded
  wire-ABI position shift).

- Buy branch is bare accept (documented fail-open): the entire payout-verification policy (check_payouts, check_marketplace_payout) is below the expressive subset; Buy is strictly weaker than source on that leg (accepts anything the redeemer names)
- datum wire-ABI position shift (W2-r1 senior review F-1): dropping the leading field moves owner from source datum wire-field 1 to declared record field 0. Payouts List Payout (ask.ak:16). This route binds datum fields by 0-based declared position (src/pascard/canonical_v2.ml:919-928; compiled, the arm-1 signer applies headList directly to the datum constr's sndPair field list with no tailList, then unBData, site L80C5). Source Datum declares payouts and owner (ask.ak:13-20). Source-shaped datum Constr 0 [payouts, owner]: the read hits the payouts List and the unBData errors, so the WithdrawOrUpdate leg rejects every source-shaped datum, including owner-signed ones — fail-closed on that leg, not faithful [CAP:DATUM-LIST]
- net acceptance relation vs the source: neither weaker nor stronger — Buy accepts anything the redeemer names (strictly weaker on Buy); WithdrawOrUpdate rejects all source-shaped datums (fail-closed / strictly stronger on that leg against the source wire schema)
- datum_tag blake2b_256 over serialise_data of the spent output reference unexpressible: no arbitrary hash computation or output-reference access; sole evidenced hash form is the redeemer Sha256 predicate (PAS-13 DON'T names blake2b) [CAP:HASH-BLAKE] [CAP:INPUT-ENUM]
- find_payout_outputs redeemer-offset output-list slicing unexpressible: collection iteration/lists (PAS-15(6))
- per-payout output address match, output-datum equality, ADA-only single-asset unpacking and quantity>=amount checks unexpressible: manual output scans forbidden (PAS-12), Value operations missing (PAS-15(12)) [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN]; =/and/or ship but the compared outputs are unaddressable
- payout summation and recursion in check_payouts/check_payouts_aux unexpressible: arithmetic and function declarations/recursion (PAS-15(11), PAS-15(7))
- authorizer-signature discount branch dropped with the payout-amount legs (arithmetic missing [CAP:ARITH] (PAS-15(11))); or-disjunction and the if-expression ship, but keeping the branch while dropping the discounted amounts would change the policy — deliberately NOT approximated by an authorizer require
- marketplace fee approximation payouts_sum*50/49/50 unexpressible: arithmetic operators (PAS-15(11))
- marketplace script-address equality unexpressible: Address/ScriptCredential field types not evidenced (PAS-15(10)); ValuePaidToAtLeast's evidenced recipient form is a PaymentKeyHash datum field
- redeemer payload payout_outputs_offset: Int dropped (constructor payload binding forbidden, PAS-13); constructor kept bare in source order to preserve wire ABI (PAS-18)
- datum field payouts: List<Payout> dropped from AskDatum: no list or pair types (PAS-15(9)) and Payout.address is an Address, not an evidenced field type (PAS-15(10)); owner field kept in PaymentKeyHash [CAP:DATUM-LIST]
- source constants recorded in header but not instantiated: authorizer key hashes 15df89fe62968415bac4de9d8576da39c34db4717f46332572aca3eb and 53391ebae9fa352a1108e2769df9baf0d3efcab0f49404bd6ac56bd4, marketplace payment script hash 84cc25ea4c29951d40b443b95bbc5676bc425470f96376d1984af9ab, stake script hash 2c967f4bd28944b06462e13c5e3f5d5fa6e03f8567569438cd833e6d — no expressible policy use, none fabricated (PAS-21(3)); constants.ak marketplace_pct/min_payout are unused by this validator
- spending-purpose check 'expect Spend(out_ref) = purpose' rendered as the header purpose declaration/shell: the SpendingScript cast ships, with the out_ref equality against the purpose staying unrendered for lack of an input-reference accessor [CAP:INPUT-ENUM].
- the twelve Aiken test blocks in utils.ak and the e2e harness untranslated (no host-language code, A7)
- parse gate not executed by this lane (forbidden by the ask; controller-owned verification)

Lane uncertainties for the reviewer: Parse gate NOT run: the ask forbids running parsers/builds (controller verifies); the artifact uses only route-register shell-1 forms the style guide says are expected to parse, but this lane did not execute 'dune exec pascard -- parse' (the W2-r1 senior review independently reproduced the clean parse, exit 0, and determined a6_confirmed = true). Posture note for review: the Buy branch's bare accept follows the accepted CU-005 (Bid/Withdraw) and CU-023 precedents for wholly-inexpressible legs, but PAS-19(c) literally reserves bare accept for source legs that are 'no-op-ish', and the source Buy leg is a heavy check — fail-closed (PAS-19(b)) has no expressible guard to require, so bare accept with the net relation stated in the header is the honest rendering; the W2-r1 senior review (moonshot-kimi/k3) confirmed bare accept as the sanctioned rung here. Program name JpgStoreContractsV3 derived from the unit slug per PAS-14; the ask pinned no name.

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 2-arm constr dispatch. Verdict battery pairs-3.json CU-047 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 13 contexts.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=1/1 rejects=5/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-047-jpg-store-contracts-v3_battery.py.
- Disclosure: WithdrawOrUpdate faithful; Buy leg fail-closed (datum-tag needs blake2b); authorizer/discount path rejected on empty outputs.
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The Buy payout legs (payout_outputs_offset ask.ak:27, find_payout_outputs utils.ak:23-44, check_payouts utils.ak:198-280, datum-tag envelope ask.ak:45-50, marketplace fee ask.ak:76) are inexpressible on the locked surface (no redeemer view, no output/value traversal, no hash builtins, no identity literals), so the pre-gap form ACCEPTED owner-signed spends without verified payouts that the source REJECTS (value-proven: r34 battery CU-047-jpg-store-contracts-v3.prefail, CLAIM-NOT-VERIFIED, default and -O1, pinned pluc). The legs cannot be restored on the locked surface (KRD-15(4)/(5), KRD-12); converted to the located KARD-E2905 refusal (PayoutOutputsMatchDatum[tx;datum]), no artifact ships. Battery CU-047-jpg-store-contracts-v3.prefail value-proves the gap (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc) and battery CU-047-jpg-store-contracts-v3.json re-verifies the refusal (CLAIM-VERIFIED). The r31 PARTIAL classification (WithdrawOrUpdate subset) is superseded.
