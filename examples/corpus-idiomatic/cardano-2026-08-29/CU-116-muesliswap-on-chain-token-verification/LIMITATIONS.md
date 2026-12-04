# LIMITATIONS — CU-116-muesliswap-on-chain-token-verification

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Spending subject dropped (CBL-29, LD-C3 one-tag boundary): every spending invocation rejects at the boundary decode; the source's spending arm (token_trust.py:20-25, incl. spent-datum signer assert 21-24) is not rendered.
- Address matching keys on script payment credential == CURRENT-POLICY-ID; source matches the full own address with NoStakingCredential (util.py:9-11) — outputs at the same script credential with a staking credential are fail-open on the no-escape leg and can capture the datum probe (CU-113 corner).
- Datum leg checks only the FIRST output at the credential (read-output-datum-field-bytes first-match semantics, transform_v3_helpers.ml:4560-4656); later script outputs escape the datum check (fail-open).
- Inline-only datum: witnessed SomeOutputDatumHash outputs (source 37-41, resolved via ctx.tx_info.data) reject here where the source may accept (fail-closed; no datum-map resolver on the surface).
- Signer-authorization OR (46-48) reduced to the signatories leg: out_datum.signer in tx.mint.keys() has no spelling (no mint-key enumeration probe; locked ordered-children LINKAGE keeps mint opaque) — mint-only-authorized registrations reject (fail-closed).
- The no-escape leg is restated as the aggregate identity out == in + mint, relying on ledger value conservation and nonnegative output amounts; exact per-output equivalence holds modulo the staking-credential corner above.
- Registration subject/metadata fields (source 5-9) are never inspected by the source logic and are not declared in the artifact (documented shape note, no behavior dropped).

Lane uncertainties for the reviewer: The double CURRENT-POLICY-ID in one USING list (script-hash arg == policy arg, inherent to the source's self-referential pid) has no sibling precedent but matches the lowering (each operand lifted independently, transform.ml:3190-3225); not parser-verified (forbidden in this lane). count-signatures-in with literal present-flag 1 is grounded in transform_v3_helpers.ml:299-308 (PEq present 1, TError on absent). Registration.signer = Constr field 1 assumes opshin dataclass declaration order (token_trust.py:6-9), the same convention CU-113 relied on. Locked-surface forms are expected to be rejected by today's pre-lock route (A6 caveat); accepted-pending-route posture is the controller's call. I did not run the parser, build, or any compiler — controller verifies.

## pascard
- Lane l88 r27 (batch F1, verified centrally):
- RECORDED GAP: Vacuous (fail-closed nobody rejects every source-shaped input, including signer-signed revocations the source accepts); located refusal, no artifact ships
- Output-loop honest guards TrustedTokensReturnToContractOrBurn + SuccessorDatumNamesConsentingSignerOrMinter: per-output trusted-token scan (:28-33), output-datum resolution (:37-43), successor-datum gate (:44-48) - no iteration, Value/dict lookups, or datum-resolution forms (PAS-15(6)/(8)/(12)) [CAP:LOOPS] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Oracle derived from SOURCE.md + LIMITATIONS.md quotes of the original (upstream repo gone: fetch 404 at pin and branches)
- Battery refs: CU-116.prefail.json (vacuous-reject proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-116.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED)

- Minting leg dropped: one dual-purpose source validator (`opshin build any`, build_contracts.sh:7) whose Minting arm (token_trust.py:17-19) has no surface-expressible content and no declarable datum; rendered leg is spending (PAS-17 one purpose per file). [CAP:MINT]
- Purpose else-arm `assert False, 'Wrong purpose'` (:26-27) held structurally: non-spending invocations never reach a purpose-spending program.
- Shared per-output scan `for utxo in ctx.tx_info.outputs` (:28) untranslatable (PAS-15(6)); both loop bodies dropped.
- Trusted-token-to-contract check (:32-33, TOKENNAME=b"trusted" :12, mint-or-burn rule :29-31): Value/dict lookups + address comparison (PAS-15(11)/(12)) — dropped; TOKENNAME recorded in header, not instantiated (CU-048/CU-051 precedent).
- Own-address output datum requirement (:35-45): SomeOutputDatumHash/SomeOutputDatum resolution plus ctx.tx_info.data hash lookup (PAS-15(8)) — dropped.
- Successor-datum gate `out_datum.signer in signatories or out_datum.signer in mint.keys()` (:46-48): or-operator (PAS-15(11)) and mint-map membership (PAS-15(12)/PAS-11) — dropped.
- Own-address/policy-id derivation (:24-25, util.py:4-11; minting arm :18): credential/address/OwnPolicyId forms stay off-surface (PAS-15(10), PAS-11) — held structurally as the spending boundary.
- Datum ABI narrowed to the one consumed field: subject (policy-id+token-name struct) and metadata (Union[CIP68Datum, Nothing]) undeclarable (PAS-15(3)/(8)/(10)); the policy never reads them.
- Assert message strings dropped — no reject channel on this surface (PAS-07).
- Net acceptance relation vs the source spending leg: strictly stronger — the arm carries the expressed signer gate plus an unsatisfiable SignedBy(nobody) require (56-zero placeholder const, PAS-21(3); CU-063 precedent) and fails closed (PAS-19(b)); the dropped output/successor legs above are inexpressible (loops, value/dict lookups, output-datum resolution), and the expressed signer subset alone would admit source-rejected spends. [CAP:LOOPS] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Parse gate not run (controller verifies); route-register artifact expected to parse per style-guide parse-gate note.

Lane uncertainties for the reviewer: Parse gate NOT run — lane law reserves parser/builds for the controller; route-register shell 2 is expected to parse per the style-guide parse-gate note, but this is unverified here. `Token`'s exact opshin-0.14.1 shape not directly verifiable: MuesliSwap pins opshin 0.14.1 (poetry.lock:712-713) while the corpus vendors only a later opshin snapshot (8708177; prelude.py:17-24 shows Token = policy_id+token_name struct); also grounded in the repo README datum sketch (README:38-44). Whether the route's single-field datum binding accepts source-valid three-field Registration datums is unverified — if intolerant, some source-valid spends would also reject, so the net relation is weaker on policy content with that datum-shape corner untested. License: pyproject.toml:6 declares MIT for the package while the ask/corpus row pins `unknown`; used the ask's pinned value.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.signer) + SignedBy(nobody zero-key const). Verdict battery pairs-2.json CU-116-muesliswap-on-chain-token-verification agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts.

## adabasic

- Purpose gap: dual-purpose source (Minting/Spending dispatch, token_trust.py:16-27); MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas) but this file renders no minting arm, so the Minting arm (own_address(policy_id), pid=policy_id, :17-19) is unrendered.
- 'Wrong purpose' rejection (:26-27) unspellable: the locked surface pins the purpose at the entry point.
- Spending-branch own_addr/pid derivation (resolve_spent_utxo -> .address, policy_id_from_address, :24-25) unrendered: no spent-UTxO address projection or address-to-policy-id resolution on the surface (ABA-08).
- Output loop (:28) unrendered: general per-output iteration refuses (probe ABA-13-foreach.abas) while the bounded paid-to+SUM scan spells (probe ABA-13-foreach-ok.abas) but cannot carry the trust check; the entire per-output scan fails closed.
- Trusted-token custody check (:32-33; TOKENNAME=b"trusted" :12) unrendered: no value lookup by policy id/token name, no address equality, no bytestring-literal spelling (ABA-16/FAM-2 open decision).
- Output-datum requirement and resolution (:36-45) unrendered: no output access, no SomeOutputDatumHash/SomeOutputDatum/none discrimination, no datum-hash map lookup with Nothing() default. (probe ABA-08-ctx-outputs.abas)
- Output-datum signer authorization (:46-48) unrendered: Boolean OR unattested on the locked surface, no mint-map keys projection (PubKeyHash compared against mint policy ids is a gap).
- USES RegistrationDatumV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern; no schema products resolve at base 2c2700dcc) -- same disclosure as CU-105.
- Posture: fail-closed REJECT after the expressible signer REQUIRE (ABA-22(b)); net acceptance relation strictly stronger -- accepts nothing where the source accepts compliant spends; must not be deployed in the source's place.
- Faithfulness note (not a deviation): datum fields subject and metadata are carried in the schema shape but never read, matching the source, which never reads them.

Lane uncertainties for the reviewer: Parse route not run: the ask forbids parsers/builds, so verification is controller-owned; per the style guide the locked surface is accepted-pending-route at the campaign base anyway (the route rejects the locked fixture itself). Posture: REQUIRE-then-unconditional-REJECT combines CU-105's mixed posture (expressible leg rendered, failing leg rejected) with CU-017/CU-113's accept-nothing pattern; reviewer should confirm this beats pure reject-all under ABA-22 -- I judged the signer leg expressible, so rung (a) applies to it and rung (b) to the output scan. Purpose-header spelling 'spending/minting (dual-purpose; rendered as spending)' mirrors CU-113's accepted form. The note that an unresolvable datum hash defaults to Nothing() is read from source :39-41; that treating Nothing() as a Registration then fails is inferred from opshin typing, not executed (corpus code never executed).

- Check and compile (default and -O1) refuse with [ABAS-E2287] at CU-116-muesliswap-on-chain-token-verification.abas:32:25 (ledger diagnostic; r29 B4 record).

## karda

- Minting arm (:17-19) has no counterpart: a minting combinator is sanctioned in the locked extension list (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); no entry stated (recorded gap stands); minting txs under this policy reject here where the source can accept (stronger on the minting path) — re-derivation against the landed boundary is open, not pursued in this lane.
- own_addr/pid derivations (:18, :24-25; util.py:9-11 own_address, util.py:4-6 policy_id_from_address) unexpressible: no own-policy-id, payment-credential, or address view (KRD-15(6)).
- Output loop for utxo in ctx.tx_info.outputs (:28) unexpressible: no sanctioned tx-outputs traversal view (KRD-15(5)).
- Trusted-token-stays-home leg (:29-33) unexpressible: per-output value lookup keyed by pid and token name plus address equality; no value views (KRD-15(6)).
- TOKENNAME = b"trusted" (:12) not instantiated: byte-array literals have no frozen locked spelling (KRD-12, KRD-15(1)); kept as stated contract in comments only (its only uses are dropped legs).
- Own-address output-datum inspection (:35-45) unexpressible: SomeOutputDatumHash/SomeOutputDatum dispatch, ctx.tx_info.data hash lookup, and the outputs-need-a-datum assert have no locked views.
- Successor gate (:46-48) unexpressible: dyadic or plus mint-keys membership (ctx.tx_info.mint.keys()) — no dyadic or, no mint view (KRD-15(6)).
- Datum field types: subject (Token) and metadata (Union[CIP68Datum, Nothing]) have no sanctioned locked-surface type spelling; RegistrationDatumV1 owns that structure (KRD-19(3), KRD-15(1)); only signer (PlutusV3.PubKeyHash) is sanctioned and only signer is read.
- Datum presence: a spend here requires a Just Registration datum — matches the source's spending arm (no change on the spending path); stated because the locked combinator always fixes datum presence (KRD-15(3)).
- Net acceptance relation vs source: neither weaker nor stronger — weaker on the spending path (output-loop legs dropped), stronger on the minting path (nothing registered).
- No parse/check run by this lane (ask forbids running the compiler; the base-commit route also rejects the locked surface per the style guide Verification note) — controller verification pending (A6 accepted-pending-route).

Lane uncertainties for the reviewer: No syntax route was run: the ask forbids running parsers/compilers, and the campaign base-commit karda route rejects the locked surface anyway (style guide Verification note) — verification is the controller's integration gate (A6 accepted-pending-route). RegistrationDatumV1's constrType spelling for the unspellable subject/metadata field types is stated as the required shape in the artifact comments, not as module bytes; the module resolves from the installed module set (CU-035 precedent), and whether it can spell a Union field at all is the module owner's gap to close. The sibling pascard artifact narrowed the datum record to the one consumed field; this lane kept all three fields because the karda combinator enforces exact datum tag/arity at decode — a one-field Registration would reject every source-shaped datum. Flagged for controller per-unit reconciliation.

## cardalog

- Minting endpoint wholly inexpressible: no minting-purpose head constructor attested (CU-201/CU-084/CU-113 disposition) -> no clause, fail-closed; rejects where source conditionally accepts a conforming mint (net relation: stronger there).
- Spending endpoint kept at rung (a) with only the designated-signer conjunct (source lines 21-23) -> signer-signed spends violating the outputs checks are accepted where the source rejects them (net relation: weaker there); overall neither weaker nor stronger, stated in header.
- resolve_spent_utxo / policy_id_from_address / own_address derivation gapped: no attested relation reads tx inputs; no address/credential relations.
- Outputs loop gapped: no relation yields outputs at a script address or a (policy_id, token_name) quantity from an output value (pre-lock tx_output/2 shape is payee-pkh + lovelace only).
- Output-datum handling gapped: SomeOutputDatumHash/SomeOutputDatum discrimination, ctx.tx_info.data.get(hash, Nothing) lookup, and the outputs-to-contract-need-a-datum assert have no locked spelling.
- Final assert's mint-keys membership gapped: tx mint field unexposed (CU-084/CU-050); its disjunction has no locked form (CLG-08 excludes ;) and cannot be split into clauses inside the gapped loop.
- metadata Union[CIP68Datum, Nothing] carried opaquely in the datum module - no union schema form exists; field is never read by the validator body.
- TOKENNAME b"trusted" has no cardalog call site (its only uses are in gapped legs); no byte literal fabricated (CLG-10).
- Accepted-pending-route per A6: locked forms; today's dune check route rejects the locked fixture itself (HARNESS.md baseline 2026-09-22); this lane ran no builds/parsers/compilers per work order - controller verifies.
- Reviewer field left 'queued' per CLG-19.1; senior review pending, never self-accepted.

Lane uncertainties for the reviewer: util.py helpers (own_address, resolve_spent_utxo, policy_id_from_address) sit outside the pinned source path; I did not read them and recorded them at face value from their use sites, per the CU-051 helper-module disclosure convention. The head's just(...) presence form follows the locked fixture convention; whether the source's spending datum may arrive by hash at the opshin boundary is a schema-product decode question (A6), not expressible here. registration_datum_v1 is a locked-surface import whose field types (Token pair, opaque Union) are my disclosed design, unverifiable until schema products resolve. Posture judgment: rung (a) kept-leg (CU-017 precedent) vs whole-policy reject-all (CU-113 posture) was a close call because the kept signer conjunct alone is weaker on the spending endpoint; the reviewer may prefer the stronger reject-all. Today's check route rejects all locked forms, so only text-level checks ran.

## R4-MO map-operations posture (2026-10-13, lane R4MO)

- The membership half of the signer-authorization OR
  (out_datum.signer in tx.mint.keys()) is LANDED (R4-MO ship) as
  `map-contains-key` over the mint map — the keyed form of the
  keys-membership test on a declared/raw map operand.
- The KEYS-LIST projection (enumerating mint.keys()) stays the residual:
  the carrier is the loop-bound map iteration statement (the CU-084 named
  form), not a lookup.
- The dyadic-or half of the leg stays the locked-surface gap (PAS-class,
  not a map form).
- No artifact byte change — correct posture (accepted row byte-frozen).
## Lane 90 r31 RECORDED-GAP conversion appendix

- Lane 90 r31 (corpus ledger): RECORDED-GAP. Fail-open Spending path (guard-free on the trusted-token-home output legs (token_trust.py:32-45); the pre-gap form ACCEPTED a signer-signed teaching spend whose outputs return no trusted token to the contract address, which the source REJECTS (:32-33); pre-gap form ACCEPTED a source-shaped spend the source REJECTS, value-proven r34-batteries/CU-116-muesliswap-on-chain-token-verification.prefail.log CLAIM-NOT-VERIFIED default/-O1); the guard has no locked-surface form, so the converted form states the honest trusted tokens return to contract guard with the inexpressible TrustedTokensReturnHome operand and refuses with located KARD-E2905 instead of shipping (no artifact at check/compile default/-O1; r34-batteries/CU-116-muesliswap-on-chain-token-verification.log CLAIM-VERIFIED).
