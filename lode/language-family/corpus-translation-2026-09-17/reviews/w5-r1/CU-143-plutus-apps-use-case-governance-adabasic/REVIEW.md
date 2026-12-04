# Senior review — CU-143-plutus-apps-use-case-governance × adabasic (W5 r1)

- **Verdict: ACCEPT** — recorded **accepted-pending-route** per the verdict law
  (a6_confirmed is true and the pre-lock route rejects).
- **a6_confirmed: true** — every locked-surface form in the artifact is
  authority-sanctioned (fixture + Phase 8 LD-A3/LD-A4 + style guide), and the
  parse failure is reproduced by this reviewer and logged in VERIFICATION.md.
- Zero blocking findings in all six rubric classes for the adabasic artifact.
  One non-blocking companion observation for the controller (O-1, §7).

**Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction (CLAUDE.md) after the Kimi allowance was exhausted;
date 2026-09-29; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
W5 review round 1 (campaign plan T-21). Reviewer is not the author lane.

---

## 1. Hashes and mechanical gate (rubric class 6 — parse evidence)

Commands run by this reviewer, from `/Users/angerman/Projects/zw3rk/cabol`:

1. `shasum -a 256` on the artifact:
   `f1ea34048e7f3473fa6fb9418847f5e21bce78c902e1ae1bb10bcb9f78ab80cd` — matches
   the sha256 named in the review ask exactly.
2. `shasum -a 256` on the pinned corpus source
   (`…/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Governance.hs`):
   `82638baf1c9ee8df732e1194984577bb4091e48b8b0d57117c169caf53c5626b` — matches
   the corpus row's expected sha256 and the artifact header's `source-sha256`
   (`.abas:6`) and SOURCE.md:9.
3. Parse gate, exactly as the ask names it:
   `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.abas`
   → output
   `…/CU-143-plutus-apps-use-case-governance.abas:117:1: [ABAS-E2101] TARGET requires a dotted target name`,
   **exit 1**. VERIFICATION.md:25-28 records the same command form, exit 1,
   mechanical state `parse-rejected-route-prelock`, and the same first
   diagnostic (theirs truncates at "TARGET requires"; mine is the full line —
   same diagnostic). Reproduced and logged ⇒ A5/A6 satisfied.
4. Control for A6 (rejection is the locked surface, not an unsanctioned
   construct): `_build/install/default/bin/adabasic parse
   test/family/locked_fc01/family_vesting_claim.abas` →
   `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET
   requires a dotted target name`, exit 1 — the locked fixture itself fails
   with the identical diagnostic on its `TARGET PlutusV3` line; the artifact's
   117:1 is its own `TARGET PlutusV3` line (`.abas:117`). Fixture sha256
   re-verified: `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
   matching the style guide's tier-1 pin.
5. Hygiene: `grep -c $'\t'` → 0; `grep -n ' $'` → no matches; `LC_ALL=C grep -n
   '[^ -~]'` → no matches. No tabs, no trailing whitespace, ASCII-only.

**Class 6 verdict: pass.**

## 2. Fidelity (rubric class 1 — blocking)

Source read in full by this reviewer (263 lines, sha256 verified above). The
on-chain subject is the state-machine runner: `mkValidator` (:156-158) over
`machine` (:152-154) — `SM.mkStateMachine Nothing (transition params) isFinal`,
`isFinal _ = False` — with datum `GovState {law, mph, voting :: Maybe Voting}`
(:96-100), `Voting {proposal, votes :: AssocMap.Map TokenName Bool}` (:89-92),
redeemer `GovInput = MintTokens [TokenName] | ProposeChange Address Proposal |
AddVote Address TokenName Bool | FinishVoting | Check` (:104-109), `transition`
(:185-208), catch-all `_ -> Nothing` (:208).

- **Constructor census complete and in source order.** The artifact's SELECT
  CASE carries all five constructors in the source's declaration order —
  MintTokens (`.abas:123`), ProposeChange (`.abas:129`), AddVote (`.abas:134`),
  FinishVoting (`.abas:139`), Check (`.abas:144`) — plus CASE ELSE (`.abas:150`)
  for decode-failure shapes (source `unstableMakeIsData ''GovInput` :255 and
  the catch-all :208, both correctly cited in the arm's comment). Nothing
  dropped, nothing reordered, nothing invented.
- **Every leg's guards, constraints and state-writes are recorded as gaps with
  correct line citations** (LIMITATIONS.md:42-45; artifact provenance comments
  `.abas:65-97`): MintTokens zip-fold/pay/re-mint (:187-191 — `votingValue`
  :175-177, per-holder payment :189, `mustMintValue (Value.noAdaValue total)`
  :191); ProposeChange's `voting == Nothing` gate (:193),
  `ownsVotingToken` (:180-181) and the `Just (Voting proposal
  AssocMap.empty)` write (:195); AddVote's `AssocMap.insert` (:198), ownership
  proof (:200) and `Interval.lessThan (votingDeadline p - 1)` (:199);
  FinishVoting's `Sum ayes` foldMap (:205), `ayes >= requiredVotes` (:206) and
  the law swap / vote clear (:206). Each citation was checked against the
  source read; all are accurate.
- **Check arm is honest about being equal, not stronger.** `Check` appears
  exactly once in the pinned source (grep run by this reviewer: line 109, the
  constructor; no transition leg; catch-all :208 refuses it on every state) —
  LIMITATIONS.md:46's "grep-verified: single occurrence" claim reproduced. The
  arm's comment (`.abas:145-148`) records the same.
- **Params non-relocation is grounded.** `Params {baseTokenName,
  initialHolders, requiredVotes}` (:125-132, `makeLift` :246) are validator
  parameters; the artifact records (`.abas:49-63`, LIMITATIONS.md:47) that the
  ABA-24(3) datum relocation recovers nothing because the datum position
  carries the runner's `State` datum whose shape is itself unspellable, that
  `baseTokenName` has no on-chain consumer (verified: it is consumed only at
  :225 via `mkTokenName` :171-172, both inside the off-chain `initLaw`
  endpoint), and that no placeholder literal exists on this surface (ABA-16
  open decision). No literal fabricated.
- **Dual purpose recorded, not swapped.** The module runs at two ledger
  boundaries (voting tokens minted under `Scripts.forwardingMintingPolicyHash`
  of this validator, :223; `mustMintValue` :191); the header discloses
  `purpose: spending/minting (dual-purpose; built as spending)` (`.abas:8`) —
  the verbatim convention of the accepted same-repo precedent CU-142
  (`CU-142-…game-state-machine.abas:8`, W4 r1 ACCEPT) — and LIMITATIONS.md:48
  records the minting half as an ABA-20 gap. Judged on the recording per the
  review ask; the recording is complete.
- **Net acceptance relation stated as ABA-22 requires.** Artifact `.abas:105-114`
  and LIMITATIONS.md:39: the validator accepts nothing — strictly stronger than
  the source, fail-closed per ABA-22 rung (b), with the per-leg reasoning that
  accepting would authorize unverified token distribution / an unproven vote
  open / an unfenced vote / an untallied law swap (`.abas:65-93`). This is the
  exact posture of the accepted CU-145 adabasic precedent (W4 r1 ACCEPT,
  reject-all ladder).
- **No policy-bearing expressible content was silently simplified.** The only
  source signer/time/value machinery (ownsVotingToken, validityTimeRange,
  value arithmetic) is all in the gapped classes; the source states no direct
  signer condition anywhere (consistent with the karda lane's grep, and with my
  own read), so no spellable signer guard was dropped.

**Class 1 verdict: pass.**

## 3. Surface legality (rubric class 2 — blocking)

Forms used by the artifact, each with its sanction:

| Form (artifact line) | Sanction |
|---|---|
| `'` comment lines (`.abas:1-114`) | fixture `family_vesting_claim.abas:9`; LD-A3 |
| `CONTRACT FamilyPlutusAppsGovernance` (`.abas:116`) | fixture :1; ABA-01/ABA-17 |
| `TARGET PlutusV3` (`.abas:117`) | fixture :2; ABA-03 (not the pre-lock dotted spelling) |
| `VALIDATOR Machine` + `    SPENDING CONTEXT Ctx` (`.abas:119-120`) | fixture :5-6; ABA-04; LD-A3 (only SPENDING sanctioned) |
| `SELECT CASE REDEEMER` … `END SELECT` (`.abas:122-154`) | LD-A4 supplemental form, verified verbatim in `PHASE8-DESIGN-ACTIONS.html` (grep output: `SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT`); ABA-12 |
| bare constructor `CASE <Name>` arms | LD-A4 shape (redeemer binding beyond bare constructor names is the ABA-20 gap — none used) |
| `REJECT "quoted message"` (`.abas:128,133,138,143,149,153`) | LD-A4 supplemental example; ABA-06 |
| `END VALIDATOR` / `END CONTRACT` (`.abas:155-156`) | fixture :14-15 |

- No `USES` / no `DIM`: ABA-01 marks `USES`* (zero or more); datum decoding is
  only required when a guard consumes it — here the datum-blind posture is the
  recorded CU-142/CU-145 same-repo convention, and CU-145's accepted artifact
  (`CU-145-…multisig-state-mach.abas:101-105`) has the identical shape.
- Absence check against the ABA-20 unsanctioned table, actually run:
  `grep -nE "WITH|MATCH|WHEN |TRANSACTION_|MINTING|CERTIFYING|REWARDING|VOTING|PROPOSING|CONST |TYPE |ENUM|CHOICE|FOR EACH|WHILE|DO |UP TO|OUTPUT_PAID_TO|VALUE_PAID_TO|Covers|SHA2_256_EQ|AND|OR |ELSE REJECT|MintsExactlyOne|AuthoritySpent|USES|DIM |REQUIRE|ACCEPT|GOTO|REM " <artifact>`
  → exactly two hits: `.abas:41` (a provenance *comment* stating "no USES and
  no DIM" — not code) and `.abas:119` (`VALIDATOR Machine`, a substring
  false-positive of the `OR ` alternative inside "VALIDAT|OR|"). No
  unsanctioned form in code position; also confirms zero `REQUIRE` and zero
  `ACCEPT` in the file — the reject-all posture is byte-level true.
- The wave-relevant FC04 minting-shell hazard does not apply: the artifact
  contains no `Context.Tx.MintsExactlyOne` / `Context.Tx.AuthoritySpent` and
  no minting shell of any kind — it is spending-only.
- ABA-05 (every path terminates explicitly): every CASE arm terminates in a
  `REJECT`. No empty body, no fall-off.

**Class 2 verdict: pass.**

## 4. Idiomaticity (rubric class 3 — quality)

Compared against the locked fixture, the FC00-FC07 examples' naming/layout
idiom, and the accepted same-repo precedents CU-141/CU-142/CU-145 (W4 r1
ACCEPT each; CU-142/CU-145 verdict lines read in their REVIEW.md dossiers):

- Header key spelling is lowercase (`unit-id:`, `purpose:`, `base-commit:`,
  `date:`, `lane:`, `reviewer:`) rather than ABA-02's illustrative
  `Unit-ID:`/`Campaign-Base:` capitalization. ABA-02 explicitly says the keys
  are campaign metadata convention, not language syntax, and the lowercase set
  is the uniform accepted-wave convention (CU-142 `.abas:1-12`, CU-145
  `.abas:1-12`, CU-141 `.abas:1-12`) — no deviation from precedent.
- Lane id `w5-cu-0143-adabasic` follows the accepted W4 unit-based precedent
  (`w4-cu-0142-adabasic`, `w4-cu-0145-adabasic`) rather than ABA-24(2)'s
  literal `wave-` spelling — a uniform campaign convention, consistently
  applied across accepted waves; not a W5 deviation.
- `CONTRACT FamilyPlutusAppsGovernance` continues the `FamilyPlutusApps<Phrase>`
  family naming of accepted same-corpus-family cells (CU-141
  `FamilyPlutusAppsGame`, CU-142 `FamilyPlutusAppsGameStateMachine`);
  `VALIDATOR Machine` matches CU-145's state-machine-runner name.
- Per-leg apostrophe comments citing exact source line ranges before each
  REJECT, one message per inexpressible leg, `CASE ELSE` →
  `"unsupported redeemer"` — the ABA-22 DO shape (CU-017 ladder) and the CU-145
  body layout, four-space indent per level, one statement per line.
- Distinct, accurate REJECT messages naming the unverifiable act per leg.

**Class 3 verdict: pass** — reads like the canonical idiom for a
state-machine source on this surface; no rewrite suggestions.

## 5. Honesty (rubric class 4 — blocking)

Every testable SOURCE.md / LIMITATIONS.md adabasic claim audited:

- SOURCE.md:31-33 (adabasic section): artifact path exists, purpose header
  matches artifact `.abas:8` verbatim; "provenance verified by lane" is
  consistent with my independent hash verification (both hashes match).
- LIMITATIONS.md:39 (all four legs fail closed, accepts nothing, strictly
  stronger): verified against the artifact body — six REJECTs, zero ACCEPT,
  zero REQUIRE.
- LIMITATIONS.md:40 (no USES and no DIM; Nothing/Just discrimination
  unobservable): verified by grep — no `USES`/`DIM` tokens in the artifact.
- LIMITATIONS.md:46 (Check single occurrence, grep-verified): reproduced —
  exactly one `Check` at source :109.
- LIMITATIONS.md:50-52 (lane did not run the parse; controller verifies;
  expected pre-lock rejection per CU-145's recorded [ABAS-E2101]): consistent
  with VERIFICATION.md's controller-run record and with my reproduction of the
  identical diagnostic class; the artifact's own bytes carry no parse/compile
  claim.
- The artifact's provenance comment line citations (`.abas:14-103`) were spot-
  checked against the source read at ~20 points (module doc :69-71, mkValidator
  :157-158, machine/isFinal/Nothing :152-154, GovState :96-100, Voting :89-92,
  GovInput :104-109, transition :185-208, endpoints :120-122/:211-226,
  proposalContract :229-244, client :167-168, mkTokenName :171-172, covIdx
  :258-262, per-leg ranges, decode :255) — all accurate; no overstated
  fidelity, no fake data found.

**Class 4 verdict: pass.**

## 6. License / provenance (rubric class 5 — blocking)

- Header (`.abas:1-12`) carries all twelve A1 fields: unit-id, corpus-row
  (CC-0143), source-repo, pinned commit, source-path, source-sha256
  (hash-verified by this reviewer), license `Apache-2.0` (permissive — no
  GPL/AGPL hygiene issue, A8 clean), campaign base commit, date 2026-09-29,
  lane id, purpose, reviewer.
- `reviewer: queued` is correct for a first-round artifact (the ask's rule:
  queued-plus-reviewer-id only on artifacts already through an earlier round).
- SOURCE.md adabasic section carries the same complete block.

**Class 5 verdict: pass.**

## 7. Observation for the controller (non-blocking, not scored against the adabasic artifact)

- **O-1:** SOURCE.md:26 (pascard section) is truncated mid-word: "…library
  machinery with no authored conju". It under-describes rather than over-claims
  (no honesty impact), and the pascard artifact's own header carries its
  purpose; but the companion record is incomplete and should be re-assembled
  from the lane self-report. Flagged for the controller; outside this review's
  artifact scope.

## 8. Checks run (by this reviewer, this session)

1. `shasum -a 256` artifact → `f1ea3404…b80cd` (matches ask).
2. `shasum -a 256` pinned Governance.hs → `82638baf…c5626b` (matches corpus row).
3. `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
   `[ABAS-E2101] TARGET requires a dotted target name` at `:117:1`.
4. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, identical `[ABAS-E2101]` at `:2:1`; fixture sha256 `964b9604…49d9`
   matches the style guide pin.
5. `grep -n "Check" <pinned Governance.hs>` → single hit, line 109.
6. Hygiene greps on the artifact: 0 tabs, no trailing whitespace, ASCII-only.
7. Full read of the pinned source (263 lines), the artifact (157 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the rubric, the adabasic style
   guide, the locked fixture, and the Phase 8 authority's SELECT CASE passage.
8. Reads of accepted precedents CU-141/CU-142/CU-145 `.abas` (headers,
   contract/validator naming, body shape) and their W4 r1 REVIEW.md verdict
   lines (CU-142/CU-145 adabasic: ACCEPT, accepted-pending-route).
9. `grep -nE` absence sweep of the artifact over the full ABA-20 unsanctioned
   vocabulary plus `USES`/`DIM`/`REQUIRE`/`ACCEPT` (pattern and outcome in §3):
   no unsanctioned form in code position; zero ACCEPT/REQUIRE in the file.

## 9. What I did NOT check

- No build, no `dune build`, no `make` (forbidden by the ask); the
  `_build/install/default/bin/adabasic` binary was used as found — it was
  present and functional for the parse command.
- The sibling language artifacts in the unit (.cabol/.pascard/.karda/.clog)
  were not reviewed beyond the companion files' adabasic-relevant claims; each
  has its own review cell. O-1 is the only cross-lane observation recorded.
- Plutus library internals outside the pinned file (ValidityInterval.lessThan
  semantics, the forwarding minting policy body) were not re-derived; the
  artifact and LIMITATIONS describe them with the source's own wording and
  flag them as lane uncertainties — for this fail-closed artifact no acceptance
  decision depends on those readings, since no arm accepts under any reading.
- The translator's raw self-report is not in the repo and was not requested or
  reconstructed (plan §9 bias control); only the controller-assembled
  SOURCE.md/LIMITATIONS.md were audited, and none of their claims was credited
  as proof without independent verification.
- Corpus code was never executed; corpus tree treated as read-only.

## 10. Verdict

**ACCEPT — accepted-pending-route** (a6_confirmed true; the pre-lock route
rejects the locked `TARGET PlutusV3` spelling exactly as it rejects the locked
fixture). The artifact may be recorded accepted in the campaign ledger per the
verdict law; nothing to revise.
