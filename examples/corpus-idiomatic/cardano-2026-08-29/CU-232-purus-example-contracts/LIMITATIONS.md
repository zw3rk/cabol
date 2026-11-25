# LIMITATIONS — CU-232-purus-example-contracts

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Source constant "woop" is 4 bytes (x"776F6F70") and cannot occupy the 28-byte PAYMENT-KEY-HASH leaf (LD-C3 28-byte check; compiler VALUE-width check #151, CU-084:44-47); WS-PKH is a VALUE SPACES deployment placeholder — compile-time constant becomes deployment-time key selection (instance/trust-model change, CBL-30(3)). A padded 28-byte literal was rejected as a fabricated constant (would compare a different bytestring than equalsByteString). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — PKH as a declared leading Data binder with the deployment-selected key applied from the sidecar (compile-time constant becomes declared deployment configuration); the padded-literal refusal stands (no fabricated constants); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Boundary strengthening: SIGNATORY PIC X(28) PAYMENT-KEY-HASH OCCURS DYNAMIC makes the bind reject any non-28-byte signatory; the source scans a raw BuiltinData list with no length discipline (:47-48).
- Net acceptance relation (CBL-28): as shipped, neither weaker nor stronger — on real-ledger inputs both accept nothing (no real 28-byte signatory equals 4-byte "woop"; all-space key matches no real signatory); in hand-built Data the accept sets are disjoint (source accepts a 4-byte "woop" signatory, rejected here at the bind; artifact would accept a 28-space signatory, rejected by the source). Filled with deployment key K, the artifact is weaker than the source on real-ledger inputs (K-signed txs pass; nothing passes the source).
- TIME-RANGE stays typed per the locked anchor though no policy references it (source has no time check) — CU-031:89-92 idiom, disclosed.
- No BYTE-STRING-typed signatory view is attested on the locked surface, so a raw 4-byte constant comparison is recorded as a gap (CBL-25/26), not improvised.
- LIMITATIONS.md not written by this lane: the convention (CU-111 header) is controller assembly from lane self-reports; the unit dir was created new with only the .cabol artifact.

Lane uncertainties for the reviewer: 1) purpose=spending is inferred: the file has no explicit purpose marker; validate's three-arg datum/redeemer/context shape is the Plutus Validator type and the module is CoreFn/Validator (CU-111 purpose-inference precedent). 2) Posture for the unspellable 4-byte constant: I chose the CU-084/CU-031 deployment-placeholder rung (constant becomes a deployment substitution, disclosed trust-model change); if the controller prefers reject-all (CBL-28(b), CU-017 shape), the single leg collapses to REJECT BECAUSE. 3) Parser/compile NOT run (lane-forbidden per ask); locked forms expected rejected by today's pre-lock route (style-guide A6) — controller verifies. 4) Source hash verified this ask: shasum -a 256 returned exactly c11d9354...80b7d.

## pascard

- No named-helper form on the locked surface (PAS-15(7)): equalsPKH/validateIfSignedBy/validate with where-bindings are inlined into the single SignedBy guard; the policy is fully covered by that guard.
- Constructor-pattern destructuring (ScriptContext cxt / TxInfo info / info.signatories, purs:45-48) and the anyList traversal have no surface form; subsumed by Context.Tx.SignedBy over the bound context.
- Source key literal encodeUtf8 "woop" = 4 bytes 776f6f70 has no 56-hex PaymentKeyHash form (Phase 8 LD-P3): rendered as the PAS-21(3) disclosed 56-zero placeholder const; net acceptance relation is neither-weaker-nor-stronger modulo that instantiation (stated in header).
- The source's commented-out sketch block (not/foo/go/aTest list-map unfolding helpers, purs:6-38) is inactive test scaffolding, not policy - untranslated.
- Parse gate `dune exec pascard -- parse` not run (barred by the ask); controller verifies per A5/A6.

Lane uncertainties for the reviewer: Purpose `spending` is inferred from the three-BuiltinData (datum, redeemer, context) validator shape; the source names no purpose (CU-148 posture, disclosed in header). Const named `owner` per the CU-019:40/CU-039:66 allowed-spender convention; the source's where-name is pkh (purs:53) - a disclosed relabel with no ABI effect. Parse gate NOT run: the ask bars parsers/compilers; shell-2 route-register forms (same shape as accepted CU-019/CU-169) are expected to parse but the check is the controller's (accepted-pending-route posture, A5/A6). Lane id `w6-cu-232-pascard` follows the same-wave sibling form (w6-cu-169-pascard, w6-cu-175-pascard) rather than the longer PAS-21(2) literal; both are unit-based.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(owner zero-key const). Verdict battery pairs-2.json CU-232-purus-example-contracts agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2206] at line 69 ("no implicit coercion").
- Diagnostic-vs-capability: the diagnostic is a shape/type refusal (signer-view initializer vs Integer DIM), not a missing-capability refusal; the gap is the pinned 4-byte woop key (unnameable: no key-literal spelling, FAM-2) plus the raw-signatory byte-equality scan per the line-1 header guard.
- Key relocation (trust-model deviation): the source pins the required signer at module level (Validator.purs:53); the file reads it from the spent output's datum — key selection moves from validator configuration to output-datum configuration. No acceptance relation is claimed: this unit ships no artifact (see RECORDED GAP above).
- No sanctioned AdaBasic constant-literal key spelling exists (FAM-2 leaves it an open decision; ABA-16); no key hash was fabricated — the source's own key is the 4-byte UTF-8 encoding of "woop", example content, not a well-formed 28-byte key hash.
- equalsPKH/anyList (:39-43) are not separately rendered — anyList needs iteration over the signatory list (no loop/recursion; named FUNCTIONs exist, verified compiling on this base, but add no coverage here; LET-like named intermediates for the where-chain :44-48 have no spelling, [ABAS-E2101], so it inlines into the context projection); their equality+any semantics are absorbed by typed IN membership per LD-A3.
- Commented-out source block (:6-38: not/foo/go/aTest CoreFn helpers) is inactive source commentary with no on-chain counterpart; not translated. Purus module/import scaffolding (:1-3) is language plumbing, not policy.
- Source ignores datum and redeemer (:42), so no SELECT CASE is rendered (CU-148 precedent); the artifact's datum is introduced solely by the parameter relocation.
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2206] at line 69; no artifact ships (see RECORDED GAP above).
- Row CC-0232 is an example collection; the artifact renders the pinned source file (tests/purus/passing/CoreFn/Validator/Validator.purs), which is the row's whole subject (directory holds only that file beside build output).

Lane uncertainties for the reviewer: Naming choices (CONTRACT FamilyPurusSignatureValidator, VALIDATOR SignedSpend, USES SignerDatumV1, local SpendDatum, field RequiredSigner) are ABA-17 judgment calls; validator name has no ABI effect (LD-A3) and a reviewer may relabel. Purpose `spending` is inferred from the 3-BuiltinData-argument entry; the source names no purpose. Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2206] at line 69; no artifact ships. Schema module SignerDatumV1 is a stand-in per the <Noun>DatumV1 convention; whether the controller's schema registry needs an entry is outside this lane. LIMITATIONS.md/VERIFICATION.md/SOURCE.md are controller-assembled (CU-148 precedent; W6 siblings CU-169/CU-170 likewise carry only language files) — my lane limitations are in this result.

## karda

- No locked validator-parameter form and no frozen identity-literal spelling (KRD-15(1); authority 190-192, 1267-1269, 1280-1281): the pinned key travels in the datum field owner — key selection moves from validator configuration to output-datum configuration; the source's fixed one-key deployment does not survive.
- The source's key is the 4 bytes 776f6f70 (encodeUtf8 "woop"), not a well-formed 28-byte PubKeyHash (authority 956-958): no datum on this surface can name it, so the two accept sets cannot literally coincide; none was fabricated.
- Spend now requires a decodable one-field PubKeyDatum on the spent UTxO where the source ignores its datum (datum-less spending unattested, KRD-15(3)) — the only structural accept-relation deviation.
- No redeemer reaches the locked policy (KRD-15(4)) — sound here: the source policy is redeemer-blind (purs:42).
- equalsPKH/anyList and the where-destructuring chain have no named-helper form on the locked surface; subsumed by membership (KRD-10) and the combinator boundary (KRD-04).
- Commented-out sketch block (purs:6-38: not, foo/go, aTest/go) untranslated — inactive test scaffolding, no on-chain counterpart.
- Parse gate not run by this lane (L-4/A5; ask forbids parsers): accepted-pending-route, controller verifies — the base-commit route rejects locked forms (karda.md:239-252).

Lane uncertainties for the reviewer: Parse gate NOT run (barred by the ask; controller verifies per A5/A6) — accepted-pending-route: the base-commit route rejects locked forms (karda.md:239-252). PubKeyDatumV1 is named, not a repo file — same status as the fixture's VestingDatumV1 (CU-148 LIMITATIONS precedent); schema-registry entry is outside this lane. Unit posture note for the controller (KRD-18): subject is consistent (the single signer leg) but the key carrier differs by language law — pascard used the disclosed all-zero placeholder const (PAS-21(3)), abas and karda used datum relocation (ABA-24(3)/KRD-19(3)); each discloses its own trust-model change. Names owner/signedByLogic and require message "unauthorized" are introduced (source is anonymous, no failure text); a reviewer may relabel freely.

## cardalog

- The source's pinned key encodeUtf8 "woop" (4 bytes 776f6f70, verified via printf|xxd) has no literal on this surface: pkh/1 requires exactly 56 hex (LD-D4) — rendered as the CU-148 56-zero instantiation placeholder, disclosed in the header with the source bytes recorded, never rewritten into the artifact.
- Named helpers/where-bindings (equalsPKH/validateIfSignedBy/validate, purs:39-53) have no locked form; their bodies are inline-expressible and fully covered by the single tx_signer/2 membership clause (recorded, not silenced, CLG-15/CLG-17).
- Commented-out sketch block (not, foo/go, aTest/go list-map helpers, purs:6-38) is inactive test scaffolding — untranslated (sibling-conformant).
- LD-D3 directive forms used for pub_key/1 are authority-sanctioned supplemental, not fixture-attested (CLG-12 caveat).
- Locked-form artifact: accepted-pending-route per A6 — today's check route rejects the locked surface; per the work order this lane ran no builds, parsers, or compilers (only shasum -a 256 on the source and printf|xxd|wc on 'woop'), so no check-route verification was run here — the controller verifies.

Lane uncertainties for the reviewer: The unit's sibling lanes split posture: pascard used a disclosed placeholder const, adabasic relocated the key into the datum (its surface has no key literal at all). I followed the cardalog-native CU-148 precedent plus the CLG-19.3 carve-out (datum relocation would change the policy since the source ignores its datum), giving the 56-zero instantiation placeholder with the source's own bytes 776f6f70 recorded in the header — consistent with pascard's recorded reasoning; the controller reconciles per unit (CLG-18). Lane id spelled w6-cu-232-cardalog per CLG-19.2 (adabasic's w6-cu-0232-… slug differs from pascard's w6-cu-232-…; I matched the pascard/pilot pattern).
