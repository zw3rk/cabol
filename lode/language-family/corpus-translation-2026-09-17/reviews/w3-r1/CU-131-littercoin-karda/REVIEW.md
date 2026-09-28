# Senior review (W3 round 1) — CU-131-littercoin × karda

**VERDICT: ACCEPT** — zero blocking findings in all six rubric classes; two
controller-side advisory observations (O-1 datum-module resolvability wording,
O-2 unverifiable wave-level provenance census claim), both wave-uniform and
already adjudicated as advisories in the accepted W2 sibling CU-210
(`reviews/w2-r1/CU-210-helios-escrow-karda/REVIEW.md`, read this session).
**a6_confirmed: true** — both limbs verified by me this session: (a) every
locked-surface form the artifact uses is sanctioned by the locked fixture /
Phase 8 authority / style guide (§2), and (b) the pre-lock route rejection is
reproduced by me byte-identical and is logged in `VERIFICATION.md` (§6). Route
disposition material: **accepted-pending-route** — the base-commit route speaks
the pre-lock surface and rejects even the locked fixture with the identical
diagnostic (reproduced by me, §6); `sections/karda.md:20-22` forbids weakening
the artifact to please the route, and none is needed.

- Review round: W3 round 1 (campaign plan T-21), first review of this cell
  (no earlier karda dossier for CU-131 exists; `reviews/w3-r1/` lists only the
  adabasic and cabol siblings for this unit — checked this session).
- Reviewer: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (CLAUDE.md "Fourth review-provider
  substitution"; DEF-E packet §2 fallback law). Not the author lane; no
  translator self-report consulted or reconstructed (bias control, plan §9;
  SOURCE.md/LIMITATIONS.md audited as untrusted controller-assembled
  companions, credited as proof for nothing).
- Ask date: 2026-09-27 (review window); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact reviewed:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.karda`,
  sha256 `fbeef15a3cb7dd5cd5283150d97c5bd8cc15b133210d7886c96224498b0f7835`
  (recomputed this session by `shasum -a 256`; matches the dispatch value).

## 0. Verdict in one paragraph

A clean, fully sanctioned locked-surface reject-all translation (KRD-17(b)
fail-closed rung) of the Littercoin treasury spending validator
(`src/lcValidator.hl`, Helios, `spending validator` at source :1). All three
redeemer arms (AddAda/Mint/Burn, LCV1–LCV23) need continuation-output
traversal, inline-datum decode, tx.minted inspection, Value/AssetClass/MPH
construction and redeemer-field binding — none of which exist on the locked
surface — so the policy body is the constant `0b` under
`PlutusV3.spendingValidator`, and every dropped leg, constant, helper and
redeemer field is recorded with source-line pins I verified one by one against
my own full read of the source. The net acceptance relation (strictly
stronger; rejects everything) is stated in both the artifact (:117-120) and
LIMITATIONS (:57) as KRD-17 requires, and it is analytically correct for a
constant-`0b` body under a combinator that requires a Just datum. Provenance
hashes verified by me; the parse gate reproduced byte-identical, with the same
signature the locked fixture itself produces on this pre-lock route. Zero
findings in all six rubric classes.

## 1. Fidelity (blocking) — PASS, zero findings

Source read **in full** (175 lines):
`…/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/littercoin/1e5a9a71d27d/src/lcValidator.hl`,
sha256 `85592aafe041018bd6dda5e75898a57fec6118672a883a528623df8ffbd5ab80`
(recomputed this session; matches the ask's expected value, the artifact
header :6, and SOURCE.md :9).

The artifact translates nothing into executable code and says so: the policy
body is the constant `0b` (artifact :152) under the KRD-17(b) fail-closed
rung, with every source obligation traced in the mapping comments (:14-139).
The rubric's fidelity test is whether every policy-bearing literal, branch,
operator and state transition is traceable in the artifact or recorded in
LIMITATIONS.md, with no silent simplification and no purpose swap. I checked
every traceable claim against the source line by line:

- Purpose: source :1 `spending validator`; the artifact states spending at
  the `spendingValidator` call site (:157-160) per LD-K3 (authority :893-902,
  spot-checked this session) and header :8 `purpose: spending`. Not swapped.
  The corpus row is multi-script ("Script purpose: Minting + spending",
  corpus `manifest/contracts.jsonl` CC-0131, read this session), but the
  campaign's W3 selection pins this unit's source of record to
  `lley154/littercoin :: src/lcValidator.hl` with the sibling minting
  policies recorded as variants
  (`waves/W3-selection.md:93` — "split names lcValidator.hl main;
  lcMint/merchToken/rewardsToken/threadToken policies as variants"); the
  artifact's scope and purpose match the pinned file exactly, and the four
  sibling-policy identities enter the record as the MPH constants below. ✓
- Datum struct: artifact :17-18, :122-131 — source `struct Datum` :3-10,
  fields `adaAmount`, `lcAmount` (both `Int`), names and order match;
  `get_ratio` (source :7-9, `self.adaAmount / self.lcAmount`) recorded at
  artifact :18-19 and as an inexpressible leg at :108-109 with the
  no-division-spelling reason, plus LIMITATIONS :63. ✓
- Redeemer enum: artifact :19-20 — source :12-19, `AddAda`, `Mint`,
  `Burn{pkhBA: ByteArray, tnBA: ByteArray}`; the two Burn fields recorded as
  per-spend redeemer choices no KRD-19(3) datum relocation can carry
  (artifact :85-88, LIMITATIONS :58) — correct: they vary per spend, not per
  instance. ✓
- Identity constants: artifact :21-27 — minAda `2000000` and `minAdaVal`
  (source :21-22); TT_MPH `#7cde2c528a…` under `"Thread Token Littercoin"`
  one unit (source :25-31); LC_MPH `#1a1df02adf…` named `"Littercoin"`
  (source :34-39); REWARDS_MPH `#8c74386d45…` named `"Donation Rewards
  Littercoin"` (source :42-47); MERCHANT_MPH `#10009086d6…` (source :50-51);
  OWNER_PKH `#b9abcf6867…` (source :54-55). Every prefix, token name and line
  pin verified against my full read. Unrepresented rather than fabricated —
  the sanctioned KRD-12/KRD-15(1) treatment (identity-literal spelling is an
  open decision, authority :190-192 spot-checked). The KRD-19(3) relocation
  refusal for OWNER_PKH is reasoned, not reflexive: the owner is one fixed
  protocol actor whose relocation would let output creators choose the key
  authorizing Mint/Burn (artifact :98-103) — a real trust-model change,
  correctly declined, mirroring the accepted CU-210 treasury disposition. ✓
- Continuation-output plumbing: artifact :27-30 — `vHash =
  ctx.get_current_validator_hash()`, `txOutputs =
  tx.outputs_locked_by(vHash)` (source :60-62), dispatch on
  `redeemer.switch` (source :64). ✓
- AddAda arm: artifact :35-43 — source :65-88. Every citation verified:
  shape gate `txOutputs.length == 1` (:66) and inline-datum switch (:67)
  with LCV5 at :86 and LCV4 at :83 (rejection order correctly distinguished);
  `addAdaDatumAmt = outDat.adaAmount - datum.adaAmount` (:70);
  `rewardsMintVal = Value::new(rewardsAssetClass, (addAdaDatumAmt/1000000))`
  (:72); LCV1 value-locked == thread token + `outDat.adaAmount` lovelace
  (:79 — the `adaVal` of :71 is folded into this statement, accurate);
  LCV2 `addAdaDatumAmt >= minAda` (:80); LCV3 `tx.minted == rewardsMintVal`
  (:81). ✓
- Mint arm: artifact :44-51 — source :89-116. Verified: shape gate (:90-93);
  `adaDatumAmt` (:94), `lcDatumAmt` (:96), `lcMintVal` (:97); LCV6
  `adaDatumAmt == 0` (:105); LCV7 value-locked (:106); LCV8 `tx.minted ==
  lcMintVal` (:107); LCV9 owner-signed (:108); LCV10 `0 < lcDatumAmt &&
  lcDatumAmt < outDat.adaAmount` (:109); LCV11 (:111), LCV12 (:114). ✓
- Burn arm: artifact :52-67 — source :117-160. Verified: shape gate
  (:118-121); `adaDatumAmt = datum.adaAmount - outDat.adaAmount` (:122 —
  direction reversal against AddAda/Mint explicitly called out, correct);
  `lcDatumAmt` (:124); `lcBurnVal` negation (:125); `ratio =
  datum.get_ratio()` (:126); `adaWithdraw = lcDatumAmt * ratio` (:127);
  `merchPkh = PubKeyHash::new(red.pkhBA)` (:129); `merchOutTxs =
  tx.outputs_sent_to(merchPkh)` (:130); `merchVal` = one token of
  `(merchMph, red.tnBA)` (:131-135); LCV13 `outDat.adaAmount >= minAda`
  (:145); LCV14 `adaWithdraw >= minAda` (:146); LCV15 `adaDatumAmt ==
  adaWithdraw` (:147); LCV16 `tx.minted == lcBurnVal` (:148); LCV17
  `merchOutTxs.length >= 2` (:149); LCV18 first merchant output ==
  `minAdaVal + merchVal` (:150); LCV19 second == `adaWithdrawVal` (:151);
  LCV20 value-locked (:152); LCV21 owner-signed (:153); LCV22 (:155), LCV23
  (:158). ✓
- Leg census complete: the artifact's inexpressible-legs section (:89-95)
  partitions all 23 LCV legs — output/value traversal (LCV1/7/18/19/20),
  tx.minted (LCV3/8/16), outDat reads (LCV2/6/10/13/14/15),
  outputs_sent_to (LCV17), shape/inline gates (LCV4/5/11/12/22/23) — plus
  LCV9/LCV21 treated separately with the shape-expressible-but-unsound
  analysis (:110-115). 5+3+6+1+6+2 = 23. No leg is unaccounted for. ✓
- Trailing off-chain constants: artifact :133-135 — LC_DATUM,
  VAL_ADD_ADA_REDEEMER, VAL_MINT_REDEEMER, VAL_BURN_REDEEMER (source
  :167-174), correctly characterized as instantiation/test data with no
  on-chain policy role (LIMITATIONS :68); nothing in `main` references them
  (my full read confirms they appear only after :162). ✓
- Posture soundness: every source accept path is guarded by at least one
  inexpressible leg, and the sole shape-expressible residue (owner
  membership per KRD-10) is unsound redeemer-blind — a lone owner-signature
  guard would admit owner-signed AddAda/Burn transactions whose value, mint
  and datum legs fail (artifact :110-115). Fail-closed is the correct
  KRD-17(b) rung; the net acceptance relation is stated in both records
  (artifact :117-120, LIMITATIONS :57) and is true of a constant-`0b` body.

No silent simplification found; nothing policy-bearing is missing from the
combined record (artifact comments + LIMITATIONS.md karda section :55-71).

## 2. Surface legality (blocking) — PASS, zero findings

The artifact's entire code region (:141-163) uses only fixture-sanctioned
locked forms, verified against `test/family/locked_fc01/family_vesting_claim.karda`
(sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`,
recomputed this session, matches the style-guide pin at
`sections/karda.md:5-6`) and the Phase 8 authority
(`PHASE8-DESIGN-ACTIONS.html`, sha256 `454ed2ab4878…f9bf4` recomputed,
matches `sections/karda.md:8-9`; key lines spot-checked by me):

- `/` slash comments throughout, every comment slash at line start (KRD-02;
  fixture :1, :9, :15). No percent comments. ✓
- ``imports:`PlutusV3`LittercoinDatumV1;`` (:141) — fixture :2 shape
  (KRD-03(1)). The contract-named datum module is the universal campaign
  convention: my repo-wide survey of all corpus `.karda` artifacts counts
  ~80 distinct ``imports:`PlutusV3`<Name>DatumV1;`` spellings (e.g. accepted
  CU-210 :128 `HeliosEscrowDatumV1`, CU-012 :99 area `CampaignDatum`,
  CU-144 `MultiSigDatumV1`), so no deviation-from-precedent issue. ✓
- ``littercoinLogic:{[tx;datum] … 0b };`` (:147-153) — fixture :3-7 lambda
  shape; the constant-`0b` body is the KRD-17(b) reject-all posture,
  explicitly permitted (`sections/karda.md:300-303`) with accepted
  precedents (CU-210 karda :134-139 ACCEPT; CU-040 karda constant-`0b`,
  ACCEPT at `reviews/w1-r1/CU-040-…-karda/REVIEW.md` per the CU-210 review,
  which I read; CU-144 karda ACCEPT, verdict line read this session). ✓
- ``compiledValidator:PlutusV3.spendingValidator[LittercoinDatumV1.LittercoinDatum; littercoinLogic];``
  (:157-160) — fixture :10-13 shape; purpose stated at the call site (LD-K3,
  authority :893-902 spot-checked). ✓
- ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` (:163)
  — fixture :16 exactly (KRD-05). ✓
- Datum module imported, not declared inline (KRD-14; authority :947-953
  constrType form). The module record (tag 0, `adaAmount`/`lcAmount` in
  source order, bare-integer spellings) is controller-owned campaign
  material; module resolution is unobservable at this base commit because
  the route rejects even the locked fixture (reproduced by me, §6), and the
  unattested-integer-spelling ownership follows the adjudicated
  CU-019/CU-144/CU-012 FactoryDatumV1 convention — confirmed real by my
  direct read of CU-012 `.karda:99-108` (identical wording and disposition)
  and identical in kind to accepted CU-210 :112-126. ✓
- No pre-lock leakage: no `plutus: v3` preamble, no `ctx: ScriptContext`,
  no `on Tag:` dispatch, no dot paths, no nested-symbol misreads, no
  `cast`/`constrTag`/`unwrapJust` in artifact code, no vector handed to
  `require`, no imperative branching, no KRD-13 dossier/retired forms, no
  fabricated identity literal (KRD-12). Single layer (KRD-01), cited in the
  header (:15 "translated onto the locked Karda surface (KRD-01)"). ✓
- W3-specific minting-route check: the artifact contains no FC04 minting
  forms (no `Context.Tx.MintsExactlyOne`, no `Context.Tx.AuthoritySpent`,
  no canonical minting shell) and no v3 pragma — it is a spending validator
  on the locked surface, so the known v3-pragma-plus-mint-forms grammar
  failure mode cannot arise. ✓

Route behavior was judged as evidence, not as the legality test, per the
ask: the nonzero exit is the expected pre-lock route response to the locked
surface (§6).

## 3. Idiomaticity (quality) — PASS, zero findings

Reads like the locked fixture and the accepted fail-closed siblings:
lowerCamelCase bindings (`littercoinLogic`, `compiledValidator` — KRD-11),
the four-part locked skeleton (KRD-03), the fidelity record carried as dense
slash-comment mapping with source line pins and LCV trace labels — the
established fail-closed idiom of CU-040/CU-138/CU-210, with which this
artifact is structurally co-canonical (same comment architecture, same
`0b`-body placement, same combinator and export spelling). KRD-09/KRD-10
idioms are named only to explain why they are *not* spelled (:110-112) —
the correct move when spelling them would be unsound. The require-messages
remark (:137-139) is accurate (KRD-07). Lane token `w3-cu-0131-karda`
matches the wave convention I confirmed across the W3 karda artifacts
(`w3-cu-0020/0035/0051/0124-karda`, grepped this session). No
non-idiomatic-but-legal constructs; no class-3 findings.

## 4. Honesty (blocking) — PASS, zero findings

Every companion claim I could test held; none were credited as proof:

- SOURCE.md (:1-45): row id CC-0131 ✓ (corpus `manifest/contracts.jsonl`
  CC-0131 "Littercoin", "Canonical use case: Token / reward system", Primary
  URL github.com/lley154/littercoin — read this session); repo/pin/path ✓
  (pinned tree `repositories/lley154/littercoin/1e5a9a71d27d/` exists with
  `src/lcValidator.hl`); source sha256 ✓ (recomputed); license Apache-2.0 ✓
  (pinned repo `LICENSE` read: "Apache License, Version 2.0" — header
  verbatim); base commit ✓; karda section artifact path and "Purpose
  (header): spending" ✓ (:37-38). Wave W3 ✓ (`waves/W3-selection.md:93`
  row 18). The "120/120 provenance_ok" controller census claim is not
  independently checkable by me (no `coverage.jsonl`/`units.jsonl` exists in
  the campaign tree — `find` over `lode/` returned none); the one cell I
  could test verified. Advisory O-2, not blocking.
- LIMITATIONS.md karda section (:55-71): each entry verified against the
  source and the style guide — redeemer-blindness KRD-15(4) (:57) ✓; Burn
  redeemer fields (:58) ✓; all-23-legs enumeration with the correct KRD-15
  reason set (:59) ✓; continuation-output shape gate (:60) ✓;
  identity-constant treatment with relocation refusal (:61-62) ✓;
  get_ratio and /1000000 (:63) ✓; LCV9/LCV21 shape-expressible-but-omitted
  analysis (:64) ✓; minAda unrepresented with consumer reason (:65) ✓;
  trace labels (:66) ✓; unattested integer field spellings (:67) ✓; trailing
  initializers (:68) ✓; route-not-run-by-lane + A6 (:69) ✓ (consistent with
  the controller-owned VERIFICATION.md gate, which I reproduced); net
  acceptance relation (:57) ✓ and analytically true. Lane uncertainties
  (:71) are honest hedges — including the explicit "Uncertain whether the
  installed module set already carries LittercoinDatumV1" — and
  non-load-bearing. Advisory O-1 below notes the artifact-side wording.
- VERIFICATION.md karda section (:30-35): command, exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic — reproduced byte-identical by
  me (§6). Not fake data.
- Artifact self-description: it claims zero expressed legs and a reject-all
  body; the code region contains exactly that (:147-153). No overstated
  fidelity anywhere — including the subtle claims I probed: the Burn
  adaDatumAmt direction reversal (:53-54 vs source :122), the
  division-by-1000000 placement (:37-39 vs source :72), and the
  LCV17 "at least two" phrasing (:63-64 vs source :149 `>= 2`).

## 5. License/provenance (blocking) — PASS, zero findings

Header block complete and correct (artifact :1-12): unit-id CU-131-littercoin
✓, corpus-row CC-0131 ✓, source-repo lley154/littercoin ✓, source-commit
1e5a9a71d27d493292766601f76a2118124a4fac ✓, source-path src/lcValidator.hl ✓,
source-sha256 85592aa… ✓ (recomputed), license Apache-2.0 ✓ (pinned LICENSE
read), purpose spending ✓, base-commit 2c2700dc… ✓, date 2026-09-27 ✓, lane
`w3-cu-0131-karda` ✓ (wave convention confirmed), reviewer `queued` —
correct: this is the first review round for this cell, so per the ask the
queued-plus-reviewer-id form is not yet applicable. Apache-2.0 is
permissive; no GPL/AGPL hygiene issue (A8).

## 6. Parse evidence (blocking) — PASS, zero findings; gate reproduced

Command run by me, exactly as the ask names it, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.karda
```

Output: `karda syntax line 1, column 1-line 1, column 1: unexpected character`
— exit 1. This matches VERIFICATION.md's karda diagnostic byte-identical.
Baseline comparison, also run by me:

```
_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
```

Output: the identical `karda syntax line 1, column 1-line 1, column 1:
unexpected character` — exit 1. The route speaks the pre-lock surface and
rejects the locked fixture itself (style guide `sections/karda.md:241-252`,
verification note, read this session), so the artifact's rejection at line 1
(`/` comment) is the expected locked-surface response, not a defect of the
artifact. `_build/install/default/bin/karda` is a live symlink to
`../../../default/src/karda/karda_main.exe` (checked; no stale/missing
executable finding). No `dune build`/`make` was run (ask law).

**A6 determination — `a6_confirmed: true`:** (a) every locked-surface form
the artifact uses is authority-sanctioned (§2); (b) the parse failure is
reproduced by me and logged in VERIFICATION.md (this section). Per rubric §5
the artifact qualifies for `accepted-pending-route`.

## 7. Advisory observations (non-blocking, wave-uniform)

- **O-1** — artifact :122-124 says the datum module is "resolved from the
  installed module set like the fixture's VestingDatumV1". No
  `LittercoinDatumV1` exists in any module registry I can find (grep over
  `src/` and `test/` returned nothing; even `VestingDatumV1` exists only in
  the fixture, the docs, and the Phase 8 action ledger's public
  implementation contract). The wording is inherited verbatim from the
  accepted CU-210 (:112-114) and CU-012 artifacts, resolution is unobservable
  on this pre-lock route, and LIMITATIONS :71 honestly hedges it — so this
  is the adjudicated wave convention, not a per-artifact overstatement. It
  becomes controller-owned work at the integration gate (installing the
  campaign datum modules), where the wording should be reconciled with
  reality.
- **O-2** — SOURCE.md :14-15 records a controller-side "120/120
  provenance_ok" census I cannot verify (no wave ledger files exist in the
  campaign tree as of this review). The one cell in scope here verified
  independently. No action for this artifact.

## 8. Checks run this session

1. `shasum -a 256` on the artifact — `fbeef15a…f7835`, matches dispatch.
2. `shasum -a 256` on the pinned source — `85592aa…ab80`, matches ask,
   artifact header, SOURCE.md.
3. Full read of `src/lcValidator.hl` (175 lines) + line-by-line citation
   verification (§1).
4. Full read of the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. `shasum -a 256` on the locked fixture — matches style-guide pin
   `ad279f33…b6153`.
6. `shasum -a 256` on `PHASE8-DESIGN-ACTIONS.html` — `454ed2ab…f9bf4`,
   matches style-guide pin; spot-checks at authority lines 190-192, 893-902,
   936-940, 1267-1269.
7. `_build/install/default/bin/karda check <artifact>` — exit 1, diagnostic
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`
   (byte-identical to VERIFICATION.md).
8. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   — exit 1, identical diagnostic (baseline).
9. Corpus manifest row read (`manifest/contracts.jsonl` CC-0131); pinned-repo
   LICENSE read (Apache-2.0 header); pinned tree listing.
10. Campaign reads: `waves/W3-selection.md` (CU-131 scope pin), rubric,
    `sections/karda.md`, accepted reviews `w2-r1/CU-210-helios-escrow-karda`
    (in full), `w1-r1/CU-144-…-multisig-karda` (verdict), sibling
    `w3-r1/CU-131-littercoin-adabasic` (header); CU-012 `.karda` convention
    spot-check; repo-wide `imports:` survey over all corpus `.karda`
    artifacts; W3 lane-token survey.
11. `ls -la _build/install/default/bin/karda` — live symlink, functional.

## 9. What I did NOT check

- The other four language artifacts of this unit (`.cabol`, `.pascard`,
  `.abas`, `.clog`) — out of scope for this karda-cell review; their
  LIMITATIONS entries were read only where they bore on shared facts.
- The controller's "120/120 provenance_ok" wave census and any
  `campaign.lock.json`/`catalogue-map.jsonl`/`units.jsonl`/`coverage.jsonl`
  state — no such files exist in the campaign tree I can read (O-2).
- Helios compiler semantics by execution (struct→Constr 0 encoding, Int
  division truncation, `.trace` print-only semantics) — corpus code was
  never executed (ask law); these are record-only claims in comments and
  LIMITATIONS with no load-bearing artifact behavior (the body is constant
  `0b`), carried as cited findings from the campaign's earlier adjudicated
  reviews.
- Route acceptance of the locked surface at any commit other than the base
  pin (integration-gate re-verification is controller-owned by design).
- No `dune build`, no `make`, no writes outside this dossier
  (`REVIEW.md`, `SHA256SUMS` only); git used read-only; the artifact and
  all companions left untouched.
