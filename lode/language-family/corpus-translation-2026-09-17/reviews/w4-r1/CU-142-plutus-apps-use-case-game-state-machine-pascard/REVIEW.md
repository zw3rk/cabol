# Senior review — CU-142-plutus-apps-use-case-game-state-machine × pascard (W4 round 1)

**Verdict: REVISE** — one blocking surface-legality finding (F-1) plus two
accuracy corrections (F-2, F-3) for the revise lane. Not REJECT: no fabricated
or dishonest evidence — the parse data in VERIFICATION.md is accurate and was
reproduced exactly; every source line citation in the artifact header and the
pascard LIMITATIONS section checks out against the pinned source.

**a6_confirmed: false** — the artifact parses clean (no parse failure to log),
but one form-composition it uses (`Context.Tx.MintsExactlyOne()` under the
clauseless shell-1 program, route-default Spending purpose) is not
authority-sanctioned, so the "every locked-surface form is authority-sanctioned"
conjunct of A6 fails. Per the review ask: route acceptance is not the legality
test; an artifact that parses clean may still sit outside the sanctioned
register — judged here by sanction (F-1).

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution after the Kimi allowance was exhausted (CLAUDE.md);
  date 2026-09-28; W4 review round 1 (campaign plan T-21).
- Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (recorded
  correctly in artifact header :112, SOURCE.md:11, VERIFICATION.md:4).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes). Style guide: `sections/pascard.md` (PAS-01..PAS-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.pascard`
  (135 lines, 115-line header + 18-line program).
- Source of record: `.../repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/GameStateMachine.hs`
  (274 lines), read in full this session, sha verified before reading.
- Bias control: the translator's self-report was not in the repo and was not
  requested; SOURCE.md/LIMITATIONS.md were audited claim-by-claim and credited
  as proof for nothing.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `ef418c44ffae68306fd8453eebec2b72f39aae96a344dfc9ac7e007e8877a4e9`
   — matches the ask's expected hash and the header's `source-sha256`-block
   self-pin. Also hashed SOURCE.md / LIMITATIONS.md / VERIFICATION.md (SHA256SUMS).
2. `shasum -a 256` on the local corpus source → `379c88ce361535611754df4b6a45b824497a7956f9dd7b369a417cc1decfa12a`
   — matches the ask, SOURCE.md:9, and artifact header :109.
3. Read `GameStateMachine.hs` in full (274 lines). Re-checked every line number
   the artifact/LIMITATIONS cite: GameParam :72-77 ✓, contract/selectList
   :145-146 ✓, token helper :152-153 ✓, GameState :156-165 ✓, Eq instance
   :167-172 ✓, checkGuess :176-177 ✓, GameInput :180-187 ✓, "not used in the
   validation" comment :189-190 ✓, transition :191-219 (mustMintCurrency mph tn 1
   :199; mustPayToAddress + token :208; mustMintCurrency mph tn 0 :209;
   newValue/Ada.isZero/Finished/Locked :210-217) ✓, mkStateMachine Nothing
   + isFinal :223-227 ✓, mintingPolicy forwarder :240-241 ✓, "guess" token name
   :251 ✓, lock/guess endpoints :247-263 ✓, covIdx :265-266 ✓.
4. Read the state-machine runner the source's validator compiles into:
   `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs:95-141` in the
   same pinned repo — `mkValidator` runs `checkScriptContext newConstraints ptx`
   at :131 and :139 inside the **spending** validator (S1 check :120, thread
   token :121, findOwnInput :118, S3 zero-value :130, S5 continuing output
   :137-139). The artifact header's claim (:12-15) that the source evaluates
   the transition's mint constraints inside the spending validator is TRUE.
5. Reproduced the mechanical parse gate exactly as the ask names it:
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.pascard`
   → output `name: PlutusAppsUseCaseGameStateMachine` / `params: [Context]` /
   `body: [case]`, **exit 0**. This reproduces VERIFICATION.md's pascard entry
   (exit 0, parsed-clean, first diagnostic line `name: PlutusAppsUseCaseGameStateMachine`)
   exactly. No dune build or make was run; the installed binary was present.
6. Sanction survey of `MintsExactlyOne` across the whole accepted artifact
   register: `grep -rln MintsExactlyOne examples/corpus-idiomatic --include=*.pascard`
   → 25 files; for each, grepped the `program/params/purpose/plutus` shell
   lines. Every artifact that **writes** the guard carries `purpose minting`
   (CU-020 :84,86; CU-053 :57,64; CU-095 :73; CU-108 :64,66; CU-203 :58,63;
   CU-051 :112,115; CU-227 :65,68) — the single exception is pilot CU-019
   (`purpose spending`, :39 + :43). CU-137 declares `purpose minting` (:47) and
   deliberately does not write the guard. The W1/W2 artifacts that faced
   mint legs under spending purpose all declined the guard (CU-001, CU-012,
   CU-052, CU-056, CU-103, CU-110, CU-113, CU-150, CU-152, CU-153, CU-213).
7. Read the style authorities: `sections/pascard.md` in full; the locked
   exemplar `test/family/locked_fc01/family_vesting_claim.pascard` (20 lines);
   FC04 `port.pascard` (purpose minting + AuthoritySpent/MintsExactlyOne);
   FC06 `port.pascard` (shell-1 record + enum + case + `Sha256(Datum.hashlock)`
   at :18 — the artifact's Guess-leg idiom verbatim); FC05 punctuation per
   PAS-06. Grepped the Phase 8 authority
   (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`)
   for MintsExactlyOne/minting-purpose statements: **zero hits** — Phase 8 is
   silent; sanction for mint forms rests on the style guide + accepted
   register + route, all checked above.
8. Route code verification (read-only; no build): at the campaign base commit
   (`git show 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f:src/pascard/v2_teaching_core.ml`)
   and on the current tree, `v2_teaching_core.ml:666-676` — "[MintsExactlyOne]
   is enrolled on Minting purpose only. A default Spending program that names
   the mint primitive fail-closes (PASC-P5-E022)"; `mint_one_purpose_mismatch`
   gates both leg-compile call sites (:682, :729 at base). The clauseless
   program's effective purpose defaults to Spending
   (`product_compile.ml:170-177`). Parse-level acceptance of a case-arm
   MintsExactlyOne is deliberate so lowering can fail-close
   (`surface_resolve.ml:1601-1603`). The general case-arm lowerer has no
   `V2_mints_exactly_one` case (`canonical_v2.ml:1163-1282`,
   `wrap_general_require` → `| _ -> Error (Shape general_unsupported_error)`
   → E022 via `general_unsupported_diagnostic`, canonical_v2.ml:1358-1360,
   1389-1397). Substrate: the one-shot-mint fragment is a Minting-validator
   input only (`src/backend/residual_sc_pred.ml:1272-1290`: "This one is a
   MINTING validator ... Compiling it through compile_program would be wrong
   twice over: a second gate, and a Spending one"); the own-CurrencySymbol
   walk "cannot be reached under a Spending context"
   (`src/backend/residual_sc_fragment.ml:1617-1619`, binder :3106-3110).
9. Precedent reviews read: `reviews/pilot-t17/REVIEW.md` (CU-019 story :348;
   CU-201 "MintsExactlyOne whole-mint widening ... correctly recorded" :328),
   `reviews/w1-r1/CU-001-...-pascard/REVIEW.md` (ACCEPT; :39 "`MintsExactlyOne`
   deliberately NOT reused (evidenced only under `purpose minting`, FC04:3,6)"
   and :52-54 "evidenced under `purpose minting` only"), `reviews/w2-r1/CU-024-...-pascard/REVIEW.md`
   (ACCEPT; PaymentKeyHash-typed sha256 digests + `Sha256(Datum.<field>)`
   per FC06 — the idiom this artifact's Guess leg and datum typing follow).
10. CU-201's accepted LIMITATIONS :58-59 for the guard's ground semantics
    (own CurrencySymbol, exactly one name ×1, other policies skipped).
11. Convention checks: lane ids `w2-cu-024-pascard`/`w3-cu-0095-pascard`/
    `w4-cu-0103-pascard` (this artifact's `w4-cu-0142-pascard` is the wave
    convention); no corpus unit carries more than one `.pascard` file.

## Fidelity (class 1) — PASS on traceability, one derivation corrected (F-2)

- The source's only on-chain policy is the SM transition, enforced by the
  spending validator (OnChain.hs:114-141, checks S0-S6). The artifact renders
  the two transition legs' expressible cores and records the rest:
  - (Initialised, MintToken) → quantity-1 mint guard `MintsExactlyOne()`
    (:127) — faithful in meaning to mustMintCurrency mph tn 1 (:199); legality
    is the problem (F-1), not fidelity.
  - (Locked, Guess) guard `checkGuess` (:176-177, :207) → `require
    Context.Redeemer.Sha256(Datum.secret_hash)` (:131) — the FC06 idiom with
    the hash family preserved (sha2_256 IS SHA-256) and operand positions
    preserved (digest datum-side, guess redeemer-side). Accepted precedent:
    CU-024 r1 ACCEPT, CU-141 same shape.
  - Every inexpressible element is recorded in LIMITATIONS pascard :27-40
    with accurate line cites (verified in check 3): Initialised-state gate,
    Locked-continuation, token payment :208, zero-mint :209, value
    continuation/Ada.isZero relock :210-217, nextSecret channel, isFinal
    :225-227, Eq GameState :167-172, thread-token/input-shape checks (real:
    OnChain.hs:118,121), forwarding policy :240-241, token name "guess" :251,
    GameParam :72-77 (source documents it as unused on-chain :189-190 —
    verified), off-chain endpoints/client/covIdx. No silent simplification
    found; A7 clean (no invented literals, no fabricated key hashes).
  - Redeemer ABI: `type GameInput = (MintToken, Guess)` preserves source
    constructor order (:180-187) — PAS-18 satisfied; payloads ride the
    Sha256 predicate only (PAS-13), with the no-channel payloads recorded.
  - Purpose (A9): dual purpose disclosed in header :111 and SOURCE.md:26;
  the rendered policy is the transition policy that lives in the spending
  validator (verified, check 4); the forwarder is recorded as gapped, not
  swapped. Judgment acceptable as recorded.
- F-2 (class 1/4-adjacent correction): the header's net-acceptance paragraph
  (:94-102) claims "Every source-accepted MintToken tx mints exactly the
  own-policy singleton and so satisfies MintsExactlyOne ... it rejects
  nothing the source accepts". Unsound twice over: (a) "own-policy" is a
  Minting-purpose notion with no reading under a spending program
  (residual_sc_fragment.ml:1617-1619; v2_teaching_core.ml:666-668 refuses a
  spending residual for exactly this reason); (b) even under CU-201's accepted
  own-policy-singleton reading the guard is *stricter* than the source's
  per-(policy, token-name) pin on the corner where a tx additionally mints
  another token name under the same forwarding policy — mustMintCurrency mph
  tn 1 pins only the (mph,tn) pair (:199), so such a tx is source-admitted
  while MintsExactlyOne (one name ×1 under the own policy) rejects it. The
  branch is therefore not "strictly weaker / strict superset" as stated.

## Surface legality (class 2) — FAIL (F-1, blocking)

**F-1. `Context.Tx.MintsExactlyOne()` under clauseless shell 1 (no purpose
clause → route-default Spending) is a composition sanctioned by no register.**

- PAS-11's DO context is the FC04 minting shell (`purpose minting`,
  FC04:3,6). The review ask pins the W4 reading: FC04 forms are "sanctioned
  only under the canonical minting shell (program / params / purpose minting /
  begin) without the plutus v3 pragma — the accepted CU-020/CU-137/CU-203/
  CU-051/CU-227 shapes". I verified all five shapes (check 6).
- The W1-accepted CU-001 review adjudicated the same boundary for a
  spending-purpose artifact: "evidenced only under `purpose minting`,
  FC04:3,6; would render the other leg under the wrong purpose" (PAS-03
  DON'T). Ten accepted W1-W3 artifacts follow that convention.
- The route itself, at the base pin and now, enrolls Mint_one on Minting
  purpose only and fail-closes a default-Spending program naming the mint
  primitive with PASC-P5-E022; parse-acceptance is deliberate so *lowering*
  can fail-close (check 8). The artifact parses clean precisely because the
  parse gate is syntax-only — that is not sanction.
- The lone accepted counterexample is pilot CU-019 (`purpose spending` +
  MintsExactlyOne, :39/:43), which predates the W1 adjudication and at least
  declared an explicit purpose clause under shell 2; CU-142 is clauseless.

**Exact correction for the revise lane:** delete `require
Context.Tx.MintsExactlyOne();` (artifact :127) and render the MintToken arm
as the disclosed fail-open `MintToken: begin accept end` — the PAS-19(c)
posture, exactly CU-005's accepted policy-less branch and CU-084's accepted
bare-accept-with-disclosure shape — then add a LIMITATIONS pascard entry
recording the mint-quantity leg (mustMintCurrency mph tn 1,
GameStateMachine.hs:199) as a capability gap with the sanction reason (FC04
form evidenced under the canonical minting shell only; CU-001/CU-012/CU-152/
CU-153 convention) and update the header's expressed-subset paragraph
(:40-45, :94-102) accordingly. Do NOT "fix" it by adding `purpose minting`:
the Guess leg's `Sha256(Datum.secret_hash)` idiom is evidenced under the
datum-reading shells (FC06), not under the canonical minting shell — the
correction is remove-and-record, not a purpose swap (PAS-03 DON'T).

## Idiomaticity (class 3) — no separate finding beyond F-1's rewrite

Shell 1 clause order, record + action-enum declarations, exhaustive two-arm
case with exact FC05/FC06 punctuation (`end;` / bare `end` / bare `end` /
`end.`), one `require` per arm, final bare `accept`, lowercase field
`secret_hash`, PascalCase program/type/constructor names derived from the
unit slug, `(** … *)` provenance header with all PAS-02/A1 fields — all match
the exemplars and the accepted CU-024/CU-141 line. With F-1 applied the file
becomes the CU-141 idiom plus a policy-less MintToken arm (CU-005 precedent).

## Honesty (class 4) — no fabrication; two accuracy corrections (F-2, F-3)

- VERIFICATION.md's pascard entry is accurate — reproduced exactly (check 5).
- Every auditable claim in SOURCE.md (pascard section) checks out: purpose
  quote matches artifact :111; provenance hashes match.
- LIMITATIONS pascard line cites all verified (check 3); gaps are candid,
  including the fail-open posture disclosures.
- **F-3 (correction):** LIMITATIONS pascard "lane uncertainties" states "no
  prior accepted pascard artifact used a mint accessor outside minting
  purpose" — false as a precedent census: pilot CU-019 (in the accepted list)
  uses MintsExactlyOne under `purpose spending` (.pascard:39,43). Correct the
  sentence (CU-019 = lone pilot-era exception, explicit `purpose spending`
  shell 2, pre-W1-adjudication; post-pilot convention minting-shell-only) so
  the record is accurate. Not REJECT material: it is a wrong census remark in
  a flagged-for-review note, in the conservative direction, not an overstated
  fidelity claim about the artifact's own content.

## License / provenance (class 5) — PASS

Header :104-115 carries all A1 fields: unit-id, corpus-row CC-0142, repo
IntersectMBO/plutus-apps, pin dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a,
path, source sha256 (verified), license Apache-2.0 (matches the corpus row
per the ask), dual-purpose disclosure, base commit, date 2026-09-28, lane
`w4-cu-0142-pascard` (matches the per-wave convention — check 11), reviewer
`queued` (correct for a round-1 artifact; the queued-plus-reviewer-id form is
only for artifacts already through an earlier round). A8 clean (Apache-2.0,
no GPL/AGPL issue).

## Parse evidence (class 6) — PASS

VERIFICATION.md records command, exit 0, mechanical state parsed-clean, first
diagnostic `name: PlutusAppsUseCaseGameStateMachine`; reproduced exactly
(check 5). The parsed-clean state is consistent with a pure route-register
syntax read; per the ask, A3 sanction was judged separately and is the F-1
failure — the mechanical record itself is complete and truthful.

## What I did NOT check

- `dune build` / `make` — forbidden by the ask; not run. The installed
  `_build/install/default/bin/pascard` binary existed and ran.
- `pascard compile` on the artifact — not run (the campaign gate is parse;
  compiling writes a .uplc beside the artifact, which my write-law forbids).
  The PASC-P5-E022 fail-close claim rests on reading the base-commit source
  (via `git show`) and the current tree, not on an executed compile.
- The four sibling-language artifacts (cabol/adabasic/karda/cardalog) of this
  unit — out of scope for this per-artifact review; only the shared
  companions were read, and only their pascard-relevant claims audited.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — never opened; the review-log
  path named in the rubric does not exist at the stated location (my one
  probe grep returned "No such file or directory"); acceptance provenance of
  prior artifacts was taken from the ask's prior-wave list plus the review
  dossiers under `reviews/`.
- Corpus catalogue row CC-0142 fields beyond the ask (license/category taken
  from the ask); no corpus code executed (read-only reads of .hs files only).
- CU-137's full body (only its shell lines were needed for the sanction
  survey); CU-020/CU-051/CU-203/CU-227 bodies beyond shell + guard lines.

## Verdict block

- unit-id: CU-142-plutus-apps-use-case-game-state-machine
- language: pascard
- verdict: REVISE (round 1 of ≤2) — apply F-1 (blocking, class 2) with the
  exact correction above; rewrite the net-relation paragraph per F-2; correct
  the precedent census per F-3.
- a6_confirmed: false
