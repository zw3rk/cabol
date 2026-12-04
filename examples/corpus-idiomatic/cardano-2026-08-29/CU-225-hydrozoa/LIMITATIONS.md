# LIMITATIONS — CU-225-hydrozoa

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- SEC multisig authentication (source 267-333: head peer-length + pairwise ed25519 over serialiseData(sec); coil sparse quorum) inexpressible — no list walk, length, or serialise-data on the surface; Vote arm ends in unconditional REJECT after the expressible prefix (fail-closed, CBL-28(b)): accepts nothing the source conditionally accepts.
- Tally linked-list contraction (per-input key/link ordering source 438-443, maxVote 633-650, residual-ADA floor 512-526, continuing output datum 517-548) needs per-input attribution; read-input-datum-field-* reaches only the first input at a hash — Tally arm ends in unconditional REJECT (fail-closed).
- No reference-script probe: the no-attached-reference-script output legs (source 353-355, 530-532, 621-623) are unenforced (weaker on all three).
- Treasury beacon VALUE legs (single headMp entry, CIP-67 prefix 01349900, qty 1, full name == sec.headId; source 229-243, 558-572) have no reference/spent-input value scan; replaced by holder-address census + datum-field reads (disclosed substitution).
- One-box bound spelled per name: co-spent boxes rejected by own-address census (stronger: also rejects foreign-head boxes the source admits), treasury by beacon-name value-spent==0 and treasury-address census, regime utxo by head-multisig-address census; a co-spent input carrying some OTHER headMp-named token is missed (weaker).
- disputeId extraction inverted: keyed from the regime datum with value-spent-of-asset(headMp, disputeId) >= 1 on the box (quantity-agnostic); input-asset-name reads do not exist (source 174 onlyNonAdaAsset).
- Abstain's continuing-output token preservation (source 614-616) unenforceable — no regime reference and no SEC in that arm to key the token name; only the ADA equality is spelled (weaker on the token leg).
- Treasury/regime located by first reference input at a pinned script hash carrying an inline datum, not token-keyed find; a foreign inline-datum UTxO parked ahead at those addresses would be misread (both directions disclosed).
- Unresolved-datum requirement spelled by the int unwrap of field 1 (deadlineVoting); a Resolved datum carries bytes there and aborts — an encoding-level, fail-closed substitute for the tag match (source 246-252, 575-579).
- tx-valid-from/to return effective endpoints (open bounds shifted 1 ms inward): one-tick fail-open versus the source's raw-bound comparisons on Vote's upper bound (source 261-265) and Tally's lower bound (498-505); non-finite bounds abort (matches the source's Finite-bound fail direction).
- Output-datum payload fields are read positionally without a constr-tag check (VoteDatum is single-constructor; the voteStatus sub-shapes ARE tag-checked by EVALUATE MATCHING).
- Deployment placeholders (CBL-30(3)): WS-OWN-HASH, WS-HEAD-POLICY, WS-TREASURY-SCRIPT, WS-HEAD-MULTISIG-SCRIPT (VALUE SPACES); unresolved placeholders fail closed on real transactions (any real 28-byte headMp mismatches the empty placeholder and the arm rejects). Plainly: the shipped Resolve arm still ACCEPTs contexts keyed to the empty placeholders themselves — those ACCEPTs are not source fidelity, since the source rejects every placeholder-keyed context. headId/commitment fixed widths X(32)/X(48) disclosed. — R4-P2 (2026-10-13): WS-HEAD-POLICY/WS-TREASURY-SCRIPT/WS-HEAD-MULTISIG-SCRIPT are other scripts' identities as configuration — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS; WS-OWN-HASH — this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the X(32)/X(48) width pins stand as artifact-level deviations; the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Net acceptance relation (CBL-28): Vote and Tally strictly stronger (accept nothing); Resolve is a RECORDED GAP — a source-accepting Resolve carries a real 28-byte headMp (own vote input with exactly one non-ADA asset under that headMp, source 553-554 onlyNonAdaAsset with headMp read off the own input's token policy; spent treasury input holding the CIP-67 head beacon, source 558-572), but the artifact compares the treasury datum headMp to the unresolved WS-HEAD-POLICY empty placeholder, so it ACCEPTs only placeholder-keyed contexts (which the source rejects) and REJECTs every source-accepting Resolve with "TREASURY DATUM MUST MATCH VOTE HEAD POLICY" (r4/r5 review: the r3 PARTIAL rested on an ADA-only own-input context the source rejects and on POLICY_P 70x28 own-input contexts the source also rejects via ResolveTreasurySpent, plus placeholder-keyed ACCEPTs that prove nothing about source fidelity; r5 battery puts the own input under _CU225_HEADMP 68x28 so expect_original = ACCEPT is genuinely source-supported). Non-blocking caveat: if WS-HEAD-POLICY were populated post-placeholder, the shipped Resolve arm still does not re-check the own-input token policy against the treasury headMp (source 584 ResolveTreasuryVoteMatch) — it would then ACCEPT even headMp-mismatched own-input contexts the source rejects (fail-open direction once deployed); as shipped with the empty placeholder it fails closed on every real context. Abstain exact on phase/signature/census/ADA/datum legs, weaker on the recorded gaps, stronger on the ==1 continuing-output census.

Lane uncertainties for the reviewer: 1) WS-HEAD-MULTISIG-SCRIPT pins the regime utxo's holder as the head multisig native-script address, taken from the off-chain fallback (RuleBasedRegimeUtxo.scala 18-19,79); the on-chain source locates the regime only by HRWT token, so the address pin is my deployment-constant reading of off-chain practice. 2) WS-HEAD-POLICY as a per-head deployment constant assumes Hydrozoa deploys one script set per head (the source discovers headMp from the box value at runtime); if cross-head sharing is intended this is an instance narrowing — disclosed in banner and limitations. 3) Commitment pinned X(48) (compressed G1, VoteState.scala 97-98) and headId X(32) (canonical token-name width) — fixed-width disclosures, fail-closed on divergence. 4) The CIP-67 beacon prefix 01349900 appears only in banner/comments; its enforcement legs are gapped, never approximated in code.

## pascard

- Lane l88 r27 (batch E5, verified centrally):
- RECORDED GAP: Fail-open (guard-free source-rejecting paths accept); located refusal, no artifact ships
- Abstain arm (constr 3) honest guard AbstainSpendsSingleAwaitingVoteBox: the AwaitingVote(peer) box state (:604-610), the single-box input bound (:591-601), and the continuing-output bundle (:611-631); all unread on the surface.
- Vote/Tally/Resolve arms (constr 0-2) fail closed on the nobody placeholder (disclosed liveness loss).
- Battery refs: CU-225.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-225.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- voteStatus variant (AwaitingVote/Voted/Abstain) flattened to record fields - no variant datum form (PAS-15(3)); no guard distinguishes Reserved from Open boxes [CAP:DATUM-NESTED]
- Voted payload dropped: KZG commitment is a ByteString outside the evidenced field-type register (PAS-15(10)); versionMinor Integer stays unread by any guard.
- VoteRedeemer payloads (sec, headMultisig, coilMultisig) unreachable - redeemer operands ride only predicate checks (PAS-13); SEC commitment/version evidence entirely absent
- Nested TallyRedeemer Continuing/Removed dropped - the Tally branch cannot pick the continuing input; nested positions 0/1 unrenderable, no outer ABI shift [CAP:DATUM-NESTED] [CAP:INPUT-ENUM]
- Vote/Tally/Resolve fail closed on the 56-zero const nobody (PAS-19(b)) - rejects all source-admitted steps on those redeemers: disclosed liveness loss
- Abstain residual fail-open: AwaitingVote discrimination, single-box bound (:591-601), and output value/address/ref-script/datum checks (:614-631) dropped - weaker than source within peer-signed abstentions
- No reference-input accessor: treasury beacon identity, take(4) == hex"01349900" CIP-67 test, Unresolved treasury datum headMp match, and regime disputeId match all unrenderable (PAS-15(6)/(12)) [CAP:REF-INPUT]
- verifyEd25519Signature + serialiseData head/coil multisig walkers (:270-333) unrenderable - no signature builtin, list type, loop, or function form (PAS-15(6)/(7)) [CAP:SECP] [CAP:LOOPS]
- Vote validity upper bound <= deadlineVoting (:261-265) unrenderable — the upper-bound view ships as EndsBefore over per-instance literals (CU-136 precedent); the bound lives in the unreachable treasury reference datum, so no literal is available to fence with (CU-007 recorded gap) [CAP:REF-INPUT]
- Tally validity start >= deadlineVoting (:498-505) dropped though in the StartsAtOrAfter family - deadline lives in the treasury reference datum; cross-UTxO state, not relocated (not a PAS-21(3) parameter)
- Input scans unrenderable: single-box token bound (:178-186, :448-456, :591-601) and exactly-two-inputs tally scan (:405-428) - no transaction-input accessor [CAP:INPUT-ENUM] [CAP:MINT]
- Continuing-output bundles unrenderable: residual-ADA arithmetic max(0, removed-fee) (:512-515), value/address equality, reference-script absence, output-datum content and maxVote precedence (:343-376, :517-532, :535-548, :633-650) - no output scan, Value ops, or output-datum read (PAS-12, PAS-15(11)/(12)) [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM] [CAP:ARITH] [CAP:REF-INPUT]
- key and link declared but never dereferenced - their only source uses are the dropped cross-UTxO and output-datum comparisons (CU-007 never-dereferenced precedent)
- maxVote precedence helper Voted > AwaitingVote > Abstain with versionMinor tiebreak (:633-650) dropped with the output-datum read it feeds; > comparison itself outside the evidenced operator surface
- Companion object compiledPlutusV3Program/script hash/address(n) (:654-671) not translated - host compilation and addressing, not on-chain policy (A7, PAS-15(14))
- Parse gate not run per the ask (no parser/builds); route-register shell 2 is expected to parse but the controller owns verification

Lane uncertainties for the reviewer: Whether Vote should keep SignedBy(Datum.peer) beside the fail-close placeholder: the source applies that demand only to AwaitingVote boxes, so its unconditional placement documents the Reserved leg rather than enforcing a state distinction; with nobody present it cannot change acceptance. Second, Tally's deadlineVoting lower fence reads inclusive (deadlineVoting <= fromTime, :498-505, the StartsAtOrAfter family per PAS-16) and could be datum-relocated, but I refused: it is cross-UTxO treasury state, not a validator parameter, and a copied field nothing binds would be client-trusted - a reviewer may prefer relocation with disclosure. Third, the flattened peer field's content for Open-phase boxes (whose source datum carries no peer) is undefined by the flattening; a reviewer could prefer a narrower record. Parse gate not run: the ask forbids running the parser; the controller owns it.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(peer), SignedBy(nobody); 4-arm constr dispatch. Verdict battery pairs-3.json CU-225 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 18 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 140 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Inputs projection the policy needs (DIM BallotBoxInputs AS Integer = Ctx.Inputs); the gap is vote/tally/resolve/abstain (reference inputs, commitment multisigs, value identity, and output datums) per the line-1 header guard.
- All four redeemer legs below are REJECT records: every leg needs reference inputs, input/output/value inspection, iteration, ed25519 crypto, byte-string prefix tests, value arithmetic, or datum-in-context access — none spellable on the locked surface (ABA-13/ABA-20). The source accepts a ratcheting Vote, a contracting Tally, a treasury-consuming Resolve, and a reserved-peer Abstain (record, not a claim). This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- No USES: VoteStatus constructor payloads cannot be carried by a stand-in record, so datum fields key/link/voteStatus are unobservable (CU-142/CU-145 precedent; ABA-03/ABA-20); the file's only DIM (line 140) is the refused Ctx.Inputs projection.
- Redeemer payload binding limited to top-level constructor selection: Vote's commitment block and both multisig lists, and Tally's nested Continuing/Removed sub-variants, are unselectable — both tally roles collapse into one REJECT message.
- Vote validity upper bound (deadlineVoting in the treasury reference datum) and Tally lower bound inexpressible: full validity interval named-but-unspelled (ABA-20, CU-089 precedent) and the deadline lives in an unreachable reference input; Ctx.ValidityStart deliberately unused rather than inventing a restated policy.
- Signer rungs (AwaitingVote peer :189-191, Abstain peer :604-610) dropped, not re-spelled: their keys sit in payloads this surface cannot decode; a substituted unconditional REQUIRE would misstate the source policy.
- maxVote precedence (Voted > AwaitingVote > Abstain, Voted pairs by higher versionMinor), key/link linked-list ordering, single-ballot-box token bounds, beacon-singleton identity and no-reference-script output rules are recorded as provenance text only, not executable checks.
- Companion RuleBasedTreasuryValidator module (cip67BeaconTokenPrefix, findRegimeReference) is outside the row's source file: disclosed in the header comments, not translated.
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 140; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: StandaloneEvacuationCommitmentOnchain field names are inferred from this file's own reads only (headId :242, versionMajor :337, versionMinor :196/:364, commitment :368); its defining module lies outside the pinned source path. The two imported helpers (cip67BeaconTokenPrefix, findRegimeReference, :7) live in RuleBasedTreasuryValidator, also outside the row's file; described only as used here. Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 140; no artifact ships. The file uses only fixture/authority forms (LD-A4 SELECT CASE/REJECT; ABA-05 termination via REJECT). Reviewer-facing question: Tally's nested Continuing/Removed sub-variants were deliberately not spelled as nested CASE (payload binding beyond LD-A4's bare REDEEMER is unattested); if the review reads LD-A4 as sanctioning nested selection, the single Tally REJECT could be split.

## karda

- No redeemer carrier on the locked surface (KRD-15(4)/(6)): the four DisputeRedeemer arms Vote/Tally/Resolve/Abstain (source :30-34, dispatched :165-166) never reach the policy; one redeemer-blind body serves all arms.
- The four arms contradict redeemer-blind (Vote :178-186 single-box vs Tally :405-434 two ballot inputs and Resolve :558-572 spent headMp-bearing treasury; Vote :361-372 Voted-output vs Abstain :626-629; Vote :261-265 upper fence vs Tally :498-505 lower fence on the same deadlineVoting; Abstain :604-610 peer signature vs Vote-from-Voted :192-198 none) - posture KRD-17(b) fail-closed, body 0b.
- Net acceptance relation: strictly stronger - the artifact rejects every transaction; it accepts nothing the source accepts and nothing it rejects.
- Input/reference-input/output traversal (ownRef identification :170, co-spend filters :178-186/:448-456, uniqueness counts :343-347/:517-526, address matches) unsanctioned (KRD-15(5)/(6)).
- Whole-Value algebra (onlyNonAdaAsset :174, containsCurrencySymbol, getLovelace, value sums/equality :512-526) unsanctioned (KRD-15(5)).
- ed25519 verification over serialiseData - head multisig :270-289 and sparse position-aligned coil quorum :301-333 - has no locked spelling (no crypto primitive).
- Validity upper bound (Vote :261-265) is not a documented view; Tally's inclusive lower fence (:498-505) is unreachable - its deadline lives in the treasury reference datum.
- CIP-67 beacon/regime prefixes (01349900/012be4e0, RuleBasedTreasuryScript.scala:135/:138) and token-name take(4) tests (:221/:239/:475/:567) need byte literals and take - none attested (KRD-12). — R4BS fix round 2 (2026-10-13): take is spellable now (bytes[`slice(datum`asset_name; 0; 4)] = "abcd" checks green, KRD-34 proposal); the hex prefix bytes still have no literal (0x6e66 refuses KARD-E2801; only quoted-string text operands exist). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Constructor dispatch on VoteStatus (phase ladder :188-206, maxVote :633-650) and RuleBasedTreasuryDatum (Unresolved checks :246-252/:485-490/:575-579) is pre-lock route only (KRD-15(4)); branching unsanctioned (KRD-07), so maxVote stays header contract.
- Integer arithmetic (residualAda = max(0, removed ADA - tx.fee), :512-515) unattested on the locked set.
- AwaitingVote signer membership (:191/:610) expressible in form but the peer key is a VoteStatus constructor payload with no module carrier and the leg is arm-specific - unsound redeemer-blind (CU-145 reasoning), deliberately not spelled.
- Reference-script-absent output checks (:353-355/:530-532/:621-623) and other-utxo inline-datum decodes (treasury :246-252/:485-490/:575-584, regime :256-257/:493-496) have no carrier.
- Datum module VoteDatumV1 record owns unattested field spellings (bare integers key/link, nested-sum field voteStatus) per the CU-144 convention; the module owns the VoteStatus tag distinction (declaration order VoteState.scala:84-87).
- Companion object DisputeResolutionScript (:654-671, compile/address machinery) and log traces (:158/:167/:379/:551/:587) are build/trace machinery, not translated as policy.
- Syntax check not run - the ask forbids running parsers/compilers (controller verifies); per the style guide's verification note the check route rejects the locked surface at the base commit anyway (A6 accepted-pending-route).

Lane uncertainties for the reviewer: Hash verified: shasum -a 256 on the pinned source file printed ae9623a377f97c7550b55ce78c12bd1597d6b19edbfbe6dd6c63b19643088878, matching the ask. VoteDatumV1 is named per the CU-142/CU-145 convention ('resolved from the installed module set like the fixture's VestingDatumV1'); no module file exists in-tree (repo search found only .karda artifacts referencing such modules), so module resolution is a product-library contract this lane could not verify. Bare-integer and nested-sum constrType field spellings are unattested (only PubKeyHash/POSIXTime attested); the record owns them per the CU-144 convention. maxVote is kept as header contract rather than a CU-088-style relocated-parameter projection because faithful rendering needs constructor dispatch and branching; a reviewer may prefer the projection form. Syntax check not run: the ask forbids running parsers/compilers (controller verifies; the check route rejects the locked surface at base anyway, A6 accepted-pending-route).

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. the vote/tally/resolve/abstain arms need reference inputs, multisig verification and output preservation with no locked form, so the pre-gap form rejected every source-shaped input including the peer-signed Abstain the source accepts (value-proven: r34 battery CU-225-hydrozoa.prefail, CLAIM-NOT-VERIFIED, default and -O1). The legs cannot be restored on the locked surface (no reference-input, crypto or output views); converted to the located KARD-E2905 refusal (AbstainPeerSignedAndOutputPreserved[tx;datum]), no artifact ships. Battery CU-225-hydrozoa.prefail value-proves the gap (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc) and battery CU-225-hydrozoa.json re-verifies the refusal (CLAIM-VERIFIED). The r31 PARTIAL classification (reject-only subset) is superseded.

## cardalog

- Whole-surface: artifact is accepted-pending-route (A6) - the locked fixture itself fails today's check route (HARNESS.md baseline 2026-09-22); no check/parse run in-lane (work order forbids builds/parsers; controller verifies).
- No redeemer-pattern clause heads on the locked surface (CLG-15): VoteRedeemer payload - StandaloneEvacuationCommitmentOnchain headId/versionMajor/versionMinor/commitment, headMultisig, coilMultisig - and the TallyRedeemer Continuing/Removed role choice are unreachable; recorded, not translated.
- Value/token scans (onlyNonAdaAsset, containsCurrencySymbol, single-ballot-box bounds; source 174-186, 405-434, 448-456, 558-572, 591-601) have no attested relation - carried, no-clause.
- Reference-input reads (treasury CIP-67-4937 beacon 214-243/468-492, regime HRWT datum 256-257/493-496) have no attested relation - carried.
- Inline-datum decode of non-spent inputs/outputs (treasury Unresolved datum; output VoteDatum equality checks 343-376, 535-548, 625-631) - head patterns reach only the spent datum - carried.
- ed25519 verification + serialiseData head/coil multisig (270-333) - no construct on this surface - carried.
- Vote deadlineVoting upper fence (261-265): upper-bound validity view unattested AND bound lives in the unreachable treasury reference datum - not approximated (CU-145 Pay-leg record).
- Tally deadlineVoting lower fence (498-505): spellable inclusive family per CLG-16 but its bound is unreachable - no fence spelled, carried.
- Residual-Ada/fee arithmetic and combined-token output equality (512-526) - no value-arithmetic/equality relation - carried.
- maxVote precedence (633-650) folded into the tally carrier's recorded policy; its only call site (537) is itself gapped.
- Address-equality checks (349, 408, 519, 617) and reference-script rejections (353-355, 530-532, 621-623) - no attested relations - carried.
- Posture (CLG-17b): all six clauses fail-closed via no-clause carriers; net acceptance relation STRONGER than source - nothing is accepted anywhere, including every context the source accepts; the two expressible signer fences are spelled but non-accepting (CU-145 Cancel-leg hybrid).
- Datum module vote_state_v1 is a lane-declared stand-in - no resolvable schema products at the campaign base commit (A6).
- Validator takes no deployment parameters and none were relocated (CLG-19.3): identity arrives via regime/treasury reference datums at runtime; beacon prefixes consumed only in gapped scans, so no constant fabricated.

Lane uncertainties for the reviewer: Constructor indices (Vote=0..Abstain=3; AwaitingVote=0/Voted=1/Abstain=2; Continuing=0/Removed=1) follow scalus derived ToData declaration order - the convention CU-008 recorded for scalus sources; not executed in-lane (work order forbids compiler runs). Source is a scalus PlutusV3 validator, so derived order is the natural encoding, but the controller/route owns confirmation. The Abstain output check uses find (first match) vs Vote's filter+uniqueness; both ride carriers, disclosed in the header. findRegimeReference/RuleBasedTreasuryScript.scala was read only to ground beacon prefixes (hex"01349900", hex"012be4e0") and helper semantics - that file is another row's target. Check-route behavior of the locked surface untested in-lane (controller verifies per A6).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #8: - Treasury/regime located by first reference input at a pinned script hash carrying an inline datum, not token-keyed find; a foreign inline-datum UTxO parked ahead at those addresses would be misread (both directions disclosed).
- pascard #7: - No reference-input accessor: treasury beacon identity, take(4) == hex"01349900" CIP-67 test, Unresolved treasury datum headMp match, and regime disputeId match all unrenderable (PAS-15(6)/(12))
- adabasic #1: - All four redeemer legs fail closed: every leg needs reference inputs, input/output/value inspection, iteration, ed25519 crypto, byte-string prefix tests, value arithmetic, or datum-in-context access — none spellable on the locked surface (ABA-13/ABA-20); net relation: artifact accepts nothing, strictly stronger than source.
- adabasic #4: - Vote validity upper bound (deadlineVoting in the treasury reference datum) and Tally lower bound inexpressible: full validity interval named-but-unspelled (ABA-20, CU-089 precedent) and the deadline lives in an unreachable reference input; Ctx.ValidityStart deliberately unused rather than inventing a restated policy.
- karda #4: - Input/reference-input/output traversal (ownRef identification :170, co-spend filters :178-186/:448-456, uniqueness counts :343-347/:517-526, address matches) unsanctioned (KRD-15(5)/(6)).
- cardalog #4: - Reference-input reads (treasury CIP-67-4937 beacon 214-243/468-492, regime HRWT datum 256-257/493-496) have no attested relation - carried.

Per-language terminal state of the class in this unit (ship-or-record,
WO-R4C-RI; the class = presence/count/fold over the reference-input set):

- cabol — census form LANDED this wave: presence/count
  `count-tx-reference-inputs` / `count-tx-reference-inputs-at-script`
  join the existing fold (`sum-reference-input-value-of-asset`), reads
  (`read-reference-input-datum-field-{int,bytes,data}`) and the
  token-keyed `SELECT ... REFERENCE-INPUT ... CONTAINING ASSET`
  selection (CBL-44 proposal; value-level tests in
  test/test_call_cps.ml). This artifact keeps its recorded posture and
  its bytes; the reference-input census legs of the bullets above are
  surface-expressible as of this landing, and every other named
  co-blocker stands as recorded.
- karda — census form LANDED this wave: the `reference_inputs`
  checked-view domain (KRD-31 proposal) —
  ``tx[`reference_inputs;`count_at(party)]``,
  ``tx[`reference_inputs;`lovelace_at(party)]``,
  ``tx[`reference_inputs;`asset_at(party;cs;tn)]``, and the party-less
  fold ``tx[`reference_inputs;`asset(cs;tn)]`` (read, never spent).
  Reference-input DATUM reads stay recorded (the datum views are
  outputs-only; unblocking: the datum-view extension over the
  reference side). This artifact keeps its recorded posture and its
  bytes; other named co-blockers stand as recorded.
- pascard — RECORDED: the missing form is a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`); the teaching fixture hard-codes
  the reference-input side empty (field 1 of
  `Sc_fixture.data_txinfo_stub`, src/kernel/sc_fixture.ml) and the
  shared kernel builder is outside a lane's ACL, so the form cannot be
  value-verified this wave. Unblocking: the fixture parameter
  (substrate item) plus the predicate-family extension.
- adabasic — RECORDED: ABA-08 pins context access to
  `Ctx.Signers`/`Ctx.ValidityStart`; the missing form is an ABA-25-family
  REQUIRE predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); the same shared
  Sc_fixture unblocking as pascard applies.
- cardalog — RECORDED: the missing form is the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.
