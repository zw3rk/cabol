# W7 r1 senior review — CU-115-teddyswap-uada x karda

VERDICT: ACCEPT (accepted-pending-route per A6; a6_confirmed = true)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-30. W7 review
  round 1 (campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.karda`
  (sha256 b7d519c4cf0ef27e1a58a99daac0031b1057d09253f0bbcc459c3036930372fa —
  verified by me, matches the ask and coverage.jsonl line 699).
- Source of record: `repositories/teddy-swap/uada-contracts/b961f5e9b251/uada/onchain/uada.py`
  (sha256 2045e5ea34cd48842308f7c4b1b4cd5a729a32d88f5ef0035a9ad2189ed8791a —
  verified by me, read in full, 216 lines). Sibling `uada/onchain/util.py` (180 lines)
  and `uada/onchain/utils/ext_fraction.py` (6 lines) also read in full — the artifact
  cites them for facts.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source is either rendered with preserved
operator direction or recorded as a gap with an accurate line citation. I traced
each claim:

- Tri-purpose dispatch verified: Minting arm = `check_withdrawal_invoked` only
  (uada.py:138-145, quote at :144 verbatim); Spending arm adds the unique-NFT
  check (:147-162, index fetch :159); Rewarding arm = supply invariant + fees
  (:163-213); else-reject (:214-215). All match the header's account (artifact
  lines 18-33).
- `withdrawalInvoked` (artifact :154-157) renders `own_staking_credential in
  tx_info.wdrl.keys()` (uada.py:77-79) as membership over relocated parameters —
  faithful; the StakingHash/ScriptCredential construction and wdrl view are
  recorded gaps (KRD-15(2),(5),(6) — citations accurate).
- `positionTokenPresent` (artifact :169-172) renders `token_present_in_output`'s
  `qty > 0` (util.py:158-167, expression at :165-166) as `0<positionQty` —
  direction preserved; inputs view / positional indexing / value lookup recorded
  as gaps.
- `uAdaMintMatchesDiff` (artifact :187-193) renders both conjuncts of
  `check_mint_exactly_n_with_name` (util.py:137-145): equality
  `mint[policy_id][name] == n` → `mintedUAda=expectedDiff`, and
  `len(mint[policy_id]) == 1` → `movedCount:+/0<>underPolicyQuantities;
  alone:movedCount=1`. The zero-quantity-entry reasoning matches accepted CU-084's.
  own-policy id (uada.py:169) and `b"uADA"` (:170) recorded as unstatable.
- Unrendered legs all recorded, none silenced: SUPPLY-SUMS (:37-67, :169-178,
  `expected_diff = locked - unlocked` at :178 — verified), FEE-PARAMS (:184-193,
  UAdaFeeParams CONSTR_ID 5 fields at :18-31 — verified, including the two
  `Union[Fraction, Nothing]` percents), FEE-COMPUTE (compute_fee :83-96 = max/
  ceil semantics — verified; `mul_fraction_int` is exactly
  `Fraction(a.numerator * b, a.denominator)` at ext_fraction.py:4-6 — verified by
  reading the file; ceil_fraction is imported `from opshin.std.fractions import *`
  at ext_fraction.py:1 and I confirmed no opshin tree is vendored in the pinned
  uada-contracts snapshot — the "not vendored at this commit" claim is accurate),
  TREASURY-PAYOUT (:99-116, gate `expected_fee >= 1_000_000` at :110 — verified;
  the no-scalar-`|` ground matches the KRD-15 sanctioned-operator list, which has
  no scalar disjunction or negation).
- Docstring misnomer claim verified: uada.py:127 says `one_shot_nft_policy_id`,
  the actual parameter at :120 is `parameter_auth_nft_policy_id`. Recorded, not
  "corrected" — honest.
- Every source line number cited in the artifact header that I checked (≈25
  citations across uada.py/util.py/ext_fraction.py) resolved to the claimed
  content. No altered or inverted operator found. No silent simplification.
- Purpose not swapped: no entry is registered at all; all three source purposes
  are named in the header with their line ranges. Net acceptance relation stated
  in-artifact (:195-208) and in LIMITATIONS ("accepts nothing, strictly stronger
  than the source") — the KRD-17 sentence is present.

## Class 2 — Surface legality (blocking): PASS

The artifact's only executable forms are three pure Boolean lambdas over
parameters plus slash comments. Each form is sanctioned:

- `/` comment lines — fixture `test/family/locked_fc01/family_vesting_claim.karda:1`
  (fixture sha256 re-verified: ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153,
  matches the style-guide pin).
- `name:{[p1;p2]…};` lambda with multi-parameter list — fixture:3-7
  (`claimLogic:{[tx;datum]`), six-parameter precedent in accepted CU-060
  (`deprecatedScriptActive:{[deprecatedHash;hash;windowLower;windowUpper;rangeLower;rangeUpper]`).
- `name:expr;` bindings — KRD-08 / authority LD-K1 fragment.
- `x in y` membership — fixture:4.
- Comparisons `0<`, `=` — KRD-08 (`0<amounts`), accepted CU-060
  (`matches:withdrawScript=hash;`).
- `+/` reduction over `0<>` mask — KRD-08; accepted CU-084:58
  (`movedCount:+/0<>amounts;`).
- Scalar `&` conjunction — accepted CU-060:160 (`active:hashMatches&lowerInside&upperInside;`).
- Kernels return scalar Booleans (KRD-04 compliant); no `require`-free policy is
  registered, so KRD-07's `1b`-termination rule for combinator policies does not
  apply — the binding-name termination matches accepted CU-084:57-61.
- No pre-lock forms: no percent comments, no `plutus: v3` preamble, no `on Tag:`
  dispatch, no `ctx: ScriptContext`, no dossier algebra, no Unicode glyphs, no
  embedded UPLC, no fabricated imports. No cross-language leakage.
- No-export posture legality: the frozen extension list (authority: "module,
  top-level imports:, constrType, checked cast, and exportValidator are
  deliberate Karda module and ledger extensions"; freeze paragraph "Freeze
  module, top-level imports:, namespace resolution, constrType, cast,
  spendingValidator, and exportValidator contracts" — both extracted by me from
  PHASE8-DESIGN-ACTIONS.html) contains no minting/rewarding combinator
  (KRD-15(2)), and the authority's only constrType field types are
  `PlutusV3.PubKeyHash; PlutusV3.POSIXTime` (verified in the authority's own
  constrType example), so the UAdaStakingPosition datum (PolicyId/TokenName byte
  strings, util.py:36-46) is undeclarable — the accepted CU-113 ground
  (CU-113 = ACCEPT W3 round 1, confirmed in coverage.jsonl). Declining the
  spendingValidator registration rather than shipping an empty (fail-open) body
  is the KRD-17-correct call.

## Class 3 — Idiomaticity (quality): PASS

The artifact reads exactly like the accepted no-export family idiom: provenance
block as slash comments (KRD-02), per-kernel doc comments stating the source
decision and the 1b/0b reading, kernels over relocated parameters (CU-084
amounts / CU-085 inputs / CU-089 resolved-bounds / CU-060 device — all four
confirmed accepted in coverage.jsonl), and the closing net-acceptance paragraph
(CU-060/CU-113 shape). Naming is lowerCamelCase for kernels
(`withdrawalInvoked`, `positionTokenPresent`, `uAdaMintMatchesDiff`) and short
lowercase per-leg Booleans (`invoked`, `present`, `qtyOk`, `alone`, `ok`) per
KRD-11. No non-idiomatic-but-legal construct found.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md/LIMITATIONS.md (karda sections):

- "No on-chain entry registered … artifact accepts nothing, strictly stronger
  than the source" — true of the artifact (no `exportValidator`, no combinator).
- "spendingValidator registration rejected: … no attested constrType field type
  (authority names only PubKeyHash/POSIXTime)" — verified against the authority.
- "ceil_fraction from opshin.std.fractions, not vendored at the pinned commit" —
  verified (no opshin tree in the snapshot; import at ext_fraction.py:1).
- "Kernel op provenance: +/0<> from accepted CU-084, scalar & from accepted
  CU-060, in from the locked fixture" — all three verified in-repo and all three
  precedent cells confirmed ACCEPT in coverage.jsonl.
- License claims ("recorded verbatim as unknown; W7 user-ruling promotion whose
  corpus license record is empty; never invented or upgraded") — verified against
  units.jsonl row 139: license "unknown", reason records
  "licenses/teddy-swap/uada-contracts/b961f5e9b251/ is empty … PROMOTED …
  explicit user license decision (directive 'all')". Disclosure honest.
- The artifact repeatedly downgrades its own kernels to "contract records, not
  entries" — no overstated fidelity. No fabricated verification data found.

## Class 5 — License/provenance (blocking): PASS

All twelve A1 header keys present and correct (artifact :1-12): unit id, corpus
row CC-0115, repo, commit, path, source sha256 (hash-verified by me), license
`unknown` (verbatim per corpus record; W7 promotion disclosed in LIMITATIONS per
the ask's caveat — disclosure judged, license question settled by the user),
purpose (tri-purpose + no-entry disclosure), base commit (matches campaign pin),
date 2026-09-30, lane `w7-cu-0115-karda` (unit-based, KRD-19(2)), reviewer
`queued` — correct for a round-1 artifact (the parenthetical gloss is the
campaign-dominant form: 120 of 154 karda artifacts carry it; it still asserts
only "queued", no self-acceptance).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (karda) records command `karda check`, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character` — matching coverage.jsonl line 699. I reproduced
it myself:

```
$ _build/install/default/bin/karda check \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT:1
```

(identical exit and diagnostic). The artifact's first byte is `/` (od-verified),
i.e. the rejection is the pre-lock route rejecting the locked slash-comment
surface itself: the locked fixture fails the identical way under my own run
(`karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, same
diagnostic), exactly the style guide's baseline-route evidence. Evidence, not a
defect.

## A6 determination

a6_confirmed = **true**: every locked-surface form used (slash comments, lambdas,
bindings, membership, comparisons, `+/` reduction, scalar `&`, Boolean atoms in
comments) is sanctioned by the locked fixture / Phase 8 authority / style guide
/ accepted precedents, and the parse failure is reproduced (by me) and logged
(in VERIFICATION.md and coverage.jsonl).

## Findings (all non-blocking)

1. **Reconciliation item (per the ask, not a per-cell defect):** unit-level
   posture divergence inside CU-115 — cabol renders the rewarding arm only,
   pascard the spending arm only (parsed-clean), adabasic "built as spending",
   cardalog a spending clause, karda registers no entry at all. Each language
   discloses its own choice; the controller should reconcile the unit's posture
   story as it does per KRD-18/unit reconciliation. Evidence: SOURCE.md:20-46
   (per-language purpose lines), LIMITATIONS.md per-language sections.
2. **Cosmetic, no action:** LIMITATIONS.md:76 dates the W7 user-ruling promotion
   "rulings of 2026-09-30", while units.jsonl row 139 and
   waves/W7-makeup-selection.md:49 record the promotion on 2026-09-23 (directive
   'all'). The ask itself dates the user's settlement 2026-09-30; the license
   value (`unknown`) and the empty-corpus-record disclosure are accurate either
   way. Not a scored-class defect.
3. **Cosmetic, no action:** the header cites "the CU-083 device" for
   already-comparable parameter spellings, but CU-083 is itself a same-wave W7
   cell still `authored-pending-review` (coverage.jsonl) — not an accepted
   precedent. The device it names is independently attested in accepted
   CU-060/CU-085/CU-089, so the citation's substance holds.

## Checks run (all executed in this review session)

1. `shasum -a 256` on the artifact (b7d519c4…) and the pinned source
   (2045e5ea…) — both match the ask/ledger.
2. Read uada.py (216 lines), util.py (180 lines), ext_fraction.py (6 lines) in
   full; verified ~25 cited line ranges and quotes.
3. `_build/install/default/bin/karda check <artifact>` from the repo root —
   exit 1, diagnostic identical to VERIFICATION.md.
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   — exit 1, same diagnostic; fixture sha256 matches the style-guide pin.
5. `od -c` on the artifact's first bytes — line 1 col 1 is `/`.
6. Confirmed no opshin tree / fractions.py vendored in the pinned uada-contracts
   snapshot (`ls` + `find`).
7. Read units.jsonl row 139 (CC-0115), coverage.jsonl CU-115 rows (696-700) and
   the cited precedent cells (CU-084/201/089/105/104/113/085/088/060 all
   `accepted-pending-route` with ACCEPT; CU-083 W7 queued).
8. Extracted the Phase 8 authority passages (frozen extension list, freeze
   paragraph, constrType field types, constant-literal open decision) from
   PHASE8-DESIGN-ACTIONS.html.
9. Surveyed reviewer-field conventions across all 154 karda artifacts (glossed
   `queued` = 120, plain `queued` = 33, variant gloss = 1).
10. Read the rubric, karda style guide, locked fixture, and precedent artifacts
    CU-084/CU-113/CU-201 in full; CU-060 kernel section; CU-085/CU-089/CU-083
    lambda signatures.

## What I did NOT check

- Did not run `dune build`/`make` or any build (forbidden by the ask); the
  karda binary at `_build/install/default/bin/karda` existed and ran.
- Did not verify the cabol/pascard/adabasic/cardalog artifacts of this unit
  beyond their SOURCE.md/LIMITATIONS.md prose (other reviewers' cells); in
  particular the pascard blueprint.json grounding and the cardalog spending
  clause were not audited by me.
- Did not execute any corpus code (campaign law); opshin's `ceil_fraction`
  semantics were accepted from the call-site contract as the artifact records
  them (the adabasic section's pointer to the corpus's OpShin snapshot was not
  independently opened — the karda artifact itself disclaims the vendoring).
- Did not read the translator self-report (not in the repo; must not be
  requested or reconstructed — plan §9 bias control). SOURCE.md/LIMITATIONS.md
  claims were audited against reality only.
- Did not verify the CU-105 "scalar subtraction" record or CU-088's scalar-`|`
  note beyond their acceptance states in coverage.jsonl.
- Did not check whether the W7 lane's claim "5/5 provenance_ok" reflects lane
  activity — only the end state (hashes match) was verified.
