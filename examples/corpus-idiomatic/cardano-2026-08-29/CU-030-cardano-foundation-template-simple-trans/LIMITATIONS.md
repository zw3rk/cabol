# LIMITATIONS — CU-030-cardano-foundation-template-simple-trans

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r27 B2): this unit ships no artifact; check and compile (default and -O1) refuse with [ABAS-E2279] at line 83 (`DIM OwnInputs AS Integer = Ctx.Inputs`); the gap needs a source guard per the line-1 comment.
- Diagnostic-vs-capability note: the diagnostic is a shape refusal (only `DIM <name> AS <type> = <Ctx>.Datum` as the first body item of a SPENDING validator is sanctioned); the gap is the own-input/output enumeration, amount-payload and value/datum-accounting projection per the line-1 comment.
- Gap: source guard 'exactly one own input' (SimpleTransferValidator.scala:57) inexpressible — no own-input projection on locked surface (ABA-08/ABA-20); dropped, not approximated.
- Gap: source guard 'at most one own output' (SimpleTransferValidator.scala:58-61) inexpressible; dropped. (probe ABA-08-ctx-outputs.abas)
- Gap: Deposit per-arm 'exactly one own output' (SimpleTransferValidator.scala:68-71) inexpressible; dropped. (probe ABA-08-ctx-outputs.abas)
- Gap: redeemer payload `amount: Value` unbindable — bare SELECT CASE selection only (ABA-20); `amount.isPositive` checks (:66, :81) therefore uncheckable; dropped.
- Gap: Deposit output-value equality `value === balance + amount` (SimpleTransferValidator.scala:73-76) inexpressible — exact output-value pins and input-derived balances need output/input enumeration (probe ABA-08-ctx-outputs.abas); minimum-amount predicates alone spell (probe ABA-20-value-predicate.abas); dropped.
- Gap: Withdraw partial-residual accounting `value === balance - withdraw` with unchanged datum (SimpleTransferValidator.scala:85-97) inexpressible — no output/input enumeration (probe ABA-08-ctx-outputs.abas); dropped.
- Gap: withdraw-all arm's 'no own output' requirement (SimpleTransferValidator.scala:82-84) inexpressible; dropped. (probe ABA-08-ctx-outputs.abas)
- Gap: source's 'Withdraw exceeds balance' failure (SimpleTransferValidator.scala:98) drops with the value legs; the artifact rejects all spends at the boundary.
- Gap: output-datum preservation `datum === OutputDatum(datumData)` (SimpleTransferValidator.scala:77-78, 96-97) inexpressible; dropped. (probe ABA-08-ctx-outputs.abas)
- Gap: own-input lookup `findOwnInputOrFail(ownRef)` and balance derivation (SimpleTransferValidator.scala:50-54) feed only the dropped value/guard legs, so the artifact omits them.
- Recorded gap (ABA-22, r4 A1): the unit ships no artifact; nothing is accepted, rejected, or fail-closed by it. Deposit's gating legs (SimpleTransferValidator.scala:66, :68-71, :73-76, :77-78) and Withdraw's amount leg (:80-81) are inexpressible (see the arm notes); both arms keep REJECT statements below the check refusal (unreached).
- Deviation: datum type carried by campaign stand-in module PartiesDatumV1 (no schema products resolve at base 2c2700dcc); shape Owner/Recipient PaymentKeyHash per Parties (SimpleTransferValidator.scala:12-16); deliberately distinct from pilot CU-029's SimpleTransferDatumV1 (aiken dialect bakes receiver as parameter, simple-transfer.ak:5-11).
- Not run: `dune exec adabasic -- parse` — parser/builds are forbidden for this lane (controller verifies); expect accepted-pending-route per style guide at this base.

Lane uncertainties for the reviewer: Posture judgment (revised r4 A1; supersedes the W1 round-1 review F-1 split): both arms keep REJECT statements below the check refusal (unreached; rung (b) record). Deposit keeps its REJECT (owner signature only a necessary condition). Withdraw no longer takes rung (a): the source's full-drain entitlement (SimpleTransferValidator.scala:82-84) is still gated on the positive-amount payload (:81), which is unbindable on the bindless arm, so the signature alone authorizes nothing the source accepts. PartiesDatumV1 stand-in name and bare SELECT CASE over payload-carrying variants follow CU-022/LD-A4 precedent. Parse route not run (forbidden for this lane; controller verifies); the round-1 review reproduced the expected pre-lock route rejection at the locked TARGET line (a6_confirmed true).

## cabol

- Deposit continuation legs inexpressible (own-input/own-output enumeration by script credential, output value = balance + amount, output-datum preservation; SimpleTransferValidator.scala:56-78) - arm fails closed per CBL-28(b).
- Withdraw continuation legs inexpressible (own-output empty/exactly-one counting, output value = balance - withdraw, datum preservation, full/partial/exceeds-balance split; lines 82-98) - arm fails closed per CBL-28(b).
- Net acceptance relation: reject-all - the artifact accepts nothing; strictly stronger than the source; no source acceptance preserved (sentence recorded in banner per CBL-28).
- Redeemer amount is a multi-asset Value in the source; bound to PIC S9(18) USAGE COMP-5 (lovelace reading, CU-022 bind precedent), so map-valued amounts reject at the bind - a restriction the source does not have.
- Whole-Value equality/arithmetic and whole-Data output-datum comparison are CBL-25 capability gaps; never improvised.
- No ACCEPT path exists (fail-closed artifact, CU-001 cabol precedent) - a deliberate deviation from CBL-07's normal ACCEPT-last shape.
- Reason literals are upper-cased and branch-distinct per CBL-07 rather than verbatim source messages.
- TxInfo TIME-RANGE typed view kept per LOCK anchor but unreferenced (source has no time check); TxInfo inputs/outputs left as FILLER gap markers per the locked boundary.
- Not machine-parsed or compiled in this lane (controller verifies); the reproduced A6 diagnostic is therefore not reported by me.

Lane uncertainties for the reviewer: No-parser constraint: I ran no parse/build (controller verifies; style-guide A6 also predicts today's pre-lock route rejects the locked TAG/OPTIONAL forms), so surface conformance is grounded in LOCK, PHASE8-DESIGN-ACTIONS, the FC set, and accepted W1 siblings CU-022/CU-029/CU-001, not a tool run. Two judgment calls for the queued reviewer: (1) no trailing ACCEPT - both redeemer arms end in unconditional fail-closed REJECTs, so an ACCEPT would be dead code; I followed the accepted CU-001 fail-closed shape rather than CU-022's accept-bearing one. (2) The redeemer Value binds to an integer leaf (CU-022 bound a byte-array preimage similarly); whether a map-valued amount fails at bind vs WHEN OTHER is compiler behavior I could not observe. Reason literals are upper-cased, branch-distinct CBL-07 mappings, not verbatim source strings.

## cardalog

- Redeemer payloads Deposit(amount)/Withdraw(amount: Value) unreadable — no redeemer-payload decode on the locked surface; only Constr-tag dispatch (CLG-15 redeemer-pattern row).
- Deposit leg fail-closed (CLG-17(b)): tag fact deposit_tag(0) kept, no clause selects it; leg always rejects where the source conditionally accepts.
- Withdraw leg fail-open on recorded dimensions: amount positivity (81), three-way balance split (82-98), continuing-output value equality (92-95), datum preservation (96-97).
- Common double-satisfaction gates (exactly-one-own-input 57, at-most-one-own-output 59-61, deposit exactly-one-own-output 68-71) inexpressible — no own-input/output-by-credential relations (CU-017 precedent).
- balance = contract.value (54) unreadable — no own-input value relation; all Value arithmetic/equality unmapped.
- Datum module parties_v1 not a resolvable product at base commit — accepted-pending-route (A6).
- tx_redeemer_constr/1 dispatch is pre-lock attested only (FC05/FC06) — pending-route.
- The CLG-12 `predicate/argument/determinism` directive forms used for `deposit_tag/1`, `withdraw_tag/1` and `selected_withdraw/1` are authority-sanctioned supplemental forms (LD-D3), not fixture-attested.
- Deviation vs sibling pascard lane (both-legs signature-only): cardalog splits postures per CLG-17; net acceptance neither weaker nor stronger than the source — stronger on the Deposit leg (rejects where the source conditionally accepts), weaker on the Withdraw leg (accepts a superset of the source's withdraw acceptances) (stated in the header).

Lane uncertainties for the reviewer: Posture split vs the sibling pascard lane (which expressed both legs signature-only): this artifact takes CLG-17(b) fail-closed for Deposit (owner-only signature, affected party signs nothing, drain risk) and CLG-17(a) for Withdraw — surface-driven and recorded per language, but the controller reconciles the unit story (CLG-18). Constr numbering (Deposit=0, Withdraw=1) rests on Scalus declaration-order derivation plus the CU-022 precedent, not an explicit source statement. parties_v1 module/constructor names follow the sibling <datum>_v1 convention, not a resolvable product. Parser/check route not run (law: controller verifies); locked forms are accepted-pending-route per A6.

## karda

- Redeemer Action dispatch (Deposit vs Withdraw) inexpressible: spendingValidator passes no redeemer to the policy (KRD-15(4) class; CU-022 precedent) — no dispatch spelled.
- Deposit signer gate (tx.isSignedBy(owner), "Deposit must be signed by owner") expressible but not kept as a guard: without dispatch and value guards it would state a condition the source does not make; recorded in policy comments.
- Withdraw signer gate (tx.isSignedBy(recipient), "Withdraw must be signed by recipient") — same treatment as the deposit gate.
- Amount positivity checks ("Negative amount") dropped: redeemer amounts are inaccessible on this surface.
- Common double-satisfaction guards (exactly one own input, at most one own output) dropped: no own-input/output discovery-by-credential view (KRD-15(5)).
- Deposit value equality (continuing output = balance + amount, "Contract has received incorrect amount") dropped: no value access/arithmetic view.
- Withdraw three-way balance split (whole-balance -> no own output; partial -> output = balance - withdraw; else fail "Withdraw exceeds balance") dropped: balance and output views unavailable.
- Output-datum preservation checks ("Output datum changed") dropped: no output-datum inspection view.
- Net posture: fail-closed reject-all (0b result); strictly stronger than the source — rejects every spend including all the source accepts; no unverified state transition authorized (KRD-17(b), CU-017 precedent).
- Syntax route not run (controller-verified): artifact follows A6 accepted-pending-route per the style guide's verification note.

Lane uncertainties for the reviewer: Posture reconciliation: the unit's pascard sibling kept both signer gates behind its preserved `case Context.Redeemer` dispatch, while karda has no redeemer access, so this artifact fails closed per KRD-17(b) and accepted precedents CU-017/CU-022 — the unit tells two disclosed policy stories; KRD-18 controller reconciliation may want alignment. Reviewer header written bare `queued` per KRD-19(1) and W1 sibling CU-022 (the ask's parenthetical read as instruction, not value). Datum module name PartiesDatumV1 with the source's own type name Parties is a disclosed naming choice in the HtlcConfigV1 pattern. Not run: `dune exec karda -- check` — barred by the ask (controller verifies); per the style guide's verification note the base-commit route rejects the locked surface anyway, so the artifact is accepted-pending-route (A6) pending the wave integration gate.

## pascard
- Lane l88 r27 (batch B3, verified centrally):
- RECORDED GAP (lane l88 r27, ADDENDUM 13(3)): The pre-conversion unit is doubly out: vacuous on source-shaped inputs (payload-bearing Deposit/Withdraw redeemers are rejected at dispatch by the exact-arity rule, so the artifact rejects everything the source accepts) and fail-open on payload-less spends (owner/recipient-signed Constr 0 []/[] spends the source rejects at redeemer decode are accepted), value-proven by r27 battery CU-030.prefail (both directions at default and -O1, pinned pluc). The honest guard data is the source redeemer `Action = Deposit(amount: Value) | Withdraw(amount: Value)` (SimpleTransferValidator.scala:19-21): the Value payload every conservation and datum-preservation check consumes (:64-98). The proposed replacement binds `constr 0 (amount: Value)` and `constr 1 (amount: Value)`; redeemer fields admit only Bytes or Integer, so `pascard check` and `pascard compile` (default and -O1) refuse with the located diagnostic `CU-030…pascard:74:23: error: [PASC-EP-E008] redeemer field 'amount' takes type Bytes or Integer, not 'Value'`. The own-input/output counting, value equalities, and datum-preservation checks stay inexpressible. `pascard parse` still exits 0. R27 battery CU-030.json verifies the refusal (CLAIM-VERIFIED RECORDED-GAP).

- Redeemer constructor payloads Deposit(amount: Value)/Withdraw(amount: Value) dropped — payload fields bind for Bytes/Integer (CU-022 precedent) but not for Value-typed fields (located [PASC-EP-E008] on `amount: Value`); constructors kept bare in source order to preserve Constr 0=Deposit / Constr 1=Withdraw ABI (PAS-18), so the source's payload-bearing redeemers (Constr 0/1 with one Value field) are rejected by the route's exact-arity decode (canonical_v2.ml:1399, residual_sc_fragment.ml:550-577) and never reach the arms — the amount operands are undecodable, not merely unchecked.
- Common double-satisfaction guards dropped: exactly-one-own-input (findOwnInputOrFail, findOwnInputsByCredential(...).size === 1) and at-most-one-own-output (findOwnOutputsByCredential(...).size <= 1), scala:50-61 — no evidenced own-input/output or collection-size construct (PAS-15(6)/(8)); PAS-12 forbids manual output scans. [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN]
- Deposit continuing-output value equality contractOutput.value === balance + amount (scala:72-76) dropped — no arithmetic operators (PAS-15(11)) and no Value operations (PAS-15(12)) on the surface. [CAP:ARITH] [CAP:VALUE-SUM]
- Deposit output-datum preservation contractOutput.datum === OutputDatum(datumData) (scala:77-78) dropped — no evidenced own-output datum access; a deposit tx that changes the datum is accepted by the artifact but rejected by the source. [CAP:OUTPUT-SCAN]
- Withdraw legs collapsed to the signer gate: positivity, whole-balance withdraw (withdraw === balance → zero own outputs, scala:82-84) and partial withdraw (balance - withdraw value equality + datum preservation, scala:85-97) need Value arithmetic/comparison (PAS-15(11)/(12)) and collection emptiness (PAS-15(8)) — branches spell as if-expressions; none expressible.
- fail("Withdraw exceeds balance") (scala:98) not spelled — no reject statement on the surface (PAS-15(4)); over-withdrawal is not separately rejected.
- amount.isPositive / withdraw.isPositive positivity checks (scala:66,81) dropped with the redeemer payloads: positivity needs `>` — no `>` comparison is evidenced (only `>=`, FC03:6) [CAP:ARITH].
- Net acceptance relation: neither weaker nor stronger (PAS-19) — the acceptance sets are disjoint on the redeemer wire shape: the retired form accepted payload-less Constr 0 [] / Constr 1 [] spends of an output carrying a well-formed Parties datum, signed by owner/recipient respectively, regardless of values, own-output counts, or datum preservation (all rejected by the source, first at redeemer decode), and rejects every payload-bearing redeemer the source accepts (exact-arity dispatch).
- Type names PartiesDatum/TransferAction adapt the source names Parties/Action to the corpus <X>Datum / <X>Action convention (PAS-04/PAS-14); fields owner/recipient and constructors Deposit/Withdraw keep source names and order — naming only; policy unchanged.

Lane uncertainties for the reviewer: Parse gate NOT run (ask forbids parsers/compilers; controller verifies): as a PAS-17 shell-2 route-register artifact it is expected to parse per the style guide's parse-gate note, but that is unverified by this lane. The `lane: w1-cc-0030-pascard` value is the ask-pinned token; PAS-21(2) prefers unit-based `wave-<unit-slug>-pascard` — controller should reconcile with coverage.jsonl. Scalus `derives ToData` tags constructors by declaration order (Deposit=0, Withdraw=1); taken from the file's declaration order (scala:20-21), not from a Scalus documentation source read in this session. Only the pinned .scala was read — no off-chain driver — so the net-relation claim rests on the validator body alone.

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner), SignedBy(recipient); 2-arm constr dispatch. Verdict battery pairs-3.json CU-030 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 14 contexts.

## karda r34 battery (CU-030)

- RECORDED GAP (lane 90 r31): REJECTED owner-signed Deposits and recipient-signed Withdrawals the source ACCEPTS (SimpleTransferValidator.scala); converted to a located
  KARD-E2905 refusal (`ContinuingOutputConservesBalance`), no artifact ships. Gap proof:
  r34-batteries/CU-030-cardano-foundation-template-simple-trans.prefail.log (CLAIM-NOT-VERIFIED default/-O1); refusal:
  r34-batteries/CU-030-cardano-foundation-template-simple-trans.log (CLAIM-VERIFIED).
