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

- Wave 3c-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Validate MULTI CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the v0.1.0 recorded gap (4-byte woop key versus the 28-byte key types) is retired. Result: FAITHFUL, 25 battery rows (10 accept/accept, 15 reject/reject, 0 disclosed; approved pluc, default and -O1).
- The pinned key `encodeUtf8 "woop"` (Validator.purs:53) is the 4-byte `ByteString("776f6f70")` constant, and `REQUIRE Woop IN Ctx.Signers` compares each signatory as raw bytes, the same equalsByteString walk (Validator.purs:39-40, :42-43); a 28-byte ledger key, a woop-prefixed key, a shorter or longer key and the empty key all reject.
- Datum and redeemer are never read (the `_ _` binders, Validator.purs:43) and the purpose is not inspected, so every ScriptInfo purpose (spending, minting, rewarding, certifying, voting, proposing) runs the same signatory test through the MULTI form.
- The original is a compiler-test stand-in: a ledger signatory is 28 bytes, so a 4-byte woop signatory is ledger-unreachable and every ledger-reachable spend is rejected by the original and by the artifact alike. The 10 accept rows feed hand-built contexts that carry the 4-byte woop signatory; they are source-shaped, not ledger-reachable.
- The original deserializes the whole ScriptContext before reading signatories (Validator.purs:45-48); no row feeds a malformed context outside the signatory list, so the strictness of that deserializer on unread fields is unverified here.
- The commented-out helper sketches (Validator.purs:6-38) are inactive source and are not translated.

## karda

- Wave 3a (open-world re-expression): `PlutusV3.validator[validateIfSignedBy]` (purpose-agnostic: the source inspects no purpose, datum or redeemer, Validator.purs:42-43) with the single fold `(tx.sigs ? woop) < #tx.sigs` over the 4-byte `woop` literal (Validator.purs:53). The v0.1.0 constant-reject stand-in (`require[...;0b]` behind a Spending cast) no longer exists; this artifact states the source's own decision, so the three ledger-impossible woop-signatory rows that the stand-in rejected are now accepted exactly as the source accepts them.
- Net acceptance relation: the artifact accepts a spend exactly when a signatory equals the 4-byte woop key (the source's equalsByteString walk). 12-row original-shaped battery, 3 original accepts, 9 original rejects, 12 MATCH, 0 wrong-accepts at default and -O1. A 28-byte ledger signatory never equals the 4-byte key, so ledger-reachable spends reject. Claim: FAITHFUL (expected verdicts are derived from reading Validator.purs, no executed on-chain original).
- `PlutusV3.validator` emits the R1 backend warning (no purpose); the source is purpose-agnostic, so that is the faithful form.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## cardalog

- The source's pinned key encodeUtf8 "woop" (4 bytes 776f6f70, verified via printf|xxd) has no literal on this surface: pkh/1 requires exactly 56 hex (LD-D4) — rendered as the CU-148 56-zero instantiation placeholder, disclosed in the header with the source bytes recorded, never rewritten into the artifact.
- Named helpers/where-bindings (equalsPKH/validateIfSignedBy/validate, purs:39-53) have no locked form; their bodies are inline-expressible and fully covered by the single tx_signer/2 membership clause (recorded, not silenced, CLG-15/CLG-17).
- Commented-out sketch block (not, foo/go, aTest/go list-map helpers, purs:6-38) is inactive test scaffolding — untranslated (sibling-conformant).
- LD-D3 directive forms used for pub_key/1 are authority-sanctioned supplemental, not fixture-attested (CLG-12 caveat).
- Locked-form artifact: accepted-pending-route per A6 — today's check route rejects the locked surface; per the work order this lane ran no builds, parsers, or compilers (only shasum -a 256 on the source and printf|xxd|wc on 'woop'), so no check-route verification was run here — the controller verifies.

Lane uncertainties for the reviewer: The unit's sibling lanes split posture: pascard used a disclosed placeholder const, adabasic relocated the key into the datum (its surface has no key literal at all). I followed the cardalog-native CU-148 precedent plus the CLG-19.3 carve-out (datum relocation would change the policy since the source ignores its datum), giving the 56-zero instantiation placeholder with the source's own bytes 776f6f70 recorded in the header — consistent with pascard's recorded reasoning; the controller reconciles per unit (CLG-18). Lane id spelled w6-cu-232-cardalog per CLG-19.2 (adabasic's w6-cu-0232-… slug differs from pascard's w6-cu-232-…; I matched the pascard/pilot pattern).
## Lane 90 r31 RECORDED-GAP conversion appendix

- Lane 90 r31 (corpus ledger): RECORDED-GAP. Fail-open signature path (guard-free on the source stand-in key check (Validator.purs:43); the pre-gap form ACCEPTED a datum-key-signed teaching spend the source REJECTS (the 4-byte woop stand-in is not a well-formed key, so no datum names it and woop never survives the checked signatory view); pre-gap form ACCEPTED a source-shaped spend the source REJECTS, value-proven r34-batteries/CU-232-purus-example-contracts.prefail.log CLAIM-NOT-VERIFIED default/-O1); the guard has no locked-surface form, so the converted form states the honest source stand-in key signs guard with the inexpressible SourceStandInKeySigns operand and refuses with located KARD-E2905 instead of shipping (no artifact at check/compile default/-O1; r34-batteries/CU-232-purus-example-contracts.log CLAIM-VERIFIED).
