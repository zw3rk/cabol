# Senior review (W4 round 1, T-21) — CU-225-hydrozoa × pascard

**VERDICT: ACCEPT** — **a6_confirmed: true**.

All six rubric classes pass with zero blocking and zero corrective findings.
The controller records plain **accepted (parse clean)** — the route accepts the
artifact (exit 0, reproduced this session, check 5 below), so
accepted-pending-route relief is neither needed nor implied, exactly the
encoding of the accepted CU-145-pascard re-review
(`reviews/w4-r1/CU-145-…-pascard/REVIEW.md`). Two non-blocking observations
(O-1, O-2) are recorded for the controller; neither requires a lane edit.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.pascard`
  (sha256 `62e6c4b5b052558f6e9e5a1cc3f3a8ae6d2c634bfa54104187daa4f55f002d7a` —
  verified this session, check 1; matches the ask).
- Source of record: `cardano-hydrozoa/hydrozoa` @ `c75b9d7c06272020edd5bc61e95e7de64da0456d`,
  `cardano-onchain/src/main/scala/hydrozoa/rulebased/ledger/l1/script/plutus/DisputeResolutionScript.scala`,
  sha256 `ae9623a377f97c7550b55ce78c12bd1597d6b19edbfbe6dd6c63b19643088878` —
  verified this session against the local corpus copy (check 2), read **in
  full** (672 lines: validator :1-652 + companion :654-671).
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution after the Kimi allowance was exhausted (CLAUDE.md);
  date 2026-09-28; W4 review round 1 (campaign plan T-21).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (recorded
  correctly in artifact header :159, SOURCE.md:11, VERIFICATION.md:4).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes). Style guide: `sections/pascard.md` (PAS-01..PAS-21).
- Bias control: the translator's self-report was not in the repo and was not
  requested; SOURCE.md/LIMITATIONS.md were audited claim-by-claim and credited
  as proof for nothing.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.pascard`
   → `62e6c4b5b052558f6e9e5a1cc3f3a8ae6d2c634bfa54104187daa4f55f002d7a` —
   matches the ask's expected hash and the header's `source-sha256`-block
   self-pin (:156). Also hashed SOURCE.md / LIMITATIONS.md / VERIFICATION.md
   (SHA256SUMS in this dossier).
2. `shasum -a 256` on the local corpus source
   `…/repositories/cardano-hydrozoa/hydrozoa/c75b9d7c0627/cardano-onchain/src/main/scala/hydrozoa/rulebased/ledger/l1/script/plutus/DisputeResolutionScript.scala`
   → `ae9623a377f97c7550b55ce78c12bd1597d6b19edbfbe6dd6c63b19643088878` —
   matches the ask, SOURCE.md:9, and artifact header :156.
3. Read `DisputeResolutionScript.scala` in full (672 lines). Re-checked every
   line number the artifact header and the pascard LIMITATIONS section cite —
   all accurate: DisputeRedeemer enum Vote/Tally/Resolve/Abstain :30-34 ✓,
   VoteRedeemer(sec, headMultisig, coilMultisig) :39-43 ✓, TallyRedeemer
   Continuing/Removed :51-53 ✓, spend entry :151-156 ✓, ownRef lookup + onlyNonAdaAsset
   :170-174 ✓, single-box bound :178-186 ✓, AwaitingVote peer-signature leg
   :189-191 ✓, ratchet legs :192-205 ✓, treasury/regime reference legs :214-257 ✓,
   Vote validity upper bound :261-265 ✓, head multisig :270-289 ✓, coil quorum
   :301-333 ✓, versionMajor :336-339 ✓, Vote output bundle :343-376 ✓,
   two-inputs scan :405-413 ✓, Continuing/Removed selection :415-428 ✓,
   asset-class match :432-434 ✓, key/link adjacency :438-443 ✓, other-input
   exclusion :448-456 ✓, Tally treasury/regime :468-496 ✓, Tally validity start
   :498-505 ✓, residual ADA :512-515 ✓, continuing output :517-532 ✓, maxVote
   inheritance/link/key :535-548 ✓, Resolve treasury legs :558-584 ✓, Abstain
   legs :591-631 ✓, maxVote helper :633-650 ✓, companion object :654-671 ✓.
4. Verified the artifact's cross-file citations against the pinned corpus:
   `state/VoteState.scala` — `case class VoteDatum` :53 (fields through :58),
   `enum VoteStatus` :84 with AwaitingVote(peer) :85 / Voted(commitment,
   versionMinor) :86 / Abstain :87, `type KzgCommitment = ByteString` ("G1
   compressed point") :97-98, `StandaloneEvacuationCommitmentOnchain(headId:
   TokenName, versionMajor, versionMinor, commitment)` :112-117 — all exactly
   as the header (:9, :23-24, :29, :38-39) cites. `RuleBasedTreasuryScript.scala:135`
   → `def cip67BeaconTokenPrefix: ByteString = hex"01349900"` ✓ (header :54-55).
5. Reproduced the mechanical parse gate exactly as the ask names it:
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.pascard`
   → output `name: HydrozoaDisputeResolution` / `params: [Context]` /
   `body: [case]`, **exit 0**. This reproduces VERIFICATION.md's pascard entry
   (exit 0, parsed-clean, first diagnostic line `name: HydrozoaDisputeResolution`)
   exactly. No dune build or make was run; the installed binary was present
   (`_build/install/default/bin/pascard` → `src/pascard/pascard_main.exe`).
6. Read the style authorities: `sections/pascard.md` in full (PAS-01..PAS-21);
   the locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard`
   (20 lines); FC01 `claim.pascard` (multi-line datum record + `Datum.` access +
   `StartsAtOrAfter`); FC05 `vault.pascard` (the PAS-06 case punctuation the
   artifact follows); FC03 (set/CountUnique — not used here); FC04 (minting
   forms — not used here); FC06 (redeemer-predicate idiom). Phase 8 authority
   (`PHASE8-DESIGN-ACTIONS.html`) was grepped by the CU-142 reviewer for
   mint-form statements (zero hits); CU-225 writes no minting forms and no era
   clause, so the wave-relevant FC04-composition hazard does not apply.
7. Precedent survey: read the accepted pilot artifacts CU-007 (`.pascard`:
   `const nobody: PaymentKeyHash = "0000…"` fail-close device; record fields
   declared-but-never-dereferenced with recorded reasons; AnnounceWinner
   kept-expressible-leg posture; LIMITATIONS records "no upper-bound endpoint
   method exists — new capability gap beyond the PAS-15 register") and CU-019
   (`.pascard`: shell-2 typed const), and the W4-r1 sibling CU-145
   (`.pascard`: **identical shell-2 arrangement** — `params Context` /
   `purpose spending` / `const` / `type … record` / `type A = (…)` / `case` —
   ACCEPT this same round, `reviews/w4-r1/CU-145-…-pascard/REVIEW.md`). The
   CU-225 lane id `w4-cu-0225-pascard` and the `reviewer: queued` field (with
   the campaign's parenthetical) match the recorded convention
   (`w4-cu-0145-pascard`, `pilot-cu-0019-pascard`).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing leg of the source is either rendered or recorded, with
accurate line citations (check 3). Rendered: the two peer-signature legs the
surface can express — the Vote Reserved-phase leg `tx.signatories.contains(pkh)`
(:189-191) → `require Context.Tx.SignedBy(Datum.peer);` (artifact :177) and the
Abstain step-3 leg (:610) → artifact :190. Recorded as gaps (header :47-124 +
LIMITATIONS pascard :27-44, no overlaps and no omissions I could find against
my full source read): all input/reference-input/output scans, the CIP-67 beacon
test, Unresolved/regime datum matches, both validity fences, the ed25519 multisig
walkers, versionMajor/ratchet redeemer fields, the continuing-output bundles,
residual-ADA arithmetic, and maxVote. The four redeemer constructors are kept in
source declaration order with payloads recorded as unreachable (PAS-13/PAS-18,
LIMITATIONS :30-31). The datum flattening (key/link/peer) is disclosed with its
exact field provenance (header :21-31, verified against VoteState.scala :53-58,
:85). Purpose preserved: spending, from the source `spend` entry (:151-156) —
A9 ✓. Net acceptance relation stated and accurate (header :126-136): Vote/Tally/
Resolve strictly stronger (fail-closed on `nobody`), Abstain weaker by exactly
the disclosed flattened status gate and dropped conservation legs — the PAS-19
required sentence, present in both header and LIMITATIONS.

## Class 2 — Surface legality (blocking): PASS

The file is exactly PAS-17(2) shell: `program HydrozoaDisputeResolution;` /
`params Context` / `purpose spending` / `const nobody: PaymentKeyHash = "0…0";`
/ `type VoteDatum record … end;` / `type DisputeAction = (Vote, Tally, Resolve,
Abstain);` / `begin case … end end.` (artifact :164-194). Every form is
sanctioned: const form PAS-08/PAS-21(3) (56-hex zeros, typed, CU-019/CU-007
precedent); record + action enum PAS-04 (field types `Integer`/
`PaymentKeyHash` only — the two evidenced types); case dispatch PAS-06 with
exact punctuation (non-final branches `end;`, final bare `end`, case bare
`end`, program `end.` — verified :180/:184/:188/:192/:193/:194); `require`+
bare `accept` per branch PAS-07; `Context.Tx.SignedBy(<field|const>)` PAS-08.
No era clause, no minting forms (so the known FC04+v3-pragma grammar hazard is
inapplicable), no `reject(`, no `if/then`, no loops, no compound conditions, no
cross-language leakage, no invented helpers. The identical arrangement was
ACCEPTed this round for CU-145-pascard. No fabrication (A7): the only literal
the artifact adds is the disclosed 56-zero `nobody` placeholder (header :148-149)
— the source fixes no key hash, and none was invented.

## Class 3 — Idiomaticity (quality): PASS, no findings

Reads exactly like the canonical family: program name contract+role PascalCase
(`HydrozoaDisputeResolution`, cf. `CardanoFoundationTemplateBet`, CU-007);
record/action names track the source types (`VoteDatum`, `DisputeAction` per
the FC05 `RecoveryAction`/FC06 `HashlockAction` convention); lowercase field
names and lowercase typed const (`nobody`); bare-constructor case labels;
one condition per `require` line. Nothing non-idiomatic-but-legal to rewrite.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md and the LIMITATIONS pascard section checked
out (checks 2-5): provenance fields match reality; the pascard gap list is a
complete and accurate mapping of my own full source read; "key and link
declared but never dereferenced" is true of the artifact and their only source
uses are indeed the dropped cross-UTxO/output-datum comparisons (:375-376, :441,
:545, :548, :630-631); the CU-007 upper-bound-gap and never-dereferenced
precedents exist as described (check 7); "Parse gate not run per the ask …
the controller owns verification" is consistent with the controller-run
VERIFICATION.md entry, which I reproduced exactly (exit 0, same diagnostic).
The lane's refusal to datum-relocate Tally's `deadlineVoting` fence is the
honest choice — it is cross-UTxO treasury state, not a validator parameter, so
PAS-21(3) does not reach it and a relocated copy nothing binds would be
client-trusted — and it is disclosed with the alternative (LIMITATIONS :44).
No overstated fidelity, no missing limitation, no fake verification data.

## Class 5 — License/provenance (blocking): PASS

Header carries the complete A1 block (artifact :151-162): unit-id CU-225-hydrozoa,
corpus-row CC-0225, repo, pinned commit, source path, source sha256 (verified),
license Apache-2.0 (matches the corpus row; no GPL/AGPL hygiene issue, A8),
purpose spending, base-commit, date 2026-09-28, lane `w4-cu-0225-pascard`
(campaign wave-lane convention, cf. `w4-cu-0145-pascard`), reviewer `queued` —
correct for a round-1 artifact (the parenthetical matches the accepted CU-145
form). SOURCE.md mirrors all fields.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md's pascard entry records the mechanical gate at the baseline
pin: command, exit 0, mechanical state parsed-clean, first diagnostic
`name: HydrozoaDisputeResolution`. I reproduced it verbatim (check 5): exit 0,
identical output. A6: the artifact parses clean (no failure to log), and every
form it uses is authority-sanctioned (class 2) — a6_confirmed is therefore
**true**; the artifact records as plain accepted (parse clean), not
accepted-pending-route.

## What I did NOT check

- The four sibling-language artifacts of this unit (`.cabol/.abas/.karda/.clog`)
  and their LIMITATIONS sections — outside this pascard-scoped ask.
- The source's transitive dependencies beyond the two files cited above
  (`RuleBasedTreasuryValidator.findRegimeReference` body, `TreasuryState`/
  `RegimeState` definitions, `ValueExtension`/`ByteStringExtension` semantics)
  — the artifact records these as consumed sibling-unit subjects (header
  :141-145), which matches the corpus row's single-file scope.
- Whether the 56-zero ed25519/blake preimage is truly unfindable — taken as
  computationally infeasible per the CU-007/CU-019/CU-145 accepted precedent.
- Runtime/route behavior beyond the `parse` gate (no compiler runs; none
  sanctioned by the ask).
- Campaign ledger contents beyond reading precedent REVIEW.md dossiers and
  listing the w4-r1 directory; no ledger was modified.

## Non-blocking observations (for the controller; no lane edit required)

- **O-1** — The header cites "the CU-142 Guess" kept-leg treatment (artifact
  :119). CU-142-pascard's own W4-r1 verdict is REVISE, but for an unrelated
  minting-form legality finding in that artifact; the kept-expressible-leg
  posture CU-225 borrows is independently sanctioned by PAS-19(a) and the
  accepted prior-wave CU-007 AnnounceWinner leg, so the citation is decorative,
  not load-bearing.
- **O-2** — The flattened `peer` field's content for Open-phase boxes is
  undefined by the flattening (disclosed as lane uncertainty 3, LIMITATIONS
  :44). With Vote/Tally/Resolve fail-closed this cannot affect acceptance on
  those branches; on Abstain it is already inside the disclosed fail-open
  residual. A datum-ABI note for downstream consumers only.
