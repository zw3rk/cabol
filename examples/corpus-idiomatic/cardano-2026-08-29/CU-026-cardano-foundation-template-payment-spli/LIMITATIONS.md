# LIMITATIONS — CU-026-cardano-foundation-template-payment-spli

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3a re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Split SPENDING CONTEXT Ctx`) with a `TYPE InInfo` view of the transaction inputs, a `TYPE LedgerOut` view of an input's value entries, folds over `Ctx.Inputs` and `Ctx.Outputs`, and helper FUNCTIONs; it compiles at default and -O1 through the shared `Cardano_ir` lowering. The v0.1.0 reject-all spelling and its datum-relocated payee record are retired.
- Policy carried (PaymentSplitterValidator.scala:39-128): the own input is resolved through the spent reference (:51-52); exactly one input belongs to a payee (:59-62, :75-77), every other input is an ADA-only contract input (:63-72); every output pays a payee key and each payee's outputs are summed (:79-92); every payee is paid, every non-funding payee receives one identical split (:94-109), and the leftover of the contract inputs stays in [0, payee count) (:110-119). All legs are executable code. The source overrides only `spend` (:39-45), so other purposes reject.
- The `payeesData` parameter (:47-49) is `PARAMETER Payees AS ByteString`: the concatenation of the payees' 28-byte key hashes, applied from the `--params` sidecar (SUB-PARAM-1 applies bytes and integers); the datum no longer carries the payee list. The artifact serves 0 to 8 payees (static unroll bound) and checks that they are pairwise distinct, because a repeated payee makes `payees.length === nPayed` (:109) fail on every spend of the source. An instance with more than 8 payees, or a payee string that is not a multiple of 28 bytes, rejects every spend: that is the stated subset of this PARTIAL class (the source takes any payee count).
- The source ignores datum and redeemer (:41-43); the artifact reads neither, so datum-less spends and any datum or redeemer shape keep the source's verdicts.
- ADA-only contract inputs (:67-70, `withoutLovelace.isZero`) are judged by the input value holding a single policy entry, which is the ledger-normalised form; a value carrying an explicit zero-quantity token entry is not exercised by the battery.
- Verification: 31 battery rows (12 accept/accept, 19 reject/reject, 0 disclosed) over a three-payee instance, default and -O1, approved pluc; the source verdicts were derived by hand from the cited lines and cross-checked by an independent model of :51-127 over the same fed transactions.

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

- Wave 3a (open-world re-expression): the unit is `PlutusV3.spending[`data; `data; splitLogic]` with the three payees (the source's `payeesData` script parameter, PaymentSplitterValidator.scala:40,47-49) as instance 0x literals pa, pb, pc. The v0.1.0 route (the E2905 `EqualSplitPayoutHolds` refusal) no longer exists; this artifact replaces it.
- Decided legs, all as masked folds over the ledger columns: exactly one payee input (the fee payer) and every other input at the own script (:56-73); every output pays a payee key (a script-credential output has no payee key, :85-87) and every payee is paid (:109); the non-fee-payer payees receive one equal amount (:99-106); contract inputs minus (payee count * split) lies in [0, payee count) (:114-119). The fee payer is the payee that has an input; its own output amount cancels out of the equal-split sum exactly as in the source.
- Net acceptance relation: 30-row original-shaped battery, 14 original accepts, 16 original rejects, 28 MATCH + 2 disclosed DIFFs. Claim: PARTIAL.
- Disclosed DIFFs: contract-input-with-token is a WRONG-ACCEPT: the source rejects a contract UTxO holding native tokens (:64-70, `withoutLovelace.isZero`); the surface has no whole-value column, so the artifact sums lovelace only, does not see the tokens and accepts where the source rejects. accept-datum-less-spend is fail-closed: the source takes `Option[Data]` and ignores it, while the Karda spending prelude binds the datum first, so a datum-less spend rejects.
- Datum rows: the source's datum is unread `Data` (:41), so every datum-carrying row is an unwired probe of the unread datum; the artifact decodes `data and ignores the value (verdicts match on those rows).
- Fixed payee count: the artifact states three payees; the generic `payees.length === nPayed` and per-payee fold (:94-109) are the same decisions over a longer list, and a different payee set is a different instance literal.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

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
