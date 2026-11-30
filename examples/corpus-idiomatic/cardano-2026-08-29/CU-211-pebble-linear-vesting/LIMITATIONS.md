# LIMITATIONS — CU-211-pebble-linear-vesting

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 82 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.TxOutputs projection the policy needs (DIM VestingOutputs AS Integer = Ctx.TxOutputs); the gap is the claim amount/schedule/continuation legs per the line-1 header guard.
- Source acceptance (record, not a claim): the source accepts a non-empty subset of transactions. This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- Redeemer amount (claim(amount: int)) inaccessible — locked surface sanctions only bare SELECT CASE variant selection (ABA-20), so amount > 0 and amount <= vested - claimed are unrenderable.
- vested(t) = total*(t-start)/(end-start) clamped: no sanctioned integer arithmetic (*, /) for this computation on the locked surface (Int arithmetic spells only in legacy SELECT bodies per probe ABA-20-let-arith.abas; CONTEXT arms admit only REQUIRE legs per ABA-20-let.abas, and no fixture or Phase 8 authority instance covers the schedule) — the computation is unrenderable.
- Lower-bound semantics deviation: pebble's Finite destructuring rejects an open lower bound (index.pebble:49-52); LD-A3's Ctx.ValidityStart maps a finite open bound to t+1 ms and rejects only infinite/malformed bounds — recorded, moot now that the unit ships no artifact.
- Own-input lookup and the exactly-one-script-input count by payment credential (double-satisfaction guard, index.pebble:64-73): no transaction input access (ABA-08-ctx-inputs.abas) or list counting (ABA-20-recursion.abas) on the locked surface — unrenderable.
- Continuation re-lock (output at the script address, lovelaces >= remaining, inline-datum decode, five field equalities incl. claimed+amount, exactly-one-output, index.pebble:81-101): no output/value/inline-datum access beyond the attested threshold predicates that spell per probe ABA-20-value-predicate.abas — unrenderable.
- The expressible signer leg (Beneficiary IN Ctx.Signers, ABA-15) is deliberately not rendered: a REQUIRE before an unconditional REJECT is dead code and would dress the all-REJECT record up as partial policy (CU-017 pattern).
- USES VestingDatumV1 is a campaign stand-in module (no schema products resolve at base 2c2700dcc); the five-field stand-in shape is documented in the artifact's schema note, not enforced by any schema product.
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 82; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 82; no artifact ships. Integer arithmetic (* /) has no fixture/authority instance; I treat it as unsanctioned — moot here since the arm rejects regardless, and the redeemer amount would still be inaccessible even if arithmetic were sanctioned, so the disposition would not change. CASE label spelled Claim for the source's lowercase claim constructor per ABA-17 PascalCase; source case not preserved. Header date 2026-09-22 as the ask specifies, though authored 2026-09-23. Pebble's Boundary typing (whether open finite bounds surface as non-Finite) is inferred from the source's own comment at index.pebble:49-52, not from pebble's type definitions.

## cabol

- Own-input lookup by spendingRef and its lovelace balance (index.pebble 64-66, 75) inexpressible: no input-list traversal or length, no TxOut/Value typing (CBL-25); `remaining` is never formed.
- Double-satisfaction guard - exactly one spent input sharing the own payment credential (index.pebble 68-73) - inexpressible: no filter/count, no address.payment projection.
- Continuation leg (index.pebble 77-102) inexpressible: output scan to the script address, continuation inline-datum read-back with b2/s2/e2/t2 equal and c2 = claimed+amount, and the single-same-address-output guard (101) have no construct.
- Net acceptance relation WEAKER than the source (strict superset): beneficiary-signed claims with 0 < amount <= vested(txEarliest)-claimed accept without the source's balance/continuation/double-satisfaction legs; posture CBL-28 rung (a), fail-closed rung (b) not taken, banner-documented.
- tx-valid-from behaviour on open/infinite lower bounds not verified (see uncertainties); the source's Finite destructure rejects such txs outright.
- Division semantics assumed from the surface's integers-only rule (CBL-25); no canonical artifact exercises `/`.
- WS bind target WS-AMOUNT is PIC S9(18) COMP-5 (FC05 bind precedent), range-restricting the source's unbounded redeemer int; datum total/claimed stay unbounded via USAGE INTEGER.
- Datum/redeemer Constr tags grounded in offchain/vesting.ts (5-12), not in index.pebble itself; driver and validator are required to stay in step.
- Parser/compile not run - forbidden for this lane (controller verifies); A6 reproduction of the expected pre-lock diagnostic therefore not performed.

Lane uncertainties for the reviewer: Datum/redeemer Constr tags are not stated in index.pebble itself; I pinned them to the repo's own off-chain driver (offchain/vesting.ts 5-12, 39-49), the same grounding CU-204 used for its Helios driver. Whether CALL "tx-valid-from" rejects an open/infinite lower bound (the source's Finite destructure guarantees rejection) is not attested in the authorities I read; CU-204's banner asserts it and I cite that precedent, not a verified law. The surface is integers-only (CBL-25), so COMPUTE "/" is assumed truncating integer division; no canonical example exercises division. Parser not run (ask forbids it); per A6 the locked forms are expected to be rejected by the pre-lock route until migrated.

## cardalog

- Redeemer payload claim(amount) (source lines 42-46) unreadable on the locked surface — no redeemer-pattern head (CLG-15); amount > 0 (line 46) unexpressed; _Redeemer named ignore.
- Vested computation clamp(total*(t-start)/(end-start)) with truncating division (source lines 55-59) inexpressible — no arithmetic forms attested on the locked surface (CLG-07/CLG-15); replaced by the derived sound necessary condition From > Start (strict).
- Entitlement cap amount <= vested - claimed (source line 61) inexpressible (needs redeemer payload + arithmetic) — unexpressed; artifact is weaker on the post-start class (any beneficiary-signed post-start spend accepted).
- Spent-input lovelace lockedNow (source lines 64-66) inexpressible — no input/value relation attested (tx_output/2 is outputs-only and pre-lock, CLG-11).
- Exactly-one-script-input guard by payment credential (source lines 68-73) inexpressible — needs input enumeration by credential plus counting (count/2 pre-lock only, CLG-11).
- Continuation legs (source lines 75-101): remaining = lockedNow - amount, own-address output with lovelace >= remaining, inline-datum decode, five field equalities incl. claimed = claimed + amount, exactly-one-output count — all inexpressible (no output scanning at script addresses, no output-datum decode, no arithmetic); unexpressed.
- Stronger than source on the negative-claimed deployment-datum class: source can accept at t <= start when claimed < 0; artifact rejects every t <= start (disclosed caveat, CU-042 surplus-corner analogue).
- Boundary slack: the source's Finite destructure rejects infinite bounds and reads a finite open bound raw, ignoring isInclusive (line 52; pin preludeTypesSrc.ts:220-228), gating on vested(L). tx_validity_start/2 normalizes open L to L+1, so open bounds >= start pass here — the CU-112/CU-204 1 ms slack class (CLG-07/CLG-15).
- Datum schema module vesting_v1 and locked module/head forms are accepted-pending-route (A6): today's check route rejects the locked fixture surface (HARNESS.md baseline 2026-09-22); artifact not check-verified this session (lane runs no compiler/parser per work order).
- Header lane id w1-cc-0211-cardalog and date 2026-09-22 taken verbatim from the work order, overriding CLG-19.2's wave-<slug> lane form; reviewer left queued for the controller.

Lane uncertainties for the reviewer: Posture follows the accepted CU-042 twin (linear vesting, payload redeemer, continuation legs): rung (a) expressible subset + derived strict gate, net relation neither weaker nor stronger — not CU-154's fail-closed, because a sound necessary time condition IS derivable here. The derivation assumes claimed >= 0 at deployment (the continuation leg preserves it); the negative-claimed corner where the source accepts at t <= start is disclosed as a stronger-than-source class, mirroring CU-042's surplus corner. Datum module name vesting_v1 follows the <datum-type>_v1 convention (CU-112's vesting_params_v1); siblings also reused fixture names (CU-041/CU-204 vesting_datum_v1) — controller may reconcile naming across the family. Header date/lane are the ask's verbatim values (2026-09-22 / w1-cc-0211-cardalog), not CLG-19.2's wave-<slug> lane form.

## karda

- Redeemer parameter `amount` (index.pebble:42-43) never reaches the locked policy (KRD-15(4)); asserts amount>0 (:46) and amount<=vested-claimed (:61) dropped fail-closed.
- Clamped linear entitlement total*elapsed/duration (:55-59) unspellable: no scalar multiplication, no integer division, and no branching on the locked surface (KRD-07/KRD-15).
- Own-input lookup and lovelace read (:64-66) unspellable: no input traversal view (KRD-15(5)-(6)).
- Single-script-input payment-credential guard against double satisfaction (:68-73) unspellable: no input/address/credential views.
- Continuation contract (:81-101) — continuing-output discovery, lovelace>=remaining, inline-datum decode, five field equalities with claimed advanced by amount, single-continuation count — unspellable (KRD-15(5)-(6)).
- Posture KRD-17(b) fail-closed: artifact rejects every transaction; net acceptance relation strictly stronger — accepts nothing the source accepts and nothing it rejects.
- Open lower bound: source comment rejects it (:49-51); the locked view normalizes open t→t+1, so the stated fence would read a class the source rejects — moot under fail-closed, recorded.
- Integer constrType field spellings for total/claimed unattested on the locked surface (fixture attests only PubKeyHash/POSIXTime); deferred to the product datum library's implementation contract (CU-207/CU-144 precedent).
- Stated fence `> datum`start` is an entailment of the source's guards under claimed>=0, not a source-asserted leg; the degenerate claimed<0 pre-start class is rejected here where the raw source conjunction would admit it (moot under fail-closed).
- Syntax route not run (ask prohibits parsers/compilers; controller verifies) — locked-form artifact verified per A6 accepted-pending-route, to be re-verified at the wave integration gate.

Lane uncertainties for the reviewer: Fail-closed spelled as bare 0b result following the accepted CU-207/CU-017/CU-025/CU-040 precedents (reviewer may prefer a require-form 0b leg). The open-bound destructure semantics were taken from the source's own comment (index.pebble:49-51); pebble's boundary type encoding was not independently verified (read-only corpus access). The exact integer constrType field spelling for total/claimed is an open surface decision by design (KRD-12/KRD-15). Syntax route `dune exec karda -- check` NOT run — the ask prohibits parsers/compilers (controller verifies); per the style guide's verification note the base-commit route rejects locked forms, so A6 accepted-pending-route and re-verification at the wave integration gate apply.

## pascard
- Lane l88 r27 (batch E4, verified centrally):
- RECORDED GAP: Vacuous fail-closed as compiled (rejects every source-shaped input incl. valid claims); located refusal, no artifact ships
- Honest guard ClaimAmountWithinVestedEntitlement: amount <= vested - claimed with remainder continuation (index.pebble:61, :81-101); amount/schedule/continuation legs inexpressible. [CAP:ARITH] [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN]
- The corpus form (fail-closed nobody key) rejects every source-shaped input including valid claims (index.pebble:45 beneficiary sig), so the unit refuses instead of shipping the vacuous form.
- Battery refs: CU-211.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-211.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Redeemer amount has a PAS-33 IntField read but no sanctioned predicate can state the amount > 0 assert (no > form, only >=) or the cap amount <= vested - claimed (no = form, no - arithmetic; value predicates cannot consume redeemer operands). [CAP:ARITH]
- Round-6 closure (r6 ruling; PAS-19 rung b): the amount/schedule/continuation legs above are security-feeding and well-formed attack values (zero/over-cap claims) are not malformed unread data, so the decoding-strictness decision does not cover them — the body carries require Context.Tx.SignedBy(nobody), where nobody is the all-zero 28-byte key hash const (satisfying it needs a key whose blake2b-224 hash is all zeros, computationally infeasible), failing every spend closed including source-valid claims; the beneficiary-signer and StartsAfter guards stay as necessary conditions.
- Vesting schedule unguarded: vested(t)=clamp(total*(t-start)/(end-start),0,total) and the mid/post-schedule caps need arithmetic — no arithmetic operators on this surface (PAS-15(11)). [CAP:ARITH]
- Own-input accounting absent: inputs.find by spendingRef, resolved.value.lovelaces(), remaining=lockedNow-amount — no collection-access or Value forms (PAS-15(6),(8),(12)). [CAP:INPUT-ENUM] [CAP:VALUE-SUM] [CAP:ARITH]
- Double-satisfaction guard absent: the payment-credential single-script-input count (inputs.filter(...).length()==1) has no surface form. [CAP:INPUT-ENUM]
- Continuation state transition absent: the whole remaining>0 branch (if/then/else PAS-15(5)) — one output to the script's own address with lovelaces>=remaining, InlineDatum destructure, schedule equality with claimed+amount, no second such output — is not spelled; ValuePaidToAtLeast was deliberately NOT repurposed since the source continuation pays the script address, not the beneficiary (using it would swap the policy).
- Net acceptance relation (PAS-19): strictly stronger (fail-closed via the PasCard fail-closed idiom — the nobody signature) — no real-key transaction is accepted, so nothing the artifact accepts does the source reject, and every source-accepted claim is rejected here; review sets the posture (PAS-19); the former one-tick and negative-claimed subclasses are subsumed.
- Datum field end renamed finish (reserved word, src/pascard/lexer.mll:78) — naming sugar only; source Constr field positions preserved in order beneficiary,start,end,total,claimed.
- Parse gate not run (forbidden by the ask): route-register parse expectation rests on the lexer keyword table and CU-112/FC01/FC06 precedents; controller to verify with dune exec pascard -- parse.

- Datum decoding (rec3 accepted class, lane 82): the declared `VestingDatum` record `[beneficiary; start; finish; total; claimed]` is wider than the two fields the body reads (`beneficiary`, `start`). The r27 validator accepted any ledger datum of exactly that width and tag, ignoring the unread `finish`, `total`, and `claimed` fields entirely (same values read; the unread values are ledger-unreachable). A datum narrower or wider than declared, or with a nonzero tag, rejected at the B1 boundary. See USAGE.md (PasCard datum decoding).

Lane uncertainties for the reviewer: Boundary reading: pebble extracts the RAW Finite bound and ignores isInclusive (pinned preludeTypesSrc.ts:221-232); the surface validity views expose the EFFECTIVE bound (open n -> n+1 ms, Phase 8 FC01 narrative lines 234-239). I spelled strict StartsAfter because the source's own math makes raw n>start necessary for acceptance; on open lower boundaries at exactly n=start the guard accepts one tick the source rejects (never over-rejects). A reviewer preferring the effective-bound reading outright could argue StartsAtOrAfter; strict is the conservative-for-the-beneficiary choice matching the source derivation. Parse status NOT run: the ask forbids running the parser; conformance is argued from the lexer keyword table (lexer.mll:14-105) and accepted precedents (CU-112 .pascard:45-56 shell+Datum access, FC06:23 StartsAfter). Parse verification is the controller's.

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(beneficiary), StartsAfter(start), SignedBy(nobody). Verdict battery pairs-3.json CU-211 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The clamped linear entitlement, amount asserts and continuation schedule (index.pebble:55-101). Value-proven by r31
  battery CU-211-pebble-linear-vesting.prefail (the pre-gap artifact REJECTS the source-accept-shaped accept-vested-claim
  row, CLAIM-NOT-VERIFIED at default and -O1, pinned pluc). Redeemer amount carriage and output/continuation traversal cannot be restored on
  the locked surface, so the artifact now refuses: the honest guard VestingScheduleContinues[tx;datum]
  spells the source check with an inexpressible operand, and `karda check` / `karda compile`
  refuse with the located KARD-E2905 diagnostic (converted examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.karda line 134); no artifact
  ships. Battery CU-211-pebble-linear-vesting.json re-verifies the refusal (CLAIM-VERIFIED). The PARTIAL
  rejection-subset reading of this unit is superseded.
