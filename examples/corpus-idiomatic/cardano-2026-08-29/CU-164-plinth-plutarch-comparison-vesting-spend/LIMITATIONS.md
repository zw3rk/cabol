# LIMITATIONS — CU-164-plinth-plutarch-comparison-vesting-spend

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-164-plinth-plutarch-comparison-vesting-spend.abas` with [ABAS-E2279] at line 94 (the `DIM ReleaseInputs AS Integer = Ctx.Inputs` projection; the sanctioned datum DIM above it is kept); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the release amount math plus the value/fee/output legs per the line-1 header guard, which the DIM line itself names.
- Redeemer payload (declared claim inside Release, VestingState.hs:42,70) unexposed on locked surface (ABA-20) — release arm is an unshipped REJECT record (rung b, ABA-22 record; nothing ships).
- Linear vesting arithmetic vested(t)=total*(t-start)/duration clamped [0,total] (Vesting.hs:143-153) inexpressible (not in CONTEXT-arm position: Int arithmetic spells only in legacy SELECT bodies per probe ABA-20-let-arith.abas; CONTEXT arms admit only REQUIRE legs per ABA-20-let.abas) — recorded, not rendered.
- released = totalAmount - contractAmount entitlement (Vesting.hs:213-220) needs own-input lookup (pfindOwnInput) and value/lovelace extraction — unexposed; recorded, not rendered.
- Beneficiary signer gate (Vesting.hs:199, pmustBeSignedBy) expressible (ABA-15) but recorded-not-rendered: without the declared amount it bounds nothing (CU-211/CU-017 precedent); net relation unchanged either way.
- Ada-flow equation beneAdaOut == declaredAmount + beneAdaIn - fee (Vesting.hs:243-246) needs input/output value scans and fee access — unexposed; recorded, not rendered.
- checkContractOutput continuation guard (Vesting.hs:223-238): outputs-at-address collection, exactly-one count, full-vs-partial branch, inline-datum equality — all unexposed; recorded, not rendered.
- Validity-range deviation: source defaults a non-finite lower bound to time 0 (pgetEarliestTime, Vesting.hs:123-129); locked Ctx.ValidityStart exposes no infinite/malformed-bound spelling beyond the attested finite fences (ABA-21-validity-end-fence.abas) (LD-A3) — moot under the unshipped record, recorded as deviation.
- Datum schema: USES VestingDatumV1 is a campaign stand-in (no schema products resolve at base 2c2700dc); 4-field PVestingDatum mapped to Beneficiary/StartTimestamp/Duration/Amount, PascalCased per house style.
- Source's punsafeCoerce uses and phoistAcyclic/pfix recursion plumbing are implementation details, not policy — not translated.
- Net acceptance relation (intended record, unshipped): source accepts a non-empty subset of beneficiary-signed spends on every (datum, redeemer, tx) triple.
- Route evidence (lane 99 r27, prebuilt checker): check and compile (default, -O 1) all refuse with [ABAS-E2279] at line 94; no artifact is produced. The earlier "parse check not run / A5/A6 deferred" expectation is superseded.

Lane uncertainties for the reviewer: The intended net acceptance relation is stated in the artifact comments per ABA-22 (nothing ships; see the lane-99-r27 note in the file). Rendering vs record-not-render of the expressible signer leg followed the reviewed W1 precedents CU-211/CU-017 (both render nothing when every arm fails closed); adding REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers before the SELECT CASE would leave the net relation unchanged if the controller prefers it. Parse check NOT run (lanes prohibited from running parsers/builds); only fixture/LD-A3/LD-A4-sanctioned forms are used, so expect accepted-pending-route pending the controller's parse run and the queued senior review. Reviewer token left queued; never self-accepted.

## cabol

- Own-input lookup and contract lovelace (pfindOwnInput Vesting.hs:36-43; pgetLovelaceAmount :52-64, first-entry/first-token read) inexpressible - contractAmount never formed.
- released = amount - contractAmount (:213) and releaseAmount = linearVesting - released (:214-220) inexpressible; declared == releaseAmount (:241-242) not rendered.
- Linear vesting formula (:143-153) not emitted: plain arithmetic whose only consumption is the inexpressible equality; a dead COMPUTE would misstate enforcement.
- Payment leg beneAdaOut == declared + beneAdaIn - fee (:243-246) inexpressible: no per-credential ADA sums over inputs/outputs (:67-99), no fee read (:212).
- Continuation leg (:223-238) inexpressible: no output address filtering, exactly-one count, inline-datum read-back (:131-137), or whole-record datum equality (CBL-25).
- txEarliestTime deviation: source maps non-finite validity lower bound to 0 (:123-129); locked tx-valid-from view rejects it; moot under fail-closed posture.
- Posture CBL-28(b) fail-closed: artifact accepts nothing; net acceptance relation strictly stronger than source (source conditionally accepts compliant releases).
- Datum/redeemer wire shapes pinned from sibling VestingState.hs (same repo/commit, in-session sha256 9d1a79aa...) - not covered by the row-pinned source hash.

Lane uncertainties for the reviewer: Constr tags derive from the single-constructor derives (PlutusTx.asData, DeriveAsDataStruct) and the repo's own test builders (test/Vesting/Test/Vesting.hs:64-71,118-120); the repo has no off-chain driver, so the tag-0 claim rests on standard PlutusTx encoding. Sibling module VestingState.hs (sha256 9d1a79aa...) verified this session but outside the row-pinned hash. Posture judgment: CBL-28(b) fail-closed over rung (a) because no amount bound survives translation (CU-025 precedent); a reviewer preferring CU-211's rung (a) accept-after-signature would get a strictly weaker artifact — flagged for senior review. EVALUATE MATCHING on the opaque REDEEMER linkage item follows in-wave precedents CU-204/CU-211; no FC canonical applies it to a locked-surface REDEEMER. Parser/compile not run (forbidden by the work order); controller verifies.

## cardalog

- Fail-closed posture (CLG-17b): release_schedule_honoured/1 declared with no defining clauses - validator rejects every context; net acceptance relation stronger than the source (every source-accepted spend rejected).
- Release redeemer payload decode (VestingState.hs:42; Vesting.hs:209-210) unexpressible - no redeemer-pattern clause head (CLG-09/CLG-15); _Redeemer named ignore; declaredAmount equality leg gapped.
- Own-input lovelace read contractAmount (Vesting.hs:203-208, helpers 36-44, 52-64) unexpressible - input resolution by out-ref and value extraction have no attested relation (tx_output/2 is outputs-only and pre-lock; CLG-11).
- Linear vesting formula and released/releaseAmount arithmetic (Vesting.hs:143-153, 213-220) unexpressible - multiply/subtract/integer division unattested (only CU-039's single infix + precedent, per CU-211's census).
- beneAdaOut/beneAdaIn credential-filtered lovelace folds over outputs and inputs (Vesting.hs:221-222, 67-99, 46-50) unexpressible - no enumeration-by-credential input/output relation.
- Fee read (Vesting.hs:212) unexpressible - no fee relation on the locked surface.
- checkContractOutput continuation leg (Vesting.hs:223-238, helpers 101-113, 131-137) unexpressible - outputs-at-address enumeration, count, output-datum decode, datum equality unattested.
- No tx_validity_start goal added: source states no independent time conjunct; adding a gate would both reject source-accepted pre-start continuations and express nothing the source checks (CU-154 mapping-note precedent) - disclosed decision, not silent.
- Deviation class recorded: source computes txEarliestTime = 0 on non-finite validity lower bounds (Vesting.hs:129) where tx_validity_start/2 fails outright (LD-D1); subsumed by the blanket rejection.
- Deviation class recorded: source-accepted pre-start zero-release continuations (declaredAmount = 0) are rejected under fail-closed; subsumed by the net relation (stronger).
- LD-D3 directive forms (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:113-115) are authority-sanctioned supplemental forms, not fixture-attested (CLG-12); pending-route with the whole artifact.
- Accepted-pending-route per A6: locked-form artifact; vesting_datum_v1 not yet a resolvable product at base commit (CLG-15); check route NOT run in this lane per work-order prohibition (no builds/parsers/compilers) - controller verifies.
- Source infrastructure helpers (pfix recursion, plistLength, punsafeCoerce decodes) are plumbing, not policy - not translated (no host-language code, A7).
- Row is a paired implementation (W1-selection: pick the Plutarch main source, record the Plinth twin as variant): the Plinth twin `src/Vesting/Contracts/VestingPlinth.hs` (same policy — identical `linearVesting` formula and conjuncts) is recorded as the un-translated variant.

Lane uncertainties for the reviewer: Posture call: the release equation needs multiply/divide arithmetic unattested anywhere on the surface, so rung (b) fail-closed (CU-154 precedent) rather than rung (a) signature-only, which would accept arbitrary beneficiary-signed drains. Net relation: stronger - rejects every context, including all the source accepts (the source can accept pre-start zero-release continuations with a datum-equal continuation output). pgetEarliestTime's `_ -> 0` on non-finite lower bounds (Vesting.hs:129) vs tx_validity_start/2's failure is immaterial under fail-closed but recorded. Datum module vesting_datum_v1/vesting_datum/4 per CU-041/CU-204 convention; note the locked FC01 fixture uses the same module name with a 2-field datum - sibling precedent treats these as per-contract modules. Check route not run (work order forbids builds/parsers/compilers); accepted-pending-route per A6/HARNESS baseline cited, not re-executed.

## karda

- Redeemer PRelease(declaredAmount) (VestingState.hs:42; Vesting.hs:209-210) has no carrier — no redeemer reaches the locked policy (KRD-15(4); CU-204 karda:30, CU-207 karda:31 precedent); the declaredAmount equality leg is untranslated.
- Linear vesting schedule (Vesting.hs:143-153) needs value-producing branching and multiply/divide/subtract — outside the sanctioned locked set (KRD-07, KRD-15); untranslated.
- released subtraction and fee term (Vesting.hs:212-213) need own-input lovelace and Value access (KRD-15(5)-(6)); untranslated.
- Beneficiary balance identity beneAdaOut == declaredAmount + beneAdaIn - fee (Vesting.hs:243-246) needs arithmetic plus the ADA input/output credential folds (Vesting.hs:46-99) — ledger traversal views are pre-lock only (KRD-15(5)-(6)); untranslated.
- Partial-claim continuation: outputs at the contract address, single-output count, output-datum equality (Vesting.hs:223-238, via pgetOutputsByAddress/plistLength/pgetOutputDatum) — address/output/inline-datum views unsanctioned (KRD-15(5)-(6)); untranslated.
- Time-read deviations, moot under fail-closed but recorded: source maps a non-finite lower bound to 0 (Vesting.hs:127-129) where the locked view rejects on access, and reads the raw finite bound ignoring closure where the view normalizes open t to t+1 ms.
- Datum module: VestingDatumV1 record documented in comments (tag 0; beneficiary:PubKeyHash; startTimestamp:POSIXTime; duration, amount integers per VestingState.hs:26-30) — concrete integer field spellings are the product datum library's implementation contract (CU-207 karda:50, CU-144 karda:50 precedent); recorded gap.
- PDNothing and non-Spending legs (Vesting.hs:250, 251) become combinator-owned boundary rejections — same rejection class, different mechanism; punsafeCoerce casts (Vesting.hs:128,136,174,177) are host machinery, not translated.
- Posture KRD-17(b) fail-closed: net acceptance relation strictly stronger — the artifact rejects every transaction and accepts nothing the source accepts; sibling pascard accepts with a derived strict-start guard (difference flagged in uncertainties).
- Syntax route check not run (ask forbids running parsers; route rejects locked forms at campaign base commit per style-guide verification note) — artifact is accepted-pending-route per A6, re-verify at the wave integration gate.

Lane uncertainties for the reviewer: 1) No .q datum module tree exists in the repo (find returned nothing for VestingDatumV1/*.q under karda), so the imported VestingDatumV1 module is not byte-present; the artifact follows the CU-211 convention (document the constrType record in comments, import by name) and the integration gate owns module resolution. 2) The unit's pascard sibling derived a strict-start guard and accepts (fail-open on amount/balance/continuation legs); this lane took KRD-17(b) fail-closed per the CU-211 karda precedent because the unexpressible legs are load-bearing — the unit's languages currently state different net acceptance relations, flagged for controller reconciliation. 3) No syntax check was run: the ask forbids running parsers/compilers, and the style guide's verification note records the route at the campaign base commit rejects locked forms (accepted-pending-route, A6) — not run, not passed. 4) The comparison's Plinth twin (`src/Vesting/Contracts/VestingPlinth.hs`, exporting `plinthVestingScript`) is outside this row's pinned file and was not read for translation; recorded as the row's equivalent-source variant per W1-selection (the repo's minting contracts are separate corpus rows, not a half of this comparison).

## pascard
- Lane l88 r27 (batch E3, verified centrally):
- RECORDED GAP: Vacuous (fail-closed nobody-signer posture rejects every transaction, including every source-accepted vested release); located refusal, no artifact ships
- Honest guard ReleasedAmountEqualsVestingSchedule (declared == linear-vested releaseAmount + beneficiary balance equation, Vesting.hs:205-243); own-input lookup and value scans are below the surface (gaps 6/12).
- Battery refs: r27 battery CU-164.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED: vacuity (two source-accepted vested releases, both rejected)) and CU-164.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Linear vesting schedule (mul/div/sub, style-guide gap 11) untranslated - the releasable amount is unguarded
- Release(declaredAmount) redeemer payload has a PAS-33 IntField read; the declared == releasable equality stays unwritten because value predicates cannot consume redeemer operands (= ships over bound datum/value operands); single constructor, wire-position shift free.
- Round-6 closure (r6 ruling; PAS-19 rung b): the amount/balance/continuation legs above are security-feeding and well-formed attack values are not malformed unread data, so the decoding-strictness decision does not cover them — the body carries require Context.Tx.SignedBy(nobody), where nobody is the all-zero 28-byte key hash const (satisfying it needs a key whose blake2b-224 hash is all zeros, computationally infeasible), failing every spend closed including source-valid releases; the beneficiary-signer and StartsAfter guards stay as necessary conditions
- released = amount - own-input lovelace untranslated - needs own-input lookup (pfindOwnInput) and Value access
- Exact net-balance equation beneAdaOut == declaredAmount + beneAdaIn - fee untranslated - needs lovelace scans over inputs/outputs (gaps 6/12) and the fee term
- Partial-claim continuation leg untranslated - single output at the contract address with datum equality needs own-address reference, output scans, output-datum reads (gaps 6/12)
- Fail-closed subclass: source maps a non-finite validity lower bound to t=0 and can accept negative settlements there; StartsAfter rejects those bounds
- Fail-closed subclass: source accepts non-positive-release settlements at or before startTimestamp (no amount>0 assert); the strict guard over-rejects them
- One-tick fail-open subclass: surface guard sees the effective bound (open n -> n+1 ms) while the source reads the raw Finite bound
- Source ADA scans count only PubKeyCredential outputs (pcredentialMatchesVkh, Vesting.hs:46-50); that refinement is untranslated with the value-scan gap
- Net acceptance relation: strictly stronger (fail-closed via the PasCard fail-closed idiom — the nobody signature) — no real-key transaction is accepted, so nothing the artifact accepts does the source reject, and every source-accepted release is rejected here; review sets the posture (PAS-19); the former fail-open subclasses are subsumed
- Datum field types narrowed to the evidenced surface set: PPubKeyHash -> PaymentKeyHash, POSIX timestamps as Integer milliseconds (the surface PosixTime spelling, gap 10)
- punsafeCoerce data casting and the Plinth/Plutarch comparison harness are host machinery, not translated (A7)
- Parse gate not run (ask forbids parsers/builds); controller verifies - shell-2 route-register form is expected to parse per the style guide

- Datum decoding (rec3 accepted class, lane 82): the declared `VestingDatum` record `[beneficiary; startTimestamp; duration; amount]` is wider than the two fields the body reads (`beneficiary`, `startTimestamp`). The r27 validator accepted any ledger datum of exactly that width and tag, ignoring the unread `duration` and `amount` fields entirely (same values read; the unread values are ledger-unreachable). A datum narrower or wider than declared, or with a nonzero tag, rejected at the B1 boundary. See USAGE.md (PasCard datum decoding).

Lane uncertainties for the reviewer: Ask pins no shell, so I chose PAS-17 shell 2 following same-wave siblings CU-211/CU-041 (route register, expected to parse). StartsAfter vs StartsAtOrAfter: the source has no time-fence helper, so PAS-16 does not pin it; I followed CU-211's vested>0 => t>start rationale, but this source lacks an amount>0 assert, so the guard over-rejects a non-positive-release subclass (direction documented in header). Redeemer: no enum declared, following CU-211; PAS-18 does not trigger with a single constructor (no later wire position to protect) - a reviewer could prefer declaring `type VestingRedeemer = (Release);` unused. Parse gate not run (ask forbids running parsers); route-register parse expectation is unverified by me. Source types file VestingState.hs read only for field names/types.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(beneficiary), StartsAfter(startTimestamp), SignedBy(nobody). Verdict battery pairs-3.json CU-164 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## r31 recorded-gap appendix (lane 90 r31 batch-07)

Linear-schedule and payout-scan legs: value battery CU-164-plinth-plutarch-comparison-vesting-spend.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `VestingScheduleSatisfied` at
check/compile (default and -O1) with no artifact shipped (battery
CU-164-plinth-plutarch-comparison-vesting-spend.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
