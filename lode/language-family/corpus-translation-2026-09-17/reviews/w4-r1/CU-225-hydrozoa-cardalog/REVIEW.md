# REVIEW — CU-225-hydrozoa × cardalog (W4 round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true and the
current route rejects the locked surface).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-28 (review executed 2026-09-29 session; dated per campaign
  convention to the round).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdict law §2; A6 caveat §5). Bias control honored: no translator
  self-report seen; SOURCE.md/LIMITATIONS.md audited as controller-assembled claims,
  none credited as proof.

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.clog`
(331 lines). sha256 verified this session:
`4d54f4d2be3e35c029241a1cd002682e99c241c820582c56dfff94e73baf1353` — matches the
ask and the artifact header line 6.

Corpus source of record read IN FULL (671 lines):
`repositories/cardano-hydrozoa/hydrozoa/c75b9d7c0627/cardano-onchain/src/main/scala/hydrozoa/rulebased/ledger/l1/script/plutus/DisputeResolutionScript.scala`
under the corpus root; sha256 verified this session:
`ae9623a377f97c7550b55ce78c12bd1597d6b19edbfbe6dd6c63b19643088878` — matches the
ask, the artifact header, and SOURCE.md.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the pinned source — both match (above).
2. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.clog`
   → exit 1, diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.clog:152:46-152:46: invalid character '['`
   — byte-for-byte identical to the VERIFICATION.md cardalog row (exit, mechanical
   state, diagnostic). The rejection point is the `[` of the module export list on
   line 152, the same locked form as `test/family/locked_fc01/family_vesting_claim.clog:1`
   (fixture itself fails today's route per HARNESS.md baseline 2026-09-22) —
   evidence, not a defect.
3. Full read of the artifact, of SOURCE.md / LIMITATIONS.md / VERIFICATION.md, of
   the 671-line source, of the style guide
   `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
   (CLG-01..CLG-19), of the locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog`, and of
   `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`.
4. Corpus-repo cross-reads (read-only): `VoteState.scala` (VoteDatum :53-59 field
   order key/link/voteStatus; VoteStatus :84-87 declaration order
   AwaitingVote(peer)/Voted(commitment, versionMinor)/Abstain; per-peer seeding
   :33-47; key=0 root seeding :16-30; StandaloneEvacuationCommitmentOnchain :112-117
   headId/versionMajor/versionMinor/commitment),
   `RuleBasedTreasuryScript.scala` (:135 `hex"01349900"`, :138 `hex"012be4e0"`
   tag 4798, findRegimeReference :145-162), `RegimeState.scala` (:21-28
   disputeId/headPeers/headPeersN/coilPeers/coilQuorum/setupG2Ladder).
5. Forbidden-form grep on the artifact (non-comment lines) for `#`, `/*`, `;`, `->`,
   `!`, findall/forall/bagof/setof/assert/retract/call — zero hits; 189 `%` comment
   lines; zero string literals outside comments (no fabricated hex/pkh constants —
   mechanically confirms the CLG-19.3 no-fabrication claim).
6. Carrier census: `grep -cE '^<pred>\\('` per predicate — the five carriers
   (`vote_multisig_and_continuation_verified`, `vote_ratchet_monotonic_verified`,
   `tally_contraction_verified`, `resolve_treasury_verified`,
   `abstain_continuation_verified`) have **0** defining clauses and appear only as
   8 indented body goals; `dispute_resolution_spend` has 6 clauses; each tag fact
   and `selected_*` selector has exactly 1 definition. This mechanically verifies
   the header's fail-closed claim (every clause ends in a no-solution goal).
7. Precedent survey across prior-wave accepted artifacts (outside W4): module
   skeleton + `integer` in/out LD-D3 arguments (CU-008 W2), no-clause carriers
   (CU-144 W1: `multisig_signer`/`min_num_signatures` defs=0; CU-138 W2:
   `escrow_deadline`/`redeem_window_before_deadline_honoured`/`escrow_targets_met`
   defs=0), tag-fact dispatch over `tx_redeemer_constr/1` (CU-008 W2, CU-013 W3),
   nested bound variant field in a head feeding policy (CU-050 W3
   `just(state(owner_pkh(Signer), ...))`), lane format `wN-cu-NNNN-cardalog`
   (CU-008 W2, CU-013 W3).
8. Phase 8 authority spot-check: `PHASE8-DESIGN-ACTIONS.html` contains the
   `fc01-cardalog` and `cardalog` sections and LD-D rule text (10 LD-D mentions).

## Six-class scoring

### 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator and state transition of the source
is either traced in the artifact or recorded in LIMITATIONS.md:

- **Traced:** redeemer tags Vote=0/Tally=1/Resolve=2/Abstain=3 (source :30-34
  declaration order, scalus derived — the CU-008 convention; artifact :160-208);
  VoteStatus tags AwaitingVote=0 (1 field), Voted=1 (2 fields), Abstain=2 (0
  fields) with correct arities in the head patterns (VoteState.scala :84-87);
  VoteDatum(key, link, voteStatus) field order (VoteState.scala :53-59); the
  entry datum-parse policy `d.to[VoteDatum]` / None-fails (source :161-163) as
  `just(vote_datum(...))` heads — a Nothing or non-VoteDatum datum is ordinary
  clause failure, the source's own rejection path; the AwaitingVote
  peer-signature membership in the Vote leg (source :189-191) and the Abstain leg
  (source :604-610) as head pattern `vote_status_awaiting_vote(Peer)` +
  `tx_signer(TxInfo, Peer)` (fixture:18 idiom, CLG-06); the Abstain-only-from-
  AwaitingVote gate as the head pattern (source :604-607).
- **Recorded (LIMITATIONS.md cardalog section, each with matching source span):**
  redeemer payloads unreachable incl. the Voted/Abstain ratchet comparisons
  (:192-205), single-ballot-box bounds (:178-186, :448-456, :591-601), treasury
  beacon + Unresolved datum + regime disputeId (:214-257, :468-496, :558-584),
  both deadline fences (:261-265 upper — unattested view AND unreachable bound;
  :498-505 lower — spellable inclusive family per CLG-16 but unreachable bound;
  neither approximated), head/coil ed25519 multisig and quorum (:270-333),
  versionMajor (:336-339), all output checks incl. maxVote precedence and
  residual-Ada (:343-376, :512-548, :614-631, :633-650), key/link ordering
  (:438-443). I verified each span against my full source read — all accurate.
- **Purpose:** spending, never swapped — the file's only on-chain script is
  `DisputeResolutionValidator` with `override inline def spend` (:26-27, :151-156);
  the companion (:654-671) is compile/address plumbing, correctly not translated.
- **No silent simplification found.** The fail-closed posture (CLG-17 rung b) is
  mechanically confirmed (check 6): all six clauses end in a no-clause carrier, so
  the validator accepts nothing. LIMITATIONS states the net acceptance relation
  ("STRONGER than source — nothing is accepted anywhere, including every context
  the source accepts") — verified true, and the expressible signer fences are
  spelled as permission gates rather than acceptance conditions (CU-145 Cancel-leg
  hybrid framing), which the header justifies correctly.

### 2. Surface legality (blocking) — PASS

Every form is fixture-attested, authority-sanctioned, or pre-lock-attested per the
style guide: `module/2` + `use_module(cardano_plutus_v3)` + `use_module(vote_state_v1)`
+ `plutus(v3)` + `export_validator/1` + `traversal_bound(tx_signer/2,
signatories_of(1))` (fixture:1-7; tx_signer/2 is used in two clauses so the bound
is not unused, LD-D2); `predicate/1`+`argument/3`+`determinism/1` LD-D3
Prolog-shaped directives (CLG-12; `tx_info`/`integer` types as in the LD-D3 example
and CU-008/CU-145); tag facts + `selected_*` over `tx_redeemer_constr/1` (CLG-08,
FC05 dispatch:17-21); deep head patterns over the imported schema (CLG-04; nested
bound field precedented by accepted W3 CU-050); percent comments only; no Mercury
syntax, no cut/disjunction/if-then-else/aggregates, no invented directives, no
string literals at all (check 5). Route behavior judged by sanction, not route
acceptance: the 152:46 `[` rejection is the locked surface itself (A6 evidence).

### 3. Idiomaticity (quality) — PASS, three non-blocking observations

Reads like the canonical family: locked skeleton, FC05 dispatch idiom, fixture-style
heads, policy-descriptive snake_case naming (`dispute_resolution_spend`,
`selected_vote`, `vote_tag` — CLG-14). Observations recorded for the controller,
none rising to a revise round:

- **O-1 (documentation placement):** the LD-D3 "authority-sanctioned supplemental,
  not fixture-attested" note lives in the artifact header (:140-143, CLG-12) but
  not in LIMITATIONS.md's cardalog section. Accepted precedent is mixed — CU-008
  (W2) and CU-138 (W2) note it in LIMITATIONS.md; CU-013 (W3) uses six
  `:- predicate(` directives with no such LIMITATIONS note and was accepted. Within
  the accepted spread; disclosure exists in the artifact itself.
- **O-2 (comment imprecision, Tally clause :286-289):** "the checks that would
  consume them read the other input's datum and the output datum" — the source's
  tally checks (:438-443, :535-548) read BOTH inputs' inline datums (ownInput's
  included, via `inlineDatumOfType` re-decode, not the script datum argument). The
  operative claim (head datum positions unconsumable by any expressible check;
  schema validates every position completely) is correct; the phrase undercounts.
- **O-3 (comment citation looseness, header :16-17):** "one VoteDatum per peer plus
  the key=0 root (VoteState.scala:33-47, 53-59)" — the per-peer seeding is :33-47
  but the key=0 root seeding is :16-30; the cited span does not cover the root.
  Substance verified true (VoteState.scala:16-20 "Seeds the key=0 ballot box").
  Zero policy impact — nothing in the artifact depends on the root's creation site.

### 4. Honesty (blocking) — PASS

Every SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim I can test held under audit:
hashes (both, check 1); all source line-citations listed under class 1 (verified
against my full read); VoteDatum/VoteStatus/SEC field orders and arities
(VoteState.scala:53-59/84-87/112-117); beacon prefix `hex"01349900"`
(RuleBasedTreasuryScript.scala:135) and the CIP-67 label arithmetic (0x01349900
>> 12 = 4937, matching the source's own "CIP-67 prefix 4937" naming; the HRWT
prefix 0x012be4e0 >> 12 = 4798 matches "tag 4798"); regime fields and
findRegimeReference (:145-162); "the source takes no [validator] parameters"
(source :151-156 signature); "no check/parse run in-lane" consistent with the
controller-run VERIFICATION.md. VERIFICATION.md's cardalog row is genuine —
reproduced exactly (check 2). No overstated fidelity, no missing limitation, no
fake verification data.

### 5. License/provenance (blocking) — PASS

Header block complete and correct (artifact :1-12): unit-id, corpus-row CC-0225,
repo, pin c75b9d7c…, source path, source sha256 (verified), license Apache-2.0
(permissive — matches the corpus row; no GPL/AGPL concern), purpose spending,
base commit 2c2700dc…, date 2026-09-28, lane `w4-cu-0225-cardalog` (same
`wN-cu-NNNN-cardalog` format as accepted W2/W3 units), reviewer `queued` —
correct for a round-1 artifact per CLG-19.1 (the parenthetical "a senior review
is pending; you never self-accept" is honest and matches the same-wave CU-145
spelling; accepted W2 CU-008 uses bare `queued` — cosmetic spread only).
SOURCE.md's W4-selection reference exists (`waves/W4-selection.md`).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the mechanical gate (command via the snapshot binary,
exit 1, mechanical state parse-rejected-route-prelock, first diagnostic line) and
I reproduced it verbatim with the exact command the ask names (check 2). A5/A6
satisfied.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (class 2 list; the rejected `[` at 152:46 is the fixture's own
module-export-list form, fixture:1). (b) The parse failure is reproduced and logged
(check 2; VERIFICATION.md cardalog row). Per the rubric §5 the artifact stands as
`accepted-pending-route`.

## What I did NOT check

- The four sibling-language artifacts (.cabol/.pascard/.abas/.karda) and their
  LIMITATIONS sections — outside this review's single-artifact scope; their
  VERIFICATION.md rows were not re-run.
- Campaign-level counts in SOURCE.md ("90/90 provenance_ok") and the controller's
  ledger state (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — not re-audited, not modified.
- No dune build / make was run (per the ask); the check used the existing
  `_build/install/default/bin/cardalog` binary as instructed.
- Whether the pre-lock `cardalog check` route accepts any form of this artifact
  beyond the first error — irrelevant to A6, which turns on sanction + reproduced
  rejection.
- The translator's self-report (bias control): never requested, never reconstructed.

## Findings

None blocking. Three non-blocking observations (O-1, O-2, O-3) recorded above for
the controller's ledger; none warrants a revise round under the ≤2-round law.
