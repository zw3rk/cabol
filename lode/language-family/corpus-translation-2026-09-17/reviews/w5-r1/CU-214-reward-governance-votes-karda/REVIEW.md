# Senior review (W5 round 1) — CU-214-reward-governance-votes × karda

**VERDICT: ACCEPT** (coverage posture **accepted-pending-route**) — **a6_confirmed:
true**. Zero blocking findings across the six rubric classes; five non-blocking
observations (§9). Every locked-surface form the artifact uses is
authority-sanctioned (§2), and the pre-lock route rejection is reproduced by me
byte-identically to the logged diagnostic (§6).

The one-sentence case: the source is Pebble's `RewardVotes` spending contract
(two redeemer-numbered spend entries: a vote-presence reward claim keyed by the
datum voter, and an owner recovery fenced by a strictly-after-expiry lower
validity bound with a single-owner-output pin), whose vote-map double lookup and
output-enumeration legs are unspellable on the locked Karda surface (KRD-15(3)-
(6)); the artifact renders the one expressible leg — recoverExpired's fence —
as a fixture-verbatim `require` carrying the source's own message and strict
`>` (KRD-09/KRD-16), fails closed with the authority-sanctioned `0b` atom under
a correctly derived KRD-17(b) posture whose redeemer-blind soundness analysis I
reproduced independently, relocates the three validator parameters into the
datum record per KRD-19(3) with the instance/trust-model change and the
drivers'-own-tx rejection consequence both disclosed, and records every dropped
leg with source-line citations I verified against the pinned corpus — driver
redeemer tags, pebble prelude `Tx.votes` type, pebble compiler `finite()`
semantics, and the negative driver's datum pin all check out exactly.

---

## 0. Reviewer identity, mandate, and write scope

- Reviewer: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- Reviewer date **2026-09-29**; campaign base commit `2c2700dcc…c36f` (resolves:
  `review(stage0): accept finite R4 exit correction`; HEAD this session
  `d34e1361c`); W5 review round 1 (campaign plan T-21).
- Write scope: this REVIEW.md and SHA256SUMS in this dossier only. No campaign
  ledger, src/, test/, examples/, or migration file was modified; no corpus code
  executed; no dune build or make run (the ask forbids both).
- Bias control (plan §9): the translator self-report was neither requested nor
  reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md claims were audited
  against reality and none credited as proof.

## 1. Class 1 — Fidelity (blocking, A2/A9): **PASS**

Source read in full (24 lines, sha256 verified §7). Leg-by-leg trace:

| Source leg (index.pebble) | Artifact | Ruling |
|---|---|---|
| `param govActionId: TxOutRef` :4 | relocated datum field, order preserved (artifact:96-98, 117-124) | recorded, KRD-19(3) |
| `param expiry: int` :5 | datum field `expiry`, POSIXTime unit (artifact:130-132) | recorded; unit-faithful per KRD-09/CU-211 |
| `param ownerPkh: PubKeyHash` :6 | datum field, attested spelling (artifact:132-133) | recorded |
| `optionalDatum: Some{ value: expectedVoter as Voter }` :11 | combinator required-Just decode + opaque `expectedVoter` field (artifact:58-61, 117-122) | recorded; stronger on malformed/missing datum, disclosed (artifact:88-91) |
| `assert tx.votes.lookup(expectedVoter)!.lookup(this.govActionId) else "missing vote"` :14-15 | inexpressible — no votes TxInfo view (KRD-15(6)), keyed lookup is dossier algebra (KRD-13); message quoted in header comments (artifact:24-25, 73-77, 146-148) and LIMITATIONS :49 | recorded, not silenced |
| `assert tx.validityInterval.from.boundary.finite() > this.expiry else "not expired yet"` :21 | `require["not expired yet";tx[`validity;`from]>datum`expiry];` (artifact:145) — **exact message, strict `>`, same operands** | spelled faithfully |
| `assert tx.outputs.length() === 1 else "wrong output len"` :22 | inexpressible (KRD-15(5)-(6)); recorded artifact:83-87, LIMITATIONS :50 | recorded |
| `assert tx.outputs[0].address.payment.hash() === this.ownerPkh else "not owner"` :23 | inexpressible; recorded artifact:83-87, LIMITATIONS :50 | recorded |
| redeemer tags rewardVote=Constr 0 / recoverExpired=Constr 1 (drivers rewardVote.ts:59, recoverExpired.ts:59 — both verified §7) | no redeemer carrier (KRD-15(4)); one redeemer-blind body | recorded with soundness analysis |
| purpose: `spend` on both entries :8, :18 | `purpose: spending` (artifact:8), combinator call site (artifact:155) | A9 preserved, not swapped |

- **Fail-closed posture is correctly derived, not a silent simplification.** I
  independently reproduced the CU-212/CU-138 soundness analysis: no accepting
  subset is expressible — the only stateable leg is the expiry fence, and the
  fence alone would admit vote-less claims and multi-output/foreign-payee
  recoveries the source refuses under both arms; no signer/output leg exists to
  conjoin (`expectedVoter` is an opaque Voter sum, and `(datum`expectedVoter) in
  tx`signatories` would be both ill-typed and a fabricated policy). KRD-17(b)
  applies; the accepted CU-211 precedent (r2 ACCEPT) is the same shape. Net
  acceptance relation stated in both header (artifact:110-113) and LIMITATIONS
  :54 — strictly stronger (accepts nothing), which is arithmetically correct for
  a `0b` tail (authority line 941).
- **Time mapping audited against the corpus.** `finite()` asserts Finite and
  returns raw `n` — verified verbatim in the pebble compiler comment
  (expressifyVars.ts:730 "ExtendedInteger.finite() asserts Finite and returns
  int", likewise SourceTypeMap.ts:198) and in the compiler test for this very
  contract (compiler.rewardVoter.test.ts:31-35 destructures `Finite{ n }` with
  `assert n > this.expiry`). Strict `>` is the source's own comparison
  (KRD-16). The one-tick open-bound deviation (view normalizes open t→t+1,
  authority lines 979-981) is recorded (artifact:52-56, LIMITATIONS :55) and is
  moot under fail-closed — correct.
- **Datum-relocation consequence is true, not rhetorical.** Both drivers fund
  with a bare Voter datum (`datum: userVoter.toData()` at rewardVote.ts:40 and
  recoverExpired.ts:40 — verified); a Voter is a multi-constructor struct
  (preludeTypesSrc.ts:85-95) and cannot decode as the tag-0 four-field record,
  so the artifact indeed rejects the drivers' own txs on datum shape — disclosed
  (artifact:102-106, LIMITATIONS :53).

No missing, altered, or inverted policy-bearing literal, branch, operator, or
state transition without a limitations entry.

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS**

Form-by-form sanction (artifact:135-161 vs fixture/authority/style guide):

| Form | Artifact line | Sanction |
|---|---|---|
| slash-comment provenance block | :1-12 | KRD-02; fixture:1 |
| `imports:`PlutusV3`RewardVotesDatumV1;` | :135 | KRD-03/KRD-14; fixture:2 shape |
| `rewardVotesLogic:{[tx;datum] … };` | :142, 151 | fixture:3-7 |
| `require["msg";cond];` | :145 | KRD-07; fixture:4-5 |
| `tx[`validity;`from]` index-at-depth | :145 | KRD-06; fixture:5; authority 977-981 |
| `datum`expiry` bracketless single key, right of infix | :145 | KRD-06; identical to accepted CU-211:108 |
| `0b` tail | :150 | KRD-07; authority 941; CU-211:113 |
| `compiledValidator:PlutusV3.spendingValidator[D; logic];` | :155-158 | fixture:10-13; authority 893-903 |
| qualified datum ref `RewardVotesDatumV1.RewardVotesDatum` | :156 | fixture:11 |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | :161 | KRD-05; fixture:16 |

- No percent comments, no `plutus: v3` pragma, no `ctx: ScriptContext`, no
  `on Tag:` dispatch, no `cast`/`constrTag`/`unwrapJust` in artifact code, no
  minting forms (the FC04 v3-pragma composition hazard is absent) — hygiene
  scans §7. KRD-01 one-layer rule satisfied.
- A7: no pseudo-imports, no embedded UPLC, no fabricated identity literal —
  `ownerPkh` is carried as a datum field, not the constants.ts hash
  (`7f0e0f6f…` is never embedded; KRD-12 respected).
- The datum module is described, not declared, in the artifact — exactly the
  fixture's own shape (fixture:2 imports; the constrType declaration is library
  implementation contract per authority 945-966) and the accepted CU-211/CU-212
  convention; the unattested Voter/TxOutRef field spellings are recorded
  (artifact:126-130, LIMITATIONS :56).

## 3. Class 3 — Idiomaticity (quality, A4): **PASS**

- Naming `rewardVotesLogic`/`compiledValidator` per KRD-11 (fixture:3,10;
  precedents `vestingLogic`/`escrowLogic`); layout, indentation and ` };` tail
  fixture-identical.
- Time idiom per KRD-09 (deadline from datum, PosixTime-to-PosixTime, strict
  `>` per KRD-16 with the source-decides grounding recorded).
- Header banner density and structure match the accepted CU-211/CU-212 karda
  artifacts; conventions (lane token, date, reviewer parenthetical, module
  naming `…DatumV1`) are wave- and precedent-consistent (§9 O-1).
- No non-idiomatic-but-legal construct found that warrants a rewrite suggestion.

## 4. Class 4 — Honesty (blocking, A2/A10): **PASS**

Every testable claim audited; none overstated, none fabricated:

| Claim | Check | Result |
|---|---|---|
| artifact sha256 `7a1ec46c…88c53` | shasum (§7) | ✓ |
| source sha256 `6871382b…a4a00` | shasum (§7) | ✓ |
| redeemer Constr 0 / Constr 1 (artifact:21, 32) | rewardVote.ts:59, recoverExpired.ts:59 | ✓ exact lines |
| `tx.votes` is `LinearMap<Voter, LinearMap<TxOutRef, Vote>>` (artifact:26-28) | preludeTypesSrc.ts:310 | ✓ verbatim |
| vote kind unconstrained, presence only (artifact:28-29) | source :14-15 asserts the Optional lookup only | ✓ |
| negative driver pins datum voter (artifact:29-31) | wrongUserVote.ts:45 (`datum: userVoter.toData()`), :70-74 (`voter: wrongUserVoter`, GOV_ACTION_ID) | ✓ exact lines |
| DRepKeyHash voters over payment key hash (artifact:122) | rewardVote.ts:14-17 | ✓ exact lines |
| `finite()` asserts Finite, returns raw n, isInclusive ignored (artifact:39-47) | expressifyVars.ts:730, SourceTypeMap.ts:198, compiler.rewardVoter.test.ts:31-35 | ✓ verbatim (corpus pebble snapshot 9f1ee2edb7d8; see O-2) |
| Voter sum Committee/DRep/StakePool (artifact:119-122) | preludeTypesSrc.ts:85-95 | ✓ verbatim |
| drivers' bare-Voter datums no longer decode (artifact:102-106) | rewardVote.ts:40, recoverExpired.ts:40 + Voter struct shape | ✓ true |
| fixture attests only PubKeyHash/POSIXTime field types (artifact:126-128) | authority 945-959 | ✓ |
| net relation "accepts nothing" (artifact:110-113, LIMITATIONS :54) | `0b` tail, authority 941 | ✓ |
| VERIFICATION.md karda entry exit 1 + diagnostic | reproduced byte-identically (§6) | ✓ |
| LIMITATIONS :57 "route NOT run (ask forbids)" + A6 posture | consistent with controller-owned VERIFICATION.md | ✓ |

The header does not claim the vote or output legs are translated; it states
them as unspellable with the surface rules cited. LIMITATIONS.md exists with a
karda section stating every gap and the net relation (A10).

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS**

Header field-by-field (artifact:1-12):

| Field | Value | Ruling |
|---|---|---|
| `unit-id` :1 | CU-214-reward-governance-votes | ✓ = ask = directory = coverage row |
| `corpus-row` :2 | CC-0214 | ✓ = ask; W5-selection.md row 68 |
| `source-repo` :3 | HarmonicLabs/reward-gov-votes | ✓ |
| `source-commit` :4 | 84b7c677d4c7… | ✓ = pinned corpus path |
| `source-path` :5 | src/index.pebble | ✓ |
| `source-sha256` :6 | 6871382b…a4a00 | ✓ verified |
| `license` :7 | MIT | ✓ repo LICENSE (MIT, Harmonic Laboratories LTD); W5-selection row 68; no GPL/AGPL hygiene issue |
| `purpose` :8 | spending | ✓ source `spend` ×2; A9 |
| `base-commit` :9 | 2c2700dcc…c36f | ✓ = ask = coverage `baseline_pin`; resolves |
| `date` :10 | 2026-09-29 | ✓ = coverage row date = reviewer date |
| `lane` :11 | w5-cu-0214-karda | ✓ = coverage row `lane` exactly (the KRD-19(2) binding clause); W5 siblings CU-143/CU-159 same form |
| `reviewer` :12 | queued (…) | ✓ first-round artifact — `queued` is correct; parenthetical = wave-wide variant (CU-211 r1 O-1 precedent) |

SOURCE.md carries row id, repo, pin, path, sha256, license, base commit, date,
and the per-language artifact paths; its karda section matches the artifact.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed = true**

Reproduced by me, from `/Users/angerman/Projects/zw3rk/cabol` (ask-named
command, ask-named scale):

```
$ _build/install/default/bin/karda check \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

- VERIFICATION.md's karda entry (command via `_build/install/default/bin/karda`,
  exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`)
  reproduces exactly — first diagnostic line byte-identical.
- Baseline control: the locked fixture through the same route exits 1 with the
  identical diagnostic (§7) — the artifact's rejection is the pre-lock route's
  behavior at line 1 column 1 (slash comment), i.e. route evidence, not an
  artifact defect (rubric §5; style-guide verification note; HARNESS baseline).
- A6 determination: (a) every locked-surface form used is authority-sanctioned
  (§2 table); (b) the parse failure is reproduced and logged (VERIFICATION.md +
  this review). Both prongs hold → `a6_confirmed: true`; the artifact qualifies
  for **accepted-pending-route** per rubric §2 verdict rules.

## 7. Checks run (all executed this session, 2026-09-29, cwd /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `7a1ec46cc7d7384d4886438d9dc5f93c1815c2ace3e72e75b8fe8e4a0d388c53` (matches ask).
2. `shasum -a 256` corpus source → `6871382ba2efe679869e2f8d2c6036ecc1de502770898acf896ce45c3daa4a00` (matches ask); source read in full (24 lines).
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic (route baseline).
5. `shasum -a 256` PHASE8-DESIGN-ACTIONS.html → `454ed2ab…f9bf4` (matches style-guide pin); locked fixture → `ad279f33…6153` (matches).
6. Authority line spot-checks via python tag-strip: 893-903 (call-site purpose, required-datum handling, explicit export), 936-941 (`0b` rejects / `1b` Unit), 945-966 (constrType module form, PubKeyHash/POSIXTime attestations), 975-982 (`tx[`validity;`from]` checked view, closed t→t, open t→t+1ms, infinite rejects on access) — all match the style guide's quotes.
7. Corpus driver citation checks (sed/awk with line numbers): rewardVote.ts:14-17, :40, :59; recoverExpired.ts:40, :59, :63; wrongUserVote.ts:45, :70-74 — all exact.
8. Pebble compiler citation checks: expressifyVars.ts:730, SourceTypeMap.ts:198, compiler.rewardVoter.test.ts:31-35, preludeTypesSrc.ts:85-95 and :310 — all verbatim.
9. `grep` hygiene on the artifact: 0 tabs, 0 CRs, 0 percent-headed lines, no `plutus: v3` / `ctx: ScriptContext` / `on Tag:` / `cast` / `constrTag` / `unwrapJust`; `wc -l` = 161.
10. Repo license: LICENSE head — MIT. `grep pebble package.json README.md` — repo pins pebble-cli ≥0.1.4, does not vendor pebble source (→ O-2).
11. Coverage/ledger cross-read (read-only): `coverage.jsonl` CU-214 karda row — artifact sha256, lane `w5-cu-0214-karda`, date, baseline pin, parse exit/state/diagnostic, reviewer `queued`, state `authored-pending-review` — all match the artifact and VERIFICATION.md.
12. Precedent verification (read-only): CU-211 karda r1 REVISE → w1-r2 **ACCEPT**; CU-212 karda w2-r2 **ACCEPT** (both a6_confirmed) — the cited precedents are genuinely accepted.

## 8. What I did NOT check

- The translator self-reports (bias control — not in the repo; not requested or
  reconstructed). SOURCE.md's wave-level "70/70 provenance_ok" sentence is
  controller-assembled from those self-reports; I did not credit it as proof and
  did not count the wave's cells. This artifact's own provenance chain I verified
  independently (§7 items 1-2, 11).
- The pre-lock route's behavior beyond the first diagnostic line (the rejection
  at line 1 column 1 is total; no further diagnostics exist to enumerate).
- Whether `RewardVotesDatumV1` resolves in any installed module set — no
  checker run beyond the pre-lock `check` route (no dune build/make, per the
  ask); the module is the recorded product-datum-library implementation
  contract, the CU-211/CU-212 accepted convention.
- Whether the reward-gov-votes repo's pebble-cli ≥0.1.4 pin emits semantics
  identical to the corpus pebble snapshot 9f1ee2edb7d8 the artifact grounds
  `finite()` in (repo does not vendor pebble source) — see O-2.
- Corpus code execution (forbidden); sibling-language artifacts of this unit
  (out of scope for this per-artifact review); campaign ledgers, STATUS.md,
  catalogue-map, units.jsonl (not needed beyond the coverage cross-read).

## 9. Non-blocking observations (no artifact change required)

- **O-1 (lane token).** KRD-19(2)'s literal template reads `wave-<unit-slug>-
  karda`, but its binding clause is "matching coverage.jsonl", which records
  `w5-cu-0214-karda`; the artifact matches the record and the W5 sibling
  convention (CU-143 `w5-cu-0143-karda`, CU-159 `w5-cu-0159-karda`). The CU-211
  r1 C-1 precedent established the coverage record as tiebreaker. No action.
- **O-2 (pebble grounding snapshot).** The `finite()` raw-n semantics are cited
  from the corpus's pebble snapshot (9f1ee2edb7d8), while the source repo's
  README pins pebble-cli ≥0.1.4 without vendoring source. The only claim that
  depends on it is the recorded one-tick open-bound deviation, which is moot
  under fail-closed; the lane disclosed exactly this in LIMITATIONS :59. No
  action.
- **O-3 (lane independence disclosure).** LIMITATIONS :59 discloses that the
  karda lane read the sibling AdaBasic artifact during grounding, flagged for
  the controller under L-1. Every material karda choice I audited is
  independently grounded in karda authorities (style guide, Phase 8, CU-211/
  CU-212 precedents, pebble corpus). Noted for the controller; no artifact
  action.
- **O-4 (module-name reconciliation).** The karda datum module is named
  `RewardVotesDatumV1` (CU-212 karda `EscrowDatumV1` convention) while the
  adabasic sibling used `RewardVotesParamsV1`; the lane flagged this for
  controller reconciliation. Per-language module naming is language-local; no
  karda action.
- **O-5 (fence is stated-for-the-record).** Because the lambda tails in `0b`,
  the `require` at artifact:145 never changes an outcome — the CU-211 accepted
  posture for recording the expressible leg. The header says so explicitly
  (artifact:108-110). No action.

## Findings summary

| Class | Verdict | Findings |
|---|---|---|
| 1 Fidelity | PASS | 0 |
| 2 Surface legality | PASS | 0 |
| 3 Idiomaticity | PASS | 0 |
| 4 Honesty | PASS | 0 |
| 5 License/provenance | PASS | 0 |
| 6 Parse evidence | PASS (a6_confirmed = true) | 0 |

**ACCEPT — accepted-pending-route.** The controller may record the verdict
(A12), stamp the coverage row (A11), and re-verify the mechanical gate at each
wave integration gate per the A6 posture.
