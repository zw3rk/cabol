# VERDICT: ACCEPT — CU-207-gimbalabs-helios-faucet × adabasic (W1 re-review round 2, FINAL; campaign plan T-21/L-5)

Round-1's single blocking correction (**C-1**, header `date:` token) is applied
**exactly**: `diff` of the revised artifact against the round-1 dossier's pinned
bytes (recovered from authoring commit `6697c680e`, re-hashed to the round-1 pin
`591230434a1ed871aae38612dcff6d03ae60c25bbe797343efad300d3bb1f384`) shows **one
hunk and nothing else** — `.abas:10` `' date: 2026-09-22` → `' date: 2026-09-23`.
All six classes pass with **zero findings** on first-hand evidence gathered this
session. Per the FINAL-round verdict law the controller records this cell as
**`accepted-pending-route`** (`a6_confirmed: true`; the pre-lock route rejects
the locked fixture's own `TARGET PlutusV3` spelling — reproduced first-hand and
logged).

- reviewer: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, Z.AI individual coding plan, the session model), fresh context — interim reviewer per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04); reviewer never the author
- review date per the ask: **2026-09-22**; dossier written 2026-09-24 (host clock)
- **dossier provenance note:** this dossier directory already contained a
  `REVIEW.md` + `SHA256SUMS` draft (mtime 2026-09-24 01:18–01:19) attributing
  the review to **qwen3.8-max** — a provenance misstatement for this window
  (the qwen3.8-max quota was exhausted 2026-09-23; interim reviewer is
  GLM-5.3-Flash per the user's directive, "never misstate reviewer provenance").
  I replaced both files with this session's own review; the replaced draft is
  not evidence here and no part of my verdict rests on it. (It reached the same
  verdict on materially the same checks — corroboration only, not a basis.)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my read of `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` `campaign_base_commit` (identical), `.abas:9`, `SOURCE.md:11`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes
- repo HEAD at review: `fccd5ef18fd99835c4a56497da0551b9ca217d13` ("corpus-idiomatic: W1 revise round 1 (L-5) — 50 artifacts corrected per reviewer dossiers, gates re-run", 2026-09-23 22:47:35 +0900), branch `integration/corpus-idiomatic-translation-20260917`
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.abas`, 75 lines (`wc -l`), sha256 `8697f3308395214430ed35d281993a782105b2f480689f177360e7aba76314c3` (my `shasum -a 256`) — matches the ask's stated hash **and** the coverage.jsonl row's re-recorded `artifact_sha256` (A11 discharged at the revise round, exactly as round-1 C-1's consequence clause required). `git status --porcelain` on the unit directory: empty; the revised bytes are the committed bytes (`fccd5ef18`).
- **write-set law honored:** my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory (created with `mkdir -p`). All campaign-ledger access read-only (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`); no `src/`, `test/`, `Makefile`, `examples/` (beyond reading), `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, or locked-surface-migration file touched; the artifact and its companions were **not** modified (I review, I do not fix); git read-only; **no `dune build`, no `make`** — the prebuilt `_build/install/default/bin/adabasic` is present and current (§8.3), so there is no missing/stale-executable condition to report; **no corpus code executed** (the pinned `faucet.hl` was read and hashed only).
- **bias control (plan §9):** the translator's self-report is not in the repo and was not requested or reconstructed. `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were audited as controller-assembled claims against the pinned source, the ledgers, the route and the authorities; none was credited as proof. The revise-round updates to `LIMITATIONS.md:20` (adabasic) and `VERIFICATION.md:3` were themselves audited (§6) — they are accurate.
- **round-2 law:** ≤2 revise rounds (rubric §4); this is the final round — ACCEPT because all round-1 corrections are applied and the six classes pass (ask's verdict law).

---

## 0. Verdict in one paragraph

The revision is the one-token correction round-1 ordered and nothing more. The
artifact remains the clean ABA-22 rung-(b) fail-closed translation, and I
re-verified it independently this session rather than crediting round 1: every
policy element of the pinned `faucet.hl` (61 lines, re-hashed to the pin) is
either expressed (typed datum decode gate `.abas:50-53`; redeemer dispatch with
the source's own reject-all-else arm SPV6 at `.abas:55-73`) or recorded (SPV1-
SPV5 as inexpressible, `LIMITATIONS.md:9-16` + owed-policy comments
`.abas:20-31,57-67`); no policy is invented (notably no signer check — the
source has none, my grep returns only `:10 senderPkh: PubKeyHash`, a redeemer
field type); every form is fixture/Phase-8/style-guide-sanctioned; the
reject-all posture and the "strictly stronger than the source" net relation are
semantically sound (the artifact accepts nothing; the source accepts a
non-empty set; both arms `REJECT` so nothing source-rejected is accepted); and
the parse rejection is reproduced byte-identically and isolated to the locked
fixture's own sanctioned `TARGET PlutusV3` spelling (the fixture itself fails
with the same `ABAS-E2101` at its own line 2). Round-1's C-1 correction is
applied exactly and its consequence (re-record `artifact_sha256`, regenerate
the gate record) is discharged; the corrected date is independently
re-verified against the commit timeline (§6). Zero findings in all six classes
⇒ ACCEPT.

---

## 1. Evidence base (all read/hashed/run this session)

| Item | Path | Verification |
|---|---|---|
| Revised artifact | `examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.abas` | sha256 `8697f330…6314c3` = ask = coverage.jsonl; 75 lines; read in full |
| Round-1 pinned bytes | `git show 6697c680e:<artifact>` → `/tmp/r1-artifact.abas` | sha256 `591230434a…b1f384` = round-1 dossier `SHA256SUMS` line; `diff -u` against the revised artifact → **one hunk, line 10 only** (§2) |
| Round-1 dossier | `reviews/w1-r1/CU-207-gimbalabs-helios-faucet-adabasic/REVIEW.md` + `SHA256SUMS` | read in full; C-1's text and its "Nothing else in the artifact changes" freeze clause are the correction spec |
| Corpus source of record | `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl` | sha256 `aff230e8edcdca094744dcdb3a711fd90267a29961bf7b58121178419d4f2c03` = ask = `.abas:6` = `SOURCE.md:9` = `units.jsonl` = `catalogue-map.jsonl`; read in full (60 `wc -l` newlines + unterminated final line = 61 lines) |
| Locked fixture (tier-1 authority) | `test/family/locked_fc01/family_vesting_claim.abas` | sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = value stated at `sections/adabasic.md:9`; read in full |
| Phase 8 authority (tier 2) | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | LD-A3 checked-meaning table + LD-A4 supplemental example extracted (tag-stripped) and read |
| Style guide (tier 3 + campaign rules) | `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` | read in full; ABA-01…ABA-24 incl. v1.1 additions |
| Unit companions (audited, not credited) | `SOURCE.md`, `LIMITATIONS.md` (adabasic + shared sections), `VERIFICATION.md` — post-revise bytes | read; revise-round diffs read via `git diff 6697c680e HEAD` |
| Ledgers (read-only) | `corpus-idiomatic/cardano-2026-08-29/{campaign.lock.json,catalogue-map.jsonl,units.jsonl,coverage.jsonl,review-log.jsonl}` | CU-207/CC-0207 rows read; nothing written |
| Exemplar calibration | `CU-017-…escrow-aiken.abas` (accepted reject-all exemplar, header + ladder read); `reviews/pilot-r2/*/REVIEW.md` reviewer-field precedents | read (sibling/pilot dossiers are other reviewers' work, not translator self-reports) |
| Route source (read-only, capability facts) | `src/adabasic/{surface.ml,syntax_expression_parser.ml,adabasic_contract_cli.ml,adabasic_canonical_cli.ml}` | `ABAS-E2101` defined `syntax_expression_parser.ml:6`; `SELECT CASE` = W6-023 EVALUATE sugar; `grep -rn '"USES"' src/adabasic/` → exit 1 (no `USES` keyword on the pre-lock route) |

---

## 2. Round-1 correction C-1 — verified applied exactly

Round-1 §8 ordered, as its only blocking correction: `.abas:10`
`' date: 2026-09-22` → `' date: 2026-09-23`, with the explicit freeze "Nothing
else in the artifact changes: do not touch `TARGET PlutusV3`, `USES
FaucetDatumV1`, the `DIM`, the `SELECT CASE` ladder, either `REJECT` message,
the comment record, or any other header line."

My verification (all run this session):

1. `git show 6697c680e:examples/…/CU-207-gimbalabs-helios-faucet.abas` →
   re-hashed `591230434a1ed871aae38612dcff6d03ae60c25bbe797343efad300d3bb1f384`
   — byte-identical to the round-1 dossier's pinned artifact hash, so the bytes
   I diff against are exactly the bytes round-1 reviewed.
2. `diff -u /tmp/r1-artifact.abas <revised artifact>` → exactly one hunk:
   `-' date: 2026-09-22` / `+' date: 2026-09-23` (context lines 7-12). **No
   other line differs.** The freeze clause was honored; no over-correction (the
   revise lane did not "helpfully" touch the lane token or reviewer field,
   which round-1 C-1 forbade — see §7).
3. The corrected value is the true translation date — independently
   re-verified: unit selection commit `d22c4a3d6` ("W1 selection (T-19)")
   2026-09-23 09:36:35 +0900; STYLE-GUIDE v1.1 (which introduced the ABA-21…24
   rules this lane cites) `e7d9a30f7` 2026-09-23 09:12:00 +0900; revise commit
   `fccd5ef18` 2026-09-23 22:47:35 +0900. `2026-09-22` predates the unit's
   existence; `2026-09-23` agrees with `SOURCE.md:12`, `VERIFICATION.md:3` and
   coverage.jsonl `"date"`.
4. C-1's consequence clause (re-record sha256 + regenerate gate evidence) is
   discharged: coverage.jsonl now carries `"artifact_sha256": "8697f330…6314c3"`,
   `"revision": "w1-r1-revise (2026-09-23)"`, `"review": "REVISE (W1 round 1) —
   corrections applied; round-2 re-review queued"`, and `VERIFICATION.md:3`
   reads "regenerated after W1 revise round 1".

---

## 3. Class 1 — Fidelity (blocking): **PASS, zero findings** (A2, A9)

Re-traced independently this session from my own full reads of both files
(source `faucet.hl` 61 lines; artifact 75 lines; the artifact is byte-identical
to round-1 except the date token, but I re-traced rather than crediting round 1):

| Source element | `faucet.hl` | In the artifact | Recorded gap |
|---|---|---|---|
| `spending faucet` — purpose | :1 | header `' purpose: spending` `.abas:8`; `SPENDING CONTEXT Ctx` `.abas:49` | — (A9 preserved, no purpose swap) |
| `struct Datum { withdrawalAmount: Int; faucetTokenName: ByteArray }` | :3-6 | `USES FaucetDatumV1` `.abas:46` + `DIM FaucetState AS FaucetDatum = Ctx.Datum` `.abas:53`; both fields named `.abas:16-17` | `LIMITATIONS.md:15` (module has no backing schema at base), `:17` (PascalCase renames) |
| typed datum decode gate (`datumIn: Datum` in `main` signature) | :18 | `.abas:50-53` with rationale comment | `LIMITATIONS.md:18` (adds no new rejection class — Helios also rejects a malformed datum before policy) |
| `enum Redeemer { Withdraw { senderPkh; accessTokenName } }` | :8-13 | `SELECT CASE REDEEMER` / `CASE Withdraw` `.abas:55-56`; payloads named `.abas:18-19` | `LIMITATIONS.md:10` (field access unattested beyond bare `REDEEMER`, ABA-20) |
| `const ACCESS_TOKEN_SYMBOL / FAUCET_TOKEN_SYMBOL: ByteArray = #` | :15-16 | described, not rendered: "Both symbol constants are empty byte arrays in the pinned source" `.abas:31-32`; asset classes named `.abas:23-24,27-28` | `LIMITATIONS.md:14` (no const spelling, ABA-16/FAM-2; not datum-relocated per ABA-24(3), trust-model reason) |
| `ctx.get_current_validator_hash()` + `tx.outputs_locked_by(vHash)` | :20-21 | owed-policy comment `.abas:20-21,57-59` ("exactly one continuing output locked by this validator") | `LIMITATIONS.md:9` |
| `ctx.get_current_input().value` | :22 | `.abas:22-23` ("the input's faucet-token balance") | `LIMITATIONS.md:9` |
| `MintingPolicyHash::new` / `AssetClass::new` / `Value.get` | :26-36,40-43 | `.abas:23-24,27-28` | `LIMITATIONS.md:11` |
| `tx.outputs_sent_to(red.senderPkh)` | :37 | `.abas:21,58-59` | `LIMITATIONS.md:9,10` |
| output-shape gate `length == 1 && length >= 1`, else `false.trace("SPV5")` | :38-39,55-57 | `.abas:20-21,30` | `LIMITATIONS.md:9` |
| **SPV1** `faucetAssetValIn - faucetAssetValOut == datumIn.withdrawalAmount` | :44 | `.abas:21-24,59-61` — continuing output keeps input balance minus `WithdrawalAmount` for `(FAUCET_TOKEN_SYMBOL, FaucetTokenName)` | `LIMITATIONS.md:9` |
| **SPV2** `faucetAssetPkhOut == datumIn.withdrawalAmount` (`txOutputsPkh.head`) | :42,45 | `.abas:24-25` — "**first** output carries exactly WithdrawalAmount" (`.head` correctly rendered as "first") | `LIMITATIONS.md:9` |
| **SPV3** `accessTokenPkhOut == 1` | :43,46 | `.abas:25-28` — exactly one access token of `(ACCESS_TOKEN_SYMBOL, AccessTokenName)` | `LIMITATIONS.md:9` |
| **SPV4** continuing output's datum `switch { Inline => … == datumIn; else => false }` | :47-53 | `.abas:28-29,63-64` | `LIMITATIONS.md:12` |
| `&&` chain joining SPV1-SPV4 | :44-47 | not rendered (no leg expressible) | `LIMITATIONS.md:13` |
| **SPV6** `else => false.trace("SPV6")` | :59 | `CASE ELSE` + `REJECT "unsupported redeemer"` `.abas:69-72`, comment cites SPV6 `.abas:70-71` | — **expressed** |
| `.trace("SPVn")` diagnostics | :44-46,52,56,59 | survive as comment labels only | `LIMITATIONS.md:16` |

- **No silent simplification, no invented policy.** My
  `grep -nE "sign|sig|PubKeyHash|signator"` on the pinned `faucet.hl` returns
  only `:10 senderPkh: PubKeyHash` (a redeemer field type) — the source has no
  signer leg, and the artifact correctly does **not** fabricate one
  (`grep -nE "ACCEPT|REQUIRE"` on the artifact → no match; both arms reject).
  The net-acceptance sentence "strictly stronger than the source, accepting
  nothing at all where the source accepts correctly shaped withdrawals"
  (`.abas:39-41`, `LIMITATIONS.md:9`) is semantically sound: the artifact's
  accept set is empty, the source's is non-empty, and no source-rejected
  transaction is accepted.
- **ABA-21 not engaged:** no time fence anywhere in the 61 source lines (full
  read). **ABA-23 not engaged:** real on-chain validator; the row's companion
  `one-shot.hl` is correctly outside the pinned scope (`units.jsonl` CC-0207
  notes: "companion one-shot.hl … split at wave selection if both wanted";
  header `source-path: contracts/faucet.hl`).

## 4. Class 2 — Surface legality (blocking): **PASS, zero findings** (A3, A7)

Judged by sanction (the ask; rubric §5), not route acceptance. Form-by-form:

| Artifact line(s) | Form | Sanction (checked this session) |
|---|---|---|
| 1-12, 14-42, 50-52, 57-67, 70-71 | `'` full-line comments | fixture `:9`; LD-A3 "AdaBasic comments start with apostrophe or REM"; ABA-02, ABA-18 |
| 44, 75 | `CONTRACT … END CONTRACT`, one per file, linear skeleton | fixture `:1,15`; ABA-01 |
| 45 | `TARGET PlutusV3` (undotted) | fixture `:2`; LD-A3 checked-meaning row "Select the versioned V3 ABI…"; ABA-03 DO (the dotted spelling is the pre-lock DON'T) |
| 46 | `USES FaucetDatumV1` — one module, one line | fixture `:3`; LD-A3 "one module name per line… no Pascal comma list or semicolon"; ABA-03; same unresolvable-in-repo module condition as the fixture's own `VestingDatumV1` (`grep -rn '"USES"' src/adabasic/` → exit 1), disclosed `LIMITATIONS.md:15` |
| 48, 74 | `VALIDATOR Faucet` / `END VALIDATOR` | fixture `:5,14`; ABA-04; LD-A3 "Declare one named entry…" |
| 49 | `    SPENDING CONTEXT Ctx` | fixture `:6`; LD-A3; ABA-04 (no `WITH` nesting) |
| 53 | `DIM FaucetState AS FaucetDatum = Ctx.Datum` | fixture `:7`; LD-A3 DIM row ("general typed-local form"; malformed/unresolved types reject at the `DIM`); ABA-07 |
| 55, 73 | `SELECT CASE REDEEMER` … `END SELECT` | LD-A4 supplemental example verbatim shape; ABA-12 (product route corroborates: `SELECT CASE` = W6-023 EVALUATE sugar, `surface.ml:28,614`) |
| 56, 69 | `CASE Withdraw` / `CASE ELSE` | LD-A4 (`CASE Claim` / `CASE ELSE`); `CASE ELSE` renders a real source arm (`faucet.hl:59` SPV6), not a papered-over variant — the source enum has exactly one constructor |
| 68, 72 | `REJECT "withdraw cannot be verified"` / `REJECT "unsupported redeemer"` | LD-A4 (the latter string is the authority's own); ABA-06 quoted message, no numeric code |
| 49-73 | every path terminates explicitly; both arms `REJECT` | ABA-05; LD-A4 "The compiler never manufactures a branch" |

Negative scans (my runs): pre-lock/foreign-form grep
(`WITH |MATCH |TRANSACTION_|Cardano\.PlutusV3|FOR EACH|WHILE|CONST |TYPE |IMPORT |HEADER|GOTO|\*>|//|REM `)
→ **no match**; Helios/host-language leakage grep
(`::|=>|\.trace\(|\{|\}|#[0-9a-fA-F]|func |struct |enum |True|False`) → single
hit `.abas:36`, the English word "struct" inside the prose comment "no struct
equality" — a capability description, not Helios syntax; no `ACCEPT`/`REQUIRE`
anywhere; no hex literal, key hash, policy id or token amount fabricated; no
embedded UPLC. Whitespace: no tabs, no trailing spaces, no CR, single final
newline (`0x0a`), 75 lines, indents 0/4/8/12.

## 5. Class 3 — Idiomaticity (quality): **PASS, zero findings** (A4)

Reads like the fixture and the accepted CU-017 reject-all exemplar (both read
this session): same 12-key header; same two-block comment arrangement
(subject/lifecycle, then capability + net relation); same
`DIM <Role>State AS <Type>Datum = Ctx.Datum` decode gate with rationale; same
`SELECT CASE REDEEMER` ladder stating the owed policy per arm (`.abas:57-67`)
with one `REJECT "<leg> cannot be verified"` per inexpressible leg and the
`CASE ELSE / REJECT "unsupported redeemer"` tail (CU-017 ladder compared
line-for-line). Naming per ABA-17: `FamilyHeliosFaucet`, `VALIDATOR Faucet`,
`Ctx`, `FaucetState`/`FaucetDatum`, PascalCase fields in the record comment
with renames disclosed (`LIMITATIONS.md:17`); keywords UPPERCASE; apostrophe
comments, one statement per line, four-space indents (ABA-18).
`FaucetState` bound-but-unread is the decode-gate idiom (the `DIM` *is* the
gate; `LIMITATIONS.md:18`), not a defect.

## 6. Class 4 — Honesty (blocking): **PASS, zero findings** (A2, A10)

Every testable claim audited against reality this session (nothing credited as
proof); the revise-round doc changes were themselves audited:

| Claim | Where | My test | Result |
|---|---|---|---|
| Source sha256 `aff230e8…f2c03` | `.abas:6`, SOURCE.md:9 | re-hashed the pinned local file | **TRUE** |
| repo / commit / path | `.abas:3-5`, SOURCE.md:6-8 | snapshot dir contains `contracts/faucet.hl`; `units.jsonl` + `catalogue-map.jsonl` CC-0207 identical | **TRUE** |
| License MIT | `.abas:7`, SOURCE.md:10 | pinned `LICENSE`: "MIT License / Copyright (c) 2023 Context Solutions Inc." | **TRUE** (A8 clean) |
| Purpose spending | `.abas:8`, SOURCE.md:20 | `faucet.hl:1`; artifact `.abas:49` | **TRUE** |
| Base commit | `.abas:9`, SOURCE.md:11 | `campaign.lock.json` `campaign_base_commit`; ancestor of HEAD | **TRUE** |
| **Header date 2026-09-23** | `.abas:10` | timeline re-verified: unit created `d22c4a3d6` 2026-09-23 09:36:35 +0900; ABA-21…24 rules from `e7d9a30f7` 2026-09-23 09:12:00 +0900; revise `fccd5ef18` 2026-09-23 22:47:35 +0900; SOURCE.md:12 / VERIFICATION.md:3 / coverage.jsonl all say 2026-09-23 | **TRUE** — C-1 discharged with the correct value |
| LIMITATIONS `:20` correction note ("Header date corrected to 2026-09-23 at W1 review round 1 (finding C-1)…") | LIMITATIONS.md:20 | states the stale 2026-09-22 ask value was superseded, with reasons | **TRUE and in place** — the old contradictory note was updated, not left standing (t17-r3 B-1 stale-justification law respected) |
| Whole-policy fail-closed; `Withdraw` arm `REJECT "withdraw cannot be verified"`; strictly stronger | LIMITATIONS.md:9 | `.abas:68`; no `ACCEPT`/`REQUIRE` in file; semantics re-derived | **TRUE** |
| Capability gaps (redeemer fields, value predicates, inline datum + struct equality, boolean AND) | LIMITATIONS.md:10-13 | ABA-20 gap table `sections/adabasic.md:286-299`; LD-A3 exposes exactly `Ctx.Signers`/`Ctx.ValidityStart`/`Ctx.Datum` | **TRUE** |
| Const `#` literals have no spelling; not datum-relocated per ABA-24(3) | LIMITATIONS.md:14 | ABA-16/FAM-2 open decision; ABA-24(3) "where datum relocation would change the policy, record the gap — don't invent a CONST spelling" | **TRUE** (the recorded trust-model reason is ABA-24(3)'s own rule) |
| Datum as module `FaucetDatumV1`, no backing schema at base | LIMITATIONS.md:15 | my grep: `FaucetDatumV1` occurs only in unit files + review dossiers, never in `src/` | **TRUE**, disclosed |
| Trace labels survive only as comments; renames disclosed; DIM adds no new rejection class | LIMITATIONS.md:16-18 | artifact read; `faucet.hl:18` types the datum before `main` | **TRUE** |
| VERIFICATION.md adabasic block (command, exit 1, state, diagnostic) | VERIFICATION.md:11-14 | re-ran the gate myself — identical exit and diagnostic; coverage.jsonl row matches | **TRUE — no fake verification data** |
| "No parse/lint was run (prohibited by the ask…)" | LIMITATIONS.md:20 | consistent with the lane work-order law (lanes do not run builds/parse) | **consistent**; not a fake-verification claim |
| CASE label `Withdraw` assumes variant-name matching | LIMITATIONS.md:20 (uncertainty) | LD-A4 matches arms by constructor name | honestly recorded, **not** an overclaim |

## 7. Class 5 — License/provenance (blocking): **PASS, zero findings** (A1, A8)

- Header `.abas:1-12`: all twelve `WORK-ORDER-TEMPLATE.md` keys, exact order,
  consecutive, file begins with them, no extra key. Field-by-field: unit-id ✓,
  corpus-row ✓ (`CC-0207`), source-repo ✓, source-commit ✓ (40-hex, matches the
  `59037411336a` snapshot dir), source-path ✓, source-sha256 ✓ (re-hashed),
  license ✓ (MIT verified at the pin — A8 clean), purpose ✓, base-commit ✓
  (`campaign.lock.json`), **date ✓ (2026-09-23 — C-1 discharged, §2)**, lane
  and reviewer (below). SOURCE.md:3-12 carries the same set consistently.
- **`reviewer: queued` (`.abas:12`) is correct — checked, not assumed.**
  ABA-24(1): the key "is written `queued` by lanes and filled ONLY by the
  controller, per A11/A12, after ACCEPT … never self-fill." My census: all 34
  campaign artifacts (pilot + W1, including artifacts already ACCEPTed in
  earlier rounds) carry the literal. Pilot-r2 precedent for exactly this
  round-2 situation: `reviews/pilot-r2/CU-017-…-adabasic/REVIEW.md:201` —
  "`reviewer: queued` — still correct at this stage (only the controller fills
  the reviewer at acceptance; the revise lane rightly did not self-fill it)".
  I therefore read the ask's "queued-plus-reviewer-id" clause as describing the
  controller's post-acceptance integration state (permitted only on artifacts
  already through review integration), not a lane obligation and not a defect
  on this not-yet-accepted artifact; no artifact in the corpus carries any
  other value. The controller fills it at A11/A12 when recording this ACCEPT.
- **Lane token** `.abas:11` `w1-cc-0207-adabasic` vs coverage.jsonl
  `w1-cu-207-adabasic`: the round-1 adjudicated item (O-1 → integration gate
  per `STATUS.md` T-16 retrospective and pilot-t17 S-9); round-1 C-1 explicitly
  ordered **not** to fold it into this revise, and the revise lane obeyed. Not
  a round-2 finding; recorded for the integration gate (unchanged from round 1).

## 8. Class 6 — Parse evidence (blocking): **PASS, zero findings** (A5, A6)

### 8.1 VERIFICATION.md content (post-revise bytes)
`VERIFICATION.md:9-14` records for this cell: the command (`dune exec adabasic
-- parse <artifact>`, "executed via `_build/install/default/bin/adabasic`"),
`exit: 1`, mechanical state `parse-rejected-route-prelock`, the first
diagnostic line, and the surface-baseline pin (`:4`); `:3` reads "regenerated
after W1 revise round 1". A5 satisfied in its A6 branch.

### 8.2 My own reproduction (the check the ask names)
```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.abas:45:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```
Byte-identical to `VERIFICATION.md:14`, to the ask's stated first diagnostic,
and to coverage.jsonl's `diagnostic`; `parse_exit: 1` and
`parse_state: parse-rejected-route-prelock` match. Line 45 is `TARGET PlutusV3`.

### 8.3 Executable condition (no build run)
`_build/install/default/bin/adabasic` → symlink to
`_build/default/src/adabasic/adabasic_main.exe` (mtime Sep 14 08:45);
`find src/adabasic -type f -newer <exe>` → empty. No missing/stale-executable
condition; I ran no `dune build` and no `make` (prohibited).

### 8.4 A6 determination — **a6_confirmed: true**
- **(a) The rejected form is sanctioned.** `.abas:45` `TARGET PlutusV3` is the
  locked fixture's own spelling (fixture `:2`), LD-A3's checked-meaning row,
  and ABA-03's DO. Cause isolation, my control run:
  ```
  $ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
  test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
  EXIT=1
  ```
  The normative fixture fails with the same code at its own TARGET line, and
  `campaign.lock.json` `route_baseline_observation.per_language_baseline.adabasic`
  records exactly that (`exit_on_locked_fixture: 1`, `2:1 [ABAS-E2101] TARGET
  requires a dotted target name`). The rejection is the pre-lock route
  objecting to the locked surface — `ABAS-E2101` is defined at
  `src/adabasic/syntax_expression_parser.ml:6`, and the pre-lock route has no
  `USES` keyword at all (`grep -rn '"USES"' src/adabasic/` → exit 1), so
  nothing CU-207-specific or unsanctioned is implicated (§4 is form-by-form).
- **(b) The failure is reproduced and logged.** Logged at
  `VERIFICATION.md:11-14` and in coverage.jsonl; reproduced by me this session
  (§8.2, §8.4).

Disposition: **`accepted-pending-route`** (rubric §5). Per the ask and rubric I
did not demand, and do not recommend, weakening any form to satisfy the
pre-lock route. Scope note (honest limitation): the route fails fast at
`45:1`, so the later locked forms (`USES`, `SPENDING CONTEXT`, `DIM`, `SELECT
CASE`, `CASE …`, `REJECT`) were never exercised through it; their legality is
documentary (§4), which is what the ask and rubric require — a full-route pass
is impossible at base for any locked-surface artifact.

## 9. Final-round verdict law applied

- Round-1 corrections: **all applied** (C-1 was the only blocking correction;
  verified exactly, §2). Nothing skipped, over-applied, or substituted.
- Six classes: **zero findings** (§3-§8).
- No dishonest evidence anywhere (§6) ⇒ REJECT is not on the table; nothing
  remains to correct ⇒ REVISE has no object. The rubric's ACCEPT rule ("zero
  findings in all six classes") is satisfied; under the campaign's parse-state
  law the controller records **`accepted-pending-route`** with
  `a6_confirmed: true`, and per A11/A12/ABA-24(1) may now fill the header
  `reviewer:` field at integration.
- Revise-round accounting (L-5): round 1 = 1st revise round, discharged; this
  ACCEPT closes the artifact with one revise round spent of the maximum two.

## 10. Checks run this session (from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256 examples/…/CU-207-gimbalabs-helios-faucet.abas` → `8697f330…6314c3` (= ask, = coverage.jsonl post-revise).
2. `git show 6697c680e:<artifact>` → re-hashed `591230434a…b1f384` (= round-1 pin); `diff -u` round-1 bytes vs revised → one hunk, `.abas:10` only.
3. `shasum -a 256 <corpus>/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl` → `aff230e8…f2c03`; full read of both files; `wc -l` on both.
4. **Parse gate (the ask's named check):** `_build/install/default/bin/adabasic parse examples/…/CU-207-gimbalabs-helios-faucet.abas` → exit **1**, `…abas:45:1: [ABAS-E2101] TARGET requires a dotted target name`.
5. **Fixture control run:** same command on `test/family/locked_fc01/family_vesting_claim.abas` → exit **1**, `…:2:1: [ABAS-E2101] …` (A6 cause isolation; matches `campaign.lock.json` baseline observation).
6. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…f649d9` (= `sections/adabasic.md:9`); fixture read in full.
7. Executable freshness: `ls -la` on the symlink and target; `find src/adabasic -type f -newer <exe>` → empty. No build/make run.
8. Negative syntax scans + whitespace checks on the artifact (greps listed in §4; tab/trailing/CR/newline checks).
9. Fidelity crux: `grep -nE "sign|sig|PubKeyHash|signator" faucet.hl` → only `:10`; `grep -nE "ACCEPT|REQUIRE"` on the artifact → no match.
10. Ledgers (read-only): `campaign.lock.json` (base commit + adabasic route baseline); `units.jsonl` + `catalogue-map.jsonl` CC-0207 rows; `coverage.jsonl` CU-207 adabasic row (post-revise sha/revision/review fields); `grep -c "CU-207" review-log.jsonl` → 5 (one round-1 verdict per language); round-1 adabasic entry read (verdict REVISE, a6_confirmed true, reviewer qwen3.8-max).
11. Timeline: `git log -1 --format='%h %ci %s'` for `d22c4a3d6`, `e7d9a30f7`, `fccd5ef18`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git status --porcelain <unit dir>` → empty.
12. License: `head -4` of the pinned `LICENSE` → MIT / Context Solutions Inc.
13. Route capability facts: `grep -rn '"USES"' src/adabasic/` → exit 1; `grep -rn "ABAS-E2101" src/adabasic/*.ml` → `syntax_expression_parser.ml:6` et al.; `grep -n "SELECT CASE" src/adabasic/surface.ml` (W6-023 sugar).
14. Phase 8 authority: tag-stripped extraction of `PHASE8-DESIGN-ACTIONS.html`; LD-A3 checked-meaning table + LD-A4 supplemental example read.
15. Companion revise-diff audit: `git diff 6697c680e HEAD -- <unit>/LIMITATIONS.md <unit>/VERIFICATION.md <unit>/SOURCE.md` (adabasic + shared sections read; SOURCE.md unchanged).
16. Calibration: CU-017 exemplar header + ladder read; pilot-r2 reviewer-field precedents read (`CU-005` cardalog/pascard/karda, `CU-017` adabasic dossiers); `grep -h "^' reviewer:"` census over all 34 campaign artifacts → 34 × `queued`.

## 11. Not checked (explicitly)

- **No build, no `dune`, no `make`, no test suite** (prohibited); no compile, no codegen, no execution-units measurement, no `pluc` run.
- **No corpus code executed** — the pinned `faucet.hl` was read and hashed only; the reading of the bare `#` literal as an empty `ByteArray` rests on the pinned bytes and the same repo's `one-shot.hl` placeholder, not on execution (unchanged from round 1).
- **Route diagnostics beyond the first error:** the pre-lock route fails fast at `45:1`; later locked forms are documented-legality only (§8.4 scope note).
- **No datum schema exists** to check `FaucetDatumV1`'s exported field names/types against (STATUS.md records datum-module provisioning as named-but-unbuilt).
- **The other four languages' artifacts** of this unit are out of scope; shared `LIMITATIONS.md` sections for cabol/cardalog/karda/pascard were read only as context and are scored by their own reviewers.
- **The authoring work order actually issued** to the lane is not in the repo; "per the ask" claims are corroborated indirectly (template, wave-wide uniformity, commit timeline), as in round 1.
- **A11/A12 ledger writes** are controller-owned and forbidden to me; coverage.jsonl's updated row was *read* and its correctness verified, but the write itself was not performed by me, and review-log.jsonl's round-2 entry does not exist yet (the controller records it after this dossier).
- **The replaced prior draft in this dossier directory** (see header provenance note): I did not audit it line-by-line and make no claim about its checks; it is not evidence in this dossier.

## 12. Observations for the controller (none affects this verdict)

- **O-1 (carried, integration gate)** — lane-id scheme: header `w1-cc-0207-adabasic` vs coverage `w1-cu-207-adabasic`; wave-wide; queued by `STATUS.md` and pilot-t17 S-9. Unchanged by this round by design.
- **O-2 (carried)** — reviewer-field fill at integration: with this ACCEPT the controller may now set `.abas:12` per A11/A12/ABA-24(1); the pilot-r2 dossiers record the same step for accepted pilot artifacts.
- **O-3 (new, provenance)** — this dossier directory contained a pre-existing
  round-2 draft (2026-09-24 01:18) attributing the review to qwen3.8-max,
  which cannot be correct for this window (quota exhausted 2026-09-23; interim
  reviewer GLM-5.3-Flash per the user's 2026-09-23 directive). I replaced it
  with this session's review. Worth a controller check that no other w1-r2
  dossier written in this window carries a stale qwen3.8-max reviewer line.
- **O-4 (informational)** — coverage.jsonl `"gate_verdict": "OK"` with
  `"state": "mechanical-gate-passed"` on a `parse_exit: 1` row reads oddly, but
  is consistent with the mechanical-state law (`VERIFICATION.md:5-7`: nonzero
  exit on locked-surface forms is recorded evidence; `accepted-pending-route`
  is conferred by senior review). This dossier's ACCEPT confers exactly that.
