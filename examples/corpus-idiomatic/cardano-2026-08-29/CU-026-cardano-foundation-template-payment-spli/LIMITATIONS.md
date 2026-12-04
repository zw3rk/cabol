# LIMITATIONS — CU-026-cardano-foundation-template-payment-spli

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Whole policy inexpressible: locked context exposes no tx input/output/value/own-input resolution (refusing probes ABA-08-ctx-inputs.abas, ABA-08-ctx-outputs.abas) - validator fails closed with one REJECT (ABA-22 reject-all); net acceptance relation: artifact accepts strictly fewer spends than the source (it accepts none).
- No iteration/map/sum on locked surface (ABA-13/ABA-20): input fold (Scala:56-77), output fold with per-payee AssocMap sums (79-92), and payee fold (94-109) are untranslated.
- ADA-only contract-input rule (63-71), exact-split rule (102-106), all-payees-paid rule (109), and 0 <= remainder < nPayed (116-119) are unenforced; stated in the narrative only.
- Validator parameter payeesData relocated into the decoded datum (ABA-24(3), CU-029 pattern): payee selection moves to output-datum configuration - recorded trust-model change.
- Source's ignored Option[Data] datum now required well-formed at the DIM (LD-A3) - fail-closed tightening, moot under reject-all.
- Source's payer test is input-address-based, not a signature check; Ctx.Signers deliberately NOT used as a stand-in (would be a semantic swap).
- USES PaymentSplitterPayeesV1 is a campaign datum-module stand-in (no schema products resolve at this base); deliberately distinct from sibling CU-025's PaymentSplitterDatumV1 because the datum shapes differ.
- Parse gate not run by this lane (L-4): 'dune exec adabasic -- parse' was not executed; locked-surface conformance argued from the fixture, Phase 8 authority, and style guide; controller owns A5/A6 verification.

Lane uncertainties for the reviewer: Contract/validator names kept identical to sibling unit CU-025 (FamilyPaymentSplit/Split); names carry no ABI meaning (LD-A3) and the controller may rename. PaymentSplitterPayeesV1 schema stand-in is a naming choice per the CU-022 shape-difference precedent (no schema products resolve at base 2c2700d); controller may reconcile with the registry. Header date pinned to 2026-09-22 by the work order although authored 2026-09-23 (followed the ask). Single-payee corner (split=None, Scala:110-111) skips the remainder check in the source; noted for completeness, immaterial under reject-all. Reviewer is literally 'queued'; a senior review is pending and I never self-accept.

- Check and compile (default and -O1) refuse with [ABAS-E2287] at CU-026-cardano-foundation-template-payment-spli.abas:77:19 (ledger diagnostic; r29 B4 record).

## cabol

- All seven acceptance legs (own-input lookup via findOwnInputOrFail; input classification with fee-payer uniqueness and contract-input ADA-only; fee-payer presence; output credential scan with per-payee lovelace sums; closed-payee/equal-split/change legs; payees.length===nPayed census; 0<=reminder<nPayed bounds) are inexpressible on the locked surface - no input/output/credential/value introspection, no list-length intrinsic (CBL-25); documented in banner, not silenced.
- Posture CBL-28(b) fail-closed: body is a single REJECT BECAUSE; net acceptance relation strictly STRONGER than the source (accepts nothing the source could accept; accepts no input the source rejects).
- Validator parameter payeesData relocates into the spending datum (CBL-30(3) default; CU-025 precedent) - instance/trust-model change: payee selection moves to output-datum configuration; the artifact never consults it.
- Source datum payload is untyped Option[Data]; the artifact imposes the typed PAYEE key-hash-list shape for the relocation, so a source-accepted Just(<other Data>) datum now rejects at decode (disclosed deviation).
- No signer or time gate fabricated: the source requires neither signature nor deadline (typed SIGNATORY/TIME-RANGE boundary views declared per the canonical profile but unused by policy).
- Parse/compile verification not run - interdicted by the lane ask (no builds/parsers/compilers); controller owns route verification (locked forms expected pending-route per style-guide A6).

Lane uncertainties for the reviewer: Two defensible spellings exist for the source's untyped Option[Data] datum: the attested TAG 0 + typed-children form used here (CU-025 precedent; imposes the PAYEE shape, disclosed) versus an unattested OPTIONAL-without-TAG or plain USAGE DATA leaf (more permissive, no LOCK/FC precedent). I chose sibling consistency. TxInfo TIME-RANGE/SIGNATORY typed views are retained per the canonical LOCK TxInfo profile though the source consults neither - they add decode-time shape checks the source lacks (standard in every accepted artifact). Reviewer-token string follows this ask verbatim (CU-022 used a shorter variant). Parse/compile NOT run: the ask interdicts builds/parsers/compilers; locked forms are expected pending-route per style-guide A6. Controller owns route verification and CU-025/CU-026 cross-unit reconciliation.

## cardalog

- Whole acceptance condition inexpressible -> CLG-17(b) fail-closed reject-all; net acceptance relation strictly STRONGER than source (every source-accepted spend rejected; nothing source-rejected accepted); sentence recorded in artifact
- No attested relation reads transaction inputs -> fee-payer selection/exclusivity legs (Scala 56-77) untranslated (data-access gap, CLG-15)
- Value-token inspection withoutLovelace.isZero (67-70) has no value form -> contract-input ADA-only leg untranslated
- Output-to-script ban + closed payee set + all-paid (85-109) need universals/negation over output credentials and the payee parameter; tx_output/2 + sum/3 are pre-lock pending-route anyway (CLG-11 caveat)
- Equal-split test (102-106) needs cross-payee equality of per-payee sums - no locked form
- Floor-division remainder bound (112-119) needs arithmetic construction over aggregates incl. gapped sumContractInputs - only ground comparisons attested (CLG-07)
- payeesData parameter unrepresentable (CLG-19.3): datum relocation declined (variable-length list has no datum field form; would tighten accept-any-datum handling), no deployment relation (no expressible call site), no hex fabricated
- Source declares untyped Option[Data] datum -> no datum module imported (deviation from sibling CU-025's file shape, forced by the source); datum presence unconstrained, matching source
- Source fail(...) diagnostic strings have no on-chain counterpart - dropped (CU-022 precedent); rejection behavior preserved
- No signer/time policy in source -> tx_signer/2 unused so NO traversal_bound declared (LD-D2 located error if added)
- Locked-form artifact accepted-pending-route (A6); dune check route not run by this lane (forbidden), controller verifies

Lane uncertainties for the reviewer: Route check NOT run: the ask forbids lanes running parsers/compilers; accepted-pending-route (A6) status is recorded in the artifact and today's route is known to reject locked forms (style guide Read-first 1, HARNESS baseline 2026-09-22) - the controller verifies. Posture follows the reviewed, accepted CU-025 sibling precedent (same template's aiken variant, also clauseless reject-all); this Scalus variant's legs are gapped at least as deeply, so the conclusion is independent, but a senior reviewer may re-judge the no-datum-module choice (I declined importing payment_splitter_datum_v1 because this source declares an untyped Option[Data], unlike the aiken source's typed Datum). Lane id written as the ask mandates (w1-cc-0026-cardalog) despite CLG-19.2's wave- scheme. The optimized stake-validator sibling in the same repo directory is NOT this unit's pinned source.

## karda

- Whole policy body is fail-closed (0b): no sanctioned TxInfo view exposes inputs, outputs, values, fee, or the spent output reference (KRD-15(5)/(6)); net acceptance relation: strictly STRONGER than the source — it accepts nothing where the source conditionally accepts compliant equal-split payouts.
- Script parameter payeesData (List of payee key-hash byte strings, source 40, 47-49) has no locked home; KRD-19(3) datum relocation needs an unattested list-typed constrType field and would move payee selection from script instantiation to output-datum configuration (trust-model change) — recorded gap, never fabricated. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's value is non-integer Data (TxOutRef/ByteArray/Value/list), and the landed channel consumes declared parameters as integer bounds (unIData) — a parameter-consuming form for non-integer Data is the named unblocking stage. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Datum deviation: the source datum is Option[Data] and ignored, but the locked combinator requires a Just SplitDatumV1.SplitDatum, so spends here must carry a decodable datum (KRD-15(3)); the datum module pins no source-derived field shape.
- Own-input credential resolution findOwnInputOrFail(ownRef) (source 51-52) is inexpressible — the locked combinator deliberately ignores the SpendingScript output reference.
- All source failure legs — second fee payer (62), non-ADA contract inputs (63-71), foreign input (72), missing fee payer (75-77), script outputs (85-87), non-payee outputs (98), unequal split (102-106), unpaid payees (109), remainder bound (116-119) — collapse into the single 0b rejection; their distinct failure messages are not spelled.
- The source's naive-vs-optimized (stake-validator) design note and meshjs ScalaDoc reference are documentation only; OptimizedPaymentSplitterValidator was not translated (not this row's source).
- No syntax-route check executed: parser/compiler runs are forbidden for this lane; the artifact is accepted-pending-route per A6, to be re-verified at the wave integration gate.

Lane uncertainties for the reviewer: SplitDatumV1 is named by sibling convention (CU-025 karda, fixture VestingDatumV1 pattern); the Scalus source pins no concrete datum shape (datum: Option[Data], never consulted), so the module's field layout is unspecified here and owned by the product datum library contract. The lane id w1-cc-0026-karda is the ask's literal value and matches the CU-025 sibling, though KRD-19(2) spells unit-based ids wave-<unit-slug>-karda; I used the ask's exact value. No syntax route check was run: this lane is forbidden from parser/compiler execution, and the base-commit route rejects the locked surface (style-guide verification note), so A6 accepted-pending-route applies; the controller verifies.

## pascard
- Lane l88 r27 (batch B3, verified centrally):
- RECORDED GAP (lane l88 r27, ADDENDUM 13(3)): The pre-conversion bare-accept shell is fail-OPEN: it accepts non-compliant splits the source rejects (contract-input partition PaymentSplitterValidator.scala:56-77, per-payee output scan and accumulation :79-92, split equality and remainder bound :94-127), value-proven by r27 battery CU-026.prefail (1 accept-of-reject row at default and -O1, pinned pluc). The honest guard is the source's validator parameter `payeesData: Data`, decoded to `List[ByteString]` (PaymentSplitterValidator.scala:47-49): the payee collection every output credential must belong to. The proposed replacement carries that collection as `PayeesDatum.payees: list of PaymentKeyHash`; no leg can read a collection, so `pascard check` and `pascard compile` (default and -O1) refuse with the located diagnostic `CU-026…pascard:74:1: error: [PASC-EP-E008] the datum record holds values the legs cannot read`. The input partition, output scan, per-payee fold, split equality, remainder arithmetic, Option plumbing, and fail(...) rejections stay inexpressible (PAS-15(4)(5)(6)(8)(11)(12)). `pascard parse` still exits 0. R27 battery CU-026.json verifies the refusal (CLAIM-VERIFIED RECORDED-GAP).

- Whole acceptance predicate inexpressible: artifact is the bare spending shell (PAS-17 shell 4); bare accept failed OPEN (retired form) against the source's restrictive equal-split policy; net acceptance relation strictly WEAKER than source.
- Input-partition leg (PaymentSplitterValidator.scala:56-73) untranslated: collection iteration PAS-15(6), if/else PAS-15(5), Value ops withoutLovelace/getLovelace PAS-15(12), fee-payer Option state PAS-15(8), fail() channel PAS-15(4).
- Output scan and per-payee AssocMap fold (Scala:79-92) untranslated: iteration PAS-15(6), lovelace Value ops PAS-15(12), AssocMap undeclarable, script-output fail channel PAS-15(4).
- Equal-split leg (Scala:94-107) untranslated: runtime payee-list membership/length PAS-15(9), Option state PAS-15(8); `=` is evidenced per CU-022/CU-058 precedent (the retired wording claimed only >= (retired form, superseded r32)); the membership/length legs are the remaining blockers.
- All-paid check payees.length === nPayed (Scala:109) and remainder bound [0, nPayed) (Scala:110-127) untranslated: + - < arithmetic PAS-15(11), getOrFail Option unwrap PAS-15(8).
- Payees validator parameter (payeesData: Data, Scala:37,40) has no surface form: not instantiated, not relocated to datum, no key hashes fabricated (PAS-21(3)); the CU-025 sibling resolution for the same template.
- findOwnInputOrFail own-credential lookup (Scala:51-52) untranslated: no self-inspection form on this surface; the purpose spending clause is the closest sanctioned pinning. [CAP:INPUT-ENUM]
- Datum (Option[Data], Scala:41) and redeemer (Data, Scala:42) are unused in source: left unconstrained — decode and redeemer dispatch stay unadded (source passes absent and present datums alike).
- Explicit signature, deadline, and minimum amount are all missing from the source policy; none added (the fee payer authorizes only via the ledger-level key-locked input).
- PAS-19 posture: the refused pre-conversion body renders the source leg as bare accept (evidenced by r27-batteries/CU-026.prefail.json rows accept-compliant-split, reject-script-output); no artifact ships; rung (c) textual conditions are not met (source leg is restrictive, not no-op); ruling deferred to queued senior review per CU-025 precedent.
- Parse gate not run — the ask forbids running parsers/compilers; controller verifies (route-register shell expected to parse per style-guide parse-gate note).

Lane uncertainties for the reviewer: Two rulings belong to the queued senior review. (1) Posture: bare accept is the only spellable posture (no reject statement PAS-15(4), no always-false guard form), but PAS-19 rung (c) is textually for no-op-ish source legs while this source leg is restrictive; sibling CU-025 took the identical posture for the same template's Aiken validator and deferred the ruling — this lane follows. (2) Payees parameter: PAS-21(3)'s default is datum relocation, declined per CU-025 (nothing consults it; no expressible check could consume a runtime payee collection; relocation would tighten the accept-anything datum); a reviewer could prefer relocation anyway. Program name completes the truncated slug 'payment-spli' to 'PaymentSplitter' plus a Scalus suffix, mirroring the CU-021/CU-022 pair. Parse gate NOT run (ask forbids parsers); route-register shell expected to parse per the style-guide parse-gate note.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-026-cardano-foundation-template-payment-spli agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=0/1 rejects=5/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-026-cardano-foundation-template-payment-spli_battery.py.
- Disclosure: CLG-17(b) reject-all artifact; 1 source-accepted equal split disclosed, 5 source rejects matched.
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The inputs fold, outputs fold and payee-classification legs (PaymentSplitterValidator.scala:56-126). Value-proven by r31
  battery CU-026-cardano-foundation-template-payment-spli.prefail (the pre-gap artifact REJECTS the source-accept-shaped accept-equal-split
  row, CLAIM-NOT-VERIFIED at default and -O1, pinned pluc). Input/output/value traversal cannot be restored on
  the locked surface, so the artifact now refuses: the honest guard EqualSplitPayoutHolds[tx;datum]
  spells the source check with an inexpressible operand, and `karda check` / `karda compile`
  refuse with the located KARD-E2905 diagnostic (converted examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.karda line 82); no artifact
  ships. Battery CU-026-cardano-foundation-template-payment-spli.json re-verifies the refusal (CLAIM-VERIFIED). The PARTIAL
  rejection-subset reading of this unit is superseded.
