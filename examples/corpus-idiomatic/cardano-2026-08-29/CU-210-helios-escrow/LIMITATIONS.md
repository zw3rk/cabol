# LIMITATIONS — CU-210-helios-escrow

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Datum wire shape (lane 99 r29 B3): the source struct Datum (EscrowContract.hl:5-14, eight fields) decodes on-chain as a List (Helios unListData field getters); the Constr-2-field EscrowDatumV1 assumption ([contributor, deadline]) is wrong-kind as well as wrong-arity. The unit stays refused at the unknown Helios field ([ABAS-E2218] at CU-210-helios-escrow.abas:109:33, pinned by WP2); do not "fix" with a Constr re-decode, which would accept Constr datums the source rejects and reject every List datum the source accepts.
- All three redeemer arms fail closed (ABA-22 rung b): every source accept path is guarded by value/input legs this surface cannot express, so the text would reject every spend (unreached -- refuses at :109:33, no
artifact ships) - strictly stronger than source (net relation stated in artifact
comments).
- No transaction input/output field access on the locked surface (probes ABA-08-ctx-outputs.abas, ABA-08-ctx-inputs.abas refuse the fields); value only via the asset thresholds that spell per probe ABA-20-value-predicate.abas: repayment legs (Cancel traces 2-6, :91-105), beneficiary payout (:122), treasury fee equality (:125) untranslated; folded into per-arm REJECTs.
- Iteration gap (ABA-13): inputs.any (:71), inputs.find (:79-82), inputs.filter + fold (:108-115), txOutIds.any (:109-112) need a general per-output scan; bounded sanctioned-body loops spell (probe
ABA-13-foreach-ok.abas) but not over these operands.
- Function/arithmetic/constants gap (ABA-20): getServiceFeeAmnt (:41-49) incl. minServiceFeePercent=3 / minServiceFeeLovelace=3000000 and the 2000000 floor (:93) untranslatable over unreadable operands (named FUNCTIONs, Int arithmetic and
CONST literals spell -- probes ABA-20-function-ok.abas, ABA-20-let-arith.abas,
ABA-16-const-bytes.abas -- but only for spellable operands, per the FAM-2 open
decision on instance-decided values).
- Cancel-window containment (:78,:86) unexpressed: Helios TimeRange::new/contains inclusivity not locally verifiable (ABA-21 requires helper-pinned ground); folded into the Cancel REJECT, datum window bounds readable but unused.
- Redeemer payload binding gap (ABA-20): Cancel{txId,utxoIdx} and Complete{txOutIds} payloads unbindable (scalar key/time views spell in REQUIRE positions, probe
ABA-08-redeemer-key-view.abas, but not record payloads); only bare REDEEMER
selection spelled for these shapes.
- Treasury signer (:129) unexpressed: TREASURY_PKH is a hard-coded ByteArray constant (key-hash CONSTs spell, probe
ABA-20-keyhash-eq.abas, but baking this instance key is a trust-model change per
ABA-16/FAM-2); datum relocation would change the trust model, so recorded as gap per ABA-24(3).
- Recycle one-year fence (:131) unexpressed: Time + Duration arithmetic (Duration::new(1000*60*60*24*365), :72) has no locked spelling beyond Int arithmetic in legacy SELECT bodies (ABA-20-let-arith).
- Beta-tester-token detection (:35,:51-53,:71) unexpressed: needs input-value MPS predicate + iteration; only affects the fee legs inexpressible beyond the attested threshold predicates that spell per probe ABA-20-value-predicate.abas.
- Cancel party-signer dispatch (:87,:98,:100) not spelled as control flow: every dispatch leaf guards legs inexpressible on the input/value side (ABA-08-ctx-inputs, ABA-08-ctx-outputs), so the branch structure is disclosed in comments only, not as dead IF/ELSE.
- now = tx.time_range.start (:70) mapped to Ctx.ValidityStart per LD-A3; infinite/malformed lower bounds would reject at evaluation here (unreached record -- refuses at :109:33, no
artifact ships) - a fail-closed corner relative to the source.
- Datum fields re-spelled PascalCase (BeneficiaryPkh, ..., PaymentTokens) per ABA-17 in the EscrowDatumV1 schema; PaymentTokens is carried by the decode but unread by policy, exactly as in the source main.

Lane uncertainties for the reviewer: Helios pinned-version semantics of tx.time_range.start and TimeRange::new/contains (open vs closed bounds) are not locally verifiable - no Helios compiler exists in the corpus; the two kept fences use the source's own strict > operators so only the now->ValidityStart effective-bound mapping (LD-A3) is load-bearing. getServiceFeeAmnt's third arm reads lovelacePayout * (minServiceFeePercent / 100) (:47); under integer division that appears to compute payout * 0 = 0 (likely upstream bug) - the fee legs are inexpressible here either way (at-least value predicates spell per probe ABA-20-value-predicate.abas, but fee-amount arithmetic does not), but the controller may want the quirk in the unit dossier. Parse route NOT run (ask forbids parsers/compilers): artifact verifies per checklist A5/A6 accepted-pending-route, controller-owned; USES EscrowDatumV1 module naming follows the CU-017/CU-208 sibling convention.

## cabol

- Cancel value legs "2"/"3"/"4"/"5"/"6" inexpressible (no input lookup by out-ref, no value_sent_to sum, no lovelace extraction, no multi-asset comparison; CBL-25) - every Cancel path fail-closes (CBL-28 rung b); arm strictly stronger than source.
- Complete legs "9"/"10" inexpressible (input-value sum; exact treasury service-fee equality) - fail-closed after the expressed "7" signature and "8" release fences; arm strictly stronger.
- Beta-tester token input scan (tx.inputs.any contains_policy) and therefore getServiceFeeAmnt unexpressed; the source's else-branch fee payout*(3/100)=0 is documented, not "fixed".
- Recycle one tick weaker exactly at an open validity lower bound b == createdAt+31536000000 (tx-valid-from effective b+1 ms vs raw .start b); equal on closed bounds; both sides reject unbounded/malformed lower bounds (source errors evaluating .start, tx-valid-from errors) - net relation stated in banner per CBL-28.
- Source's find("not found") abort on an absent referenced input has no diagnostic counterpart; the Cancel gap-reject subsumes it.
- CANCEL-FEE-PCT and CANCEL/COMPLETE bind targets are declared positionally but unreferenced (their only uses are gap legs) - FC05 declared-bind precedent.
- Helios trace() print labels "1".."12" preserved as comment markers only (no printing construct; CU-208 precedent).
- paymentTokens datum field is FILLER (declared in source, never read by the policy).
- WS-TREASURY-PKH is declared `PIC X(28) USAGE BYTE-STRING` (compile-examples 2026-10-15): the `USAGE PAYMENT-KEY-HASH` spelling expands the picture to X(56) at parse (Type_expansion), which cannot carry the source const TREASURY_PKH 28-byte literal (EscrowContract.hl:32-33); BYTE-STRING keeps X(28), the literal bytes and the VALIDATE SIGNATURE consumer unchanged.

Lane uncertainties for the reviewer: Parser/compiler not run (lane law; controller verifies) - locked-surface forms are expected to be rejected by today's pre-lock route (style guide A6). WS typed-constant composition (USAGE PAYMENT-KEY-HASH + VALUE x"..." in WORKING-STORAGE) has no single exemplar; it joins FC05:41-42 with LOCK:21. COMPUTE of a POSIX-TIME datum field into PIC S9(18) COMP-5 mirrors CU-039's accepted shape but widens the checker's admission burden. Helios IR semantics (contains/.start/find/div) were pinned from the corpus's own GH-0063 bundle because the repo pins no @hyperionbt/helios version (absent from package.json and yarn.lock - verified). The repo's output/datums/example-datum.json shows a stale 6-field datum; the pinned .hl declares 8 fields and the artifact follows the pinned source.

## cardalog

- Cancel/Complete redeemer payloads (txId+utxoIdx, txOutIds) are unreadable on the locked surface (no redeemer-pattern clause heads, CLG-15); input selection lives inside the carriers.
- Input enumeration (find 79-82, filter+fold 108-115, any contains_policy 71) has no locked relation - carried (CU-094/CU-105 precedent).
- value_sent_to guards (91,94,96,99,104,122,125) incl. get_lovelace extraction have no locked relation - carried.
- getServiceFeeAmnt arithmetic (41-49) incl. the source's 3/100=0 else arm (fee 0; preserved as written per A2, not fixed) is carried by treasury_fee_paid/1.
- createdAt+oneYear comparison (131) needs addition - carried by recycle_after_one_year/2; duration constant folded to 31536000000 ms.
- .trace("1").."12" markers (84-131) elided as print-only instrumentation (CU-208 elision precedent).
- All five clauses end in clauseless carriers -> reject-all today; net acceptance relation stronger than the source (CLG-17 sentence in header; CU-017/CU-138 posture).
- BETA_TESTER_MPH has no locked typed constructor (pkh/1 is payment-keys-only); kept as a plain 56-hex string fact with no call site (CLG-19/CLG-10 disclosure).
- Datum module escrow_contract_datum_v1 and tx_redeemer_constr tag dispatch are pending-route (A6, CLG-15); artifact is accepted-pending-route.
- tx_validity_start normalization diverges by <=1 ms from Helios raw .start on the open-lower-bound class (closed-bound class exact; per fence: the in-window left edge one tick looser, guard 1 one tick stricter, and the release fence one tick looser).
- paymentTokens datum field is never read on-chain (source 13) -> named ignore in every clause head (not a deviation; source behavior preserved).

Lane uncertainties for the reviewer: Helios semantics were grounded against @helios-lang/compiler 0.17.0-74 fetched from jsdelivr this session (yarn.lock resolves contract-utils 0.2.52 -> compiler ^0.17.0-59 -> 0.17.0-74); no node_modules exists in the corpus snapshot, so the exact installed tree was not inspected. tx_validity_start's closed-t/open-t+1 normalization vs Helios's raw-bound .start can diverge by one millisecond on the open-lower-bound class (per-fence direction stated in the header); that wallets here emit closed bounds (lucid-cardano 0.10.7) was not independently verified. The fee else-arm reading (3/100=0 -> fee 0 -> treasury must receive exactly zero) rests on quotientInteger truncation, verified at makeRawFuncs.js:1165. No parse/check was run (forbidden by the ask; L-4; accepted-pending-route per A6 since today's route rejects the locked surface).

## karda

- Redeemer dispatch (Cancel/Complete/Recycle) and TxOutId have no carrier in the locked policy signature (KRD-15(4)); the artifact is redeemer-blind.
- All value-transfer legs — tx.value_sent_to refunds/payout/fee, input find/filter/fold by txId+index, get_lovelace — are output/value traversal gaps (KRD-15(5)/(6)); kept as contract comments, not code.
- TREASURY_PKH and BETA_TESTER_MPH identity constants have no locked spelling (KRD-15(1)/KRD-12); not relocated under KRD-19(3) because relocation would change the policy (fixed protocol treasury -> per-escrow choice); no placeholder fabricated. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- The beta-tester discount additionally needs whole-input traversal (tx.inputs.any) — inexpressible (KRD-15(5)); the fee constants 3 and 3_000_000 have no surviving leg.
- Datum field type spellings for cancelFee (bare integer) and paymentTokens (byte string) are unattested on the locked contract; the HeliosEscrowDatumV1 module record owns them (adjudicated CU-019/CU-144/CU-012 convention).
- Posture KRD-17(b) fail-closed: body is constant 0b; net acceptance relation strictly stronger — rejects every transaction, accepts nothing the source accepts and nothing it rejects.
- Time fences (cancelWindowEnd > now strict; inclusive window containment; now > releaseDate strict; now > createdAt + 31,536,000,000 ms strict) are expressible in form but unstated — redeemer-blind enforcement is unsound (CU-138 disposition); source strictness preserved in the record comments.
- HeliosEscrowDatum is constructor-wrapped under the required-Just combinator decode (KRD-15(3)); eight fields in source order; no in-policy leg reads any datum field (the source never reads paymentTokens either).
- No syntax check run: prohibited by the ask (controller verifies); the check the route would run is dune exec karda -- check, which rejects the locked surface at this base commit per the style guide's verification note.

Lane uncertainties for the reviewer: Helios TimeRange.contains is recorded as inclusive at both ends and the fee branch's division as truncating (3/100=0) from Helios language semantics; this repo's pinned Helios version was not checked (the fences are record-only, so no artifact behavior depends on the reading). Module name HeliosEscrowDatumV1 was chosen distinct from CU-0138's EscrowDatumV1 to avoid an installed-module collision; the controller owns the installed module set and may rename. No syntax route was run — the ask prohibits builds/parsers/compilers; per the style-guide verification note the route rejects the locked surface at this base commit anyway, so verification is A6 accepted-pending-route, controller-owned.

## pascard
- Lane l88 r27 (batch E4, verified centrally):
- RECORDED GAP: Fail-open (past-window cancels, payout-less collects, young-UTxO recycles pass); located refusal, no artifact ships
- Cancel honest guard CancelWindowContainsNowAndRefundsInputValue: cancelWindowEnd > now (trace 1, EscrowContract.hl:84-88). The upper-bound leg spells as EndsBefore over a bound Integer (CU-136 precedent); the input-value leg needs value inspection [CAP:VALUE-SUM]; the guard stays dropped on both legs.
- Complete honest guard CompletePaysEscrowValueAndExactServiceFee (trace 7, EscrowContract.hl:118): exact-fee leg inexpressible. [CAP:ARITH] [CAP:VALUE-SUM]
- Recycle honest guard RecycledUtxoOlderThanOneYear: now > createdAt + oneYearTime (trace 12, EscrowContract.hl:131-134); no age-arithmetic spelling. [CAP:ARITH]
- Battery refs: CU-210.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-210.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Redeemer constructor payloads dropped (Cancel txId/utxoIdx; Complete txOutIds []TxOutId; TxOutId struct) — constr payloads bind for Bytes/Integer fields (CU-022 precedent) but List/struct-typed fields do not bind (no list types, PAS-15(9)); constructor order Cancel=0/Complete=1/Recycle=2 preserved (PAS-18). Redeemer-driven input selection needs input enumeration [CAP:INPUT-ENUM].
- Datum field paymentTokens (String, position 7, tail; unread by source policy) dropped — String field types stay unevidenced (PAS-15(10)); fields 0-6 keep wire positions.
- Time fields typed Integer POSIX milliseconds; unit conversion is the identity (the surface PosixTime spelling, PAS-15(10)).
- BETA_TESTER_MPH const and the beta-tester service-fee waiver dropped — no input policy-membership predicate or Value ops (PAS-15(6)/(12)). [CAP:INPUT-ENUM] [CAP:VALUE-SUM]
- Service-fee computation dropped (getServiceFeeAmnt: percent arithmetic, 3-ada floor, 2-ada beneficiary floor; consts minServiceFeePercent/minServiceFeeLovelace) — no arithmetic beyond >= (PAS-15(11)); branches spell as if-expressions; function declarations stay off-surface (PAS-15(7)). [CAP:ARITH]
- Cancel signer either/or flattened fail-closed to both signatures (conjunction require-idiom, CU-017 recorded idiom; disjunction spells through the or-require idiom and was not used here); the neither-signed in-window reject has no reject form (PAS-15(4)).
- Cancel upper-bound time legs dropped (outer cancelWindowEnd > now and containment upper half) — the upper fence spells as EndsBefore (CU-138/CU-139 precedent); cancel time gate fail-open above window start.
- Cancel refund (value_sent_to(benefactor) >= referenced input's value) and cancel-fee-to-beneficiary legs dropped — no input lookup by txId/index (PAS-15(6)/(8)), no Value comparisons (PAS-15(12)). [CAP:INPUT-ENUM] [CAP:VALUE-SUM]
- Complete payout leg (value_sent_to(beneficiary) >= fold of redeemer-listed inputs) and exact treasury fee equality dropped — no input filter/fold, no computed-amount or exact-equality payment form (PAS-12, PAS-15(11)/(12)). [CAP:INPUT-ENUM] [CAP:LOOPS] [CAP:VALUE-SUM]
- Recycle one-year age gate (now > createdAt + 31,536,000,000 ms, source :72,:131) dropped — no time arithmetic (PAS-15(11), PAS-10); treasury signature kept. [CAP:ARITH]
- Trace labels '1'..'12' dropped — no trace/diagnostic form; a failed require aborts silently (CU-207/CU-208 precedent).
- Datum fields cancelFee, cancelWindowEnd, createdAt carried unread: their consuming legs are the dropped arithmetic, upper-bound, and age gates (CU-139 'paying' ABI-fidelity precedent).
- Validity lower-bound mapping corner (PAS-16 surface semantics; Phase 8 ValidityStart): the source reads the raw finite lower-bound value via `tx.time_range.start` (:70; `__helios__timerange__start` from enum field data discards the open/closed flag — pinned compiler makeRawFuncs.js:10906-10911), while `Context.Validity.StartsAtOrAfter/StartsAfter` compare against the effective lower bound F (closed b → b; open b → b+1 ms). Exact on the closed-bound class the repo's own off-chain emits (validFromSlot, tests/helios/escrow.test.ts:256-257). On the open-bound class both kept fences are one tick fail-open at the boundary: Cancel admits open b == cancelWindowStart − 1 (within the header's stated net directions); Complete admits open b == releaseDate where the source's strict `now > datum.releaseDate` (:120) rejects — a weaker instance beyond the enumerated payout/fee leg losses. Both sides reject infinite/malformed lower bounds, so no fail-closed corner. Cf. this unit's cabol/cardalog LIMITATIONS entries.
- Net acceptance relation (also stated in header per PAS-19): Cancel neither weaker nor stronger (stronger: single-signature, neither-signed, and pre-window cancels rejected; weaker: both-signature cancels without refund/fee or past window end accepted); Complete and Recycle strictly weaker than the source.

Lane uncertainties for the reviewer: Helios TimeRange::new/contains data semantics were grounded in the pinned HeliosLang compiler at compiler/35440c890c12 (makeRawFuncs.js:10695-10708, 10845-10903), not in the escrow repo itself; that pin grounding was verified accurate in review, and the one-millisecond sensitivity at the kept fences is the pin-independent raw-vs-effective lower-bound corner recorded in the dedicated entry above, not a build-pin effect. paymentTokens is read nowhere on-chain, so dropping it should not affect policy, but a reviewer may prefer a typed-placeholder relocation. Whether Cancel's signer either/or flattens to both-signatures (CU-017 idiom, chosen) or renders a single arm (CU-208 style) is the PAS-19 posture call review sets; the header's net-acceptance sentence covers both directions. I did not run the parse gate — controller-owned per the ask (no builds/parsers on this lane); mechanical self-checks (token order, hex const, forbidden constructs, clause order, punctuation) were run with grep/sed and passed.

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(benefactor), SignedBy(beneficiary), StartsAtOrAfter(cancelWindowStart), StartsAfter(releaseDate), SignedBy(treasury); 3-arm constr dispatch. Verdict battery pairs-3.json CU-210 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 18 contexts.

## r31 recorded-gap appendix (lane 90 r31 batch-07)

Cancel/Complete/Recycle value and fee legs: value battery CU-210-helios-escrow.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `EscrowPathValueLegsHold` at
check/compile (default and -O1) with no artifact shipped (battery
CU-210-helios-escrow.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
