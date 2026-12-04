# Senior review — CU-051-encoins-core-aiken × karda (W3 round 1)

- **Verdict: ACCEPT** (recordable accepted-pending-route: a6_confirmed = true and the route rejects)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fallback law: CLAUDE.md, packet §2).
- **Date:** 2026-09-27 (review session). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.karda`
  (121 lines, all q slash comments; sha256 `693d792b061410a9660171880febe15773ce332d035120c5c55bd57ba5292bbe` — re-verified this session).
- **Source of record:** `repositories/encryptedcoins/encoins-core-aiken/76f05275cf4b/validators/encoins.ak`
  (corpus root, read IN FULL this session; sha256 re-verified `a342c040c6fe86a55ee0c8a48325233e420eb8a2bff7e4908868b88ac12e7feb` — matches ask and header).

## What this artifact is

A comments-only, no-entry artifact: the whole 166-line dual-validator source
(mint policy `encoinsPolicyCheck` :65-166, spend gate `ledgerValidatorCheck`
:172-184) is declared inexpressible on the locked Karda surface and kept as
contract-not-code header prose; no policy lambda, no combinator, no
`exportValidator` registration. This is the KRD-17 no-export posture, whose
DO precedent the style guide itself names as CU-084/CU-201 karda — both
verified this session (CU-201 is comments-only with the identical shape;
CU-084 keeps its one expressible lambda but withholds the registration).

## Per-class scoring

### 1. Fidelity (blocking) — PASS

Every policy-bearing element of the source is traceable in the artifact header,
with line citations I checked one-by-one against the full source read:

- Header cond0 (`:84-85`), cond1 (`:40-43,88`), cond2 (`:91-100` + `value_extra.ak:11-13`),
  cond3 wallet mode (`:102-127` incl. the 4000000 floor at `:16` and `v*1000000` at `:77`),
  cond4 ledger mode (`:129-130` + deposits fold `:79-80`), cond5 (`:45-63,132`, first output
  `<=2` assets and `>=1000000000` at `:18`, rest exactly 2 assets and exactly 4000000),
  cond6 (`:134-151`, take = val + abs fees + ledger-mode deposits, `lovelace_of >= 0` or a
  change-address output covering the negated take), cond7 (`:153-161`, abs quantity == 1),
  conjunction at `:164` — "all seven conditions" counts the seven top-level conjuncts with
  cond3/cond4 as the two modes of one alternation, which matches `cond0 && cond1 && cond2 && (cond3||cond4) && cond5 && cond6 && cond7`.
- Spend endpoint: datum and redeemer both Void (`:173-175`), parameter record `policyId`
  (`:168-170`), whole body `has_key(info.redeemers, Mint(policyId))` (`:178-182`), and the
  InlineDatum(Void) tie-in to the mint endpoint's output filter (`:117-124,120`).
- `value_extra.ak` read this session: `isNonnegativeValue` at `:11-13` is
  `all(flatten(val), n >= 0)` — the artifact's "entrywise nonnegative" gloss is exact.
- Each inexpressibility claim was checked against the sanctioned operation set
  (KRD-15 preamble: bindings/lookup/membership/comparisons/reductions/require/Boolean
  atoms/extensions/checked TxInfo views): mint inspection (KRD-15(6)), Value algebra,
  redeemer access (locked policy signature is `[tx;datum]`), reference-input/output scans
  (KRD-15(5)), crypto primitives — none sanctioned. No expressible fragment exists to
  extract: unlike CU-084 (where amounts arrived as a source-faithful parameter), every
  quantity here is read from the tx mint field or the redeemer. Sound.
- Dual-purpose source honestly handled: both purposes named, mint first as the file's
  primary (it carries the seven-condition policy; the spend endpoint is a two-line gate),
  both recorded as gaps. No purpose swap. LIMITATIONS.md karda section covers every leg;
  KRD-16 correctly n/a (no validity-range leg anywhere in the source — confirmed by full read).

### 2. Surface legality (blocking) — PASS

- The only surface form used is the q slash comment, sanctioned by KRD-02 and identical
  to the locked fixture's comment style. Verified mechanically: zero non-comment lines in
  the file; grep for `plutus:|ctx:|exportValidator|spendingValidator|constrType|imports:`
  hits only prose inside comments (lines 83-88). No invented syntax, no cross-language
  leakage, no pre-lock vocabulary used as code, no v3-pragma-plus-mint-forms composition
  (the W3 FC04 known-failure shape is absent — there is no code at all). All ASCII.
- The no-export posture is sanctioned by KRD-17 verbatim ("no-export as withholding the
  `exportValidator` registration — DO (CU-084/CU-201 karda): no minting combinator exists
  (KRD-15(2)), so the artifact records the gap and registers no entry"), and the
  frozen-extension-list claim in the header was verified against both the style guide
  (KRD-15(2)) and the Phase 8 authority HTML (~line 1267: "Freeze module, top-level
  imports:, namespace resolution, constrType, cast, spendingValidator, and exportValidator
  contracts"). The locked fixture itself was read and its sha256 matches the style-guide
  pin (`ad279f33…b6153`).
- Precedents verified: accepted pilot CU-201 karda (comments-only, same posture, minting
  purpose), accepted W1 CU-001 karda (comments-only, dual-purpose, "the recorded CU-201
  disposition"), CU-084 (lambda kept, registration withheld).

### 3. Idiomaticity (quality) — PASS (two non-blocking notes)

The artifact reads exactly like the accepted CU-201/CU-001 lineage: provenance block,
source summary, mapping rationale, per-leg contracts, posture + net-acceptance paragraph.
Two audited notes, neither REVISE-worthy:

- **Purpose-token order** `minting/spending` vs the 12 prior karda dual-purpose artifacts'
  `spending/minting` (grep census this session; sole `minting/spending` in the campaign is
  this file). The deviation is recorded in LIMITATIONS.md with a primary-first rationale
  that is factually right for this source, and is unit-consistent (clog sibling reads
  `% purpose: minting+spending`; SOURCE.md records all four siblings minting-first). Per
  the ask's law, a deviation *with* recorded justification is not a finding. The prior
  `spending/minting` files are spending-primary or spending-stated (CU-016/050 verified
  explicitly), so the claimed ordering rule holds where checkable.
- **Rule-id precision:** "the redeemer never reaches a locked policy (KRD-15(4))" — the
  claim is true (KRD-03/KRD-04 fix the policy signature at `[tx;datum]`) but the most
  direct citation is KRD-15(6) (redeemer inspection, pre-lock only); KRD-15(4) is the
  constructor/redeemer-dispatch item. Adjacent and defensible; noted for the record only.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md was audited; none overstated, none fake:

- Source sha256 re-verified by `shasum -a 256` (exact match).
- "every content line a q slash comment" — verified (0 non-comment lines).
- clog sibling purpose `minting+spending` — verified by grep (`:8` of the .clog).
- CU-084 disposition (no minting combinator → no entry), CU-201 rule (no weaker
  surrogate), CU-048 disposition (parameters recorded gaps, not relocated, not unresolved
  symbols — CU-048 LIMITATIONS karda: "Validator parameters … not relocated into the
  datum … recorded gap") — all three precedents read and matching.
- `expect Mint(encoinsSymb) = context.purpose` (`:73`) read as pattern-binding of the
  policy's own symbol — correct Aiken `expect` semantics (the only other `encoinsSymb`
  in the file is the second validator's own parameter, a separate scope); the lane's
  disclosed uncertainty is correctly reasoned.
- Net acceptance relation "strictly stronger, vacuously — stated acceptance set is empty,
  a strict subset of the source's" — logically sound for a no-entry artifact, and matches
  the accepted CU-001 wording lineage.
- LIMITATIONS' "all 10 attested dual-purpose karda artifacts" — I count 12 `spending/minting`
  artifacts today; the count was plausibly taken at authoring time (same-day W3 siblings
  included); the claim's direction (all attested read `spending/minting`) is true for every
  one of them. Count imprecision in an uncertainty note, not a misstatement of the artifact.
- No parse/build was claimed by the lane; VERIFICATION.md's karda gate is controller-run
  and I reproduced it exactly (below). No fabricated verification data anywhere.

### 5. License/provenance (blocking) — PASS

Header carries all twelve fields with correct values (unit-id, corpus-row CC-0051,
repo, pin `76f05275cf4b…`, path, source sha256, license MIT matching the corpus row,
purpose, base-commit, date 2026-09-27, lane, reviewer). Lane id `w3-cu-0051-karda`
matches all 23 W3 karda artifacts exactly (census this session). Reviewer field reads
`queued (a senior review is pending; you never self-accept)` — this is a round-1
artifact so `queued` is correct; the parenthetical gloss is a campaign-wide variant
(51 karda artifacts across W1–W3 carry the identical string, evidently the waves' verbatim
work-order token) and honors KRD-19(1)'s no-self-fill intent. MIT source; no GPL/AGPL
hygiene issue. SOURCE.md's karda section agrees with the header (purpose minting/spending).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (karda) records: command `dune exec karda -- check <artifact>` via
`_build/install/default/bin/karda`, exit 1, mechanical state `parse-rejected-route-prelock`,
first diagnostic `karda vector: empty`. Reproduced this session from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.karda
karda vector: empty
EXIT=1
```

Exact match on exit code and diagnostic. Precision note for the record: for this
comments-only artifact the rejection is the empty-vector rejection intrinsic to the
KRD-17 no-export posture (zero forms), not a locked-form rejection — the raw evidence
(exit + diagnostic) is recorded verbatim and truthfully, which is what class 6 demands.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses — none beyond
KRD-02-sanctioned q slash comments — is authority-sanctioned (fixture + Phase 8 +
style guide all verified); (b) the parse failure is reproduced above and logged in
VERIFICATION.md. With the route rejecting, the artifact is recordable
**accepted-pending-route**.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact + source — both match ask/header exactly.
2. Full read of `validators/encoins.ak` (185 lines) and `lib/encoins_core_aiken/value_extra.ak`;
   every header/LIMITATIONS line citation checked.
3. `_build/install/default/bin/karda check <artifact>` → `karda vector: empty`, exit 1 (gate reproduced).
4. Read style guide `sections/karda.md` in full; read locked fixture
   `test/family/locked_fc01/family_vesting_claim.karda`; `shasum -a 256` fixture matches pin.
5. Phase 8 authority HTML ~:1267 frozen-extension quote extracted and matched.
6. Read precedents CU-084, CU-201, CU-001 karda artifacts; CU-048 LIMITATIONS karda parameter line.
7. Campaign censuses by grep: purpose tokens (58 spending / 12 spending-minting / 9 minting /
   1 minting-spending = CU-051), reviewer tokens (51 parenthetical / 30 bare / 1 variant),
   comments-only karda artifacts (12, incl. accepted CU-201, CU-001), W3 lane ids (23× `w3-cu-nnnn-karda`),
   clog sibling purpose line.
8. Zero-non-comment-line check; non-ASCII scan (none); combinator/pragma leakage grep (prose only).

## What I did NOT check

- The FC00–FC07 pre-lock example files were not re-derived line-by-line: the artifact uses
  no code forms, so the style guide's own quotations of them sufficed; the operative
  exemplar (locked fixture) was read and hash-verified.
- No corpus code was executed (law); the Aiken `expect`-binding reading was judged from
  language semantics and the source text, not a compiler — the lane discloses the same limit.
- The other four languages' gates and artifacts of this unit (out of scope for this karda review).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — read-only law; not opened, not modified.
- The exact membership of the lane's "10 attested dual-purpose" set at its authoring
  moment could not be reconstructed; only the claim's direction was verified (true).

## Findings

None blocking. Two non-blocking observations recorded above (purpose-token order —
disclosed and justified; KRD-15(4) vs KRD-15(6) citation precision in one prose line;
"10 vs 12" count in an uncertainty note). No class-1..6 finding; verdict ACCEPT.
