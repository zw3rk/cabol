# REVIEW — CU-143-plutus-apps-use-case-governance x cardalog (W5 round 1)

**Verdict: ACCEPT** (accepted-pending-route per rubric §5 / plan A6: a6_confirmed = true
and the base-commit route rejects the locked surface — reproduced this session).

- Reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after
  the Kimi allowance was exhausted (fourth substitution; CLAUDE.md); reviewer is not
  the author lane.
- Date: 2026-09-29 (review session). Campaign base commit:
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Wave: W5, review round 1 (campaign plan
  T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.clog`
  (395 lines, sha256 `07bc96c02f6eda53307cb85f5c80f7cfa9c3441ab152b3e695a81fff7cc92155`,
  recomputed this session via `shasum -a 256` — matches the ask).
- Corpus source of record: IntersectMBO/plutus-apps @ `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
  `plutus-use-cases/src/Plutus/Contracts/Governance.hs`, expected sha256
  `82638baf1c9ee8df732e1194984577bb4091e48b8b0d57117c169caf53c5626b` — recomputed this
  session, matches; read IN FULL (263 lines). Corpus tree was only read, never
  executed; nothing inside it was written.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`. Style
  authorities: `sections/cardalog.md` (CLG-01..CLG-19), the locked exemplar
  `test/family/locked_fc01/family_vesting_claim.clog` (sha256 recomputed this session:
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — matches the
  style guide's pin), the FC00–FC07 cardalog examples (FC05 `dispatch.clog` and FC06
  `dispatch.clog` read in full this session), and the Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (extracted at the load-bearing passages — see classes 2/4).
- Bias control: the translator's self-report was not in the repo and was not
  requested or reconstructed. SOURCE.md/LIMITATIONS.md (controller-assembled) were
  audited claim-by-claim; none credited as proof.

## Six scored classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator and state transition of the source is
either traced in the artifact or recorded as a gap. Verified against the full source
read:

- Redeemer tags: GovInput declaration order (source :104-109, `unstableMakeIsData`
  :255) gives MintTokens=0, ProposeChange=1, AddVote=2, FinishVoting=3, Check=4;
  artifact `mint_tokens_tag(0)`/`propose_change_tag(1)`/`add_vote_tag(2)`/
  `finish_voting_tag(3)` (.clog:296-299) match. Check (Constr 4) has no clause —
  the source's own catch-all (`_ -> Nothing`, :208) makes the pinned validator
  reject it (OnChain.hs:140, verified below), so no-clause is behavior-equal, and
  the header says exactly this (.clog:139-144) without fabricating a tag fact.
- Datum shapes in source field order: GovState(law, mph, voting) :96-100 →
  `gov_state/3`; Voting(proposal, votes) :89-91 → `voting/2`; Proposal(newLaw,
  tokenName, votingDeadline) :78-84 → `proposal/3` (.clog:185-199, 324-391).
- Leg-by-leg state discrimination: MintTokens any-state (source arm `GovState{mph}`,
  :187) → `gov_state(_Law, _Mph, _Voting)` (.clog:324-329); ProposeChange
  voting==Nothing (:193) → `nothing` (.clog:340-345); AddVote (:197) and
  FinishVoting (:204) voting==Just → `just(voting(proposal(...), _Votes))`
  (.clog:359-369, 381-391). A ProposeChange while voting is open fails the head and
  no other clause selects tag 1 — ordinary clause failure, mirroring the catch-all.
- Every source constraint/guard rides a declared no-clause carrier with the gap
  recorded in the header, mapped to source lines I re-checked: MintTokens — the
  `zip initialHolders tokenNames` fold (:188-190), per-holder `mustPayToAddress`
  (:189), `mustMintValue (noAdaValue total)` (:191), unchanged-value continuation
  (:191) → `token_distribution_honoured/1`; ProposeChange — `ownsVotingToken`
  (:194 = :181) and the `Just (Voting proposal empty)` continuation (:195) →
  `proposal_token_paid/1` + `voting_opened/1`; AddVote — token payment (:200),
  `Interval.lessThan (votingDeadline p - 1)` (:199, :201) and the map insert
  (:198, :202) → `vote_token_paid/1` + `vote_window_honoured/1` +
  `vote_recorded/1`; FinishVoting — the `Sum ayes` fold (:205), `ayes >=
  requiredVotes` (:206) and the law-flip/close continuation (:206) →
  `aye_threshold_met/1` + `law_updated/1`. All eight carriers are declared
  (.clog:271-294) and none has a defining clause (whole file read).
- No fence fabricated: FinishVoting's source constraints are `mempty` (:206) and the
  artifact adds none — stated (.clog:129-132) and true in the source.
- Pinned-machinery claims verified first-hand in the corpus tree this session:
  OnChain.hs :98-100 (RedeemerType/DatumType = GovInput/GovState), :137
  (`mustPayToTheScriptWithInlineDatum` re-lock), :140 (Nothing → S6 reject);
  MonetaryPolicies.hs :30-31 ("checks whether the validator script was run in the
  minting transaction"), :33, :41-46 (`forwardToValidator` accepts iff some input
  of the minting tx carries the validator's ScriptCredential hash).
- The signature-free claim verified: `grep -in 'signed\|signat' Governance.hs` → no
  matches (exit 1). Constraint inventory verified exactly:
  `mustPayToAddress` (:181, :189), `mustMintValue` (:191), `mustValidateInTimeRange`
  (:201) — nothing else. So omitting `traversal_bound/2` (no `tx_signer/2` goal
  exists anywhere in the artifact) is correct, not an omission: an unused bound is a
  located error (LD-D2; CU-142/CU-135/CU-145 precedent).
- The upper-bound reading of the AddVote fence verified in the pinned tree:
  `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs:78-82` —
  `lessThan a` = `[-∞,a)`. The artifact records it as an upper bound and declines
  to approximate with the lower-bound view — the honest posture (CU-145 Pay /
  CU-138 Redeem record).
- Purpose spending, not swapped: the file's only on-chain script is the spending
  `mkValidator`/`typedValidator` (:156-166); the minting half (forwarding MPS,
  :223) is recorded as a gap with the CU-084-recorded disposition — I verified
  accepted CU-084's header carries exactly that record ("The minting half has no
  attested purpose constructor in the locked head schema", CU-084 .clog:31-32).
- Net acceptance relation honestly stated and structurally true: every clause body
  contains a carrier with no clauses, so no clause yields a solution — strictly
  stronger than the source (rejects every context, including all the source
  accepts; accepts nothing the source rejects) — CLG-17(b) fail-closed, with the
  required net-relation sentence present in header and LIMITATIONS.
- Parameters: baseTokenName off-chain-only (:126 consumed only via mkTokenName
  :171-172, :225 — verified); initialHolders/requiredVotes have on-chain call sites
  (:190, :206) but only inside gapped guards; no relocation, no fabricated literal.
  `Ada.lovelaceValueOf 1` (:224), `isFinal _ = False` (:154), `mkStateMachine
  Nothing` (:152) all recorded in the header.

Non-blocking observations (not findings): the header's off-chain enumeration omits
the trivial accessor `getLaw` (:113-114) — not policy-bearing; LIMITATIONS.md
cardalog says "ownsVotingToken :181, used :189/:194/:200" — at :189 the same
`mustPayToAddress` constraint is spelled inline in the fold rather than called via
ownsVotingToken (the artifact header states :189 precisely).

### 2. Surface legality (blocking) — PASS

- Skeleton matches the locked fixture's directive order
  (`test/family/locked_fc01/family_vesting_claim.clog:1-7`): `module/2` (unit
  snake_case name) → `use_module(cardano_plutus_v3)` → `use_module(governance_state_v1)`
  → `plutus(v3)` → `export_validator(governance_state_machine_spend/1)`
  (.clog:230-235). No invented directives, no second module, no host imports.
- Comments are `%`-only throughout (whole file read; no `/* */`, `#`, or slash
  forms). No `->`, `;`, `!`, `once/1`, `findall/3`, `forall/2`, negation, assert,
  or recursion anywhere — branching is alternative clauses only (CLG-08).
- Entry: `export_validator/1` + one `semidet` predicate of one ground context
  argument; purpose stated structurally by `spending_script(_TxOutRef, just(...))`
  in the head (CLG-03/CLG-04), exactly the fixture's path shape.
- Redeemer dispatch: tag facts + `selected_*/1` over `tx_redeemer_constr/1` — the
  FC05/FC06 attested idiom (verified in
  `examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog:21-22`).
- LD-D3 directive forms verified verbatim against the Phase 8 authority
  (`PHASE8-DESIGN-ACTIONS.html`, LD-D3 block): `:- predicate(p/1).`,
  `:- argument(p/1, 1, tx_info, in).`, `:- determinism(p/1, semidet).` — the
  artifact's 36 declarations (.clog:247-294) match the sanctioned shapes; `in`/`out`
  usage (tags in, selectors out, carriers in) is coherent.
- `nothing` in head code position (.clog:345) — the one judgment call, and it is
  sanctioned: the Phase 8 authority records the option encoding (`Just value =
  Constr 0 [value]` / `Nothing = Constr 1 []`, "Nothing tag 1 with no fields follows
  each language's declared failure path"); the locked fixture attests the `just/1`
  side of the same schema position (fixture:14-15); CLG-03 explicitly contemplates
  Nothing-datum head matching; and accepted CU-027's header records "spellable in
  isolation as the option nothing in the head, the CU-088 vocabulary"
  (CU-027 .clog:50). I ran the corpus-wide scan: the only code-position `nothing`
  in any `.clog` under examples/corpus-idiomatic/ is this artifact's own line 345 —
  exactly matching its self-flag ("first code-position use - flagged for review",
  .clog:193-195; LIMITATIONS uncertainty 1). Using the sibling constructor of a
  fixture-attested schema position is not invented syntax and not cross-language
  leakage.
- Datum module `governance_state_v1` lane-declared — the CLG-15 recorded posture
  (schema product modules not resolvable at base → A6), same convention as accepted
  CU-145 (`multisig_state_v1`) and CU-142 (`game_state_v1`); its distinct name is
  justified in the header (.clog:199-203).
- Wave-relevant mint-form hazard: absent — the artifact composes `plutus(v3)` with
  a spending head only and contains no `MintsExactlyOne`/`AuthoritySpent`-class
  mint forms (whole file read); the known grammar-failing composition does not
  occur.

### 3. Idiomaticity (quality) — PASS

- Reads exactly like the accepted same-repo family shell (CU-145 read in full this
  session; CU-142 carrier framing grepped): same header discipline, same
  directive blocks, one clause per leg with a source-line-anchored comment, same
  net-relation sentence. Naming is policy-descriptive snake_case with meaningful
  uppercase variables (CLG-14); named ignores `_Redeemer`/`_TxOutRef`/`_Law`/
  `_Mph`/… each occur once per clause (CLG-05).
- Byte hygiene verified: 0 tab bytes, 0 trailing-whitespace lines, 0 non-ASCII
  bytes (portable greps + `tr` sweep over the 395-line file).
- Lane id `w5-cu-0143-cardalog` matches every accepted wave header (CU-145:
  `w4-cu-0145-cardalog`); CLG-19.2's literal `wave-` spelling was superseded by
  accepted practice, and this unit's sibling sections record that justification —
  consistency with precedent, not a deviation.
- Observation only (controller's assembly, not the artifact): CU-145's
  LIMITATIONS.md carried an explicit "LD-D3 directive forms (authority-sanctioned
  supplemental)" line; CU-143's cardalog section does not restate it — the CLG-12
  disclosure is carried in the artifact header (.clog:219-223) and in-file comment
  (.clog:242-246), and the pending-route limitation is in LIMITATIONS bullet 10,
  so the substance is satisfied; placement nit for the controller at recording
  time.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md (cardalog
sections) was audited; none overstated, none fabricated:

- Provenance "verified by lane" → both sha256 recomputed this session, match.
- "eight declared-without-clauses carriers" → counted: exactly 8 declared, 0
  defining clauses.
- "net acceptance strictly stronger … rejects everything" → structurally true (every
  clause body contains a carrier with no solutions).
- "Mint-field read (mustMintValue, :191)" / "ownsVotingToken :181" / "lessThan
  (deadline-1) (:199)" / "votes map (:91)" / "voting opened :195, vote insert
  :198/:202, law flip/close :206" / "forwarding MPS … :223" — every line citation
  re-checked against the source; all correct.
- "no signature anywhere" (header) → grep reproduced, no matches.
- Constraint inventory (header) → grep reproduced, exactly the three claimed.
- OnChain.hs:137/140/98-100 and MonetaryPolicies.hs:30-31/33/41-46 "verified this
  session" claims → re-verified by me now; the quoted doc phrase at :30-31 is
  verbatim in the pinned file.
- The self-flagged uncertainty (first code-position `nothing`) → confirmed accurate
  by my corpus-wide scan.
- Companion typo, non-blocking: LIMITATIONS cardalog line 80 reads
  "initialHolders/requiredVolumes" for `requiredVotes` — controller-assembled text,
  meaning unambiguous, artifact spells the field correctly everywhere.

### 5. License/provenance (blocking) — PASS

Header carries all required fields, each verified: unit-id, corpus-row CC-0143,
repo IntersectMBO/plutus-apps, pin dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a, path,
source-sha256 (byte-verified), license Apache-2.0 (permissive; no GPL/AGPL
hygiene issue), base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date
2026-09-29, lane w5-cu-0143-cardalog, purpose spending. Reviewer field reads
`queued (a senior review is pending…)` — correct for a round-1 artifact per the
ask (queued-plus-reviewer-id is only for artifacts already through an earlier
round). SOURCE.md agrees with the header on every field.

### 6. Parse evidence (blocking) — PASS

- VERIFICATION.md (cardalog section) records command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the first diagnostic line.
- Reproduced this session, exactly as the ask names it:
  `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.clog`
  (run from /Users/angerman/Projects/zw3rk/cabol; no dune/make invoked) →
  **exit 1**, diagnostic:
  `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.clog:230:50-230:50: invalid character '['`
  — the `module/2` export-list bracket at line 230 column 50, the same
  locked-surface rejection class as the HARNESS baseline for the locked fixture
  (`1:33: invalid character '['`). Evidence, not a defect.
- Observation: VERIFICATION.md's recorded diagnostic is a width-truncated prefix
  of the true first line (it ends `…clog:2`, eliding `30:50-230:50: invalid
  character '['`); error code, path, exit and mechanical state all match my
  reproduction. The sibling-language rows show the same truncation pattern, so it
  is a recording-width artifact of the controller's gate, not a misstatement.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: the fixture's directive skeleton and head path, the
FC05/FC06-attested tag-dispatch idiom, LD-D3's verbatim directive forms, the
authority-recorded option constructors (`just/1` fixture-attested, `nothing` =
Constr 1 per the Phase 8 encoding and the CU-027/CU-088 recorded vocabulary), and
the CLG-15-recorded lane-declared datum-module posture. (b) The parse failure is
reproduced and logged above. The artifact may be recorded
**accepted-pending-route**.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on artifact and corpus source — both match the ask's pins.
2. Full reads: Governance.hs (263 lines, corpus tree, read-only), the artifact
   (395 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, style guide
   `sections/cardalog.md`, locked fixture, FC05/FC06 `dispatch.clog`, CU-145
   artifact (precedent shell).
3. `grep -in 'signed\|signat' Governance.hs` (in corpus tree) → exit 1 (no match).
4. `grep -n 'must[A-Z]\|Constraints\.' Governance.hs` → exactly
   mustPayToAddress :181/:189, mustMintValue :191, mustValidateInTimeRange :201.
5. Numbered reads of `plutuse-contract/…/StateMachine/OnChain.hs` 90-145 and
   `plutus-script-utils/…/V2/Typed/Scripts/MonetaryPolicies.hs` 25-50 (corpus
   tree, read-only) — claims verified.
6. Numbered read `plutus-tx-constraints/…/ValidityInterval.hs` 72-90 → `lessThan`
   = `[-∞,a)`.
7. `cardalog check` on the artifact (command above) → exit 1, CLOG-LC2-E-PARSE at
   230:50 `invalid character '['`.
8. Corpus-wide code-position `nothing` scan over all
   `examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` (awk skipping `%`
   lines) → only CU-143's own :345.
9. Phase 8 authority extraction (python over the HTML) → LD-D3 directive forms and
   the `Nothing = Constr 1 []` option encoding.
10. Byte hygiene: 0 tabs, 0 trailing whitespace, 0 non-ASCII/control bytes.
11. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → matches
    the style guide pin.

## What I did NOT check

- The unit's four sibling-language artifacts (cabol/pascard/adabasic/karda) — out
  of scope for this review; their LIMITATIONS/VERIFICATION rows were read only as
  context.
- No dune build or make was run (forbidden by the ask); the `cardalog` binary was
  used as found at `_build/install/default/bin/cardalog`.
- No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) was read or written; the accepted
  status of cited precedent units (CU-027/084/088/135/137/138/142/145 et al.) is
  taken from the ask's statement that W1-W4 artifacts are accepted, plus the
  artifacts' own headers.
- The V2-typed-validator-on-`plutus(v3)` rendering is accepted on the same-repo
  precedent chain (CU-135/137/142/145), not re-derived from the substrate.
- Whether `governance_state_v1` resolves as a product library was not (and cannot
  be) tested at the base pin — that is precisely CLG-15's recorded A6 posture.
- No corpus code was executed; the corpus root was never written.
