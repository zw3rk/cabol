# LIMITATIONS — CU-106-opshin-example-micropayments

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Micropayments leg fails closed (REJECT "micropayments cannot be verified"): payment-list iteration (nonce monotonicity, amount>0), ed25519 signature checks, balance folding, and continuation-output state equality are all inexpressible on the locked surface. (probe ABA-13-foreach.abas)
- TearDown leg fails closed (REJECT "teardown cannot be verified"): either-party signer disjunction spells (probe ABA-20-or-and.abas) but per-recipient output lovelace summation with payout>=datum-balance asserts are inexpressible.
- Boolean OR unattested on locked surface (ABA-20): the either-signer check is unspellable; not approximated by two REQUIREs, which would silently change either to both.
- No crypto predicate on locked surface (only pre-lock SHA2_256_EQ, ABA-20): verify_ed25519_signature is a recorded capability gap.
- No transaction output/address/value/continuation-datum context projections sanctioned (ABA-08/ABA-20): continuation output, locked-value non-decrease, inline-datum requirement, and exact-state equality are recorded gaps.
- Net acceptance relation vs source: reject-all — strictly stronger; the validator accepts nothing while the source accepts well-signed teardowns and payment sequences.
- Datum decodes via USES PaymentChannelV1 but no field-level policy is expressible, so no datum field is referenced in code (mirrors accepted CU-017 shape).
- Source's implicit setup (line 64: send UTxO with correct datum/value to the channel address) is an off-chain funding step; nothing on-chain translates it.
- Deviation by omission only: source's nonce/amount/signature/balance policy and teardown payout policy are preserved verbatim in the artifact's arm comments; no amounts, hashes, or signers are altered (none are hard-coded in the source).

Lane uncertainties for the reviewer: Parse route NOT run — the ask forbids builds/parsers for this lane (controller verifies); per the style guide's verification protocol the artifact is accepted-pending-route (the campaign-base route rejects even the locked fixture, A5/A6). USES PaymentChannelV1 follows the campaign schema-convention (<SourceDatumName>V1, as accepted CU-112 VestingDatumV1 / CU-017 EscrowDatumV1); I did not consult any concrete schema registry. CASE labels Micropayments/TearDown mirror the source constructor names, following the CU-017 precedent for LD-A4's sanctioned SELECT CASE shape. Reject-all posture is ABA-22 rung (b); both legs' owed policy and the net relation (reject-all) are stated in the artifact comment block for the senior reviewer.

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-106-opshin-example-micropayments.abas:46:25 (ledger diagnostic; r29 B4 record).

## cabol

- Payment-batch traversal gap (CBL-25): List[union] has no length/iteration construct; per-payment strict-nonce (L115-117), amount>0 (L118-120), Alice/Bob dispatch (L122/130), balance updates (L128-129/136-137) and check_integrity's deep list check (L71) are not restated; the Micropayments arm fails closed (CBL-28(b)) and accepts nothing where the source conditionally accepts verified batches.
- ed25519 payload signature (L123-127/131-135) independently blocked: the signed message is decimal str(amount)+str(nonce) and this surface has no integer-to-decimal-string builder (append-string/encode-utf8 operate on String Data only).
- Continuation-datum equality (L167-173): only the two unchanged-key conjuncts are expressible; balance/nonce conjuncts depend on the untranslatable batch; an empty batch (source no-op accept when datum/value preserved) also rejects.
- Recorded strengthening: continuation-output census spelled == 1; the source takes the FIRST output at its address and tolerates multiples (L149-151).
- Value leg is lovelace-portion only (source compares every token of the spent UTxO's value, L152-157) and its input side sums all script inputs rather than isolating the spent channel UTxO — over-approximation, fail-closed direction.
- Key datum fields typed PIC X(28) PAYMENT-KEY-HASH: decode enforces exactly 28 bytes where the source carries arbitrary bytes; the source conflates the same field with a 32-byte ed25519 verification key in the batch path (L123/131) — datums with non-28-byte key bytes reject at decode where the source batch path might accept (source TearDown rejects there too).
- WS-OWN-HASH is the CBL-30(3) disclosed placeholder (TO_BE_FILLED_BY_COMPILER + VALUE SPACES, CU-040 spelling): if unresolved at deployment, Micropayments-arm probes read 0/fail and the arm rejects; TearDown is probe-free and unaffected. — R4-P2 (2026-10-13): this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Purpose enforcement is the TAG 1 boundary decode (LD-C3/CBL-04) rather than the source's in-policy isinstance assert (L73); non-Spending purposes reject at decode.
- Net acceptance relation (CBL-28): strictly stronger overall — the artifact's acceptance set is a strict subset of the source's (TearDown conjunct-equal modulo the 28-byte decode typing; Micropayments accepts nothing).

Lane uncertainties for the reviewer: The lane may not run parsers/builds, so grammar conformance was established by matching every form against committed, review-accepted artifacts (CU-040, CU-006, CU-112, CU-017, CU-041) and the Phase 8/LOCK authorities — not by executing `cabol parse`; the controller's re-parse sweep is the authoritative check. Two multi-line wraps are unexercised combinations of attested tokens: the OR-joined CONTAINS condition split across lines (OR mid-condition attested in CU-017, identifier/OF wraps in CU-006), and the multi-line EQUALS-BYTES argument list (CU-040 shape). CALL 'value-paid-to-pubkey' semantics (lovelace sum per pubkey for a (policy,name)) are taken from accepted CU-040 usage plus the compiler registry at src/cps/transform.ml, not from running the compiler; the source's lovelace-only payout sum matches under the empty-literal idiom. read-output-datum-field-* output selection assumed first-match per CU-040's census-then-read pattern; census == 1 makes the read unambiguous regardless.

## cardalog

- Redeemer payload (Micropayments.payments List of MicropaymentAlice/Bob, lines 46-54) has no locked-surface spelling - redeemer-pattern clause heads unattested (CLG-15); dispatch is tag-only (CLG-09).
- Micropayments leg fail-closed (CLG-17 rung b, CU-017 RecipientDeposit posture): tag fact micropayments_tag(0) kept, no clause selects it - the leg always rejects.
- Per-payment fold with carried state (source lines 110-121) inexpressible - no recursion/fold; aggregates beyond count/2 and sum/3 absent (CLG-15).
- Nonce replay protection (payment.nonce > running nonce, lines 115-117, 121) gapped.
- Positive-amount check (lines 118-120) gapped (inside the fold).
- ed25519 verification of str(amount)+str(nonce) (lines 123-127, 131-135) gapped - no arbitrary-message signature relation (only tx_signer/2 signatory membership) and no decimal-string message construction.
- Balance arithmetic (lines 128-129, 136-137) gapped.
- Own-address continuation-output lookup (lines 141-151) gapped - no own-address or output-scan relation.
- Per-token locked-value non-decrease (lines 152-157) gapped.
- Inline-datum requirement on the continuation output (lines 158-163) gapped.
- Exact continuation-datum equality against PaymentChannel(new balances, same parties, new nonce) (lines 165-173) gapped.
- TearDown payout floors - outputs scanned per payment-credential hash, lovelace summed, at-least datum balances (lines 91-106) - gapped; no output/value relation or aggregate on the locked surface (CU-094/CU-105 precedent).
- check_integrity on the redeemer (line 71) has no head spelling - the redeemer is a named ignore; only the top-level tag is dispatched.
- Tag dispatch via tx_redeemer_constr is pre-lock attested only - pending-route (CLG-15).
- Datum schema module payment_channel_datum_v1 is not a resolvable product at the base commit - accepted-pending-route (A6, CLG-15).
- LD-D3 Prolog-shaped directive declarations used for the local tag/selector relations (authority-sanctioned supplemental forms, not fixture-attested).
- Net acceptance relation (CLG-17): neither weaker nor stronger than the source - TearDown leg weaker (either-party-signed teardown accepted without payout floors, source lines 101-106), Micropayments leg stronger (every batch rejects where the source conditionally accepts); per-leg directions stated in the artifact header.

Lane uncertainties for the reviewer: Reviewer token written bare 'queued' per CLG-19.1 and the accepted wave-2 cardalog precedents (CU-105/CU-094); the sibling pascard artifact in this unit carried the ask's parenthetical verbatim - controller may normalize across languages. Date pinned to 2026-09-24 by the ask (today 2026-09-26), matching sibling lanes. Posture divergence from the sibling pascard is per-surface: CardaLog expresses the either-party disjunction faithfully (alternative clauses) while its payout floors are gapped (no output/value relation, CU-094/CU-105); pascard did the reverse. Unit story stays consistent: same CONSTR order 0/1, Micropayments fail-closed in both. Source-side tension noted, not fixed: pkh fields serve as both credential-hash comparators (lines 96-100) and ed25519 keys (lines 124/132). Parser/check route NOT run (prohibited by the ask; controller verifies) - locked forms are accepted-pending-route by the style guide's own baseline.

## karda

- Redeemer dispatch (Micropayments vs TearDown) is inexpressible: the locked combinator passes no redeemer to the policy (KRD-15(4)) — the contract's entire decision core is dropped and the policy fails closed (KRD-17(b)).
- TearDown payout leg (outputs matched by payment-credential hash, lovelace summed, >= datum balance each party) needs output/value/address views the locked surface does not sanction (KRD-15(5)).
- Micropayments application legs (per-payment strictly increasing nonce, amount > 0, running balances) need redeemer contents, which are invisible to the policy.
- ed25519 signature verification of the decimal message str(amount)+str(nonce) against the payer's datum key hash: no crypto or string-formatting constructs exist on this surface.
- Continuation-output selection at the spent input's address, inline-datum requirement, and exact PaymentChannel equality: no continuation output/datum view (KRD-15(5)/(6)).
- Token-by-token value conservation (input value <= continuation value) needs value traversal (KRD-15(5)).
- The individually spellable signer guard (either key hash in tx`signatories) is intentionally NOT enforced: alone it would admit source-rejected TearDown spends paying a party nothing and reject every source-accepted Micropayments spend (that path requires no tx signatory).
- Net acceptance relation vs source: strictly stronger — the artifact rejects every transaction; it accepts nothing the source accepts and nothing it rejects.
- Datum module PaymentChannelV1 is documented (header comment), not written by this lane; the artifact depends on the product datum library providing it.
- Source redeemer unions (ChannelAction, Micropayment) have no constrType or other locked spelling — recorded gap, not translated.
- Syntax route not run (forbidden by the work order; base-commit route rejects locked surface per karda.md:239-252) — verification is controller-owned per A6.

Lane uncertainties for the reviewer: PaymentChannelV1 is not a file I read or wrote (interlock I-6: one artifact); its field list/order/types are the header-documented implementation contract, following CU-040's VaultStateV1 precedent — exact module spelling and the integer type name are the datum library's/controller's. Syntax check not run: the ask forbids builds/parsers/compilers, and the style guide (karda.md:239-252) records that the base-commit route rejects locked forms regardless (A6 accepted-pending-route, controller-owned). Whether the controller wants union redeemer types given any datum-library record at all is open; I recorded them only as a documented gap.

## pascard

- Lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): the TearDown arm is near-exact — 13 of 16 rows agree (acc-teardown-distinct-alice-signed, acc-teardown-bob-signed-split-outputs, acc-teardown-samekey-bob-zero, acc-teardown-alice-output-with-token accept; rej-teardown-bob-underpaid, rej-teardown-neither-signed, rej-teardown-samekey-bob-positive, rej-teardown-lovelace-only, DISCLOSED-teardown-redeemer-extra-field, rej-datum-wrong-arity, rej-mint-purpose-twin, rej-teardown-datum-nonce-bytes, rej-teardown-datum-nonce-bytes-neginf reject) and 3 source-accept rows fail closed (FAILCLOSED-teardown-negative-bob-balance, FAILCLOSED-teardown-script-cred-output, FAILCLOSED-micropayments-empty-list) — with the source's if/elif per-key crediting spelled `if D.alice = D.bob then ... else ...` and the either-party authorization spelled as the `or` disjunction it is. The Micropayments arm (ed25519, list iteration, continuing output) is dropped fail-closed: no constr-0 branch (battery row FAILCLOSED-micropayments-empty-list). Battery r32-batteries/CU-106.json value-proves all 16 rows at default and -O1 with the pinned pluc.
- RECORDED GAP (lane 88 r30, supersedes the r27 PARTIAL below): same-key TearDown. The source's if/elif per-key crediting (micropayments.py:94-100) rejects every positive-bob-balance teardown when alice and bob are the same key; the retired artifact's two independent ValuePaidToAtLeast existence checks were both satisfiable by a single output, so the retired form wrongly accepted it (r30 same-key probes, r30-batteries/cu106_samekey.r30.log). Key inequality has no surface form (PAS-15(11)) (retired form, superseded r32: bytes equality `D.alice = D.bob` in an if/else checks ok, so the same-key case was spellable and the TearDown subset was rewritable — ADDENDUM 16); the honest KeysDiffer guard tripped the located [PASC-EP-E008] refusal, and no artifact shipped in that refusing shape. Net relation liveness-only; review sets posture (PAS-19). Battery refs: r30 refusal battery CU-106.json (CLAIM-VERIFIED RECORDED-GAP) with the retired r27 battery superseded.
- Redeemer payload List[Micropayment] with nested MicropaymentAlice/MicropaymentBob union [amount, nonce, sig] (CONSTR 0/1) dropped - no constructor payloads or lists on this surface (PAS-15(3)/(9)); top-level ABI preserved (Micropayments=0, TearDown=1)
- ed25519 signature over str(amount)+str(nonce) carried in the redeemer inexpressible - sole evidenced signature form is SignedBy over tx signatories (PAS-08/PAS-13); no message-signature check, no int-to-string rendering, no byte concatenation
- Per-payment strictly-increasing nonce and amount>0 checks inexpressible (no payload access, no loops PAS-15(6), no strict/inequality operators PAS-15(11))
- Balance update arithmetic inexpressible (PAS-15(11)) - balances stay datum-configured, never recomputed on-chain
- Continuing-output lookup at the script's own address inexpressible (no output scan / FindOutput family, PAS-12/PAS-15(6)/(8))
- Per-token locked-value non-decrease check inexpressible (no Value operations, PAS-15(12))
- Inline-datum requirement on the continuing output inexpressible (PAS-15(8))
- Exact-equality continuing-datum state check (datum == updated PaymentChannel) inexpressible - no continuing-output datum read, no record equality
- Whole Micropayments leg dropped fail-closed (no constr-0 branch, so every payment batch rejects; battery row FAILCLOSED-micropayments-empty-list: source accepts, artifact rejects) (PAS-19(b); CU-008 Join precedent): strictly stronger - disclosed liveness loss on the channel fast path; documented fail-open barred because the leg is load-bearing (authorizes balance rewrites and guards the locked value). No 56-zero const ships.
- (retired form, superseded r32) TearDown either-party signature (alice OR bob, :87-90) rendered as BOTH signatures fail-closed (retired: the shipped form uses the `or` disjunction it is — artifact line 81; single-signer teardowns accept per battery rows acc-teardown-distinct-alice-signed, acc-teardown-bob-signed-split-outputs, acc-teardown-samekey-bob-zero, acc-teardown-alice-output-with-token).
- TearDown output-scan-and-sum floors rendered as ValuePaidToAtLeast per party (CU-117 form) - scan intent and at-least semantics kept on the lovelace-only Integer reading; the stake-credential remark (:95) is source commentary, not policy, and is not translated
- source bytes key hashes stay Bytes; int balances/nonce keep Integer (no PosixTime, PAS-15(10) family); datum field names kept verbatim; nonce is read by the TearDown shape gate (require D.nonce = D.nonce forces the Integer decode. nonce int, micropayments.py:21)
- check_integrity(datum) (micropayments.py:76) rendered as the nonce Integer shape gate (a bytes nonce rejects exactly as the original; battery rows rej-teardown-datum-nonce-bytes, rej-teardown-datum-nonce-bytes-neginf); check_integrity(redeemer) absorbed into the typed redeemer binding; assert message strings dropped (no reject channel, PAS-07/PAS-15(4)); the implicit off-chain setup (:64) has no on-chain leg to translate

Lane uncertainties for the reviewer: (r32 correction: the shipped TearDown renders the either-party authorization as the `or` disjunction it is — single-signer rows acc-teardown-distinct-alice-signed, acc-teardown-bob-signed-split-outputs accept; the retired reading below chose CU-017's both-signatures fail-closed over the CU-208/CU-008 one-arm form; both are sanctioned, and I picked the symmetric one because both parties are real datum fields (no sentinel asymmetry as in CU-008 Timeout); the liveness loss is disclosed. ValuePaidToAtLeast reads the source's lovelace-only output summing as a lovelace floor (CU-097 Integer precedent), the same reading sibling W2 artifacts use. The parse gate was NOT run: the ask forbids parser/compiler execution; route-parse conformance is by construction from the accepted CU-008 shell-2 shape, and the controller verifies.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), SignedBy(pubkeyhash_alice), SignedBy(pubkeyhash_bob); 2-arm constr dispatch. Verdict battery pairs-4.json CU-106 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=2/2 rejects=3/4 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-106-opshin-example-micropayments_battery.py.
- Disclosure: TearDown honored with floor outputs; missing-floor weakening disclosed; Micropayments fail-closed (ed25519 unbuildable).

## r32 (lane 94, review r31 B2)
- Class: PARTIAL, rows=6 accepts=2/2 rejects=4/4 dflt_o1_agree=True.
- Rewrite: both TearDown clauses gain single-output-cover floors
  (tx_output_lovelace/2 per party at or above its datum balance, source
  :91-106), closing the r31 missing-floor over-accept. The guard is strictly
  stronger than the source, which sums lovelace across all outputs per
  credential: split payouts accept there and reject here (disclosed
  under-accept direction). The Micropayments leg stays fail-closed
  (ed25519/nonce/continuation inexpressible as before).
## r34 battery appendix (lane 90 r31, recorded gap)
- Value battery r34-batteries/CU-106-opshin-example-micropayments.prefail.log run against the pre-gap in-repo form: CLAIM-NOT-VERIFIED at default and -O1 (the gap proof; the pre-gap form rejected every spend (0b), including the party-signed TearDown the source accepts).
- Converted form refuses: r34 battery r34-batteries/CU-106-opshin-example-micropayments.log (expect_compiles false, refusal KARD-E2905 unknown function `ChannelTearDownPayouts`) CLAIM-VERIFIED; no artifact ships at check/compile default/-O1.
- Missing surface: output/credential/value traversal (per-party payout floors).
