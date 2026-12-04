# VERDICT: REVISE — CU-050-projected-nft-whirlpool × adabasic (W3 round 1)

- reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fallback law: CLAUDE.md, packet section 2)
- date: 2026-09-27 (review executed 2026-09-28)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review time: `57449e0d3d593febc0ac1da489f616cb3fc1544f`, branch
  `integration/corpus-idiomatic-translation-20260917` (no branch switch; git read-only)
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.abas`
  sha256 `e78a453ddb8e120daaad821a3740c67ca315ea858a76fd6097b641547336ae15` — **verified by my
  own `shasum -a 256` this session; matches the dispatch value**
- a6_confirmed: **true, with a carry-over caveat** — every locked-surface *statement form*
  the artifact uses is fixture/authority sanctioned (§2), and the route parse failure is
  reproduced by me and logged in VERIFICATION.md (§6). The single finding below is a
  one-token type-name edit at line 132, after the route's first failure point (line 123),
  so this A6 confirmation carries over to the corrected bytes provided nothing else
  changes; the controller should re-gate the corrected bytes as usual.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier.

Rubric scored: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
(sha256 `cf881b7ab16eff899fd076fdf27b63237df6f38fbc9badb59a8158daa096cc45`).
Style authorities: `sections/adabasic.md` (rule ids ABA-01..ABA-24), the locked fixture
`test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified this session, matches
the guide's pin `964b9604…`), the FC00–FC07 canonical examples under
`examples/family/contracts/`, and the Phase 8 authority
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
(sha256 `454ed2ab…`). Bias control: the translator self-report was never requested or read;
SOURCE.md / LIMITATIONS.md were audited as claims, not credited as proof.

---

## 0. Summary

A faithful, honest, precedent-shaped reject-all rendering of a dual-purpose Aiken
hololocker whose entire policy surface is inexpressible on the locked AdaBasic surface.
Every policy-bearing literal, arm, bound and conservation check of
`cardano/validators/hololocker.ak` is either traceable in the artifact's one faithful leg
(the datum decode `DIM`) or recorded with source line refs in the header comments and the
LIMITATIONS adabasic section; the net acceptance relation ("strictly stronger") is stated
in both places as ABA-22 requires. Provenance header is complete and correct; `reviewer:
queued` is the right value for a round-1 artifact. The parse gate reproduces exactly.

One class-3 (idiomaticity) finding blocks ACCEPT: the `DIM` type token is the `USES`
module name itself (`AS HololockerStateV1`) instead of the module's inner type name
(`AS HololockerState`), deviating from the locked fixture's normative spelling and from
every accepted artifact in the campaign (58 of 60 `.abas` artifacts use the
module-minus-`V1` token; only this artifact and its unreviewed W3 sibling CU-016 deviate),
and the LIMITATIONS entry that justifies the spelling cites precedents that do not support
it. One-token fix + two citation fixes → ACCEPT.

---

## 1. Fidelity (blocking) — PASS

Source read in full (436 lines) at
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/PaimaStudios/projected-nft-whirlpool/53f8840c2535/cardano/validators/hololocker.ak`;
sha256 verified by me: `b0189eed56c95664b8a3d73e78a7dc93076cc620fc71b560ba7dc64d6546b813`
(matches header line 6, SOURCE.md line 9 and the dispatch value). Corpus code never
executed.

Every source element checked against the artifact's records (artifact header lines 14–120
and LIMITATIONS.md adabasic section lines 45–59); every line citation below was verified
against the source by me:

- Datum `State { owner, status }` (:18-24) — header :22; `Owner` PKH(ByteArray) /
  NFT(PolicyId, AssetName) / Receipt(AssetName) (:44-53) — header :23-25; `Status`
  Locked | Unlocking{out_ref, for_how_long}, slots (:28-40, :37) — header :26-27. ✓
- Redeemer `Redeem` single record, no variants, fields partial_withdraw / nft_input_owner /
  new_receipt_owner (:59-64) — header :28-30; correctly drives "no SELECT CASE rendered"
  (LIMITATIONS :54). ✓
- Constants `minimum_lock_time = 300000` (:75), `ada_policy = ""`, `ada_token_name = ""`
  (:77-79) — header :31-32; unrepresented per ABA-16/FAM-2 (LIMITATIONS :55). ✓ (No CONST
  spelling exists on the locked surface — ABA-20 table row 5; recording rather than
  inventing is the required action.)
- PKH arm signer membership (:113-116) — header :35; gap recorded (LIMITATIONS :48) with
  the honest reason no `REQUIRE … IN Ctx.Signers` is written: the payload sits inside a
  sum-typed variant with no sanctioned projection, and re-typing `Owner` into a key-typed
  datum field would misstate the source datum (header :70-76, ABA-24(3) discussion). This
  is a disclosed judgment call, listed as a lane uncertainty (LIMITATIONS :59). ✓
- NFT arm: redeemer-named input lookup + `quantity_of == 1`, NFT spent not burned
  (:119-131) — header :36-38; gap (LIMITATIONS :49, ABA-08). ✓
- Receipt arm: own script credential from the input address's payment credential
  (:135-137), burn −1 (:142), Locked → mint next receipt +1 named by
  `new_receipt_owner` with owner becoming that receipt (:144-151), Unlocking → no mint
  (:153-155) — header :39-45; gaps (LIMITATIONS :50). ✓
- Locked branch: `Finite(upper)` (:164-166), continuation datum
  `upper + minimum_lock_time` (:169-176), `find_outputs_offset` scan (:178-179, :252-264),
  partial withdraw (:181-183, :266-325: remainder inline datum status Locked :283-286,
  `in_ada <= rem_ada + out_ada` :309, ada policy :310-311, native-asset conservation
  :313-322, both addresses :324), full withdraw (:185, :327-358: `in_ada <= out_ada`
  :352-353, rest-value equality :355, address :357) — header :47-60; gaps (LIMITATIONS
  :51-52). ✓
- Unlocking branch: `Finite(lower)` and `for_how_long <= lower` (:189-196) — header :61-62;
  gap with the unit-mismatch reasoning spelled out (LIMITATIONS :53). ✓
- Mint endpoint (:203-247): BurnTokens all −1 (:218-226), MintTokens base =
  `cbor.serialise` of the first input's output reference (:227-231), token names
  `blake2b_256(bytearray.push(base, counter))` (:420-435), quantity-1 assets expected and
  locked under an inline `Receipt`/`Locked` datum at the script credential (:364-416),
  same-transaction burns skipped (:400-411) — header :105-113; gap (LIMITATIONS :45). ✓
  Dual-purpose handling is exactly the rubric's sanctioned shape: the expressible purpose
  (spending) is rendered, the inexpressible one (minting — only `SPENDING CONTEXT` is
  sanctioned, ABA-20 table row 1) is honestly recorded. No purpose swap. ✓
- The one rendered leg — `DIM LockState … = Ctx.Datum` mapping the source's unconditional
  typed datum decode (`fn spend(datum: State, …)` :85; `let State {…} = datum` :107) — is
  faithful: a missing/malformed datum rejects at the DIM (LD-A3 via ABA-07), as the failed
  decode does in the source. ✓
- Reject-all posture (artifact :139) is ABA-22 rung (b) with the required net-relation
  sentence in both header (:100-103) and LIMITATIONS (:46): "artifact accepts no spends …
  strictly stronger". Accepted precedent: CU-017 (style guide ABA-22 DO) and CU-032
  (`.abas:44`, an accepted pilot artifact with the identical shape: comment block + a
  single unconditional statement-level `REJECT "…"`, no SELECT CASE, no REQUIRE). ✓

No missing, altered or inverted policy literal found; no silent simplification found.

## 2. Surface legality (blocking) — PASS (the one deviation is scored as class 3, §4)

Every statement form in the artifact's code block (lines 122-141) is fixture-sanctioned:
`CONTRACT <PascalCase>` (fixture :1), `TARGET PlutusV3` (fixture :2, the locked spelling —
not the pre-lock `Cardano.PlutusV3` that ABA-03 bans), `USES <one module>` (fixture :3),
`VALIDATOR <Name>` + indented `SPENDING CONTEXT Ctx` (fixture :5-6), `DIM … AS … =
Ctx.Datum` (fixture :7), apostrophe comments (fixture :9; LD-A3), quoted `REJECT "…"`
(ABA-06/LD-A4), `END VALIDATOR`/`END CONTRACT` (fixture :14-15). No `WITH` nesting, no
`MATCH/WHEN`, no `TRANSACTION_*` builtins, no `MINTING CONTEXT` (the mint endpoint is a
recorded gap, which ABA-20 row 1 requires — never a `MINTING` spelling by analogy), no FC04
mint forms, no v3-pragma composition, no in-file type declarations, no constants, no
iteration, no cross-language leakage. Byte scan this session: 0 tabs, 0 `*>`/`REM`/brace/
`//` comment forms, 0 non-ASCII bytes; four-space indent confirmed.

The W3 minting note in the dispatch is not triggered: this artifact uses no minting forms
at all, which is the sanctioned disposition for an inexpressible mint purpose.

The `AS HololockerStateV1` token at line 132 is the module name rather than the module's
inner type name. The `DIM … AS <type>` statement form itself is sanctioned; the deviation
is one of naming convention against the normative fixture spelling (LD-A3: "the locked
AdaBasic fixture is the normative spelling"), so I score it class 3, not class 2 — noting
that under the campaign's stand-in convention (module `XV1` exports type `X`) the token
`HololockerStateV1` names the module, not a type it exports, and LD-A3 says unresolved
names fail checking; no schema product resolves at this base, so neither spelling can be
mechanically adjudicated today.

## 3. Idiomaticity (quality) — ONE FINDING (F-1), plus two citation corrections (F-2)

**F-1 (class 3, blocking ACCEPT): `DIM LockState AS HololockerStateV1 = Ctx.Datum`
(artifact line 132) uses the `USES` module name as the DIM type token.**

Evidence:
- Locked fixture (normative spelling, LD-A3): `USES VestingDatumV1` (line 3) with
  `DIM ClaimDatum AS VestingDatum = Ctx.Datum` (line 7) — the AS token is the module's
  inner type, module-minus-`V1`.
- Census run this session over all 60 `.abas` artifacts in
  `examples/corpus-idiomatic/cardano-2026-08-29/`: exactly two spell the DIM type as the
  module name — CU-050 (this artifact) and CU-016 (an unreviewed W3 sibling; see F-2). The
  other 58, including every accepted pilot/W1/W2 artifact (CU-005, CU-017, CU-041, CU-048's
  W2-era siblings, …) and same-wave CU-048 (`USES NebulaTradeDatumV1` +
  `DIM TradeDatum AS NebulaTradeDatum`, CU-048 `.abas:70,79`), use the module-minus-`V1`
  token.
- Per the dispatch's consistency law this is a deviation from accepted precedent without a
  justification that holds (see F-2).

Correction for the revise lane (one token):
```
    DIM LockState AS HololockerState = Ctx.Datum
```
and adjust the header schema note (lines 115-120) to name the module's inner type
`HololockerState` (module `HololockerStateV1` standing in for the source's own `State`,
:18-24). Nothing else in the artifact changes.

**F-2 (class 3/recorded-justification accuracy): the LIMITATIONS entry justifying F-1's
spelling cites precedents that do not support it.**

- LIMITATIONS.md line 56: "USES HololockerStateV1 is a campaign datum-module stand-in …
  (fixture VestingDatumV1 pattern, CU-016/CU-048 precedent)". The fixture's pattern is the
  opposite of this artifact's spelling (type = module-minus-`V1`), and CU-048 does not use
  this spelling (verified above). Only CU-016 shares it.
- LIMITATIONS.md line 59 calls CU-016 "the accepted sibling CU-016 precedent". CU-016 is
  not accepted: its artifact header reads `reviewer: queued`
  (`CU-016-…-editable-nft.abas:12`) and its round-1 dossier was created 2026-09-28 in this
  same `reviews/w3-r1/` tree (in fact that review also returned REVISE for the identical
  one-token deviation, `reviews/w3-r1/CU-016-…-adabasic/REVIEW.md` header — cited as
  consistency context only; my finding and evidence are independent of it).

Correction for the revise lane: when applying F-1, rewrite LIMITATIONS line 56 to cite the
fixture's actual pattern, and drop "accepted" from the CU-016 references on lines 56/59
(or replace with "same-wave sibling, under review"). This is an inaccurate precedent
citation in the unit record, not an overstated fidelity claim about the artifact — hence
folded into the REVISE rather than scored as class-4.

Everything else is idiomatic: `CONTRACT FamilyHololocker` / `VALIDATOR Hololocker` /
`Ctx` / PascalCase local `LockState` match ABA-17 and the CU-017/CU-032 naming family
(`Family<Unit><Phrase>`, one role-name validator, `XState` datum local); lane id
`w3-cu-0050-adabasic` matches the uniform w1/w2/w3 lane practice (census this session);
header keys are the campaign's uniform lowercase form (all 60 artifacts); comments are
apostrophe-form rationale comments in the fixture's style (ABA-02/ABA-18).

## 4. Honesty (blocking) — PASS

Audited every testable claim in SOURCE.md, VERIFICATION.md and the LIMITATIONS adabasic
section against reality:

- Both sha256 pins verified by my own `shasum -a 256` (artifact and corpus source) — §5.
- "Purpose (header): spending" (SOURCE.md :32) matches artifact header line 8. ✓
- Every source line citation in the header (48 citations checked individually: :18-24,
  :28-40, :44-53, :59-64, :66-69, :75, :77-79, :85, :99-100 (via :107), :107, :110-158,
  :113-116, :119-131, :123-130, :134-157, :135-137, :139-150, :142, :144-151, :153-155,
  :160-187, :163-187, :164-166, :169-176, :178-179, :181-183, :183, :185, :189-196, :195,
  :203-247, :218-226, :230-231, :252-264, :266-325, :283-286, :288-311, :309-322,
  :313-322, :324, :327-358, :352-353, :355, :357, :364-416, :400-411, :420-435) resolves
  to the content the header says it does. No misstatement found.
- The inexpressibility claims match the style guide's ABA-20 table rows verbatim (variant
  discrimination, redeemer access beyond bare REDEEMER, iteration, no input/value/mint/
  credential access, no CONST spelling, upper-bound/interval unspelled, arithmetic
  unattested — no arithmetic instance exists in the fixture or the LD-A4 supplemental
  example).
- The net-relation sentence ("strictly stronger", LIMITATIONS :46, header :100-103) is
  true of the artifact's bytes: the single unconditional REJECT at :139 accepts nothing.
- VERIFICATION.md's adabasic entry reproduces exactly under my own run (§6). Not
  fabricated.
- No overstated fidelity, no missing limitation found for this artifact. F-2's inaccurate
  precedent citation is recorded above but is not a class-4 defect.

Non-blocking observation for the controller's per-unit reconciliation (NOT a finding
against this artifact): the LIMITATIONS **pascard** section (lines 38 and 41) claims the
pinned source "appears not to compile as-is" because spend's Receipt arm "reads `policy`
with no binding in spend's scope (:137,:142,:150)". That is incorrect: Aiken's
`expect ScriptCredential(policy) = payc` at hololocker.ak:137 *binds* `policy` by pattern,
exactly as `expect Spend(own_out_ref) = purpose` at :88 binds `own_out_ref`. The adabasic
records state the same check correctly (header :39-40), so this does not affect the
artifact under review; the pascard lane's disposition (arm dropped) does not depend on it.

## 5. License / provenance (blocking) — PASS

Artifact header lines 1-12 carry all required fields, all correct: unit-id
CU-050-projected-nft-whirlpool, corpus-row CC-0050, source-repo
PaimaStudios/projected-nft-whirlpool, source-commit
53f8840c25350cbe7509e02e935e801d31ff762e, source-path cardano/validators/hololocker.ak,
source-sha256 b0189eed… (verified), license MIT (matches the corpus row), base-commit
2c2700dcc…, date 2026-09-27, lane w3-cu-0050-adabasic, purpose spending.
`reviewer: queued` is correct — this artifact has been through no earlier review round.
No GPL/AGPL hygiene issue. Comment form is the fixture's apostrophe block (ABA-02).

## 6. Parse evidence (blocking) — PASS, reproduced

Command I ran (from `/Users/angerman/Projects/zw3rk/cabol`, the exact command the dispatch
names):

```
./_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.abas
```

Output (verbatim): 
```
examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.abas:123:1: [ABAS-E2101] TARGET requires a dotted target name
```
exit code **1** — identical to VERIFICATION.md's adabasic entry (exit 1, mechanical state
`parse-rejected-route-prelock`, same first diagnostic line). Artifact line 123 is
`TARGET PlutusV3`, the locked-surface spelling the pre-lock route rejects — evidence, not
a defect (A6).

Corroboration that the rejection is the route's pre-lock state, not the artifact's fault:
the locked fixture itself fails the same way this session —
`./_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
→ `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a
dotted target name`, exit 1.

Caveat recorded: the binary I ran is the working tree's `_build/install/default/bin/adabasic`
at HEAD `57449e0d3d` (built 2026-09-28 02:09), not a rebuild at the base commit `2c2700dcc`
(builds are forbidden for this review); its diagnostic matches the logged baseline-pin run
byte-for-byte, so the recorded evidence stands.

A6 determination: **confirmed** — every statement form used is authority-sanctioned (§2),
the failure is reproduced and logged (§6), and the sole non-conforming token (F-1) sits
after the route's first failure point, so the confirmation carries to the corrected bytes
(re-gate anyway). The artifact must NOT be weakened to `Cardano.PlutusV3` to satisfy the
route.

---

## Checks run this session

1. `shasum -a 256` on the artifact → `e78a453d…` (matches dispatch) and on the corpus
   source → `b0189eed…` (matches header/SOURCE.md/dispatch).
2. Full read of `hololocker.ak` (436 lines) and line-by-line check of all 48 header
   citations (§1, §4). Corpus code never executed.
3. Parse reproduction above (exact exit + diagnostic), plus the same run on the locked
   fixture as route-state corroboration.
4. Census over all 60 `.abas` artifacts: USES/DIM type-token convention, lane ids, dates
   (findings F-1/F-2 evidence).
5. Byte scan of the artifact: tabs / `*>` / `REM` / non-ASCII all zero; raw indent dump of
   lines 122-141.
6. Full reads: REVIEW-RUBRIC.md, sections/adabasic.md, locked fixture, CU-017 and CU-032
   (accepted reject-all precedents), CU-016 and CU-048 siblings, SOURCE.md,
   VERIFICATION.md, LIMITATIONS.md, and the CU-050 rows of
   `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (read-only).

## What I did NOT check

- The unit's other four language artifacts (cabol/pascard/karda/cardalog) — out of scope
  for this per-artifact review; their LIMITATIONS sections were read only where a claim
  was testable against the shared source (one non-blocking observation recorded in §4).
- No `dune build` / `make` (forbidden); the existing `_build/install/default/bin/adabasic`
  binary was used as-is at HEAD, with the HEAD-vs-base caveat recorded in §6.
- Name resolution of `HololockerStateV1` / `HololockerState` cannot be checked at this
  base (no schema products resolve; the route rejects at TARGET first) — judged by
  convention against the fixture and the 58-artifact census, not mechanically.
- SOURCE.md's "120/120 provenance_ok" census claim is not independently auditable from
  this dossier; only this unit's own hashes were verified.
- The W3 selection row (`waves/W3-selection.md`) was not read; the dispatch's row data was
  taken as given and its hash-relevant parts verified myself.
- No commit, no branch switch, no writes outside this dossier.

## Verdict

**REVISE** — apply F-1 (one-token DIM type correction at line 132 plus the matching header
schema-note wording) and F-2 (fix the two LIMITATIONS precedent citations). No class-1,
class-2, class-4, class-5 or class-6 findings. With those corrections applied and the
bytes re-gated, the artifact qualifies for `accepted-pending-route` under A6 (a6_confirmed
true). Per the ≤2-revise-rounds law, this goes to a fresh revise lane, not back to the
author lane.
