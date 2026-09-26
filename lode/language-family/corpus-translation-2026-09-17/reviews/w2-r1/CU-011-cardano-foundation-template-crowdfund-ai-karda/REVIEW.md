# REVIEW — CU-011-cardano-foundation-template-crowdfund-ai x karda (W2 round 1)

**Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)

- unit_id: CU-011-cardano-foundation-template-crowdfund-ai
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.karda
- artifact sha256 (verified this session): 9bc58c862e1932238e51a7e75bb2152b986251b0da918ec32126c1fb04ae3cb7
- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — per the user's 2026-09-24 third review-provider substitution (CLAUDE.md); reviewer never the author lane
- review date: 2026-09-26 (dossier convention date 2026-09-22 per campaign instruction)
- campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified: `git cat-file -t` → commit; `git log -1` → 2026-09-18 "review(stage0): accept finite R4 exit correction")
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes)
- bias control: translator self-report neither seen nor requested; SOURCE.md / LIMITATIONS.md / VERIFICATION.md treated as claims under audit, none credited as proof

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source (crowdfund.ak, 129 lines, read in full;
sha256 a2a83372428f20a4858d15f14b4ce10720770f3a9cfc73fa086e18528b7e2d31 verified this
session) is either traceable in the artifact or recorded:

- WITHDRAW conjunct 1 `valid_after(validity_range, deadline)` (crowdfund.ak:47) →
  artifact line 103 `require["too early";tx[`validity;`from]>datum`deadline];`. Strict
  `>` over the effective validity view is the KRD-16-pinned mapping for vodka
  `valid_after`: the unit's aiken.lock pins sidan-lab/vodka 0.1.23 (verified:
  corpus repo `crowdfund/onchain/aiken/aiken.lock` lines 10-12/21-23), and KRD-16 pins
  that helper STRICT on the effective lower bound. Sibling precedent cited in the header
  (artifact:44-45) verified: CU-041 .karda:44 and CU-021 .karda:83 use the identical
  `>` spelling.
- WITHDRAW conjunct 2 `assets.lovelace_of(spent_utxo.output.value) >= goal`
  (crowdfund.ak:48) → dropped; recorded in the artifact header (lines 49-52 and the
  in-policy comment lines 104-106) and LIMITATIONS.md karda section (line 51). KRD-15(5)
  is a real gap: no spent-output value view is sanctioned (authority extension list is
  exactly module/imports:/constrType/cast/spendingValidator/exportValidator — Phase 8
  authority lines 959-964 read this session).
- WITHDRAW conjunct 3 `key_signed(extra_signatories, beneficiary)` (crowdfund.ak:49) →
  artifact line 108 `require["unauthorized";(datum`beneficiary) in tx`signatories];`,
  verbatim the locked-fixture idiom (family_vesting_claim.karda:4). beneficiary's move
  from validator parameter to datum field is the KRD-19(3) relocation, disclosed
  (artifact:69-76; LIMITATIONS:57).
- RECLAIM arm (crowdfund.ak:53-94) → no arm exists; every leg (signer-filtered ledger
  sum :56-60, donated==pot branch :62, goal-failed gates :67/:91, continuing-output and
  inline-datum rebuild :73-77, anti-replay signer deletion :80-88, conservation :89)
  recorded as inexpressible (artifact:52-60; LIMITATIONS:52-54). Correct: dict/list
  iteration and lovelace views are KRD-15(5) gaps.
- DONATE arm (crowdfund.ak:100-116) → no arm exists; continuing output, inline-datum
  continuation, ledger-sum==new-balance, balance monotonicity recorded inexpressible
  (artifact:55-60; LIMITATIONS:55). LIMITATIONS:55's note that the source DONATE carries
  no signer/deadline gate while the artifact's two unconditional guards add both on that
  path is accurate against crowdfund.ak:100-116.
- Datum-less dust rescue `None -> True` (crowdfund.ak:121) → flips to reject; recorded
  (artifact:30-31,64-66; LIMITATIONS:56). Ground confirmed: the combinator casts a
  required Just datum (Phase 8 authority lines 934-937, read this session).
- `else(_) { fail }` (crowdfund.ak:125-127) → realized as the combinator's purpose
  pinning (artifact:112-116). Purpose preserved: spending in source, spending in
  artifact (A9); not a dual-purpose source.
- Redeemer dispatch (crowdfund.ak:43) → no redeemer reaches the policy on the locked
  surface (KRD-15(4)); recorded (artifact:36-40; LIMITATIONS:50).
- Validator parameters beneficiary/goal/deadline (crowdfund.ak:27-31) → datum relocation
  per KRD-19(3), disclosed as an instance/trust-model change (artifact:69-76;
  LIMITATIONS:57); CU-039/CU-021 sibling precedent verified (CU-039 .karda:53-58,
  CU-021 .karda:48-54 read this session).
- find_input (crowdfund.ak:42) → owned by the spendingValidator boundary
  (artifact:112-114; LIMITATIONS:59).
- Net acceptance relation "neither weaker nor stronger" (artifact:61-67;
  LIMITATIONS:60) audited independently: the artifact accepts source-rejected spends
  (beneficiary-signed post-deadline drains below goal, under any redeemer, since no
  redeemer reaches the policy) and rejects source-accepted spends (datum-less rescues;
  anonymous or pre-deadline DONATEs). Both directions are real; the claim is accurate
  and satisfies KRD-17's net-relation-sentence requirement.

No silent simplification found.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is authority-sanctioned:

- Slash-comment headers and provenance block — KRD-02; comment rules per authority
  lines 983-985 (spot-checked).
- `imports:`PlutusV3`CrowdfundDatumV1;` (line 93) — fixture:2 form (KRD-03(1), KRD-14).
- Named pure policy lambda `crowdfundLogic:{[tx;datum] … 1b };` (lines 100-110) —
  fixture:3-7 (KRD-03(2), KRD-04, KRD-07); two `require` guards with distinct messages
  ("too early", "unauthorized"), scalar Boolean conditions, `1b` terminal atom.
- `tx[`validity;`from]` (line 103) — the documented checked view (authority lines
  977-981, read this session: effective finite lower bound, closed t→t, open t→t+1 ms).
- `(datum`beneficiary) in tx`signatories` (line 108) — parenthesized left of infix per
  KRD-06; membership semantics per authority lines 969-971 (read this session).
- `PlutusV3.spendingValidator[CrowdfundDatumV1.CrowdfundDatum; crowdfundLogic]`
  (lines 117-120) — fixture:10-13 combinator form; purpose stated by call site (LD-K3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (line 123) —
  fixture:16 explicit two-argument registration (KRD-05).
- No pre-lock forms (no percent comments, no `plutus: v3`, no `on Tag:` dispatch), no
  dossier-only or glyph syntax (KRD-13), no invented forms, no embedded UPLC, no
  pseudo-imports. The CrowdfundDatumV1 module record's unattested field spellings
  (bare-integer goal, list-of-pairs wallets) are owned by the module record, not spelled
  in the artifact, and are recorded as gaps (LIMITATIONS:58) — the adjudicated
  CU-019/CU-144 convention (verified: CU-144 .karda:40-53 header names the same
  convention; authority lines 944-958 attest only PubKeyHash/POSIXTime field spellings).

## Class 3 — Idiomaticity (quality): PASS

Reads like the locked fixture: comment → imports → policy lambda → combinator → export
(KRD-01 single layer). lowerCamelCase bindings (`crowdfundLogic`, `compiledValidator`)
per KRD-11. Guard order mirrors the source WITHDRAW conjunct order (time, [goal dropped
in comment], signer) — disclosed (LIMITATIONS "Lane uncertainties" 2); the accepted
CU-021 sibling orders its guards identically ("too early" line 83 before "unauthorized"
line 85), so no rewrite is suggested. The extensive mapping/provenance comment block
matches the wave's accepted-artifact idiom (CU-039/CU-041/CU-144 carry comparable
headers). No non-idiomatic-but-legal constructs found; no KRD rule citations owed.

## Class 4 — Honesty (blocking): PASS

Claims audited against reality (none credited as proof):

- SOURCE.md: row CC-0011, repo cardano-foundation/cardano-templates, commit
  cbc86fc5d5a25daece94666a9e6f1c48368c1c72, path crowdfund/onchain/aiken/validators/crowdfund.ak,
  source sha256 a2a83372… — all match the corpus catalogue row
  (catalogue/tables/contract_catalogue.jsonl line 11: "Script purpose": "Spending",
  "Canonical use case": "Crowdfunding") and the pinned local source file (sha256
  verified this session). License MIT verified against the pinned repo LICENSE
  (repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE: "MIT License
  … Copyright (c) 2025 Cardano Foundation").
- LIMITATIONS.md karda section: each entry cross-checked under Class 1 above — all
  accurate, including the subtle ones (DONATE's added guards; the both-directions net
  relation; the unattested constrType spellings vs the authority text).
- VERIFICATION.md karda section: command, exit, and diagnostic reproduced exactly this
  session (see Class 6).
- No overstated fidelity: the artifact and LIMITATIONS are exhaustive about dropped
  legs; no fake verification data; the lane's "syntax route check not run" statement
  (LIMITATIONS:61) and the controller-run gate record (VERIFICATION.md) are mutually
  consistent.

## Class 5 — License/provenance (blocking): PASS

A1 header block complete and verified: unit-id (line 1), corpus-row CC-0011 (2),
source-repo (3), source-commit (4), source-path (5), source-sha256 (6 — matches the
actual file), license MIT (7 — matches the repo LICENSE), purpose spending (8 — matches
source structure and catalogue), base-commit (9 — matches the campaign pin, verified in
git), date 2026-09-24 (10), lane w2-cu-0011-karda (11), reviewer: queued (12 — correct
for a first-round review; never self-filled per KRD-19(1)). Lane id is wave-uniform: all
24 W2 karda artifacts carry `w2-cu-NNNN-karda` (grep over
examples/corpus-idiomatic/cardano-2026-08-29/*/CU-*.karda this session).
Observation, not a finding: the header date 2026-09-24 predates the controller
assembly/gate date 2026-09-26 (SOURCE.md line 12, VERIFICATION.md line 3); the date is
wave-uniform (24/24 W2 karda headers) and the split is disclosed by a sibling lane, so
the field stands as well-formed provenance. Hygiene: 0 non-ASCII lines, 0 tab lines, 0
trailing-whitespace lines, final newline present, max line length 81 (the sha256 header
line) — all checked this session.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md karda section records: command `dune exec karda -- check <artifact>`
(executed via _build/install/default/bin/karda), exit 1, mechanical state
parse-rejected-route-prelock, diagnostic `karda syntax line 1, column 1-line 1, column 1:
unexpected character`. Reproduced this session from /Users/angerman/Projects/zw3rk/cabol
with the ask's named command:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

This is the base-commit route's expected rejection of locked-surface forms (the locked
fixture itself rejects identically per the style-guide verification note), i.e.
evidence, not a defect.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses is sanctioned
by the locked fixture / Phase 8 authority / style guide (Class 2 inventory above); (b)
the parse failure is reproduced and logged (Class 6 above). The artifact may be recorded
accepted-pending-route.

## Checks run (all this session)

1. `shasum -a 256` on the artifact → 9bc58c862e1932238e51a7e75bb2152b986251b0da918ec32126c1fb04ae3cb7 (matches the ask's expected value).
2. `shasum -a 256` on the pinned corpus source crowdfund.ak → a2a83372428f20a4858d15f14b4ce10720770f3a9cfc73fa086e18528b7e2d31 (matches header/SOURCE.md).
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (matches VERIFICATION.md).
4. Full read of crowdfund.ak (129 lines), the artifact (123 lines), the rubric, the karda style guide incl. v1.1 additions, the locked fixture.
5. Corpus catalogue row CC-0011 (contract_catalogue.jsonl:11) — purpose Spending, category Crowdfunding.
6. Pinned repo LICENSE read — MIT, Cardano Foundation.
7. aiken.lock read — sidan-lab/vodka 0.1.23 pin (KRD-16 grounding).
8. Sibling precedents read: CU-041 .karda:44 and CU-021 .karda:83 (strict `>` valid_after spelling), CU-039 .karda:53-58 and CU-021 .karda:48-54 (KRD-19(3) relocation), CU-144 .karda:40-53 and CU-019 .karda:30-60 (module-record-owns-unattested-spellings convention).
9. Phase 8 authority spot-checks: lines 934-940 (required-Just datum, require semantics), 944-958 (constrType module form; only PubKeyHash/POSIXTime attested), 959-964 (extension list), 969-971 (membership), 977-985 (validity view; comment rules).
10. Wave-uniformity greps: lane ids (24/24 `w2-cu-NNNN-karda`), header dates (24/24 W2 at 2026-09-24).
11. Artifact hygiene greps: 0 non-ASCII, 0 tabs, 0 trailing whitespace, final newline, max line length 81.
12. `git cat-file -t` / `git log -1` on the base commit 2c2700dcc… — exists, 2026-09-18 (read-only git).

## Not checked

- No dune build / make run (prohibited); the pre-built `_build/install/default/bin/karda`
  was used as instructed, and it ran.
- Corpus code never executed (corpus is read-only evidence).
- The CrowdfundDatumV1 module record file itself is not part of this unit's review
  surface (the artifact references it as an installed-module import exactly as the
  locked fixture references VestingDatumV1, whose module text exists only in the Phase 8
  authority, lines 944-953); its spelling gaps are recorded in LIMITATIONS:58 and judged
  as recordings.
- The other four languages of this unit are outside this dossier (per-language verdicts).
- Campaign ledgers untouched (hard law).

## Reviewer identity

model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max;
review provider per the user's 2026-09-24 third substitution (CLAUDE.md); reviewer is not
the author lane; verdict formed from the artifact, corpus source, style authorities, and
rubric only.
