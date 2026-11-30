# LIMITATIONS — CU-042-cardano-foundation-template-vesting-scal

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r27 B2): this unit ships no artifact; check and compile (default and -O1) refuse with [ABAS-E2206] at line 90 (`DIM Requested AS Integer = Ctx.Redeemer`); the gap needs a source guard per the arm-level RECORDED GAP comment.
- Diagnostic-vs-capability note: the diagnostic is a type refusal (`Ctx.Redeemer` has type ScriptContext, not Integer); the gap is the redeemer-payload Action(amount) binding per the header and arm-level RECORDED GAP comment.
- Recorded gap (ABA-22 rung b): no spend is expressible; the unit ships nothing, so no reject-all posture is deployed and nothing is accepted, rejected, or fail-closed by it (the source accepts correctly-formed vested withdrawals).
- Redeemer payload Action.amount unreadable (ABA-20 redeemer-binding gap): requestedAmount > 0 (:51) and the vested-amount bound (:78-81) are unenforced and ride in the rejected remainder.
- Linear-vesting arithmetic (initialAmount*(t-start)/duration, :124-131) has no spelling as a datum-field formula (LET plus Int arithmetic spells over literal operands, probe ABA-20-let-arith.abas): released/availableAmount (:70-72) untranslatable.
- Single-vesting-input double-satisfaction guard (:59-62, findOwnInputsByCredential length) inexpressible (no input scanning or list length). (probe ABA-08-ctx-inputs.abas)
- Beneficiary ada conservation incl. tx fee (:85-97) inexpressible (no output scanning, value, or fee access). (probe ABA-13-foreach.abas)
- Continuing-output legs (:99-121): exactly-one contract output, address pin, whole-value preservation, OutputDatum preservation — all inexpressible (no output/datum/value inspection). (probe ABA-08-ctx-outputs.abas)
- No standalone time leg spelled: source time enters only via the prorated arithmetic, so no faithful Ctx.ValidityStart comparison exists (spelling one would tighten without grounding — e.g. it would reject the source-accepted withdraw-the-excess-before-start case).
- Boundary strengthening: source getValidityStartTime maps an unbounded range to BigInt(0) (Contexts.scala:1175-1178); surface Ctx.ValidityStart rejects instead (LD-A3).
- USES ConfigV1 / type Config / local VestingConfig are campaign datum-module stand-ins (no schema products resolve at this base); deliberately distinct from sibling CU-041's VestingDatumV1.
- Expressible signature leg spelled before the unreached REJECT (rung-a default) rather than CU-040's comment-only style; semantically inert, disclosed in comments.
- Source inline error-string vals (:134-144) collapse to the two quoted REJECT messages ("withdrawal cannot be verified", "unsupported redeemer") per the ABA-22 house pattern; error strings carry no acceptance semantics — policy content preserved in the reject-all posture.
- Parse route (dune exec adabasic -- parse) NOT run — prohibited for this lane (controller verifies); artifact stands accepted-pending-route per checklist A5/A6.

Lane uncertainties for the reviewer: CASE-label semantics on a FIELD-ED constructor are unattested: the recorded file treats CASE Action as tag discrimination only (LD-A4 sanctions the shape; payload/type-check behavior unknown) — sound here because every branch ends in its REJECT statement below the check refusal (unreached). Whether the reviewer prefers CU-040's comment-only style for expressible-but-insufficient legs over my spelled REQUIRE before the unreached REJECT is a judgment call; the REQUIRE is semantically inert (check refuses first; the unit ships nothing) and flagged in comments. The getValidityStartTime BigInt(0)-sentinel vs rejecting-ValidityStart divergence is derived from the pinned copy's own match arm. Parse route not run (lane prohibition); A5/A6 route verification is controller-owned.

## cabol

- Own-input location by txOutRef (VestingValidator.scala 53-54) untranslated: needs input-list scan plus outref record equality (CBL-25: no list-length intrinsic, no whole-record equality).
- Double-satisfaction guard — exactly one vesting input at the contract credential (59-62) untranslated: needs credential-scoped input scanning and list counting.
- contractAmount = own input lovelace (64) untranslated: no value/lovelace extraction intrinsic on this surface.
- Own-outputs collection (66) untranslated: same input/output scanning gap.
- released/availableAmount (70-72) untranslated: depends on contractAmount; linearVesting (124-131) is arithmetic-expressible in isolation but has no reachable gate here.
- requestedAmount <= availableAmount (78-81) fail-closed: REJECT BECAUSE "AVAILABLE VESTED AMOUNT NOT VERIFIABLE" (CBL-28 rung b).
- Beneficiary lovelace conservation incl. fee (83-97) untranslated: needs input/output scanning, value sums, and fee binding; unreachable behind the fail-closed reject.
- Full-withdrawal branch requested == contractAmount (99) untranslated: equality against the unavailable contractAmount.
- Continuing-output legs (101 exactly-one output, 108 address pin, 113-116 full-value preservation incl. native tokens, 118-121 inline-datum preservation) untranslated: no output scan, address/value comparison, or whole-record datum equality; unreachable behind the fail-closed reject.
- Redeemer amount binds to PIC S9(18) USAGE COMP-5 vs source unbounded BigInt Lovelace: amounts beyond 18 digits cannot bind (total lovelace supply ~4.5e16 fits; theoretical).
- Net acceptance relation: artifact accepts nothing — strictly stronger than the source (reject-all posture, CBL-28; CU-017 adabasic shape).
- No ACCEPT statement exists: every path terminates in REJECT BECAUSE — there is no accepting path, stated in the banner.

Lane uncertainties for the reviewer: Parser deliberately NOT run (lane law forbids builds/parses; controller verifies; A6 expects locked-surface forms to fail the pre-lock route anyway). REJECT treated as terminal, inferred from canonical guard shapes (FC03:63-67, FC04) and CU-022; even if it were not, every path ends at a REJECT so no fall-through accept arises. Scalus Action assumed to encode as Constr 0 [amount] (single case class deriving ToData) — the same reading CU-022 applied to Scalus case classes. The source's getValidityStartTime lower-bound reading is left unpinned because no time verb is used (CBL-27 not implicated): the vesting schedule only feeds the untranslated amount gate. Header date pinned to 2026-09-22 per the ask, not today (2026-09-23).

## cardalog

- Redeemer decode gap: Action(requestedAmount) (source line 49) has no locked-surface form (redeemer-pattern heads unattested, CLG-09/CLG-15); _Redeemer is a named ignore whose schema position is still checked.
- requestedAmount > 0 (line 51) unspelled: depends on the redeemer decode.
- Withdrawal cap requestedAmount <= linearVesting(t) - released (lines 70-72, 78-81) unspelled: needs the spent input's lovelace (line 64) and integer * - / arithmetic, neither attested on the locked surface.
- Double-satisfaction guard, exactly one own-credential vesting input (lines 59-62) unspelled: no input enumeration by credential; count/2 is pre-lock only (CLG-11).
- Beneficiary lovelace accounting adaOut === requested + adaIn - fee (lines 83-97) unspelled: needs input/output enumeration by credential, value extraction, and fee access.
- Partial-withdrawal continuation legs (lines 101-121): exactly one contract output, continuing address incl. staking credential, whole-value preservation incl. native tokens, and inline-datum equality all unspelled (no output scanning, value ops, or whole-term equality).
- Own-input location by txOutRef and its address read (findOwnInputOrFail/contractAddress, lines 53-54) unspelled: no input-list scan / record equality.
- Own-output collection by credential (findOwnOutputsByCredential, line 66) unspelled: no output enumeration.
- Full-vs-partial branch requestedAmount === contractAmount (line 99) unspelled: both operands are recorded gaps; the partial legs are recorded above.
- Derived strict time gate From > StartTimestamp is not a literal source comparison: for duration > 0 it follows from linearVesting = 0 at t <= start (lines 124-131; the final arm computes initialAmount * 0 / duration, line 130), requestedAmount > 0 (line 51), and released >= 0 (continuation invariant, lines 113-116); for duration <= 0, max = startTimestamp + duration (line 126) is <= startTimestamp, so at t = startTimestamp the second arm (timestamp >= max, line 128) returns initialAmount and the line-130 arm is never reached. The artifact rejects every t <= startTimestamp, i.e. it is stronger on two source-accepted corners: the surplus corner (contractAmount > initialAmount, released < 0) at t <= start, and the duration <= 0 corner (a positive, up to full, withdrawal at t = startTimestamp on a normal released = 0 datum).
- 1 ms open-bound slack (CU-112 class): tx_validity_start/2 maps an open lower bound L to L+1 (LD-D1); a raw open bound at exactly startTimestamp passes here where the source's t = start computes linearVesting 0.
- Datum module vesting_config_v1 / vesting_config/4 (source field order; beneficiary typed as payment key hash, times/amount as integers) is a named import only - not a resolvable product at the base commit; accepted-pending-route (A6, CLG-15).
- Source error strings (inline vals, lines 134-144) dropped: both surfaces reject without a message channel.
- Net acceptance relation: neither weaker nor stronger - weaker on the post-start class (any beneficiary-signed, start-passing spend accepted where the source caps the amount, guards single-input spends, pins beneficiary balance and continuation), stronger on the pre-start class (the source can accept at t <= start only on the two corners above: surplus released < 0 at t <= start; duration <= 0 at t = startTimestamp - this artifact rejects every t <= start).

Lane uncertainties for the reviewer: 1. Whether Scalus getValidityStartTime normalizes an open validity lower bound (L vs L+1) decides if the 1 ms slack at t = startTimestamp is a real divergence or only the CU-112-class theoretical one; not decidable from the pinned source file. 2. Unit-level posture divergence: the sibling CABOL artifact is fail-closed (reject-all) while PasCard and this cardalog artifact translate the expressible subset with the derived strict start gate; per-language ladder outcomes, left for controller reconciliation (CLG-18). 3. The derived gate is a judgment call: sound in the released >= 0 normal class, rejects the source-accepted surplus corner; a stricter CLG-17(b) reading could demand fail-closed since the inexpressible residue authorizes unverified transitions. 4. Datum module name vesting_config_v1 is convention-derived (source class Config, package vesting); config_v1 is the alternative reading.

## karda

- Redeemer Action(amount) has no locked-surface counterpart (spendingValidator passes no redeemer; KRD-15-class gap): NonPositiveAmount, AmountExceedsAvailable, BeneficiaryOutputMismatch and the full/partial withdrawal branch are untranslatable.
- Ledger traversal views (own inputs/outputs by credential, lovelace extraction, tx fee, output value/datum inspection) are unsanctioned on the locked surface: the MultipleVestingInputs double-satisfaction guard, contractAmount/contractOutputs, and the continuing-output address/value/datum pins (ContinuingAddressMismatch, ContinuingValueMismatch, InvalidDatum, NotExactlyOneContractOutput) are untranslatable.
- No branching construct on the locked surface (KRD-07): the requestedAmount === contractAmount full-drain fast path cannot be spelled.
- linearVesting arithmetic with division is outside the sanctioned expression set (KRD-15): the schedule is documented in comments, never computed; the source has no bare validity fence, so no KRD-16 strict/inclusive time mapping applies to this artifact.
- Posture KRD-17(b) fail-closed: policy is constant 0b and never admits; net acceptance relation vs source is strictly stronger (rejects every transaction); signature and start-fence legs are individually spellable but enforcing them alone admits source-rejected spends, so none is enforced.
- Datum module VestingConfigV1 is referenced by import-contract (EscrowDatumV1 pattern, shape documented in the header), not defined in this artifact - one-file lane interlock I-6.
- No compiler/parser syntax check run (lane law forbids builds/parsers in this lane); the base-commit route rejects locked forms per karda.md verification note, so verification is A6 accepted-pending-route at the controller's integration gate.

Lane uncertainties for the reviewer: W1-selection.md:64 labels CU-042 'Scalus twin of pilot SMOKE CU-041 - same owner-clawback / beneficiary-after-lock_until shape', which does not match the hash-verified source (no clawback; linear schedule, redeemer amount, double-satisfaction guard, beneficiary accounting instead). I translated the file itself. The fail-closed posture follows the CU-040 sibling (same wave, language, and source language): the spellable subset (beneficiary signature, a start-time fence) alone admits source-rejected spends, e.g. a signed full drain one tick after startTimestamp that the source rejects with AmountExceedsAvailable; spelling the signature before failing closed would not change the accept set, so it is documented rather than emitted. The VestingConfigV1 module shape (POSIX-millisecond times per authority line 958) is asserted in the header, not compiled - module provision is controller-side. No syntax route was run (lane law: no builds/parsers/compilers).

## pascard
- Lane l88 r27 (batch C3, verified centrally):
- RECORDED GAP (lane 88 r27, B4): the unit ships no artifact. The expressible prefix (spend purpose binding, SignedBy(beneficiary), StartsAfter(startTimestamp)) is necessary but not sufficient; the security-feeding remainder is inexpressible, and the prior nobody-key fail-closed body was vacuous (it rejected the source-accepted releases the battery names).
- Redeemer Action(amount) cap requested <= availableAmount (VestingValidator.scala:78-81): the amount operand has a PAS-33 IntField read; the > 0 (:51) and <= cap comparisons stay with the VestingCapAvailable honest guard, which has no surface predicate (refusal E008).
- linearVesting piecewise schedule (:124-131) inexpressible — needs * / - arithmetic (PAS-15(11)) — branches spell as if-expressions; released/availableAmount arithmetic (:70, :72) inexpressible. [CAP:ARITH]
- Honest guard: require(VestingCapAvailable(ctx.TxInfo, D.startTimestamp, ctx.Redeemer)) spells the source's cap check (:78-81). VestingCapAvailable has no surface predicate, so check/compile refuse located [PASC-EP-E008] naming it (the redeemer stands in as a shape placeholder; no key or deadline is fabricated, PAS-21(3)).
- Double-satisfaction guard (:59-62), beneficiary ADA accounting (:88-97), full-vs-partial branch (:99) and continuing-output legs (:101-121) remain dropped as recorded (input/output scans, value ops, data reconstruction — PAS-15(6)/(8)/(11)/(12)).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the vesting liveness. Review sets the posture (PAS-19).

- Redeemer Action(amount) payload binds as a constructor field (PAS-33 IntField read); require(requestedAmount > 0) (:51) stays unspelled — no `>` form, only `>=` — and the cap requested <= available stays unspelled — value predicates cannot consume redeemer operands. [CAP:ARITH]
- Round-6 closure (r6 ruling; PAS-19 rung b): the amount/cap/balance/continuation legs below are security-feeding and well-formed attack values (zero/over-cap amounts) are not malformed unread data, so the decoding-strictness decision does not cover them — the body carries require Context.Tx.SignedBy(nobody), where nobody is the all-zero 28-byte key hash const (satisfying it needs a key whose blake2b-224 hash is all zeros, computationally infeasible), failing every spend closed including source-valid releases; the beneficiary-signer and StartsAfter guards stay as necessary conditions.
- linearVesting piecewise schedule (:124-131) inexpressible — needs if/then/else (PAS-15(5)) and * / - arithmetic (PAS-15(11)); only its earliest-claim consequence is spelled as StartsAfter(startTimestamp). [CAP:ARITH]
- released/availableAmount arithmetic (:70, :72) inexpressible (PAS-15(11)) — initialAmount - contractAmount and linearVesting - released not spelled. [CAP:ARITH]
- Double-satisfaction guard, exactly one own-credential input (:59-62), has no surface check — dropped. [CAP:INPUT-ENUM]
- Beneficiary ADA exact-balance accounting adaOut == requested + adaIn - fee (:88-97) inexpressible — no arithmetic, no exact-balance predicate; ValuePaidToAtLeast not used because the source bound is computed and exact, not a datum constant [CAP:ARITH] [CAP:VALUE-SUM].
- Full-vs-partial withdrawal branch requested == contractAmount (:99) — the condition stays unspelled, so both cases collapse into the post-guard accept.
- Partial-withdrawal continuing-output legs (:101-121) — exactly one contract output; continuing address == own address incl. staking credential; continuing value == own value minus request with native tokens kept; continuing datum == original — need output scanning (PAS-15(6)) and value ops (PAS-15(12)); dropped.
- PosixTime/Lovelace nominal types mapped to Integer fields (PAS-15(10)); unit conversion is the identity; datum keeps source declaration order for wire positions.
- Source error-message strings (:134-144) dropped — no reject-with-message form; a failed require aborts.
- Strictness choice StartsAfter (not StartsAtOrAfter): at t = start the interpolation is exactly 0 so the source cap rejects in the normal state; recorded per PAS-16 discipline.
- Net acceptance relation vs source: strictly stronger (fail-closed via the PasCard fail-closed idiom — the nobody signature) — no real-key transaction is accepted, so nothing the artifact accepts does the source reject, and every source-accepted release is rejected here; review sets the posture (PAS-19).

- Datum decoding (rec3 accepted class, lane 82): the declared `VestingConfig` record `[beneficiary; startTimestamp; duration; initialAmount]` is wider than the two fields the body reads (`beneficiary`, `startTimestamp`). The r27 validator accepted any ledger datum of exactly that width and tag, ignoring the unread `duration` and `initialAmount` fields entirely (same values read; the unread values are ledger-unreachable). A datum narrower or wider than declared, or with a nonzero tag, rejected at the B1 boundary. See USAGE.md (PasCard datum decoding).

Lane uncertainties for the reviewer: 1) StartsAfter strictness rests on the normal state (contractAmount <= initialAmount => released >= 0, so the source cap rejects at t <= start); in the surplus corner (contractAmount > initialAmount) the source can accept t <= start, which this artifact rejects — net relation 'neither weaker nor stronger' is stated in the header for senior review (PAS-19). 2) Assumed Scalus getValidityStartTime (:68) normalizes the effective lower bound per the family convention (closed t, open t+1); not re-derived from Scalus library sources — only the validator file is pinned in the corpus. 3) The ask pinned exactly twelve header tokens, so no extra token (e.g. CU-112's plutus-era) was added; shell 2 was chosen by vesting-sibling precedent since the ask did not pin a shell. 4) Parse gate not run — the ask forbids running parsers; route-register parse is expected (PAS-17) and controller-owned.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(beneficiary), StartsAfter(startTimestamp), SignedBy(nobody). Verdict battery pairs-3.json CU-042 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## karda r34 battery (CU-042)

- RECORDED GAP (lane 90 r31): REJECTED beneficiary withdrawals the source ACCEPTS (VestingValidator.scala:47-121); converted to a located
  KARD-E2905 refusal (`RequestedWithinAvailableVesting`), no artifact ships. Gap proof:
  r34-batteries/CU-042-cardano-foundation-template-vesting-scal.prefail.log (CLAIM-NOT-VERIFIED default/-O1); refusal:
  r34-batteries/CU-042-cardano-foundation-template-vesting-scal.log (CLAIM-VERIFIED).
