# LIMITATIONS — CU-021-cardano-foundation-template-htlc-aiken

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- GUESS claim leg fails closed (REJECT "preimage claim cannot be verified"): needs redeemer-payload access, sha2_256 hashing, and byte equality - none sanctioned on the locked surface (ABA-20); source accepted any valid preimage with no signer constraint (htlc.ak:26-29).
- Validator parameters secret/expiration/owner (htlc.ak:17) relocate to datum fields Secret/Expiration/Owner (ABA-24(3), CU-029 pattern): instance selection moves from script-parameterization to output-datum configuration - recorded trust-model change.
- With relocation, the secret digest publishes in the lock datum instead of personalizing the script hash (source htlc.ak:8-10); the preimage itself still never appears on-chain until a claim reveal.
- Source ignores its datum (_datum: Option<Data>, htlc.ak:19; driver htlc.py:402); the artifact requires and decodes a well-formed HtlcDatum - fail-closed tightening (CU-029 precedent).
- Net acceptance relation: WITHDRAW identical to source (owner signature + strictly-after-expiry fence); GUESS always rejects - the artifact accepts strictly fewer spends than the source (ABA-22).
- valid_after spelled strict `>` per ABA-21 (vodka 0.1.23 pinned at htlc/onchain/aiken/aiken.lock:10-11; driver htlc.py:487 "validity_start > expiration_slot", htlc.py:503-504 max(expiration_slot+1,...)); `>=` would be one tick fail-open on the closed-bound class.
- Source constructors GUESS/WITHDRAW spelled as CASE labels Guess/Withdraw (CU-005 precedent, which mapped the identical screaming-case WITHDRAW to Withdraw); Aiken Constr wire positions are out of scope for this surface.
- USES HtlcDatumV1 schema module does not exist as a resolvable product at campaign base 2c2700dcc (same A6 accepted-pending-route status as the fixture's own VestingDatumV1).
- CASE ELSE REJECT "unsupported redeemer" added defensively per LD-A4 totality; the source's when-match is statically exhaustive and has no such arm; the source's else(_) fail (htlc.ak:40-42) maps to the SPENDING purpose constraint.
- Source cross-chain protocol comments (who learns the secret off-chain, htlc.ak:26-28) are documentation, not policy, and are not encoded.
- Parse gate not run by this lane (work order and lane law L-4 forbid parsers/compilers); controller verifies - expect accepted-pending-route per HARNESS.md baseline.

Lane uncertainties for the reviewer: Parse gate NOT run (work order and lane law L-4 forbid parsers/compilers; controller verifies): locked-surface forms are expected to be rejected by the pre-lock route at campaign base 2c2700dcc per HARNESS.md, so A5/A6 accepted-pending-route applies and the reviewer must confirm each form is fixture/authority-sanctioned. `USES HtlcDatumV1` has no resolvable schema product at base (same status as the locked fixture's own VestingDatumV1); field typings (Secret ByteArray, Expiration Int, Owner PaymentKeyHash) exist only in the future schema. CASE labels assume bare constructor-label matching per LD-A4's Claim/Refund shape. Lane id `w1-cc-0021-adabasic` written verbatim from the work order; ABA-24(2) prefers `wave-<unit-slug>-adabasic` - controller reconciles against coverage.jsonl. `date:` pinned to the work order's 2026-09-22. Artifact sha256 at authoring: 01d579d115e0e7fb629be188d114ac3f507a9e53eba85613876af38b4463cce4. Checks run this ask: `shasum -a 256` on the source (match), grep/awk byte audits of the artifact; no parser/compiler run.

## cabol

- CBL-30 parameter relocation: secret/expiration/owner move from validator parameters to the spending datum — instance/trust-model change (one script address hosts many instances; the commitment digest becomes datum-visible where the source compiled it into a per-instance script).
- Datum now REQUIRED: the source ignored _datum, so a datum-absent spending tx the source would judge on redeemer alone rejects here with 'SPENDING DATUM IS REQUIRED'.
- GUESS answer binds PIC X(32) (FC05/FC06 bind convention; no variable-length byte-array leaf exists on the locked surface, CBL-25/CBL-26): preimages of length != 32 bytes reject though the source accepts any byte array hashing to the secret.
- Net acceptance relation (CBL-28): neither weaker nor stronger on well-formed spending instances with 32-byte commitment and 32-byte preimage (predicates coincide, including the STRICT valid_after); stronger (rejects) on datum-absent/malformed attempts and on non-32-byte preimages.
- valid_before is imported but unused in the source; no policy content to translate (noted, not a gap).
- Non-spending purposes reject at the tagged-LINKAGE boundary (SPENDING-INFO TAG 1) — the locked surface's spelling of the source's else(_) fail arm; equivalent behavior, no construct invented.
- Parser not run (ask forbids): conformance to the locked surface is by construction from LOCK/FC00-FC07 forms plus static text checks; the controller verifies and the artifact is accepted-pending-route per A6.

Lane uncertainties for the reviewer: Parse-pending: the ask forbids running the parser, so locked-surface forms (USAGE DATA TAG, POSIX-TIME-RANGE, OPTIONAL, EVALUATE MATCHING, REJECT BECAUSE) are verified by static checks only; per the style guide's A6 caveat they are expected to be rejected by today's pre-lock route, and the controller verifies. Datum field types for relocated params (BYTE-STRING/POSIX-TIME/PAYMENT-KEY-HASH) follow LOCK/CU-041 typed-usage conventions, the closest surface spellings of ByteArray/Int/VerificationKeyHash. Aiken constructor tags assumed to follow declaration order (GUESS=0, WITHDRAW=1). This is the first cabol parameter relocation in this repo family; relocation (not the TO_BE_FILLED_BY_COMPILER placeholder alternative) was chosen because the policy predicate is fully expressible over the datum — reviewer may wish to confirm. Reviewer token left 'queued' per A11/A12.

## cardalog

- r32 rewrite (see ## r32 history): the relocation/REQUIRED-datum/fail-closed-GUESS bullets
  below are superseded — the artifact now carries secret/expiration/owner as `:- param`
  deployment relations, both legs are live, the datum is ignored, and the class is FAITHFUL.
- GUESS leg fail-closed (CLG-17b): source conditionally accepts on sha2_256(answer)==secret
  (htlc.ak:29); this program rejects every GUESS redeemer. Net acceptance relation: STRICTLY
  STRONGER than the source (narrowing only) - in the campaign's pinned vocabulary "weaker"
  means accepts-more (pilot-t17 REVIEW.md:93; CU-017 LIMITATIONS:24; this unit's cabol :28
  "stronger (rejects)" and karda :53 "strictly stronger"); no spend this program accepts is
  one the source rejects.
- GUESS preimage check inexpressible on locked surface: no redeemer-payload binding form (CLG-15) and no locked hash-equality relation (sha256_eq/2 is pre-lock FC06 only, CLG-15).
- Validator parameters secret/expiration/owner relocated to the decoded spending datum (CLG-19.3 default); instance/trust-model change: source bakes parameters per script giving each instance its own script hash (htlc.ak:8-10) and ignores its datum (Option<Data>); parameter selection moves to output-datum configuration.
- Datum module htlc_datum_v1 (htlc_datum/3, order secret->expiration->owner per pycardano/htlc.py:264-265) is a translation-constructed relocation carrier; the source defines no datum schema.
- Datum now REQUIRED (fail-closed tightening): the source ignores its _datum (Option<Data>,
  htlc.ak:19) and the repo's own driver locks and refunds with no datum at all
  (pycardano/htlc.py:402 "No datum is used", :510 datum=None), so the source judges such a
  spend on the redeemer alone; this program's head requires just(htlc_datum/3) (fixture :14-15
  shape, CLG-03/CLG-04), so a Nothing or non-conforming datum rejects - CU-029 precedent, as
  the adabasic/cabol/karda sections of this unit record.
- Redeemer tag dispatch over tx_redeemer_constr is pending-route (pre-lock FC05/FC06 attested; CLG-15).
  The CLG-12 `:- predicate/1` / `:- argument/3` / `:- determinism/2` forms used for
  guess_tag/1, withdraw_tag/1 and selected_withdraw/1 (artifact :91-99) are LD-D3
  authority-sanctioned supplemental forms, not fixture-attested (CU-017 LIMITATIONS:40
  precedent); the `integer` type name and the `out`+`semidet` selector shape follow
  CU-017 :36-50 and the pre-lock FC05/FC06 dispatch declarations.
- Constr indices GUESS=0 / WITHDRAW=1 (artifact :101-102) are presumed from Aiken declaration
  order (htlc.ak:12-15); no compiled blueprint exists in the pinned snapshot to confirm them
  (htlc/onchain/aiken/ holds only aiken.lock, aiken.toml, README.md, validators/htlc.ak;
  meshjs/htlc.ts:18-20 expects a plutus.json that is absent) - CU-017 LIMITATIONS:41
  precedent, and this unit's cabol section records the same assumption.
- Imported schema modules cardano_plutus_v3/htlc_datum_v1 are not resolvable products at the base commit - accepted-pending-route (A6, CLG-15).
- Strict fence spelled tx_validity_start/2 + From > (CLG-16, CU-041 precedent); the pending-route tx_validity_strict_after/1 alternative was not used.
- Source import valid_before (htlc.ak:4) is unused in both source arms: no upper-bound constraint exists in the source policy; none added.
- Artifact not machine-checked: the check route still rejects locked forms (STYLE-GUIDE CLG-01 read-first, HARNESS.md baseline); controller owns verification (A6 accepted-pending-route).

Lane uncertainties for the reviewer: The cocktail wrapper sources (cocktail/vodka_validity_range, cocktail/vodka_extra_signatories) are absent from the pinned snapshot - my find/grep over the corpus tree located no such files - so the STRICT valid_after reading rests on CLG-16's pinned sidan-lab/vodka 0.1.23 ground plus the repo's own drivers (meshjs/htlc.ts:222, pycardano/htlc.py:503-504), not on the helper's own source text. Entry atom htlc_redeem/1 is free per CLG-03; controller may rename. The GUESS leg could alternatively be carried as a pending-route sha256_eq call; CLG-15 lists sha256_eq/2 in the expressibility-gap register, so fail-closed (CLG-17b) was taken - review may re-adjudicate. Whether W1 coverage.jsonl reconciles the header lane id w1-cc-0021-cardalog (ask-mandated) with CLG-19.2's wave- prefix convention is a controller call.

## karda

- GUESS leg (htlc.ak:29) dropped fail-closed: no redeemer reaches the locked policy (KRD-15(4)) and no hash primitive exists in the sanctioned set (sha256' is pre-lock only, KRD-15(5)); every source GUESS-only acceptance rejects here.
- WITHDRAW conditions applied unconditionally (no redeemer dispatch on this surface): the artifact states the WITHDRAW contract for all spends.
- Net acceptance relation (KRD-17): at WITHDRAW-arm granularity — quotienting over the redeemer label, which the locked policy never sees (bullet 2 above) — strictly stronger than the source: under a datum carrying the instance's expiration/owner, every acceptance here is a spend the source accepts under the WITHDRAW redeemer (strict post-expiry fence plus owner signature), and every source-only acceptance (any GUESS preimage claim, any pre-expiry spend) rejects here. At full validator granularity the relation is neither weaker nor stronger: a post-expiry owner-signed spend carrying a GUESS redeemer with an invalid preimage is rejected by the source (its GUESS arm fails, htlc.ak:29; the WITHDRAW arm matches only the WITHDRAW constructor, htlc.ak:33) but accepted here, because no redeemer reaches the policy — a label divergence with no capability gain (the same spend body is WITHDRAW-arm-acceptable by the source).
- Parameter relocation (KRD-19(3)): expiration (Int→POSIXTime) and owner (VerificationKeyHash→PubKeyHash) moved into the datum — parameter selection moves to output-datum configuration; the per-instance distinct script-hash property (htlc.ak:8-10) does not survive (CU-029 precedent).
- secret parameter unrepresented: no ByteArray constrType field type is attested (only PubKeyHash/POSIXTime) and no placeholder-literal route exists on karda (KRD-19(3); the pascard sibling's 56-zero typed-const route is unavailable here) — recorded gap, not an unresolved symbol. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's value is non-integer Data (TxOutRef/ByteArray/Value/list), and the landed channel consumes declared parameters as integer bounds (unIData) — a parameter-consuming form for non-integer Data is the named unblocking stage. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Required-Just datum forced: the source ignores its spend datum (htlc.ak:19, Option<Data>); a spend here must carry a decodable HtlcDatum — deviation forced by the locked combinator (CU-029 precedent).
- Time leg spelled strict > over the effective validity view (KRD-16: vodka/cocktail valid_after 0.1.23 is STRICT; source's own comment htlc.ak:30-32 states the strict intent) — deliberate divergence from the locked FC01 fixture's >=, whose own source policy was inclusive (CU-041 karda:44 precedent).
- Redeemer type Htlc{GUESS;WITHDRAW} wire ABI unstated: the locked combinator passes no redeemer, so no redeemer schema appears.
- Non-spend else(_) { fail } (htlc.ak:40-42) is owned by the spendingValidator purpose boundary; no separate artifact spelling.
- Datum module HtlcDatumV1 (lane 90 r5 B5: the FC06-style hash-lock datum lives in HashlockDatumV1 so this name stays the Foundation layout matching the Family_datums registry) declares HtlcDatum constrType tag 0 (expiration POSIXTime; owner PubKeyHash) in `src/karda/lib/HtlcDatumV1.karda` (KRD-14). The translation compiles on the locked route; the pre-lock route still refuses the locked surface (accepted-pending-route per A6).
- Syntax check not run by the lane (the ask forbids parsers/builds; the controller verifies): the base-commit route rejects the locked surface (style-guide verification note), so the artifact is accepted-pending-route per A6.
- Source's cocktail/vodka imports (key_signed, valid_after, imported-unused valid_before, sha2_256) and the unused _utxo OutputReference are library plumbing/boundary values — untranslated (A7).

Lane uncertainties for the reviewer: 1) The 'strictly stronger' relation is per datum configuration equal to the source instance's parameters; under arbitrary spender-chosen datums the accept set is parameterized by output-datum configuration (KRD-19(3) trust-model change) — the source's per-instance distinct script address does not survive. 2) A post-expiry owner-signed spend: the source accepts it under the WITHDRAW redeemer (and under GUESS only with a valid preimage); the artifact accepts it once, with no arm identity. Note the subclass: with an invalid preimage attached under a GUESS redeemer the source rejects while the artifact accepts (the redeemer is never inspected) — see the net relation sentence; no capability gain, since the same spend body is WITHDRAW-arm-acceptable by the source. 3) Reviewer may prefer the CU-001-style no-export posture over the leg-drop; KRD-17 rung (a) was chosen because one leg is expressible (CU-041/CU-005 precedent). 4) Cross-language (KRD-18 note): the pascard sibling rendered both legs (its surface has redeemer dispatch and a Sha256 redeemer predicate); karda's locked surface cannot — controller reconciles per unit. 5) Strict > is grounded in the KRD-16 pin plus the source's own comment (htlc.ak:30-32); htlc.ak has no test blocks, so no test discriminates the boundary tick.

## pascard

- Source validator parameter secret: ByteArray rendered as 56-zero const secret: PaymentKeyHash placeholder (PAS-21(3)/CU-019 route), not a source value — the source has no literal; datum relocation was rejected because htlc.ak:8-10 parameterizes the script so the secret never appears on-chain pre-reveal.
- No ByteArray/digest constant type on this surface (PAS-15(10) gap): the placeholder is 28-byte PaymentKeyHash while the source secret is a 32-byte sha2_256 digest, so a real secret cannot be instantiated in this artifact.
- Net acceptance relation vs source: as instantiated, Guess accepts nothing (fail-closed) versus the source's accept-on-preimage-knowledge; with a real digest constant the Guess leg would equal the source acceptance; Withdraw is neither weaker nor stronger (strict-after validity lower bound + owner signature, exactly the source conjunction).
- Parameters expiration and owner relocated to datum fields (PAS-21(3) default): instance configuration moves from script parameters to output datum, so the source's per-instance script-hash property (htlc.ak:8-10) is not preserved.
- GUESS payload answer: ByteArray has no constructor-payload binding form on this surface; the preimage is carried implicitly by Context.Redeemer.Sha256(secret) (PAS-13/FC06 idiom).
- else(_) { fail } (reject every non-spend purpose) is represented by the single-purpose purpose spending clause; no multi-purpose validator form exists (PAS-15(2)).
- cocktail/vodka helper imports and the imported-but-unused valid_before are not translated (library plumbing, not policy); no value/output/mint constraints exist in the source and none was added.

## r2 capability-7 provenance

- 2026-11-14 (lane r2-88, branch family/pascard-fam1-20261113): artifact rewritten to the locked surface (redeemer case dispatch r2 capability 1, placeholder-const Sha256 r2 capability 5, strict StartsAfter r2 capability 6 over the Integer expiration r2 capability 7, SignedBy): `case ctx.Redeemer of constr 0/1` with the Guess leg fail-closed as instantiated and the Withdraw leg (StartsAfter + SignedBy over the SpendingScript-cast datum) live. The datum expiration stays typed Integer (capability 7 makes Integer datum fields readable); constructor order Guess=0/Withdraw=1 preserved (PAS-18); unmatched redeemers reject, matching the source's arm selection (fail-closed there). All other pascard bullets above persist: the placeholder const, parameter relocation, the GUESS payload note, and the purpose pinning. Gates run by the rewriting lane: CLI compile exit 0 at default and -O1; pinned-pluc twin battery (test_ep_int_datum, enrolled rewrite vs verbatim original on Guess/Withdraw redeemers across the closed/open battery, default and -O1) all agree.

Lane uncertainties for the reviewer: Parse gate NOT run — the ask forbids parsers/builds (controller verifies); `dune exec pascard -- parse <artifact>` unexecuted. Composition risk for review: shell 2 + case dispatch is sanctioned (PAS-17(2) allows const/type declarations) but no accepted pilot artifact combines them (CU-041/CU-112 shell 2 have unconstrained redeemers; CU-005's case is shell 1). Context.Redeemer.Sha256(<const>): evidenced with a datum-field argument (FC06:18) and a literal (FC02:5); a typed-const argument composes CU-019's const use in Context.Tx.SignedBy(owner) but is not directly evidenced. Lane id `w1-cc-0021-pascard` written verbatim per the ask; PAS-21(2) prescribes unit-based ids, so the controller should confirm it matches coverage.jsonl.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=7 accepts=1/3 rejects=4/4 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-021-cardano-foundation-template-htlc-aiken_battery.py.
- Disclosure: WITHDRAW leg faithful; GUESS fail-closed and datum-required tightening disclosed; sha256_eq+redeemer_field_bytes may close GUESS (follow-up).

## r31 (lane 94, review r30 B5)
- Class: PARTIAL, rows=23 accepts=5/5 rejects=13/18 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-021-cardano-foundation-template-htlc-aiken_battery.py.
- Disclosure: datum-required narrowing; parameter-relocation widening; GUESS-clause
  1-row datum delta. The r29 follow-up is closed: the full GUESS leg is live
  (`redeemer_field_bytes/3` + `sha256_eq/2` + B1 arity gate; GUESS-correct rows
  accept exactly) and WITHDRAW carries the `not(redeemer_field_value)` arity gate
  (r30 row 19 closed). The r30 row-19 over-accept (WITHDRAW on GUESS-shaped
  redeemer) is gone.

## r32 (lane 94, review r31 B2/ADDENDUM 16)
- Class: FAITHFUL, rows=23 accepts=8/8 rejects=15/15 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-021-cardano-foundation-template-htlc-aiken_battery.py
  + CU-021-cardano-foundation-template-htlc-aiken.params.json sidecar (secret, expiration 100, owner).
- Rewrite: the r31 datum relocation is retired; secret/expiration/owner are `:- param`
  deployment relations bound from the sidecar (SUB-PARAM-1), and both clause heads
  ignore the spent datum exactly as the source ignores Option<Data> (htlc.ak:19).
  The r31 over-accepts (other-instance datum values judged under carried values) and
  under-accepts (datum-required narrowing) are all closed; zero disclosed deltas remain.
