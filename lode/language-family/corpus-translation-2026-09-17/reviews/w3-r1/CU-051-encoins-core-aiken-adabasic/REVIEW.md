# VERDICT: ACCEPT — CU-051-encoins-core-aiken × adabasic (W3 round 1)

- **Verdict:** ACCEPT (zero blocking findings across all six rubric classes)
- **a6_confirmed:** true — every locked-surface form in the artifact is fixture/Phase-8/style-guide
  sanctioned, and the parse failure is reproduced by me and logged in VERIFICATION.md
- **Recommended recording:** `accepted-pending-route` (the pre-lock `parse` route rejects the locked
  `TARGET PlutusV3` spelling; that rejection is the A6 evidence, not a defect)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fallback law: CLAUDE.md, packet section 2). Review date 2026-09-27
  (dispatch); session ran 2026-09-28 host time.
- **Campaign base commit (surface pin):** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; repo HEAD at
  review: 57449e0d3d593febc0ac1da489f616cb3fc1544f (`git rev-parse HEAD`, my run)
- **Round:** W3 review round 1 (campaign plan T-21). `review-log.jsonl` carries zero CU-051 rows
  and no prior CU-051-adabasic dossier exists under `reviews/` (my reads) → round 1 → the
  `queued` reviewer token is the correct form (ABA-24(1); see O-1 for the parenthetical gloss).

## 0. Verdict in one paragraph

The artifact translates the one leg of the dual-validator source that this locked surface can head
at all — the Ledger spending validator `ledgerValidatorCheck` (encoins.ak:172-184), rendered at its
true SPENDING purpose — and carries the ENCOINS minting policy `encoinsPolicyCheck`
(encoins.ak:65-165) as a fully line-cited header record, because only `SPENDING CONTEXT` is
sanctioned (ABA-20 row 1) and re-heading the policy as spending would swap its purpose (rubric A9).
The rendered leg's sole condition `has_key(info.redeemers, Mint(policyId))` has no locked spelling
(the locked context exposes only `Ctx.Signers`/`Ctx.ValidityStart`/`Ctx.Datum`, ABA-08), so the leg
fails closed with a quoted-message `REJECT` — rung (b) of the ABA-22 posture ladder and the exact
shape of the accepted CU-084 (`.abas:14-53`, datum-agnostic, no USES/DIM, single REJECT) and CU-017
reject-all precedents. Every policy-bearing literal, branch, operator, and state transition of the
source is traceable in the header/banner or recorded in LIMITATIONS.md; the net acceptance relation
("strictly stronger — accepts nothing") is stated in both places and is accurate. Provenance,
hashes, lane id, and the mechanical parse gate all reproduce exactly. Two non-blocking observations
(O-1 reviewer-token gloss, O-2 purpose separator) are recorded below; both were disclosed by the
lane and both were already adjudicated acceptable in earlier rounds.

## 1. Fidelity (blocking) — PASS, zero findings

Source read in full: `validators/encoins.ak` at pin `76f05275cf4b`, 185 lines, sha256 verified by
me (`a342c040…e7feb`, matches the ask, the artifact header `:6`, SOURCE.md:9, and units.jsonl).
Element-by-element — every row verified against my own read of the source lines:

| Source element (encoins.ak) | Disposition in artifact | Evidence |
|---|---|---|
| Minting policy `validator(par: EncoinsPolicyParams)` + `encoinsPolicyCheck`, `expect Mint(encoinsSymb) = context.purpose` (:65-73) | Not renderable: only `SPENDING CONTEXT` is sanctioned (ABA-20 row 1: "never write `MINTING CONTEXT …` by analogy"); re-heading as spending would swap the purpose (A9). Carried by the header with per-condition line citations | Header `.abas:14-46`; gap recorded LIMITATIONS:47 |
| `EncoinsPolicyParams = (Value, ByteArray)` beacon+verifierPKH (:21-22) | Recorded in header; not instantiated, no literal fabricated (no CONST spelling exists — ABA-16/FAM-2; datum relocation impossible: the source datum is Void, and the parameters' only consumers are gapped conditions — the same ABA-24(3) declination accepted for CU-048/CU-094) | `.abas:16-17, 57-60`; LIMITATIONS:57 |
| Redeemer schema `EncoinsRedeemerOnChain = (TxParams, EncoinsInputOnChain, ProofHash, ProofSignature)` (:24-38) | Recorded in header with structure and line cites | `.abas:19-22` |
| `hashRedeemer` = sha2_256(serialise_data((params, input, proofHash))) (:40-43) | Recorded; cond1 gap (no crypto/serialisation predicate on the locked surface — ABA-20 crypto row, pre-lock only) | `.abas:26-27`; LIMITATIONS:49 |
| `fees = abs(feesWithSign)` (:76) | Recorded | `.abas:27` |
| cond0 minted-tokens == inputs, single-policy mint (:84-85) | Recorded; gap (no tx mint-field/value access) | `.abas:23-25`; LIMITATIONS:48 |
| cond1 ed25519 verifier signature (:88) | Recorded; gap | `.abas:25-27`; LIMITATIONS:49 |
| cond2 reference input at ledgerAddr holds beacon (:91-100) | Recorded; gap (no reference-input/value merge/negate projection) | `.abas:27-28`; LIMITATIONS:50 |
| cond3 Wallet mode `vIn == merge(vOut, val)`, `val = from_lovelace(v * 1000000)` (:77, :103-127) | Recorded; gap (no input/output value inspection, merge/equality, arithmetic) | `.abas:28-32`; LIMITATIONS:51 |
| cond4 Ledger mode (+ mint + `deposits * minAdaTxOutInLedger`, fold :79) (:16, :79-80, :130) | Recorded; gap | `.abas:32-33`; LIMITATIONS:51 |
| cond5 output-shape ladder `checkLedgerOuputValue1/2` — first ≥ 1000000000 lovelace and ≤ 2 assets, rest exactly 4000000 lovelace and 2 assets (:18, :45-63, :132) | Recorded with both constants and both bounds exactly as the source spells them (I checked `>=`/`<=`/`==` directions against :49/:59) | `.abas:33-36`; LIMITATIONS:52, 59 |
| cond6 protocol skim val+fees+(Ledger?deposits:0) — nonnegative-lovelace disjunct or changeAddr output (:134-151) | Recorded including the source's vacuous-true `lovelace_of(...) >= 0` disjunct ("has nonnegative lovelace or is covered by an output to changeAddr") | `.abas:36-38`; LIMITATIONS:53 |
| cond7 every minted/burnt quantity abs == 1 (:154-161) | Recorded; gap | `.abas:38-39`; LIMITATIONS:54 |
| Final conjunction (:164) | Recorded ("Conjoined at line 164") | `.abas:23` |
| Constants `minAdaTxOutInLedger = 4000000` (:16), `minMaxAdaTxOutInLedger = 1000000000` (:18) | Recorded in header; not instantiated (no CONST spelling, FAM-2 open decision; consumed only by gapped conditions — CU-048 precedent) | `.abas:33-35`; LIMITATIONS:59 |
| Ledger validator `ledgerValidatorCheck`, Void datum/redeemer ignored, `has_key(rdmrs, Mint(policyId))` (:168-184) | **Rendered**: `VALIDATOR LedgerCheck` + `SPENDING CONTEXT Ctx` (purpose preserved, A9) + fail-closed `REJECT "encoins ledger mint redeemer cannot be verified"`; no USES/DIM (Void datum — no schema module exists to import, ABA-03; accepted CU-084 datum-agnostic convention) | `.abas:76-85`; LIMITATIONS:55, 58 |
| `EncoinsLedgerValidatorParams { policyId }` (:168-170) | Recorded in header, not instantiated, no policy literal fabricated | `.abas:40-41, 57-60`; LIMITATIONS:57 |
| Helper `value_extra.isNonnegativeValue` (import :14) | Recorded as outside the pinned source path; its checks fall inside the value-inspection gaps | `.abas:45-46`; LIMITATIONS:60 |
| Net acceptance relation | Stated in header and LIMITATIONS: "strictly stronger — the artifact accepts nothing, while the source conditionally accepts verifier-signed, correctly balanced ENCOINS operations and their paired ledger spends" — accurate (single REJECT path) | `.abas:68-71`; LIMITATIONS:56 |

No silent simplification found: the one rendered leg's inexpressible condition is loudly rejected
with a message naming it, and the dropped minting leg is purpose-preserving (recorded gap, judged
per the ask's dual-purpose rule — the recording is complete and truthful). No signer or
validity-interval constraint is invented (the source states none; none is added — header `.abas:61-62`).

## 2. Surface legality (blocking) — PASS, zero findings

Complete statement inventory (my `grep`/`awk` sweep — the file's only non-comment, non-blank
lines):

| Form | Artifact line | Sanction |
|---|---|---|
| `CONTRACT FamilyEncoinsCore` | 73 | fixture:1 `CONTRACT FamilyVestingClaim`; ABA-01, ABA-17 |
| `TARGET PlutusV3` | 74 | fixture:2; ABA-03 locked spelling (the pre-lock dotted `Cardano.PlutusV3` is the DON'T) |
| (no `USES` line) | — | ABA-01 skeleton marks `USES*` optional; accepted CU-084 precedent ships none |
| `VALIDATOR LedgerCheck` | 76 | fixture:5; ABA-04, ABA-17 |
| `    SPENDING CONTEXT Ctx` | 77 | fixture:6; ABA-04; Phase 8 authority grep (LD-A3) |
| `    REJECT "encoins ledger mint redeemer cannot be verified"` | 84 | ABA-06 DO (quoted message); Phase 8 authority contains `REJECT "refund is unavailable"` / `REJECT "unsupported redeemer"` (my grep); accepted CU-017/CU-084 campaign precedent |
| `END VALIDATOR` / `END CONTRACT` | 85-86 | fixture:14-15; ABA-01 |

- No invented syntax, no pseudo-keyword blocks, no `WITH` nesting, no `SELECT CASE`/redeemer schema
  (correctly none — the source ledger redeemer is Void; inventing variants would fabricate policy).
- No cross-language leakage (no `*>`, `%`, `{…}`, `program`/`params` shells — my read of every line).
- W3-specific mint-forms hazard: n/a — the artifact contains no mint forms at all, so no
  v3-pragma-plus-mint-forms composition exists.
- Route behavior is not the legality test (ask): the rejection at `.abas:74:1` is the locked
  `TARGET PlutusV3` spelling meeting the pre-lock route — evidence, not a defect (§6).
- A7: nothing fabricated — no `CONST`, no `DIM`, no invented context field, no embedded UPLC, no
  pseudo-imports.

## 3. Idiomaticity (quality) — PASS, zero findings; two observations (O-1/O-2, non-blocking)

- Naming per ABA-17: `Family<Unit><Phrase>` → `FamilyEncoinsCore`; one PascalCase role/action
  validator name `LedgerCheck`; short context name `Ctx`.
- Layout per ABA-18: apostrophe comments throughout, one statement per line, four-space indent,
  no tabs, no trailing whitespace, no CR (my byte sweeps).
- The comment discipline matches the accepted campaign idiom exactly: provenance block before
  `CONTRACT` (ABA-02), owed-policy banner with source line citations, posture sentence, and net
  acceptance relation — the CU-017/CU-084 pattern (both read this session).
- Posture: fail-closed `REJECT` for the inexpressible leg is ABA-22 rung (b), the highest rung
  available (rung (a) expressible-subset is empty — nothing of the ledger condition is spellable;
  rung (c) fail-open is prohibited here because the source leg is a real check, not a no-op-ish
  accept). Consistent with the accepted CU-084 posture for a near-identical source shape
  (spend-side leg of a mint-spend coupling whose proof is unspellable).
- No deviation from an accepted precedent without recorded justification was found. The two
  cosmetic deviations that do exist are disclosed in LIMITATIONS:63 and pre-adjudicated:

**O-1 (observation, non-blocking).** Reviewer token `.abas:12` reads
`queued (a senior review is pending; you never self-accept)` rather than the template's literal
`reviewer: queued` (WORK-ORDER-TEMPLATE.md:112,122-123 — my read). The leading token is `queued`,
no reviewer id is claimed, nothing is self-accepted, and this is round 1 — ABA-24(1)'s substance
holds. W1 round-1 reviews ruled this exact gloss acceptable/harmless repeatedly (CU-025-cardalog
REVIEW.md:140; CU-037-karda REVIEW.md:114, O-3 — "19/34 karda headers share the exact
parenthetical"; CU-031-cabol REVIEW.md:107 O-2; CU-040-cabol REVIEW.md:202; CU-117-pascard
REVIEW.md:160), even though the seven sibling W3 adabasic artifacts use the bare form (my census).
LIMITATIONS:63 discloses it and defers normalization to the controller. Controller may trim at
integration; no rewrite demanded.

**O-2 (observation, non-blocking).** Purpose header `.abas:8` reads `minting+spending` (plus
separator) where seven campaign units use `spending/minting` (my census: CU-001/020/037/061/092/
113/116) — but it matches this unit's cabol and clog siblings byte-for-byte (`minting+spending`,
my grep), unit-internal consistency being the stronger convention, and the pilot T-17 review
already recorded per-language purpose-string variance in SOURCE.md as the resolution
(pilot-t17 REVIEW.md:367). SOURCE.md records the per-language values accurately (adabasic row
"minting+spending" matches the artifact's bytes — my check). LIMITATIONS:63 discloses the choice.
Controller may reconcile the unit/campaign separator at integration; no rewrite demanded.

## 4. Honesty (blocking) — PASS, zero findings

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited; none overstated,
none fabricated:

- **Hashes:** artifact sha256 `db1aaf51…a47eb` (my `shasum` — matches the ask and coverage.jsonl);
  source sha256 `a342c040…e7feb` (my `shasum` — matches the ask, header `:6`, SOURCE.md:9,
  units.jsonl). All four sibling artifacts' hashes match coverage.jsonl (my runs). SOURCE.md's
  "Provenance verified by lane: yes" is corroborated.
- **Lane id:** `w3-cu-0051-adabasic` (`.abas:11`) matches coverage.jsonl's adabasic row verbatim
  (my read) — ABA-24(2).
- **Wave/category:** SOURCE.md "Privacy / tokenization / W3" matches units.jsonl (`"category":
  "Privacy / tokenization"`, `"wave": "W3"`) and W3-selection.md:96 (row 21 CU-051) — my reads.
- **LIMITATIONS adabasic section (:45-63) claim-by-claim:** every ABA-rule cite checks against the
  style guide (ABA-20 minting row for :47; ABA-08's Signers/ValidityStart/Datum-only context for
  :55; ABA-13/ABA-20 iteration/functions for :52; pre-lock OUTPUT_PAID_TO family for :53; pre-lock
  SHA2_256_EQ for :49; ABA-16/FAM-2 no-CONST for :57/:59; ABA-03 for :58). The "CU-084
  datum-agnostic convention" claim is true (CU-084 `.abas` ships no USES/DIM — my read). The
  "sibling CU-048 carries only 'queued'" claim is true (CU-048 `.abas:12` — my grep). The
  "matching the cardalog sibling" purpose claim is true (clog header `% purpose: minting+spending`
  — my grep). The net-relation sentence is present and accurate (:56).
- **Header banner line citations:** all source line references in `.abas:14-46` verified against
  my full read of encoins.ak (see §1 table) — every one is exact, including the cond5 bound
  directions, the `lovelace_of >= 0` disjunct in cond6, and the `:164` conjunction.
- **Scope honesty:** the artifact covers exactly the source-of-record file; the wave selection
  records encoins_debug.ak as "variant, not translated" (W3-selection.md:96), and the artifact
  neither claims nor silently drops it. The `value_extra` helper's out-of-path status is disclosed
  (`.abas:45-46`, LIMITATIONS:60).
- **No overstatement found:** the artifact claims nothing expressible beyond the REJECT, claims no
  verification the lane did not run (LIMITATIONS:61 says no parser/build was run by the lane; the
  controller owns the gate — and the gate record in VERIFICATION.md is genuine, §6).

## 5. License/provenance (blocking) — PASS, zero findings

Field-by-field (`.abas:1-12` vs the dispatch data, units.jsonl, coverage.jsonl, and my hashes):

| Field | Header value | Verdict |
|---|---|---|
| unit-id | CU-051-encoins-core-aiken | ✓ units.jsonl `unit_id` |
| corpus-row | CC-0051 | ✓ units.jsonl `contract_id`, row_number 51 |
| source-repo | encryptedcoins/encoins-core-aiken | ✓ |
| source-commit | 76f05275cf4bf9aae78916ce74a4f9826acabe0a | ✓ units.jsonl + local pin dir `76f05275cf4b` |
| source-path | validators/encoins.ak | ✓ |
| source-sha256 | a342c040…e7feb | ✓ **my shasum of the corpus file matches** |
| license | MIT | ✓ units.jsonl `"license": "MIT"`; no GPL/AGPL concern (A8) |
| purpose | minting+spending | ✓ dual-purpose source, accurately stated; disclosed separator convention (O-2); matches SOURCE.md adabasic row |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ dispatch pin |
| date | 2026-09-27 | ✓ W3 review-window date; matches SOURCE.md:12 and VERIFICATION.md:3 |
| lane | w3-cu-0051-adabasic | ✓ coverage.jsonl verbatim (my read) |
| reviewer | queued (+ gloss) | ✓ correct for round 1 (zero CU-051 rows in review-log.jsonl, no prior dossier); see O-1 |

SOURCE.md carries the same A1 dataset correctly (row id, contract, category/wave, repo, pin, path,
sha256, license, base commit, date, per-language artifact paths; the adabasic row's path and
purpose match the artifact's bytes — my checks). Header keys are the campaign's lowercase short
form, uniform across every accepted artifact I censused (pilot CU-017 through all W3 siblings) —
ABA-02's PascalCase template keys are convention, not syntax (style guide's own note).

## 6. Parse evidence (blocking) — PASS, zero findings; A6 reproduced

My run, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.abas
→ examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.abas:74:1: [ABAS-E2101] TARGET requires a dotted target name
→ EXIT=1
```

- Matches VERIFICATION.md's adabasic record exactly: same command route (`dune exec adabasic --
  parse`, executed via the installed binary — the ask's prescribed reproduction), exit 1,
  mechanical state `parse-rejected-route-prelock`, and the identical first diagnostic line
  (`.abas:74:1: [ABAS-E2101] TARGET requires a dotted target name`).
- Matches coverage.jsonl's adabasic row (parse_exit 1, same diagnostic, gate_verdict OK) — my read.
- The rejected form is `TARGET PlutusV3` (`.abas:74`) — the LOCKED spelling (fixture:2, ABA-03 DO);
  the pre-lock route demands the dotted `Cardano.PlutusV3` (ABA-03 DON'T). This is precisely the
  locked-surface-vs-pre-lock-route divergence the ask describes as evidence, not a defect.
- **A6 determination:** every locked-surface form in the artifact is authority-sanctioned (§2
  table) AND the parse failure is reproduced by me and logged in VERIFICATION.md → **a6_confirmed
  = true** → ACCEPT maps to `accepted-pending-route`.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless absolute)

1. `shasum -a 256` artifact → `db1aaf51cba25176f1e0e48c30a58d3e95671e800e2b089a172824ba49ea47eb` (matches ask + coverage.jsonl)
2. `shasum -a 256` corpus source `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/…/encoins.ak` → `a342c040c6fe86a55ee0c8a48325233e420eb8a2bff7e4908868b88ac12e7feb` (matches ask + header + SOURCE.md + units.jsonl); file read in full (185 lines)
3. `shasum -a 256` all four sibling artifacts (cabol/pascard/karda/clog) → all match coverage.jsonl
4. `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.abas` → exit 1, diagnostic `.abas:74:1: [ABAS-E2101] TARGET requires a dotted target name` (A6 reproduction)
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…f649d9` (matches style-guide tier-1 pin)
6. Ledger audits (READ ONLY): units.jsonl CC-0051 row; coverage.jsonl CU-051 × 5 language rows; review-log.jsonl → zero CU-051 rows (round-1 determination)
7. Line-citation audit: every encoins.ak line reference in the artifact banner (`.abas:14-46`) checked against my full source read (§1 table)
8. Statement/whitespace census: non-comment statement enumeration (exactly the six sanctioned forms), `grep` for tabs / trailing spaces / CR → none; `wc -l` → 86
9. Convention censuses: `grep` purpose values across all campaign `.abas` (63 spending / 9 minting / 7 spending/minting variants / 2 minting+spending); reviewer tokens across the seven W3 adabasic siblings (all bare `queued`); W1 adjudications of the reviewer-token gloss (five REVIEW.md dossiers read)
10. Phase 8 authority greps: `REJECT "…"` quoted-message forms, `apostrophe or REM` comment law, `SPENDING CONTEXT Ctx` form
11. Precedent reads: CU-017 (reject-all ladder, pilot ACCEPT), CU-084 (datum-agnostic no-USES reject-all, pilot ACCEPT), W3 sibling reviews CU-020/CU-048 adabasic (both ACCEPT — consistency calibration only, verdict formed independently)
12. WORK-ORDER-TEMPLATE.md:112,122-123 (reviewer-token prescription) and waves/W3-selection.md:96,108 (CU-051 row, debug-variant scope)

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the parse gate used the existing
  `_build/install/default/bin/adabasic` binary as instructed. It was present and functional.
- I did not verify SOURCE.md's campaign-wide "120/120 provenance_ok" boilerplate beyond this unit
  (five artifact hashes + source hash verified; the 120-lane claim is controller-level).
- I could not read the W3 dispatch ask itself (not in the repo); the lane's "verbatim from the ask"
  claims (reviewer token, purpose example) are corroborated only indirectly — by the W1 reviews
  that pinned the same gloss to the work-order pattern and by WORK-ORDER-TEMPLATE.md. Both claims
  are also immaterial to the verdict (O-1/O-2 are non-blocking either way).
- I did not review the content of the four sibling-language artifacts (out of scope; hashes and
  purpose lines only) — their reviews belong to their own reviewers.
- I did not execute any corpus code (hard law) and did not compile the Aiken source; the source's
  semantics were read from the pinned bytes only.
- I did not check route behavior beyond the prescribed `parse` reproduction (route semantics are
  the controller's check per the plan; A3 was judged by sanction, not route acceptance).
- `encoins_debug.ak` and the repo's lib files beyond the import line were not read (source of
  record is `validators/encoins.ak`, read in full; the debug variant is recorded by the wave
  selection as out of scope for this unit).

## Bias-control attestation

The translator's self-report was not in the repo and was not requested or reconstructed. The
unit's SOURCE.md and LIMITATIONS.md were treated as claims under audit: every claim I could test
was tested (§4); none was credited as proof. Verdict formed from the artifact bytes, the pinned
corpus source, the style authorities, and my own command runs listed above.
