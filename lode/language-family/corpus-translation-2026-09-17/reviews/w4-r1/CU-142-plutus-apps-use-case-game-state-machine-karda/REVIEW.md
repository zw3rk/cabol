# Senior review — W4 round 1 — CU-142-plutus-apps-use-case-game-state-machine × karda

- **Verdict: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true and the
  pre-lock route rejects, failure reproduced and logged below)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md); date 2026-09-28; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present: `git cat-file -t`
  → commit); W4 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.karda`
- **Corpus source of record:** `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/GameStateMachine.hs`
  under `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/`

## Six scored classes

### 1. Fidelity (blocking) — PASS

Source read in full (274 lines); sha256 verified by me:
`379c88ce361535611754df4b6a45b824497a7956f9dd7b369a417cc1decfa12a` — matches
the artifact header (`.karda:6`) and SOURCE.md:9. Every policy-bearing element
of the source's on-chain subject traces into the artifact header or LIMITATIONS:

| Source element | Evidence | Artifact record |
|---|---|---|
| MintToken arm: mint exactly 1 under mph/tn (:199), → Locked same secret, value unchanged (:198-205) | read | header :49-52; gameLogic comment :171-172; LIMITATIONS.md:66 |
| Guess arm guard checkGuess (:206-207) = datum digest equals `sha2_256` of clear guess (:176-177) | read | header :54-56, :88-92; LIMITATIONS.md:65 |
| one-unit token payment to recipient (:208; token = `Value.singleton mpsSymbol tn 1`, :152-153) | read | header :56-58; LIMITATIONS.md:67 |
| mint exactly 0 (:209, token moves, never re-minted) | read | header :58-59; LIMITATIONS.md:66 |
| `newValue = oldValue - takenOut` (:210) | read | header :59; LIMITATIONS.md:67 |
| Finished iff Ada part of newValue is zero (`Value.isZero . Ada.toValue . Ada.fromValue`, :213-215), else Locked nextSecret | read | header :60-63; LIMITATIONS.md:67 |
| isFinal Finished (:226-227) | read | header :63 |
| catch-all `_ -> Nothing` (:219) | read | header :47-48 |
| GameParam unused in validation (:189-190 note, `_` at :197) | read | header :27-31, :144-152; LIMITATIONS.md:72 |
| seed state `Initialised sym "guess" secret` (:251), token name literal | read | header :36-39, :43-45, :126-132 |
| mkStateMachine Nothing (:225) — no thread token | read | header :32-36, verified against OnChain.hs below |
| mintingPolicy forwarder (:240-241) — dual-purpose disclosure | read | header :112-124; LIMITATIONS.md:70 |

Claims I independently verified against the pinned repo:

- **"No signer or validity condition anywhere … verified by search"** (header
  :99-101): I ran `grep -rn -iE "signator|mustBeSignedBy|Interval|validity|PubKeyHash"`
  over the source — zero matches (exit 1). Confirmed. This is load-bearing: it
  removes the only partial-leg alternative (a signer/validity guard) that would
  make KRD-17(a) available, so fail-closed is forced, not lazy.
- **Library claims**: `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs`
  — `threadTokenValueInner = maybe (const mempty) …` (empty for `Nothing`,
  ~:63) and `mkStateMachine` machinery with `smCheck = \_ _ _ -> True` (~:85-92);
  `mkValidator` (~:117-145) re-locks the next state with
  `mustPayToTheScriptWithInlineDatum` (:141) and runs `checkScriptContext` over
  the transition's constraints (S4/S5), with the S3 zero-value final tail at
  :129-130 — exactly as the artifact header :66-71 and LIMITATIONS.md:68 cite.
  `plutus-ledger/src/Ledger/Typed/Scripts.hs:27-29` — `mkForwardingMintingPolicy`
  builds the policy purely from `Untyped.validatorHash`: the forwarder carries
  no authored conjunct, so the CU-084 spending-token reading the artifact takes
  is correct, and the purpose is not swapped (dual-purpose recording judged
  honest and correct; header :112-124).
- **Net acceptance relation** (header :108-110, LIMITATIONS.md:69): the body is
  the literal `0b` (`.karda:181`), so the artifact rejects every transaction —
  "strictly stronger" is accurate.
- **"The policy reads no datum field"** (header :137-138): the lambda body is
  only `0b`; nothing is read. Confirmed.

Non-blocking observation (fidelity): the `Eq GameState` instance with
`traceIfFalse "states not equal"` (:167-172) is not named in the karda section
(the adabasic sibling names it, LIMITATIONS.md:56). I verified the library's
on-chain `mkValidator` does not use state `Eq` — it checks outputs via
constraints — so the instance is off-chain client machinery, covered by the
artifact's wholesale off-chain disclosure (header :154-162); not a policy leg,
no limitations entry required.

### 2. Surface legality (blocking) — PASS

I extracted the artifact's entire non-comment code surface (grep -v '^\s*/',
dropping blanks) — exactly nine lines:

```
imports:`PlutusV3`GameStateV1;
gameLogic:{[tx;datum]
  0b
 };
compiledValidator:PlutusV3.spendingValidator[
  GameStateV1.GameState;
  gameLogic
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

This is precisely the four locked parts of KRD-03 in fixture order
(`test/family/locked_fc01/family_vesting_claim.karda:1-16`). A grep sweep for
pre-lock/foreign vocabulary (`%`, `plutus: v3`, `on Tag`, `ctx`, `sha256'`,
`where`, `MintsExactlyOne`, `AuthoritySpent`, `select`/`join`/`lookup[`/
`covers`/`0v`) matched only inside slash-comment prose — no code usage, no
cross-language leakage, no dossier algebra (KRD-13), no FC04-minting-forms +
v3-pragma composition (the artifact uses no minting forms at all — correct for
a no-entry forwarder). Comments are q slash form throughout (KRD-02); percent
comments, which the canonical FC01 example itself still uses
(`examples/family/contracts/FC01-vesting/karda/claim.karda:1`), are absent.

Two deliberate judgment calls, both sanctioned:

- **Constant `0b` body**: KRD-15(8) flags the constant-Boolean unconditional
  policy as "not attested in any locked source — confirm with review." I
  confirm it for this artifact: every acceptance leg is redeemer-carried
  (KRD-15(4)/(6) — the locked policy ABI is `[tx;datum]` only, per the fixture
  and KRD-04), hash-based (KRD-15(5)), or output/value/mint-based (KRD-15(5)/(6)),
  the two mint obligations contradict (exactly 1 vs exactly 0, :199 vs :209),
  and no signer/validity leg exists to hold partially — so KRD-17(b)
  fail-closed degenerates to the constant Boolean. Accepted prior-wave
  precedent is identical: CU-149 karda (W2 lane `w2-cu-149-karda`), same `0b`
  body, same net-relation sentence.
- **Imported, not declared, datum module**: `imports:`PlutusV3`GameStateV1;`
  matches the fixture, which likewise imports `VestingDatumV1` without
  declaring it (grep: no `VestingDatumV1` module file exists anywhere in-tree
  either). KRD-14 sanctions the imported-module form; CU-149 (`AuctionStateV1`)
  and CU-141 (`GameDatumV1`) follow it. `GameStateV1` exists nowhere in-tree —
  and the artifact itself discloses exactly that, honestly (see class 4).

### 3. Idiomaticity (quality) — PASS

The artifact is structurally line-for-line the accepted prior-wave family shape
(CU-149 karda, the closest same-repo state-machine sibling): A1 provenance
header → mapping → source transitions → inexpressible legs → net acceptance
relation → datum-module paragraph → validator-parameters paragraph → off-chain
disclosure → the four locked parts. `gameLogic` is lowerCamelCase (KRD-11); the
net-relation sentence is present (KRD-17's mandatory wording); the posture rung
is cited in-artifact (KRD-17(b), header :103-104). The canonical FC00–FC07
karda examples are pre-lock artifacts (`%` headers, no combinator) — the style
guide's two-layer rule (KRD-01) makes the locked fixture the idiomatic bar,
and this artifact meets it.

Non-blocking idiomaticity observations:

1. Lane id `w4-cu-0142-karda` (`.karda:11`) vs KRD-19(2)'s `wave-<unit-slug>-karda`
   spelling. The accepted W2 precedent CU-149 carries `w2-cu-149-karda` — the
   same drift — so this is a campaign-wide convention, not an artifact-specific
   deviation. No revise warranted; noted for the controller's style-guide
   reconciliation.
2. Purpose token `spending` (`.karda:8`) where three sibling languages of the
   unit record a dual token (SOURCE.md:26,32,44). The karda artifact's
   in-artifact disclosure is complete (header :112-124) and its token follows
   the CU-084 forwarder ruling, which I verified against the pinned repo
   (forwarder = pure hash-forwarding library code). Cross-language token
   harmonization is the controller's per-unit reconciliation item (KRD-18);
   the per-artifact recording is honest. No revise warranted.

### 4. Honesty (blocking) — PASS

Every claim I could test held; none overstated; no missing material limitation;
no fake verification data. Specifics beyond class 1:

- ~25 source line-citations in the header spot-checked against the source —
  all accurate (transition :191-219, arms :198-218, `_` :219, checkGuess
  :176-177, GameParam :72-77/:189-190, GameState :156-165, GameInput :180-186,
  mkValidator :229-231, typedValidator :233-238, mintingPolicy :240-241,
  client :243-244, lock :247-252, guess :255-263, covIdx :265-266, token
  :152-153, "guess" :251, mkStateMachine :225).
- The datum-module paragraph does not overstate the mirror: it discloses that
  `GameStateV1` declares a single tag-0 `secretHash` record, that the module
  owns the three-way tag distinction and the mph/tn payload shapes, that no
  byte-string field spelling is attested (CU-023 convention), and that the
  constructor-wrapped record is a forced deviation from the source's
  three-constructor sum (header :126-142, LIMITATIONS.md:71).
- LIMITATIONS.md:76 candidly flags: "grep found no datum-module files in-tree,
  so the module's byte-string field spelling is nominal until the integration
  gate installs it" — I reproduced that grep (no `GameStateV1` outside this
  unit). The limitation is disclosed, not hidden.
- The lane-uncertainties paragraph invites reviewer adjudication of the
  purpose token rather than silently choosing — the opposite of dishonesty.
- VERIFICATION.md's karda gate data is genuine — reproduced exactly (class 6).

### 5. License/provenance (blocking) — PASS

Header carries the complete A1 block: unit-id, corpus-row CC-0142, repo
IntersectMBO/plutus-apps, pin dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a, path,
source sha256 (verified), license Apache-2.0 (matches corpus row; permissive,
no A8 issue), purpose, base-commit 2c2700dcc… (verified present in the repo),
date 2026-09-28, lane w4-cu-0142-karda, reviewer `queued` — correct for a
round-1 artifact (the queued-plus-reviewer-id form is only for artifacts
already through an earlier round). SOURCE.md mirrors the same data.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the karda mechanical gate (command via
`_build/install/default/bin/karda`, exit 1, mechanical state
parse-rejected-route-prelock, first diagnostic line). I reproduced it myself:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Exit 1, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected
character` — identical to VERIFICATION.md:35 and to the style guide's
verification note for the locked fixture itself (pre-lock route rejecting
locked-surface forms at the base pin). A5/A6 satisfied.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: slash comments (KRD-02), the four-part skeleton
(KRD-03), the `[tx;datum]` policy ABI (KRD-04, fixture:3), two-arg
`exportValidator` registration (KRD-05), imported datum module referenced
qualified (KRD-14), Boolean atom result (KRD-07) with the constant-`0b`
degenerate combination confirmed by this review per KRD-15(8) and the accepted
CU-149 precedent; no unsanctioned construct appears. (b) The parse failure is
reproduced and logged (above, and in VERIFICATION.md).

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → `57320787c451853321759013463157a5a00fc473eb8f47f943a098858839d880` (matches the ask).
2. `shasum -a 256 <corpus source>` → `379c88ce361535611754df4b6a45b824497a7956f9dd7b369a417cc1decfa12a` (matches ask, artifact header :6, SOURCE.md:9).
3. Read the corpus source `GameStateMachine.hs` in full (274 lines).
4. Read the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
5. `grep -rn -iE "signator|mustBeSignedBy|Interval|validity|PubKeyHash"` over the source → no matches (exit 1) — confirms the artifact's no-signer/no-validity claim.
6. Read pinned-repo `StateMachine/OnChain.hs` :55-100 and :110-150, and `Ledger/Typed/Scripts.hs` :20-35 — library claims verified.
7. `grep -rn "GameStateV1"` across examples/, test/, src/, lode/ → no hits outside this unit; `grep -rln "VestingDatumV1"` → only the three locked_fc01 fixture files.
8. Pre-lock-form sweep grep over the artifact; full non-comment code extraction (nine lines, quoted above).
9. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic reproduced verbatim.
10. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → commit (base pin exists).
11. Read REVIEW-RUBRIC.md, sections/karda.md, the locked fixture, FC01-vesting karda claim, W3/W4 selection files (CU-141/CU-142 both W4; CU-135/138/149 prior waves), and the CU-149/CU-141 karda artifacts for precedent.

## What I did NOT check

- I did not build anything (`dune build`/`make` forbidden); the parse gate used
  the existing `_build/install/default/bin/karda` binary as-is.
- I did not read or rely on any campaign ledger (campaign.lock.json,
  catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl,
  STATUS.md) — hard law. Prior-wave acceptance of CU-149/CU-135/CU-138 rests on
  the ask's own framing of W1–W3 as accepted precedent context.
- I did not review the unit's four sibling-language artifacts (cabol, pascard,
  adabasic, cardalog) — out of scope for this per-artifact review; the
  cross-language purpose-token spread is flagged above for the controller.
- I could not verify the actual field spelling of the `GameStateV1` module —
  no such module exists in-tree at this pin; the artifact itself discloses the
  spelling as nominal pending the integration gate, and I audited that
  disclosure (honest) rather than the unverifiable module content.
- I did not execute the artifact's semantics — no locked-surface checker
  exists on the route at this base pin; that is exactly the
  accepted-pending-route posture being conferred.
- CU-141 karda is an unreviewed W4 sibling, not precedent; where the artifact
  cites "CU-141 precedent" I substituted the prior-wave authority (CU-149 W2,
  CU-135/138 W3, pilot CU-084/CU-201, CU-023) and verified the cited
  dispositions independently.

## Verdict

**ACCEPT** — zero blocking findings across all six rubric classes; two
non-blocking observations recorded for controller reconciliation (lane-id
spelling drift shared with accepted precedent; cross-language purpose-token
harmonization). a6_confirmed = true with the route rejection reproduced and
logged, so the artifact may be recorded accepted-pending-route.
