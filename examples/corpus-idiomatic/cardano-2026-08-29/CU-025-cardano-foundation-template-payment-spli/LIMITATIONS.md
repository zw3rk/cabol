# LIMITATIONS — CU-025-cardano-foundation-template-payment-spli

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r27 B2): this unit ships no artifact; check and compile (default and -O1) refuse with [ABAS-E2279] at line 53 (`DIM FeeInputs AS Integer = Ctx.Inputs`); the gap needs a source guard per the line-1 comment.
- Diagnostic-vs-capability note: the diagnostic is a shape refusal (only `DIM <name> AS <type> = <Ctx>.Datum` as the first body item of a SPENDING validator is sanctioned); the gap is the output-credential-scan, input/lovelace-fold and fee-payer-change-correction projection per the line-1 comment.
- Closed-payee-set leg (payment-splitter.ak:38-41; list.unique/difference over output payment credentials) inexpressible - no transaction-output access on the locked surface (ABA-08: only Ctx.Signers/Ctx.ValidityStart) and no list set-operations; the leg keeps its REJECT statement below the check refusal (unreached; the unit ships nothing, so no fail-closed posture is deployed).
- Equal-split leg (payment-splitter.ak:43-94; per-payee fold of lovelace sums with fee-payer change correction, list.all equality against list.head) inexpressible - no iteration (ABA-13/ABA-20), no value predicates (ABA-20); the leg keeps its REJECT statement below the check refusal (unreached; the unit ships nothing, so no fail-closed posture is deployed).
- Recorded gap: check refuses this unit, so every spend rejects at the boundary (the source accepts spending transactions satisfying both legs). Non-spend purposes: the source fails them via else(_) fail, while this unit likewise rejects at the boundary since check refuses first.
- Validator parameter script_hashes (payees list) relocated into the decoded datum per the ABA-24(3) default (PARAMETER in a SPENDING CONTEXT body refuses, refusing probe ABA-20-param-select.abas); payee selection moves from script-hash creation to output-datum configuration, so the per-splitter-group distinct-address deployment property does not survive.
- Source datum is Option<Datum> and ignored (payment-splitter.ak:15-17,25,29); the artifact's DIM requires a present, well-formed datum - a recorded tightening (CU-029 corrected-artifact precedent), moot since check refuses at the DIM and the unit ships nothing.
- USES PaymentSplitterDatumV1 is a campaign-convention module name (CU-017 C-1); its record content (the source's policy-ignored owner hash plus the relocated payees list) is controller-owned schema provisioning (CU-017 C-3).
- The source's two Aiken property tests (payment-splitter.ak:107-355) are host-side harness code, not on-chain policy; the record translates the validator only.
- Redeemer { message: ByteArray } is ignored by the source (:26); no SELECT CASE is spelled (CU-041 precedent: an unused redeemer needs no CASE).

Lane uncertainties for the reviewer: Parse route NOT run: the work order prohibits running builds/parsers ('do NOT run builds, parsers, or any compiler - the controller verifies'), so no dune exec adabasic parse evidence exists from this lane; per the style guide's HARNESS note (sections/adabasic.md:29-33) the pre-lock route rejects TARGET PlutusV3 (ABAS-E2101), so the artifact is expected accepted-pending-route and the controller gate must reproduce/log the diagnostic (A5/A6). Hygiene checks I did run: shasum -a 256 of the source (matches e6d38077...), tab/trailing-whitespace awk (clean), file->ASCII, final byte 0a, forbidden-construct grep (clean), 54 lines. The datum record shape (owner hash + relocated payees list) is documented in comments only; module provisioning is controller-owned (CU-017 C-1/C-3; no schema registry in-repo per the CU-029 review). Lane id 'w1-cc-0025-adabasic' and 'date: 2026-09-22' written verbatim from the work order (ABA-24(2) names a wave-<unit-slug> shape; the ask's explicit values govern).

## cabol

- Closed-set leg (ak:38-41) inexpressible: no output scan, no address/payment-credential typing, no unique/difference set algebra (CBL-25) — dropped, not restated.
- Equal-split leg (ak:44-94) inexpressible: no lovelace_of value sums, no fee-correction arithmetic, no cross-payee equality of computed nets (CBL-25 value gap) — dropped, not restated.
- Whole policy inexpressible -> fail-closed reject-all (CBL-28(b)); net acceptance relation: strictly STRONGER than the source — accepts nothing where the source conditionally accepts compliant equal-split transactions; no input is accepted that the source would reject.
- No signer check fabricated: the source requires no signature, so adding VALIDATE SIGNATURE would invent policy (A2/CBL-26).
- script_hashes validator parameter has no parameter channel (LD-C3): relocated into the spending datum per CBL-30(3) default (CU-032 precedent) — instance/trust-model change; datum wire shape now [owner, payees...] vs the source's [owner].
- Datum owner field and redeemer message are unconsulted in the source and remain unconsulted; no datum/redeemer gating (source accepts Nothing and any redeemer message).
- Non-spending-purpose rejection (ak:102-104) realized by the TAG 1 SPENDING-INFO boundary (LD-C3), not by an in-body purpose check.
- REJECT BECAUSE literal is a CABOL addition (Aiken fail carries no message) per CBL-07, CU-041 precedent.
- Aiken use imports, pub type Datum/Redeemer declarations, and the two Aiken tests (ak:107-355) are not translated (A3, CBL-24, CBL-25 no user-defined types).
- Parse route not run (work order forbids parsers/builds; controller verifies) — locked forms expected rejected by the pre-lock route (A6 accepted-pending-route).
- Header source-commit/source-path/source-sha256/reviewer comment lines exceed col 72 — comment-only, CU-041/CU-017 precedent.

Lane uncertainties for the reviewer: 1) Reject-all vs a tightened signer gate: chose constant REJECT per CBL-28(b); the source has no signer policy (any payee settles), so a fabricated VALIDATE SIGNATURE would misstate policy — CU-017's karda/adabasic siblings took the same constant-reject posture. 2) PAYEE OCCURS DYNAMIC inside a datum: OCCURS DYNAMIC is attested on TX-INFO SIGNATORY (LOCK:20-22) and OCCURS 5 on CU-032's datum field; the DYNAMIC spelling on a datum field is unexercised — reviewer may prefer a literal bound. 3) Parameter relocation applied per CBL-30(3) default although payees are never consulted; the declared datum wire shape ([owner, payees...]) differs from the source's one-field datum — disclosed trust-model/ABI deviation. 4) Parse route NOT run (work order forbids parsers/builds; controller verifies); locked forms are expected rejected by today's pre-lock route — A6 accepted-pending-route applies.

## cardalog

- Closed-set leg (every distinct output credential a payee, payment-splitter.ak:38-41) inexpressible: no negation/universal form, no output-credential relation (CLG-15)
- Per-payee output lovelace sums (:51-62): tx_output/2 + sum/3 are pre-lock pending-route idioms only (CLG-11); unused here as no consumer exists
- Per-payee input sums by source credential (:64-75): no input relation attested anywhere on the surface
- Fee read and correction out - (in - fee) (:77-84): no fee relation and no arithmetic construction form (only ground comparisons attested, CLG-07)
- payee_input_sum > 0 branch: if-then-else excluded (CLG-08/CLG-15)
- All-nets-equal test (:87-94): no equality-of-computed-values form over the payee set; option.or_else(list.head) plumbing has no form
- Net acceptance relation: strictly STRONGER than the source (every conditionally-accepted spend rejects; CLG-17 sentence in header)
- Validator parameter script_hashes: List<VerificationKeyHash> has no locked construct; datum relocation declined (tightens accept-any-datum handling; no list-typed datum field), no deployment relation declared, no hex fabricated; source test instantiations (:226-233, :335-342) stay source-side
- Datum (owner key hash) and redeemer (message bytes) declared but never consulted in source; faithfully left undecoded
- No traversal_bound/2 declared: tx_signer/2 never called; an unused bound is a located error (LD-D2)
- Aiken test blocks (:107-355) are off-surface, not translated
- Artifact is accepted-pending-route (A6): locked forms uncheckable on today's dune route; schema modules are named-but-unresolved products (CLG-15)

Lane uncertainties for the reviewer: The reject-all spelling (export_validator on a clauseless predicate) is the CLG-17-named posture ('no satisfying clause') but its checker legality is unverifiable today: the locked-surface route rejects locked forms (accepted-pending-route, A6), so I could not run any check beyond static self-checks (token order, comment form, foreign-syntax grep — all run this session). If the future checker treats a clauseless exported entry as a located error, the alternative is CLG-17's no-export posture (omit export_validator) or a sibling-language-style forced fail-open; that call belongs to the queued senior review. The payee-list parameter likewise had two defensible treatments (datum relocation vs no-call-site limitation); I followed CU-019's finer-grained precedent plus the PasCard sibling's datum-tightening argument.

## karda

- Whole acceptance condition inexpressible: no sanctioned TxInfo view exposes inputs, outputs, values, or fee (KRD-15(5)/(6)), so the closed-set payee leg (source 38-41), the fee-corrected per-payee sums (43-86), and the equal-net check (87-94) are all untranslatable; splitLogic states each leg in comments and returns 0b (fail-closed, CU-017 posture).
- Net acceptance relation: strictly STRONGER than the source - it accepts nothing where the source conditionally accepts compliant equal-split spends; no input is accepted that the source would reject.
- script_hashes (List<VerificationKeyHash>) payee parameter not relocated: KRD-19(3) datum relocation needs an unattested list-typed constrType field and would move payee selection from script instantiation to output-datum configuration (trust-model change); recorded as a capability gap (the cabol sibling could relocate under its own law, so the unit's datum records differ per language). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's value is non-integer Data (TxOutRef/ByteArray/Value/list), and the landed channel consumes declared parameters as integer bounds (unIData) — a parameter-consuming form for non-integer Data is the named unblocking stage. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Required-Just datum: the locked combinator demands a decodable SplitDatumV1.SplitDatum on the spent UTxO; the source ignores its Option<Datum> and accepts None - datum-less spends now reject at the datum boundary (absorbed by the fail-closed posture; same forced deviation recorded and accepted at CU-029).
- Redeemer {message: ByteArray} unrepresented (the combinator passes no redeemer); unused in the source, so no acceptance change.
- No signer gate fabricated: the source deliberately requires no signature (any payee may settle); adding one would misstate the policy.
- Source's two Aiken tests (should_split_equally, payment_splitter_should_fail) are host-side test code with no locked-surface counterpart.
- Non-spending purposes reject at the combinator's script-info tag boundary, realizing the source's else(_) fail (102-104) via the library contract rather than an artifact else-arm.
- Syntax check not run: 'dune exec karda -- check <file>' was not executed (ask forbids running parsers/compilers; controller verifies at the wave integration gate; per the style guide verification note the base-commit route rejects the locked surface, so locked-form artifacts are accepted-pending-route per A6).

Lane uncertainties for the reviewer: Lane id: the ask pins 'w1-cc-0025-karda', which does not match KRD-19(2)'s 'wave-<unit-slug>-karda' pattern; I followed the ask verbatim (the sibling cabol artifact uses the same w1-cc-0025 shape, so the unit is internally consistent). Reviewer token written as the ask's full value 'queued (a senior review is pending; you never self-accept)' (matches the sibling; pilot artifacts carried bare 'queued'). Datum module named SplitDatumV1/SplitDatum per the reviewed CU-029 domain-naming precedent since the source type is literally 'Datum'; field name 'owner' kept faithful. No syntax check was run: the ask forbids running parsers/compilers and the style guide records the base-commit route rejects the locked surface; controller verifies at the wave integration gate (accepted-pending-route per A6). Bare-0b fail-closed body follows reviewed CU-017, the identical zero-expressible-legs case.

## pascard

- Net acceptance relation: the artifact accepts every spending context, strictly WEAKER than the source, which accepts only fee-corrected equal splits inside the closed payee set - documented fail-open (PAS-19; PAS-15(4) leaves no reject spelling), a recorded deviation, not a silence.
- Closed-payee-set leg (list.unique/difference membership over output credentials, payment-splitter.ak:38-41) unexpressible: PAS-12 forbids manual output scans; PAS-15(6) no collection iteration; no unique/difference combinators declared.
- Equal-split leg (per-payee lovelace_of sums :47-86, net equality :87-94) unexpressible: PAS-15(11) no arithmetic and no equality (only >= evidenced), PAS-15(12) no Value operations, no per-credential output/input accessor.
- Fee-payer change branch (payee_input_sum - fee, :77-84) unexpressible: PAS-15(5) no if/then/else; cond is also inequality arithmetic (PAS-15(11)).
- Option/list plumbing (list.head with option.or_else, :91) unexpressible: PAS-15(8).
- Script parameter script_hashes: List<VerificationKeyHash> (:23) has no validator-parameter construct on this surface; not instantiated and no payee key hash fabricated (FAM-2/PAS-21.3); the source's own five-payee test instantiation (:226-233, :335-342) stays source-side; NOT relocated into the datum because nothing consults it and a typed datum binding would tighten the source's accept-anything datum handling (differs from the cabol sibling's datum relocation).
- Datum (owner key hash) and redeemer (message bytes) are declared but never consulted in the source (:25-26); no decode added, so the artifact accepts any datum including none, exactly as the source does.
- No signer, deadline, or minimum-amount constraint added: the source policy demands none (tests' extra_signatories is transaction construction, not policy).
- The two Aiken test blocks (:107-355) are off-surface and untranslated.
- Sibling-posture note for controller reconciliation: cabol renders this unit fail-closed (CBL-28(b)); the pascard surface cannot spell unconditional rejection (PAS-15(4)) and has no not-exported posture, so the unit's languages tell different acceptance stories (PAS-19 leaves posture to review).
- Parse gate dune exec pascard -- parse NOT run by this lane (ask forbids parsers/builds/compilers); controller verifies (A5/A6).

Lane uncertainties for the reviewer: The work order did not pin a PAS-17 shell, so I chose shell 4 on the CU-084 pascard precedent, the only sanctioned rendering when the whole policy is inexpressible. Sibling disagreement for the controller to reconcile: the cabol lane for this same unit renders fail-closed (reject-everything), but pascard has no reject statement (PAS-15(4)) and no not-exported posture, so this artifact is documented fail-open; PAS-19 says review sets the posture. The reviewer header token is written verbatim as this ask pinned it, 'queued (a senior review is pending; you never self-accept)'; pilot convention was bare 'queued'. Parse gate dune exec pascard -- parse NOT run: the ask forbids parsers/builds; expected to parse as shell-4 route forms per CU-084's acceptance, controller verifies per A5/A6. Source sha256 verified this session via shasum -a 256 and matches the pinned e6d38077...dcf7d2.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-025-cardano-foundation-template-payment-spli agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
