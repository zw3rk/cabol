# LIMITATIONS — CU-143-plutus-apps-use-case-governance

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- MINT arm fails closed: L9 per-asset mint equalities over the redeemer token-name list and zip(initialHolders, tns) holder payments are inexpressible (no runtime list scan, CBL-25; no arbitrary-Address payment probe)
- PROPOSE arm fails closed on the continuation's empty votes map (source 195)
- VOTE arm fails closed on the continuation's insert-vote map update (198, 202; CU-137 map gap)
- FINISH arm fails closed on the ayes count, requiredVotes threshold and conditional law update (205-206); continuation law field unchecked
- Token delivery expressed for PubKeyCredential recipients only; ScriptCredential rejects and staking credential is ignored (recorded strengthening vs mustPayToAddress 181)
- == 1 input census and FIRST-output datum reads are recorded strengthenings vs findOwnInput/any-output S5 semantics (OnChain.hs 118, V2.hs 63-74)
- Off-chain scope (schema/endpoints/contract/proposalContract/client/mkTokenName/GovError/covIdx) dropped per the on-chain subject rule
- Net acceptance relation: strictly stronger - every arm enforces its expressible prefix then rejects; non-spending purposes reject at the TAG 1 boundary

Lane uncertainties for the reviewer: 1. MintingPolicyHash's ToData instance lives in Plutus.V1.Ledger.Scripts, not vendored in the corpus tree (searched IntersectMBO/plutus@ c3077e3665ff and plutus-apps@ dbafa0ff) - the datum's mph field is read as raw 28 bytes per the accepted CU-142/CU-145 same-repo convention; under a Constr-wrapped encoding the bytes probes error and arms reject (fail-closed either way). TokenName/POSIXTime transparency was verified directly (vendored V1/Value.hs 154-170, V1/Time.hs 62-68). 2. Probe CALL table verified at working-tree HEAD (src/cps/transform.ml 3555-3658, helpers 994-1011), not the campaign base pin 2c2700dcc. 3. Parse NOT run - the work order forbids parsers/compilers; accepted-pending-route per A6; byte-level self-checks (no tabs, no trailing WS, ASCII-only, 9/9 EVALUATE, 28/28 IF, balanced bind arities, all CALL names in the dispatch table, single ACCEPT path, line-length ceiling matching CU-145's 76) ran and passed.

## pascard
- Lane l88 r27 (batch E1, verified centrally):
- RECORDED GAP: Vacuous fail-closed (corpus form rejects every source-accepted transition); located refusal, no artifact ships
- MintTokens honest guard MintTokensMintVotingTokensToHolders: one voting token to each initial holder plus the total mint (Governance.hs:186-191); no distribution spelling. [CAP:MINT] [CAP:LOOPS]
- AddVote honest guard AddVoteCastsVoteBeforeDeadline: token custody with in-window validity (Governance.hs:197-201); no custody spelling. [CAP:VALUE-SUM]
- ProposeChange honest guard ProposeChangePaysVotingTokenToOwner; FinishVoting honest guard FinishVotingTalliesVotesToLaw; empty-transition honest guard NoCheckTransitionExists. Nothing (Governance.hs:208). Catch-all S6: transition legs inexpressible; the corpus zero-placeholder form rejects every source-shaped input, so the unit refuses instead of shipping it. [CAP:VALUE-SUM] [CAP:LOOPS]
- Battery refs: CU-143.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-143.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- MintTokens mint+payment constraints (:187-191) unexpressible: mint accessors evidenced only under the canonical minting shell (W4 r1 F-1; CU-142 record), policy-symbol value construction barred (PAS-15(12)) - branch fails closed (PAS-19(b))
- ProposeChange voting-token custody payment (:194, ownsVotingToken :180-181) unexpressible (PAS-15(12)); voting==Nothing state gate has no variant datum form (PAS-15(3)) - fail closed [CAP:VALUE-SUM]
- AddVote token payment (:200) unexpressible (PAS-15(12)); lessThan(deadline-1) exclusive upper fence (:199, ValidityInterval.hs:78-82 first-hand verified) spells through EndsBefore (CU-135/136/138/145 recorded gap; CU-145 ruling bars Starts* stand-ins) plus PAS-15(11) arithmetic - fail closed [CAP:VALUE-SUM]
- FinishVoting (:204-206) carries mempty tx constraints; aye tally over votes map (:205), requiredVotes comparison and newLaw/oldLaw continuation write (:206) unexpressible (PAS-12/PAS-15(6)); voting==Just gate unexpressible (PAS-15(3)) - fail closed
- Check (:109) is a source-rejecting constructor (no transition arm; :208 catch-all -> pinned OnChain.hs S6); rendered as a fail-closed branch matching its rejection, kept in source order per PAS-18
- Whole policy fail-closed on the PAS-21(3)/CU-144 56-zero placeholder const signatory (not a source value): the artifact rejects every transaction - a disclosed liveness loss (CU-144/CU-145 posture)
- Datum GovState (:96-102) not decoded: no datum record declared (no expressible guard consumes a field; CU-142 rule); Maybe/map/byte-string/policy-hash field shapes unevidenced (PAS-15(3)/(8)/(10)); the machinery's required state decode has no input accessor (CU-087/CU-088 precedent) - artifact datum-blind [CAP:DATUM-NESTED] [CAP:INPUT-ENUM]
- Params baseTokenName/initialHolders/requiredVotes (:125-132) not relocated (would reshape GovState with configuration its fields lack; the CU-135/138/145/149 disposition, not CU-144 relocation); no address/token-name/threshold literal invented (A7)
- Forwarding minting policy (:223) is library machinery without an authored conjunct in this file: purpose stays spending (CU-084/CU-142 disposition), dual purpose disclosed in header, never swapped; single-program file (PAS-01)
- isFinal _ = False (:154), thread-token machinery (mkStateMachine Nothing :152; OnChain S2/S3/S5 continuation re-lock), getLaw (:113-114), mkTokenName (:171-172), endpoints/schema/client/proposalContract (:120-122, :167-168, :211-244) and covIdx/covIdx' (:258-262) are host plumbing or substrate code - untranslated (PAS-15(14), A7)
- Net acceptance relation against the source: strictly stronger - the artifact rejects every transaction; it accepts nothing the source accepts and nothing it rejects
- Parse gate NOT run (L-4/ask forbid builds/parsers; controller verifies): accepted-pending-route per A6; static checks run instead and passed - shasum of source matched 82638baf...c5626b, artifact sha256 a7b9795e...ffe56e3, 0 tabs, no trailing whitespace, code body free of foreign forms, 56-zero placeholder, constructor order vs :104-109

Lane uncertainties for the reviewer: Posture judgment flagged for senior review: W4 holds both dispositions for unguarded state-machine arms - CU-142 (bare-accept residuals; its Guess arm held a Sha256 core guard and its MintToken arm minted a value-less game token) vs CU-145/CU-144 (fail-closed). I applied the CU-145/CU-061 bar because governance's unguarded arms compound into the full authority chain (mint voting tokens -> propose -> vote -> law swap) with no separately-guarded downstream; the parallel karda sibling independently rendered the same reject-all relation. Parse NOT run (L-4/ask forbid parsers/builds; controller verifies); shell-2 route-register form is expected to parse but is accepted-pending-route (A6). Lane id w5-cu-0143-pascard follows the parallel karda sibling (w5-cu-0143-karda) and every accepted wave header, not PAS-21(2)'s literal 'wave-' spelling.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(signatory); 5-arm constr dispatch. Verdict battery pairs-3.json CU-143 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 19 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-143-plutus-apps-use-case-governance.abas` with [ABAS-E2279] at line 138 (the `DIM VotingMint AS Integer = Ctx.Mint` projection); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the MintTokens leg's mint-field access for the voting-value distribution per the line-1 header guard, which the DIM line itself names.
- All four policy legs are unshipped REJECT records (ABA-22 rung b record; nothing ships); source acceptance (record, not a claim) stated in the file's provenance comments.
- State datum (GovState :96-100 in the generic runner State pair) not decoded: no USES and no DIM; the Nothing/Just voting discrimination (:99) selecting ProposeChange vs AddVote/FinishVoting legs is unobservable (CU-142/CU-145 same-repo precedent).
- Redeemer payloads (MintTokens token-name list, ProposeChange owner/proposal, AddVote owner/token/vote) unreadable beyond constructor selection (ABA-20).
- MintTokens leg (:187-191): zip fold over initialHolders (:190), per-holder payment outputs (:189), zero-ada re-mint (:191) — traversal (ABA-13), value/payment predicates and the mint itself (ABA-20) unspellable.
- ProposeChange leg (:193-195): no-open-vote guard on Maybe voting unobservable; ownsVotingToken payment proof (:180-181) pre-lock (ABA-20); the Just (Voting proposal AssocMap.empty) state write (:195) gapped.
- AddVote leg (:197-202): AssocMap insert (:198) gapped (ABA-13); ownership proof pre-lock; the lessThan (votingDeadline p - 1) fence (:199) unspellable — operand inside the unreadable Voting payload, full validity interval unspelled (ABA-20), - 1 arithmetic gapped.
- FinishVoting leg (:204-206): aye count over the votes map (Sum foldMap :205; ABA-13), ayes >= requiredVotes threshold (:206, :130), and the law swap/vote clear (:206) all gapped.
- Check constructor (:109) is never constructed in the module, leaving the transition table without a Check row; its REJECT "check is not a machine input" matches the source's catch-all (:208) — equal, not stronger, on this input (grep-verified: single occurrence).
- Params (:125-132, makeLift :246) not relocated into a datum (ABA-24(3) declined per CU-145: datum position carries the runner State datum and recovery is nil); baseTokenName (:126) has no on-chain consumer (off-chain token naming :225 / mkTokenName :171-172 only); no placeholder consts exist on this surface (ABA-16/ABA-24(3)).
- Minting boundary (forwardingMintingPolicyHash :223; mustMintValue :191) has no locked spelling — non-spending purposes are a recorded gap (ABA-20); artifact built as spending, disclosed in the purpose header (CU-142 dual-purpose convention).
- Off-chain half (Schema :120-122; contract :211-226; proposalContract :229-244; client :167-168; covIdx :258-262) is client/compile plumbing with no on-chain counterpart — recorded, not silenced.
- Route evidence (lane 99 r27, prebuilt checker): check and compile (default, -O 1) all refuse with [ABAS-E2279] at line 136; no artifact is produced. The earlier "parse route not run" expectation is superseded — a compile claim is now made and measured: refusal.

Lane uncertainties for the reviewer: Parse route `dune exec adabasic -- parse` NOT run — the ask forbids parsers/compilers; the controller verifies. Locked-surface conformance is argued from the locked fixture, Phase 8 LD-A3/LD-A4, and accepted same-repo precedents CU-142/CU-145; like those cells it is expected to be rejected by today's pre-lock route (CU-145 recorded [ABAS-E2101] TARGET diagnostic), i.e. accepted-pending-route per A5/A6. Two source-spelling readings rest on standard plutus definitions outside the pinned file: ValidityInterval.lessThan as an exclusive upper bound, and on-chain enforcement of TxConstraints via the state-machine wrapper — the artifact describes them with the source's own wording rather than adjudicating internals. The minting half's forwarding-policy semantics (Scripts.forwardingMintingPolicyHash :223) are summarized, not re-derived. Reviewer token left 'queued' per ABA-24(1); lane id w5-cu-0143-adabasic per ABA-24(2); date 2026-09-29.

## karda

- No redeemer reaches a locked policy (KRD-15(4)/(6)): the five-input GovInput dispatch (:104-111) and the redeemer-carried owner, token name, vote and proposal payload have no carrier; one redeemer-blind body serves all inputs.
- Posture KRD-17(b) fail-closed: body is 0b; net acceptance relation strictly stronger - the artifact rejects every transaction, accepting nothing the source accepts and nothing it rejects.
- State discriminators (voting == Nothing :193 for ProposeChange, == Just :197/:204 for AddVote/FinishVoting, any :187 for MintTokens) are state+input dispatch with no in-policy dispatch; the arms' conditions contradict, so no single redeemer-blind condition set is sound.
- AddVote fence (Interval.lessThan over deadline - 1, :199; exclusive upper bound per pinned ValidityInterval.hs:78-82) contradicts the fence-free MintTokens/FinishVoting arms redeemer-blind, and needs an unsanctioned upper-bound validity view (KRD-15(5)); only tx[`validity;`from] is documented.
- Voting-token payment obligations (ownsVotingToken :180-181, applied :189-190/:194/:200) and the mint (mustMintValue :191) are output/mint views - unsanctioned (KRD-15(5)/(6)).
- FinishVoting tally (:205-206) needs datum-map traversal plus Params-carried requiredVotes - no sanctioned spelling; spelled alone unsound redeemer-blind (empty-map ProposeChange/MintTokens would fail it).
- The source states no signer condition anywhere (grep-verified over the pinned file); authorization rides the token-payment constraints, so there is no spellable signer guard to hold redeemer-blind (CU-142/CU-149 finding).
- Params (:125-132) has no locked construct; relocation declined per the CU-135/CU-138/CU-145/CU-149 disposition - recorded gap, no fabricated literal (KRD-12), no unresolved symbol.
- Datum stand-in GovStateV1: constrType tag 0 mirrors the flat three-field GovState record; field types (byte string, policy hash, Maybe/map nesting) have no attested locked spelling - implementation-contract gaps recorded; spends additionally require the constructor-wrapped record.
- Dead input constructor Check (:109) has no transition arm (catch-all :208; OnChain.hs:140) - translated nowhere.
- Minting side: the file ships no authored minting policy (grep-verified; only the hash :223); mustMintValue is a transition constraint enforced at spending (OnChain.hs:131/:139) - purpose stays spending, no minting entry stated (CU-084/CU-201/CU-142 posture).
- Off-chain machinery (schema :120-122, client :167-168, contract :210-226, proposalContract :229-244, covIdx :258-262) is Contract-monad host code with no locked-surface representation; only the on-chain validator subset is translated.
- Parse gate not run per the ask (controller verifies); locked-surface artifact expected to be rejected by the pre-lock route (A6 accepted-pending-route, style-guide verification note).

Lane uncertainties for the reviewer: Syntax route NOT run (ask forbids parsers/builds; controller verifies): locked-form conformance is by construction from the fixture skeleton and the accepted CU-138/CU-142/CU-145 shells; A6 accepted-pending-route verification belongs to the integration gate. GovStateV1's resolution from the installed module set is controller-owned; the 0b body is insensitive to it. The three datum field types (byte-string law, policy-hash mph, Maybe/map-nested voting) follow the CU-142/CU-145 implementation-contract convention; no module product is written by this lane. The lessThan reading is grounded in the pinned ValidityInterval.hs:78-82 (read this session); the Ledger/Typed/Scripts.hs forwarder record is cited via CU-142's dossier, not independently re-read. Lane id w5-cu-0143-karda follows the W4 unit-based precedent; reviewer token left queued.

## cardalog

- All four transition legs are CLG-17(b) fail-closed: eight declared-without-clauses carriers; net acceptance strictly stronger than the source — accepts nothing the source accepts, rejects everything.
- Mint-field read (mustMintValue, :191) has no locked relation (CU-108/CU-084/CU-137/CU-142 recorded reading).
- Exact voting-token payments (ownsVotingToken :181, used :189/:194/:200) have no attested output relation (CU-123/CU-135 declined-partial precedent).
- AddVote upper-bound fence lessThan(deadline-1) (:199) is not approximated with the lower-bound view (CU-145 Pay / CU-138 Redeem / CU-135 Bid / CU-123 NewBid record).
- Datum votes map (AssocMap TokenName Bool, :91) unenumerable (CLG-15; count/2 pre-lock only, CLG-11) — the aye guard rides aye_threshold_met/1.
- Continuation writes (voting opened :195, vote insert :198/:202, law flip/close :206) have no locked relation.
- Params: baseTokenName off-chain-only; initialHolders/requiredVolumes consumed only inside gapped guards — no datum relocation (trust model), no deployment relations (no-call-site posture), no fabricated literals.
- Minting half (forwarding MPS over the same validator, recorded :223) has no attested purpose head — recorded disposition; the spending entry is not a swap (pinned MonetaryPolicies.hs:41-46).
- Off-chain Schema/contract loop/proposalContract/covIdx/mkTokenName untranslated (CU-148 convention).
- Parse/build not run per the work order; artifact is accepted-pending-route (A6) pending controller verification.

Lane uncertainties for the reviewer: 1) nothing in code position is a corpus first — grounded as the CU-088/CU-027-recorded option vocabulary (CU-027's accepted header: 'spellable ... as the option nothing in the head') but no accepted .clog spells it; flagged in the artifact header for the reviewer. 2) governance_state_v1 is lane-declared (A6); no resolvable schema product at base. 3) Source is a V2 typed validator rendered on the locked plutus(v3) head path, per same-repo precedent CU-135/137/142/145. 4) My forwarding-MPS record cites the pinned V2 body (MonetaryPolicies.hs:41-46 — script-input presence check; the transition is NOT re-run), which is more precise than CU-142's doc-phrase reading of Typed.hs:128; both pinned records are cited. 5) FinishVoting carries no deadline fence on-chain in the source (mempty, :206); the artifact adds none. Parse/build NOT run (ask forbids); controller verifies.


## r34 battery appendix (lane 90 r31, recorded gap)

- Value battery r34-batteries/CU-143-plutus-apps-use-case-governance.prefail.log run against the pre-gap in-repo form: CLAIM-NOT-VERIFIED at default and -O1 (the gap proof; the pre-gap form rejected every spend (0b), including the unconstrained FinishVoting the source accepts).
- Converted form refuses: r34 battery r34-batteries/CU-143-plutus-apps-use-case-governance.log (expect_compiles false, refusal KARD-E2905 unknown function `GovernanceFinishVotingLaw`) CLAIM-VERIFIED; no artifact ships at check/compile default/-O1.
- Missing surface: datum-map traversal (vote tally) plus redeemer dispatch.
