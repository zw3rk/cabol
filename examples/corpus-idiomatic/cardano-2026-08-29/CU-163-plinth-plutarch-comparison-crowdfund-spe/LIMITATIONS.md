# LIMITATIONS — CU-163-plinth-plutarch-comparison-crowdfund-spe

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Input/output walks are counted to declared literal 128 (CBL-16 bound law): >128 inputs, or the contract output beyond output position 128, reject — fail-closed ceiling, not a source policy.
- Donate fence corner: tx-valid-from normalizes an open lower bound to t+1; at t=deadline-1 the artifact rejects where the source's raw t<deadline accepts (fail-closed by 1ms).
- Withdraw/Reclaim fence corner: at open lower bound t=deadline-1 the artifact accepts where the source rejects (fail-open by 1ms).
- Non-finite (NegInf) validity lower bound: tx-valid-from errors and rejects; the source's pnot(pmustStartBeforeTimeout) accepts in Withdraw/Reclaim (fail-closed corner; Donate's source verdict is also reject).
- pgetLovelace reads the first currency entry's first token (positional); the probes sum the ("","")-keyed lovelace entry — identical on conventional values, divergent when the first value entry is not lovelace.
- Wallet-remainder equalities (donate walletsUnchanged, Crowdfund.hs:214-216; reclaim continuing wallets, Crowdfund.hs:312-313) are rendered as bidirectional key→value containment walks; the source's pdata list equality is order-sensitive (pfilterOutKey preserves order). On canonically-encoded maps the two coincide; on an adversarially reordered non-donor tail the artifact accepts where the source rejects (weaker on that corner). A lockstep ordered comparison is not expressible on this surface (CBL-25: no positional map access).
- Malformed datum/redeemer shapes reject (MATCHING WHEN OTHER, inline envelope tag 2); the source punsafeCoerces and reads positionally — fail-closed strengthening where the source would read a wrong-shaped payload.
- Empty signatory list: SIGNATORY(1) read errors and rejects — same verdict as the source's phead-of-empty perror, via evaluation error rather than a checked leg.
- Datum/redeemer shape tags are cross-file pins (CrowdfundState.hs, sha256 ff1a6447... disclosed in banner); the translated source file pins no tags itself.
- Purpose is declared only by the locked SPENDING-INFO TAG 1 boundary plus the banner token; no SCRIPT-PURPOSE sentence (LD-C3/CBL-04).

Lane uncertainties for the reviewer: Provenance: I ran shasum -a 256 on the source; it matched d0cbbcd9...67394f exactly (controller pre-verified). The datum/redeemer tags are cross-file pins from the snapshot sibling CrowdfundState.hs (sha256 ff1a6447... disclosed in banner). Locked surface: per the work order I ran no parser/build; today's route rejects LOCK forms (style-guide A6), so the artifact is accepted-pending-route and the controller verifies. Flagged-for-review compositions (banner): MAP-OF-typed MATCHING binds and CALL RETURNING targets, nested PERFORM VARYING walks, the minimum-0 census, PIC-typed binds, SIGNATORY(1) condition operands — each spelled from accepted-artifact forms but the compositions are unexercised. pmustStartBeforeTimeout matches neither CBL-27-pinned helper; the tx-valid-from reading is argued in the banner and may need reviewer adjudication. License BSD-3-Clause recorded verbatim per the work order; I did not independently verify the corpus license record, so any user-ruling promotion behind it is the controller's to confirm.

## pascard

- Donate branch is a documented fail-open bare accept (PAS-19(c)): all eight source legs (Crowdfund.hs:182-242) — one-contract-output scan, continuing-output datum equality, wallets-unchanged map equality, per-donor ledger arithmetic, strict-before validity fence, donor signature via redeemer payload, ADA conservation — are below the surface.
- Donate redeemer payload (amount, donor) carries no operands: constructor payload binding has no form (PAS-13/PAS-15(3)); enum order Donate=0/Withdraw=1/Reclaim=2 preserved per PAS-18.
- Withdraw's contractAmount >= goal leg (Crowdfund.hs:259-260) dropped: no map-sum or lovelace accessor exists (PAS-15(11)/(12)); goal datum field declared but unread (CU-041 unread-owner precedent).
- Reclaim's signer-must-be-a-donor gate (Crowdfund.hs:281-283) is fail-closed in the source and drops (fail-open past the fence); both mapSize arms (:288-316 — ledger-rebuild continuing output or zero outputs) inexpressible whole.
- Validator preamble integrity check ledger-sum == contract-input ADA (:335-339) and own-input/address resolution (:37-52) dropped; the purpose spending clause is this surface's structural own-spend binding.
- Datum field wallets (AssocMap PubKeyHash Integer) has no surface type (PAS-15(9)) and drops; artifact datum flattened to recipient/goal/deadline.
- Non-finite validity lower bound: source passes Withdraw/Reclaim (pmustStartBeforeTimeout yields False under pnot), artifact's StartsAtOrAfter rejects — artifact stricter on that corner.
- Open validity lower bound: the source helper reads the raw Finite limit t closure-blind (Crowdfund.hs:118-124), so Withdraw/Reclaim accept iff t >= deadline; this surface's StartsAtOrAfter uses the effective endpoint (open t → t+1, kernel interval semantics), so at an open lower bound with limit exactly deadline-1 the artifact accepts where the source rejects — fail-open by one tick on the open-bound class (the CU-112 pascard corner). Exact for closed finite lower bounds.
- Deadline fence spelled StartsAtOrAfter (inclusive, from pnot(t < deadline)), deliberately opposite to same-subject CU-011's StartsAfter (vodka strict valid_after); per PAS-16 the source helper composition decides.
- POSIX-time deadline kept as an Integer field with no unit conversion (no PosixTime type, PAS-15(10)).
- Datum-less spend rejection (PDNothing -> perror, :371) survives only structurally via the implicit datum binding, not as an expressible guard.
- Net acceptance relation: strictly weaker than the source — any Donate-labeled spend passes; Withdraw keeps 2 of 3 legs; Reclaim keeps only the fence after losing the donor-membership gate; the remaining guards fail closed.
- Parse gate not run — the work order forbids running parsers/compilers; shell-2 route-register forms are expected to parse per the style guide's parse-gate note (controller verifies).

Lane uncertainties for the reviewer: License: the header records BSD-3-Clause exactly as the work order directs; the ask flags several W7 rows as user-ruling promotions whose corpus license record is empty or copyleft. I found no LICENSE file at the pinned repo root (listing of e21532661107/) to corroborate and did not consult the controller's corpus license registry, so if CC-0163 is one of the promoted rows that disclosure lives here, not in a resolved value. The sibling types file CrowdfundState.hs (sha256 ff1a6447..., off the pinned path) was read for ABI facts only, per CU-161 same-repo precedent. Program name drops the slug's '-spe' truncation artifact, per CU-005/CU-011/CU-161 precedent. Reviewer is queued; I never self-accept. Parse gate NOT run (the ask forbids running parsers/compilers; controller verifies) — shell-2 route-register forms are the expected-to-parse class per the style guide's parse-gate note.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(recipient), StartsAtOrAfter(deadline); 3-arm constr dispatch. Verdict battery pairs-3.json CU-163 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.

## adabasic

- Whole-policy fail-closed (ABA-22 rung b; CU-011 same-subject / CU-161 same-repo posture): every arm REJECTs; net relation - artifact accepts nothing, strictly stronger than the source on every (datum, redeemer, tx) triple.
- Main gate wallet-ledger sum == lovelace over address-filtered contract inputs (:336-339) inexpressible: no own-input lookup, address filtering, lovelace extraction, or ledger-map summation on this surface (ABA-08/ABA-20).
- Donate arm (:182-242) inexpressible: output inspection, continuation inline-datum decode, map filter/lookup/update, lovelace compare, and redeemer payload (amount, donor) - bare SELECT CASE cannot read payload fields (ABA-12/ABA-20); its strict start-before-deadline window (Ctx.ValidityStart < Deadline) is recorded in comments, not written.
- Withdraw arm (:248-260): goal gate contractAmount >= goal inexpressible (map sum); the expressible post-deadline window and Recipient IN Ctx.Signers leg are recorded in comments, not written, since the arm fails closed regardless (CU-011 rationale: decorative REQUIREs enforce nothing).
- Reclaim arm (:266-316) inexpressible: signatory-head access (:280-281), map lookup/size/delete, output-count and lovelace checks (ABA-13 iteration).
- No sanctioned AND/OR conjunction on this surface (ABA-20): the source's conjunctive ladders render as documented legs, not conditions.
- USES CrowdfundDatumV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern; no schema products resolve at this base).
- Datum field names Recipient/Goal/Deadline/Wallets are translation naming of the source's cfRecipient/cfGoal/cfDeadline/cfWallets (Crowdfund/Types/CrowdfundState.hs).
- CASE ELSE REJECT "unsupported redeemer" is unreachable for the source's total three-variant match (:340-355); kept for LD-A4/ABA-12 explicit totality.
- Parse route not run (ask forbids builds/parsers; controller owns verification per A5/A6 accepted-pending-route).

Lane uncertainties for the reviewer: license recorded exactly as the work order directs (BSD-3-Clause); `ls` of the pinned tree shows no LICENSE file, so the value rests on the campaign record/user ruling (disclosed per the W7 promotion caveat). Parse route `dune exec adabasic -- parse <file>` NOT run: the ask forbids builds/parsers and the controller verifies; at this base that route rejects even the locked fixture, so the artifact is accepted-pending-route pending checklist A5/A6. Source sha256 verified via `shasum -a 256` (matches the ask). The unit directory also holds a sibling cardalog lane's .clog; I wrote exactly one file and did not touch it. Senior review pending; reviewer left `queued`.

## karda

- Redeemer dispatch (Donate/Withdraw/Reclaim, Crowdfund.hs:340-355) unpreserved — no redeemer reaches the locked policy (KRD-15(4)); the stated Withdraw guards hold under any redeemer.
- Withdraw goal leg contractAmount >= goal (Crowdfund.hs:259-260) dropped — no sanctioned view projects the wallets pair-list's second components into a reducible vector (KRD-15; the CU-011 dropped goal leg); admits below-goal drains, disclosed in the net relation.
- Global precondition wallets-sum == lovelace at contract inputs (Crowdfund.hs:336-339) dropped — needs the wallets sum plus lovelace/address views (KRD-15(5),(6)).
- Donate arm untranslated (Crowdfund.hs:182-242): redeemer-carried donor/amount (:343-350), single-output length gate (:194-196), output-datum continuation equality (:234-241 via :170-176), donor-ledger arithmetic (:214-223), output-ADA equation (:230-233).
- Reclaim arm untranslated (Crowdfund.hs:266-316): head-of-signatories positional read (:280-281), wallets lookup (:282-283), mapSize>1 branch (:287), zero-output gate (:316), ADA subtraction (:304-305), filter-out-key ledger rebuild (:149-168, :312-313).
- Own-input recovery via ScriptInfo PSpendingScript (:37-52) unstated — ScriptInfo is not a sanctioned TxInfo view (KRD-15(6)); the combinator owns the spent-ref boundary.
- Time deviations: the source reads the raw finite lower bound closure-blind and maps non-finite to False (:118-124); the locked view rejects non-finite on access (artifact stronger there) and normalizes open t to t+1, admitting an open-bound Withdraw at deadline-1 that the source rejects.
- Datum module record: goal (bare integer) and wallets (list of (PubKeyHash,integer) pairs) spellings are the module record's implementation contract, not attested locked forms (KRD-12/KRD-14 gap); module name shared with CU-011 whose record's first field is beneficiary (per-artifact records, CU-041/CU-164 precedent).
- pcheck/plistLength/pfix/phoistAcyclic/punsafeCoerce plumbing (:26-31, throughout) treated as host/boundary machinery per KRD-04, not policy omission.
- Syntax route not run per lane interlock (controller verifies): `dune exec karda -- check` was not executed; conformance is by style-guide rule check only.

Lane uncertainties for the reviewer: Posture follows the crowdfund-subject precedent CU-011 (state the most-expressible arm's guards, end 1b, disclose the net relation) rather than the same-repo sibling CU-164's fail-closed 0b; both postures exist among accepted artifacts and the senior reviewer may prefer the sibling's stricter one. CrowdfundDatumV1 module name is shared with CU-011, whose record's first field is beneficiary vs this source's recipient; per-artifact module records are the CU-041/CU-164 VestingDatumV1 precedent but a reviewer may want a distinct module name. License BSD-3-Clause is recorded exactly as the ask gives it and is corroborated by the pinned repo's cabal (plinth-plutarch-paper-code.cabal:5); per the W7 caveat this row is a user-ruling promotion whose corpus license record was empty/copyleft — disclosed here per instructions. The karda syntax route was NOT run (lane interlock: controller verifies; the ask forbids running parsers/compilers) — conformance is by style-guide rule check against KRD-01..19 and the locked fixture only.

## cardalog

- Donate leg (Constr 0) fail-closed: tag fact kept, no clause - donor/amount are redeemer payload; one-output, continuation-datum, map (pfilterOutKey/plookup) and output-ADA checks all unattested (Crowdfund.hs:182-242); a tag-only clause would let anyone drain the pot.
- Reclaim leg (Constr 2) fail-closed: tag fact kept, no clause - first-signatory authority (phead+plookup, 280-284), withdrawAmount arithmetic (304-305), map rebuild (313), map-size branch (288), output-count/continuation and zero-output close (288-316) all unattested; a clock-only clause would let any signer drain the pot.
- Withdraw leg strictly wider than source: goal gate contractAmount >= goal (259-260) dropped - contractAmount is the datum map's value sum (psumWallets 137-144, applied 334-335), no map-sum relation attested; authority (recipient signature) and clock kept.
- Umbrella conservation gate contractAmount == inputs lovelace (336-339) dropped for all legs: own-input resolution (37-52), address filtering (54-81), lovelace folds (83-116) unattested; subsumed by fail-closed on Donate/Reclaim, recorded as widening on Withdraw.
- Redeemer payload decode (Donate amount/donor, CrowdfundState.hs:44-48) unreachable - redeemer-pattern clause heads unattested (CLG-09/CLG-15); tx_redeemer_constr/1 yields only the tag (pre-lock FC05/FC06, pending-route).
- cfWallets assoc-map field carried as schema-checked opaque datum field - no map lookup/filter/size/sum relations exist on the locked surface (CLG-11/CLG-15).
- Non-finite validity lower bound: source pnot(False)=True can accept Withdraw/Reclaim (Crowdfund.hs:124, 257-258, 285-286); tx_validity_start/2 fails without sentinel (LD-D1), so that class rejects here - strictly narrower on that class.
- Open-bound fence corner (the CU-112 disclosure): the source's helper reads the raw finite bound time closure-blind (Crowdfund.hs:121 over 118-124), and tx_validity_start/2 maps an open lower bound L to L+1 (LD-D1), so the Withdraw leg accepts open@(deadline-1), which the source's raw-t pnot(t < deadline) rejects (257-258) - a 1 ms boundary slack inherent to the locked surface (no closed/open distinction exposed, CLG-07/CLG-15); a strict From > Deadline is NOT the fix - it would falsely reject closed@deadline, which the source accepts.
- Output-datum decode/equality and output-count checks (pgetOutputDatum 170-176; plistLength==1 at 194, 289) unattested - carried inside the fail-closed legs.
- Net acceptance relation: neither weaker nor stronger than the source - Donate and Reclaim always reject where the source conditionally accepts (strictly narrower); Withdraw is strictly wider (drops the map-sum goal gate and the umbrella conservation gate, keeps recipient signature and post-deadline fence; plus the open-bound class above).
- Datum schema module crowdfund_state_datum_v1 is a stand-in, not a resolvable product at the base commit - accepted-pending-route (A6, CLG-15).
- Locked-form artifact: today's check route still rejects the locked fixture surface (HARNESS.md baseline 2026-09-22) - accepted-pending-route per A6; lane ran no builds/parsers/compilers, controller verifies.
- The :- predicate/argument/determinism directive declarations are LD-D3 authority-sanctioned supplemental forms (CLG-12), not fixture-attested.
- License value BSD-3-Clause recorded verbatim from the work order (user-ruling promotion); no LICENSE file exists at the pinned snapshot root to corroborate it.

Lane uncertainties for the reviewer: License recorded verbatim as BSD-3-Clause per the work order; the pinned snapshot root has no LICENSE file (checked by ls this session), so the value rests on the work order's user-ruling promotion, not on a file I could read - disclosed as instructed. Datum-module name crowdfund_state_datum_v1 is my choice (distinct from CU-011 crowdfund_datum_v1 and CU-012 crowdfunding_datum_v1) pending controller schema-product reconciliation. Review is queued; I never self-accept. The Withdraw leg's strictly-wider direction and the non-finite-lower-bound rejection class are judgments read off the source text (Crowdfund.hs:124, 257-258) for the senior review to confirm in the net-relation sentence.


## r34 battery record (lane 90 r31 batch-06)

- Value battery CU-163.prefail (3 rows, source-shaped ScriptContext data) value-proves the recorded gap above: the pre-gap form ACCEPTED a beneficiary-signed spend at/after the deadline with the pot below goal the source REJECTS. r34-batteries/CU-163-plinth-plutarch-comparison-crowdfund-spe.prefail.log ends CLAIM-NOT-VERIFIED (default and -O1).
- Converted form: CU-163-plinth-plutarch-comparison-crowdfund-spe.karda keeps the full translated body, adds the RECORDED GAP header block and one honest guard (ContractAmountMeetsGoal) whose operand is inexpressible; `karda check`/`compile` refuse located KARD-E2905, no artifact ships. r34-batteries/CU-163-plinth-plutarch-comparison-crowdfund-spe.log + CU-163-plinth-plutarch-comparison-crowdfund-spe.log (CLAIM-VERIFIED).
