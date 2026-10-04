# W7 round-1 senior review — CU-058-adasouls-cardano-evm-bridge x adabasic

VERDICT: ACCEPT (accepted-pending-route: a6_confirmed = true and the pre-lock route rejects)

- Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); date 2026-09-30; W7 round 1 (campaign plan T-21).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.abas
  (sha256 5dfc1b68d689aea3ebfc4dfd7551834d28d82c40b61f4ddd1892f7be8f5175ac —
  re-verified this session, matches the ask).
- Corpus source of record: AdaSouls/cardano-evm-bridge @ ade81ee7a9215f7aa09b32a56c8e934ff16eed98,
  validators/bridge.ak (sha256 866dd6153829c1b608ca96b30268579107555d754fcca2f6563b2362fdea0d80 —
  re-verified this session, matches the pin; file read in full, 31 lines).

## Six rubric classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing element of bridge.ak is translated or recorded:

| Source element (verified at pinned lines) | Disposition |
|---|---|
| `expect Some(BridgeDatum { owner }) = datum` (:13) — None/malformed datum fails | Translated: `DIM SpendDatum AS BridgeDatum = Ctx.Datum` (.abas:74); mapping recorded .abas:28-31. LD-A3 (phase8-action-ledger.json actions[12], printed in full this session): "Nothing, a malformed datum, an unresolved type, or an ambiguous type rejects at the DIM statement … No partly decoded datum reaches the following policy statements" — same reject class, as claimed. |
| `must_be_signed_by(transaction, owner)` = `list.has(transaction.extra_signatories, vk)` (:17, :28-30) | Translated: `REQUIRE SpendDatum.Owner IN Ctx.Signers` (.abas:79). LD-A3: "Ctx.Signers is the target-declared projection of TxInfo.signatories … IN is the ordinary typed membership operator" — verified in the ledger text. Helper inlining disclosed (LIMITATIONS.md adabasic bullet 4; functions pre-lock per ABA-20 table). |
| `provided_owner_hash == owner && must_be_signed_by_owner` (:20) — conjunction | Signer leg kept as the REQUIRE; equality leg dropped and recorded (.abas:37-52; LIMITATIONS.md adabasic bullets 1-2 with the CU-141 grounding and CU-063 posture — both precedents read in full this session and say what is claimed: CU-141 "no equality over byte strings is sanctioned on the locked surface (the fixture and authority sanction only IN membership and PosixTime comparisons)"; CU-063 "no record-typed redeemer access beyond bare SELECT CASE REDEEMER selection - this redeemer is a struct with no variants to select (ABA-20)"). |
| Redeemer shape rejection (`let SpendRedeemer { … } = redeemer`, :14 — wrong-shape redeemer fails) | Recorded: LIMITATIONS.md adabasic bullet 3 ("the artifact examines no redeemer, so it also accepts owner-signed spends with malformed redeemers"). No SELECT CASE written — CU-063 single-struct precedent. |
| `else(_) { fail }` (:23-25) | Recorded (.abas:22-25): the artifact is SPENDING-only, so no accept path exists outside the spend policy — no policy delta. |
| `_utxo: OutputReference` ignored (:10) | Recorded (.abas:25-26); artifact references no output ref. |
| Validator parameters | None in source (`validator bridge {`, bridge.ak:6 — verified); ABA-24(3) non-trigger recorded (.abas:51-52). |

Net acceptance relation (.abas:54-61) independently re-derived by me: artifact
accepts = {datum decodes as BridgeDatum ∧ owner ∈ signers} ⊇ source accepts =
{Some(BridgeDatum) ∧ SpendRedeemer decode ∧ provided_owner_hash = owner ∧ owner ∈
extra_signatories}; the extra accepts are exactly owner-signed spends failing the
redeemer leg — precisely what the header states, including "It must not be
deployed in the source's place." The ABA-22 rung (a) choice (expressible subset
with the signer gate kept) is disclosed as a judgment call with the fail-closed
counter-argument named (LIMITATIONS.md adabasic uncertainties). No silent
simplification found. Purpose preserved: spending, matching the only on-chain
validator in the pinned tree.

### 2. Surface legality (blocking) — PASS

Form-by-form against the locked fixture (read this session; sha256 re-verified
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9, matches the
style-guide pin), LD-A3/LD-A4 (full texts extracted from
lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json
actions[12]/[13]), and sections/adabasic.md:

- Skeleton .abas:68-83: `CONTRACT FamilyAdaSoulsBridge` / `TARGET PlutusV3` /
  `USES BridgeDatumV1` / `VALIDATOR Bridge` / `    SPENDING CONTEXT Ctx` /
  `    DIM SpendDatum AS BridgeDatum = Ctx.Datum` / `    REQUIRE SpendDatum.Owner
  IN Ctx.Signers` / `    ACCEPT` / `END VALIDATOR` / `END CONTRACT` — every form
  is the fixture's own spelling (fixture lines 1-15); four-space indent, 0 tab
  lines, 0 trailing-whitespace lines, final newline present (checked).
- Comments: apostrophe only (.abas:1-66, 76-78); no `*>`, `{…}`, `(*…*)`, `%`, `//`.
- No pre-lock or foreign forms: no `WITH`, no `MATCH`/`WHEN`, no `TRANSACTION_*`
  builtins, no `FUNCTION`, no `CONST`, no `SELECT CASE` (correctly absent —
  single-constructor redeemer, CU-063 posture), no `_` continuation.
- `USES BridgeDatumV1` stand-in datum module: disclosed (LIMITATIONS.md adabasic
  bullet 5) and identical in posture to accepted pilot precedent CU-148
  (`USES PubKeyDatumV1`, read this session); the USES/DIM naming pair
  (`<X>V1` / `<X>`) matches both the fixture (VestingDatumV1/VestingDatum) and CU-148.
- The route rejection is the locked TARGET spelling, not a defect: I ran the
  same binary on the locked fixture and got the identical diagnostic class
  (`family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target
  name`, exit 1) — the artifact's line-69 failure is the fixture's own form
  being rejected pre-lock (A6 evidence, below).

### 3. Idiomaticity (quality) — PASS

- Reads like the fixture and CU-148: same skeleton; `SpendDatum` / `Owner`
  naming identical to CU-148's accepted idiom; rationale comment before the
  REQUIRE (ABA-10); one REQUIRE per expressible condition; explicit ACCEPT
  (ABA-05); field access through the decoded local (ABA-09); typed membership
  signer check (ABA-15).
- `CONTRACT FamilyAdaSoulsBridge` fits ABA-17 `Family<Unit><Phrase>`;
  `VALIDATOR Bridge` is a single PascalCase role name mirroring the source.
- Lane id `w7-cu-0058-adabasic` matches the accepted wave convention
  (CU-141 `w4-cu-0141-adabasic`, CU-063 `w5-cu-0063-adabasic`).

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited:

- Source sha256: verified myself (command below) — matches.
- types.ak citation (BridgeDatum{owner: VerificationKeyHash} :3-5,
  SpendRedeemer{provided_owner_hash} :8-10): read the file; shapes and line
  ranges exact.
- "validators/ holds only bridge.ak at this commit" and "the rest … is EVM-side
  project plumbing": verified — `ls` of repo root (package.json,
  truffle-config.js, migrations/, src/, …) and validators/ (bridge.ak only);
  whole-tree `grep -rn "validator\|mint" --include="*.ak"` + `find -name "*.ak"`
  return exactly two .ak files (lib/bridge/types.ak, validators/bridge.ak) and
  one validator — no minting policy exists anywhere in the pinned tree, so
  nothing on-chain was silently dropped.
- License record: .corpus-provenance.json shows `"license_files": []`;
  corpus licenses/AdaSouls/cardano-evm-bridge/ exists and is empty — `unknown`
  plus the empty-record/user-promotion disclosure is accurate.
- Precedent citations (CU-063 posture, CU-141 grounding, CU-148 naming): all
  three artifacts read in full; each says what the header claims; review
  dossiers exist (reviews/w5-r1/CU-063-zklogin-aiken-adabasic,
  reviews/w4-r1/CU-141-plutus-apps-use-case-game-adabasic).
- Weaker-than-source net relation: re-derived independently — correct, and
  stated with the deployment warning rather than hidden.
- Lane did not run the parse route (disclosed in LIMITATIONS); the controller's
  VERIFICATION.md record reproduced exactly by me (class 6 below).
- One claim not independently auditable: SOURCE.md's "each lane re-verified
  independently (5/5 provenance_ok)" is a controller process statement; the
  underlying facts (pin, path, hash, license record) all verify, and no
  fidelity claim depends on it. No overstatement found.

### 5. License/provenance (blocking) — PASS

Header (.abas:1-12) carries unit-id, corpus-row CC-0058, source-repo, pinned
commit, source-path, source-sha256, license `unknown`, purpose `spending`,
base-commit, date 2026-09-30, lane — every value cross-checked against
SOURCE.md, the ask, and the corpus itself (catalogue row CC-0058 in
catalogue/tables/contract_catalogue.jsonl: contract "AdaSouls Cardano–EVM
bridge", category "Bridge / interoperability" — matches). The W7 license
disclosure (empty corpus record, user promotion 2026-09-30, value recorded
verbatim, never upgraded) is present in SOURCE.md and LIMITATIONS.md — judged
as disclosure per the ask, and it is accurate. Reviewer token `queued (…)` is
correct in substance for a first-round cell (see finding F-1 for the spelling
note).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (adabasic section) records: command via
`_build/install/default/bin/adabasic parse <artifact>` (snapshot copy), exit 1,
mechanical state `parse-rejected-route-prelock`, first diagnostic
`…/CU-058-adasouls-cardano-evm-bridge.abas:69:1: [ABAS-E2101] TARGET requires a
dotted`. Reproduced by me, from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.abas:69:1: [ABAS-E2101] TARGET requires a dotted target name
exit=1
```

Line 69 is `TARGET PlutusV3` — the locked spelling. VERIFICATION.md truncates
the message at "dotted"; the ask's expected first diagnostic line truncates
identically; location and code match exactly.

## A6 determination

a6_confirmed = true. (a) Every locked-surface form the artifact uses is
authority-sanctioned — verified form-by-form against the fixture, LD-A3/LD-A4
ledger texts, and the ABA-20 gap table; the sole rejecting construct is
`TARGET PlutusV3`, the fixture's own line-2 spelling, and the locked fixture
fails the same route with the identical `[ABAS-E2101]` at its own 2:1 (run by
me, exit 1). (b) The parse failure is reproduced and logged (VERIFICATION.md +
this review). Per the rubric §5 and the ask, this is `accepted-pending-route`
evidence, not a defect; no weakening of the artifact is warranted or requested.

## Findings (all non-blocking observations; none triggers REVISE/REJECT)

- **F-1 (class 3/5, cosmetic — controller reconciliation item, not a per-cell defect):**
  reviewer token spelled `' reviewer: queued (a senior review is pending; you
  never self-accept)` (.abas:12) where accepted precedents CU-141/CU-148/CU-063
  write bare `' reviewer: queued`. Survey of all 27 W7 `.abas` artifacts:
  14 use this prose variant, 13 use bare `queued` — a wave-lane convention
  split, not an unjustified single-cell deviation. The token still declares
  queued status and does not self-accept; ABA-24(1) is satisfied in substance.
- **F-2 (class 1, observation — no action required):** catalogue row CC-0058
  records Script purpose "Minting + spending", while the pinned tree contains
  only the spending validator. The artifact discloses the tree survey
  (.abas:63-66) and I verified no mint policy exists anywhere in the pinned
  tree (grep over all .ak files), so the subject selection (spending) is forced
  by the source of record and nothing was silently dropped; LIMITATIONS.md's
  adabasic section does not repeat the point, which is acceptable since no gap
  exists — recorded here for the controller's unit reconciliation (all five
  unit languages chose purpose spending per SOURCE.md, so the unit tells one
  policy story).
- **F-3 (class 4, note):** SOURCE.md's "5/5 provenance_ok" lane-re-verification
  process claim is not independently evidenced in the repo; underlying
  provenance facts all verify (F-3 does not affect the verdict).

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` artifact → 5dfc1b68d689aea3ebfc4dfd7551834d28d82c40b61f4ddd1892f7be8f5175ac (matches ask).
2. `shasum -a 256` corpus source → 866dd6153829c1b608ca96b30268579107555d754fcca2f6563b2362fdea0d80 (matches pin).
3. Read bridge.ak in full; audited every line citation used in the artifact header (:6-26, :10, :13, :14, :17, :20, :23-25, :28-30 — all exact).
4. Read lib/bridge/types.ak; shapes and :3-5/:8-10 ranges exact.
5. `ls` repo root + validators/; `grep -rn "validator\|mint" --include="*.ak"` and `find . -name "*.ak"` over the pinned tree → one validator, no mint policy.
6. Read .corpus-provenance.json (license_files: []); `ls licenses/AdaSouls/cardano-evm-bridge/` → empty.
7. Catalogue row lookup: grep CC-0058 in catalogue/tables/contract_catalogue.{csv,jsonl}.
8. `shasum -a 256` locked fixture → 964b9604… (matches style-guide pin); read fixture.
9. Read sections/adabasic.md in full (ABA-01..ABA-24).
10. Read precedent artifacts CU-148, CU-141, CU-063 (.abas) in full; confirmed their review dossiers exist (w5-r1, w4-r1).
11. Extracted full LD-A3 and LD-A4 acceptance_rule texts from phase8-action-ledger.json (actions[12], actions[13]).
12. Parse reproduction: `_build/install/default/bin/adabasic parse examples/…/CU-058-…abas` → exit 1, `[ABAS-E2101] … :69:1: TARGET requires a dotted target name` (matches VERIFICATION.md).
13. Parse of the locked fixture with the same binary → exit 1, `[ABAS-E2101] … family_vesting_claim.abas:2:1` (identical rejection class).
14. Reviewer-token survey across the 27 W7 `.abas` artifacts (grep + uniq -c).
15. Byte hygiene: 0 tab lines, 0 trailing-whitespace lines, final byte 0a, 83 lines; code block lines 68-83 inspected verbatim.

## What I did NOT check

- Did not run `dune build`/`make` (prohibited by the ask); the parse gate used
  the existing `_build/install/default/bin/adabasic` snapshot (symlink to
  src/adabasic/adabasic_main.exe; no src/adabasic files appear modified in git
  status, and the diagnostic matches VERIFICATION.md's record exactly).
- Did not read or write any campaign ledger (coverage.jsonl, units.jsonl,
  review-log.jsonl, campaign.lock.json, catalogue-map.jsonl, STATUS.md);
  precedent acceptance is taken from the ask's statement plus dossier
  existence, not from the ledgers.
- Did not audit the lane's internal grep/awk checklist claims (LIMITATIONS
  bullet 6) — I verified the forms independently instead.
- Did not review the sibling-language cells (cabol/pascard/karda/cardalog) of
  this unit — out of scope for this cell; unit-level posture (all spending,
  cabol strictly stronger by expressibility) read from SOURCE.md/LIMITATIONS.md
  only, as a reconciliation context.
- Did not execute any corpus code (corpus root read-only; text reads only).
- Could not independently verify SOURCE.md's "5/5 provenance_ok" process claim
  (see F-3).

## Verdict

ACCEPT — zero blocking findings across all six rubric classes. With
a6_confirmed = true and the pre-lock route rejecting on the fixture's own
TARGET spelling, the artifact may be recorded accepted-pending-route per the
ask's ACCEPT definition. No revise round is needed.
