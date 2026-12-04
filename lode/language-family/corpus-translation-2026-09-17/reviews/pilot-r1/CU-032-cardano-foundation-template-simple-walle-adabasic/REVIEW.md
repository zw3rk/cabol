# REVIEW — CU-032-cardano-foundation-template-simple-walle × adabasic (pilot-r1)

**VERDICT: ACCEPT** — zero blocking findings in all six rubric classes.
**a6_confirmed: true** — every locked-surface form used is authority-sanctioned, and
the pre-lock route's rejection is reproduced below and logged in VERIFICATION.md.
Per rubric §5 / plan A6 the controller may record this artifact
**accepted-pending-route** (route exits nonzero on the locked `TARGET PlutusV3`
spelling; the locked fixture itself fails identically — see Class 6).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.abas`
- Artifact sha256 (verified this review): `cc3d6651c082b3c7d6f8b4c1fa2138be8f87c3abfb957b9d99c6f910fd238a3d` — matches the review ask.
- Corpus source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/fullstack/scalus/SimpleWalletTransactions.scala`
- Source sha256 (verified this review): `689b3c2f93c969dc9a0f3bcb22247c55b529adfa6fb2a1a5482a708837f5e359` — matches header, SOURCE.md, the ask, and corpus manifest row CF-0003757.
- Corpus row: CC-0032, "Cardano Foundation template — Simple wallet (Scalus)", Wallet / authorization, catalogue "Script purpose: Spending", license MIT.

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning
xhigh; date 2026-09-22; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (confirmed present in this repo:
`git cat-file -t 2c2700dcc…` → `commit`, "review(stage0): accept finite R4 exit
correction"); pilot review round 1 (campaign plan T-14). Reviewer is not the
author; the translator self-report was never consulted (bias control, plan §9 —
SOURCE.md/LIMITATIONS.md were audited as claims, credited as no proof).

## Class 1 — Fidelity (blocking): PASS, no findings

Source read in full (89 lines). It contains **no Plutus validator**:
`SimpleWalletTransactions` (lines 15–47) is an off-chain `TxBuilder` over a
plain pubkey address (docstring lines 7–14: "No Plutus contract is required");
`MultiSigWallet` (lines 55–88) carries the only on-chain artifact — a native
`Script.Native(Timelock.MOf(required, owners.map(Timelock.Signature(_))))`
(lines 58–59) used as the wallet address's payment credential
(`ShelleyPaymentPart.Script(policy.scriptHash)`, lines 62–66). The whole
on-chain policy is therefore: any `required` of the `owners` must sign; no
datum, no deadline, no amount bound, no redeemer choice.

Traceability of every policy-bearing element:

| Source element | Where traceable |
|---|---|
| m-of-n rule "any `required` of the `owners` must sign" (Scala:51–52,57–59) | artifact comment `.abas:28–30` verbatim in substance; LIMITATIONS.md adabasic bullets 2–5 |
| native Timelock script, not Plutus (Scala:49–59) | `.abas:25–28,38–40`; LIMITATIONS.md bullet 2 |
| script as payment credential / address from script hash (Scala:61–66) | `.abas:26–28` ("used as the wallet address's payment credential") |
| owners/required are constructor parameters, no datum (Scala:55) | `.abas:32–34`; LIMITATIONS.md bullet 4 |
| pubkey-wallet leg has no contract (Scala:7–14) | `.abas:20–25` (explicitly: "no validator is written for that half"); LIMITATIONS.md bullet 1 |
| transfer/withdrawAll off-chain mechanics: amount, recipient, change, UTxO spend, signing (Scala:21–46, 72–87) | `.abas:21–23`; LIMITATIONS.md bullet 1 ("off-chain tx parameters, not on-chain policy") |
| no time/value/redeemer policy anywhere in source | `.abas:29–30`; nothing invented in the artifact |

Gap analysis in the artifact (`.abas:31–40`) is correct against the
authorities: no validator-parameter declaration and no sanctioned
payment-key-hash constant spelling (ABA-16, ABA-20 gap table row
"Constants and any key-hash/bytestring literal spelling — open decision,
FAM-2"); no loop (ABA-13) and no AND/OR threshold combination (ABA-20 gap
table row "Boolean AND/OR combinations (threshold logic) — unattested"); no
native-script spelling, only Plutus `VALIDATOR` + `SPENDING CONTEXT` (ABA-20
gap table row 1: only `SPENDING CONTEXT` is sanctioned, LD-A3).

Semantic deviation — fail-closed: the source script accepts when m-of-n sign;
the artifact always rejects (`.abas:42–44`). This is **recorded, not silent**:
LIMITATIONS.md adabasic bullet 3 discloses it verbatim ("this artifact always
rejects — fail-closed chosen over accepting an unproven spend") with precedent
citation CU-029/CU-005 — precedent verified real:
`CU-029…abas:32 REJECT "receiver-parameter signature gate not expressible on
locked surface"` and `CU-005…abas:36,38 REJECT "bid policy is not enforceable
on this surface" / "withdraw path is intentionally disabled"` (grep output
this review). Fail-closed never accepts a spend the source would reject; the
alternative (approximating m-of-n) would require syntax ABA-20 forbids
inventing. Per the review ask, the recording is judged, not the gap: the
recording is complete and accurate.

Purpose never swapped (A9): catalogue row CC-0032 states "Script purpose:
Spending"; header `.abas:8` reads `purpose: spending`; the validator declares
`SPENDING CONTEXT Ctx` (`.abas:18`); both source flows authorize spends.

Translation-subject choice (multisig leg rendered as the validator; the
script-less pubkey leg produced no second validator) is disclosed in
LIMITATIONS.md "Lane uncertainties" with a sound rationale (adding a validator
for a leg the source states needs no contract would fabricate an on-chain
component). Accepted as an honest, recorded judgment call.

## Class 2 — Surface legality (blocking): PASS, no findings

The artifact's complete non-comment surface (extracted with
`grep -v "^\s*'" … | grep -v '^\s*$' | cat -A` — 7 lines, no tabs, LF endings):

```
CONTRACT FamilySimpleWallet
TARGET PlutusV3
VALIDATOR MultisigWallet
    SPENDING CONTEXT Ctx
    REJECT "m-of-n owner-signature policy is not expressible on this surface"
END VALIDATOR
END CONTRACT
```

Every form sanctioned:

- `CONTRACT … END CONTRACT` linear skeleton — ABA-01; locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas:1,15` (fixture sha256
  re-verified this review: `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
  matches the style guide's stated value).
- `TARGET PlutusV3` — ABA-03 (locked spelling; the dotted `Cardano.PlutusV3`
  is the listed DON'T); fixture:2; Phase 8 authority "AdaBasic LOCKED" block
  reproduces it (`PHASE8-DESIGN-ACTIONS.html:333`).
- No `USES` — optional in the ABA-01 skeleton (`USES`*); no datum is used and
  none was invented; recorded in LIMITATIONS.md bullet 6. Consistent with
  ABA-03's rule that datum types must come from real modules.
- `VALIDATOR MultisigWallet` + `SPENDING CONTEXT Ctx` — ABA-04; fixture:5–6;
  Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html:333–347` region, read this
  review: "VALIDATOR Claim declares one named entry. SPENDING CONTEXT Ctx
  binds the one raw ScriptContext argument and requires ScriptInfo
  constructor 1"). Unused `Ctx` binding is fine — the line is what fixes the
  purpose (LD-A3: the name has no ABI effect).
- `REJECT "<message>"` — ABA-06 (quoted message, plain form); sanctioned by
  the authority's supplemental example `REJECT "refund is unavailable"`
  (`PHASE8-DESIGN-ACTIONS.html:757`, grep hit this review).
- Explicit termination, no fall-off — ABA-05; LD-A4 "The compiler never
  manufactures a branch" (phrase grep-verified present in the authority).
- Comments: apostrophe-only (`.abas:1–12,20–43`); awk/grep audit found no
  tab, no trailing whitespace, no `REM`/`*>`/`//`/`%`/`{`/`(*` forms —
  ABA-02/ABA-18, LD-A3.

No invented syntax, no pre-lock/locked mixing (no `WITH`, no
`TRANSACTION_*` builtins, no `MATCH/WHEN`, no dotted TARGET) — ABA-19. No
cross-language leakage, no pseudo-imports, no embedded UPLC (A7). An
always-`REJECT` body is a legal composition of sanctioned statements (ABA-05
names `REJECT` a termination; nothing requires an `ACCEPT` path) and matches
the CU-029 pilot shape (`.abas:14–34`, read this review).

Route behavior was **not** used as the legality test, per the ask: A3 was
judged by sanction (above), and the nonzero exit is treated under Class 6.

## Class 3 — Idiomaticity (quality): PASS, no findings

- Naming (ABA-17): `CONTRACT Family<Unit><Phrase>` PascalCase
  (`FamilySimpleWallet`, mirroring fixture `FamilyVestingClaim`); PascalCase
  validator name; short `Ctx`; keywords UPPERCASE throughout.
- Layout (ABA-18): four-space indent per level, one statement per line,
  apostrophe comments, no tabs (verified mechanically, Class 2).
- Rationale comment where intent is not obvious (ABA-10 spirit): the 24-line
  block `.abas:20–43` documents the source's actual policy, the four distinct
  expressibility gaps, and the fail-closed decision — proportionate for an
  artifact whose entire body is a deviation, and consistent with the sibling
  CU-029 pilot artifact's shape.
- Reads like the locked fixture with the policy statements replaced by the
  documented gap; no non-idiomatic-but-legal construct to cite.

Non-blocking observation (no rewrite demanded): validator name
`MultisigWallet` normalizes the source class casing `MultiSigWallet`
(Scala:55) to single-capital PascalCase. ABA-17 requires only a PascalCase
role name and LD-A3 gives validator names no ABI effect; this is within
convention.

## Class 4 — Honesty (blocking): PASS, no findings

Every testable claim in SOURCE.md and LIMITATIONS.md (adabasic sections) was
audited against reality; none is credited as proof:

- SOURCE.md row data (id CC-0032, name, category Wallet/authorization, repo,
  pin, path, sha256, license MIT, base commit, date) — matches the corpus
  catalogue row for CC-0032 (read this review from
  `…/cardano-smart-contract-corpus-2026-08-29/catalogue/tables` extract),
  corpus manifest row CF-0003757 (repo URL, commit_sha, source_path, sha256 —
  all matching), the repo's own `LICENSE` ("MIT License / Copyright (c) 2025
  Cardano Foundation"), and the review ask's row data.
- LIMITATIONS.md bullets 1–6 — each verified in Class 1/2 above against the
  source file and the style authorities; no overstated fidelity claim exists
  anywhere in the adabasic sections (no semantic-equivalence claim is made;
  the deviation is disclosed as a deviation).
- "Parse route not run per ask (controller verifies)" (LIMITATIONS.md bullet
  7) is consistent, not contradictory, with VERIFICATION.md recording a
  controller-run gate: the authoring lane did not run it; the controller did
  (commit `be17e1b92` "… mechanical gates run"). The lane-uncertainties
  paragraph says the same.
- No fake verification data: the recorded diagnostic was independently
  reproduced character-for-character (Class 6).
- `reviewer: queued` in the header is correct — this is the artifact's first
  review round (no earlier reviewer id to append; per the ask).

## Class 5 — License/provenance (blocking): PASS, no findings

Header block `.abas:1–12` carries every A1 field demanded by the ask:
unit-id, corpus-row (CC-0032), source-repo (cardano-foundation/cardano-templates),
source-commit (full 40-hex pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`),
source-path, source-sha256 (independently verified against the actual corpus
file and manifest CF-0003757), license MIT (A8 clean — not GPL/AGPL; repo
LICENSE file read), purpose spending (matches catalogue "Script purpose:
Spending"), base-commit `2c2700dcc…` (matches the ask; commit confirmed in
repo), date 2026-09-22, lane `pilot-cc-0032-adabasic`, reviewer `queued`
(correct per the ask for a first-round artifact). SOURCE.md mirrors all of it.

Non-blocking observation: header keys use the campaign's lowercase spelling
(`unit-id:`, `base-commit:`, …) rather than ABA-02's illustrative
capitalization (`Unit-ID:`, `Campaign-Base:`, …). ABA-02 states the keys are
"campaign metadata convention …, not language syntax", the spelling is
identical to the sibling pilot artifacts (CU-029 header, read this review),
and every datum the ask enumerates is present. No correction demanded.

## Class 6 — Parse evidence (blocking): PASS, no findings; A6 confirmed

VERIFICATION.md (adabasic section) records: command
`dune exec adabasic -- parse <artifact>` (via
`_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line.

Reproduced independently this review, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

- Exit code and diagnostic (file:line:col, code ABAS-E2101, message) match
  the recorded entry exactly; position 15:1 is the artifact's
  `TARGET PlutusV3` line.
- The recorded copy in VERIFICATION.md is truncated by one character
  ("…target nam"); the same fixed-width truncation pattern appears in the
  cabol/pascard entries of the same file. Recording quirk of the controller's
  gate script, not fabricated data — the recorded prefix matches my
  reproduced output verbatim. Non-blocking observation.
- **The rejection stems from a sanctioned locked form, not a defect.** The
  pre-lock route demands the dotted spelling `Cardano.PlutusV3`, which
  ABA-03 lists as a DON'T. Corroborated by running the route against the
  locked fixture itself:

```
$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
FIXTURE_EXIT=1
```

  The locked fixture fails identically at its own `TARGET PlutusV3` line —
  exactly the base-commit behavior the style guide and the ask describe.
  Weakening the artifact to satisfy the pre-lock route is forbidden (rubric
  §5, ABA-03, HARNESS surface-baseline caveat).

**A6 determination: a6_confirmed = true** — (a) every locked-surface form the
artifact uses is fixture/Phase-8/style-guide sanctioned (Class 2 line-by-line),
and (b) the parse failure is reproduced above and logged in VERIFICATION.md.

## Checks run (this review, all executed 2026-09-22 from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `cc3d6651…8a3d` (matches ask).
2. `shasum -a 256` on the corpus source file → `689b3c2f…e359` (matches ask/header/SOURCE.md).
3. Read the corpus source in full (89 lines) — never executed.
4. Read the artifact in full (47 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. Read REVIEW-RUBRIC.md and `sections/adabasic.md` in full; read the locked fixture; `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…49d9` (matches style-guide claim).
6. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, ABAS-E2101 at 15:1 (reproduces VERIFICATION.md).
7. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, same diagnostic at 2:1 (A6 corroboration).
8. Grep of `PHASE8-DESIGN-ACTIONS.html`: "AdaBasic LOCKED" fixture block with `TARGET PlutusV3`/`SPENDING CONTEXT Ctx` (lines ~333–347 read), `REJECT "refund is unavailable"` (line 757), "never manufactures" (1 hit), "never hashes a label" (1 hit).
9. Grep of CU-029/CU-005 adabasic artifacts → fail-closed REJECT precedent confirmed (CU-029:32; CU-005:36,38,53); read CU-029 artifact in full for shape/header-convention comparison.
10. awk/grep/`cat -A` whitespace-and-comment-form audit of the artifact: no tabs, no trailing whitespace, apostrophe-only comments, ASCII, LF, trailing newline, 7 non-comment lines.
11. Corpus manifest `contract-files.jsonl` row CF-0003757 (repo URL, commit, path, sha256) and catalogue row CC-0032 (name, category, "Script purpose: Spending") read from the corpus snapshot.
12. Corpus repo `LICENSE` head → "MIT License / Copyright (c) 2025 Cardano Foundation".
13. `git cat-file -t 2c2700dcc…` → `commit`; `git log --oneline -1 -- <unit dir>` → `be17e1b92`; `git status --porcelain <unit dir>` → clean.
14. `mkdir -p` of this dossier directory (only write action besides REVIEW.md/SHA256SUMS).

## What was NOT checked

- No compile/UPLC generation/semantic-equivalence testing: the route rejects
  at parse (pre-lock), and `dune build`/`make` were forbidden by the ask. No
  equivalence claim is made or required at this stage.
- Sibling-language artifacts of this unit (.cabol/.clog/.karda/.pascard) were
  not reviewed; their LIMITATIONS sections were read only as context, not
  scored, and their VERIFICATION entries were not reproduced.
- The upstream GitHub repository was not fetched; provenance was verified
  against the local hash-matched corpus snapshot and its manifest.
- The drift gate `scripts/test/family/check_locked_fc01_sources.py` was not
  re-run; instead the fixture's sha256 was verified directly (check 5).
- The catalogue `.xlsx` was not opened; the JSON table extract was used.
- Campaign ledgers (units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md,
  catalogue-map.jsonl) were not read or touched — hard law.
- The route binary's provenance beyond its installed path was not verified
  (no rebuild allowed); it exhibits exactly the documented base-commit
  behavior on the locked fixture.

## Findings summary

Blocking findings: **none** in classes 1–6.
Non-blocking observations (no corrections demanded):
(O1) VERIFICATION.md diagnostics are fixed-width-truncated by the controller's
gate script (adabasic entry drops the final "e"); reproduced prefix matches.
(O2) Header key spelling follows the campaign lowercase convention rather than
ABA-02's illustrative capitalization; ABA-02 defers keys to campaign
convention; all A1 data present. (O3) `MultisigWallet` normalizes source
class casing `MultiSigWallet`; within ABA-17/LD-A3.

**Verdict: ACCEPT. Record as accepted-pending-route (a6_confirmed=true).**
