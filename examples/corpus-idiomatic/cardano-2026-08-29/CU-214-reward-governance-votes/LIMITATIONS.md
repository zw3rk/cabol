# LIMITATIONS — CU-214-reward-governance-votes

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Vote-presence lookup tx.votes[expectedVoter][govActionId] (index.pebble 14-15) is inexpressible: no votes probe in the shipped CALL catalogue (transform.ml:3608-3646), no map lookup (CU-137/CU-143 map gap), no whole-record Voter-key equality (CBL-25) — keyed fail-closed leg (CBL-28(b)): every claim rejects, including claims the source accepts. — R5 narrowing: the withdrawals census CALL "count-tx-withdrawals" EXISTS, so the gap is honestly the votes-side census CALL "count-tx-votes" (Unknown function; probe CAP-05). — R6: shipping the votes census alone would NOT close the claim — the expected-voter/action binding and the Voter-record keying stay unexpressed.
- Exactly-one-total-output (index.pebble 22) is inexpressible: no total output-count probe (only at-script/at-full-Address variants), no list length, no Address construction from a bare pkh — keyed fail-closed leg: every recovery rejects. — R4CL (2026-10-13) sharpening: the total-count half of this bullet LANDED as the `count-tx-inputs` / `count-tx-outputs` CALL probes (the list-length walk proper over txInfo.inputs/outputs — elements never inspected; a non-list field faults UnListData fail-closed; guard a datum-supplied index against the count before a value-of-nth-* read per CBL-32). The frozen artifact predates the probes and keeps its fail-closed leg (accepted row, goal §0.7); the row's remaining inexpressible forms for this leg are the own-input location by TxOutRef (input-list scan with whole-record equality) and the Address construction from a bare pkh.
- RecoverExpired destination leg is only partially expressible: value-paid-to-pubkey matches the source's payment-credential comparison but folds all outputs, not output[0]; dominated by the count gap's terminal reject.
- Fence corner: an OPEN Finite lower bound l compares l+1 > expiry under the closure-honoring verb where the source compares l > expiry; non-Finite bounds fault the verb = the source's finite() reject arm. Pinned driver sets a closed invalidBefore (recoverExpired.ts:63).
- Net acceptance relation: strictly stronger than the source — the artifact's acceptance set is empty; the source conditionally accepts reward claims and owner recoveries. No ACCEPT sentence exists (every arm terminates in a keyed REJECT).
- govActionId parameter is undeclared (its only consumer is the gapped lookup; CU-143/CU-063 'placeholder needs an expressible consumer' law); expiry/ownerPkh are disclosed deployment placeholders (numeric VALUE 0 / X(28) VALUE SPACES), unresolved states dominated by the terminal rejects. — R4-P2 (2026-10-13, R2 fix round — this bullet's derivation was missing from the round-1 mesh; derived per lane review): WS-EXPIRY/WS-OWNER-PKH (the bullet's expiry/ownerPkh) are external configuration (a deployment deadline and the reward owner's payment key hash; both feed live legs — the expiry fence at .cabol:267 and the owner-credential fold at :277) — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for these deployment-configuration placeholders — a sidecar value configures what the policy checks, never what the script IS; govActionId stays undeclared: its only consumer is the gapped vote lookup — a declared-but-unconsumed parameter adds sidecar obligation, not capability — the consumers are the recorded gaps, not the parameter channel. Named residual (govActionId component): dead-consumer; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- accepted-pending-route per A6: locked-form artifact; this lane ran no builds, parsers, or compilers per the work order — the controller verifies. Checks actually run here: shasum -a 256 of source (matches 6871382b...), Phase 8 HTML hash (matches 454ed2ab pin), and text hygiene (0 tabs/CRs, LOCK-conform columns, balanced IF/EVALUATE, 5 distinct REJECT literals).

Lane uncertainties for the reviewer: Reviewer-token is 'queued' per CBL-30(1); controller fills on ACCEPT. The unit's LIMITATIONS.md/SOURCE.md/VERIFICATION.md are controller-owned — this lane writes exactly one artifact file, so the full gap record lives inline in the banner; the limitations array here is the per-language record. Two W5 lane-id spellings coexist (CU-143 'w5-cu-0NNN-cabol' vs CU-063 'wave-<slug>-cabol'); I used the CBL-30(2) rule-text form. No ACCEPT sentence exists (CU-063 accept-nothing spelling, reasoned in banner against CU-143/145's vestigial ACCEPT — this contract's recoverExpired leg forbids the datum-required outer IF that hangs their ACCEPT).

## pascard

- Lane l88 r27 (batch E5, verified centrally):
- RECORDED GAP: Fail-open (guard-free source-rejecting paths accept); located refusal, no artifact ships
- RecoverExpired arm (constr 1) honest guard RecoverPaysSoleOutputToOwner: exactly one output (index.pebble:22) paying the owner credential (:23); outputs are unread on the surface.
- RecoverExpired keeps the StartsAfter fence with the disclosed one-tick class at an open bound equal to expiry; rewardVote arm (constr 0) fails closed on the unclaimable placeholder (disclosed liveness loss).
- Battery refs: CU-214.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-214.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- rewardVote vote-existence leg (tx.votes lookup by datum voter then govActionId, index.pebble:14-15): the votes map lies outside the evidenced TxInfo views (PAS-15(15), new); the arm fails closed, rejecting every transaction including source-valid voting claims (PAS-19(b), CU-143 posture) - strictly stronger on the whole rewardVote class, a disclosed liveness loss
- rewardVote datum-presence leg is subsumed by the reject-all gate. optionalDatum Some expectedVoter as Voter (index.pebble:11).
- recoverExpired exactly-one-output leg (index.pebble:22) dropped - output counting has no surface form (PAS-15(6)) [CAP:OUTPUT-SCAN]
- recoverExpired output-pays-ownerPkh leg (index.pebble:23) dropped - no output/address accessor (PAS-12, PAS-15(6)); the recover residual is fail-open in its output class after expiry [CAP:OUTPUT-SCAN]
- ValuePaidToAtLeast deliberately not repurposed for the owner-output leg: the source binds no amount (any value passes), so a fabricated minimum would swap the policy (CU-211 rule); ownerPkh is decode-only (CU-212 Price disposition)
- params expiry/ownerPkh relocate into the datum in source param order (PAS-21(3), CU-212 pattern) - instance/trust-model change: per-instance datum configuration instead of deployment constants
- govActionId: TxOutRef not carried - no TxOutRef/byte-string field type (PAS-15(10)); its only consumer is the gapped vote lookup
- datum record is the relocated three-field shape: source-shaped Voter datums reject at decode, so every arm — recoverExpired included — rejects source-shaped deposits at decode, and datum-less spends the source's recoverExpired accepts reject here (CU-212 consequence)
- Voter sum type unspellable (PAS-15(3)): expectedVoter: PaymentKeyHash carries the DRepKeyHash voter class only; the DRepScript class (fundContract.ts:40-46) rejects at decode (PAS-15(10)) [CAP:DATUM-NESTED]
- raw-vs-effective time bound: StartsAfter compares the effective lower bound while the source reads the raw finite bound - one-tick fail-open on open lower boundaries at exactly expiry; infinite bounds still reject via checked-bound evaluation (CU-211/CU-212 precedent)
- offchain drivers (fundContract.ts, deployRefScript.ts, emulated probes) not translated - host code, no procedures-as-effects (PAS-15(14))
- parse gate not run (forbidden by the ask): textual checks only - header key order, shell clause order, branch punctuation, 56-zero literal, forbidden-token sweep; the controller verifies (A5/A6); net acceptance relation vs source: neither weaker nor stronger (rewardVote arm strictly stronger; recoverExpired arm weaker on dropped output legs and the one-tick open-bound class, stronger on the datum class)

Lane uncertainties for the reviewer: (1) The exact Voter wire encoding (buildooor Voter.toData()) is not in the pinned repo and was not fetched (lane law) - the datum-class claims hold under any encoding because the relocated record shape differs from any Voter sum encoding. (2) The Pebble raw-bound vs isInclusive reading is cited from the CU-211/CU-212 sibling precedent (pebble @ 9f1ee2e prelude); this repo pins pebble-cli 0.1.4 (README.md:10,28) without vendoring prelude source, so I did not re-verify against this pin. (3) Parse gate NOT run - the ask forbids parsers/builds; StartsAfter support was confirmed by reading src/pascard/surface_bridge.ml:209, not by parsing. Shell-2 forms are all attested in accepted artifacts, so the artifact is expected to parse; accepted-pending-route until the controller verifies (A5/A6). (4) Fail-closed strength rests on the standing assumption that no key pair exists for the all-zero hash (CU-143/CU-144 precedent).
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(unclaimable), StartsAfter(expiry); 2-arm constr dispatch. Verdict battery pairs-3.json CU-214 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 14 contexts.

## adabasic

- tx-votes map access has no sanctioned projection (ABA-08/ABA-20): RewardVote's entire policy (:14-15) is unspellable; arm fails closed (ABA-22 rung b)
- output enumeration and output-payment predicate are unspellable (ABA-20; FC05 OUTPUT_PAID_TO pre-lock only): RecoverExpired's single-output count (:22) and owner credential pin (:23) gapped; arm fails closed after its expressible expiry-fence prefix (CU-006 Settle posture)
- Net acceptance relation (for unit LIMITATIONS.md): artifact accepts nothing; source accepts datum-named-vote spends and owner recoveries past expiry with one owner output; artifact strictly stronger than source; the one-tick open-bound divergence at t == expiry sits inside an arm that rejects regardless
- Instance/trust-model change disclosed (ABA-24(3)): parameters moved to output-datum configuration, and the recovery path - which reads no datum in the source (:20) - now requires the typed record decode
- Voter credential sum (CommitteeHotCredential | DRepCredential | StakePoolKeyHash) has no surface spelling beyond scalar key views (ABA-08-redeemer-key-view.abas); ExpectedVoter carried opaque and never read by policy
- VERIFICATION.md and LIMITATIONS.md not written by this lane (single-artifact lane law); their content is carried here for the controller; parse-route check not run (controller verifies)

Lane uncertainties for the reviewer: 1) Pebble tx.validityInterval.from.boundary.finite() openness handling is inferred from the Plutus ledger Bound+closedness shape the source mirrors; the artifact's disclosed one-tick divergence (open lower bound t == expiry passes the artifact's t+1ms normalization but fails the source) rests on that reading of the source's own expression (:21). 2) Stand-in module name RewardVotesParamsV1 was chosen without sibling-lane coordination (no CU-214 directory existed at write time); controller reconciles the unit's languages. 3) The parse route (dune exec adabasic -- parse) was NOT run - forbidden by this lane's ask; the artifact uses only fixture + LD-A3/LD-A4 sanctioned forms, so it falls under the accepted-pending-route checklist A5/A6 posture.

- Check and compile (default and -O1) refuse with [ABAS-E2286] at CU-214-reward-governance-votes.abas:86:6 (ledger diagnostic; r29 B4 record).

## karda

- rewardVote's entire policy - tx.votes voter->govActionId vote presence (index.pebble:14-15) - inexpressible: no votes view on the locked TxInfo (KRD-15(6)); keyed lookup is dossier algebra (KRD-13)
- recoverExpired's exactly-one-output count (index.pebble:22) and outputs[0].address.payment.hash() === ownerPkh (index.pebble:23) inexpressible: no output enumeration, indexed access, or address/payment-credential views (KRD-15(5)-(6))
- Redeemer dispatch (rewardVote=Constr 0 / recoverExpired=Constr 1) has no carrier (KRD-15(4)); one redeemer-blind body serves both entries (CU-212 convention)
- Datum-less recovery spending unattested (KRD-15(3)); the required-Just record decode is stronger than the source's datum-agnostic recovery arm (CU-212 precedent, disclosed)
- Validator params govActionId/expiry/ownerPkh relocated into the datum record (KRD-19(3)) - instance/trust-model change; drivers' bare-Voter funding datums (rewardVote.ts:40) no longer decode, so the artifact rejects the drivers' own txs on datum shape
- Posture KRD-17(b) fail-closed: 0b rejects every spend; net acceptance relation strictly stronger than the source (accepts nothing the source accepts and nothing it rejects)
- Open lower-bound tick: the documented view normalizes open t->t+1 while pebble's finite() reads the raw n ignoring isInclusive - the stated fence is one tick more permissive exactly at t==expiry (open class); moot under fail-closed; CU-211 deviation class
- Voter (V3 voter-credential sum, preludeTypesSrc.ts:85-95) and TxOutRef constrType field spellings unattested (fixture attests PubKeyHash/POSIXTime only) - product datum library implementation contract; gap recorded (CU-211/CU-212 precedent)
- Syntax route dune exec karda -- check NOT run (ask forbids parsers/compilers; controller verifies) - locked-form artifact is accepted-pending-route per A6, base-commit route rejects the locked fixture per the style guide's verification note

Lane uncertainties for the reviewer: I read the unit's sibling AdaBasic artifact during grounding; every material choice is independently grounded in karda authorities (style guide, CU-211/CU-212, Phase 8 authority, pebble prelude/compiler) - disclosed against L-1 lane independence for the controller to weigh. Syntax route not run (ask forbids parsers/compilers; controller verifies) - A6 accepted-pending-route at campaign base 2c2700dcc. Datum module named RewardVotesDatumV1 per the CU-212 karda convention (sibling used ParamsV1); controller may reconcile across the unit. expiry declared POSIXTime (unit-faithful per KRD-09; sibling used int) - karda attests no int field spelling. Pebble .finite() raw-n, isInclusive-ignoring semantics taken from the pebble compiler's own comments/test (expressifyVars.ts:730, compiler.rewardVoter.test.ts:31-35), not executed (read-only corpus). The voter-witness entailment of the vote leg is deliberately unspelled: not a source leg, and unspellable without forbidden Voter destructuring (KRD-04) or a datum flattening that mis-decodes the drivers' Voter datums.

## cardalog

- Vote-present check (src 14-15) unexpressed — no locked-surface relation reads tx.votes (repo-wide sweep of accepted .clog artifacts, this session); the rewardVote leg keeps only purpose + present datum + tag 0: net acceptance weaker than source (superset) on that leg — any datum-bearing reward-tagged spend passes where the source requires the datum-named voter's vote on the deployed gov action
- No signer check spelled anywhere — the source requires NO signature on either endpoint (wrongUserVote fails on datum-vs-voter mismatch, not signature); adding tx_signer would invent policy; hence no traversal_bound (LD-D2/CLG-13)
- Datum payload `as Voter` left as named ignore _ExpectedVoter; no datum module imported (no clause consumes a datum schema; CU-084/CU-213 posture) — presence is exact (just head rejects Nothing, as the source's Some destructure does), payload unconstrained as in the source runtime
- recoverExpired clock exact for finite closed lower bounds; one-tick fail-open on open lower bounds at exactly expiry (tx_validity_start maps open L→L+1; pebble .finite() reads raw n ignoring isInclusive — expressifyVars.ts:730, compiler.rewardVoter.test.ts:31-35); infinite bounds rejected on both sides (relation fails with no sentinel; .finite() asserts Finite)
- Exactly-one-output + owner-pays spelled as count(tx_output(_,_),N), N <= 1 + tx_output(Pkh,_) — exact on the attested tx_output payee semantics; count/2 and tx_output/2 are route-carried on the locked check route since the L2A aggregate landing (residual-closure 2026-10-05). r31: a second count over the raw ledger list (`tx_info_outputs/2` + `count(outputs_member/2) <= 1`) closes the script-output escape (r30 E7/E8); both counts reject script-credential outputs.
- govActionId has no cardalog call site (gapped consumer; CU-213 posture); expiry/1 and owner_pkh/1 are clauseless deployment placeholders — unsatisfiable until deployment instantiates them; constants.ts pins one deployed application (b11527fb…:0 / 1777507200000 / 7f0e0f6f…) but literals are deliberately not fabricated (CU-212)
- The count/tx_output aggregate form checks on the base route (CLG-21 + the L2A landing; re-gated at the L2A HEAD, exit 0 — see VERIFICATION); lowering remains accepted-pending-route per A6 (`cardalog compile` refuses locked modules)
- Check route NOT run — the ask forbids parsers/compilers (L-4; controller verifies); text-level sanity only: paren balance 0, no tabs, 22 directives, expected clause finals (python scan, this session)
- LIMITATIONS.md/SOURCE.md/VERIFICATION.md not written — controller-owned (plan A2/A10); this self-report is the lane's contribution

Lane uncertainties for the reviewer: (1) `as Voter` runtime semantics inferred: canCastTo.ts:35-46 admits data→struct casts statically and TirCompiler/IR contain no cast-lowering emission (grep this session); payload's only on-chain use is data-equality map lookup — if a pebble release emitted a shape assert on cast, the just(_) head would be weaker on payload shape. (2) Optional→bool truthiness for `assert lookup(...)` grounded in canCastTo.ts:57-62 (Optional admitted as bool), not in emitted code. (3) `N <= 1` (variable left, literal right) is attested in accepted artifacts (sweep: 'amount <= vested', 'duration <= 0') though CLG-11 examples show literal-left; same infix form. (4) Lane id w5-cu-0214-cardalog and date 2026-09-29 not pinned by the ask — taken from the observed W5 convention (CU-143/CU-064/CU-159/CU-064 headers) and CLG-19.2. Source sha256 re-verified this session: shasum -a 256 → 6871382ba2…a4a00, matches the ask.

Controller unit-level reconciliation (T-31 final review, 2026-09-30 — discharges the w5-r1 O-2 open item): the unit's five languages disclose two per-leg posture splits, each individually sanctioned by its own language's ladder and recorded per cell; this note records the controller's unit-level endorsement of those choices and their trade-off, so the registry describes one reviewed unit. (1) rewardVote leg: cabol/pascard/adabasic/karda fail closed (a reward is paid only with verifiable vote evidence; unverifiable reward legs reject — liveness loss, disclosed per cell), while cardalog accepts on the reward tag plus present datum alone (CLG-17(a) expressible-subset rung, .clog:201-208; its header and LIMITATIONS:63 disclose that any datum-bearing reward-tagged spend passes, and the deployment relations are clauseless as shipped). The cardalog rung buys liveness of the reward path at the cost of vote-evidence enforcement; the other four buy evidence at the cost of liveness. Both directions are accurate for their own artifacts; neither is silent. (2) recoverExpired output legs: cabol/adabasic/karda fail closed (sweeping the expired deposit without owner evidence would authorize theft — their explicit unsoundness arguments), while pascard's residual after expiry is fail-open in its output class (.pascard:68-77, LIMITATIONS:24). Endorsed as discretionary per-ladder choices with the security/liveness trade-off on the unit record; harmonization to fail-closed remains available to any future revise, and the net-relation sentences of all five cells are individually accurate (verified by the T-31 consistency review).

## R4-MO map-operations posture (2026-10-13, lane R4MO)

- The votes residual STANDS: tx.votes (TxInfo field 12) has no keyed view
  in the shipped CALL catalogue, and the R4-MO keyed datum-map probes do
  not reach it — the voter->govActionId vote-presence lookup needs a
  votes-view probe design that constructs/compares the Voter and
  GovActionId Constr key shapes (the withdrawals-probe pattern: the view
  owns the wire shapes), which is future context-view work.
- Unblocking condition: a votes view in the CALL catalogue with pinned
  Voter/GovActionId key spellings (the cabol analogue of the unsanctioned
  karda KRD-15(6) views); the map-operations class' datum-map carrier
  (MAP-OF declarations + keyed probes) is landed and does not by itself
  expose the context votes field.
- r7 (lane 91, B4/CLOG-E3013): artifact re-expressed — expiry/1 and owner_pkh/1 moved from clauseless deployment relations to declared-with-explicitly-empty-clause (literal heads where the out-mode call sites need a producer); :- param refuses at lowering (CLOG-LOCKED-ROUTE), so the empty clause is the compilable form. The guarded legs reject loudly with unchanged verdicts; the byte-freeze stands for everything else in this artifact.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=10 accepts=2/2 rejects=6/8 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-214-reward-governance-votes_battery.py.
- Disclosure: recover leg exact; reward leg votes-check gapped (disclosed); open-lower tick disclosed.

## r31 (lane 94, review r30 B5)
- Class: PARTIAL, rows=18 accepts=4/4 rejects=10/14 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-214-reward-governance-votes_battery.py.
- Disclosure: reward leg votes-check gapped (disclosed, 3 rows); open-lower tick disclosed (1 row).
- Rewrite: the r30 E7/E8 over-accept (owner output + script output accepted) is
  closed — the recover leg adds a second count over the raw ledger outputs list
  (`tx_info_outputs/2` + `count(outputs_member/2) <= 1`), which script-credential
  outputs cannot escape; the per-output-existential count is unchanged. All four
  script-output rows now reject at both levels.

## r32 (lane 94, review r31 B2)
- Class: PARTIAL, rows=18 accepts=3/4 rejects=14/14 dflt_o1_agree=True.
- Rewrite: the rewardVote leg is dropped (no tag-0 clause) — the votes-present check
  (index.pebble:14-15) is inexpressible (no locked-surface relation reads tx.votes;
  CAP-TX-VOTES, E3008) and the r31 subset clause accepted 3 rows the source rejects.
  Row 1 (source ACCEPT) is a disclosed under-accept; rows 2-5 reject on both sides.
- The recoverExpired clock is exact via the recover_lower_bound/2 raw-bound helper
  (finite raw bound, open or closed; non-finite fails fail-closed as .finite() aborts),
  closing the r31 open-lower-at-expiry disclosed tick (row 8 now rejects on both sides).
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The votes-map double lookup and the single-owner-output legs are unspellable on the locked surface; the stated expiry require is kept verbatim in the converted body but the unit refuses as a whole. Battery CU-214-reward-governance-votes.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-214-reward-governance-votes.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 RewardVotesMapApprovesProposal).
