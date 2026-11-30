# LIMITATIONS — CU-021-cardano-foundation-template-htlc-aiken

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- GUESS claim leg verifies the preimage (lane 99 r30 B3 rewrite): the arm reads the redeemer answer and checks SHA2_256_EQ against the Secret instance parameter (htlc.ak:29), matching the source wherever a datum is present (battery rows: correct preimage accepts with and without signers). The r29 fail-closed REJECT is withdrawn.
- Validator parameters secret/expiration/owner (htlc.ak:17) are typed PARAMETERs (r30 rewrite of the r29 datum relocation): the instance key, digest and deadline travel in the --params deployment sidecar, never in source text and never in the datum. The r29 HtlcDatum relocation and its digest-in-datum publication are withdrawn; one script address per instance is preserved (each sidecar value yields a distinct applied instance).
- The WITH DATUM nest is a surface formality: the source ignores its datum (_datum: Option<Data>, htlc.ak:19; driver htlc.py:402 locks with no datum), so the arms never read the single-bytes record. Datum-less spends reject here while the source accepts (decided datum-absent difference, disclosed: 5 battery rows); datums that are not a single-bytes Constr 0 reject (strictness, disclosed: 2 battery rows).
- Net acceptance relation: PARTIAL. WITHDRAW matches the source wherever a datum is present (owner signature plus the strictly-after-expiry fence, htlc.ak:33-36, incl. the open-lower-bound (E,False) corner); GUESS matches wherever a datum is present. Fields on nullary redeemer arms reject exactly as Aiken's strict decode does (2 battery rows).
- valid_after spelled strict per ABA-21 (vodka 0.1.23 pinned at htlc/onchain/aiken/aiken.lock:10-11; driver htlc.py:487 "validity_start > expiration_slot", htlc.py:503-504); the battery proves the open-bound corners.
- Source cross-chain protocol comments (who learns the secret off-chain, htlc.ak:26-28) are documentation, not policy, and are not encoded.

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

- GUESS leg now expressed (lane 90 r36 fix): the purpose-agnostic anyValidator form dispatches on ctx`redeemer (Guess = Constr 0 [answer: ByteString], Withdraw = Constr 1 [], other arm rejects) and states the preimage check sha256[answer] = sha256["open sesame"] (htlc.ak:29). The prior spendingValidator form dropped this leg fail-closed and wrong-accepted wrong-preimage and non-Constr redeemers; that wrong-accept is closed by the dispatch.
- WITHDRAW leg dispatched per redeemer (htlc.ak:33-36), no longer stated unconditionally: strict post-expiry fence plus owner signature under the Constr 1 [] arm only.
- Net acceptance relation (KRD-17): PARTIAL — on datum-carrying spends of this instance every acceptance here is a source acceptance under the same redeemer arm (GUESS preimage match with no other constraint; WITHDRAW strict fence + owner signature), and every source rejection (wrong preimage, non-Constr redeemer, early/unsigned withdraw, wrong purpose) rejects here. The one disclosed gap is datum presence: the source judges datum-less spends on the redeemer alone (htlc.ak:19, Option<Data> ignored) while the locked form requires a decodable HtlcDatum — those source-accepted shapes reject here. Supersedes the prior 'strictly stronger / label divergence' note (r36 dispatch closes it): at WITHDRAW-arm granularity — quotienting over the redeemer label, which the locked policy never sees (bullet 2 above) — strictly stronger than the source: under a datum carrying the instance's expiration/owner, every acceptance here is a spend the source accepts under the WITHDRAW redeemer (strict post-expiry fence plus owner signature), and every source-only acceptance (any GUESS preimage claim, any pre-expiry spend) rejects here. At full validator granularity the relation is neither weaker nor stronger: a post-expiry owner-signed spend carrying a GUESS redeemer with an invalid preimage is rejected by the source (its GUESS arm fails, htlc.ak:29; the WITHDRAW arm matches only the WITHDRAW constructor, htlc.ak:33) but accepted here, because no redeemer reaches the policy — a label divergence with no capability gain (the same spend body is WITHDRAW-arm-acceptable by the source).
- Parameter relocation (KRD-19(3)): expiration (Int→POSIXTime) and owner (VerificationKeyHash→PubKeyHash) moved into the datum — parameter selection moves to output-datum configuration; the per-instance distinct script-hash property (htlc.ak:8-10) does not survive (CU-029 precedent).
- secret parameter pinned as the instance constant "open sesame" inside the GUESS arm: no ByteArray constrType field type is attested (only PubKeyHash/POSIXTime) and no placeholder-literal route exists on karda (KRD-19(3); the pascard sibling's 56-zero typed-const route is unavailable here) — one artifact per secret, the same per-instance property the source gets from its parameter. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's value is non-integer Data (TxOutRef/ByteArray/Value/list), and the landed channel consumes declared parameters as integer bounds (unIData) — a parameter-consuming form for non-integer Data is the named unblocking stage. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Required-Just datum forced: the source ignores its spend datum (htlc.ak:19, Option<Data>); a spend here must carry a decodable HtlcDatum — deviation forced by the locked combinator (CU-029 precedent).
- Time leg spelled strict > over the effective validity view (KRD-16: vodka/cocktail valid_after 0.1.23 is STRICT; source's own comment htlc.ak:30-32 states the strict intent) — deliberate divergence from the locked FC01 fixture's >=, whose own source policy was inclusive (CU-041 karda:44 precedent).
- Redeemer type Htlc{GUESS;WITHDRAW} wire ABI: GUESS = Constr 0 [answer: ByteString], WITHDRAW = Constr 1 [] (Aiken declaration order, htlc.ak:12-15); a non-Constr redeemer matches no arm and rejects, as the source's `when redeemer is` (htlc.ak:20,25) cannot match it.
- Non-spend else(_) { fail } (htlc.ak:40-42) is owned by the explicit Spending cast on the purpose-agnostic combinator; non-spend ScriptInfo fails the cast.
- Datum module HtlcDatumV1 (lane 90 r5 B5: the FC06-style hash-lock datum lives in HashlockDatumV1 so this name stays the Foundation layout matching the Family_datums registry) declares HtlcDatum constrType tag 0 (expiration POSIXTime; owner PubKeyHash) in `src/karda/lib/HtlcDatumV1.karda` (KRD-14). The translation compiles on the locked route; the pre-lock route still refuses the locked surface (accepted-pending-route per A6).
- Lane 90 r37: `karda compile` exit 0 at default and -O1; 14-row original-shaped battery via pluc: 10 match at both levels, 0 wrong-accepts, 4 disclosed DIFFs (no-datum x2, Int datum, tag-1 datum, source ignores datum, fail-closed).
- Source's cocktail/vodka imports (key_signed, valid_after, imported-unused valid_before, sha2_256) and the unused _utxo OutputReference are library plumbing/boundary values — untranslated (A7).

Lane uncertainties for the reviewer: 1) The 'strictly stronger' relation is per datum configuration equal to the source instance's parameters; under arbitrary spender-chosen datums the accept set is parameterized by output-datum configuration (KRD-19(3) trust-model change) — the source's per-instance distinct script address does not survive. 2) Cross-language (KRD-18 note): the pascard sibling renders the GUESS leg with a placeholder-const secret; this form pins the real instance secret. 5) Strict > is grounded in the KRD-16 pin plus the source's own comment (htlc.ak:30-32); htlc.ak has no test blocks, so no test discriminates the boundary tick.

## pascard


- Lane l88 r32 (FAITHFUL, ADDENDUM 16, review r31 B2(c)): the Guess leg is live — the answer binds from the redeemer payload (`constr 0 (answer: Bytes)`, CU-022 precedent) and `Sha256Of(tx, answer, <64-hex digest>)` checks it against the instance secret carried as a digest literal (the slot the r27 header said admits it). Battery r32-batteries/CU-021.json value-proves 8/8 original-shaped rows (3 accepts + 5 rejects) at default and -O1 with the pinned pluc; no dropped or narrowed leg.
- (retired premise, superseded r32) Source validator parameter secret was rendered as a 56-zero const secret: PaymentKeyHash placeholder with the Guess leg dead fail-closed ("secret cannot be a script parameter ... and it has no live form here anyway"). The premise was false: the payload binds from the redeemer and the digest literal is the live instance secret (the source keeps the hash out of the datum pre-reveal, htlc.ak:8-10, which the literal preserves — no secret relocation into the datum).
- (retired premise, superseded r32) "No ByteArray/digest constant type on this surface (PAS-15(10))" — the 64-hex digest literal ships in the Sha256Of slot; the r28 digest-probe rejection note below stays history (it tested the old single-arg Sha256 form with the placeholder const).
- (retired verdict, superseded r32) Net acceptance relation vs source: as instantiated, Guess accepted nothing (fail-closed) versus the source's accept-on-preimage-knowledge. The shipped form accepts exactly the source's Guess set (correct preimage, any/no datum) and rejects exactly its rejects. Withdraw is neither weaker nor stronger (strict-after validity lower bound + owner signature, exactly the source conjunction).
- Parameters expiration and owner are typed script parameters (PAS-26 `params ... expiration: Integer; owner: PaymentKeyHash`, valued per instance from the deployment sidecar r31-batteries/CU-021.params.json): instance configuration stays at script configuration, exactly like the source — the source's per-instance script-hash property (htlc.ak:8-10) is preserved, and the unread datum accepts every source datum shape (unit datum, no datum, wider datums; battery rows accept-guess-correct, accept-guess-correct-nodatum). (Lane l88 r31, review r30 B1; the retired r27 form relocated them into the datum — superseded.)
- (retired premise, superseded r32) "GUESS payload answer: ByteArray has no constructor-payload binding form on this surface" — `constr 0 (answer: Bytes)` ships and binds the payload (CU-022 precedent).
- else(_) { fail } (reject every non-spend purpose) is the SpendingScript purpose cast; no multi-purpose validator form exists (PAS-15(2)).
- cocktail/vodka helper imports and the imported-but-unused valid_before are not translated (library plumbing, not policy); no value/output/mint constraints exist in the source and none was added.

- Lane l88 r31 (2026-11-25): expiration+owner as the PAS-26 script parameters they are; datum stays unread; battery rebuilt from the original's encoding (r31-batteries/CU-021.json, 14 rows: 4 accepts + 10 rejects; Guess leg dead as instantiated — superseded r32).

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
## karda-r37 battery (CU-021-cardano-foundation-template-htlc-aiken)
- The r37 battery carries the ORIGINAL's verdict in `expect` -- 14 rows, 8 original accepts, 6 original rejects, all MATCH except disclosed DIFFs (GUESS/WITHDRAW exact; 4 disclosed DIFFs (no-datum x2, Int datum, tag-1 datum, source ignores datum, fail-closed)), 0 wrong-accepts at default and -O1.
