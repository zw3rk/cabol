# LIMITATIONS — CU-167-plinth-plutarch-comparison-voting-hot-co

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Per-input existential (some input's value maps the credential to exactly 1, Voting.hs 52) has no spelling: no probe returns the unfiltered tx input count (count-tx-inputs-at-script is credential-filtered, transform.ml:1337) and CBL-25 bars list-length intrinsics and recursion, so CBL-16's bound law bars a hand loop; restated as aggregate value-spent-of-asset == 1 (fail-closed corner where the credential is split across inputs: source accepts, artifact rejects).
- csData/tnData (Voting.hs 90) are applied-validator parameters with no carrier on the locked one-argument USING boundary (LD-C3); datum relocation unavailable (VotingScript carries no script datum) — spelled as CBL-30(3) disclosed placeholders; unresolved placeholders read SPACES so the census is 0 and every invocation rejects until deployment binds the credential (fail closed). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — CS-DATA/TN-DATA as declared leading Data binders with sidecar values (raw Data consumed through the existing destructuring family, no LD-C3 carrier needed); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Non-voting purposes reject at the TAG 4 boundary decode rather than the source's runtime perror (Voting.hs 95) — same direction, different mechanism (LD-C3 atomic decode).
- Datum and redeemer are unconstrained USAGE DATA exactly as in the source (opaque PData, never inspected).
- Net acceptance relation (CBL-28): strictly stronger than the source on voting invocations — accept set {total == 1} is a strict subset of {some input carries exactly 1} (input quantities nonnegative); decision-exact when the credential's supply is at most one unit; total reject on non-voting purposes where the source errors. No input is accepted that the source would reject.
- Variant record: repo's Plinth twin src/Voting/Contracts/VotingPlinth.hs (same commit) is the unselected variant; only the row-pinned Voting.hs is translated.

Lane uncertainties for the reviewer: 1) CU-167 is the campaign's first voting-purpose LINKAGE; TAG 4 rests on the Phase 8 wire-fact block (lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html, line 92: VotingScript = Constr 4 [Voter]) plus the LOCK SpendingScript TAG 1 / CU-162 ProposingScript TAG 5 map — no in-repo test builder pins the Voter wire here, but the source ignores the Voter so no payload shape is asserted beyond arity 1. 2) The == 1 aggregate gate vs the source's per-input == 1 existential: exact when the credential's spendable supply is <= 1; fail-closed at split/duplicate inputs (1+1 sums to 2). A reviewer preferring the transform.ml doc's own `>= 1` gate would introduce a genuine fail-open (a lone qty-2 input), which the CBL-28 ladder forbids here; net relation (strictly stronger, no fail-open) is stated in the banner. 3) LIMITATIONS.md not lane-authored: harness law confines me to the one artifact file; the full cabol gap list is self-reported here for the controller's per-unit assembly (the CU-164 mechanism). Parse check NOT run (lanes prohibited from parsers/builds) — locked-form surface expected accepted-pending-route per A6; controller verifies. Reviewer token left queued; never self-accepted.


## pascard
- Lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): the VotingScript cast ships and SpendsAssetAtLeast over the PaymentKeyHash cs parameter plus the 'NFT' token literal renders the credential check with a fail-closed sum-narrowing (sum == 1 implies an input with exactly 1). Battery r32-batteries/CU-167.json: 9 rows (6 agree — acc-input-holds-nft, acc-nft-second-input, rej-no-nft, rej-qty-2, rej-wrong-tn, rej-wrong-cs — plus 1 FC two-inputs-1-and-5 plus 2 purpose twins). Disclosed: qty-2+ narrowing; token-name literal.
- Lane l88 r27 (batch E3, verified centrally):
- (retired verdict, superseded r32) RECORDED GAP: Vacuous (fail-closed placeholder-signer posture rejects every transaction, including every source-accepted vote); located refusal, no artifact ships
- Honest guard VotingScriptSeesProviderNftInInputs (PVotingScript match + input NFT presence, Voting.hs:83-95); input walks and value lookups are below the surface (gaps 6/12).
- Battery refs: r27 battery CU-167.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED: vacuity (two source-accepted votes, both rejected)) and CU-167.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- (retired form, superseded r32) Voting purpose was claimed unexercised on this surface (gap 13): purpose carried in header only, never swapped to spending. The claim was false: the VotingScript cast ships (examples/pascard/purpose_voting.pascard; probe/CU-167).
- (retired form, superseded r32) NFT-presence-in-input leg was claimed inexpressible: pfix/pelimList input walk needs collection iteration (gap 6). The claim was false: SpendsAssetAtLeast walks the inputs (probe/CU-167).
- (retired form, superseded r32) Value/map token lookup and quantity==1 read were claimed inexpressible (gaps 12/11). The claim was false up to the disclosed narrowing: SpendsAssetAtLeast(cs, tn, 1) and not SpendsAssetAtLeast(cs, tn, 2) renders "an input holds exactly 1" as "the spent sum is exactly 1" (fail-closed).
- (retired form, superseded r32) cs/tn byte-string operands were claimed to have no surface carrier (gap 10): recorded deploy-time parameters, datum relocation not taken. Half false: cs is a 28-byte policy id and fits a PaymentKeyHash param; only tn has no Bytes param type (quoted hex literal only).
- (retired form, superseded r32) PVotingScript narrowing was claimed to have no surface as-downcast (only SpendingScript evidenced, PAS-05). The claim was false: `ctx.ScriptInfo as PlutusV3.VotingScript` ships.
- No redeemer enum declared: source dispatches no constructor — PAS-18 raises no wire position (disclosed)
- Net acceptance relation: strictly stronger on the excluded two-input class — single-credential inputs exact (rows acc-input-holds-nft, acc-nft-second-input accept; rej-no-nft, rej-qty-2, rej-wrong-tn, rej-wrong-cs reject, all agreeing with the source); the 1-and-5 two-input mix dropped fail-closed (row FAILCLOSED-two-inputs-1-and-5: source accepts, artifact rejects); non-spend/mint purposes reject as source (rows rej-spend-purpose-twin, rej-mint-purpose-twin).
- Parse gate not run per work-order prohibition — accepted-pending-route expectation per style guide, controller verifies

Lane uncertainties for the reviewer: Parse gate not run (work order prohibits parsers/builds): shell-1 route-register form is expected to parse per the style guide; controller verifies per A5/A6. Argument-slot reading is ambiguous in the source: the repo harness applies [cs,tn,ctx] as parameters (test :170,173) while V3 on-chain application would land tn in the redeemer slot — disclosed in the header; immaterial here since both operands are inexpressible byte-strings and the credential verdicts (rows acc-input-holds-nft, acc-nft-second-input, rej-no-nft, rej-qty-2, rej-wrong-tn, rej-wrong-cs) hold under either reading, since the check reads the inputs, not the argument slot. Program name derived from the unit slug in PascalCase per PAS-14 (ask pinned none). Placeholder const name reuses same-repo CU-162's `signatory`. Reviewer token left `queued` per PAS-21(1) — never self-accepted; senior review pending.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface. Preserved checks: SignedBy(signatory zero-key const). Verdict battery pairs-2d.json CU-167-plinth-plutarch-comparison-voting-hot-co agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-167-plinth-plutarch-comparison-voting-hot-co.abas` with [ABAS-E2279] at line 93 (the `DIM VoteInputs AS Integer = Ctx.Inputs` projection); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the VotingScript gate plus the per-input exactly-one value walk per the line-1 header guard, which the DIM line itself names.
- VOTING purpose not rendered: VOTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-voting.abas); file is an unshipped REJECT-record spending shell (record only; nothing ships).
- Script-info projection unexposed (ABA-08): the VotingScript envelope gate (Voting.hs:92-95) is unobservable.
- No tx-input list, TxInInfo/TxOut, or value/map projections (ABA-08); no iteration (ABA-13); value predicates pre-lock only (ABA-20): the any-input NFT scan has an empty expressible subset.
- No sanctioned constant-literal spelling to pin the NFT identity (ABA-16/FAM-2); cs/tn not relocated (ABA-24(3)) — relocation recovers no leg.
- No USES / no DIM: the source has no datum record (VotingScript = Constr 4 [Voter]); a stand-in datum module would fabricate a construct with no source counterpart (ABA-03).
- Net acceptance relation (intended record, unshipped): the source accepts a voting invocation iff some input carries (cs, tn) with quantity exactly 1 and refuses every other input set and non-voting script info (Voting.hs:52,95).
- Route evidence (lane 99 r27, prebuilt checker): check and compile (default, -O 1) all refuse with [ABAS-E2279] at line 93; no artifact is produced. The earlier "parse route not run" expectation is superseded.

Lane uncertainties for the reviewer: Parse route NOT run — the ask forbids parsers/builds; the controller verifies (at campaign base 2c2700dcc the route rejects even the locked fixture, so locked artifacts verify per checklist A5/A6). Reviewer key left 'queued' per ABA-24(1). The cs-rides-datum / tn-rides-redeemer reading rests on the repo's own harness (applyArguments [cs,tn,ctx], test:169-171,216-219) and the Phase 8 V3 wire fact; since on-ledger VotingScript = Constr 4 [Voter] carries no datum, the artifact treats cs/tn as bare script arguments of the source's three-argument shape. No prior adabasic artifact carried a voting-purpose disclosure — this is the first, mirroring CU-162's proposing wording (same repo, commit, wave).

## karda

- No voting-purpose combinator on the locked surface (KRD-15(2)) — no entry registered; the artifact deploys nothing (KRD-17 no-export; CU-201/CU-084/CU-060/CU-162/CU-166 disposition).
- ScriptInfo/PVotingScript narrowing (Voting.hs:93-95) unexpressible — ScriptInfo is not a TxInfo view; only signatories and validity lower bound are documented (KRD-06, KRD-15(6)); the _ -> perror fall-through (:95) has no counterpart.
- Tx input-list traversal (:64-74) unexpressible — no sanctioned inputs view and no recursion/list walking in the sanctioned set (KRD-15(5)).
- TxInInfo/TxOut/value projections (:58-62) unexpressible (KRD-15(5)).
- Value-as-outer-map walk (:29-56) unexpressible — no data-map traversal (KRD-15(5)).
- cs/tn equality operands have no carriers — byte-string identities with no frozen literal spelling and no placeholder (KRD-12, KRD-15(1), KRD-19(3)); cs/tn remain named contract parameters.
- Exactly-one quantity leg (:52) rendered only as an unregistered kernel over relocated qty; the producing find/any structure is a recorded gap, deliberately not surrogated.
- Net acceptance relation: accepts nothing and rejects nothing — neither weaker nor stronger as a policy (no shared input class; the source's sole endpoint is a voting validator no locked combinator can state).
- Syntax route check not run by this lane (L-4; locked-form artifact verified per A6 accepted-pending-route at the controller's gate).

Lane uncertainties for the reviewer: Parser route not run by this lane (L-4: lanes never build; the route also rejects the locked surface per karda.md Verification note) — controller verifies per A6 at the r1/integration gate. Same-unit W5 pascard/adabasic artifacts sit in the shared unit directory and were observed before writing (L-1 note); every karda decision is grounded solely in the karda authorities — style guide KRD-01..19, locked fixture, Phase 8 LD-K1-K3, and CU-162/CU-164/CU-166/CU-084 karda precedents; the no-export posture matches CU-162/CU-166 karda independently of the siblings. Sibling postures differ (pascard placeholder-signer reject-all 'strictly stronger'; adabasic REJECT-all 'empty acceptance set') — controller may reconcile the unit story (KRD-18 near-miss pattern). CU-166 karda landed mid-session and was read as same-wave precedent. Reviewer may contest the deliberate non-rendering of an any-over-inputs kernel (operand would be fabricated).

## cardalog

- Voting purpose itself is inexpressible on the locked surface (no voting purpose constructor attested); purpose carried in header only — never swapped to spending_script, which would invert the source's gate.
- Input enumeration, per-input output resolution, nested value/map walk, and the quantity==1 test are recorded capability gaps (CLG-15); the expressible subset is empty — unlike CU-164 there is not even a signature leg to render (source reads no signer, validity bound, redeemer payload, or datum).
- Net acceptance relation: strictly stronger than the source — empty acceptance set; every context rejects including every context the source accepts (disclosed liveness loss, CLG-17).
- cs/tn stay uninstantiated deploy-time parameters; no currency-symbol/token-name literal carrier exists (pkh/1 is payment-key-hash only, LD-D4).
- Text-level mechanical checks only (ASCII, paren balance, forbidden-form scan, directive order); no compiler-level validation was permitted.

Lane uncertainties for the reviewer: 1) LIMITATIONS.md not written: the work order restricts this lane to exactly one artifact file, so the full gap record lives in the artifact header, following the same-repo W5 precedent CU-162 (which also has no unit LIMITATIONS.md); the controller owns unit-level reconciliation. 2) No parse/plan/check/build was run — the work order forbids it; the artifact is accepted-pending-route per A6 (recorded in header); the controller verifies. 3) Lane id spelled w5-cu-167-cardalog matching same-repo CU-162's W5 form; corpus practice is inconsistent (CU-143 zero-pads, the pascard/abas siblings differ) — controller may normalize. 4) The Plinth twin VotingPlinth.hs (sha256 755961a8…, recomputed, matches the sibling-cited value) is disclosed as a recorded variant, not translated — outside the row-pinned hash.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: the VOTING purpose (the source's sole endpoint): no voting combinator exists (the KRD-15(2) amendment keeps voting recorded), and registering a spending/rewardingValidator would swap the source's purpose (KRD-03).
- Unblocks at: R3 purposes (a voting combinator).
- Net acceptance relation: no entry is registered — the artifact accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2832 at the module span, 'this artifact applies none' (KRD-17 no-export posture). Blocking form (unchanged): the VOTING purpose (the source's sole endpoint): no voting combinator exists (the KRD-15(2) amendment keeps voting recorded), and registering a spending/rewardingValidator would swap the source's purpose (KRD-03). Unblocks at R3 purposes (a voting combinator). R4-P2 parameterization finding: the census operands cs/tn are byte-string identities (currency symbol + token name) with no frozen literal spelling (KRD-12/KRD-15(1)) — identity values are unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), and as byte strings they are also non-integer Data the unIData channel cannot consume; they remain named contract parameters.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2832 at the module span (this artifact applies none); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).
