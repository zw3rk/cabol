# REVIEW — W4 round 1 — CU-145-plutus-apps-use-case-multisig-state-mach × karda

**Verdict: ACCEPT** (record accepted-pending-route: `a6_confirmed` is true and the current
pre-lock route rejects the artifact — rubric §5 / verdict law).

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction after
  the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); date 2026-09-28;
  campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4 review round 1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.karda`
  (219 lines) — sha256 verified below.
- Source of record: `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/MultiSigStateMachine.hs`
  under the corpus root — read in full (283 lines), sha256 verified below.
- Style authorities used: `sections/karda.md` (KRD-01..KRD-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda`, FC00–FC07 karda examples,
  PHASE8-DESIGN-ACTIONS.html (via the style guide's authority-line citations).

## Six rubric classes

1. **Fidelity (blocking): PASS.** Every policy-bearing element of the source's only
   on-chain subject — the `transition` (:194-238) compiled into `mkValidator` (:248-250)
   via `machine` (:242-246) — is traced in the artifact banner with accurate semantics:
   ProposePayment guard `isValidProposal` (:198, `Value.leq` at :165 — banner's
   "paymentAmount leq currentValue" reading checked against the call site), AddSignature
   double guard + `mustBeSignedBy` + `pk:pks` (:205-213, :207, :210), Cancel's
   `ValidityInterval.from deadline` fence (:215) and Holding return (:218), Pay's
   `proposalAccepted` threshold (:176-179, :223), `lessThan (deadline - 1)` (:225),
   `mustPayToAddress` (:228), value drop (:229), Ada-zero Finished/Holding selection
   (:232-234), and the `_ -> Nothing` catch-all (:238). Verified against my full source
   read. The dead-helper claim (proposalExpired :167-171, valuePreserved :181-186,
   valuePaid :188-192) is true: my repo-wide grep over `plutus-use-cases/src` finds zero
   callers (other modules only use the unrelated `valuePaidTo`), the export list
   (:20-30) ships none of them, and `test/Spec/MultiSigStateMachine.hs` has zero hits.
   The machinery claims check against the pinned library copy
   `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs`:
   `threadTokenValueInner = maybe (const mempty) …` at :74-75 (banner cites :73-75,
   including the pragma line — Nothing thread token adds no token), DatumType/RedeemerType
   wiring at :98-100, final-state zero check "S3" :130 (banner :129-130), inline-datum
   relock + "S5" :137-139, "S6" :140. The two deadline fences and their contradiction
   were verified against the actual on-chain checker,
   `plutus-tx-constraints/src/Ledger/Tx/Constraints/OnChain/V2.hs:81-84`:
   `toPlutusInterval interval \`contains\` txInfoValidRange` (tx validity ⊆ constraint
   interval), with `ValidityInterval.from` = [a,+∞] inclusive lower bound
   (ValidityInterval.hs:73-78) and `lessThan` = (-∞,a) exclusive upper bound
   (ValidityInterval.hs:80-86) — so Cancel needs txValidity ⊆ [deadline,∞) and Pay needs
   txValidity ⊆ (-∞,deadline-1), jointly unsatisfiable, exactly as the banner argues.
   No silent simplification: the fail-closed posture is the recorded KRD-17(b) rung with
   the net acceptance relation ("strictly stronger — rejects every transaction") stated
   in both the artifact banner (:137-139) and LIMITATIONS.md (karda section, line 63).
2. **Surface legality (blocking): PASS.** Every form in the artifact is sanctioned by the
   locked fixture: slash-comment header and body comments (fixture:1, KRD-02),
   `imports:\`PlutusV3\`MSStateV1;` (fixture:2 form, KRD-03), named pure policy lambda
   `multiSigStateMachineLogic:{[tx;datum] … 0b };` (fixture:3-7 shape; `0b` is a Boolean
   atom, KRD-04/KRD-12; reject-all is a permitted posture, KRD-17),
   `compiledValidator:PlutusV3.spendingValidator[MSStateV1.MSState; …]` (fixture:10-13),
   `PlutusV3.exportValidator[\`compiledValidator;compiledValidator];` (fixture:16,
   KRD-05). No pre-lock vocabulary (no percent comments, no `plutus: v3` preamble, no
   `on Tag:` dispatch, no traversal views, no identity literals — KRD-12 respected: no
   fabricated key hashes or thresholds). No cross-language leakage; non-ASCII/tab sweep
   clean. The route rejection is the pre-lock route state, not an artifact defect: the
   route rejects the locked fixture itself with the identical diagnostic (check run
   below). MSStateV1 follows the module-set convention — the fixture's own
   VestingDatumV1 and the accepted CU-144/CU-135/CU-138/CU-149 modules likewise have no
   in-repo declaration (resolution controller-owned).
3. **Idiomaticity (quality): PASS.** The artifact models the fixture's exact skeleton
   (header → imports → banner → lambda → combinator → export), names the policy in the
   family pattern (`multiSigStateMachineLogic` beside CU-138's `escrowLogic`, CU-142's
   `gameLogic`, CU-144's `multiSigLogic`, fixture's `claimLogic` — KRD-11), states the
   layer choice in the header ("translated onto the locked Karda surface in the
   CU-138/CU-142/CU-149 sense", KRD-01), and carries the CU-138/CU-142-style body
   comment stating what each arm would require and why the surface cannot hold it. No
   non-idiomatic-but-legal construct found; no deviation from accepted precedent.
   Declining the KRD-19(3) default Params relocation is disclosed in header and
   LIMITATIONS with a sound justification (relocation buys no enforceable check: every
   leg spelled alone is unsound redeemer-blind — the CU-138 refund-signer argument,
   which I verified exists at CU-138 `.karda:82-91`), and the distinguishing facts
   against CU-144's relocation (source datum was `()`, threshold expressible over tx
   signatories) are correctly stated.
4. **Honesty (blocking): PASS.** I audited every testable claim in SOURCE.md,
   LIMITATIONS.md (karda section + its uncertainties paragraph) and the artifact banner:
   both sha256s, ~30 source line citations, the dead helpers, the OnChain.hs citations,
   the CU-149 sealedBids coinage (`.karda:122`), the CU-135 HighestBid mirroring
   disposition (`.karda:28-29,111`), the CU-138 refund-signer precedent, the datum-module
   field-order claim, and the net acceptance relation (matches the actual `0b` body).
   Nothing is overstated — the artifact plainly claims less acceptance than the source.
   The lane's stated uncertainty (syntax route not run; controller verifies) is honest,
   and my reproduction confirms the recorded expectation.
5. **License/provenance (blocking): PASS.** Header carries all A1 fields with values
   matching the ask and the pinned file: unit-id, corpus-row CC-0145, repo
   IntersectMBO/plutus-apps, commit dbafa0ffdc1b…, source path, source sha256 (verified
   byte-for-byte), license Apache-2.0 (no GPL/AGPL hygiene issue), base commit
   2c2700dcc4b…, date 2026-09-28, lane w4-cu-0145-karda (matches the W1/W4 zero-padded
   convention and the CU-142 sibling), purpose spending (the source's only on-chain
   script is the state-machine spending validator; unlike CU-142 this file ships no
   minting forwarder — verified by my read), reviewer `queued` — correct for a
   first-round artifact.
6. **Parse evidence (blocking): PASS.** VERIFICATION.md (karda section, lines 31-35)
   records command, exit 1, mechanical state parse-rejected-route-prelock, first
   diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
   I reproduced the gate from `/Users/angerman/Projects/zw3rk/cabol` with the ask's
   exact command and got exit 1 with the identical diagnostic; the fixture reproduces
   the identical rejection, confirming the pre-lock route state (A6).

## A6 determination

`a6_confirmed = true`: every locked-surface form the artifact uses is
authority-sanctioned (fixture + KRD-01..KRD-19), and the parse failure is reproduced and
logged (VERIFICATION.md + this review's reproduction). Per the verdict law the artifact
is recorded accepted-pending-route.

## Findings

- **F1 (non-blocking nit, no correction required for ACCEPT):** banner line citing
  "(:71-78, :99" for the CollectingSignatures state — the constructor is at source
  :100 (line 99 is blank; verified by grep: 96 Holding, 100 CollectingSignatures, 102
  Finished). Off-by-one citation slip in a comment; no policy-bearing impact. All other
  line citations checked were exact.
- **F2 (non-blocking observation):** the inexpressible-legs paragraph's "no policy
  carrier" for the Cancel-fence deadline is compressed — the stand-in record does expose
  `paymentDeadline` as a field, so a syntactic carrier exists; the intended (and
  recorded) reasoning is that the deadline is meaningful only in the sum's
  CollectingSignatures branch, which the flattened single-tag record cannot
  discriminate, and that any single fence is unsound redeemer-blind because the
  adversary attaches the other redeemer. That full reasoning is present in the same
  paragraph and the datum-module paragraph, so the posture stands; a revise lane could
  clarify the sentence, but nothing verdict-relevant turns on it.
- **F3 (for the record, defends the artifact):** the pinned library docstring at
  `plutus-tx-constraints/src/Ledger/Tx/Constraints/TxConstraints.hs:343-344` inverts the
  actual on-chain containment direction; the on-chain code (OnChain/V2.hs:81-84) and the
  ValidityInterval test oracle (ValidityInterval.hs:40) both implement
  `interval contains txInfoValidRange`, the reading the artifact (and KRD-16's
  from-deadline → inclusive `>=` family) follows. The artifact followed the correct
  authority.

## Checks run (all executed 2026-09-28 in this session)

1. `shasum -a 256` on the pinned source and the artifact —
   `880bd40f879da21d39881f5ff9152ff61f2f462a7ed75d74673b54a9e6c76b85` and
   `208a2973fb05d077a1108792ee1ffb5707cd967c3fb2352d743d8053a6ee3d84` — both match the ask.
2. Full read of the pinned source (283 lines), the artifact (219 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, the locked fixture, CU-142/CU-144 (headers+bodies),
   CU-135/CU-138/CU-149 (headers + cited passages).
3. `grep -rn "proposalExpired\|valuePreserved\|valuePaid"` over
   `plutus-use-cases/src` and `test/Spec/MultiSigStateMachine.hs` in the pinned repo —
   zero callers; export list `:20-30` confirmed not shipping them.
4. OnChain.hs citation checks (sed/grep with line numbers) — :74-75, :98-100, :130,
   :137-140 all as cited.
5. Fence-semantics check: `sed -n '78,92p' OnChain/V2.hs` (contains-direction) and
   `sed -n '70,110p' ValidityInterval.hs` (from = inclusive [a,∞], lessThan = (-∞,a)).
6. Parse gate, from `/Users/angerman/Projects/zw3rk/cabol`:
   `./_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.karda`
   → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, exit 1 —
   matches VERIFICATION.md exactly.
7. Fixture control:
   `./_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → identical diagnostic, exit 1 (pre-lock route rejects the locked fixture itself).
8. `grep -rn "VestingDatumV1"` over src/karda + test (module-set convention) and
   `grep -rln "GameStateV1\|MultiSigDatumV1\|MSStateV1"` over src/ + test/ — no in-repo
   declarations; MSStateV1 treatment matches fixture/accepted precedent.
9. Non-ASCII/tab sweep of the artifact (LC_ALL=C grep) — 0 hits.
10. FC03 idiom spot-check (`examples/family/contracts/FC03-multisig-threshold/karda/port.karda:28-32`)
    — count idiom as cited by the style guide.

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the parse gate used the
  prebuilt `_build/install/default/bin/karda`, which existed and ran.
- I did not execute corpus code; corpus reads were text-only.
- I did not open or rely on any campaign ledger (campaign.lock.json, catalogue-map.jsonl,
  units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md); the corpus-row facts came
  from the ask and were hash-verified against the pinned file.
- I did not verify that the installed module set actually resolves MSStateV1 — that is
  controller-owned integration; note the locked fixture's own VestingDatumV1 is likewise
  unresolved in-repo, so no accepted artifact depends on in-repo resolution.
- I did not review the unit's four sibling-language artifacts or their LIMITATIONS
  claims (out of scope for this ask; only the karda lane was audited).
- I did not request or reconstruct the translator self-report (bias control, plan §9);
  the controller-assembled SOURCE.md/LIMITATIONS.md were audited as claims, not
  credited as proof.
