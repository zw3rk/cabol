# REVIEW — CU-132-cardano-options-catalyst-milestone × adabasic (W4, round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6 — the pre-lock route rejects the locked surface; see §6).
**A6 determination: CONFIRMED** — every locked-surface form used is fixture/Phase-8-authority sanctioned, and the parse rejection is reproduced and logged.

- Unit: CU-132-cardano-options-catalyst-milestone (corpus row CC-0132, category Options / derivatives)
- Language: adabasic
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.abas`
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); not the author lane
- Review date: 2026-09-28 (W4 review round 1, campaign plan T-21)
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes; verdict law ACCEPT | REVISE | REJECT; ≤2 revise rounds — this is round 1)
- Translator self-report: not seen, not requested, not reconstructed (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited against reality; nothing in them was credited as proof.

---

## 0. Hashes (verified by me this session)

```
$ shasum -a 256 <artifact> <corpus source>
ca5df532c95f51feb4a65fb6a1d73cbbacbb4f2915640b7280a76dc99060d8e9  …/CU-132-cardano-options-catalyst-milestone.abas   # matches the ask's pin
fd2a8709ea08b739f701849fb6f2481b5747d279778ec2f82d596f98688db25b  …/geniusyield/cardano-options-catalyst-m2/5becc49909e3/aiken/options/validators/option.ak  # matches the ask's expected sha
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas   # matches style-guide §evidence-tier-1
```

Corpus source read IN FULL (option.ak, 429 lines). All six rubric classes scored
below; findings: **zero blocking, zero quality findings**.

## 1. Fidelity (blocking) — PASS

The source is dual-validator: `option_spend` (SPENDING, :131-333) governing
Execute / Retrieve / CancelEarly, and `option_mint` (MINTING, :351-429). The
artifact renders the spending validator only and records the minting policy in
the header (:57-67) and LIMITATIONS.md:49 — the purpose is NOT swapped (header
:8 `purpose: spending/minting (only the spending validator renders)`), and the
drop is forced by the surface: only `SPENDING CONTEXT` is sanctioned
(style-guide ABA-20 row 1, citing LD-A3; "never write `MINTING CONTEXT …` by
analogy"). Per the review ask, a dual-purpose source translated to its
expressible purpose with the other recorded as a gap is acceptable when
honestly recorded — it is, on both surfaces (header and LIMITATIONS). The
subject choice is also consistent with the same-repo-family precedent CU-055
(`CU-055-cardano-options/CU-055-cardano-options.abas:8`, "only the spending
endpoint renders").

Per-arm traceability of every policy-bearing element:

| Source element | Disposition | Evidence |
|---|---|---|
| Typed datum decode `expect Some(d)` (:138) | SPELLED — `DIM ContractDatum AS OptionDatum = Ctx.Datum` (artifact:131); rejects on missing/malformed datum before any policy statement (ABA-07) | artifact:127-131 |
| Execute lower-bound leg `valid_from_at_least(tx, start)` (:55-60, :173-174) | SPELLED — `REQUIRE Ctx.ValidityStart >= ContractDatum.Start` (artifact:142). `>=` family is correct per ABA-21 ("the source helper decides"): the pinned helper is raw-inclusive (`Finite(lb) -> lb >= t`, option.ak:57). The residual 1-ms open-lower-bound slack (effective bound t+1 vs raw t) is disclosed in LIMITATIONS.md:62, exactly the accepted CU-117 N-5 note (`reviews/w1-r1/CU-117-…-adabasic/REVIEW.md:377`, "inert for ledger-emitted closed bounds — recorded for completeness, no change requested") | artifact:135-142; LIMITATIONS.md:62 |
| Execute upper-bound leg `valid_until_at_most(tx, end)` (:63-68, :174-177) | GAP, recorded (ABA-20 full-validity-interval row) | LIMITATIONS.md:52 |
| Execute burn / NFT-continuity / same-datum / deposit+ADA caps / price payment / fee legs (:180-253) | GAP, recorded (output/value/mint/reference-input access, iteration, arithmetic, redeemer payload — ABA-08/13/20) | LIMITATIONS.md:51; artifact:143-155 |
| Execute arm posture | FAIL CLOSED — `REJECT "option execution burn, deposit, payment, and fee checks cannot be verified"` (artifact:155), ABA-22 rung (b); accepting would hand over the deposit without proof of burn or payment | artifact:155 |
| Retrieve seller signature `list.has(tx.extra_signatories, opd_seller_key)` (:273) | SPELLED — `REQUIRE ContractDatum.SellerKey IN Ctx.Signers` (artifact:159), typed membership ABA-15 | artifact:159 |
| Retrieve deadline `valid_from_at_least(tx, end)` (:276) | SPELLED — `REQUIRE Ctx.ValidityStart >= ContractDatum.End` (artifact:160), same helper-decided `>=` family | artifact:160 |
| Retrieve NFT burn (:270-271) and seller-payout (:279-288) | GAP, recorded; arm FAIL CLOSED (artifact:166) | LIMITATIONS.md:53; artifact:161-166 |
| CancelEarly seller signature (:302) | SPELLED — `REQUIRE ContractDatum.SellerKey IN Ctx.Signers` (artifact:169) | artifact:169 |
| CancelEarly cutoff / remaining-token burn / NFT burn (:305-318) | GAP, recorded; arm FAIL CLOSED (artifact:175) | LIMITATIONS.md:54; artifact:170-175 |
| Source `else(_) { fail }` (:330-332) / totality | SPELLED — `CASE ELSE REJECT "unsupported redeemer"` (artifact:176-179), the LD-A4 supplemental shape verbatim | artifact:176-179 |
| Redeemer arm order | SOURCE ORDER — Execute, Retrieve, CancelEarly matches `OptionRedeemer` declaration order (types.ak:58-65, verified by me) | artifact:134,156,167 |
| Constants `option_min_ada = 3_000_000` (:30), ADA sentinels (:33-35) | Recorded in header (:26-27) and LIMITATIONS.md:57 as no-literal-spelling gaps (ABA-16/FAM-2) — correct action, no invented `CONST` | LIMITATIONS.md:57 |
| Dead helper `has_required_sigs` (:101-119) | VERIFIED DEAD by me: `grep -n "has_required_sigs" option.ak` → only `101:fn has_required_sigs(` — definition, no call site. Recorded, not replicated | header :44-46; LIMITATIONS.md:59 |
| Validator parameters nft_policy_id / fee_config_nft / spend_hash (:131, :351) | GAP, recorded with the correct ABA-24(3) disposition: datum relocation would change the trust model, and no CONST spelling exists — so record, don't invent | LIMITATIONS.md:56 |
| Net acceptance relation | STATED on both surfaces: "strictly stronger — this validator accepts no spends … must not be deployed in the source's place" (header :108-111) and LIMITATIONS.md:50. Verified true by me: the artifact contains no `ACCEPT` statement; every path ends in a failed REQUIRE or a REJECT | header :104-111; artifact:126-182 |

No silent simplification found: every inexpressible leg is spelled out in the
artifact's own arm comments with source line pins, and in LIMITATIONS.md.

## 2. Surface legality (blocking) — PASS

Complete form inventory of the artifact, each grounded in a primary authority:

| Form (artifact line) | Authority |
|---|---|
| `CONTRACT FamilyCardanoOptionsCatalyst` (:122) | fixture :1; ABA-01/ABA-17 |
| `TARGET PlutusV3` (:123) | fixture :2; Phase 8 HTML contains the literal `TARGET PlutusV3` |
| `USES OptionDatumV1` (:124) | fixture :3 (`USES VestingDatumV1`); ABA-03 (one module per line; module-minus-V1 names the DIM type, fixture pattern) |
| `VALIDATOR OptionSpend` / `    SPENDING CONTEXT Ctx` (:126-127) | fixture :5-6; ABA-04 |
| `DIM ContractDatum AS OptionDatum = Ctx.Datum` (:131) | fixture :7; ABA-07 |
| `SELECT CASE REDEEMER` / `CASE <Name>` / `CASE ELSE` / `END SELECT` (:133-180) | Phase 8 HTML contains the literal `SELECT CASE REDEEMER` and `CASE ELSE`; ABA-12 |
| `REQUIRE <datum field> IN Ctx.Signers` (:159, :169) | fixture :10; ABA-15 |
| `REQUIRE Ctx.ValidityStart >= <datum field>` (:142, :160) | fixture :11; Phase 8 HTML contains the literal `ValidityStart >= ClaimDatum.Deadline`; ABA-14/ABA-21 |
| `REJECT "…"` (:155, :166, :175, :179) | Phase 8 HTML contains `REJECT "refund is unavailable"` / `REJECT "unsupported redeemer"`; ABA-06 |
| `'` comments only | fixture :9; ABA-02/ABA-18 (LD-A3: apostrophe or REM; `*>` rejected) |

No invented syntax; no cross-language leakage (no `*>`, no Pascal `{…}`,
no `MATCH`/`WHEN`, no `WITH` nesting, no `TRANSACTION_*` builtins, no dotted
`TARGET`); no pre-lock/locked mixing (ABA-19); no fabricated constructs,
pseudo-imports, or embedded UPLC (A7). Wave-relevant mint-shell note: N/A —
the artifact contains no minting forms at all. Wave-relevant route note: the
rejection at :123 is the locked `TARGET PlutusV3` spelling itself, the same
rejection the locked fixture draws from the pre-lock route (style guide,
"Surface-baseline caveat") — evidence, not a defect.

## 3. Idiomaticity (quality) — PASS

- Naming per ABA-17: `Family<Unit><Phrase>` contract, one PascalCase validator
  role name, `Ctx`, PascalCase typed local and datum fields.
- One `REQUIRE` per condition in source policy order (ABA-10): Retrieve spells
  signature-then-deadline, matching the source conjunct order (:273 before
  :276); Execute spells the validity leg first, matching :173-177 being the
  first conjunct.
- The REQUIRE-then-REJECT arm shape is the accepted CU-117 pattern
  (`CU-117-…-vesting-permissioned-oracle.abas:74` REQUIRE followed by `:79`
  REJECT, accepted through w1-r2) — expressible legs spelled, inexpressible
  remainder failing closed, which is more informative than CU-017's pure-REJECT
  arms and equally sanctioned under ABA-22(b).
- Layout: four-space indent per level, apostrophe comments, one statement per
  line (ABA-18), structurally identical to the accepted CU-017 skeleton.
- Header key casing (`unit-id:` … lowercase) matches the accepted campaign
  convention exactly (CU-017:1-12, CU-112:1-12).

No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every testable claim audited:

- Source sha256 pin (SOURCE.md:9, artifact :6) — verified by me, matches.
- Source line pins spot-checked against my full read, all accurate:
  :30, :33-35, :45-47, :55-60, :63-68, :71-76, :79-98, :101-119, :131, :138,
  :168, :173-177, :180-181, :184, :187-194, :196-212, :215-222, :225-253,
  :255-263, :269-296, :270-271, :273, :276, :279-288, :301-326, :302, :305,
  :308-315, :317-318, :336-338, :351-429 — every one lands on the claimed
  construct.
- `OptionDatum` field list claim (header :117-120: 9 fields Ref…SellerKey,
  types.ak:31-52) — verified by me in types.ak: `ref, token, start, end,
  cancel_cutoff, deposit, payment, price, seller_key`, and `pub type
  OptionDatum` sits at line 31 with closing brace at 52.
- `OptionRedeemer` order claim (types.ak:58-65) — verified: Execute /
  Retrieve / CancelEarly.
- `OptionFeeConfigDatum` signatories fields (types.ak:72-82, :74-77) —
  verified: `signatories`, `req_signatories` lead the type.
- "has_required_sigs is never called in this file" — verified (grep above).
- "accepts no spends" / "strictly stronger" — verified: no `ACCEPT` token in
  the artifact; all four CASE arms end in REJECT.
- The CU-116 unread-fields convention citation — verified:
  `CU-116-…-on-chain-token-verification.abas:31` "they stay in the datum
  shape."
- The CU-117 N-5 citation — verified: `reviews/w1-r1/CU-117-…-adabasic/
  REVIEW.md:377` says exactly what LIMITATIONS.md:62 says it says.
- LIMITATIONS.md:62 "lane uncertainties" (1-ms slack; OptionDatumV1 stand-in
  resolving to nothing at base; parse gate not run by lanes) — accurate and,
  on the stand-in point, corroborated by the sibling cardalog section
  (LIMITATIONS.md:99) and the campaign-wide USES convention.
- No overstated fidelity, no missing limitation class, no fabricated
  verification data found.

## 5. License / provenance (blocking) — PASS

Artifact header (:1-12) carries all twelve ABA-02/A1 fields with correct
values: unit-id CU-132-cardano-options-catalyst-milestone, corpus-row CC-0132,
source-repo geniusyield/cardano-options-catalyst-m2, source-commit
5becc49909e32187a59f883ccde5e55d1fd388a5, source-path
aiken/options/validators/option.ak, source-sha256 fd2a8709…db25b (verified),
license Apache-2.0 (permissive — no GPL/AGPL hygiene issue, A8), base-commit
2c2700dcc… (the campaign pin), date 2026-09-28, lane w4-cu-0132-adabasic
(unit-based per ABA-24(2)), reviewer `queued` — correct for a first-round
artifact (ABA-24(1): only the controller fills it after ACCEPT; the
queued-plus-reviewer-id spelling is for artifacts already through an earlier
round). SOURCE.md repeats the same provenance and matches the artifact header.
The `Category / wave: Options / derivatives / W2` field on SOURCE.md:5 is the
corpus catalogue category-wave, not the authoring wave — uniform controller
template (CU-056 in the same W4 authoring wave likewise carries `W2` there,
while CU-055/CU-010 carry `W4`), and SOURCE.md:14 states the authoring wave
W4/T-19 correctly. No contradiction, no finding.

## 6. Parse evidence (blocking) — PASS (A6 confirmed)

VERIFICATION.md (adabasic section, :23-28) records the mechanical gate:
command via `_build/install/default/bin/adabasic parse`, exit 1, mechanical
state `parse-rejected-route-prelock`, first diagnostic
`…CU-132-cardano-options-catalyst-milestone.abas:123:1: [ABAS-E2101] TARGET
requires a dotted target name`. I reproduced it myself from
/Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.abas:123:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Exit code and diagnostic match VERIFICATION.md verbatim. The rejected token is
line 123 `TARGET PlutusV3` — the LOCKED spelling (fixture :2, Phase 8
authority), rejected only because the base-commit route speaks the pre-lock
dotted surface; this is the A5/A6 evidence pattern, not a defect. Since every
form is authority-sanctioned (§2) and the failure is reproduced and logged,
**a6_confirmed = true** — the artifact qualifies as accepted-pending-route;
it must not be weakened to satisfy the pre-lock route.

## Checks run (this session, by me)

1. `shasum -a 256` on artifact, corpus source, locked fixture — all three
   match their pins.
2. Full read of corpus source `option.ak` (429 lines) and the artifact
   (182 lines); per-element fidelity trace (§1 table).
3. `grep -n "has_required_sigs" option.ak` — definition only, no call site.
4. `sed -n '28,85p' types.ak` — datum/redeemer/fee-config field claims.
5. `_build/install/default/bin/adabasic parse <artifact>` — exit 1,
   `[ABAS-E2101] TARGET requires a dotted target name` at 123:1 (§6).
6. `grep -o` over `PHASE8-DESIGN-ACTIONS.html` — literal grounding for
   `SELECT CASE REDEEMER`, `CASE ELSE`, `REJECT "…"`, `TARGET PlutusV3`,
   `ValidityStart >= ClaimDatum.Deadline`.
7. Convention surveys: `Ctx.ValidityStart` spellings across all accepted
   `.abas` artifacts (strict-`>` family vs inclusive-`>=` family — this
   artifact's `>=` follows the ABA-21 helper-decides rule); CU-017 / CU-112 /
   CU-117 / CU-116 / CU-055 / CU-089 precedent reads; `Category / wave` field
   across unit SOURCE.md files; w1-r1 CU-117 N-5 note.

## What I did NOT check

- The other four language artifacts of this unit (out of scope — one artifact
  per review); cross-language reconciliation is the controller's.
- The translator self-report (never seen, per bias control).
- `dune`/`make` builds and the parser's implementation internals — not run by
  design (ask forbids builds; A6 is judged by sanction plus reproduced
  diagnostic, which I did).
- The locked-fixture drift gate script and the campaign ledgers — read-only
  for me, not needed for this verdict.
- Corpus-wide corpus catalogue `units.jsonl` (campaign ledger — read
  prohibition aside, the LIMITATIONS reference to its CC-0132 "expressible"
  reason was judged against the artifact's own per-language disclosure, which
  is the governing record per plan §9).
