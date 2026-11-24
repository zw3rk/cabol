# LIMITATIONS — CU-118-smart-contracts-for-ai-inference-payments

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Redeemer-indexed input/output selection (contract.py 78-79) and the pause/resume inputs[0]/outputs[0] assumption (127-128) are stood in by the ==1 census plus address-keyed probes - stronger: a second script UTxO rejects where the source reads only its indexed pair.
- Pause/resume current_time (131) is the RAW lower-bound time; tx-valid-from is normalized (closed t, open t+1): exact on closed lower bounds, and on open bounds the pause stamp, resume duration and equality legs shift one tick, so on that corner neither artifact's accept set contains the other's.
- PosInf validity-range lower bound passes the source's after_ext but rejects on the locked time view (forced tightening on an empty interval; NegInf rejects in both).
- Continuation-output datum reads are inline-only (read-output-datum-field-*): a hash-witnessed output datum rejects where the source's resolve_datum_unsafe also accepts witness datums (the CU-128 note) - affects the UnlockPayment resolve leg and all eight equality legs.
- PauseResume structural equality (169-170) has no whole-record spelling (CBL-25); decomposed into the same eight per-field comparisons, with the source's single message split into per-field reasons (CBL-07).
- Source defect preserved, not strengthened (A2): UnlockPayment computes new_payment_date and a full expected datum (103-115) but never compares it - the artifact performs only the resolve probe (116) and no comparison.
- Malformed pause-flag bool gets an explicit REJECT literal ("PAUSE FLAG IS NOT A BOOLEAN"); the source rejects at typed decode - same accept set, different failure path.
- Datum byte leaves use the canonical X(28) policy / X(32) name widths (CBL-22; CU-056/CU-062 convention); longer runtime bytes sit outside the declared widths.
- Own-datum wrapper/bool fields are re-read via data-constr probes off the boundary-decoded LINKAGE (documented operand class; CU-027/CU-028 shape) - access-form stand-in, no policy effect.

Lane uncertainties for the reviewer: License: GPL-3.0 recorded exactly as the ask gives it; this is a user-ruling W7 promotion row, so the promotion is disclosed here per the LICENSE CAVEAT. The source's raw-bound read `tx_info.valid_range.valid_range.lower_bound.time` (contract.py:131) is unpinned-opshin (requirements.txt pins no version); I read it as the validity range's lower-bound time and mapped it to tx-valid-from with the one-tick disclosure. Parse/compile checks NOT run (ask forbids builds/parsers; controller verifies) - my checks were static: shasum -a 256 on the source (match), header-token order, fixed-column/tabs/width audit, IF/EVALUATE balance, and dispatch-table membership of all 11 CALL spellings. The .abas/.clog/.karda/.pascard files now in the unit directory are sibling lanes' artifacts, not mine.

## pascard

- RECORDED GAP (lane 88 r30, supersedes the r27 PARTIAL below): the source SubscriptionDatum has 8 fields with FinitePOSIXTime times, a Token and a Bool; the surface decodes exact-arity Constr-0 PaymentKeyHash/Integer records only, so the retired 6-field record rejected every source-shaped datum at the binding and accepted 6-field datums the source never produces (r30 wire probes, r30-batteries/cu118_sourcedatum.r30.log). Two retired-form claims are withdrawn: the source times are `Constr 1 [I t]`, not Integers; and dropping fields did not "shift the positional reading" (exact-arity decode rejects). The honest DatumHasEightFields guard trips the located [PASC-EP-E008] refusal; no artifact ships. Net relation liveness-only. Battery refs: r30 refusal battery CU-118.json (CLAIM-VERIFIED RECORDED-GAP) with the retired r27 battery superseded.
- Redeemer payloads unrepresentable (PAS-15(3)): UnlockPayment input_index/output_index and PauseResumeSubscription pause:Bool carry no operands; the indexed own-input/own-output lookups (contract.py:78-79, 127-128) have no accessor (PAS-15(6)/(8); PAS-12 bars manual scans).
- Datum fields payment_token:Token (position 6) and is_paused:Bool (position 7) dropped - no carrier type on this surface (PAS-15(10)/(12)) (retired-form record; position-shift claims superseded by the RECORDED GAP bullet above).
- UnlockPayment reduced to fail-closed SignedBy(nobody): not-paused gate reads the dropped Bool field (contract.py:88), due-fence after_ext (contract.py:91-92) and retention floor output_amount > input_amount - payment_amount (contract.py:95-100, arithmetic + strict >, PAS-15(11)) inexpressible; branch accepts nothing (liveness loss).
- PauseResumeSubscription reduced to fail-closed SignedBy(nobody): pause/resume fork on the Bool payload (contract.py:133-166, if/else PAS-15(5)), validity-lower-bound time extraction (contract.py:131), pause-duration and payment-date arithmetic (contract.py:103, 152-155), constructed-datum output equality (contract.py:168-170), and funds-unchanged token-amount equality (contract.py:172-175) all inexpressible; branch accepts nothing (liveness loss).
- Source-side no-op preserved: UnlockPayment's computed new_subscription_datum and resolved output_datum have no equality assert in the source (contract.py:103-116 dead bindings); no check invented or added.
- Expressible legs (model-owner signatures contract.py:82-85/121-124; strict StartsAfter due-fence per pinned utils.py:17-22 and PAS-16) deliberately not rendered as accepting guards in the two fail-closed branches - the CU-062 recorded decision, disclosed in header.
- Assert message strings dropped (no reject form, PAS-07/PAS-15(4)); amount_of_token_in_output helper (contract.py:55-56) dead with its call sites; source docstrings and the single-script-input remark (contract.py:127-128) treated as commentary.
- Net acceptance relation (retired form; superseded: "strictly stronger" and "UpdateSubscription matches exactly" are withdrawn — the retired form rejected every source-shaped transaction; the current unit ships no artifact).
- Parse gate NOT run per ask (no parsers/builds; controller verifies) - artifact uses only route-register shell 2 forms from accepted CU-106/CU-062 precedent, expected to parse.
- License recorded exactly as given (GPL-3.0); row is a user-ruling W7 promotion - disclosed here and in uncertainties, never upgraded or omitted.

Lane uncertainties for the reviewer: The UnlockPayment datum check is absent in the pinned source itself (contract.py:103-116: new_subscription_datum and output_datum are dead bindings with no equality assert); I preserved the absent check as a disclosed source-side no-op rather than repairing the apparent intent flagged by the comment at contract.py:102 - a reviewer could read that comment as demanding the check. after_ext is grounded in the pinned sibling onchain/utils.py (same commit; the CU-112 precedent of grounding helper semantics in pinned sibling files) since contract.py imports it via 'from onchain.utils import *'. License recorded verbatim as GPL-3.0 per the ask; the row is a user-ruling W7 promotion whose corpus license record is empty or copyleft - promotion disclosed here per the license caveat. Parse gate not run: the ask forbids running parsers/builds; the controller verifies.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), SignedBy(owner_pubkeyhash); 3-arm constr dispatch. Verdict battery pairs-3.json CU-118 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.

## adabasic

- UnlockPayment fails closed (ABA-22 rung b): not-paused gate, continuation-output funds floor, and continuation-datum check are inexpressible; the two rendered REQUIREs bound nothing.
- PauseResumeSubscription fails closed: pause/resume datum transition, output-datum equality (:169-170) and unchanged-balance check (:173-175) need output/value access and arithmetic.
- Pause-vs-resume fork unselectable: the redeemer's pause bool is a payload unreadable beyond the bare CASE label (ABA-20).
- is_paused gate (:87-88) not rendered: no boolean read, comparison, or negation exists on the locked surface (ABA-20).
- No context projections (ABA-08): indexed input/output reads (:78-79, :127-128), resolve_datum_unsafe (:116, :169) and amount_of_token_in_output value counting (:55-56, :94-100, :173-175) unrendered.
- No arithmetic on the locked surface: interval advance (:103) and pause-duration extension (:152-155) unrendered.
- Source defect preserved: UnlockPayment's promised '(5)' datum-equality assert is absent upstream (contract.py:106-116); recorded, not repaired.
- USES SubscriptionDatumV1 is a stand-in module name (no schema resolves at base 2c2700dc); datum-module stand-in convention per prior waves.
- CASE order follows the source's branch order (Update, Unlock, PauseResume), not CONSTR_ID order; cosmetic, disclosed for the reviewer.
- Parse route not run — prohibited for this lane; text-level conformance checks only (header tokens, skeleton, no invented syntax, no tabs/trailing whitespace all passed).

Lane uncertainties for the reviewer: License: corpus row is copyleft (GPL-3.0) under the W7 user-ruling promotion; recorded exactly as given in the header, promotion disclosed here per the ask. Source defect found, preserved not repaired: the UnlockPayment branch computes the rolled-forward datum and output datum (contract.py:106-116) but never asserts their equality, unlike PauseResume :170 — translated as-found and disclosed. The strict `>` pinning for after_ext is grounded in the helper's own definition (utils.py:11-17) plus LD-A3's effective-bound rule; the REQUIRE is rendered but bounds nothing since the leg rejects. Parse route NOT run (lane prohibition; controller verifies per A5/A6 accepted-pending-route).

## karda

- Redeemer dispatch (PaymentRedeemer union, contract.py:8-40; arms 68/75/118) has no carrier on the locked surface (KRD-15(4)) - no redeemer reaches the policy, so one exported policy carries all three arms' fate.
- No sound accepting policy exists (UpdateSubscription needs only the owner signature; pause and resume contradict on the datum's is_paused field), so the exported policy fails closed (KRD-17(b)): strictly stronger than the source, rejecting every spend; model-owner withdrawal/pause/resume and owner-update liveness are lost on this artifact.
- UpdateSubscription's expressible owner-signature leg (contract.py:71-73) is recorded, not rendered as an accepting guard - alone it would admit source-rejected UnlockPayment/PauseResume spends (the CU-062/CU-094 no-surrogate decision).
- UnlockPayment's redeemer-carried input_index/output_index fetches (contract.py:78-79) and PauseResume's positional inputs[0]/outputs[0] pair (127-128) are inexpressible - inputs/outputs views and positional indexing are unattested (KRD-15(5)).
- amount_of_token_in_output's value walk with empty-name/0 defaults (contract.py:55-56) is inexpressible (KRD-15(5)); token quantities arrive at the kernels by parameter.
- The retention-floor subtraction input_amount - payment_amount (contract.py:99) and the pause-duration/extension/reset arithmetic (103, 152, 155, 165) are scalar arithmetic outside the locked contract; operands arrive precomputed.
- resolve_datum_unsafe(own_output) - another output's datum read (contract.py:116, 169) - is inexpressible (KRD-15(3)/(5)); the continuation-datum equality is carried per-field by fieldEquals with relocated operands.
- Full-record datum equality (contract.py:170) is not spellable; only per-field scalar cores are carried (the CU-045 fieldUnchanged note).
- Faithful source-side no-op recorded: UnlockPayment builds new_subscription_datum (contract.py:103-115) and resolves output_datum (116) but never asserts them - the artifact carries no datum-equality leg in that arm, matching the source rather than repairing it.
- Datum fields payment_intervall/payment_amount (integers), is_paused (Boolean) and payment_token (Token pair) have no attested locked field spellings - owned by the SubscriptionDatumV1 module record as the product datum library's implementation contract (gap recorded; the policy reads no datum field).
- PauseResume's current_time is the validity lower bound (contract.py:131); only the effective finite lower bound tx[`validity;`from] is a documented view, so the bound arrives at the kernels by parameter.
- after_ext is the STRICT helper (onchain/utils.py:17-22, equal-and-closed compares 0 = False at utils.py:3-15) - spelled F > next_payment_date per KRD-16, matching the unit's PasCard/AdaBasic siblings, not opshin's inclusive contains >= family.
- Source assert messages and docstrings are commentary; the final assert False (contract.py:178-179) is represented by the dispatch note, not code.
- No route check run (the ask forbids running the compiler; the locked fixture itself fails the campaign-base route) - accepted-pending-route per A6; the controller verifies at the integration gate.

Lane uncertainties for the reviewer: W7 promotion disclosed: license GPL-3.0 recorded exactly as the user ruling states (the pinned tree's own LICENSE is verbatim GPL-3.0, so ruling and repo agree); corpus stayed read-only (shasum -a 256 matched b11f066a...e2017 exactly). Reviewer field is 'queued' per law - a senior review is pending; I never self-accept. SubscriptionDatumV1 is the campaign datum-module stand-in resolved from the installed module set like VestingDatumV1 (named identically to the unit's AdaBasic sibling, .abas:101); its constrType record is described in the header, not written by this lane. No route check was run (the ask forbids running the compiler/parser; the locked fixture itself fails the campaign-base route) - accepted-pending-route per A6; the controller verifies at the integration gate. Net acceptance relation: the entry rejects every spend - strictly stronger than the source; the six kernels are contract records, not entries.

## cardalog

- Redeemer payloads unreadable (UnlockPayment input_index/output_index :16-18; pause bool :37): dispatch by CONSTR_ID tag only (CLG-15 redeemer-payload gap).
- UnlockPayment leg fail-closed (tag fact kept, no clause): expressible subset -- model-owner signature :82-85 and strict after_ext fence :90-92 -- deliberately not rendered as accepting guards; alone they would admit paused/unlimited withdrawals (CLG-17(b); pascard/abas sibling ruling).
- PauseResumeSubscription leg fail-closed (tag fact kept, no clause): only the model-owner signature :121-124 is expressible; the pause/resume datum rotation is unverifiable (CLG-17(b)).
- Not-paused gate :88 and paused/resumed asserts :135/:149: negation over a datum bool has no locked form (CLG-15).
- Indexed own-input/own-output lookups :78-79, :127-128: positional list access behind a redeemer payload -- no Horn spelling (the CU-083 record).
- Funds floor output_amount > input_amount - payment_amount :94-100 and funds-unchanged equality :173-175: token-filtered value counting over an indexed output plus arithmetic -- no output/value relation, no arithmetic (the CU-094/CU-105/CU-106 record).
- Rollover/pause-duration/date-extension arithmetic :103, :152-155: no arithmetic on the locked surface.
- Continuation-datum construction and output-datum equality :106-116, :137-146, :157-166, :169-170: no datum construction, no output-datum resolution, no structural equality.
- Source defect preserved: the UnlockPayment branch never asserts output_datum == new_subscription_datum (:103-116 dead bindings); recorded, not repaired.
- after_ext strictness appears only as a documented would-be spelling (From > NextPaymentDate over tx_validity_start/2, CLG-16) because its leg is fail-closed.
- payment_token (Token :50), is_paused (:51) and pause_start_time (FinitePOSIXTime :52) ride as untyped schema positions; the two times are POSIX-millisecond integer positions (no datum-side time type).
- Assert message strings dropped: ordinary clause failure is the rejection path (LD-D1).
- amount_of_token_in_output :55-56 has no independent policy; it dies with its gapped call sites.
- Single-script-input assumption (:127-128) treated as commentary, not policy.
- subscription_datum_v1 is a named stand-in, not resolvable at the base commit; whole artifact accepted-pending-route (A6) -- the check route was not run (barred by the ask).
- Net acceptance relation: strictly STRONGER than the source -- exactly the owner-signed UpdateSubscription spending class is accepted; every model-owner unlock/pause/resume the source conditionally accepts is rejected (sentence recorded in the artifact per CLG-17).

Lane uncertainties for the reviewer: License: GPL-3.0 recorded exactly as the ask gives it; this is a user-ruling W7 promotion row (copyleft/empty corpus license record) -- disclosed per the ask's caveat, never upgraded. Reviewer token left 'queued (...)': senior review pending (GLM-5.3 interim review provider per AGENTS.md 2026-09-23 substitution); I never self-accept. Posture follows both sibling lanes' rulings for this exact unit (.pascard/.abas: fail-closed on the two model-owner legs) so the unit tells one policy story (CLG-18); the controller reconciles. The cardalog check route was NOT run -- the ask bars builds/parsers/compilers; the artifact is accepted-pending-route (A6) per the style guide's read-first item 1. The source's missing UnlockPayment datum-equality assert is recorded as-is, not repaired. Only checks executed on corpus material: shasum -a 256 (matched) and reads.
