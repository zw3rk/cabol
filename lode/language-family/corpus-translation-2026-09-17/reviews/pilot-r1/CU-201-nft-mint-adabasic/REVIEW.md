# REVIEW — CU-201-nft-mint × adabasic

**VERDICT: ACCEPT** (recordable as `accepted-pending-route`: the pre-lock route
rejects the locked-surface artifact at the campaign base; a6_confirmed = true)

- unit_id: CU-201-nft-mint
- language: adabasic
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.abas`
- artifact sha256 (verified this review): `a92c0ea5810c65ab02216d753f063d9e57cb18866b63582c08c71195d57203e6` — matches the ask's expected value
- corpus row: CC-0201 (NFT mint), category NFT minting, script purpose Minting, license MIT
- review round: pilot review round 1 (campaign plan T-14); no earlier review round for this artifact
- campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present in this repo: `git cat-file -t` → `commit`)

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh
- Date: 2026-09-22
- Role: independent senior reviewer (campaign plan T-14, pilot review round 1);
  reviewer is not the author; translator self-report not in repo, not requested,
  not reconstructed. SOURCE.md / LIMITATIONS.md treated as controller-assembled
  claims: every testable claim audited below, none credited as proof.

## Artifact summary

The source (`nft.hl`, Helios, `minting nft`) is a one-shot UTxO-bound NFT
minting policy: accept iff (1) `tx.minted` equals exactly one token of
`AssetClass(current minting policy hash, "")` and (2) some input spends the
fixed authority UTxO `TxOutputId(TxId(#abc123), 0)`; the redeemer
(`enum Redeemer { Init }`) is discarded (`main(_, ctx)`).

The artifact is a locked-surface fail-closed record: `CONTRACT FamilyNftMint` /
`TARGET PlutusV3` / one `VALIDATOR MintNft` with the fixture's `SPENDING
CONTEXT Ctx` boundary, a 23-line apostrophe comment stating the owed policy and
every expressibility gap, and an unconditional
`REJECT "one-shot nft mint policy cannot be verified on this surface"`
(artifact:14–45). It declares no minting boundary, invents no syntax, and is
explicitly marked not deployable in place of the source policy (artifact:32–36).

---

## Class 1 — Fidelity (blocking): PASS

Full trace of every policy-bearing element of
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/helios-examples/186166e1a8df/nft/contracts/nft.hl`
(read in full, 28 lines; sha256 verified `aeb154b9…a110e3`, matches the ask's
expected value):

| Source element | Disposition | Evidence |
|---|---|---|
| `minting nft` purpose (nft.hl:1) | recorded purpose gap; header keeps source purpose | artifact:8 (`' purpose: minting`), artifact:20–21, 32–36; LIMITATIONS.md:9 |
| `enum Redeemer { Init }` (nft.hl:3–5), discarded via `main(_, …)` (nft.hl:13) | faithfully not translated — source has no redeemer branch; in-file type decls are pre-lock only | LIMITATIONS.md:14; verified against nft.hl:13 (`_` parameter) |
| `TX_ID: ByteArray = #abc123` (nft.hl:7) | recorded: no bytestring-literal spelling (open decision FAM-2/ABA-16); bytes preserved in prose | artifact:27 (`id #abc123`); LIMITATIONS.md:12 |
| `TxId::new(TX_ID)` (nft.hl:8), `TX_IDX = 0` (nft.hl:9), `TxOutputId::new` (nft.hl:10) | recorded: no TxId/TxOutputId spelling; index preserved in prose | artifact:27 (`at index 0`); LIMITATIONS.md:11 |
| `TN: String = ""` (nft.hl:11) | recorded: empty token name, no construction | artifact:24–25; LIMITATIONS.md:10 |
| `ctx.get_current_minting_policy_hash()` (nft.hl:15) | recorded: no current-policy-hash projection | artifact:24, 37–38; LIMITATIONS.md:10 |
| `AssetClass::new(mph, TN.encode_utf8())` (nft.hl:17–20) | recorded: no asset-class/value construction | artifact:38–39; LIMITATIONS.md:10 |
| `tx.minted` (nft.hl:22) | recorded: no minted-value access | artifact:37; LIMITATIONS.md:10 |
| `value_minted == Value::new(tt_assetclass, 1)` (nft.hl:23) | recorded: no value equality; "exactly one token … and nothing else" reading matches whole-Value equality in source text | artifact:23–25; LIMITATIONS.md:10 |
| `&&` of the two conditions (nft.hl:23–27) | recorded: boolean combination unattested on locked surface (ABA-20 row "Boolean AND/OR combinations"); moot because each conjunct is separately inexpressible | LIMITATIONS.md:13 |
| `tx.inputs.any(input.output_id == outputId)` (nft.hl:24–27) | recorded: no transaction-input access (ABA-08) or iteration (ABA-13) | artifact:26–28, 40; LIMITATIONS.md:11 |
| `.trace("NFT1: ")` / `.trace("NFT2: ")` (nft.hl:23, 25) | recorded drop: diagnostics with no policy effect; removal changes no acceptance semantics (verified: trace wraps the comparison results only) | artifact:29–30; LIMITATIONS.md:15 |

No silent simplification: every source element is either stated in the
artifact's comment block or recorded in LIMITATIONS.md with the source line
range. The artifact is strictly more rejecting than the source (unconditional
REJECT), which is the safe direction, and it is explicitly labeled a
"fail-closed record of the owed policy, not a rewrite of it" that "must not be
deployed as a spending validator in its place" (artifact:33–36).

**Purpose-swap judgment (the lane's flagged decision, LIMITATIONS.md:18):**
confirmed acceptable. The rubric's fidelity law says to judge the recording,
not the gap. Here: (a) the style guide's sanctioned handling of exactly this
case is "Record purpose gap; never write `MINTING CONTEXT …` by analogy"
(`sections/adabasic.md:288`, ABA-20 purpose table) — the artifact complies;
(b) a validator-less contract file is ungrammatical (`validator_decl+`,
dossier `lode/language-family/dossier/08-ADABASIC-LANGUAGE-PLAN.md:118–125`
grammar sketch — claim at LIMITATIONS.md:9 audited and accurate), so some
validator shape is unavoidable; (c) LD-A3 fixes `SPENDING CONTEXT` as
"require the Spending ScriptInfo constructor" and "a wrong purpose rejects at
SPENDING CONTEXT" (PHASE8-DESIGN-ACTIONS.html, LD-A3 section) — the artifact
can therefore never execute as a minting policy, and as a spending validator
it rejects everything, so it cannot admit any transaction the source would
reject; (d) the header states the source's true purpose (`purpose: minting`,
artifact:8) and both the in-source comment and LIMITATIONS.md:9 carry the
non-deployable disclaimer. This is an honestly recorded expressibility gap,
not a laundered purpose swap. The karda lane's opposite disposition (no
exported entry) rests on karda's ability to leave logic unexported; adabasic's
`validator_decl+` grammar does not offer that shape.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact, checked against the sanction tiers
(`sections/adabasic.md` "Evidence tiers"):

| Form (artifact line) | Sanction |
|---|---|
| `' key: value` apostrophe header block (1–12) | LD-A3: "AdaBasic comments start with apostrophe or REM"; ABA-02 |
| `CONTRACT FamilyNftMint` (14) | fixture `test/family/locked_fc01/family_vesting_claim.abas:1`; ABA-01, ABA-17 |
| `TARGET PlutusV3` (15) | fixture:2 verbatim; ABA-03; LD-A3 table row 1 |
| no `USES` (skeleton `USES`*) | ABA-01; sibling CU-084 same shape |
| `VALIDATOR MintNft` (17) | fixture:5; ABA-04; LD-A3: "Declare one named entry. The name has no effect on its purpose or ABI" |
| `SPENDING CONTEXT Ctx` (18) | fixture:6; ABA-04; LD-A3 table; the only purpose sanctioned (ABA-20) |
| apostrophe rationale comment, 4-space indent (20–42) | fixture:9; ABA-18 |
| `REJECT "one-shot nft mint policy cannot be verified on this surface"` (43) | LD-A4 supplemental example `REJECT "refund is unavailable"` (PHASE8-DESIGN-ACTIONS.html); ABA-06; pre-lock corroboration FC05 `examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas:25` |
| `END VALIDATOR` / `END CONTRACT` (44–45) | fixture:14–15 |

ABA-19 (one surface, no mixing): no pre-lock forms anywhere — no
`Cardano.PlutusV3`, no `WITH`, no `MATCH/WHEN`, no `TRANSACTION_*` builtins,
no `TYPE/ENUM/CONST`, no `FOR EACH`. No cross-language leakage (no `*>`,
Pascal, Prolog). A7: no embedded UPLC, no pseudo-imports, no host-language
code, no expected-answer tables. Locked fixture sha256 re-verified this
review: `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`
(matches the style guide's pin).

Route behavior was **not** used as the legality test (ask; HARNESS.md:45–61):
the base-commit route rejects even the locked fixture itself — reproduced
below — so A3 is judged by sanction only.

Note: dossier 08 §7's `validator_binding+` appears in a "working grammar
sketch" that is not one of the three sanction tiers (and whose own `TARGET
"Cardano.PlutusV3"` spelling is superseded by the fixture per ABA-03); the
fixture's normative validator shape (header → `SPENDING CONTEXT Ctx` →
statements → `END VALIDATOR`) is what the artifact follows. The unused `Ctx`
binding raises no legality issue: LD-A3 fixes its meaning as the boundary
declaration itself ("Renaming Ctx changes no semantics"), no rule requires its
use, and the sanctioned projections (`Ctx.Signers`, `Ctx.ValidityStart`) are
irrelevant to an unconditional REJECT.

## Class 3 — Idiomaticity (quality): PASS

- Naming per ABA-17: `CONTRACT Family<Unit><Phrase>` → `FamilyNftMint`;
  PascalCase role/action validator name `MintNft`; short context name `Ctx`;
  keywords UPPERCASE throughout.
- Layout per ABA-18: apostrophe comments, one statement per line, four-space
  body indent, no tabs/CRLF/trailing whitespace/non-ASCII (perl scan, zero
  hits), final newline present, 45 lines.
- Reads like the canonical set's fail-closed idiom: same shape as reviewed-
  pipeline sibling CU-084 (`CU-084-transaction-level-minting.abas:17–48`:
  `VALIDATOR … / SPENDING CONTEXT Ctx / rationale comment / REJECT "…"`) and
  consistent with CU-019's fail-closed REJECT arms; ABA-05 explicit
  termination honored (no fall-off, no manufactured success).
- The rationale comment states the source policy in policy order (minted-value
  condition, then authority-UTxO condition, then trace-label note) per the
  ABA-10 "linear readable requirements" spirit, adapted to a single REJECT arm.

No non-idiomatic-but-legal constructs requiring rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md and LIMITATIONS.md (adabasic section) was
audited against reality; none was credited as proof. Results:

1. "only SPENDING CONTEXT is sanctioned (ABA-20/LD-A3)" — TRUE
   (`sections/adabasic.md:288`; LD-A3 table contains no other purpose row).
2. "validator-less record is ungrammatical per validator_decl+, dossier
   08:124" — TRUE (grammar sketch at dossier 08:118–125 contains
   `validator_decl+`; citation is to the sketch, accurately labeled as such).
3. "no minted-value access, no current-policy-hash projection, no
   Value/AssetClass construction or equality" — TRUE (LD-A3 exposes only
   `Ctx.Signers`, `Ctx.ValidityStart`, full-validity-interval unnamed;
   ABA-20 value-predicate row: gap).
4. "no transaction-input access or iteration (ABA-08/ABA-13)" — TRUE
   (ABA-08 DON'T: inventing context fields; ABA-13: no loop on locked surface).
5. "#abc123 has no locked-surface spelling; constant/key-hash literal
   spellings are an open decision (FAM-2/ABA-16)" — TRUE (ABA-16 verbatim).
6. "Boolean && unattested on locked surface (ABA-20)" — TRUE (ABA-20 table
   row "Boolean AND/OR combinations … Unattested").
7. "in-file type declarations are pre-lock only" — TRUE (ABA-20 table row).
8. "trace labels are diagnostics with no policy effect; dropped without
   semantic change" — TRUE (verified against nft.hl:23,25: `.trace(...)`
   wraps comparison results; acceptance semantics unchanged by removal).
9. "Parse not run (lane law L-4); controller must run and record A5/A6" —
   consistent with VERIFICATION.md's controller-run entries; the recorded
   diagnostic reproduces byte-identically in my own run (Class 6).
10. "Source sha256 verified by my own shasum run: match" — independently
    re-verified this review: match.
11. "every form used is fixture/authority-sanctioned" — TRUE, form-by-form
    (Class 2 table).
12. "Header keys follow the ask's exact lowercase tokens (consistent with
    CU-019/CU-084)" — TRUE (verified: CU-019 and CU-084 artifact headers use
    the identical lowercase key set).

SOURCE.md provenance claims audited against the corpus itself: catalogue row
CC-0201 in
`…/cardano-smart-contract-corpus-2026-08-29/catalogue/tables/contract_catalogue.jsonl:201`
reads "NFT mint" / "NFT minting" / purpose "Minting" /
`https://github.com/lley154/helios-examples` — matches SOURCE.md:3–8;
upstream license file
`…/repositories/lley154/helios-examples/186166e1a8df/LICENSE` begins "MIT
License / Copyright (c) 2023 Context Solutions Inc." — matches the MIT claim.

No overstated fidelity claim, no missing limitation, no fabricated
verification data found. Nothing to REJECT.

## Class 5 — License/provenance (blocking): PASS

Artifact header (artifact:1–12) carries every required field: unit id
(`unit-id: CU-201-nft-mint`), row id (`corpus-row: CC-0201`), repo
(`source-repo: lley154/helios-examples`), pin (`source-commit:
186166e1a8dff66b1ddc6a064bc28f322e57150d`), path (`source-path:
nft/contracts/nft.hl`), source sha256 (verified correct this review), license
(`license: MIT`, matches upstream LICENSE file), base commit (`base-commit:
2c2700dcc…`, verified present), date (`date: 2026-09-22`), lane (`lane:
pilot-cc-0201-adabasic`), and `reviewer: queued` — correct for a first-round
artifact (no earlier review round; the queued-plus-reviewer-id form applies
only to artifacts already through a prior round). SOURCE.md carries the same
data plus per-language artifact paths. A8: MIT source, no GPL/AGPL issue.

Non-blocking notes (no correction demanded for this artifact):
- **N1 — header key casing:** the artifact uses lowercase key tokens
  (`unit-id:`, `base-commit:`, `date:`, `lane:`) where ABA-02's display block
  shows `Unit-ID:`, `Campaign-Base:`, `Translated:`, `Author-Lane:`. ABA-02
  itself states the keys are "campaign metadata convention … not language
  syntax"; the lowercase set is campaign-wide (verified identical in CU-019
  and CU-084 headers) and matches the field list in this review's ask. This
  is a convention decision for the controller to fix uniformly (or bless),
  not a per-artifact defect — changing this artifact alone would break
  consistency across the batch.
- **N2 — `purpose:` field semantics:** the header records the *source's*
  purpose (`minting`) while the artifact's only boundary is SPENDING. That is
  the honest reading of plan A9 ("purpose is stated in the header") for a
  source whose purpose is inexpressible, and the gap is recorded in
  LIMITATIONS.md:9; but sibling CU-084 uses `purpose: spending` for its
  spend-side translation, so the field's meaning (source purpose vs artifact
  boundary) is not uniform across the batch. Flagged to the controller for a
  campaign-wide definition; not blocking, since artifact:8 + artifact:32–36 +
  LIMITATIONS.md:9 leave no reader able to mistake what this file is.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md:9–14 records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.abas:15:1:
[ABAS-E2101] TARGET requires a dotted target name`, plus date and
surface-baseline pin (VERIFICATION.md:3–4).

My reproduction (this review, from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name
exit=1
```

Byte-identical to the logged diagnostic, including position 15:1 — artifact
line 15 col 1 is exactly `TARGET PlutusV3` (verified via `sed -n '15p' | cat
-A`). Corroboration that this is the surface baseline, not an artifact defect:

```
$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
exit=1
```

The locked fixture itself fails the same route at its own `TARGET PlutusV3`
line with the same code — matching HARNESS.md:47 ("all five routes reject the
locked FC01 fixtures") and the parser source, which demands the pre-lock
dotted spelling (`src/adabasic/syntax_parser.ml:1020–1025`: "TARGET requires
a dotted target name"; ABA-03 DON'T names `TARGET Cardano.PlutusV3` as the
pre-lock spelling). Binary freshness: `_build/default/src/adabasic/adabasic_main.exe`
mtime Sep 14 08:45 is later than the last commit touching `src/adabasic`
(`a9e0cadcf`, 2026-09-13 14:35:54) — not stale; no build was run (prohibited).

Because the route stops at line 15, forms on lines 17–45 are untested by the
route; per the ask and A6 their legality rests on sanction (Class 2), which is
the correct test. The failure is reproduced and logged: A5/A6 evidence is
complete and honest.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
sanctioned by the locked fixture / Phase 8 authority (LD-A3/LD-A4) / style
guide (Class 2 table, form-by-form). (b) The parse failure is reproduced by
me byte-identically and logged in VERIFICATION.md with exit code, mechanical
state, and baseline pin. Per rubric §5 the artifact qualifies as
`accepted-pending-route`, to re-verify at the wave integration gate.

## Findings

Blocking findings: **none**.

Non-blocking notes (information for the controller; no revise round required):
- N1 header key casing vs ABA-02 display case — campaign-wide convention
  decision (Class 5).
- N2 `purpose:` field semantics (source purpose vs artifact boundary) not
  uniform across the batch (Class 5).
- N3 the dossier-08 grammar sketch's `validator_binding+` and dotted-TARGET
  spelling are sketch-era artifacts superseded by the fixture; the
  LIMITATIONS.md:9 citation to `validator_decl+` is accurate *as a sketch
  citation* (Class 2 note).

## Checks run (this review)

1. `mkdir -p` own dossier dir; listed unit dir (8 files).
2. `shasum -a 256` artifact + corpus source `nft.hl` → both match ask's
   expected values (`a92c0ea5…`, `aeb154b9…`).
3. Read `nft.hl` in full (28 lines) and artifact in full (45 lines).
4. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
5. Read REVIEW-RUBRIC.md and `sections/adabasic.md` in full.
6. `shasum -a 256` + read locked fixture → matches style-guide pin
   `964b9604…`; content matches the guide's verbatim reproduction.
7. Read dossier 08 grammar sketch (lines ~110–175, 298) — verified
   `validator_decl+` claim.
8. Read Phase 8 authority LD-A3/LD-A4 sections (PHASE8-DESIGN-ACTIONS.html
   lines ~705–800, tags stripped) — verified sanctioned-forms claims.
9. Read FC05 `port.abas` (REJECT citation at :25; pre-lock spellings
   confirmed as DON'Ts).
10. Read sibling precedents CU-084 and CU-019 `.abas` in full (shape and
    header-convention consistency).
11. `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
    diagnostic byte-identical to VERIFICATION.md.
12. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
    → exit 1, same diagnostic class at the fixture's TARGET line
    (surface-baseline corroboration).
13. `grep -rn ABAS-E2101 src/adabasic/` + `syntax_parser.ml:1020–1025` —
    diagnostic originates from the pre-lock dotted-TARGET requirement.
14. Hygiene scan (perl): no tabs, CR, trailing whitespace, non-ASCII; final
    newline `0a`; 45 lines; line 15 col 1 = `TARGET PlutusV3` (`sed -n '15p'
    | cat -A`).
15. `git status --porcelain` unit dir → clean; `git log -1 -- <artifact>` →
    committed at `be17e1b92`; `git cat-file -t 2c2700dcc…` → `commit`.
16. Corpus catalogue audit: `contract_catalogue.jsonl:201` row CC-0201 and
    upstream `LICENSE` (MIT) vs SOURCE.md claims.
17. Binary freshness: exe mtime (Sep 14 08:45) vs last `src/adabasic` commit
    date (2026-09-13).

## Not checked / not run

- No `dune build`, no `make`, no test suites (prohibited by the ask); the
  installed binary was used as-is. No parse route was run other than the two
  `adabasic parse` invocations above.
- No corpus code executed; no Helios toolchain run; the reading of Helios
  `Value ==` semantics (whole-value equality) is from source text only — the
  artifact's comment does not overstate it either way.
- Other languages' artifacts and their LIMITATIONS/VERIFICATION sections
  (cabol, cardalog, karda, pascard) — outside this review's scope.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — not read, not written
  (hard law).
- Translator self-report — not in repo; not requested or reconstructed (bias
  control). Sibling pilot-r1 REVIEW.md files exist in the tree; one was
  glanced at solely for SHA256SUMS/heading format conventions — no verdict or
  finding of this review derives from any sibling review.
- Whether the pre-lock route would accept the artifact if TARGET were dotted:
  not tested (testing it would require weakening the artifact — prohibited by
  rubric §5; also moot since later locked forms would still fail).
- Post-lock route behavior (does not exist at base commit).
