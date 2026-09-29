# Senior review — W5 round 1 — CU-143-plutus-apps-use-case-governance × karda

- **Verdict: ACCEPT** (record accepted-pending-route per A6: `a6_confirmed` is true
  and the pre-lock route rejects the artifact — reproduction and baseline below)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md) after the Kimi allowance was exhausted.
  Date 2026-09-29. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.karda`
  (sha256 `405b3e9d7bbc958354c2948ba6845ce32587889a17dae7279c185c6f508e6f1b`, verified by me)
- **Source of record:** `.../repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Governance.hs`
  (sha256 `82638baf1c9ee8df732e1194984577bb4091e48b8b0d57117c169caf53c5626b`, verified by me, read in full, 263 lines)

## Verdict summary

Zero blocking findings across the six rubric classes. The artifact is a faithful,
honest, fully-sanctioned locked-surface translation whose every inexpressible
element is recorded: a KRD-17(b) reject-all (`0b`) policy for a state-machine
source whose arms are all unreachable on a redeemer-blind, output-blind,
mint-blind surface — the same disposition as the accepted W4 same-repo
state-machine precedents CU-142 and CU-145 (both ACCEPT, verified below).

## Six scored classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing element of `Governance.hs` is traced in the artifact's
mapping comments with source-line cites, and every inexpressible element is
recorded in `LIMITATIONS.md` §karda with a style-rule-grounded reason. I read
the source in full and verified each citation:

- Four transition arms: MintTokens (source :187-191 — per-holder `votingValue`
  payments over `zip initialHolders tokenNames`, `mustMintValue` over
  `Value.noAdaValue total`, state unchanged; the header's zip-truncation note is
  correct Haskell), ProposeChange (:193-195 — `voting == Nothing` gate,
  `ownsVotingToken`, state opens `Voting proposal AssocMap.empty`), AddVote
  (:197-202 — `AssocMap.insert`, `Interval.lessThan $ votingDeadline p - 1`),
  FinishVoting (:204-206 — `Sum` ayes fold, `ayes >= requiredVotes` law swap,
  voting closes). Catch-all `_ -> Nothing` (:208) and dead `Check` constructor
  (:109, no arm — verified) both recorded.
- Datum `GovState` (:96-102) field order law/mph/voting matches the artifact's
  `constrType` tag-0 three-field mirroring claim; `GovInput` (:104-111),
  `Params` (:125-132), `votingValue` (:174-177), `ownsVotingToken` (:180-181)
  all as described.
- Library citations verified against the pinned corpus copies:
  `OnChain.hs:75` `threadTokenValueInner = maybe (const mempty) ...` (cited
  :73-75, the INLINABLE block); `checkScriptContext` at :131/:139; the `"S6"`
  catch-all rejection at :140; `mkValidator` block :117-141 ⊇ cited :127-141;
  `ValidityInterval.hs:78-82` `lessThan s = ValidityInterval Nothing (Just s)`
  with doc `[-∞,a)` — the artifact's exclusive-upper-bound reading is exact.
- No silent simplification: the reject-all posture is disclosed in the header
  with the KRD-17-required net acceptance relation ("strictly stronger — this
  artifact rejects every transaction"), accurate for a constant-`0b` body.
- Purpose never swapped: the file's only on-chain script is the spending
  validator (`mkValidator` :156-158 via `machine` :151-154, `typedValidator`
  :160-164 — all verified); the minting side is disclosed as library forwarder
  machinery with no authored conjunct — I reproduced the grep: the only
  forwarding-policy occurrence in the file is the hash at :223, and the file
  ships no `mintingPolicy` binding (unlike `GameStateMachine.hs`).
- No-signer claim reproduced: `grep -c "mustBeSignedBy|Signee|signatory"` → 0
  matches over the pinned file.

### 2. Surface legality (blocking) — PASS

Every code form in the artifact is a verbatim-shape form of the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda:1-16`):

- `imports:`PlutusV3`GovStateV1;` (fixture:2 shape; KRD-03(1)/KRD-14)
- `governanceLogic:{[tx;datum] ... 0b\n };` (fixture:3-7 shape; KRD-03(2),
  KRD-07 — `0b` is the sanctioned rejecting Boolean atom; KRD-11 naming)
- `compiledValidator:PlutusV3.spendingValidator[GovStateV1.GovState; governanceLogic];`
  (fixture:10-13 shape; KRD-03(3))
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
  (fixture:16 shape; KRD-03(4)/KRD-05)
- Comments are slash-form only, at line start or after whitespace (KRD-02).

The constant-`0b` body is sanctioned by KRD-17(b): "When the whole policy is
inexpressible, reject-all and no-export are permitted postures: reject-all as a
policy lambda that never admits". This review is the KRD-15(8)-style
confirmation for the constant-Boolean combination, grounded in the accepted W4
precedents CU-142/CU-145 (both end `0b`, both ACCEPT — see Checks run).
Pre-lock/cross-language token scan (`%`, `plutus:`, `on Tag`, `ctx:`,
`ScriptContext`, dossier algebra, retired route shapes, FC04 mint forms): none.
The wave-relevant v3-pragma-plus-mint-forms trap does not apply — no pragma, no
mint forms.

### 3. Idiomaticity (quality) — PASS

Structure mirrors the fixture and the accepted CU-142/CU-145 shells exactly
(provenance header → mapping comments → `imports:` → lambda with in-body
comment and `0b` → combinator → export). Naming lowerCamelCase (`governanceLogic`,
`compiledValidator`, KRD-11). Lane id `w5-cu-0143-karda` follows the accepted
unit-based convention (`w4-cu-0142-karda`, `w4-cu-0145-karda` — verified in the
accepted artifacts' headers). No deviation from accepted precedent.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md, LIMITATIONS.md §karda and the artifact header
was audited (results under class 1 and Checks run). No overstatement found; the
records repeatedly disclose their own gaps: unattested datum field spellings,
the required constructor-wrapper deviation, Params not relocated (KRD-19(3)
disposition), no spellable signer guard, GovStateV1 resolution controller-owned
and the `0b` body insensitive to it (true — the body reads no datum field).
The LIMITATIONS §karda "lane uncertainties" paragraph honestly records that the
lane did not run the parse gate and that the lessThan reading was verified
first-hand while the forwarder record cites CU-142's dossier.

### 5. License/provenance (blocking) — PASS

Artifact header carries all A1 fields: unit-id, corpus-row CC-0143, repo
`IntersectMBO/plutus-apps`, commit `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
path, source sha256 (matches my hash), license Apache-2.0 (matches the corpus
row), purpose spending, base commit, date 2026-09-29, lane `w5-cu-0143-karda`,
reviewer `queued` — correct for a first-round artifact (queued-plus-reviewer-id
is for artifacts already through an earlier round). SOURCE.md §karda is complete
and consistent with the header.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md §karda records the gate (command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column
1-line 1, column 1: unexpected character`). I reproduced it and the baseline
(see Checks run, items 8-9). A6(a): every locked-surface form is
authority-sanctioned (class 2). A6(b): the failure is reproduced and logged.
`a6_confirmed = true`.

## Findings

No blocking findings. Non-blocking observations for the controller:

1. **[non-blocking, controller-side]** `SOURCE.md:26` (the pascard section's
   purpose line) is truncated mid-word: "...library machinery with no authored
   conju". Cosmetic defect in a controller-assembled companion, outside this
   karda cell; the karda section is complete and correct. Evidence: read of
   `examples/.../CU-143-plutus-apps-use-case-governance/SOURCE.md:26`.
2. **[non-blocking, environment note]** My parse reproduction ran at
   working-tree HEAD `93b711177` with the pre-existing
   `_build/install/default/bin/karda` binary (no builds run, per the ask);
   VERIFICATION.md's own run is recorded against the snapshot copy at the
   campaign base pin. Exit code and diagnostic are identical, and the
   route-rejects-fixture baseline reproduces at my HEAD, so the A6 evidence
   holds in both environments.
3. **[non-blocking, cross-lane scope]** SOURCE.md's wave-level "70/70
   provenance_ok" claim covers cells outside this review; I verified this
   cell's provenance only (both hashes).

## Checks run (all executed in this session, from the repo root)

1. `shasum -a 256` on the artifact → `405b3e9d...e6f1b` — matches the ask.
2. `shasum -a 256` on the pinned source → `82638baf...c5626b` — matches the ask.
3. Read `Governance.hs` in full (263 lines) and audited every line citation in
   the artifact header/LIMITATIONS (all resolve as cited; details in class 1).
4. `grep -c "mustBeSignedBy|Signee|signatory"` and `grep -n "sign"` over the
   pinned source → 0 matches (no-signer claim holds).
5. `grep -n "forwarding|mintingPolicy|MintingPolicy"` over the pinned source →
   only the hash at :223 plus type imports/annotations (no-authored-minting-
   policy claim holds).
6. Read pinned `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs`
   (:60-145 + grep line numbers) and
   `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs` (:70-90
   + grep line numbers) — all cited lines verified as quoted.
7. Byte checks on the artifact: 0 tabs, 0 non-ASCII bytes, 0 CRLF, 0
   trailing-whitespace lines, 244 lines, max line length 81; pre-lock token
   scan clean (the single regex hit at artifact line 225 is the English verb
   "joins" inside a sanctioned slash comment).
8. `./_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.karda`
   → exit 1, stderr `karda syntax line 1, column 1-line 1, column 1: unexpected
   character` — identical to VERIFICATION.md §karda.
9. `./_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic — the route rejects the locked fixture
   itself, so the artifact's rejection is route-caused (pre-lock route), not a
   defect. (`karda --version` → `karda 0.0.0 (language_id=karda)`.)
10. Precedent confirmation: read
    `reviews/w4-r1/CU-142-...-karda/REVIEW.md` and
    `reviews/w4-r1/CU-145-...-karda/REVIEW.md` headers — both **Verdict:
    ACCEPT** (accepted-pending-route, a6_confirmed true), and read both
    artifacts' bodies (constant `0b`, same combinator/export shape, same
    header/comment conventions).
11. Form-by-form legality audit of the artifact's five code lines against
    `test/family/locked_fc01/family_vesting_claim.karda:1-16` and
    `sections/karda.md` KRD-01..KRD-19 (class 2 detail above).
12. Hashed the authorities for SHA256SUMS: fixture `ad279f33...` (matches the
    style guide's recorded value), rubric `cf881b7a...`, karda.md `5a09e1ed...`
    (both match the W4 dossier's recorded values — same authority versions).

## What I did NOT check

- No builds: `dune`/`make` never run (forbidden by the ask); the parse check
  used the pre-existing `_build/install/default/bin/karda` binary at HEAD
  `93b711177`, not a base-pin rebuild.
- The other four languages' artifacts in this unit (cabol/pascard/adabasic/
  cardalog) — out of scope for this per-artifact review; their LIMITATIONS
  sections were read only where the karda record references them.
- The campaign ledgers (`review-log.jsonl`, `coverage.jsonl`, etc.): not found
  in-repo at the documented paths (read-only search only); precedent
  acceptance was instead confirmed from the `reviews/w4-r1/` dossiers.
- The installed-module-set resolution of `GovStateV1`: no module source tree
  exists in-repo (only artifact references); per the recorded convention this
  is controller-owned, and the `0b` body reads no datum field, so the policy is
  insensitive to the module's product — accepted on the record plus the
  CU-142 (`GameStateV1`) / CU-145 (`MSStateV1`) accepted precedent.
- The `Ledger/Typed/Scripts.hs` forwarder body: not re-read; the grep evidence
  (item 5) is sufficient for the no-authored-conjunct claim the artifact makes.
- The wave-wide "70/70 provenance_ok" claim (see Finding 3).
- No corpus code was executed; the corpus tree was only read.
