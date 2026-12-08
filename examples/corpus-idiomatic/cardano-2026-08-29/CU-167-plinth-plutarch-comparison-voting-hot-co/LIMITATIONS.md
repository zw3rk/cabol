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

- Lane w3a (2026-12-07, Wave 3A FAITHFUL, ADDENDUM 13(3)): the retired-verb form (SpendsAssetAtLeast, refused with [PASC-EP-E011] since Wave 2) is replaced by a compositional rendering of the whole validator mkVotingValidator (Voting.hs:89-95). The ScriptInfo must be a voting purpose (the TVotingScript cast); the perror arm (Voting.hs:95); it takes every other purpose;  ; some transaction input must hold exactly one unit of the (cs, tn) committee credential NFT (panyInputHasNFT, Voting.hs:64-74; pfindTNEntry quantity == 1, Voting.hs:46-56). csData and tnData (Voting.hs:89-90); they are the currency symbol and the token name, the typed script parameters Cs: PolicyId and Tn: AssetName valued from the deployment sidecar r37-batteries/CU-167.params.json (the earlier token-name literal is gone). Every Tx.Inputs element is cast as a TxIn record and its Resolved field as a TxOut, and its (Cs, Tn) quantity is compared with 1 per input, so the source's per-input == 1 test is exact (the earlier sum narrowing and its fail-closed row FAILCLOSED-two-inputs-1-and-5 are gone: row acc-two-inputs-1-and-5 now accepts like the source). The voter payload and the redeemer are not read, like the source. Battery r37-batteries/CU-167.json value-proves 18 rows at default and -O1 with the pinned pluc: all 7 source-accepts are accepted (rows acc-input-holds-nft, acc-nft-second-input, acc-two-inputs-1-and-5, acc-nft-with-other-assets, acc-voter-drep-kind, acc-qty-1-in-two-inputs, acc-duplicate-currency-first-entry-holds-1) and all 11 source-rejects are rejected (rows rej-duplicate-currency-first-entry-holds-2, rej-no-nft, rej-qty-2, rej-qty-5-only, rej-wrong-token-name, rej-wrong-currency, rej-nft-only-in-reference-input, rej-nft-only-in-output, rej-nft-only-minted, rej-spend-purpose-twin, rej-mint-purpose-twin). No fail-open and no fail-closed row.
- The source reads a Value by pfindCSEntry and pfindTNEntry (Voting.hs:34-56); the artifact agrees on a Value that lists the same currency twice, which the ledger never builds (rows acc-duplicate-currency-first-entry-holds-1, rej-duplicate-currency-first-entry-holds-2).
- (retired form, superseded w3a) the r32 PARTIAL form used the retired verb with a sum narrowing (>= 1 and not >= 2); the r32 battery covered the pre-Wave-2 surface and is no longer a live claim.

## adabasic

- Wave 3c-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Voting VOTING CONTEXT Ctx` with `PARAMETER Cs AS PolicyId` and `PARAMETER Tn AS AssetName`) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 recorded gap is gone. Result: FAITHFUL, 22 battery rows (8 accept/accept, 14 reject/reject, 0 disclosed; approved pluc, default and -O1).
- The validator runs only for a voting ScriptInfo (Voting.hs:93-94) and every other purpose is rejected (Voting.hs:95); it accepts iff some transaction input carries exactly one unit of the (Cs, Tn) credential NFT (panyInputHasNFT, Voting.hs:64-74, with the quantity == 1 test at Voting.hs:52), read per input through `FOR EACH I IN Ctx.Inputs` and `IN_ASSET(I, Cs, Tn) = 1`.
- csData and tnData (Voting.hs:89-90) are the script parameters Cs and Tn, valued per instance from the `--params` sidecar; the voter payload and the redeemer are not read, like the source.
- Rows cover duplicate currency and duplicate token-name entries (first match decides, Voting.hs:34-56), reference inputs, outputs and mints (not counted, Voting.hs:82-83), and spending, minting and rewarding purpose twins (Voting.hs:95); every row is cited to Voting.hs lines and carries the original's verdict.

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
