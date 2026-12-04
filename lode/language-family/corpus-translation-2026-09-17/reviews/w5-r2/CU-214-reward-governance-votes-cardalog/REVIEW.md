# Senior review (W5 round 2 — FINAL) — CU-214-reward-governance-votes × cardalog

**VERDICT: ACCEPT** (recorded **accepted-pending-route** per rubric §5 / A6 —
a6_confirmed is true and the pre-lock route rejects the locked surface, reproduced
below). Zero findings in all six rubric classes on the afresh re-score. The single
round-1 finding (F-1, class 3) was applied exactly; the revision introduced no new
defects. FINAL at this round per L-5.

Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction (CLAUDE.md) after the Kimi allowance was exhausted; date
2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
W5 review round 2 (campaign plan T-21/L-5). Reviewer is not the author lane.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.clog`
(232 lines by `wc -l`, last line without trailing newline; sha256
`43a8f8137a5ca52ce6df737ab2ddac5335263142c63e67a2c0af2f503ac8eef1`,
recomputed this session, matches the ask). Worktree bytes are identical to the
revise-round commit `b78835356` (`git diff b78835356 -- <unit dir>` empty).
Corpus source: `repositories/HarmonicLabs/reward-gov-votes/84b7c677d4c7/src/index.pebble`
(26 lines, read in full this session; sha256
`6871382ba2efe679869e2f8d2c6036ecc1de502770898acf896ce45c3daa4a00`,
recomputed this session, matches the ask, the artifact header line 6, and SOURCE.md:9).

---

## 0. Round-1 corrections — verification on the current bytes

Round-1 dossier: `reviews/w5-r1/CU-214-reward-governance-votes-cardalog/REVIEW.md`
(REVISE, one finding F-1 + three non-blocking advisories O-1/O-2/O-3).

- **F-1 (class 3, the verdict driver): applied-exactly.** The round-1 correction
  was "replace line 208 with `    selected_reward_vote(Action).` and line 225 with
  `    selected_recover_expired(Action),`". Current bytes: line 208 is
  `    selected_reward_vote(Action).` and line 225 is
  `    selected_recover_expired(Action),`. `git diff 6d75c978b -- <artifact>`
  (round-1 review commit → worktree) shows EXACTLY these two changed lines
  (`selected_reward_vote(_).` → `selected_reward_vote(Action).`,
  `selected_recover_expired(_),` → `selected_recover_expired(Action),`) and
  nothing else — the revision is precisely the ordered correction and introduces
  no other byte change. Round-1 blob sha `05dc6b95…` recomputed from
  `git show 6d75c978b:<artifact>` matches the round-1 dossier's pin.
- **O-1 (advisory, `1 <= OutputCount` harmonization): not-applied — correctly
  optional.** Line 230 still reads `OutputCount <= 1`. Round-1 marked O-1
  "Advisory harmonization while revising", explicitly not a finding; the deviation
  carries a recorded justification (LIMITATIONS cardalog uncertainty 3) and
  var-left-literal-right comparison is code-attested (FC06
  `examples/family/contracts/FC06-htlc-hashlock/cardalog/refund.clog:12`
  `Lower >= 2000`, re-read this session). Not a defect.
- **O-2 (controller-owned unit posture reconciliation): not-applicable to the
  artifact bytes** — round-1 adjudicated it controller-owned per the CU-107 w3-r1
  precedent; nothing for this lane to change.
- **O-3 (advisory citation span nit, header "127-131"): not-applied — correctly
  optional.** Header line 50 still cites "100-104 and 127-131"; 100-104 carries
  the claim (re-verified: preludeTypesSrc.ts:99-104 `Spend { ref: TxOutRef,
  optionalDatum: Optional<data> }`). Advisory only, no material effect.

## 1. Fidelity (class 1) — PASS, no finding

Every policy-bearing element of `src/index.pebble` (read in full, 26 lines)
traced into the artifact or recorded as a gap; nothing silently simplified:

| Source (index.pebble) | Artifact | Verification this session |
|---|---|---|
| `param govActionId: TxOutRef` (line 4) | No relation — only consumer is the gapped votes check; disposition header lines 44-47, LIMITATIONS cardalog bullet 6 | No literal fabricated (the `b11527fb…` value appears only in comments, lines 34/36); CU-213-family no-consumer posture, same as accepted CU-011's no-consumer handling |
| `param expiry: int` (line 5) | Clauseless deployment relation `expiry/1` (lines 174-176, `argument … integer, out`), called line 226 | Accepted CU-011/CU-212 posture verified directly: CU-011 `.clog:31-33` "clauseless deployment relations … values fixed at deployment, no literals", CU-212 `.clog:37-44` same + "unsatisfiable until deployment instantiates" — identical wording family |
| `param ownerPkh: PubKeyHash` (line 6) | Clauseless deployment relation `owner_pkh/1` (lines 177-179, `argument … payment_key_hash, in`), called line 231 | Same precedent; `in` mode matches its filter use |
| `spend rewardVote()` + `optionalDatum: Some{ value: expectedVoter as Voter }` (lines 8-12) | Head `spending_script(_TxOutRef, just(_ExpectedVoter))` (lines 201-207) | Some-presence exact: a Nothing datum fails the `just` head exactly as the source's `Some{}` destructure aborts. Payload is raw `data` — verified `preludeTypesSrc.ts:99-104` (`optionalDatum: Optional<data>`); the `as Voter` cast is static-only (canCastTo.ts:35-46 `RequiresExplicitCast → true`, re-read; cast-lowering grep re-run: only `expressifyVars.ts` mentions "cast" under `TirCompiler/`, nothing under `IR/`); payload's only on-chain use is the data-equality map key (`preludeTypesSrc.ts:310` `votes: LinearMap<Voter, …>`, re-read). Leaving it `_ExpectedVoter` (CLG-05 named ignore under the enclosing Optional schema) is exact |
| `assert tx.votes.lookup(expectedVoter)!…` (lines 14-15) | **Recorded gap** (header lines 68-89; LIMITATIONS cardalog bullet 1) | Reproduced independently: `grep -hoE "tx_[a-z_]+(/[0-9])?"` over ALL campaign `.clog` artifacts yields exactly tx_signer/2, tx_redeemer_constr/1, tx_validity_start/2, tx_output/2, tx_validity_strict_after/1, tx_validity_lower/1, tx_signatory/1, tx_redeemer_message/1, tx_tag/1, tx_signed_by/1 (+tx_out_ref; remaining hits are comment fragments) — no `tx_votes` reader exists anywhere |
| No signer check in either endpoint | No `tx_signer` spelled (header lines 85-89) | Verified in `wrongUserVote.ts`: funding datum is `userVoter.toData()` (~line 45) while the tx votes with `wrongUserVoter` (~line 70) and sets no required signers — failure mode is datum-vs-voter mismatch; adding tx_signer would invent policy |
| `boundary.finite() > this.expiry` (line 21, strict) | `tx_validity_start(TxInfo, From), From > Expiry` (lines 227-228) | Strict `>` matches the pebble compiler's OWN test for this contract, re-read at `compiler.rewardVoter.test.ts` ~26-36: `const Finite{ n } = tx.validityInterval.from.boundary; assert n > this.expiry;` — `.finite()` raw-n semantics grounded at `expressifyVars.ts` ~730 comment ("asserts Finite and returns int"); one-tick open-bound divergence disclosed (header 103-106, LIMITATIONS cardalog bullet 4); CLG-16 by-helper rule correctly applied (no vodka/opshin helper) |
| `tx.outputs.length() === 1` (line 22) | `count(tx_output(_, _), OutputCount), OutputCount <= 1` (lines 229-230) | CU-040 accepted idiom; FC03:13 canonical aggregate shape `count(present(_), Count)` |
| `tx.outputs[0].address.payment.hash() === this.ownerPkh` (line 23) | `owner_pkh(Pkh), tx_output(Pkh, _)` (lines 231-232) | Per-output existential (CU-212/CU-117 shape); with ≤1 total and ≥1 owner-paying output, exactly one output exists and pays the owner — sound on the attested tx_output payee semantics |
| Redeemer ABI rewardVote=Constr 0, recoverExpired=Constr 1 | `reward_vote_tag(0).` / `recover_expired_tag(1).` (lines 184-185) | Verified in README "Spend endpoints" table AND both drivers: `rewardVote.ts` `new DataConstr( 0, [] )`, `recoverExpired.ts` `new DataConstr( 1, [] )` |
| `spend recoverExpired()` reads only `tx` (line 19) | Datum position `_Datum` (line 223) — matches just(_) and nothing | Accepted CU-084 spelling verified directly: `CU-084…clog:76 spending_script(_TxOutRef, _Datum))` |

Net acceptance relation (header lines 125-135): re-derived and correct —
rewardVote leg weaker/superset (tag ∧ present-datum ⊃ tag ∧ present-datum ∧ vote,
per-leg disclosed); recoverExpired exact for finite closed bounds with the
disclosed one-tick open-bound class; absent-datum tag-0 rejected by both.
LIMITATIONS cardalog section carries the CLG-17 net-relation sentences.

## 2. Surface legality (class 2) — PASS, no finding

Full non-comment surface audited line-by-line (`grep -vn "^%"`, dump in session
log). Per-form sanction:

- Directive skeleton lines 151-155 (`module/2` → `use_module(cardano_plutus_v3)`
  → `plutus(v3)` → `export_validator/1`) = fixture
  `test/family/locked_fc01/family_vesting_claim.clog:1-6` order (fixture read in
  full; sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`
  recomputed, matches the style-guide pin). No datum module — sanctioned (no
  clause consumes a datum schema; CU-084/CU-104/CU-060/CU-162 skeleton precedent;
  disclosed header lines 137-139).
- LD-D3 directive forms (lines 162-179: `predicate/1`, `argument/3`,
  `determinism/2`) — authority-sanctioned supplemental (CLG-12; 10 `LD-D` markers
  confirmed present in `PHASE8-DESIGN-ACTIONS.html` this session), used by
  accepted CU-011/CU-212; header line 141-142 notes not-fixture-attested.
- Tag facts + `selected_*` selectors (lines 184-192) — FC05 canonical dispatch
  idiom, verified directly at
  `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`.
- Two clause heads dispatching one `export_validator` entry — CLG-09 correct for
  tag-only redeemers (both source redeemers `Constr n []`, verified in drivers);
  multi-clause single-entry precedent verified in accepted CU-212 (three
  `spending_script` clause heads).
- `just(_ExpectedVoter)` (line 206) — novel composition campaign-wide (my
  `just(` survey: every other artifact spells `just(<schema>(…))` or
  `just(<atom>)`), but grounded and sanctioned: `just/1` is the Just 0/1 schema
  constructor of the imported schema module (CLG-04, fixture:15), `_ExpectedVoter`
  is a CLG-05 named ignore, and the source payload is raw `data`
  (preludeTypesSrc.ts:99-104) for which no datum module exists — the alternatives
  are fidelity-worse (`_Datum` would lose the Some-boundary; an invented schema
  would violate CLG-15). Same adjudication as round 1; re-verified independently.
- `_Datum` at the datum position (line 223) — CU-084:76 exact precedent.
- `count/2`, `tx_output/2` (lines 229, 232) — pre-lock attested (FC03:13, FC05
  dispatch:22), CLG-11 caveat satisfied: pending-route noted in LIMITATIONS
  cardalog bullet 5. Bare `_` inside the counted goal matches FC03's canonical
  `count(present(_), Count)` shape.
- No traversal_bound — correct: no clause enumerates signatories; unused bounds
  are located errors (LD-D2/CLG-13).
- Percent comments only; forbidden-token scan over non-comment lines (`->`, `;`,
  `!`, cut, `once/1`, `findall/3`, `forall/2`, `bagof/3`, `setof/3`, negation,
  `assert/retract`, `/*`): NONE. No host imports, no second module, no embedded
  UPLC, no foreign marker (A7).
- No fabricated literals: constants.ts values (`b11527fb…` idx 0 /
  `1777507200000` / `7f0e0f6f…`) — all three re-verified against
  `src/offchain/constants.ts:3-11` — appear only in comments (lines 34-36).
- FC04 minting-shell trap N/A: spending artifact, no mint forms, no pragma.

## 3. Idiomaticity (class 3) — PASS (the round-1 finding is cured)

- F-1 cured: both selector calls now read `selected_reward_vote(Action).` (208)
  and `selected_recover_expired(Action),` (225). Campaign survey this session:
  218 `selected_*(Action)` spellings across accepted artifacts, and after this
  revision zero bare-`_` selector calls remain anywhere in the campaign
  (`grep -rE "selected_[a-z_]*\(_\)[.,]"` over all `.clog` returns nothing).
  The artifact now matches the canonical FC05 dispatch shape exactly
  (dispatch.clog:18-22).
- The artifact reads like the FC canonical family: tag facts in source
  declaration order, selector layer, one policy clause per action, deep
  spending head, single comparison after grounding (CLG-07), named ignores
  (CLG-05), policy-descriptive snake_case names (CLG-14).
- Residual non-blocking notes (unchanged from round 1, correctly optional):
  `OutputCount <= 1` var-left orientation (recorded + attested, LIMITATIONS
  uncertainty 3; FC06 `Lower >= 2000`); header's "127-131" citation span lands
  on Withdraw/Certificate arms (advisory nit, no material effect). Neither is a
  "deviating without recorded justification" case.

## 4. Honesty (class 4) — PASS, no finding

Every testable claim in the cardalog sections of SOURCE.md / LIMITATIONS.md /
VERIFICATION.md audited afresh:

- Source sha256: recomputed this session, matches (ask, header line 6, SOURCE.md:9).
- constants.ts three deployment values: verified exactly (constants.ts:3-11).
- README "Spend endpoints" table + both drivers' redeemer ABI: verified.
- "The source requires NO signature … wrongUserVote fails on datum-vs-voter
  mismatch": verified in wrongUserVote.ts (datum `userVoter.toData()` vs
  voting `wrongUserVoter`, no required signers).
- Pebble citations re-verified in the pinned tree `9f1ee2edb7d8`:
  preludeTypesSrc.ts:85-93 (Voter Committee/DRep/StakePool), :99-104 (Spend
  optionalDatum), :226-229 (IntervalBoundary{boundary, isInclusive}), :236-243
  (Vote No/Yes/Abstain), :310 (votes LinearMap); canCastTo.ts:35-46
  (RequiresExplicitCast→true) and :57-62 (bool accepts TirSopOptT/TirDataOptT);
  expressifyVars.ts ~730 (`.finite()` comment); compiler.rewardVoter.test.ts
  ~26-36 (`Finite{ n } … assert n > this.expiry`). Cast-lowering grep re-run:
  only expressifyVars.ts under TirCompiler/, nothing under IR/.
- Relation-sweep claim (header 76-81): reproduced independently — same relation
  set, no votes reader campaign-wide.
- Text-hygiene claims (LIMITATIONS cardalog bullet 8): reproduced — 22 `:-`
  directives (grep count), paren/bracket/brace balance 0 (python count),
  0 tabs / 0 CRs.
- Net acceptance relation: per-leg directions re-derived and correct (reward
  leg weaker/superset, disclosed; recover leg exact modulo the disclosed
  one-tick open-bound class; clauseless relations unsatisfiable-until-deployment
  disclosed in both header 42-44 and LIMITATIONS).
- VERIFICATION.md cardalog entry re-gated post-revision ("re-gated post
  w5-r1-revise 2026-09-30") and reproduced exactly by me (§6). No fake data found.

## 5. License / provenance (class 5) — PASS, no finding

Header (artifact lines 1-12) carries every A1 field: unit id CU-214-reward-
governance-votes, corpus row CC-0214, repo HarmonicLabs/reward-gov-votes, pin
84b7c677d4c7…, path src/index.pebble, source sha256 (verified), license MIT
(verified: pinned repo LICENSE "MIT License, Copyright (c) 2026 Harmonic
Laboratories LTD"; matches corpus row), purpose spending (matches both source
endpoints), base commit 2c2700dcc… (matches ask), date 2026-09-29, lane
`w5-cu-0214-cardalog` — matches the observed universal W5 convention (survey:
w5-cu-027/028/060/063/064/0143/0159/0162/0166/0167/0214/0228/0229/0230-cardalog),
reviewer field `queued (a senior review is pending; you never self-accept)` —
correct queued-plus-prose for an unaccepted artifact at round 2 (never
self-accepted; controller fills on ACCEPT per CLG-19.1). Module name
`cu214_reward_governance_votes` matches the convention. SOURCE.md complete and
accurate for the cardalog cell.

## 6. Parse evidence (class 6) — PASS; A6 confirmed

VERIFICATION.md cardalog section records: command via the `_build/install/
default/bin/cardalog` snapshot copy, exit 1, mechanical state
`parse-rejected-route-prelock` (re-gated post w5-r1-revise 2026-09-30), first
diagnostic `cardalog check: CLOG-LC2-E-PARSE: …CU-214-reward-governance-votes.clog:151:42-151:42: invalid character '['`.

Reproduced by this review, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.clog:151:42-151:42: invalid character '['
exit=1
```

Identical exit and diagnostic (matches the ask's stated diagnostic and
VERIFICATION.md). Line 151 col 42 is the `[` of the module export list — the
locked `module/2` form (fixture line 1 uses the identical construct), i.e. the
documented pre-lock route rejection of locked surface (style guide read-first
item 1, HARNESS.md baseline class), not an unsanctioned construct.

**a6_confirmed: true** — (a) every locked-surface form the artifact uses is
authority-sanctioned (§2: fixture skeleton, LD-D3 directives, FC05 dispatch
idiom, CLG-04 `just/1` + CLG-05 named ignores, pre-lock-attested count/tx_output
with recorded pending-route note, CLG-19.3 clauseless deployment relations per
accepted CU-011/CU-212 precedent); (b) the parse failure is reproduced and
logged (above; recorded in VERIFICATION.md before this review).

## 7. Checks run (this session)

1. `shasum -a 256` of the artifact (`43a8f813…`, matches ask), the corpus source
   (`6871382b…`, matches ask), and the locked fixture (`a806be07…`, matches the
   style-guide pin).
2. `git diff 6d75c978b -- <artifact>` (round-1 reviewed bytes → current) and
   `git show 6d75c978b:<artifact> | shasum` (round-1 sha `05dc6b95…`, matches the
   round-1 dossier); `git diff b78835356 -- <unit dir>` (empty — worktree equals
   the revise commit).
3. `_build/install/default/bin/cardalog check <artifact>` from the repo root —
   exit 1, diagnostic above (the ask's named check, at the named scale).
4. Full reads: index.pebble (26 lines), the artifact, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, locked fixture, FC05 dispatch.clog, FC06 refund.clog, style
   guide sections/cardalog.md.
5. Corpus-repo evidence reads: README "Spend endpoints" table, constants.ts,
   rewardVote.ts / recoverExpired.ts / wrongUserVote.ts, LICENSE.
6. Pebble-tree citation re-verification (preludeTypesSrc, canCastTo,
   expressifyVars, compiler.rewardVoter.test.ts) + cast-lowering grep over
   TirCompiler/ and IR/.
7. Relation sweep over ALL campaign `.clog` artifacts (no tx_votes reader;
   relation list matches the header's claim).
8. Convention surveys: selector-call shapes (218 named `Action`, zero bare-`_`
   after this revision), lane fields (W5 convention), `just(` head shapes,
   clauseless-deployment precedents (CU-011:31-33, CU-212:37-44), CU-084:76
   `_Datum` precedent, CU-212 multi-clause entry precedent.
9. Text hygiene: 22 directives, paren/bracket/brace balance 0, 0 tabs, 0 CRs;
   forbidden-token scan over non-comment lines (NONE).

## 8. What I did NOT check

- The unit's four sibling-language artifacts (cabol/pascard/adabasic/karda) were
  not reviewed; their LIMITATIONS sections were read only as posture context
  (round-1 O-2, controller-owned unit reconciliation, remains open for the
  controller when recording coverage).
- No corpus code was executed (law); all corpus evidence is read-only file
  inspection. Pebble semantics claims (static cast, `.finite()` raw-n,
  Optional-as-bool) were verified against source text, not by running anything.
- Campaign ledgers (coverage.jsonl, review-log.jsonl, units.jsonl, …) were not
  read (law); wave membership was established from the lane-field survey and the
  reviews/ directory.
- The pebble tree's git-object integrity at `9f1ee2edb7d8` was not verified
  (only file contents at that path).
- No dune build / make was run (forbidden); the pre-existing
  `_build/install/default/bin/cardalog` binary was used as found.
- TxInfo's 0/16 arity was taken from the style guide (consistent with the
  prelude Tx struct at preludeTypesSrc.ts:296-315), not independently recounted.

## 9. Verdict summary

**ACCEPT — accepted-pending-route (A6), FINAL at round 2.** Round-1 F-1 was
applied exactly and is the only byte change; the afresh re-score of all six
rubric classes finds zero blocking or quality findings (fidelity complete with
recorded gaps; every surface form authority-sanctioned; idiom now matches the
FC05 canonical dispatch; all auditable honesty claims verified; provenance
complete; the pre-lock rejection reproduced identically). a6_confirmed: true.
Carried for the controller (non-blocking, from round 1): O-2 unit posture
reconciliation across the five languages; advisory only: O-1 comparison
orientation, O-3 citation span.
