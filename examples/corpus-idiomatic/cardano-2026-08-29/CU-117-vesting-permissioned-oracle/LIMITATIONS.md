# LIMITATIONS — CU-117-vesting-permissioned-oracle

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3a re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Vesting SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering. The v0.1.0 closed-world spelling (`USES VestingParamsV1`, Claim failing closed) is retired.
- Datum and redeemer: `TYPE VestingParams CONSTR 0 OPEN` carries the six fields of contract.py:17-22 (key hashes and the fee address as `ByteString`, as the source types them as bytes). Wave 3d-3: the source reads the redeemer by its constructor tag only (`isinstance`, contract.py:39-48, 56, 92) and the datum fields by position with no tag or arity check (contract.py:5-22, 93), so the artifact dispatches `SELECT CASE UN_CONSTR_TAG(RawR)` on the raw redeemer (tag 0 Claim, tag 1 Refund, any other tag or a non-constructor redeemer rejects, contract.py:94-95) and retags the positional datum fields into `VestingParams` with `CONSTR_DATA(0, UN_CONSTR_FIELDS(RawD))` (the CU-112 idiom). A missing datum rejects, as the source's V3 wrapper does.
- Claim is fully executable: the beneficiary is among the signers (contract.py:61-63); `VALIDITY_STARTS_AT_OR_AFTER(Ctx.Validity, Deadline)` stands for `contains(make_from(deadline), valid_range)` (contract.py:64-66), so an unbounded lower bound rejects; a `FOR EACH Out IN Ctx.Outputs` fold finds an output whose key or script credential hash equals `FeeAddress` with `Out.Lovelace >= Fee` (contract.py:70-78; one output must carry the whole fee); a `FOR EACH Ref IN Ctx.RefInputs` fold needs a reference input with `NoRefScript` and an inline datum decoded as `PublishParams` with `Info > Limit` (contract.py:82-91). The ledger shapes of a reference input's resolved output (Maybe script hash, OutputDatum) are declared as in-file `TYPE`/`CHOICE`s decoded from the opaque input.
- The unread PublishParams fields `Owner` and `Deadline` are typed `Data`, so only `Info` is decoded, as the source reads only `oi.info` (contract.py:89); the battery feeds an oracle with an integer owner and a bytes deadline and the verdict matches the source. The datum's own unread fields decode lazily in the same way: a refund over a datum with a bytes deadline accepts (contract.py:21,93).
- Wave 3d-3 state: FAITHFUL. 44-row dual-verdict battery at default and -O1 (approved pluc, default and -O1 agree): 20 accept/accept, 24 reject/reject, 0 disclosed. A datum of Constr tag 1, a seven-field datum, a Refund redeemer with an extra field and a Claim redeemer with an extra field all accept exactly as the source does (OpShin `isinstance` reads the constructor tag only, contract.py:39-48, 56, 92; attribute access reads the datum fields by position, contract.py:5-22, 93). The three formerly disclosed rows (datum tag 1, Refund redeemer with a field, Claim redeemer with a field) are closed.
- Not tested: the `contains` interval helper is imported from `opshin.ledger.interval` and is outside the fetched bytes. The battery therefore uses only lower bounds whose containment is the same under every reading (finite at or past the deadline, closed or open at the deadline itself, below the deadline, unbounded). An open lower bound at deadline-1 reads as a lower bound of the deadline under the normalised fence but is not a battery row.
- Every other purpose rejects (a spending validator only; contract.py:51-55).

## cabol

- Claim fee leg (some output to fee_address with lovelace >= fee; contract.py:70-78) inexpressible: needs context-list scan beyond VALIDATE SIGNATURE (CBL-25 gap), payment-credential union (PubKeyHash Constr 0 / ScriptHash Constr 1) has no single-TAG spelling, and lovelace sits in Map-kind Value with no locked reader — claim arm fails closed after expressible checks (CBL-28 rung b).
- Claim oracle leg (reference input with NoScriptHash + inline PublishParams datum whose info > limit; contract.py:82-91) inexpressible for the same scan/union reasons — covered by the same fail-closed REJECT BECAUSE "FEE AND ORACLE CONDITION CANNOT BE VERIFIED"; source literals 'Fee address not found in outputs!', 'Fee too small!', 'Claim condition not met!' have no direct counterpart.
- Net acceptance relation: CLAIM strictly stronger than source (rejects even source-valid claims); REFUND identical (source signature, no deadline — matches contract.py:92-93); unknown redeemer identical (reject, contract.py:94-95); artifact never accepts a tx the source rejects, so value is never stranded (publisher can always refund).
- FEE-ADDRESS declared PIC X(28) USAGE BYTE-STRING (credential-hash width): a fee_address of any other length rejects at decode instead of failing the fee scan — same net reject, different path; the source type is unbounded bytes.
- FEE-AMOUNT and ORACLE-LIMIT are declared to preserve the Constr 0 datum shape but read by no statement, since the legs they gate fail closed.
- Oracle PublishParams shape (contract.py:25-36) is documented in the banner only; reference inputs remain opaque FILLER (marked '> reference inputs (gap)').
- Nullary WHEN CONSTR n () bind form and redeemer EVALUATE MATCHING provenance is repo test fixtures + accepted CU-005 (CU-005 LIMITATIONS:31,36 records the same), not the canonical FC set or LOCK.
- Banner lane token is w1-cc-0117-cabol exactly as the work order mandates; CBL-30(2) would prescribe wave-cu-117-…-cabol — ask value wins, flagged for the controller.

Lane uncertainties for the reviewer: Parser/compile NOT run — the ask forbids builds/parsers (controller verifies); per style-guide A6, locked forms are expected to be rejected by today's pre-lock route anyway. Reviewer should confirm the posture call: I took CBL-28 rung (b) fail-closed for the claim branch (fee+oracle legs authorize unverified transfers if dropped); accepted pilot CU-005 instead used rung (a) drop-and-disclose on similar legs, so the two precedents diverge and this is my one judgment call. Nullary `WHEN CONSTR n ()` and EVALUATE MATCHING on the untyped REDEEMER rest on repo test fixtures (blaster_redeemer_*, ux_evaluate_matching_binders.cabol) plus accepted CU-005, not LOCK/FC set. FEE-ADDRESS pinned to PIC X(28): a non-28-byte fee_address rejects at decode where the source fails at policy — same net reject. Lane token is the ask-mandated `w1-cc-0117-cabol`, though CBL-30(2) prescribes `wave-<unit-slug>-cabol`.

## cardalog

- Oracle-permission leg (contract.py:82-91) inexpressible - no reference-input relation, resolved-output datum access, or PublishParams decode on the surface; carried by clauseless oracle_info_exceeds(TxInfo, Limit) so the claim arm rejects all; net acceptance relation: strictly stronger than source (refund arm identical), matching the adabasic sibling and diverging from the pascard sibling's fail-open drop.
- tx_redeemer_constr/1 (dispatch) and tx_output/2 (fee leg) are pre-lock FC05-attested only, pending-route (CLG-08/09/11); no output traversal bound exists on the surface.
- fee_address source-typed bytes narrowed to payment_key_hash - a script-hash fee credential falls outside the typing (grounded by pinned driver claim.py:41-43; same narrowing as the pascard sibling).
- tx_validity_start/2 maps an open lower bound L to L+1, so open@(deadline-1) is accepted where opshin contains() rejects - 1 ms locked-surface slack, same record as CU-112.
- Datum module vesting_params_v1 and cardano_plutus_v3 are named locked-surface imports but not resolvable products at the base commit - artifact is accepted-pending-route (A6, CLG-15).
- PublishParams (oracle datum type, contract.py:25-36) is not declared as a schema; its only consumer is the gapped oracle leg.
- Assert message strings (source lines 63, 66, 77-78, 91, 93, 95) and the opshin.ledger.interval import have no on-chain counterpart / are library plumbing - dropped/folded, no policy effect.
- LD-D3 directive forms for local helper declarations are authority-sanctioned supplemental, not fixture-attested (CLG-12).

Lane uncertainties for the reviewer: The INCLUSIVE make_from/contains reading rests on CLG-16's binding by-helper pin and the CU-112 r1-ACCEPT precedent: the pinned repo does not vendor the opshin library (only requirements.txt), so I could not read interval.py this session. Whether the checker would demand a traversal_bound for the tx_output/2 enumeration is unresolved - only signatories_of(1) for tx_signer/2 is attested; CU-040 shipped tx_output goals with no output bound and I follow it. The posture split across siblings is a judgment under CLG-17: cardalog and adabasic fail the claim arm closed, pascard drops the oracle leg fail-open; the controller may reconcile the unit. No compiler/check route was run, per the work order (controller verifies); the artifact is locked-form, which today's route rejects anyway (A6).

## karda

- Wave 3d-3 continuation 2: `PlutusV3.spending[`data; `data; vest]`. The datum (VestingParams: source, beneficiary, fee_address, fee, deadline, limit, contract.py:4-22) and the redeemer (ClaimRedeemer = Constr 0, RefundRedeemer = Constr 1, :39-48) are read as raw Data the way the source's positional casts read them (type_impls.py:596-611): the redeemer by its constructor tag only (`PlutusV3.unConstrTag`), the datum fields by position only when the arm reads them, with no tag check and no arity check. The earlier refusal (a locked-surface `ClaimRedeemer` dispatch with no redeemer view) is retired.
- Refund (tag 1, :92-93): the source key (field 0, bytes) is among the signatories and no other field is read (rows refund-ok, refund-nosig, refund-signed-by-beneficiary-only, refund-ignores-claim-legs, refund-short-datum-reads-only-source).
- Claim (tag 0, :56-91): the beneficiary (field 1) signed; the validity range is contained in `make_from(deadline)` (field 4), read from the raw interval (`tx.validity`, interval.py:46-83): a NegInf lower bound rejects, a PosInf lower bound is accepted, and a Finite lower bound `t` is accepted if and only if `t >= deadline` for a closed and for an open bound alike (rows claim-early, claim-closed-at-deadline, claim-open-lower-at-deadline, claim-open-lower-before-deadline, claim-neginf-lower, claim-posinf-lower). Some output pays the fee address (field 2 equals the payment credential hash of an output, key or script credential alike) at least `fee` lovelace (field 3, :70-78; rows claim-nofee, claim-fee-exact, claim-fee-second-output-enough, claim-fee-script-credential, claim-fee-paid-elsewhere, claim-fee-no-outputs, claim-fee-big-elsewhere-small-at-fee). Some reference input without a reference script (`tx.ref.rscript`) and with an inline datum (`tx.ref.dkind`) has an integer third field above `limit` (field 5, :82-91; rows claim-oracle-info-at-limit, claim-oracle-info-above-limit, claim-oracle-second-ref-good). A qualifying reference input whose datum has no integer third field aborts the read and rejects, as the source's positional read does (rows claim-oracle-malformed-ref-datum-aborts, claim-oracle-info-is-bytes); reference inputs with a script, a datum hash or no datum are skipped before their datum is read (rows claim-oracle-ref-has-script, claim-oracle-ref-datum-hash, claim-oracle-ref-no-datum, claim-oracle-scripted-ref-with-bad-datum-skipped).
- Any other redeemer tag or a non-constructor redeemer rejects (:94-95, rows bad-redeemer-tag2, redeemer-not-constr), as do other purposes and a spend without a datum (:51-55, rows minting-purpose, spend-without-datum). The datum is read from the ScriptInfo; the source resolves it from the own input; the ledger fixes both to the same datum. Not battery-witnessed and not claimed: a Claim or Refund redeemer that carries fields (the source's isinstance reads the tag only) and an own TxOutRef absent from the inputs.
- Claim: FAITHFUL (44-row battery: 19 original accepts, 25 original rejects, 44 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc). Rows: 44 tested.

Off-wire datum shape Constr 0 [B, B, B, I, I, I] (tag-0): the source accepts it and the artifact accepts it (verdicts match); rows claim-datum-other-tag.

Off-wire datum shape Constr 953126395 [B] (tag-953126395): the source accepts it and the artifact accepts it (verdicts match); rows refund-short-datum-reads-only-source.

Off-wire datum shape Constr 953126395 [B, B, B, I, B, I] (tag-953126395): rejected on both sides (verdicts match); rows claim-deadline-bytes-with-posinf.

Off-wire datum shape Constr 953126395 [B, B, B, I, I] (tag-953126395): rejected on both sides (verdicts match); rows claim-datum-limit-missing.

Off-wire datum shape Constr 953126395 [B, B, B, I, I, I, I] (tag-953126395): the source accepts it and the artifact accepts it (verdicts match); rows claim-datum-extra-field.

Off-wire datum shape Constr 953126395 [B, I, B, I, I, I] (tag-953126395): rejected on both sides (verdicts match); rows claim-datum-beneficiary-int.

## pascard
- Lane w3d2 (FAITHFUL, Wave 3d-2 cross-language parity, following the cardalog FAITHFUL cell): the r32 PARTIAL form is retired. elif RefundRedeemer: assert datum.source in signatories (contract.py:92-93). The artifact requires SignedBy(ctx.TxInfo, D.source) (rows refund-ok, refund-fee-address-27-bytes, refund-nosig, refund-signed-by-beneficiary-only), and the Claim arm (contract.py:56-91) is now expressed: beneficiary signed (contract.py:61-63; rows claim-honest, claim-nosig), validity lower bound at or after the deadline (contract.py:64-66; row claim-early), the fee scan over the outputs (contract.py:70-78; rows claim-honest, claim-nofee), and the oracle permission over the reference inputs (contract.py:82-91; rows claim-honest, claim-oracle-info-below-limit, claim-no-reference-inputs). Off-shape redeemers and non-spending purposes reject exactly like the source (contract.py:94-95, contract.py:51-55; rows bad-redeemer-tag2, minting-purpose). Battery r37-batteries/CU-117.json value-proves 12/12 rows at default and -O1 with the pinned pluc (3 accepts, 9 rejects, zero disclosed divergences). Disclosed out-of-battery corners (shared with the cardalog FAITHFUL cell): the effective-bound fence reads an open lower bound at deadline-1 as passing (ledger-unreachable 1 ms slack); the typed decode rejects the 7-field datum the source accepts by index (contract.py:93); the NoScriptHash conjunct on the oracle output has no surface probe (every battery reference input is script-less).
- (retired form, superseded w3d2) Lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): the Refund arm is kept exact — SignedBy(datum.source) over the 6-field VestingParams datum in the opshin 0.14.0 / pycardano 0.9 wire shape — and the Claim arm is dropped fail-closed (no constr-0 branch), including the oracle reference-input leg. Datum strictness disclosed: the typed decode rejects the 7-field datum the source accepts by index (source reads datum.source without an arity check, contract.py:93). Battery r32-batteries/CU-117.json value-proves 7/7 non-Claim rows plus 2 FAILCLOSED rows (source-accept full-valid Claim; 7-field-datum strictness) at default and -O1 with the pinned pluc. Rows: acc-refund-source-signed, acc-refund-source-among-signers, rej-refund-beneficiary-signed, rej-refund-unsigned, rej-redeemer-constr2, FAILCLOSED-strict-decode-refund-7field-datum, rej-mint-purpose-twin (7 non-Claim) plus FAILCLOSED-claim-full-valid, rej-claim-no-oracle (2 Claim).
- Lane l88 r27 (batch F1, verified centrally):
- (retired form, superseded r32) RECORDED GAP: Fail-open (Claim accepts beneficiary-signed/deadline-passed/fee-paid claims with no oracle reference input satisfying info > limit); located refusal, no artifact ships
- (retired form, superseded w3d2) Claim honest guard OracleReferenceInputExceedsLimit: reference-input scan for SomeOutputDatum PublishParams with info > datum.limit (contract.py:82-91) - no reference-input access, no loops, no Option/datum handling (PAS-15(6)/(8))
- Refund arm exact and unchanged (SignedBy(source)).
- (retired form, superseded w3d2) (shipped r32 form) the r32 instance keeps the Claim arm but rejects every Claim spend fail-closed; the source-accepted full-valid claim (beneficiary-signed, deadline-passed, fee-paid, oracle info 100>50, contract.py:61-91) has no artifact accept leg (battery row FAILCLOSED-claim-full-valid).
- Battery refs: CU-117.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-117.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED)

- (retired form, superseded w3d2) Oracle leg (contract.py:82-91) dropped: no reference-input/other-input access, no loops (PAS-15(6)), no Option/SomeOutputDatum (PAS-15(8)); PublishParams (25-36) undeclared.
- (retired form, superseded w3d2) Net acceptance relation (battery r32-batteries/CU-117.json, 9 rows): Refund arm exact — original and artifact agree on all 4 Refund rows (acc-refund-source-signed, acc-refund-source-among-signers accept; rej-refund-beneficiary-signed, rej-refund-unsigned reject); Claim arm fail-closed — no Claim accept row exists (rej-claim-no-oracle and FAILCLOSED-claim-full-valid both reject, including the source-accepted full-valid claim); unknown redeemer rejects as source (rej-redeemer-constr2).
- fee_address stays Bytes in the artifact VestingParams record (artifact line 63): the source fee_address ranges over every payment credential hash incl. script credentials — a recorded narrowing of the fee-recipient class.
- (retired form, superseded w3d2) Fee leg unrendered (no ValuePaidToAtLeast ships): the source's two asserts (fee address present in outputs; that output's pure-lovelace portion >= fee, contract.py:73-78) have no artifact leg; the battery carries no fee-payment accept row.
- (retired form, superseded w3d2) Datum field limit kept declared but unread (its only use was the dropped oracle leg) to preserve datum shape — CU-041 precedent.
- deadline POSIXTime -> Integer field, no PosixTime type (PAS-15(10), no unit conversion); assert message strings dropped (PAS-15(4)); opshin.ledger.interval import not translated (library plumbing).
- No source params exist in the source (datum-configured design); no key hashes invented — source/beneficiary/fee_address remain datum fields.

Lane uncertainties for the reviewer: Parse gate NOT run: the ask forbids running parsers/builds; the controller must run `dune exec pascard -- parse <artifact>`. The shell-2 + case-dispatch combination follows ten accepted W1 siblings (CU-030/031/037/038/039/040/021/022/204/207, grep-verified), but I could not execute the parse myself. ValuePaidToAtLeast's exact lowering (recipient matched by key hash vs full payment credential, amount = pure lovelace) was checked only by reading route-register usage (FC05:19, CU-005:57, src/pascard/parser.mly:2759), not by compiling; if it matches key-hash addresses only, a script-credential fee payout would reject where the source accepts. Header date 2026-09-22 taken from the ask (today is 2026-09-23). Lane id w1-cc-0117-pascard taken from the ask verbatim.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(beneficiary), StartsAtOrAfter(deadline), SignedBy(source); 2-arm constr dispatch. Verdict battery pairs-4.json CU-117 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 18 contexts.

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- adabasic #2: - Oracle-condition leg (contract.py:82-91) inexpressible: reference-input access, resolved output datum, PublishParams decode, and strict info > limit comparison unexposed (ABA-20); covered by the same fail-closed REJECT.
- cabol #2: - Claim oracle leg (reference input with NoScriptHash + inline PublishParams datum whose info > limit; contract.py:82-91) inexpressible for the same scan/union reasons — covered by the same fail-closed REJECT BECAUSE "FEE AND ORACLE CONDITION CANNOT BE VERIFIED"; source literals 'Fee address not found in outputs!', 'Fee too small!', 'Claim condition not met!' have no direct counterpart.
- cabol #6: - Oracle PublishParams shape (contract.py:25-36) is documented in the banner only; reference inputs remain opaque FILLER (marked '> reference inputs (gap)').
- cardalog #1: - Oracle-permission leg (contract.py:82-91) inexpressible - no reference-input relation, resolved-output datum access, or PublishParams decode on the surface; carried by clauseless oracle_info_exceeds(TxInfo, Limit) so the claim arm rejects all; net acceptance relation: strictly stronger than source (refund arm identical), matching the adabasic sibling and diverging from the pascard sibling's fail-open drop.
- karda #4: - Oracle leg inexpressible (needs reference-inputs view, reference-script/output-datum inspection, second PublishParams datum decode; contract.py:82-91, 25-36): fail-closed; PublishParams has no locked-surface home.
- pascard #1: - Oracle leg (contract.py:82-91) dropped: no reference-input/other-input access, no loops (PAS-15(6)), no Option/SomeOutputDatum (PAS-15(8)); PublishParams (25-36) undeclared.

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
- Class: PARTIAL (was RECORDED-GAP E3013), rows=8 accepts=1/2 rejects=6/6 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-117-vesting-permissioned-oracle_battery.py (verify 8-row table).
- Change: sibling vesting_params_v1 installed (E3102 retired); E3013 carried as loud-empty body; refund leg exact.
- Disclosure: claim leg fail-closed on the oracle ref-input datum scan (row 3). CAP-REFERENCE-INPUTS + CAP-DATUM-SCHEMA-MODULE + CAP-SIGNER-TYPED-DATUM-FIELD retired.

## r34 battery appendix (lane 90 r31, recorded gap)

- Value battery r34-batteries/CU-117-vesting-permissioned-oracle.prefail.log run against the pre-gap in-repo form: CLAIM-NOT-VERIFIED at default and -O1 (the gap proof; the pre-gap form rejected every spend (0b), including the source-signed Refund the source accepts).
- Converted form refuses: r34 battery r34-batteries/CU-117-vesting-permissioned-oracle.log (expect_compiles false, refusal KARD-E2905 unknown function `VestingClaimFeeAndOracle`) CLAIM-VERIFIED; no artifact ships at check/compile default/-O1.
- Missing surface: output/reference-input/datum traversal (fee output, oracle ref datum).
