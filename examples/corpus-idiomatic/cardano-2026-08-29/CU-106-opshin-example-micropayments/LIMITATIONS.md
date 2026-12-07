# LIMITATIONS — CU-106-opshin-example-micropayments

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3a re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Channel SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the v0.1.0 recorded gap is retired. The datum is the record PaymentChannel (micropayments.py:14-21), the redeemer the CHOICE ChannelAction (Micropayments(payments) = Constr 0, TearDown = Constr 1, micropayments.py:49-65) over a `LIST OF Payment` of Alice (Constr 0) and Bob (Constr 1) payment records (micropayments.py:24-43).
- TearDown (micropayments.py:85-106): either party's key is in `Ctx.Signers`; one `FOR EACH` over the outputs accumulates lovelace to Alice's key first and Bob's key otherwise (OUTPUT_PAYS_PKH, micropayments.py:94-100); each party must receive at least the datum balance.
- Micropayments (micropayments.py:108-173) fails closed (family fail-open ruling: no row where the original rejects and the artifact accepts). The source requires the first output at the spent address to keep every locked token (micropayments.py:153-157, a nested per-policy per-token comparison). The surface reads an asset only through an exact (policy, name) lookup and map entries are not projectable, so an unknown locked token set cannot be compared; a lovelace-only continuation check would accept a transaction that drops a locked native token, which the source rejects. The artifact therefore rejects every Micropayments redeemer. The earlier folded implementation (strictly increasing nonce, positive amount, ed25519 over the decimal text, first-output inline datum equality) is retired for this reason.
- Disclosed differences (8 of 30 battery rows, all fail-closed: original accepts, artifact rejects): every Micropayments shape the source accepts. The row `micropayment: locked token missing from the continuation` rejects on both sides.
- TearDown output attribution uses OUTPUT_PAYS_PKH (payment credential of kind key); the source compares the payment credential's hash whatever its kind (micropayments.py:96), so an output at a script credential whose hash equals a party key is counted by the source and not by the artifact; no battery row feeds that shape (fail-closed direction).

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

- Wave 3a (open-world re-expression): the unit is `PlutusV3.spending[`data; Action; channel]` with user codecs for the PaymentChannel record (Constr 0 [balance_alice, pubkeyhash_alice, balance_bob, pubkeyhash_bob, nonce], micropayments.py:14-22) and ChannelAction (Micropayments = Constr 0 [payments], TearDown = Constr 1 [], micropayments.py:49-65). Like the source the artifact ignores the ScriptInfo datum and decodes the record from the spent output's inline datum (`Channel $ tx.in.datum @ ii`, py:75-78). The v0.1.0 reject-all channel form is replaced.
- TearDown (micropayments.py:85-107): Alice or Bob among the signatories; the lovelace of the outputs whose payment credential hash equals Alice's key (key credential or script credential, `tx.out.pkh = k` plus `tx.out.script = k`) at least balance_alice; the same for Bob, except that equal datum keys credit every payment to Alice (the source's elif), so Bob's balance must then be 0.
- Micropayments (micropayments.py:108-175) is not stated and every Micropayments spend rejects: the arm folds a redeemer list of signed payments with running state, verifies Ed25519 signatures over str(amount) + str(nonce), rebuilds the datum from the fold and compares every token of the input value with the continuation. The surface decodes a list field but offers no fold over it, no decimal-string rendering of an integer and no enumeration of a value's tokens.
- Net acceptance relation: the artifact decides the TearDown arm; 48-row original-shaped battery, 19 original accepts, 29 original rejects, 40 MATCH + 8 disclosed DIFFs at default and -O1. Claim: PARTIAL.

Disclosed DIFFs, all fail-closed (rejected by the artifact while the source accepts): the five valid Micropayments spends (rows mp-empty-list, mp-alice-pays, mp-bob-pays, mp-two-payments, mp-value-grows; each carries real Ed25519 signatures where payments exist); a TearDown spend with a second input at the channel script (the own out-ref is not exposed, so the artifact requires exactly one own-script input; row teardown-two-own-inputs); a TearDown whose spent input carries a datum hash resolved through the transaction datums map (row teardown-datum-by-hash; the artifact reads inline datums only); a TearDown whose ScriptInfo carries no datum although the spent output has an inline datum (row teardown-scriptinfo-without-datum; the spending prelude requires the ScriptInfo datum). There is no wrong-accept: every Micropayments spend that the source rejects is rejected by the artifact too, trivially.

Matching off-wire datum shapes: the bare Int datum I 5 is rejected on both sides (verdicts match).

Off-wire datum shape Constr 0 [I, B, I, B] (tag-0): rejected on both sides (verdicts match); rows datum-fewer-fields.

Off-wire datum shape Constr 0 [I, B, I, B, I, I] (tag-0): rejected on both sides (verdicts match); rows datum-extra-field.

Off-wire datum shape Constr 1 [I, B, I, B, I] (tag-1): rejected on both sides (verdicts match); rows datum-tag-1.

The other malformed rows (redeemer Constr 2 [], redeemer TearDown with an extra field, bare Int redeemer, minting ScriptInfo, spent input without a datum) match because both sides reject: check_integrity rejects a wrong constructor id, a missing field and an additional field (opshin std/integrity.py:8-18).

- The Micropayments reject rows (bad or foreign signature, replayed or non-increasing nonce, non-positive amount, mismatched rebuilt datum, decreased value, missing or hash-datum continuation) match only because the arm rejects as a whole; they do not show the signature, nonce, balance or value legs, which are not stated.
- Signatories and datum keys are raw `bytes` as in the source; the TearDown rows use 28-byte key hashes, the Micropayments rows 32-byte Ed25519 verification keys.
- The source's docstrings and the opshin prelude are host-side code with no on-chain representation.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## pascard

- Lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1) + w3a row update: the TearDown arm is near-exact — 14 of 16 rows agree (acc-teardown-distinct-alice-signed, acc-teardown-bob-signed-split-outputs, acc-teardown-samekey-bob-zero, acc-teardown-alice-output-with-token, acc-teardown-negative-bob-balance accept; rej-teardown-bob-underpaid, rej-teardown-neither-signed, rej-teardown-samekey-bob-positive, rej-teardown-lovelace-only, DISCLOSED-teardown-redeemer-extra-field, rej-datum-wrong-arity, rej-mint-purpose-twin, rej-teardown-datum-nonce-bytes, rej-teardown-datum-nonce-bytes-neginf reject) and 2 source-accept rows fail closed (FAILCLOSED-teardown-script-cred-output, FAILCLOSED-micropayments-empty-list) — with the source's if/elif per-key crediting spelled `if D.alice = D.bob then ... else ...` and the either-party authorization spelled as the `or` disjunction it is. The Micropayments arm (ed25519, list iteration, continuing output) is dropped fail-closed: no constr-0 branch (battery row FAILCLOSED-micropayments-empty-list). Battery r32-batteries/CU-106.json value-proves all 16 rows at default and -O1 with the pinned pluc.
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
