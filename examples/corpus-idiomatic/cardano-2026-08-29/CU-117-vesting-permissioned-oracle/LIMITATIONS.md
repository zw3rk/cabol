# LIMITATIONS — CU-117-vesting-permissioned-oracle

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Datum shape is strict (ADDENDUM 2): the source's OpShin attribute access ignores the Constr tag, trailing fields, and the field types of fields the arm never reads (tag-1 and 7-field datums accept on refund, as do a bytestring deadline and a Constr limit, both unread on refund), while the artifact's DIM accepts only the exact Constr 0 6-field shape with exact field types -- the two disclosed shape rows reject here, and so would unread-field mistyped datums of the same class.
- fee_address width is strict: the source types it bytes and never reads it on refund (32-byte and empty values accept), while the artifact decodes it as PaymentKeyHash (28 bytes) -- the two disclosed width rows reject here (review-r29 NOTE-ENCODER-UNREACHABLE).
- Source-identity width is strict: the source compares 27-byte source bytes by equality and accepts when the same 27 bytes sign, while the locked surface has no sub-28-byte signer width (ledger-impossible) -- the disclosed 27-byte row rejects here (scalar key-hash equality spells per probe ABA-20-keyhash-eq.abas, but sub-28-byte widths do not).
- Fee-payment leg (contract.py:70-78) inexpressible: output iteration beyond the bounded scan refuses (probes ABA-13-foreach.abas, ABA-13-foreach-ok.abas); output-address credential comparison and lovelace-amount comparison need readable outputs (outputs refuse per probe ABA-08-ctx-outputs.abas; integer comparison spells per probe ABA-20-arith-mul.abas but has no readable operands); Claim arm fails closed via REJECT after its expressible legs.
- Oracle-condition leg (contract.py:82-91) inexpressible: reference-input access refuses (probe ABA-08-ctx-inputs.abas), resolved output datum refuses (probe ABA-08-ctx-outputs.abas), PublishParams decode needs a USES schema or in-file DIM (probes ABA-03-flat-record.abas, ABA-20-infile-type.abas); the strict comparison spells (probe ABA-20-arith-mul.abas) but has no readable operands; covered by the same fail-closed REJECT.
- PublishParams oracle datum type (contract.py:25-36) has no mapping: no USES schema provides it and in-file TYPEs cannot feed a DIM (probe ABA-03-flat-record.abas); in-file TYPEs spell for WITH DATUM AS and MATCH WHEN AS (probes ABA-20-infile-type.abas, ABA-20-sha2-ok.abas); its owner/deadline fields are unused.
- Net acceptance relation: artifact strictly stronger than source (accepts strictly fewer) - Claim accepts nothing where source accepts signature+deadline+fee-paid+oracle-exceeded claims; Refund accepts exactly when source signs; unsupported redeemers reject as in source (:94-95).
- Datum fields FeeAddress/Fee/Limit are carried by the declared schema but read by no expressible statement (their consuming legs are inexpressible). (probe ABA-13-foreach.abas)
- Parse check not run - prohibited for lanes by the ask; controller owns verification (expected accepted-pending-route at base 2c2700dc per HARNESS.md).
- License unknown - no SPDX identifier claimed, recorded verbatim per the ask.

Lane uncertainties for the reviewer: License is unknown per the ask - recorded as such, with no SPDX identifier attached. The USES module name VestingParamsV1 follows the accepted CU-017 convention (EscrowDatumV1); provisioning of that schema module at verification is controller-owned. The single REJECT message names both unrendered legs because they share one CASE arm; CU-017's ladder used one REJECT per arm, so a reviewer may prefer per-leg wording. date: 2026-09-22 and lane: w1-cc-0117-adabasic are taken verbatim from the ask (CU-111 uses the same w1-cc-NNNN series). Parse check intentionally not run: the ask forbids lanes running parsers; at campaign base 2c2700dc the route rejects locked-surface forms, so expected disposition is accepted-pending-route per HARNESS.md (A5/A6) - controller verifies.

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

- No redeemer reaches the locked policy (KRD-15(4)): the Claim|Refund dispatch (contract.py:39-48,56,92) and the 'Wrong redeemer' else arm (94-95, unreachable in opshin's decoded Union) have no policy-level translation.
- Refund path dropped fail-closed: source-signed reclaim txs the source accepts (contract.py:92-93, 'Refund signature missing!') reject here.
- Fee leg inexpressible (needs TxInfo outputs view, payment-credential resolution, value lovelace lookup; contract.py:70-78): fail-closed (KRD-15(5)/(6), KRD-17(b)).
- Oracle leg inexpressible (needs reference-inputs view, reference-script/output-datum inspection, second PublishParams datum decode; contract.py:82-91, 25-36): fail-closed; PublishParams has no locked-surface home.
- Beneficiary-signature and deadline gates (61-66) are spellable but unenforced: enforcing them without the fee/oracle cores admits source-rejected fee-free claims (KRD-17(b), CU-042 posture); deadline pinned opshin-contains-inclusive (>=) for the record.
- Net acceptance relation: strictly stronger than the source - the artifact rejects every transaction (acceptance set empty; it never accepts a source-rejected or source-accepted spend).
- Datum module record owns unattested spellings (CU-144/CU-019 convention): fee_address bytes role-mapped to PubKeyHash (28-byte payment-key-hash credential, contract.py:73); fee/limit as bare arbitrary-precision integers (only PubKeyHash/POSIXTime are attested constrType field types on the locked contract).

Lane uncertainties for the reviewer: Syntax route not run: the lane ask forbids running parsers/compilers (controller verifies). Per the style guide's verification note the base-commit route rejects locked forms anyway, so A6 accepted-pending-route applies with re-verification at the integration gate. Module name VestingDatumV1 is per-unit-resolved ('resolved from the installed module set'); this unit's six-field shape needs controller reconciliation against sibling vesting units using the same module name (CU-112 two-field fixture shape, CU-204 three-field). Lane id w1-cc-0117-karda per KRD-19(2); header date is the ask-pinned 2026-09-22. Source `validator` compiles for spending purpose in opshin; purpose recorded as spending.

## pascard
- Lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): the Refund arm is kept exact — SignedBy(datum.source) over the 6-field VestingParams datum in the opshin 0.14.0 / pycardano 0.9 wire shape — and the Claim arm is dropped fail-closed (no constr-0 branch), including the oracle reference-input leg. Datum strictness disclosed: the typed decode rejects the 7-field datum the source accepts by index (source reads datum.source without an arity check, contract.py:93). Battery r32-batteries/CU-117.json value-proves 7/7 non-Claim rows plus 2 FAILCLOSED rows (source-accept full-valid Claim; 7-field-datum strictness) at default and -O1 with the pinned pluc. Rows: acc-refund-source-signed, acc-refund-source-among-signers, rej-refund-beneficiary-signed, rej-refund-unsigned, rej-redeemer-constr2, FAILCLOSED-strict-decode-refund-7field-datum, rej-mint-purpose-twin (7 non-Claim) plus FAILCLOSED-claim-full-valid, rej-claim-no-oracle (2 Claim).
- Lane l88 r27 (batch F1, verified centrally):
- (retired form, superseded r32) RECORDED GAP: Fail-open (Claim accepts beneficiary-signed/deadline-passed/fee-paid claims with no oracle reference input satisfying info > limit); located refusal, no artifact ships
- Claim honest guard OracleReferenceInputExceedsLimit: reference-input scan for SomeOutputDatum PublishParams with info > datum.limit (contract.py:82-91) - no reference-input access, no loops, no Option/datum handling (PAS-15(6)/(8))
- Refund arm exact and unchanged (SignedBy(source)).
- (shipped r32 form) the r32 instance keeps the Claim arm but rejects every Claim spend fail-closed; the source-accepted full-valid claim (beneficiary-signed, deadline-passed, fee-paid, oracle info 100>50, contract.py:61-91) has no artifact accept leg (battery row FAILCLOSED-claim-full-valid).
- Battery refs: CU-117.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-117.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED)

- Oracle leg (contract.py:82-91) dropped: no reference-input/other-input access, no loops (PAS-15(6)), no Option/SomeOutputDatum (PAS-15(8)); PublishParams (25-36) undeclared.
- Net acceptance relation (battery r32-batteries/CU-117.json, 9 rows): Refund arm exact — original and artifact agree on all 4 Refund rows (acc-refund-source-signed, acc-refund-source-among-signers accept; rej-refund-beneficiary-signed, rej-refund-unsigned reject); Claim arm fail-closed — no Claim accept row exists (rej-claim-no-oracle and FAILCLOSED-claim-full-valid both reject, including the source-accepted full-valid claim); unknown redeemer rejects as source (rej-redeemer-constr2).
- fee_address stays Bytes in the artifact VestingParams record (artifact line 63): the source fee_address ranges over every payment credential hash incl. script credentials — a recorded narrowing of the fee-recipient class.
- Fee leg unrendered (no ValuePaidToAtLeast ships): the source's two asserts (fee address present in outputs; that output's pure-lovelace portion >= fee, contract.py:73-78) have no artifact leg; the battery carries no fee-payment accept row.
- Datum field limit kept declared but unread (its only use was the dropped oracle leg) to preserve datum shape — CU-041 precedent.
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
