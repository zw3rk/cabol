# VERDICT: ACCEPT — CU-137-plutus-apps-use-case-currency × adabasic (W3 round 1)

- verdict: **ACCEPT** (coverage may be recorded **accepted-pending-route**: a6_confirmed is true
  and the pre-lock route rejects the locked surface — reproduced below, byte-identical to the
  regenerated `VERIFICATION.md`).
- reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md "Fourth review-provider substitution — 2026-09-28"), after the Kimi allowance was
  exhausted; fallback law CLAUDE.md packet §2. Review date 2026-09-27/28 (host clock 2026-09-28).
  Reviewer is not the author lane.
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → ancestor=yes; review HEAD
  `57449e0d3d593febc0ac1da489f616cb3fc1544f`, branch `integration/corpus-idiomatic-translation-20260917`.
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.abas`
  — my own `shasum -a 256` → `47db83cbc11a91526e086bcafebd218b2ac80bd35c4e5fd365b66440f0b39000`,
  equal to the dispatch value. 66 lines; not modified by this review.
- source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Currency.hs`
  — my own `shasum -a 256` → `8583f2176221615bb54b33b6a437fd87150385b6fa8d0db8da41c893e11c3d28`,
  equal to the ask, `SOURCE.md:9` and the artifact header `:6`. **Read in full (193 lines).**
- bias control honored: no translator self-report sought, requested, or reconstructed;
  SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited as controller-assembled claims, none credited
  as proof. Write-set law honored: only this REVIEW.md and SHA256SUMS were written, inside this
  dossier (created with `mkdir -p`). No campaign ledger, src/, test/, examples/ or migration
  file was touched; no corpus code executed; no dune build/make run.

## 0. Verdict in one paragraph

A 66-line fail-closed record of the plutus-apps one-shot Currency minting policy. Both source
legs (C0 exact-mint equality, C1 designated-output spend) are jointly inexpressible on the
locked AdaBasic surface — the locked context exposes only `Ctx.Signers`/`Ctx.ValidityStart`
(ABA-08), has no mint access, no input access, no value/map constructs, no parameter carrier
and no boolean conjunction (ABA-20) — so the empty expressible subset makes reject-all the
correct ABA-22 rung, with the net acceptance relation stated. Every prose claim in the artifact
and in the adabasic LIMITATIONS section is line-accurate against my own full read of
Currency.hs; every surface form used is fixture/authority-sanctioned; the single parse failure
is the documented pre-lock surface baseline (the locked fixture itself fails with the identical
diagnostic) and is reproduced byte-identical. Zero blocking findings; one non-blocking
cross-cell record inaccuracy flagged for controller reconciliation.

## 1. Fidelity (class 1, blocking) — PASS

Source policy, verified against my full read of `Currency.hs`:

- `checkPolicy` (:86-107): `ownSymbol = V2.ownCurrencySymbol ctx` (:90);
  `minted = V2.txInfoMint txinfo` (:92); `expected = currencyValue ownSymbol c` (:93);
  `currencyValue` (:73-77) folds `Value.singleton s tn i` over `AssocMap.toList amts`;
  `mintOK` with `traceIfFalse "C0"` (:97-99); `txOutputSpent` with
  `V2.spendsOutput txinfo refHash refIdx`, `traceIfFalse "C1"` (:103-105);
  conjunction `mintOK && txOutputSpent` (:107); unit redeemer (`checkPolicy c () ctx`, :86);
  parameter lifted by `curPolicy` (:109-113) from `OneShotCurrency` (:60-67:
  `(V2.TxId, Integer)` ref + `AssocMap.Map TokenName Integer` amounts).

Artifact trace (all line cites checked line-accurate):

- Artifact `:19-37` states module doc (:14-15 ✓), OneShotCurrency shape (:60-67 ✓), curPolicy
  lifting (:109-113 ✓), own-symbol read (:90 ✓), singleton fold (:73-77 ✓), C0 (:92-99 ✓),
  C1 (:101-105 ✓), conjunction (:107 ✓), one-shot mechanics (:148-152 ✓ — haddock states
  exactly the recorded argument).
- Both legs and every missing construct are enumerated as gaps (`:39-52`), trace labels
  preserved by name (`:53-54`, source :99/:105 ✓), off-chain wallet code excluded and recorded
  (`:55-57`, source :148-193 ✓; LIMITATIONS also names the :128-193 helpers ✓).
- Posture: whole policy inexpressible → reject-all, the permitted ABA-22 posture; single
  whole-policy `REJECT` at `:64` is the faithful analogue for a unit-redeemer conjunction —
  the CU-017 per-leg ladder (pilot, accepted) keys off a four-arm redeemer dispatch this source
  does not have, and CU-032 (accepted, ABA-23-cited) is the exact single-REJECT fail-closed
  precedent (`CU-032…abas:44`). Net acceptance relation stated: "accepts nothing … strictly
  stronger" (artifact `:59-63`, LIMITATIONS adabasic). No silent simplification: the expressible
  subset is empty, nothing was dropped silently.
- Purpose: source is a minting policy; header `purpose: minting` (`:8`) records the source's
  purpose; the MINTING boundary does not exist on this surface (ABA-20 row 1), the artifact
  records the purpose gap in the validator prose (`:39-43`) and LIMITATIONS bullet 1 with the
  "must not be deployed as a spending validator in its place" warning. Judged as an honestly
  recorded expressibility gap, per the review ask — not a purpose swap.
- Parameter relocation: ABA-24(3) datum relocation declined and disclosed (artifact `:49-52`,
  LIMITATIONS adabasic) — no USES schema for OneShotCurrency exists, in-file record declarations
  are an ABA-20 gap, and both legs stay inexpressible relocated; consistent with the accepted
  CU-020 precedent's analogous decline ("no safe datum relocation", CU-020 `.abas` header note).

## 2. Surface legality (class 2, blocking) — PASS

Every form in the artifact, each sanctioned:

| Form (artifact line) | Sanction |
|---|---|
| `' key: value` header block `:1-12` | fixture comment form; LD-A3 "apostrophe or REM" (my grep of PHASE8-DESIGN-ACTIONS.html) |
| `CONTRACT FamilyPlutusAppsCurrency` `:13` | fixture `:1`; ABA-01/ABA-17 naming |
| `TARGET PlutusV3` `:14` | fixture `:2`; ABA-03 DO — the non-dotted locked spelling |
| no `USES` | ABA-01 `USES*` (zero or more); no datum is decoded |
| `VALIDATOR MintCurrency` `:16` | fixture `:5`; ABA-04 |
| `    SPENDING CONTEXT Ctx` `:17` | fixture `:6`; only sanctioned purpose (ABA-20 row 1) |
| in-body apostrophe comments `:19-63` | fixture `:9`; ABA-18 |
| `    REJECT "…"` `:64` | ABA-06; LD-A4 supplemental examples `REJECT "refund is unavailable"` (my grep of the Phase 8 HTML) |
| `END VALIDATOR`/`END CONTRACT` `:65-66` | fixture `:14-15` |

No invented syntax, no pre-lock forms (no `WITH`, no `CONST`, no `TRANSACTION_*`, no `MINTING`,
no `SELECT CASE`, no iteration), no cross-language leakage. The W3 FC04 note in the review ask
(`Context.Tx.MintsExactlyOne`/`Context.Tx.AuthoritySpent` under the karda-style canonical
minting shell) does not engage: the AdaBasic pre-lock FC04 forms are
`TRANSACTION_AUTHORITY_SPENT`/`TRANSACTION_MINTS_EXACTLY_ONE` plus `WITH`/`MINTING`
(`examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas:3-11`, my read) — none
used, and the correct AdaBasic law (record the purpose gap, never write `MINTING` by analogy)
is followed exactly.

## 3. Idiomaticity (class 3, quality) — PASS (no rewrite required)

- Layout mirrors the fixture: 4-space body indent, blank line before the validator body
  (`:15`, `:18`; verified with `cat -A` — no tabs, no trailing whitespace, no non-ASCII).
- Naming per ABA-17: `Family<Unit><Phrase>` = `FamilyPlutusAppsCurrency`; PascalCase validator
  `MintCurrency`; short `Ctx`.
- REJECT message in the accepted campaign register ("… cannot be verified …"), matching
  CU-017/CU-020/CU-032 message style.
- Header keys lowercase — the uniform convention of accepted artifacts CU-017 (pilot),
  CU-136 (W2-r2 ACCEPT), CU-020 (W3-r1 ACCEPT), not the style guide's illustrative
  capitalized spellings; ABA-02 declares the keys campaign convention, not language syntax.
- Observation only (not a finding): the long expository comment block sits inside the validator
  body (above the REJECT, per ABA-10 rationale placement and the fixture's own in-body comment),
  where CU-020/CU-136 placed theirs before `CONTRACT`; both placements appear in accepted
  precedents (CU-017's per-arm blocks are in-body). No correction needed.

## 4. Honesty (class 4, blocking) — PASS

Every testable claim audited; none overstated:

- Hashes: artifact, source, locked fixture — all verified by my own `shasum -a 256` (see
  SHA256SUMS); header `:6`, `SOURCE.md:9` and the ask agree.
- Every Currency.hs line citation in the artifact and the adabasic LIMITATIONS section was
  checked against my full source read — all accurate (list in §1).
- Every artifact self-reference in LIMITATIONS (`:39-48`, `:46-47`, `:49-52`, `:53-54`,
  `:55-57`) is line-accurate.
- "Only `SPENDING CONTEXT` is sanctioned (ABA-20)" ✓ (style guide table row 1). "Boolean
  AND/OR combinations unattested on the locked surface (ABA-20)" ✓ (same table).
- Net-relation sentence present and correct (ABA-22 requirement).
- `VERIFICATION.md` adabasic entry: exit 1 and diagnostic reproduced by me **byte-identical**
  (§6 below) — no fake verification data.
- Non-blocking record inaccuracy (cross-cell, in this unit's shared LIMITATIONS.md): the karda
  section (`LIMITATIONS.md:58`) says "Sibling cells (.pascard/.abas) registered spending
  validators **over placeholder refs**". For `.pascard` true; for `.abas` false — the AdaBasic
  artifact contains no placeholder reference anywhere (pure fail-closed REJECT, no literal, no
  CONST). The AdaBasic cell's own section is accurate. Flagged for the controller's per-unit
  reconciliation; it does not overstate this cell's fidelity, so it is not a class-4 defect of
  the artifact under review.
- `SOURCE.md:15` "120/120 provenance_ok" is a controller census claim not independently
  verifiable from this review; my own independent verification for this unit passed.

## 5. License / provenance (class 5, blocking) — PASS

Header `:1-12` and `SOURCE.md` carry: unit-id ✓, corpus-row CC-0137 ✓, repo
IntersectMBO/plutus-apps ✓, pin dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a ✓ (hash-verified
through the local pinned copy), path ✓, source sha256 ✓, license Apache-2.0 ✓ (matches corpus
row; permissive — no GPL/AGPL hygiene issue), base commit 2c2700dcc… ✓, date 2026-09-27 ✓
(matches SOURCE.md translation date), lane `w3-cu-0137-adabasic` ✓ — the uniform W3 lane-token
register (my grep across W3 `.abas` headers: `w3-cu-0020-adabasic`, `w3-cu-0048-adabasic`, …),
consistent with the accepted CU-020 precedent; the ABA-24(2) `wave-<slug>-adabasic` tension is
disclosed in LIMITATIONS and matches the convention Kimi accepted at W2/W3 — controller
reconciliation item, not a header defect. `reviewer: queued` is correct: this artifact is in
its first review round (round-1 artifacts read `queued` per the ask; the controller fills it
after ACCEPT per ABA-24(1)).

## 6. Parse evidence (class 6, blocking) — PASS; a6_confirmed = **true**

Command I ran (from `/Users/angerman/Projects/zw3rk/cabol`, existing snapshot binary — no
build run):

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.abas
```

Output (single diagnostic line):

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name
```

Exit code: **1**. This is byte-identical to `VERIFICATION.md:25-28` (command, exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic). Line 14 is `TARGET PlutusV3` —
the fixture's own spelling.

A6 determination, both limbs confirmed by my own runs:

- (a) Sanction: every form used is fixture/Phase-8/style-guide sanctioned (§2). The rejected
  form is `TARGET PlutusV3` = `test/family/locked_fc01/family_vesting_claim.abas:2`, the
  ABA-03 DO spelling; the route demands the pre-lock dotted `Cardano.PlutusV3` (FC00
  `port.abas:2`).
- (b) Reproduction baseline: the identical command on the locked fixture →
  `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a
  dotted target name`, exit 1 (my run) — the route rejects the locked surface itself; on the
  pre-lock FC00 example (`TARGET Cardano.PlutusV3`) → exit 0 (my run). The artifact's
  rejection is therefore the documented surface baseline, reproduced and logged — evidence
  per A6, not a defect.

Binary provenance: `_build/install/default/bin/adabasic` → symlink to
`_build/default/src/adabasic/adabasic_main.exe` (existing, dated 2026-09-28 02:09, i.e. the
HEAD `57449e0d3` snapshot, base commit confirmed ancestor). No stale/missing-executable
finding; no build was needed or run.

## 7. Findings

1. **Non-blocking, controller reconciliation** — `LIMITATIONS.md:58` (karda section)
   characterizes the `.abas` sibling as "registered spending validators over placeholder
   refs"; the `.abas` artifact registers no placeholder reference (fail-closed REJECT only —
   no literal of any kind). Accurate for `.pascard` only. The adabasic section's own records
   are accurate; no correction to the artifact is required.
2. **Observation, no action** — expository comment block placed in-body (`:19-63`) vs.
   before-`CONTRACT` in CU-020/CU-136; both placements precedented (fixture's comment and
   CU-017's blocks are in-body). Idiom acceptable.
3. **Observation, no action** — SOURCE.md's "120/120 provenance_ok" controller census is a
   process claim outside this review's reach; this unit's provenance was independently
   re-verified here.

## 8. Checks run

1. `shasum -a 256` — artifact (47db83cb… = dispatch), locked fixture (964b9604… = style
   guide §1), corpus source (8583f217… = ask/SOURCE.md/header), plus SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md for the record (see SHA256SUMS).
2. Full read of `Currency.hs` (193 lines) and line-cite audit of every source reference in the
   artifact and the adabasic LIMITATIONS section.
3. Parse reproduction (exact command above) — exit 1, diagnostic byte-identical to
   VERIFICATION.md:28.
4. Fixture baseline parse (same route) — exit 1, identical E2101 at `:2:1`.
5. Pre-lock control parse (FC00 `port.abas`) — exit 0.
6. Surface-form sanction audit: fixture read; style guide ABA-01..ABA-24; Phase 8 authority
   greps (LD-A3 apostrophe/REM + `*>` rejection; LD-A4 `REJECT "…"` supplemental examples).
7. Precedent comparison: CU-136 (W2-r2 ACCEPT dossier + artifact), CU-020 (W3-r1 ACCEPT
   dossier + artifact), CU-017 (pilot artifact), CU-032 (pilot artifact); W3 lane-token grep
   across `.abas` headers.
8. Hygiene: non-ASCII (none), tabs (none), trailing whitespace (none), 4-space indent and
   blank-line structure (`cat -A`), 66 lines.
9. `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git rev-parse HEAD` →
   57449e0d3d593febc0ac1da489f616cb3fc1544f.
10. FC04 pre-lock example read (forms-avoided confirmation for the W3 minting note).

## 9. What I did NOT check

- The sibling language cells (`.cabol`, `.pascard`, `.karda`, `.clog`) — out of scope for this
  adabasic review; their LIMITATIONS sections were read only for cross-cell context (finding 1).
- The controller's "120/120 provenance_ok" census (not per-unit in-repo evidence).
- Any behavioral/route acceptance of the artifact beyond the parse gate named by the ask (no
  checker/compile route exists for locked-surface AdaBasic at this base by construction — §6).
- Schema-product resolution at the base beyond confirming no OneShotCurrency schema exists
  anywhere in the accepted set (CU-020's accepted header note states no schema products
  resolve at this base).
- No dune build or make was run (prohibited); the existing `_build` snapshot binary was used.
- The translator's self-report was not sought, requested, or reconstructed (bias control).

## 10. Verdict

**ACCEPT** — all six rubric classes PASS on the reviewed bytes; a6_confirmed = true; record
**accepted-pending-route** (pre-lock route rejects the locked surface, reproduced and logged).
Findings 1-3 are non-blocking observations for the controller; no revise round is needed for
this cell.
