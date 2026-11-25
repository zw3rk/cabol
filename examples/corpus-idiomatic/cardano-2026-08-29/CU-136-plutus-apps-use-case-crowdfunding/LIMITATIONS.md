# LIMITATIONS — CU-136-plutus-apps-use-case-crowdfunding

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Collect arm restored (lane 50 r5, controller decision on the r3 review N1): the upper fence is REQUIRE Ctx.ValidityEnd < CampaignDatum.CollectionDeadline (ABA-46 strict spelling for the valid-before family); Ctx.ValidityEnd mirrors the lower-bound law (closed t reads t, open t reads t - 1 ms, infinite bounds fail the fence closed). Lower fence unchanged (inclusive >= on Ctx.ValidityStart, ABA-21). The arm matches the source on every closed or non-finite bound and is one tick wider only on the pinned open-lower-bound band (same band as the refund arm).
- Script parameter Campaign relocated into the decoded datum (ABA-24(3)): instance/trust-model change - campaign terms are output-datum configuration where the source pinned them at script-hash time; disclosed in the artifact's provenance block.
- Source datum PaymentPubKeyHash flattened into a 4-field record (Contributor + relocated Deadline, CollectionDeadline, Owner); USES CampaignV1 is a datum-module stand-in (no schema products resolve at base), named for the source's Campaign record, distinct from CU-011/CU-012 sibling modules.
- Refund arm marginally weaker only on the pinned 1 ms open-lower-bound band (ABA-21 normalization); otherwise neither weaker nor stronger there; overall net relation: neither weaker nor stronger.
- Off-chain legs (contribute :203-230, scheduleCollection :235-254, theCampaign :192-197, traces :258-279) are client code with no on-chain counterpart; not translated.
- Parse route (dune exec adabasic -- parse) NOT run: lanes are barred from builds/parsers/compilers; controller verifies per checklist A5/A6 (accepted-pending-route).

Lane uncertainties for the reviewer: One judgment call for the senior review (Collect posture resolved lane 50 r5): the arm is restored with the ABA-46 upper fence per the controller decision on the r3 review N1 (the reviewer's scratch form compiled rc 0 and carried the N1 vectors); the rung-(b) fail-closed posture and its rationale stand as history. The refund arm's >= follows the ABA-21 pinned inclusive family through the CU-112/CU-154 precedent for plutus-apps Interval.from containment; the source's own refund tx builder (:222) emits the same closed lower bound, so the reading is self-consistent. Parse route not run (forbidden for this lane); artifact is accepted-pending-route pending the controller's re-parse and the queued senior review.

## cabol

- Campaign (campaignDeadline, campaignCollectionDeadline, campaignOwner) is a makeLift validator parameter baked into the script address in the source (:83-91, :163-169); the locked surface has no validator-parameter construct, so the three fields relocate into the spending datum (CBL-30(3)) — instance/trust-model change: campaign selection moves to output-datum configuration, and all campaigns share one script address instead of one address per campaign.
- Datum shape redesigned accordingly: the source datum is the contributor's PaymentPubKeyHash (:137); the translation's datum is Constr 0 [contributor pkh, campaign deadline, collection deadline, owner pkh].
- Off-chain code untranslated (no on-chain expression): contribute/schedule-collection endpoints and tx assembly (:188-254, incl. the client contribution window lessThan deadline at :208), sample campaign theCampaign (:192-197), and emulator traces (:258-279) — CU-135/CU-154 scope precedent.
- Collection-window upper fence is decision-exact for finite bounds via the CALL "tx-valid-to" probe (normalized upper bound: closed t unchanged, open t-1 ms — the range's last contained millisecond) under a strict-top guard: the spend rejects when that bound is at or past the collection deadline, spelled IS NOT LESS THAN, matching the source's half-open [deadline, collectionDeadline) window (ValidityInterval.hs:53-54, 67-70, 105; containment compares inclusive endpoints, Interval.hs:410, 261-263, 178); a PosInf bound errors the probe and rejects, matching the source's containment failure (CU-089) — spelling note, not a verdict change.
- Non-finite (NegInf) validity lower bound: the source rejects such ranges via containment; the locked IS AT OR AFTER verb pins the same outcome there (phase8 LD-C3: infinite or malformed lower bounds reject) — pinned reject on that corner, decision-exact (round-1 text called this corner unpinned; over-cautious, tidied in W2 review round 1).
- Net acceptance relation (CBL-28): given a datum recording the intended campaign, neither weaker nor stronger than the source's on-chain relation — decision for decision on both spend arms (Collect, Refund); contribution payments-in never run the source validator either. This rests on the corrected Collect upper fence: the round-1 artifact's IS GREATER THAN guard admitted the collection-deadline millisecond (1 ms fail-open at the half-open window top that separates collection from refund eligibility) and was corrected to IS NOT LESS THAN in W2 review round 1.

Lane uncertainties for the reviewer: Only corner where verdicts could diverge: a validity range with a non-finite (NegInf) lower bound is rejected by the source's Interval containment, but no authority I read pins VALIDATE TIME-RANGE ... IS AT OR AFTER for that corner (CU-112 shares the construct unflagged); recorded as a limitation. Unqualified MOVE COLLECTION-DEADLINE (nested datum field -> WS) follows CU-040:388 exactly; I found no grammar text confirming MOVE operand resolution and no corpus precedent for qualified operands in MOVE/IF — hence the WS-to-WS comparison. Checks run this ask: shasum -a 256 on the source (matches pin), AUTH and LOCK hash re-verification, header-token/column/foreign-syntax/banned-construct greps on the artifact. No parser or compiler run (lane law forbids it); per the A6 caveat the locked forms are expected to be rejected by today's pre-lock route — the controller verifies. Reviewer token left 'queued'; never self-accepted.

## cardalog

- r31 (lane 94, review r30 B4): FAITHFUL on the deployed instance (deadlines
  from the sidecar, owner LD-D4 placeholder). Datum is the original bare
  contributor byte string (PaymentPubKeyHash newtype, :137): the head binds
  just(Contributor) with no schema module, the Refund leg tests it against
  the signer with the locked Data/bytes `=` unwrap (G6; a Constr datum
  faults fail-closed, as the original's FromData does), and the Collect leg
  holds the wire shape with datum_as_bytes/2. Bounds are exact: Refund never
  reads the upper endpoint (Plutus `from` has no upper bound, so +inf validity
  accepts, :129-132) and Collect requires the effective upper endpoint at most
  collectionDeadline - 1 (exact for the half-open range in both closure cases
  at millisecond precision, :124-127). 17-row battery, no disclosed rows.
- Source validator parameters (Campaign deadline/collectionDeadline/owner applied into the script and part of the script address; 83-93, 139-143, 163-169) have no locked-surface construct - rendered as deployment relations campaign_owner/1 (LD-D4 placeholder fact, SUB-PARAM-1 forbids identity in source AND sidecars), campaign_deadline/1, campaign_collection_deadline/1 (`:- param` with integer values bound at compile from the deployment sidecar, CLG-28; the locked-module compile publication stays the recorded A6/CLG-25 boundary); datum relocation was rejected because the contributor chooses the datum (209) and would gain control of owner and deadlines - an instance/trust-model change avoided.
- No deployment facts are fabricated: theCampaign values are offsets from slot-zero time (192-197) and the owner is a mock wallet key with no hex literal in the source, so the artifact as written yields no solutions on either leg - net acceptance stronger than the source (reject-all, CLG-17); once values are deployment-filled, both legs are neither weaker nor stronger (complete).
- Off-chain client logic (contribute/scheduleCollection endpoints 203-254, emulator traces 258-279) has no on-chain locked-surface counterpart and is untranslated (CU-148/CU-135 convention); the entry clause plus the two spend_leg clauses are the complete on-chain policy.
- Redeemer tag dispatch over tx_redeemer_constr/1 is tag-only (a payload field is accepted, as the original's dispatch is); LD-D3 directive declarations are authority-sanctioned supplemental forms, not fixture-attested (CLG-12).

Lane uncertainties for the reviewer: 1) Datum shape: the source DatumType is a bare PaymentPubKeyHash newtype; I render a one-field lane-declared datum constructor campaign_contributor_datum(Contributor) in campaign_contributor_datum_v1 (name kept distinct from CU-012's crowdfunding_datum_v1 per the CU-135 naming convention). If the future schema product exposes a bare-key datum form, the head spelling may need to follow it. 2) CLG-17 posture: I translated the Collect leg as expressible subset (owner signature + window start enforced) rather than whole-leg fail-closed; because the deployment relations carry no facts and the upper-containment carrier is clauseless, the artifact as written rejects everything (net relation: stronger than source), stated in the header. 3) Deadline relations use mode in with a fresh call-site variable, mirroring accepted CU-135 auction_end_time/1 verbatim rather than re-deriving modes. — R1 L2B update (2026-10-07): uncertainty 3 is resolved by the residual-closure rewrite — the locked route's mode checker (CLOG-E3009) refuses exactly this shape; campaign_deadline/1 and campaign_collection_deadline/1 are re-declared `integer::out` producers (the CLG-21 sanctioned spelling for a deployment constant with no context producer), the clauseless reject-all posture is unchanged, and `cardalog check` now exits 0 (see VERIFICATION.md `## R1 L2B provenance`).

## karda

- CampaignAction Collect|Refund redeemer dispatch (Crowdfunding.hs:99,171-175) has no locked-surface carrier (KRD-15(4)); the policy is redeemer-blind and states the Refund arm — source-accepted Collect-only spends reject.
- Collect arm's upper validity fence (range within the half-open [deadline, collectionDeadline) — ValidityInterval.interval :125-127,:158, open upper bound after toPlutusInterval (ValidityInterval.hs:66-70,103-110)) needs an undocumented upper-bound validity projection (KRD-15(5)/(6)) — leg unspellable; the arm's remaining guards are not stated redeemer-blind because without the upper fence they would admit owner sweeps outside the collection window (fail-open).
- Campaign validator parameter (:83-93, applied via typedValidator :139-142) relocated into the spending datum (KRD-19(3), CU-154 precedent) — per-campaign script addresses (:163-169) do not survive; campaign selection moves to output-datum configuration (disclosed instance/trust-model change).
- Source datum type PaymentPubKeyHash (:137) folded into the synthesized CrowdfundingDatum record; the datum module owns the 4-field shape — no single source type carries this shape.
- Off-chain machinery (mkCampaign :116-122, theCampaign :192-197, campaignAddress :184-185, contribute :203-230, scheduleCollection :235-254, traces :258-279) has no representation — the locked surface expresses on-chain validators only.
- Sample campaign values (+20000/+30000, wallet 1, :192-197) are off-chain harness data, not written into the policy; the deadlines are read from the datum (KRD-09).
- Syntax route not run (locked form; controller verifies per A6 accepted-pending-route, style-guide verification note).

Lane uncertainties for the reviewer: Syntax route not run — lane law forbids parser/build runs; controller verifies. Per the style guide's verification note the base-commit route rejects locked forms, so verification follows A6 accepted-pending-route at the wave gate. Posture judgment call flagged for the senior reviewer: the two attested multi-branch precedents diverge — CU-123/CU-135 fail closed when 'no expressible guard is sound redeemer-blind', while CU-012 states one arm's guards with a disclosed net relation. I state the Refund arm because both of its legs spell (time fence + signature), neither arm constrains outputs, and the artifact is verdict-equivalent on Refund; the residual weaker direction (contributor-signed spends admitted under the Collect redeemer label) is disclosed in the net-relation paragraph for adjudication. Reviewer stays 'queued' for the controller to fill.

## pascard

- Campaign validator parameter (deadline, collectionDeadline, owner) relocates into the spending datum (PAS-21(3)): trust-model change - campaign selection moves from script-address parameterization to output-datum configuration; no key hash invented.
- Collect upper-window containment (tx validity must end strictly before collectionDeadline (open upper bound); pinned toUpperBound (Just v) = UpperBound (Finite v) False, plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs:104-105) is unexpressible - no upper-bound Validity predicate exists on this surface (same gap CU-135 recorded): Collect branch is fail-open past the window's upper edge.
- Net acceptance relation: Refund branch equivalent to source; Collect branch strictly weaker - on its own datum ABI the artifact is strictly weaker than the source.
- Off-chain contribute/scheduleCollection endpoints, the wallet refund-claim driver, and emulator traces (startCampaign, makeContribution, successfulCampaign) are host/PAB orchestration, not on-chain policy - untranslated (no procedures-as-effects or I/O, PAS-15(14)).
- theCampaign sample parameters (startTime + 20000 / + 30000, wallet-1 owner) are instantiation values, not policy - not rendered; no invented key hash.
- Source POSIXTime fields stand as Integer datum fields (PosixTime unevidenced, PAS-15(10)); no unit conversion.
- Datum contributor field is unread in the Collect branch, mirroring the source (source ignores the datum on Collect); kept in the ABI for the Refund branch.
- Parse gate (dune exec pascard -- parse) intentionally not run by this lane per the ask's no-parser rule; not a capability gap.

Lane uncertainties for the reviewer: Provenance verified: ran shasum -a 256 on the local Crowdfunding.hs; output equals 1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45 exactly (ask's pre-verified value). Source read in full; on-chain policy confined to lines 125-175. Shell choice: PAS-17(1) clauseless register, matching same-wave same-repo sibling CU-135; CU-154 (same repo, W1) used shell 2 - both sanctioned, and CU-136 has no sibling languages yet so no unit inconsistency. Field naming camelCase (collectionDeadline) follows CU-154's same-repo precedent; CU-135 used snake_case - both evidenced in accepted artifacts; controller may normalize. The inclusive StartsAtOrAfter mapping is grounded in the closed-bound helpers (collectionRange/refundRange, Crowdfunding.hs:125-132) and CU-154's pinned reading, not in a plutus-source read from this repo. Parse gate NOT run: the ask forbids running parsers/builds; controller owns verification (route-register artifact expected to parse per style-guide parse-gate note).

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: StartsAtOrAfter(deadline), SignedBy(owner), StartsAtOrAfter(collectionDeadline), SignedBy(contributor); 2-arm constr dispatch. Verdict battery pairs-3.json CU-136 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.

## r29 (lane 94, ADDENDUM 16)
- Class: FAITHFUL, rows=8 accepts=2/2 rejects=6/6 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-136-plutus-apps-use-case-crowdfunding_battery.py.
- Disclosure: Collect+Refund faithful on deployed instance (deadlines from sidecar, owner LD-D4 placeholder); upper-containment closed via tx_validity_end.

## r31 (lane 94, review r30 B4)
- Class: FAITHFUL, rows=17 accepts=5/5 rejects=12/12 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-136-plutus-apps-use-case-crowdfunding_battery.py.
- Disclosure: none. Bare-bytes datum (newtype wire shape), per-leg bound
  derivation (+inf Refund accepts), exact Collect upper fence
  (To <= collectionDeadline - 1), datum_as_bytes/2 holds the Collect wire
  shape, tag-only redeemer dispatch pinned.
