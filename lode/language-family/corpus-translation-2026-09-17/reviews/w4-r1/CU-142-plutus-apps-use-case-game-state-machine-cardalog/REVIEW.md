# REVIEW — CU-142-plutus-apps-use-case-game-state-machine x cardalog (W4 round 1)

**VERDICT: ACCEPT** (accepted-pending-route — a6_confirmed = true and the base-commit
`cardalog check` route rejects the locked surface at the same locked form the byte-locked
fixture itself fails on, reproduced below).

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction after
  the Kimi allowance was exhausted (fourth substitution, CLAUDE.md). Reviewer is not the
  author lane.
- Date: 2026-09-28 (review session; campaign date convention per the ask).
- Campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Round: W4 review round 1 (campaign plan T-21). Revise rounds consumed: 0.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes). Style authority: `sections/cardalog.md` (CLG-01..CLG-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog`, FC00–FC07 cardalog exemplars,
  Phase 8 authority `PHASE8-DESIGN-ACTIONS.html`.
- Bias control: the translator's self-report was neither in the repo nor requested;
  SOURCE.md/LIMITATIONS.md were audited as controller-assembled claims, none credited
  as proof without my own verification.

Artifact under review:
`examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.clog`
(237 lines) — sha256 `7c13be0b047c6ece697dbea61e469eb67092b1a727ff099c92d265f5addff421`,
recomputed this session by my own `shasum -a 256`, equals the dispatch value.

Corpus source of record:
`…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/GameStateMachine.hs`
(274 lines) — read IN FULL this session; sha256 recomputed =
`379c88ce361535611754df4b6a45b824497a7956f9dd7b369a417cc1decfa12a`, equals the expected
value and the artifact header `:6`.

## 0. Method

Full read of the source and the artifact; line-by-line fidelity trace of the transition
function, datum/redeemer shapes, constraint inventory and parameter treatment; audit of
every testable claim in the artifact header, the unit's SOURCE.md/VERIFICATION.md and the
cardalog section of LIMITATIONS.md; independent reproduction of the parse gate; form-by-form
legality check against the locked fixture, LD-D1..LD-D4 and CLG-01..CLG-19; convention
comparison against accepted prior-wave cardalog artifacts (CU-017 pilot, CU-135/CU-138 W2,
CU-137 W3, CU-123/CU-024 W2). No builds, no corpus-code execution, no writes outside this
dossier.

## 1. Class 1 — Fidelity (blocking): PASS

The source's on-chain policy is the state-machine transition (source `:192-219`) compiled
through `SM.mkValidator` (`:229-231`) into a V2 spending validator, plus a forwarding
minting policy (`:240-241`). Trace:

- **States and tags.** `GameState` = `Initialised mph tn s` | `Locked mph tn s` |
  `Finished` (`:156-165`, `unstableMakeIsData :268`) → Constr 0/1/2 in source field order
  (MintingPolicyHash, TokenName, HashedString). The artifact's datum module mirrors this:
  `game_state_initialised(PolicyId, TokenName, Secret)` / `game_state_locked/3` /
  `game_state_finished/0` (artifact header `:117-120`), and the clause heads use exactly
  those constructors with three named ignores (`.clog:211-213`, `.clog:230-232`).
  `GameInput` = `MintToken` | `Guess …` (`:180-186`, `:270`) → tag facts `mint_token_tag(0).`
  `guess_tag(1).` (`.clog:188-189`). Both match declaration order.
- **Leg 1 (Initialised, MintToken)** — source `:198-205`: constraint
  `mustMintCurrency mph tn 1` (`:199`), continuation `Locked mph tn s` with unchanged
  value. Artifact clause 1 (`.clog:206-216`): head = Initialised datum + tag-0 dispatch,
  body ends in `guess_token_minted(TxInfo)` — a declared, clauseless carrier
  (`.clog:178-180`). The mint constraint and the unchanged-value continuation are recorded
  as gapped (header `:50-60`, LIMITATIONS cardalog items). Correct pairing: no other
  (state, input) combination selects this clause, matching the source's `(Initialised…,
  MintToken)` arm.
- **Leg 2 (Locked, Guess)** — source `:206-218`: guard `checkGuess` (`:207`, def
  `:176-177`), constraints `mustPayToAddress guessTokenRecipient (token mph tn)` (`:208`)
  and `mustMintCurrency mph tn 0` (`:209`), `newValue = oldValue - takenOut` (`:210`,`:216`),
  continuation `Finished` iff the ADA component of `newValue` is zero else
  `Locked mph tn nextSecret` (`:213-215`). Artifact clause 2 (`.clog:225-236`): head =
  Locked datum + tag-1 dispatch, body ends in `guess_preimage_proven(TxInfo)` +
  `guess_settlement_honoured(TxInfo)` — both declared, clauseless (`.clog:181-186`).
  All five elements are itemized as gapped checks in the header (`:62-80`) and in
  LIMITATIONS cardalog items (checkGuess incl. the CLG-15 redeemer-pattern +
  pre-lock-`sha256_eq/2` double gap; payment; burn; value subtraction; ADA-component
  continuation choice). The ADA-only reading of `Value.isZero (Ada.toValue $ Ada.fromValue
  newValue)` (`:213`) is faithful — `Ada.fromValue` extracts only the lovelace part.
- **Catch-all** — source `:219` (`_ -> Nothing`): no clause matches `game_state_finished`,
  and no clause pairs the Initialised datum with the Guess tag or vice versa; recorded in
  the header (`:121-128`) with the isFinal citation (`:226-227`). Faithful: Finished-state
  UTXOs are unspendable in the source's compiled validator too (transition returns Nothing
  from a Finished old state).
- **Dual purpose** — the file defines the spending validator (`:229-238`) AND
  `mintingPolicy = Scripts.forwardingMintingPolicy (typedValidator gp)` (`:240-241`). The
  artifact renders the spending half as the exported entry and records the minting half as
  a gap with the recorded campaign disposition (header `:34-48`). I verified the forwarding
  doc claim myself in the pinned repo:
  `plutus-script-utils/src/Plutus/Script/Utils/Typed.hs` haddock reads "The minting policy
  that forwards all checks to the instance's validator" (my `sed -n '120,140p'`). The
  expressible-purpose-with-gap-recorded rule is satisfied; the purpose is not swapped
  (`% purpose: minting+spending`, `.clog:8`).
- **GameParam** (`:72-77`) — no on-chain consumer (source comment `:189-190`; transition
  binds it `_` at `:197`). Not relocated, no deployment relation invented, recorded per
  CLG-19.3 with the CU-019/CU-137 no-call-site posture (header `:91-105`). Verified
  against the source text.
- **No-signature / no-time claims** — the artifact claims the constraint inventory is
  exactly `mustMintCurrency` (`:199`,`:209`) plus `mustPayToAddress` (`:208`) and that no
  signer or validity-range constraint exists. I reproduced the grep myself:
  `grep -rn 'signed\|signat' <pinned GameStateMachine.hs>` → no matches (exit 1), and my
  full read confirms the three Constraints call sites. Omitting `traversal_bound/2` is
  therefore correct (LD-D2: unused bounds are located errors).
- **Library machinery** — "no thread token" (`mkStateMachine Nothing`, `:225`) verified
  against the pinned repo: `plutus-contract/src/Plutus/Contract/StateMachine/ThreadToken.hs:99`
  `checkThreadToken Nothing _ _ _ = True`. The SM on-chain wrapper
  (`StateMachine/OnChain.hs:114-141`) contributes the continuation-output/value
  enforcement; the artifact's fail-closed clauses reject every context, so no
  library-enforced relation is bypassed (see the net relation below).

**Net acceptance relation (CLG-17):** stated as "stronger than the source — every
admissible context is rejected here" (header `:82-89`). Mechanically true on my read: all
three carriers (`guess_token_minted/1`, `guess_preimage_proven/1`,
`guess_settlement_honoured/1`) have LD-D3 directives and no defining clauses
(`.clog:178-186`), so neither policy clause' body can complete — the entry has no
succeeding clause. Reject-all with the drain rationale for why head+tag-only acceptance
would be unauthorized (header `:56-59`, `:76-79`). Posture ladder rung (b) correctly
invoked with the net-relation sentence present (CLG-17 requires it).

Informational (non-blocking) fidelity note: the SM library's S3 whole-value-zero-on-final
tail (`StateMachine/OnChain.hs:129-130`) is recorded in this unit's cabol LIMITATIONS
section but not in the cardalog section; cardalog's own inventory records the
source-authored branch (the ADA-component Finished/Locked choice) and the value-relation
gaps, and under reject-all no context rides on the difference. Likewise the `Eq GameState`
instance (`:167-172`) is client-side machinery (the on-chain continuation datum comparison
goes through ToData encoding in the constraint checker, not this Eq), and its omission from
the cardalog gap list matches how accepted siblings treated runner machinery.

## 2. Class 2 — Surface legality (blocking): PASS

Every code form in the artifact (lines 151-236) is sanctioned:

- Skeleton `.clog:151-156`: `module/2` (name = unit snake id) → `use_module(cardano_plutus_v3)`
  → `use_module(game_state_v1)` → `plutus(v3)` → `export_validator(game_state_machine_spend/1)`
  — exactly the locked fixture order (`test/family/locked_fc01/family_vesting_claim.clog:1-6`,
  CLG-02). No invented directives; no second module; no host-language imports (A7).
- LD-D3 directive block `.clog:166-186` (`:- predicate/1`, `:- argument/3`,
  `:- determinism/2`) — authority-sanctioned supplemental forms (Phase 8 LD-D3;
  `PHASE8-DESIGN-ACTIONS.html` lines 815-840, my grep), Prolog-shaped, not Mercury
  (CLG-12); their non-fixture-attested status is noted in LIMITATIONS as required.
- Tag facts + dispatch `.clog:188-198` — the FC05/FC06 idiom
  (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`,
  FC06 dispatch `:21-22`, my read) over `tx_redeemer_constr/1`.
- Clause heads `.clog:206-236` — the fixture's nested `script_context(TxInfo, _Redeemer,
  spending_script(_TxOutRef, just(<datum>(…))))` pattern (fixture `:10-17`, CLG-04),
  named ignores not rebound within a clause (CLG-05).
- No forbidden forms: my scan of non-comment lines for `!`, `->`, `;`, `findall`, `forall`,
  `bagof`, `setof`, `not(`, `\+`, `assert`, `retract`, `call(`, `=..`, `/*` returned
  nothing; parens balanced 151/151; zero tabs (my `grep -o`/`grep -c` counts).
- No FC04 minting forms and no minting shell — the known v3-pragma-plus-mint-forms grammar
  failure composition does not arise (this is a spending-shell artifact like the fixture).
- Multi-clause entry over different datum constructors has accepted precedent: CU-017
  (pilot, accepted) uses four entry clauses over `initiation/2` and `active_escrow/3`;
  the authority expressly contemplates further matching clauses ("Another clause may still
  succeed if the source contains one", authority §cardalog LD-D1, lines 789-790).

**Route evidence (A5/A6):** my own run, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.clog:151:58-151:58: invalid character '['
EXIT: 1
```

Line 151 col 58 is the `[` of the module directive's export list (my `awk` column check) —
the same locked form at which the byte-locked fixture itself is rejected (HARNESS baseline:
fixture `1:33 invalid character '['`, quoted in the style guide read-first item 1). This is
the strongest A6 signal available: the artifact fails at the identical sanctioned construct
as the normative fixture. VERIFICATION.md's cardalog entry (command via
`_build/install/default/bin/cardalog`, exit 1, `parse-rejected-route-prelock`, diagnostic
code + span `151:58-151:58`) matches my reproduction exactly; its diagnostic text is
truncated after "invalid" (cosmetic; code, path and span identical).

## 3. Class 3 — Idiomaticity (quality): PASS

Reads like the accepted CU-135/CU-138/CU-137 family and the FC05 dispatch exemplar:
percent-only header with the provenance block first and FC05-style technical summary
(CLG-01); policy-descriptive snake_case names (`selected_mint_token`, `guess_token_minted`,
`guess_preimage_proven`, `guess_settlement_honoured`) with the `cu<NNN>_<slug>` module and
`<policy>_spend/1` entry naming used by every accepted sibling (CLG-14); one clause per
transition leg with tag dispatch (CLG-08/CLG-09); explanatory comments citing source lines
and posture on every block. The carrier granularity split (preimage vs settlement) is
disclosed and reasonable (header `:78-80`). No REVISE-grade idiom findings.

## 4. Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated:

- Source sha256 `379c88…fa12a` recomputed by me — matches. Artifact sha `7c13be…f421`
  recomputed — matches.
- "a grep of this session over GameStateMachine.hs for signed/signat matched nothing" —
  reproduced by me (exit 1, no matches).
- Forwarding-minting-policy doc claim (Typed.hs:128-132) — verified in the pinned repo.
- "no thread token" (mkStateMachine Nothing) — verified via ThreadToken.hs:99.
- Header line citations spot-checked against the full source read (72-77/80, 82-94,
  145-146, 156-165/168, 176-177, 180-186/270, 189-197, 198-205/199, 206-218/208-210/
  213-215, 225-227, 229-238, 240-241, 243-244, 247-252, 250-251, 254-263, 265-266) — all
  accurate.
- Net-relation claim ("reject-all, strictly stronger") — mechanically verified against the
  artifact's clauseless carriers.
- Lane static-scan claims in LIMITATIONS ("parens 151/151, tabs") — reproduced by my own
  counts (151/151, 0 tabs).
- Dates: header `2026-09-28` = SOURCE.md translation date = VERIFICATION.md date —
  internally consistent (the CU-135 round-1 date-reconciliation lesson applied).
- LIMITATIONS cardalog section: all eleven items correspond to reality as I verified it;
  the "declared, no defining clauses" descriptions match the code; the accepted-pending-
  route statement matches the gate.

## 5. Class 5 — License/provenance (blocking): PASS

Header block complete (`.clog:1-12`): unit id, corpus row CC-0142, repo
IntersectMBO/plutus-apps, pin dbafa0ffdc1b…, path, source sha256, license Apache-2.0
(permissive; no GPL/AGPL hygiene issue), base commit 2c2700dcc…, date 2026-09-28, lane
`w4-cu-0142-cardalog`, reviewer `queued (a senior review is pending; you never
self-accept)`, purpose `minting+spending`. Round-1 artifact → reviewer token `queued` is
correct per the ask; the parenthetical spelling is byte-identical to the accepted CU-137
(W3 r1) and CU-141 (W4) siblings. Lane id spelling `w4-cu-0142-cardalog` follows the
wave-wide convention already adjudicated informational (CU-137 review N-1: unit-based,
matches the retired-`pilot-cc-NNNN` fix's intent). `minting+spending` for a
forwarder-coupled dual-purpose source is the adjudicated CU-084/CU-005 convention (22
artifacts use the token; CU-084's LIMITATIONS record the identical
"exported entry is the spending half" choice). SOURCE.md mirrors every field.

## 6. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cardalog section) records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line with the exact code, path and
span — and I reproduced the run myself with the identical result (§2 above). The gate was
run against the surface-baseline pin per the file's header note ("snapshot copy"); my
working-tree reproduction agrees on code and span.

## 7. A6 determination

**a6_confirmed = true.** (a) Every locked-surface form used — module/export-list directive,
schema-module imports, `plutus(v3)`, `export_validator/1`, LD-D3 directives, tag facts,
`tx_redeemer_constr/1` dispatch, nested `spending_script(_TxOutRef, just(datum))` head,
clauseless carriers — is sanctioned by the locked fixture, the Phase 8 authority or the
style guide (the LD-D3 directives and the datum-module import carry their required
pending-route notes in LIMITATIONS). (b) The parse failure is reproduced by me and logged
in VERIFICATION.md. Coverage: **accepted-pending-route**.

## 8. Checks run (this session, by me)

1. `shasum -a 256` on the artifact and the pinned corpus source — both match the expected
   values (§ header).
2. Full read of `GameStateMachine.hs` (274 lines) and the artifact (237 lines).
3. `_build/install/default/bin/cardalog check <artifact>` from the repo root — exit 1,
   `CLOG-LC2-E-PARSE: …:151:58-151:58: invalid character '['` (§2).
4. `grep -rn 'signed\|signat' <pinned GameStateMachine.hs>` — no matches (exit 1).
5. Pinned-repo reads: `plutus-script-utils/.../Typed.hs:120-140`,
   `plutus-contract/.../StateMachine/OnChain.hs` (full),
   `plutus-contract/.../StateMachine/ThreadToken.hs` (checkThreadToken).
6. Style-authority reads: REVIEW-RUBRIC.md, sections/cardalog.md (full),
   locked fixture family_vesting_claim.clog, FC05/FC06 cardalog dispatch.clog, Phase 8
   authority §fc01-cardalog/LD-D1/LD-D2/LD-D3 sections.
7. Precedent reads: CU-138, CU-135, CU-137 `.clog` (full/header), CU-017 clause structure,
   CU-146 (identified as W4 sibling, not credited as accepted precedent), CU-141 header,
   CU-108 LIMITATIONS; prior-review adjudications (w2-r2/CU-135 ACCEPT, w3-r1/CU-137
   ACCEPT incl. N-1 lane-token note).
8. Forbidden-form scan + paren/tab/bracket counts on the artifact (§2); column-58 check on
   line 151 via `awk`.
9. Repo-wide uniqueness check for `game_state_v1` (only CU-142 imports it; other hits are
   prose references) and `minting_script` (no code use anywhere — comments/LIMITATIONS
   only, confirming the "only attested purpose head" claim).

## 9. What I did NOT check

- No `dune build` / `make` (forbidden by the ask); the `_build/install/default/bin/cardalog`
  binary I invoked is the working tree's existing build, not a pristine base-commit
  rebuild — the ask itself records that all routes speak the pre-lock surface at the base
  commit, and my reproduced diagnostic matches VERIFICATION.md's span exactly.
- The unit's four sibling-language artifacts (.cabol/.pascard/.abas/.karda) — out of scope
  for this cardalog review; their LIMITATIONS sections were read only where they bear on
  the cardalog recording (the S3 note in §1).
- The controller-level "90/90 provenance_ok" claim (SOURCE.md) — not per-artifact
  verifiable beyond this unit's own hashes, which I did verify.
- Whether a future `cardano_plutus_v3` product will name a minting purpose constructor —
  unknowable at this commit; the artifact makes no claim about it and invents nothing.
- The corpus corpus.json / catalogue rows beyond the ask's stated row data (corpus root is
  read-only; row data taken from the ask and cross-checked against SOURCE.md).
- Semantic execution of any artifact (no parsers beyond the named `check` gate, no UPLC
  execution, no corpus code execution).

## 10. Findings

None blocking. Informational notes (no action required for acceptance):

- **N-1 (informational, class 1 granularity):** the SM library's S3 whole-value-zero-on-
  final tail (OnChain.hs:129-130) is recorded in this unit's cabol LIMITATIONS section but
  not in the cardalog section; the cardalog inventory records the source-authored
  ADA-component branch and the value-relation gaps, and the reject-all posture makes the
  difference acceptance-inert.
- **N-2 (informational, class 6):** VERIFICATION.md's cardalog diagnostic line is truncated
  after "invalid" (full text ends `invalid character '['`); code, path and span are exact.
- **N-3 (informational, class 5):** lane token `w4-cu-0142-cardalog` vs CLG-19.2's literal
  `wave-<unit-slug>-cardalog` — wave-wide convention already adjudicated informational at
  CU-137 (N-1 there); the reviewer-field parenthetical after `queued` matches accepted
  siblings.

Verdict: **ACCEPT** — the artifact may be recorded accepted-pending-route (A6 confirmed).
