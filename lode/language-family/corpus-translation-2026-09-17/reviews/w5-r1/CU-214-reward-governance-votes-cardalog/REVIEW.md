# Senior review (W5 round 1) — CU-214-reward-governance-votes × cardalog

**VERDICT: REVISE** — one class-3 (idiomaticity) finding with an exact two-token
correction; zero findings in classes 1, 2, 4, 5, 6. **a6_confirmed: true** — every
locked-surface form the artifact uses is authority-sanctioned (verified per form
against the locked fixture, the Phase 8 authority via the style guide's LD-D1–LD-D4
citations, the canonical FC00–FC07 examples, and prior-wave accepted precedents),
and the pre-lock `cardalog check` rejection is reproduced and logged below (§6).
On resubmission with the correction the artifact is ACCEPT-eligible as
accepted-pending-route per rubric §5.

Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction (CLAUDE.md) after the Kimi allowance was exhausted; date
2026-09-29; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
W5 review round 1 (campaign plan T-21). Reviewer is not the author lane.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.clog`
(232 lines; sha256 `05dc6b95935c62c453694f457dbea2e6964090ff99c70117e5d7fcdfb4512a0c`,
recomputed this session, matches the ask).
Corpus source: `repositories/HarmonicLabs/reward-gov-votes/84b7c677d4c7/src/index.pebble`
(26 lines, read in full; sha256 `6871382ba2efe679869e2f8d2c6036ecc1de502770898acf896ce45c3daa4a00`,
recomputed this session, matches the ask and the artifact header line 6).

---

## 1. Fidelity (class 1) — PASS, no finding

Source policy elements vs artifact, all verified against the pinned corpus tree:

| Source (index.pebble) | Artifact | Verdict |
|---|---|---|
| `param govActionId: TxOutRef` (line 4) | No relation — its only consumer is the gapped votes check; header lines 44-47 record the disposition ("no cardalog call site and no relation is invented") | CU-011 accepted precedent does the same for a no-consumer param (`CU-011...clog:36`); no literal fabricated (CLG-10/CLG-19.3) |
| `param expiry: int` (line 5) | Clauseless deployment relation `expiry/1` (lines 174-176, called line 226) | CU-019/CU-011/CU-212 accepted clauseless-deployment posture; CU-011 uses the same out-mode deadline split (`CU-011...clog:142-146`) |
| `param ownerPkh: PubKeyHash` (line 6) | Clauseless deployment relation `owner_pkh/1` (lines 177-179, called line 231) | Same posture; in-mode key split per CU-011; fresh-variable call shape per accepted CU-212 (`escrow_seller(Seller),` with `Seller` fresh, CU-212 accept clause) |
| `spend rewardVote()` + `optionalDatum: Some{ value: expectedVoter as Voter }` (lines 8-12) | Head `spending_script(_TxOutRef, just(_ExpectedVoter))` (lines 201-207) — Some-presence exact, Nothing fails the head (the source's `Some{}` destructure aborts) | The `as Voter` cast is compile-time only — verified in the pinned pebble tree: `canCastTo.ts:35-46` (`RequiresExplicitCast → true`, static), no cast-lowering emission found by grep over `TirCompiler/` and `IR/` (only `expressifyVars.ts` mentions "cast"); payload's only on-chain use is the data-equality map key (`preludeTypesSrc.ts:310` `votes: LinearMap<Voter, ...>`) |
| `assert tx.votes.lookup(expectedVoter)!...` (lines 14-15) | **Recorded gap** (header lines 68-89; LIMITATIONS cardalog bullet 1) — no locked-surface relation reads tx.votes | Verified by my own sweep of all campaign `.clog` artifacts: relation set is exactly `tx_signer/2, tx_validity_start/2, tx_redeemer_constr/1, tx_output/2, tx_validity_strict_after/1, tx_validity_lower/1, tx_signatory/1, tx_redeemer_message/1, tx_tag/1, tx_signed_by/1` (plus `tx_out_ref`); CU-143's "vote" hits are redeemer tag predicates, not tx.votes readers |
| No signer check in either endpoint | No `tx_signer` spelled; header lines 85-89 argue adding one would invent policy | Verified: `wrongUserVote.ts` votes with `wrongUserVoter` while the datum carries `userVoter` and sets no required signers — failure mode is datum-vs-voter mismatch, not signature |
| `spend recoverExpired()` reads only `tx` (line 19) | Datum position `_Datum` (line 223) — matches just(...) and nothing | CU-084 accepted spelling (`CU-084...clog:76` `spending_script(_TxOutRef, _Datum)`, justification :52) |
| `boundary.finite() > this.expiry` (line 21, strict) | `tx_validity_start(TxInfo, From), From > Expiry` (lines 227-228) | Strict operator matches the pebble compiler's own test for this very contract: `compiler.rewardVoter.test.ts` spells `const Finite{ n } = tx.validityInterval.from.boundary; assert n > this.expiry;` (verified at ~lines 26-35 of the pinned tree); `.finite()` raw-n semantics verified at `expressifyVars.ts` ~730 ("ExtendedInteger.finite() asserts Finite and returns int") and `SourceTypeMap.ts:197-207`; one-tick open-bound divergence honestly disclosed (header lines 103-106, LIMITATIONS cardalog bullet 4); CLG-16 by-helper rule correctly applied (no vodka/opshin helper involved) |
| `tx.outputs.length() === 1` (line 22) | `count(tx_output(_, _), OutputCount), OutputCount <= 1` (lines 229-230) | CU-040 accepted idiom (`count(tx_output(Owner, _), OwnerOutputCount), 1 <= OwnerOutputCount`, CU-040:145-146); CU-018 same (`CU-018...clog` pay leg) |
| `tx.outputs[0].address.payment.hash() === this.ownerPkh` (line 23) | `owner_pkh(Pkh), tx_output(Pkh, _)` (lines 231-232) | CU-212 per-output existential shape; with ≤1 total output and ≥1 owner-paying output, exactly one output exists and pays the owner — sound derivation, exact on the attested tx_output payee semantics |
| Redeemer ABI rewardVote=Constr 0, recoverExpired=Constr 1 | `reward_vote_tag(0).` / `recover_expired_tag(1).` (lines 184-185) | Verified: `rewardVote.ts:59` `new DataConstr(0, [])`, `recoverExpired.ts:59` `new DataConstr(1, [])`, README "Spend endpoints" table (README:47-50) |

No silent simplification found: every inexpressible element is recorded in the
header and/or LIMITATIONS cardalog section. The reward-leg posture question is
adjudicated under class 3/observations below.

## 2. Surface legality (class 2) — PASS, no finding

Per-form check against `test/family/locked_fc01/family_vesting_claim.clog` (read
in full this session; sha256 `a806be07…` matches the style-guide pin), the LD-D3
directive forms, and accepted precedents:

- Directive skeleton (lines 151-155): `module/2` → `use_module(cardano_plutus_v3)`
  → `plutus(v3)` → `export_validator/1` — fixture:1-6 order. No datum module —
  sanctioned: no clause consumes a datum schema (CU-084/CU-104/CU-060/CU-162
  skeleton precedent; header lines 137-139 disclose).
- LD-D3 directives (`:- predicate/1`, `:- argument/3`, `:- determinism/2`,
  lines 162-179): authority-sanctioned supplemental forms (CLG-12), used by
  accepted CU-019/CU-011/CU-212; noted not-fixture-attested in the header.
- Tag facts + `selected_*` selectors (lines 184-192): FC05 canonical dispatch
  idiom (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`,
  verified this session).
- Two clause heads dispatching one `export_validator` entry: CLG-09 correct for
  tag-only redeemers (both source redeemers are `Constr n []` — verified in drivers).
- `just(_ExpectedVoter)` (line 206): a novel composition campaign-wide (no accepted
  artifact spells `just(_Var)` — they spell `just(datum_schema(...))`), but grounded:
  `just/1` is the Just 0/1 schema constructor of the imported schema module (CLG-04),
  `_ExpectedVoter` is a CLG-05 named ignore, and the source payload is raw `data`
  (pebble `Spend { ref, optionalDatum: Optional<data> }`, preludeTypesSrc:99-102 —
  verified) for which no datum module exists. The fidelity-correct alternatives are
  worse (`_Datum` would lose the Some-boundary the source enforces; an invented datum
  schema would violate CLG-15). Sanctioned; noted as a pending-route composition.
- `count/2`, `tx_output/2` (lines 229, 232): pre-lock attested (FC03:13, FC05),
  CLG-11 caveat satisfied — pending-route status noted in LIMITATIONS cardalog
  bullet 5.
- No traversal_bound: correct — a repo-wide sweep shows the only traversal_bound
  ever declared in accepted artifacts is `traversal_bound(tx_signer/2,
  signatories_of(1))` (60 occurrences); no output bound form exists, and CU-040
  (accepted) omits the bound for the same count-over-outputs idiom with the same
  LD-D2 reasoning ("an unused bound is a located error", CU-040:79).
- Percent comments only; no `/* */`, `#`, cut, `;`, `->`, `once/1`, `findall/3`,
  negation, assert/retract, host imports, second module, embedded UPLC, foreign
  marker (A7) — file read in full.
- No fabricated literals: constants.ts values (`b11527fb…` idx 0 /
  `1777507200000` / `7f0e0f6f…` — all three verified in
  `src/offchain/constants.ts:3-11`) appear only in comments; the code fabricates
  nothing (CLG-10, CLG-19.3).
- The wave-relevant FC04 minting-shell trap does not apply: this is a spending
  artifact with no mint forms.

## 3. Idiomaticity (class 3) — ONE finding (drives REVISE)

**F-1 (class 3, blocking ACCEPT): bare-underscore selector calls.** The two policy
clauses call the selectors with the anonymous variable — `selected_reward_vote(_).`
(artifact line 208) and `selected_recover_expired(_),` (artifact line 225) — while
the campaign convention is uniform in the other direction: a named `Action`
variable, per the canonical FC05 dispatch.clog:22
(`fc05_claim(Paid, Lower) :- selected_claim(Action), …` — verified this session)
and every accepted artifact (survey this session: ~80 artifacts, 100% named-`Action`
selector calls — CU-019:23 `selected_create_product(Action)`, CU-107 buy clause
`selected_buy(Action).`, CU-212 `selected_accept(Action)` …; the only `_`-shaped
selector calls in the entire corpus are this artifact's two). CLG-05: bare `_` "is
fresh each occurrence but is less self-documenting"; CLG-14 wants policy-descriptive
naming. No recorded justification exists in the header or LIMITATIONS (the lane's
uncertainty list covers lane-id/date and the `<=` orientation — not this).
**Exact correction:** replace line 208 with `    selected_reward_vote(Action).` and
line 225 with `    selected_recover_expired(Action),` (or `_Action` if the checker's
singleton hygiene requires it — the accepted artifacts use plain `Action`).

Non-blocking observations (recorded for the revise lane / controller, none a
finding under the ask's "deviating without recorded justification" law):

- **O-1:** `OutputCount <= 1` (line 230) inverts the CLG-11 DO spelling
  (`2 <= Count`) and both accepted count users (CU-040:145-146, CU-018:
  `1 <= SellerOutputCount`). The deviation IS recorded with a justification
  (LIMITATIONS cardalog uncertainty 3), and var-left-literal-right comparison is
  code-attested at FC06 `refund.clog:12` (`Lower >= 2000`) — so not a finding.
  Advisory harmonization while revising: `1 <= OutputCount`. Note the uncertainty's
  attestation sweep itself is imprecise: 'amount <= vested' (CU-211:68) and
  'duration <= 0' (CU-042:39) occur in comments, not code positions.
- **O-2 (controller-owned, per precedent):** the rewardVote leg is rendered
  rung-(a) expressible-subset fail-open (any tag-0 present-datum spend accepted;
  net weaker/superset, honestly stated per leg) while all four sibling languages
  of this unit render the same leg fail-closed (their LIMITATIONS sections say
  so). The W3-r1 senior review of CU-107 cardalog adjudicated the identical shape
  (tag-gated accept with the leg's only substantive checks dropped as
  inexpressible): "No fidelity finding… posture reconciliation across the unit's
  languages is explicitly controller-owned" (reviews/w3-r1/
  CU-107-…-cardalog/REVIEW.md:75-79, ACCEPT). I follow that precedent: not a
  per-artifact finding; the controller should reconcile the unit's two policy
  stories (pilot-t17 §4b thread (b) concern) when recording coverage.
- **O-3 (citation nit):** header line 50 cites "preludeTypesSrc.ts:100-104 and
  127-131" for ScriptPurpose.Spend's optionalDatum; 100-104 carries the claim
  (Spend arm verified at 99-102, `optionalDatum` at 101), but 127-131 lands on the
  Withdraw/Certificate arms. No material effect.

## 4. Honesty (class 4) — PASS, no finding

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited:

- Source sha256 `6871382b…a4a00`: recomputed, matches (ask + header line 6 + SOURCE.md:9).
- constants.ts deployment values (header lines 33-36): all three verified exactly
  (constants.ts:3-11); "the compiled applied-validator CBOR filename carries the
  gov-action id" verified (`applied-validator-b11527fb…-0.cbor` in the repo root).
- Redeemer ABI + README "Spend endpoints" table: verified (README:45-50;
  rewardVote.ts:59; recoverExpired.ts:59).
- "The source requires NO signature … wrongUserVote fails because the voting key
  differs from the DATUM's voter": verified (wrongUserVote.ts:19-22,70 vs datum :45).
- Pebble citations (commit 9f1ee2edb7d8, present locally under
  `repositories/HarmonicLabs/pebble/9f1ee2edb7d8/`): preludeTypesSrc.ts:85-93
  (Voter = Committee/DRep/StakePool) ✓; :100-104 (Spend optionalDatum) ✓; :226-229
  (IntervalBoundary{boundary, isInclusive}) ✓; :236-243 (Vote No/Yes/Abstain) ✓;
  :310 (votes LinearMap) ✓; expressifyVars.ts ~730 (.finite() comment) ✓;
  SourceTypeMap.ts:197-207 ✓ (actual path `src/compiler/SourceTypeMap.ts`);
  canCastTo.ts:35-46 (RequiresExplicitCast→true) and :57-62 (bool accepts
  TirSopOptT/TirDataOptT) ✓; compiler.rewardVoter.test.ts `Finite{ n } … n >
  this.expiry` ✓ (found at ~:26-35). "No cast-lowering emission": corroborated by
  grep (only expressifyVars.ts mentions "cast" under TirCompiler/; nothing under IR/).
- Relation-sweep claim (header lines 76-81): reproduced independently — same list,
  and no votes-reading relation exists anywhere in the campaign corpus.
- Text-hygiene claims (LIMITATIONS cardalog bullet 8): 22 `:-` directives ✓
  (grep count), paren/bracket balance 0 ✓ (python count), 0 tabs / 0 CRs ✓.
- Net acceptance relation: the per-leg statements re-derived and correct
  (rewardVote: tag ∧ datum ⊃ tag ∧ datum ∧ vote — weaker; recoverExpired: exact
  for finite closed bounds modulo the disclosed one-tick open-bound class). The
  global "weaker — a strict superset, with no stronger class" is accurate for the
  deployment-instantiated artifact per the accepted CU-212 convention (whose
  clauseless legs are stated the same way), and the as-shipped unsatisfiability of
  the recover clause ("unsatisfiable until deployment instantiates them") is
  disclosed in both header (lines 42-44) and LIMITATIONS. No pilot-t17-style false
  direction claim.
- VERIFICATION.md cardalog entry: reproduced exactly (§6). No fake data found.

## 5. License / provenance (class 5) — PASS, no finding

Header carries all A1 fields (artifact lines 1-12): unit id, corpus row CC-0214,
repo `HarmonicLabs/reward-gov-votes`, pin `84b7c677…`, path `src/index.pebble`,
source sha256 (verified), license MIT (verified: `LICENSE` file, "MIT License,
Copyright (c) 2026 Harmonic Laboratories LTD"; matches the corpus row), purpose
spending (matches both source endpoints), base commit `2c2700dcc…` (matches ask),
date 2026-09-29, lane `w5-cu-0214-cardalog` — matches the universal accepted
convention (survey: every accepted artifact uses `w<N>-cu-<NNNN>-cardalog`; e.g.
w1-cu-0211, w2-cu-0212, w3-cu-0213, w4-cu-0225, w5-cu-0228), reviewer field reads
`queued (a senior review is pending; you never self-accept)` — `queued` is correct
for a round-1 artifact and the parenthetical matches the majority convention of
accepted artifacts (CU-011, CU-013, CU-055, …). Module name
`cu214_reward_governance_votes` matches the `cu<NNNN>_<snake>` convention.
SOURCE.md is complete and accurate for the cardalog cell.

## 6. Parse evidence (class 6) — PASS; A6 confirmed

VERIFICATION.md cardalog section records the mechanical gate (command via
`_build/install/default/bin/cardalog` snapshot copy, exit 1, state
`parse-rejected-route-prelock`, first diagnostic
`cardalog check: CLOG-LC2-E-PARSE: …CU-214-reward-governance-votes.clog:151:42-151:42: invalid character '['`).

Reproduced by this review, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.clog:151:42-151:42: invalid character '['
exit=1
```

Identical exit and diagnostic. Line 151 col 42 is the `[` of the module export
list — the locked `module/2` form, i.e. the documented pre-lock route rejection of
locked surface (HARNESS.md baseline class), not an unsanctioned construct.

**a6_confirmed: true** — (a) every locked-surface form used is authority-sanctioned
(§2), and (b) the parse failure is reproduced and logged (above; also recorded in
VERIFICATION.md before this review).

## 7. Checks run (this session)

1. `shasum -a 256` of the artifact and the corpus source (both match).
2. `_build/install/default/bin/cardalog check <artifact>` from the repo root —
   exit 1, diagnostic above.
3. Full reads: `src/index.pebble` (26 lines), `README.md`,
   `src/offchain/constants.ts`, `src/offchain/emulated/{rewardVote,recoverExpired,
   wrongUserVote}.ts`, the locked fixture, the artifact, SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md.
4. Pebble-tree citation verification (preludeTypesSrc, expressifyVars,
   SourceTypeMap, canCastTo, compiler.rewardVoter.test.ts) at the cited commit
   tree `9f1ee2edb7d8`; cast-lowering grep over `TirCompiler/` and `IR/`.
5. Relation sweep (`grep -rhoE "tx_[a-z_]+(/[0-9])?"` over all corpus `.clog`):
   no votes reader; relation list matches the header's claim.
6. Convention surveys over all accepted `.clog` artifacts: lane field, reviewer
   field, module name; selector call shapes (bare `_` unattested outside this
   artifact); traversal_bound declarations (tx_signer-only); `just(` head shapes;
   count-idiom spellings (CU-040:145-146, CU-018); `Var <= literal` attestations.
7. Precedent reads: CU-019, CU-011, CU-212 (clauseless deployment relations, modes,
   call shapes, net-relation wording), CU-084 (:52,:76), CU-107 (buy-leg posture)
   and its w3-r1 review dossier; FC03/FC05/FC06 canonical examples; W3/W5
   selection files (wave membership of cited precedents — all prior-wave accepted).
8. Text hygiene: directive count (22), paren/bracket balance (0/0), tabs/CRs (0/0).
9. LICENSE (MIT) verification in the pinned repo.

## 8. What I did NOT check

- The unit's four sibling-language artifacts (cabol/pascard/adabasic/karda) were
  not reviewed; their LIMITATIONS sections were read only as evidence about the
  unit's posture spread (O-2).
- No corpus code was executed (law); all corpus evidence is read-only file
  inspection. The pebble semantics claims (static cast, Optional-as-bool,
  .finite() raw-n) were verified against source text, not by running the compiler.
- Campaign ledgers (coverage.jsonl, review-log.jsonl, units.jsonl, …) were not
  read; wave membership was established from the wave-selection files and the
  reviews/ directory listing.
- The pebble tree's git-object integrity at `9f1ee2edb7d8` was not verified (only
  file contents at that path).
- No dune build / make was run (forbidden); the pre-existing
  `_build/install/default/bin/cardalog` binary was used as found.
- TxInfo's 0/16 arity was taken from the style guide (consistent with the
  prelude Tx struct read at preludeTypesSrc:296-315), not independently recounted.

## 9. Verdict summary

REVISE — apply F-1 (the only finding): rename the two anonymous selector-call
arguments to the campaign-uniform `Action` at artifact lines 208 and 225. F-1 is
class 3 with a concrete rewrite; all five other rubric classes pass with zero
findings; a6_confirmed is true, so on a clean resubmission the artifact is
recordable as accepted-pending-route (A6). Advisory only: O-1 (`1 <= OutputCount`
harmonization), O-2 (controller-owned unit posture reconciliation), O-3 (the
127-131 citation span).
