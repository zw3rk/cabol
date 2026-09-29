# Senior review — CU-143-plutus-apps-use-case-governance x pascard (W5, round 1)

**Verdict: ACCEPT** (a6_confirmed: true; artifact parses clean on today's route with
every form authority-sanctioned — record plain `accepted`, not accepted-pending-route,
matching the CU-144 r2 disposition for the identical shell)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-29. **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Wave/round:** W5 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.pascard`
- **Corpus row:** CC-0143 (plutus-apps use case — Governance), Apache-2.0.
- **Source of record:** `IntersectMBO/plutus-apps@dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
  `plutus-use-cases/src/Plutus/Contracts/Governance.hs`, read in full this session.

Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
classes). Bias control: no translator self-report was read, requested or
reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against reality and
credited as claims only — every credited fact below was re-derived here.

---

## Class 1 — Fidelity (blocking): PASS

The source's only on-chain policy is the state-machine `transition`
(Governance.hs:184-208) wrapped by `mkValidator` (:156-158) through
`SM.mkStateMachine Nothing (transition params) isFinal` (:151-154). Every
policy-bearing element is either traceable in the artifact or recorded in
LIMITATIONS.md (pascard section, lines 22-33):

| Source element | Disposition | Verified |
|---|---|---|
| Redeemer ABI `GovInput` order MintTokens/ProposeChange/AddVote/FinishVoting/Check (:104-109) | preserved verbatim, artifact :131 `type GovInput = (MintTokens, ProposeChange, AddVote, FinishVoting, Check);` → Constr 0..4 per PAS-18; Check kept as dead rejecting branch in source order | ✓ read both |
| MintTokens arm: per-holder `votingValue` payments + `mustMintValue (Value.noAdaValue total)` (:187-191) | recorded gap — LIMITATIONS :22 (mint accessors only under canonical minting shell per the real W4-r1 F-1 ruling, which I re-read in `reviews/w4-r1/CU-142-...-pascard/REVIEW.md:159-192`; PAS-15(12) bars policy-symbol value construction) | ✓ |
| ProposeChange arm: `voting == Nothing` gate (:193) + `ownsVotingToken` payment (:194, :180-181) | recorded gap — LIMITATIONS :23 | ✓ |
| AddVote arm: `mustValidateInTimeRange (Interval.lessThan (votingDeadline p - 1))` (:199, :201) + token payment (:200) | recorded gap — LIMITATIONS :24; the exclusive-upper-bound reading is **first-hand true**: pinned `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs:78-82` `lessThan s = ValidityInterval Nothing (Just s)`, doc comment `[-∞,a)`; `toUpperBound (Just v) = UpperBound (Finite v) False` :103-105 (open upper bound). No upper-bound Validity predicate exists on the surface (CU-145 r1 review :57 records the same gap and bars Starts* stand-ins — ruling verified real) | ✓ read pinned file |
| FinishVoting arm: aye tally / `ayes >= requiredVotes` / newLaw-vs-oldLaw continuation write (:204-206) | recorded gap — LIMITATIONS :25 (PAS-12/PAS-15(6) continuation write; Maybe gate PAS-15(3)); source's `mempty` tx-constraints faithfully means the artifact adds no constraint | ✓ |
| Check constructor: no transition arm → :208 catch-all → machinery rejects | rendered as fail-closed branch, recorded — LIMITATIONS :26; machinery rejection **verified**: pinned `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs:140` `Nothing -> trace "S6" ... False` | ✓ |
| State-machine substrate (constraints enforcement, state decode, no thread token) | recorded gap — header :3-10 and LIMITATIONS :28; S2/S4/S5 markers **verified** in OnChain.hs:117-140 (`checkScriptContext` at :131/:139, thread-token check at :121; `mkStateMachine Nothing` at Governance.hs:152 makes `threadTokenValueInner Nothing = const mempty`, OnChain.hs:73-75) | ✓ |
| `Params` (:125-132) not relocated; no literal invented | LIMITATIONS :29; header :50-58. `baseTokenName` on-chain-unused claim **verified**: `transition` touches only `initialHolders` (:190) and `requiredVotes` (:206) | ✓ |
| Off-chain half (schema :120-122, client :167-168, `contract` :211-226, `proposalContract` :229-244, `mkTokenName` :171-172, `getLaw` :113-114, `covIdx` :258-262) | untranslated, recorded — LIMITATIONS :31 (PAS-15(14), A7) | ✓ read all |
| Dual purpose (voting tokens minted under `Scripts.forwardingMintingPolicyHash` :223) | purpose stays spending, disclosed in header :18-25 and LIMITATIONS :30. **Verified**: `forwarding` occurs exactly once in the file (:223, grep) — the file ships no authored minting policy, so this is not a purpose swap; per the rubric I judge the recording, and the recording is accurate and complete | ✓ grep |

**Posture judgment (the lane explicitly flagged this for senior review,
LIMITATIONS :35):** the lane chose PAS-19(b) fail-closed (per-branch
`require Context.Tx.SignedBy(signatory)` over the PAS-21(3) 56-zero placeholder
const) over CU-142-style bare-accept residuals. I uphold the choice: every
governance arm authorizes an authority-bearing machine transition (re-mint
voting tokens → open a vote on arbitrary law text → record arbitrary votes →
swap the law) with no spellable guard anywhere, so bare accept would be
fail-open on the whole chain — barred by the accepted CU-145 r1 reasoning (the
CU-061 bar) and by the F-1 correction's own remove-and-record direction for
spending artifacts that cannot express mint/token constraints. The device
(typed 56-zero const + disclosed placeholder) is the exact accepted shape of
CU-144 r2 (`.pascard:54`, review-log ACCEPT 2026-09-24) and CU-145 r1
(`.pascard`, ACCEPT 2026-09-28, a6_confirmed true). The net acceptance
relation is stated as required by PAS-19: strictly stronger — rejects every
transaction, accepts nothing the source accepts and nothing it rejects. The
parallel karda sibling renders the same reject-all relation (verified: karda
artifact `:233` body `0b`), as the header claims (:110-112).

## Class 2 — Surface legality (blocking): PASS

The artifact is PAS-17 **shell 2** (params-before-purpose, no era clause) with
exact clause order `program / params Context / purpose spending / const / type /
begin … end.` (artifact :127-132), the sanctioned arrangement of CU-019/CU-029/
CU-041/CU-112 and of the accepted CU-144 :51-58 / CU-145. Every form is
register-evidenced:

- `const signatory: PaymentKeyHash = "<56 hex zeros>"` — PAS-08/PAS-21(3)
  typed-const form, byte-identical shape to CU-144:54 and CU-019:40.
- `type GovInput = (…)` action enum — PAS-04 (FC05:13, FC06:14).
- `case Context.Redeemer of` with bare constructor labels and `begin … end`
  branches — PAS-06 (FC05 vault :15-26).
- `require Context.Tx.SignedBy(signatory);` route-register signer form — PAS-08.
- Final bare `accept` — PAS-07.
- Punctuation exact per PAS-06: four non-final branches close `end;` (:137,
  :141, :145, :149), the final Check branch closes bare `end` (:153), the
  `case` closes bare `end` (:154), the program closes `end.` (:155).
- No era clause, no `uses`, **no FC04 mint forms** (so no F-1-class
  composition — the known v3-pragma/mint-form failure mode is not present; no
  `purpose minting` swap either), no `reject`, no `if/then/else`, no loops, no
  arithmetic, no compound conditions, no datum record (justified below), no
  cross-language leakage, no invented helpers.

Judge-by-sanction note (per the ask): the artifact parses clean on today's
route because shell 2 is a route-register shell — parse acceptance is not the
legality test, and sanction was checked form-by-form above regardless.

## Class 3 — Idiomaticity (quality): PASS, no findings

PascalCase program name derived from the unit slug (`PlutusAppsUseCaseGovernance`,
matching the accepted CU-142/CU-144/CU-145 naming line), PascalCase type and
constructor names, lowercase typed const (`signatory`), one `require` per line,
two-space indent, `(** … *)` provenance header — all per PAS-14 and the FC05/FC06
exemplars. The one deliberate deviation from the CU-145 sibling — no datum
record declared — is justified in the header :32-40 (no expressible guard
consumes a datum field: GovState's ByteString/policy-hash/Maybe/map field
shapes are unevidenced per PAS-15(3)/(10), and the only datum-carried operand,
the AddVote deadline, sits behind the inexpressible upper-bound fence). CU-145
declared its record only because its Cancel/Pay legs consumed datum fields;
dead-record declaration here would be non-idiomatic. Consistent with campaign
conventions; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md/LIMITATIONS.md claim was audited; none is overstated,
none fabricated:

- Source sha256 `82638baf…c5626b` — **verified** (shasum run this session).
- Artifact sha256 `a7b9795e…ffe56e3` — **verified** (matches the ask's expected
  hash exactly).
- "ValidityInterval.hs:78-82 first-hand verified" — reproduced independently
  (file exists in the pinned corpus tree; lines read).
- "OnChain.hs S2/S4/S5/S6" — reproduced (OnChain.hs:117-140).
- "the only forwarding-policy occurrence is the hash at :223" — reproduced (grep).
- "the parallel karda sibling renders the same reject-all relation" —
  reproduced (karda `:233` `0b`).
- "0 tabs, no trailing whitespace" static checks — reproduced (`cat -A`: 0 `^I`,
  0 trailing-space lines; `grep '[^ -~]'`: no non-ASCII).
- "constructor order vs :104-109" — reproduced (read).
- Citations of prior rulings are real: W4-r1 F-1 (mint accessors under the
  canonical minting shell only) exists in
  `reviews/w4-r1/CU-142-...-pascard/REVIEW.md:159-192`; the CU-145 upper-bound
  ruling exists in `reviews/w4-r1/CU-145-...-pascard/REVIEW.md:57`; CU-144 r2
  and CU-145 r1 ACCEPT entries exist in `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`.
- The lane's uncertainty disclosures (posture choice CU-142-vs-CU-145, lane-id
  spelling, parse-not-run-by-lane with controller verification) are stated as
  uncertainties, not claims — honest.
- LIMITATIONS.md exists and records every gap I independently found; I found no
  unrecorded simplification.

## Class 5 — License/provenance (blocking): PASS (one cosmetic controller-side note)

Artifact header :114-125 carries all A1 fields, each verified against the ask
and the corpus: unit-id, corpus-row CC-0143, repo `IntersectMBO/plutus-apps`,
pin `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, source path, source sha256
(verified), license Apache-2.0 (permissive — no GPL/AGPL user-decision issue),
purpose spending, base commit `2c2700dcc…`, date 2026-09-29, lane
`w5-cu-0143-pascard`, reviewer `queued` — correct for a first-round artifact
per the ask (queued-plus-reviewer-id is only for artifacts already through an
earlier round). Lane id matches the campaign census (grep across all corpus
pascard artifacts: `w<N>-cu-<NNN>-pascard` is the uniform convention —
`w5-cu-0143-pascard` conforms; PAS-21(2)'s literal `wave-` prefix is not what
any accepted wave artifact carries). SOURCE.md carries the same fields, and
W5-selection.md:63 confirms row 143 = CC-0143 governance Apache-2.0.

**Non-blocking observation (controller-side, not an artifact defect):**
SOURCE.md line 26 (the pascard purpose line) is truncated mid-word at ~120
characters ("…library machinery with no authored conju"). The artifact's own
header :121 carries the complete sentence, and no required provenance field is
lost; noting it so the controller can regenerate that line. Not a finding
against the artifact.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard section) records: exit 0, mechanical state
parsed-clean, diagnostic `name: PlutusAppsUseCaseGovernance`. **Reproduced this
session** from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.pascard
name: PlutusAppsUseCaseGovernance
params: [Context]
body: [case]
EXIT=0
```

Exact match (exit code and first diagnostic line). The LIMITATIONS statement
that the lane itself did not run the parse (L-4; controller verifies) is
consistent with VERIFICATION.md being the controller's record, and is honest.

## A6 determination

a6_confirmed = **true**: every locked-surface form the artifact uses is
authority-sanctioned (class 2 above: PAS-17(2) shell, PAS-04/PAS-06/PAS-07/
PAS-08/PAS-21(3) forms, FC05-exact punctuation), and there is no parse failure
to reproduce — the parse is clean and was reproduced and logged above. Per the
ask's route-note, a clean parse is not itself sanction; sanction was judged
form-by-form. Since the artifact both parses clean and is fully sanctioned, the
correct recorded state is plain `accepted` (the CU-144 r2 disposition), not
accepted-pending-route.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on corpus source + artifact — both match the expected hashes.
2. Full read of Governance.hs (263 lines) at the pinned corpus path.
3. `_build/install/default/bin/pascard parse <artifact>` — exit 0, first
   diagnostic `name: PlutusAppsUseCaseGovernance` (reproduces VERIFICATION.md).
4. Read of pinned `ValidityInterval.hs:70-110` (lessThan/toUpperBound verified).
5. Grep + read of pinned `StateMachine/OnChain.hs:117-140` (S1-S6 verified).
6. `grep forwarding|MintingPolicy` on Governance.hs (single :223 occurrence).
7. Read of karda sibling artifact (reject-all `0b` body :233).
8. `cat -A` / non-ASCII grep on the artifact (0 tabs, 0 trailing WS, ASCII-only).
9. Read of style authorities: `sections/pascard.md` (PAS-01..PAS-21),
   `test/family/locked_fc01/family_vesting_claim.pascard`,
   `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard`,
   FC00-FC07 directory listing.
10. Read of precedent artifacts CU-144 pascard (full), CU-145 pascard (header +
    body), and lane-id census grep across all corpus pascard artifacts.
11. Read of prior review dossiers: W4-r1 CU-142 pascard (F-1 ruling),
    W4-r1 CU-145 pascard (upper-bound ruling); review-log.jsonl entries for
    CU-142/144/145 pascard (ACCEPT provenance of the cited precedents).
12. `grep CU-143` in `waves/W5-selection.md` (row 143 present, Apache-2.0).
13. Grep of PHASE8-DESIGN-ACTIONS.html (LD-P2 present; nothing in the artifact
    contradicts the Phase 8 authority — no sets/bounded collections used).

## What I did NOT check

- The other four language artifacts of this unit (cabol/adabasic/karda/cardalog)
  — out of scope for this pascard review; the karda sibling was read only as
  evidence for the pascard header's cross-language claim.
- The controller's "70/70 provenance_ok" census (SOURCE.md:15) — only this
  unit's own provenance was re-verified.
- No execution/compilation of the artifact beyond the syntax-only parse gate;
  no UPLC output, sourcemap or lowering behavior examined.
- The forwarding minting policy's library internals (MonetaryPolicies.hs,
  Ledger/Typed/Scripts.hs) were not re-derived; only the file-level fact the
  disclosure rests on (single hash occurrence, no authored policy) was verified.
- The claim that no real key can satisfy the 56-zero placeholder is taken from
  the accepted CU-144/CU-145 precedent, not re-cryptanalyzed.
- Git history/blame of the artifact (read-only review; not needed for the
  verdict).
