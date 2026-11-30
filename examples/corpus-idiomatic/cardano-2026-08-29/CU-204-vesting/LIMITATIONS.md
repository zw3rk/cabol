# LIMITATIONS — CU-204-vesting

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP: the unit refuses at the unknown Helios field ([ABAS-E2218] at CU-204-vesting.abas:94:34, ledger diagnostic) — the source struct Datum (vesting.hl:3-7) decodes on-chain as a Helios List (unListData), not a Constr record, so no USES module spelling beyond tag-0 Constr decodes it (ABA-03-zero-field-datum); no artifact ships and the translated text is the unreached policy attempt. Open-bound corner (analysis of the attempt): Helios time_range.start is the raw bound point (vendored helios.js __helios__timerange__start, sibling sections) while Ctx.ValidityStart normalizes open t -> t+1 ms (LD-A3) — Cancel is one tick stricter and Claim is one tick wider there. In short: for a finite open lower bound, which the ledger does not produce, this translation reads t+1 per LD-A3 where the source reads t; for every ledger-built (closed) lower bound the fences agree.
- Helios .trace("VS1:".."VS4:") labels are host-side debug annotations around the same booleans, not on-chain policy; not translated.
- USES VestingDatumV1 is the campaign datum-module stand-in carrying the source's three-field struct Datum (Creator/Beneficiary/Deadline PascalCased, PubKeyHash->PaymentKeyHash, Time->PosixTime); the module name collides with the fixture's two-field module, disclosed per CU-041 precedent.
- Boundary readings are strict < and strict > as the source spells them (vesting.hl:21,28), deliberately diverging from the locked FC01 fixture's inclusive >= DO example, whose own source policy was inclusive (ABA-21); at exactly the deadline neither arm accepts -- the source's own boundary, preserved.
- The pinned repo's off-chain tx builder sets no validity range, so the on-chain operators are the only boundary ground (ABA-21 citation); off-chain code untranslated (A7, one-artifact lane).
- CASE ELSE REJECT "unsupported redeemer" is the sanctioned totality spelling (LD-A4); unreachable for the source's two-variant redeemer, so no acceptance-set change.
- Contract/validator/local names FamilyHeliosVesting, Vesting, VestingState are house-style choices with no ABI effect (LD-A3); controller may harmonize with sibling units.
- Parse route not run by this lane (ask forbids parsers/builds; controller verifies): no artifact ships, so nothing stands accepted-pending-route; the base-commit route is expected to reject locked-surface forms.

Lane uncertainties for the reviewer: Boundary: the source spells strict </> itself (vesting.hl:21,28) and the pinned repo's off-chain builder sets no validity range at all (no time/valid/range/slot/deadline matches in vesting/pages/api/vesting.ts or components), so the on-chain operators are the only ground; mapped as written per ABA-21. If the reviewer reads Helios TimeRange.start differently on open lower bounds than LD-A3's closed-t/open-t+1ms normalization, only the single deadline tick shifts; the source itself accepts neither arm at exactly the deadline, and that is preserved. PubKeyHash->PaymentKeyHash and Time->PosixTime assume the stand-in schema's intended types; no schema products resolve at this base (pending-route). Naming (FamilyHeliosVesting/Vesting/VestingState) is house-style with no ABI effect (LD-A3). Reviewer queued; never self-accepted. Parse gate not run (ask forbids it; controller verifies).

## cabol

- Source trace("VS1:")..trace("VS4:") labels (vesting.hl:21-31) dropped: pure diagnostics, no locked construct, no acceptance effect.
- Both time legs read the raw finite range start explicitly (lane 53 r2, READ-RANGE-START via the data-constr probes): Helios time_range.start ignores the lower-bound closure, so no effective-bound spelling is exact — the previous tx-valid-from / IS AFTER spellings are removed. Cancel accepts iff raw start < deadline, Claim iff raw start > deadline; a non-finite start rejects as the source's unset-start error does.
- Net acceptance relation (CBL-28): equal to the source — per redeemer, accepts exactly the source's time-fence && signature conjunction on closed, open and non-finite lower bounds (corrects the r2 "neither weaker nor stronger" label: the bullet describes exactness); unknown redeemer tags reject via WHEN OTHER and a missing datum rejects via IS OMITTED ELSE, matching the source's enum/datum decoding.
- No parameterized subroutines or redeemer-arity introspection used; both redeemer arms are fieldless per the source enum, so no expressibility gap was hit beyond the dropped trace labels.

Lane uncertainties for the reviewer: 1) WHEN CONSTR n () nullary arms: attested in accepted corpus set (CU-005/CU-017/CU-021/CU-039) and Blaster fixtures, not in LOCK/FC set (CU-005 disclosed same). 2) Raw range-start reads via the data-constr probes on a DATA-declared interval (lane 53 r2): the probe family is corpus-attested (CU-157/CU-028), the interval application is new and flagged in the banner for senior review. 3) WS-NOW is PIC S9(18) COMP-5 compared against a USAGE POSIX-TIME datum field — integer-to-integer, but the exact type mix is unattested (FC05 compared COMP-5 vs COMP-5); LOCK bars spelling DEADLINE as COMP-5 (range restriction). 4) The NegInf-start error claim is grounded in vendored helios.js:27327 (three field_0 extractions), reasoned, not executed. 5) Lane token w1-cc-0204-cabol used verbatim per work order, matching W1 sibling CU-039. Parse/compile intentionally not run (controller verifies).

## cardalog

- Tag dispatch via tx_redeemer_constr/1 is pre-lock attested (FC05/FC06) and pending-route on the locked surface (CLG-15); artifact is accepted-pending-route (A6).
- Imported schema modules cardano_plutus_v3 and vesting_datum_v1 are not yet resolvable products at the base commit (CLG-15; A6 accepted-pending-route).
- LD-D3 predicate/argument/determinism directives for the four local relations are authority-sanctioned supplemental forms, not fixture-attested (CLG-12).
- Open-lower-bound txs (a class real contexts do not carry): tx_validity_start/2's t+1 ms normalization diverges by one tick, in either arm's direction, from Helios's raw extraction; closed bounds are exact — net acceptance neither weaker nor stronger (stated in header per CLG-17).
- Source .trace("VS1..VS4") debug wrappers dropped — off-chain only, no on-chain policy counterpart (disclosed in header).
- Datum constructor vesting_datum/3 carries CU-204's three-field Datum and coincides in name with the FC01 fixture's two-field vesting_datum/2 (CU-041 precedent, disclosed in header).
- No compiler/parser check run (forbidden by the ask): surface conformance verified by text-level checks only (grep over code lines for forbidden constructs; directive-order listing); the controller verifies the route.

Lane uncertainties for the reviewer: Lane id `w1-cc-0204-cardalog` taken verbatim from the ask (sibling W1 lanes CU-021/CU-022 use the same shape); CLG-19.2's `wave-<unit-slug>` shape differs — controller may reconcile. Helios time-fence semantics are grounded in this pin's own vendored compiler (vesting/src/helios.js `__helios__timerange__start` = raw field extraction failing on non-finite bounds; `toValidTimeRangeData` always writes the closed flag; `__helios__tx__is_signed_by` = signatory membership); other Helios versions were not checked. CLG-16's meshjs/pycardano driver citations are cardano-templates files not present in this repo (I looked); strictness here rests on the source's literal `<`/`>`. No cardalog route run (forbidden by the ask) — parse/check status is the controller's; locked forms are accepted-pending-route per the style-guide baseline.

## karda

- Redeemer dispatch Cancel|Claim (vesting.hl:18-33) is inexpressible (KRD-15(4)); only the Claim path is translated - the one-artifact lane interlock forecloses the per-decision-path family idiom.
- Cancel path dropped fail-closed (KRD-17(b)): every source Cancel acceptance (pre-deadline creator-signed clawback) rejects under this artifact.
- Net acceptance relation: neither weaker nor stronger than the source - all source Claim acceptances accepted, all Cancel acceptances rejected, plus a redeemer-blind extension to post-deadline beneficiary-signed spends however labeled.
- One-tick class: an open validity lower bound with raw start == deadline is accepted (effective view t+1 > deadline) where the raw Helios reading rejects; pinned KRD-16 effective-view spelling, same class as CU-041/CU-021.
- Helios .trace("VS1: ".."VS4: ") labels have no trace facility on the locked surface; the expressible legs' labels are carried as the distinct require messages "VS3: "/"VS4: " per the CU-201 helios mapping.
- Datum module VestingDatumV1 is declared in-comment with three fields (creator, beneficiary, deadline), differing from the authority's two-field installed shape - per-unit shape per CU-021/CU-041 precedent.
- The Cancel arm's legs (now<deadline, creator signature, vesting.hl:21,24) have no code counterpart and no surrogate was written; the creator role survives only as a datum field.
- Syntax route not run (ask forbids parsers/compilers; no builds or compilers were executed); locked-form conformance is by construction - accepted-pending-route (A6) pending controller verification.

Lane uncertainties for the reviewer: KRD-16 grounds strictness in this repo's off-chain drivers (vesting/offchain/meshjs/vesting.ts:217,219; pycardano vesting.py:452,474); those paths do not exist in the pinned lley154 checkout (verified; vesting/ is a Next.js app) - they match cardano-foundation/cardano-templates cbc86fc5d5a2. I grounded the strict > in the source's own operators (vesting.hl:21,28) instead; controller may want the KRD-16 citation re-scoped. Module name: the artifact imports VestingDatumV1 with a three-field shape (adds creator) documented per CU-021's convention; the authority's installed VestingDatumV1 has two fields, and CU-041 already used a per-unit shape (lock_until) - reconcile at integration. Trace-labels-as-messages follows CU-201's stated mapping; a reviewer could prefer fixture-canonical messages. dune exec karda -- check NOT run (ask forbids parsers/compilers); the style guide records the base-commit route rejects the locked surface regardless.

## pascard
- Lane l88 r27 (batch E4, verified centrally):
- RECORDED GAP: Fail-open (Cancel accepts creator-signed cancels at/past deadline); located refusal, no artifact ships
- Honest guard StartsBefore(ctx.TxInfo.Validity, D.deadline): the honest spelling of the source now<deadline gate (vesting.hl:21); no before-form exists on the surface (PAS-15(11)), so the spelled guard trips the refusal.
- Creator/beneficiary signature legs (vesting.hl:21, :31) stay expressible; the deadline gate trips the refusal.
- Battery refs: CU-204.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-204.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Cancel arm's `now < deadline` fence (vesting.hl:21): both registers evidence only StartsAtOrAfter/StartsAfter lower-bound at/after forms; the artifact renders the Cancel arm on the SignedBy(creator) subset with the fence dropped (rung (a) PAS-19).
- Net acceptance relation of the retired compiling form: the artifact was strictly weaker than the source - the Cancel arm accepted creator-signed cancels at any validity start, including starts at/after the deadline the source rejects; the Claim arm was exact on every ledger-reachable bound class (NegInf and closed-finite), the synthetic open-finite class diverged one tick weaker, as recorded by the sibling languages; nothing the source accepts was rejected there. The current unit ships no artifact (see the lane l88 r27 bullets above), so the net relation is liveness-only.
- Source Helios Time (POSIX time) for deadline is carried as an Integer field by the stale convention: the retired wording denied a PosixTime type (retired form, superseded r32); PosixTime is in the locked vocabulary and the remaining blocker is the Cancel before-form fence (next bullet).
- PubKeyHash -> PaymentKeyHash and enum Redeemer -> VestingAction: surface-vocabulary renames; datum struct Datum named VestingDatum per house convention. Wire shapes DIFFER (lane 88 r28): Helios encodes a multi-field struct Datum as a bare List, while the surface's datum cast decodes Constr 0 only and has no list spelling — a Constr-0-decoding artifact would accept source-rejected Constr datums and reject every source-shaped List datum, so the unit refuses instead of shipping it (cf. CU-208). Moot for the current body: no artifact ships.
- Helios `.trace("VS...")` debug wrappers (vesting.hl:21,24,28,31) dropped as non-policy debug annotations; a false main return is implicit in a failed require (no reject statement, PAS-15(4)).
- Parse gate not run by this lane (interlock: controller verifies); only static self-checks and register/precedent greps were executed.

Lane uncertainties for the reviewer: Parse gate not run (forbidden to lanes): shape grounded in CU-005's recorded `dune exec pascard -- parse` -> parsed-clean (CU-005 VERIFICATION.md:39-41) for the same shell-2 + case + datum-bound StartsAfter form; controller owns verification. Helios `tx.time_range.start` is the raw validity lower bound: the internals ARE vendored in the pinned repo (`vesting/src/helios.js`) — `__helios__timerange__start` = field_0(field_0(field_0(self))) at :27327-27330, `__helios__common__field_0` = headList(fields) at :24717-24720 (fails on a NegInf lower bound, so the source rejects non-finite starts), and `toValidTimeRangeData` at :32715-32727 hard-codes the closed flag. The strict mapping rests on the source's own `>`/`<` operators (vesting.hl:21,28), PAS-16's by-helper rule, and these vendored semantics. At start == deadline neither arm accepts — that boundary tick is the source's own strictness, preserved by StartsAfter on Claim. For Cancel I chose rung (a) of PAS-19 (expressible signer subset kept, fence dropped, weaker net relation recorded) over a fabricated fail-closed sentinel require; CU-039's CANCEL arm is a sibling W1 shape precedent; the accepted policy-less-arm precedent is the pilot's CU-005 `Withdraw` arm (PAS-18 DO). Revise round 1 (w1-r1) applied the reviewer's F-1/F-2 corrections and advisories A-1/A-2 — prose-only; the policy code block is byte-identical (diff-verified), and the parse-gate re-run plus its VERIFICATION.md recording remain controller-owned per the revise ask.

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(creator), StartsAfter(deadline), SignedBy(beneficiary); 2-arm constr dispatch. Verdict battery pairs-3.json CU-204 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 15 contexts.

## r32 (lane 94, review r31 B1 sweep)
- Gapdemo wire fix: the fed datum is now List [creator, beneficiary, deadline],
  the true Helios 0.11.x multi-field struct encoding (lley154/helios-examples
  pins @hyperionbt/helios ^0.11.2; vendored vesting/src/helios.js v0.11.2
  StructStatement.getConstrIndex = -1; 2022/11/25 changelog). The r31
  Constr-0 declaration was the same B1 class as CU-208. REJECT-ALL preserved
  (6 rows, disclosed=3).
## karda r34 battery (CU-204)

- RECORDED GAP (lane 90 r31): ACCEPTED redeemer-mislabeled post-deadline spends the source REJECTS (vesting.hl:16) and REJECTED Cancel clawbacks the source ACCEPTS (vesting.hl:19-25); converted to a located
  KARD-E2905 refusal (`RedeemerDispatchSelectsClaim`), no artifact ships. Gap proof:
  r34-batteries/CU-204-vesting.prefail.log (CLAIM-NOT-VERIFIED default/-O1); refusal:
  r34-batteries/CU-204-vesting.log (CLAIM-VERIFIED).
