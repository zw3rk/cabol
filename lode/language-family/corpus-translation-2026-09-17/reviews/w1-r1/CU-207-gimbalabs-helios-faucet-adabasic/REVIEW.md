# VERDICT: REVISE — CU-207-gimbalabs-helios-faucet × adabasic (W1 review round 1, campaign plan T-14/T-21)

One blocking finding, **C-1 (class 5 / A1, one-token header correction)** in §8.
**a6_confirmed: true.** The translation itself is clean in all five other classes:
fidelity (class 1), surface legality (class 2), idiomaticity (class 3), honesty
(class 4) and parse evidence (class 6) produced **zero findings**, and the pre-lock
route rejection is reproduced first-hand and shown to be caused by the *locked
fixture's own* `TARGET PlutusV3` spelling — not by any unsanctioned construct.
Not `ACCEPT` only because rubric §2 reserves `ACCEPT` for "zero findings in all six
classes", and one A1 header field (`date:`) is verifiably false for this artifact
(§6.1). Not `REJECT`: nothing is fabricated, no fidelity claim is overstated, every
mechanically testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md verified
**true** this session (§5).

- reviewer: **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh
- review date per the ask: **2026-09-22**; dossier written 2026-09-23 (host clock, `git log` dates below are +0900)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my read of `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` `campaign_base_commit`; identical to header `.abas:9`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → `yes`
- repo HEAD at review: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts…", 2026-09-23 13:03:14 +0900), branch `integration/corpus-idiomatic-translation-20260917`
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.abas`, 75 lines (my `wc -l`), sha256 `591230434a1ed871aae38612dcff6d03ae60c25bbe797343efad300d3bb1f384` — **matches the ask's stated hash and coverage.jsonl `artifact_sha256`** (my `shasum -a 256`). `git status --porcelain` on the unit directory: empty; `git log --diff-filter=A -- <artifact>`: exactly one commit (`6697c680e`) ⇒ the bytes I reviewed are the committed bytes.
- **write-set law honored:** my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory (created with `mkdir -p`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) created/modified/staged — all read-only; no `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, or locked-surface-migration file touched; the artifact and its companions were **not** modified (I review, I do not fix); git read-only; **no `dune build`, no `make`** — the prebuilt `_build/install/default/bin/adabasic` was present and current (§7.3), so there is no missing/stale-executable condition to report; **no corpus code executed** (corpus files were read and hashed only).
- **bias control (plan §9):** the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md` and `LIMITATIONS.md` were treated as controller-assembled claims and audited against the pinned source, the ledgers and the artifact bytes; none was credited as proof. The "Lane uncertainties for the reviewer" paragraph (`LIMITATIONS.md:20`) was audited as claims, not as evidence.

---

## 0. Verdict in one paragraph

The pinned Helios faucet (`contracts/faucet.hl`, 61 lines) is a token-gated
withdrawal whose entire policy is transaction-shape arithmetic: one continuing
output at this validator's own hash, at least one output to a redeemer-named key,
three per-asset-class value equalities, and an inline-datum equality on the
continuing output (`faucet.hl:20-22,37-53`). The locked AdaBasic surface exposes
none of that — LD-A3's checked-meaning table gives the context exactly two
projections (`Ctx.Signers`, `Ctx.ValidityStart`) plus `Ctx.Datum`, and ABA-20's gap
table lists output/value inspection, asset-class construction, redeemer field
access, datum equality and boolean combination as unattested. The artifact
therefore expresses the two legs that *are* expressible (the typed datum decode
gate, `faucet.hl:18`'s `datumIn: Datum`, at `.abas:53`; the redeemer dispatch with
its reject-all-else arm, `faucet.hl:24,59`, at `.abas:55-73`), fails every
unenforceable leg closed with one `REJECT` message per arm, names the policy each
arm owes in comments, and states the net acceptance relation ("strictly stronger
than the source", `.abas:39-41`, `LIMITATIONS.md:9`). That is exactly ABA-22's
rung (b) with the CU-017 DO precedent, and it is the *correct* rung: the source
contains no signature leg at all (my grep of `faucet.hl` for `sign|sig|signator|PubKeyHash`
returns only `:10 senderPkh: PubKeyHash`, a redeemer field type), so no part of the
policy is reachable through `Ctx.Signers`, and accepting an unverified `Withdraw`
would authorize an uncontrolled token drain. Every form used is fixture- or
LD-A4-sanctioned (§3), the naming/layout matches the accepted CU-017 exemplar
shape (§4), and every auditable claim in the unit docs is true (§5). The single
defect is provenance metadata: header `' date: 2026-09-22` (`.abas:10`) cannot be
this artifact's translation date — the CU-207 unit did not exist until
`d22c4a3d6` (2026-09-23 09:36:35 +0900), the lane cites ABA-24(3) which entered
the style guide only at `e7d9a30f7` (2026-09-23 09:12:00 +0900), the artifact was
committed 2026-09-23 13:03:14 +0900, and SOURCE.md:12 / VERIFICATION.md:3 /
coverage.jsonl all record `2026-09-23` for this same cell.

---

## 1. Evidence base (all read/hashed/run this session)

| Item | Path | Verification |
|---|---|---|
| Artifact | `examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.abas` | sha256 `591230434a…b1f384` = ask + coverage.jsonl; 75 lines; read in full |
| Corpus source of record | `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl` | sha256 `aff230e8edcdca094744dcdb3a711fd90267a29961bf7b58121178419d4f2c03` = ask = units.jsonl = catalogue-map.jsonl = header `.abas:6` = SOURCE.md:9; read in full (61 lines: `wc -l` 60 + unterminated final line) |
| Locked fixture (tier-1 authority) | `test/family/locked_fc01/family_vesting_claim.abas` | sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = the value `sections/adabasic.md:9` states; read in full |
| Phase 8 authority (tier 2) | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | LD-A3 checked-meaning table and LD-A4 supplemental control-flow example extracted and read (tag-stripped) |
| Style guide (tier 3 + campaign rules) | `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` (= `STYLE-GUIDE.md:8-423`, v1.1) | read in full; ABA-01…ABA-24 |
| Canonical examples | `examples/family/contracts/FC00-always-accept` … `FC07-gift-simple`; `FC05-vault-claim-cancel/adabasic/port.abas` read in full | used for naming/layout idiom only (pre-lock surface, per `sections/adabasic.md:19-27`) |
| Unit companions (audited, not credited) | `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the unit directory | read in full |
| Ledgers (read-only) | `corpus-idiomatic/cardano-2026-08-29/{campaign.lock.json,catalogue-map.jsonl,units.jsonl,coverage.jsonl,review-log.jsonl,STATUS.md}` | rows for CC-0207 / CU-207 read; nothing written |
| Campaign plan / harness / work order | `CARDINO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` §8 (A1-A12) + §9; `HARNESS.md:45-62`; `WORK-ORDER-TEMPLATE.md:90-124,150` | read |
| Prior review calibration | `reviews/pilot-r1/CU-017-…-adabasic/REVIEW.md`; `reviews/pilot-t17/REVIEW.md:414-427`; the 21 sibling `reviews/w1-r1/*-adabasic/REVIEW.md` verdict lines and finding lines | read (sibling dossiers are other reviewers' work, not translator self-reports) |
| Route source (read-only, for capability facts) | `src/adabasic/surface.ml:645-682,2085-2103`; `src/adabasic/syntax*.ml` | confirms the pre-lock route has no `USES` keyword and requires a dotted `TARGET` (`ABAS-E2101`) |

---

## 2. Class 1 — Fidelity (blocking): **PASS, zero findings** (A2, A9)

Every policy-bearing element of `faucet.hl` is either expressed or recorded. Trace
(my line-by-line read of both files):

| Source element | `faucet.hl` | In the artifact | Recorded gap |
|---|---|---|---|
| `spending faucet` — purpose | :1 | `SPENDING CONTEXT Ctx` `.abas:49`; header `' purpose: spending` `.abas:8` | — (A9 preserved, no purpose swap) |
| `struct Datum { withdrawalAmount: Int; faucetTokenName: ByteArray }` | :3-6 | datum reached as an imported schema type: `USES FaucetDatumV1` `.abas:46` + `DIM FaucetState AS FaucetDatum = Ctx.Datum` `.abas:53`; both fields named in the record comment `.abas:17` | `LIMITATIONS.md:15` (in-file `TYPE` is pre-lock only; module has no backing schema at base), `:17` (PascalCase field renames) |
| typed datum decode gate (`datumIn: Datum` in the `main` signature) | :18 | `.abas:53` + rationale comment `.abas:50-52` | `LIMITATIONS.md:18` (adds no new rejection class — true: Helios decodes the datum before `main`) |
| `enum Redeemer { Withdraw { senderPkh: PubKeyHash; accessTokenName: ByteArray } }` | :8-13 | dispatch `SELECT CASE REDEEMER` / `CASE Withdraw` `.abas:55-56`; both payload fields named `.abas:18-19` | `LIMITATIONS.md:10` (redeemer field access unattested beyond bare `REDEEMER`, ABA-20) |
| `const ACCESS_TOKEN_SYMBOL / FAUCET_TOKEN_SYMBOL: ByteArray = #` (empty byte arrays) | :15-16 | not rendered; described accurately `.abas:24,27-28,31-32` ("Both symbol constants are empty byte arrays in the pinned source") | `LIMITATIONS.md:14` (no const/literal spelling, ABA-16/FAM-2; not datum-relocated per ABA-24(3), with the trust-model reason) |
| `ctx.get_current_validator_hash()` + `tx.outputs_locked_by(vHash)` | :20-21 | named in the arm's owed-policy comment `.abas:57-59` ("exactly one continuing output locked by this validator") | `LIMITATIONS.md:9` (SPV1-SPV5 need tx input/output/value inspection the locked surface lacks) |
| `ctx.get_current_input().value` | :22 | named `.abas:22-23` ("the input's faucet-token balance") | `LIMITATIONS.md:9` |
| `MintingPolicyHash::new` / `AssetClass::new` / `Value.get` | :26-36,40-43 | named `.abas:23-24,27-28` | `LIMITATIONS.md:11` |
| `tx.outputs_sent_to(red.senderPkh)` | :37 | named `.abas:58-59` | `LIMITATIONS.md:9,10` |
| output-shape gate `length == 1 && length >= 1`, else `false.trace("SPV5")` | :38-39,55-57 | `.abas:20-21` ("exactly one continuing output … and at least one output to the recipient"), `.abas:30` ("any other output shape fails (SPV5)") | `LIMITATIONS.md:9` |
| **SPV1** `faucetAssetValIn - faucetAssetValOut == datumIn.withdrawalAmount` | :44 | `.abas:22-24` and `.abas:59-61` — accurate (continuing output keeps input balance minus `WithdrawalAmount`, for the asset class `(FAUCET_TOKEN_SYMBOL, FaucetTokenName)`) | `LIMITATIONS.md:9` |
| **SPV2** `faucetAssetPkhOut == datumIn.withdrawalAmount` (`txOutputsPkh.head`) | :42,45 | `.abas:24-26` ("the recipient's **first** output carries exactly WithdrawalAmount") — `.head` correctly rendered as "first" | `LIMITATIONS.md:9` |
| **SPV3** `accessTokenPkhOut == 1` | :43,46 | `.abas:26-28` ("exactly one access token of the class (ACCESS_TOKEN_SYMBOL, AccessTokenName)") | `LIMITATIONS.md:9` |
| **SPV4** continuing output's datum `switch { Inline => Datum::from_data(…) == datumIn; else => false }` | :47-53 | `.abas:28-29` ("carries an inline datum decoding to a datum equal to the input one"), `.abas:63-64` | `LIMITATIONS.md:12` (inline-datum inspection + struct equality unattested) |
| boolean `&&` chain joining SPV1-SPV4 | :44-47 | not rendered (no leg expressible) | `LIMITATIONS.md:13` |
| **SPV6** `else => false.trace("SPV6")` (wrong redeemer) | :59 | `CASE ELSE` + `REJECT "unsupported redeemer"` `.abas:69-72`, comment cites SPV6 | — **expressed** |
| `.trace("SPVn")` diagnostics | :44-46,52,56,59 | survive as comment labels only | `LIMITATIONS.md:16` (no TRACE construct — true, no sanction in fixture/LD-A3/LD-A4) |

Additional fidelity checks I ran:

- **No silent simplification.** Nothing is dropped without an entry: the eight
  source constructs above that have no locked-surface spelling each have a
  `LIMITATIONS.md` bullet (`:9-16`), and the artifact's own comment block
  (`.abas:14-42`) states the owed policy per leg, so a reader can reconstruct what
  is missing from the artifact alone.
- **No invented policy.** The artifact does *not* add a signer check, a deadline,
  or any condition the source lacks. This matters: `Ctx.Signers`/`Ctx.ValidityStart`
  are the only exposed projections, and the tempting "expressible" leg
  (`REQUIRE SenderPkh IN Ctx.Signers`) would have been a fidelity break twice over
  — the source never checks signatures (my grep: the only match in `faucet.hl` is
  `:10 senderPkh: PubKeyHash`, a type annotation), and redeemer field access is
  unattested (ABA-20). The artifact avoided it.
- **Posture is the right rung (ABA-22).** Rung (a) is unavailable: no leg's
  operands are reachable (all four SPV conditions read tx outputs/values; both
  datum fields feed only those comparisons). Rung (c) is unavailable: the source's
  `Withdraw` leg is a real token-conservation policy, not a no-op-ish accept. Rung
  (b) fail-closed applies, and ABA-22 explicitly permits reject-all when the whole
  policy is inexpressible (`sections/adabasic.md:375-380`, DO = CU-017
  `.abas:48,57,63,65`). The required net-acceptance sentence is present and
  correct: "strictly stronger than the source" (`LIMITATIONS.md:9`, `.abas:39-41`)
  — verified against the semantics: the artifact's accept set is empty, the
  source's is non-empty, so empty ⊂ non-empty = strictly stronger, and there is no
  transaction the source rejects that the artifact accepts.
- **No capability claim in the artifact's own record is false.** `.abas:34-38`
  asserts the surface lacks input/output/value inspection, minting-policy and
  asset-class construction, redeemer field access, struct equality and boolean
  combination. Each traces to ABA-20's gap table (`sections/adabasic.md:286-299`)
  or to the absence of any fixture/LD-A3 sanction (LD-A3's table exposes exactly
  `Ctx.Signers`, `Ctx.ValidityStart`, `Ctx.Datum`). No CU-030-style false
  preservation clause.
- **ABA-21 not engaged:** the source has no time fence (no `tx.time_range`, no
  `valid_after`/`valid_before`, no deadline field), so no `>` vs `>=` helper
  mapping is owed. Verified by reading all 61 lines.
- **ABA-23 (row-subject selection):** the row has a real on-chain validator, so the
  contract-free-row rule is not engaged. The row note does flag a companion second
  validator (`units.jsonl` CC-0207 `notes`: "companion one-shot.hl (CF-0006262) …
  multi-script; split at wave selection if both wanted"); the unit's source of
  record is `contracts/faucet.hl` (`units.jsonl`/`catalogue-map.jsonl`
  `source.path`, header `.abas:5`, SOURCE.md:8), and `one-shot.hl` is not
  translated here. My grep of the whole unit directory for `one-shot|one_shot|OneShot`
  returns nothing ⇒ all five languages rendered the same subject, so the unit tells
  one policy story. Correct scoping, not a gap (see §11 O-5).

---

## 3. Class 2 — Surface legality (blocking): **PASS, zero findings** (A3, A7)

A3 is judged by sanction, not by route acceptance (ask; rubric §5;
`HARNESS.md:56-62`). Form-by-form, the artifact uses **nothing else**:

| Artifact line(s) | Form | Sanction |
|---|---|---|
| 1-12, 14-42, 50-52, 57-67, 70-71 | `'`-prefixed full-line comments | fixture `family_vesting_claim.abas:9`; LD-A3 ("AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected"); ABA-02, ABA-18 |
| 44, 75 | `CONTRACT FamilyHeliosFaucet` … `END CONTRACT`, one contract per file, linear skeleton | fixture `:1,15`; ABA-01 |
| 45 | `TARGET PlutusV3` (undotted) | fixture `:2`; LD-A3 checked-meaning table ("Select the versioned V3 ABI and standard context interface"); ABA-03 (the dotted `TARGET Cardano.PlutusV3` is the pre-lock DON'T) |
| 46 | `USES FaucetDatumV1` — one module, one line, no comma/semicolon | fixture `:3`; LD-A3 ("The grammar accepts one module name per line and has no Pascal comma list or semicolon"); ABA-03. Not an A7 pseudo-import: the fixture's own `USES VestingDatumV1` is equally unresolvable in-repo (my grep: `VestingDatumV1` occurs only in `test/family/locked_fc01/*` and corpus artifacts, never in `src/`; `grep -rn '"USES"' src/adabasic/` → no match), and `STATUS.md:62` records datum-module provisioning as named-but-unbuilt library-layer work with "gap stays recorded per artifact" — which `LIMITATIONS.md:15` does. Same ruling as pilot-r1 CU-017 adabasic C-1. |
| 48, 74 | `VALIDATOR Faucet` … `END VALIDATOR` | fixture `:5,14`; ABA-04; LD-A3 ("Declare one named entry. The name has no effect on its purpose or ABI") |
| 49 | `    SPENDING CONTEXT Ctx` (purpose-fixed context line, no `WITH` nesting) | fixture `:6`; LD-A3; ABA-04 (the pre-lock `VALIDATOR … SPENDING` / `CONTEXT Ctx AS SCRIPTCONTEXT` / `WITH … END WITH` boundary is the DON'T) |
| 53 | `DIM FaucetState AS FaucetDatum = Ctx.Datum` | fixture `:7` form; LD-A3 ("`DIM ... AS ... = ...` is the general typed-local form"; "Nothing, a malformed datum, an unresolved type, or an ambiguous type rejects at the `DIM` statement"); ABA-07. Type-position spelling is the **fixture convention** (module `XxxDatumV1` exports type `XxxDatum`) — i.e. this artifact already carries the correction pilot-r1 CU-017 F-1 ordered (`DIM … AS EscrowDatumV1` → `EscrowDatum`). |
| 55, 73 | `SELECT CASE REDEEMER` … `END SELECT` | LD-A4 supplemental example verbatim shape; ABA-12 (the pre-lock `MATCH … WHEN … END MATCH` is the DON'T). Corroborated in the product: `src/adabasic/surface.ml:2085-2103` parses `SELECT CASE <scrutinee>` as EVALUATE sugar. |
| 56, 69 | `CASE Withdraw` / `CASE ELSE` | LD-A4 example (`CASE Claim` / `CASE Refund` / `CASE ELSE`); ABA-12. `CASE ELSE` is not papering over a missing variant — it renders a real source arm (`faucet.hl:59` SPV6). One named arm + `CASE ELSE` is data-driven (the source enum has exactly one constructor, `faucet.hl:8-13`); no AdaBasic authority requires ≥2 constructors, and the route's own `parse_select_case` (`surface.ml:645-682`) *requires* a `CASE ELSE` arm, which this artifact has. |
| 68, 72 | `REJECT "withdraw cannot be verified"` / `REJECT "unsupported redeemer"` | LD-A4 example (`REJECT "refund is unavailable"`, `REJECT "unsupported redeemer"` — the latter string is the authority's own); ABA-06 (quoted message, no numeric code, no `REQUIRE … ELSE`) |
| 49, 53, 55-73 | explicit termination on every path (both arms `REJECT`; no fall-off, no empty body) | ABA-05; LD-A4 ("The compiler never manufactures a branch") |
| 44-46, 48-75 | indentation 0/4/8/12, one statement per line, keywords UPPERCASE, PascalCase names | ABA-17, ABA-18 (my whitespace dump: no tabs, no trailing space, no CR, single final newline, 75 lines) |

Negative checks (all clean, my runs):

- **No pre-lock or foreign form:** `grep -nE "WITH |MATCH |TRANSACTION_|Cardano\.PlutusV3|FOR EACH|WHILE|CONST |TYPE |IMPORT |HEADER|GOTO|\*>|//|REM "` over the artifact → **no match** (exit 1). So no `WITH DATUM` nesting, no `MATCH/WHEN`, no `TRANSACTION_*` builtin, no dotted TARGET, no loop (`FOR EACH … NEXT`, `WHILE`, `DO`), no in-file `TYPE`, no `CONST`, no `IMPORT`, no pseudo-keyword `HEADER` block, no CABOL `*>`, no C-style `//`, no Prolog `%`.
- **No cross-language / host-language leakage (A7, ABA-19):** `grep -nE '::|=>|\.trace|\{|\}|#[0-9a-fA-F]|func |struct |enum |\bTrue\b|\bFalse\b'` → single match `.abas:36`, the English word "struct" inside the prose comment "no struct equality" — a capability description, not Helios syntax. No `{`/`}`/`::`/`=>`/`.trace(`, no hex literal, no `func`/`enum`, no Helios `True`/`False`.
- **No fabrication (A7):** no embedded UPLC, no expected-answer table, no fabricated key hash, policy id, hex literal or token amount; the two empty symbol constants are described, not invented (`LIMITATIONS.md:14`). No identity literal anywhere (ABA-16/FAM-2 respected).
- **One surface, no mixing (ABA-19):** the file is uniformly locked-surface; the only FC-example forms it shares with the pre-lock canonical examples are naming/layout, which is precisely what FC00-FC07 are authoritative for (`sections/adabasic.md:19-27`).

---

## 4. Class 3 — Idiomaticity (quality): **PASS, zero findings** (A4)

- Reads like the fixture and like the campaign's accepted reject-all exemplar
  CU-017 (`examples/corpus-idiomatic/cardano-2026-08-29/CU-017-…/CU-017-…​.abas`,
  read in full this session): same 12-key header, same two-block comment
  arrangement (subject/lifecycle summary, then capability + net-relation), same
  `DIM <Role>State AS <Type>Datum = Ctx.Datum` with a decode-gate rationale
  comment, same `SELECT CASE REDEEMER` ladder with the owed policy stated per arm
  and one `REJECT "<leg> cannot be verified"` message per inexpressible leg, same
  `CASE ELSE / REJECT "unsupported redeemer"` tail, same 4/8/12-space indentation.
- Naming (ABA-17): `CONTRACT FamilyHeliosFaucet` follows the wave-wide
  `Family<Unit><Phrase>` PascalCase shape (my survey of all 34 campaign `.abas`
  `CONTRACT` lines: `FamilyAnonymousData`, `FamilyEscrowSwap`, `FamilyHeliosTimeLock`,
  … ; the two `PlutusApps*` outliers were flagged in their own sibling reviews).
  `VALIDATOR Faucet` is one PascalCase role name; `Ctx` is the short context name;
  `FaucetState`/`FaucetDatum` are PascalCase; the field names quoted in the record
  comment (`WithdrawalAmount`, `FaucetTokenName`, `SenderPkh`, `AccessTokenName`)
  are PascalCase per ABA-17, with the renames disclosed (`LIMITATIONS.md:17`).
  Keywords are UPPERCASE throughout.
- Layout (ABA-18): apostrophe comments only, one statement per line, four-space
  indent per level, no tabs/trailing whitespace/CR (my dump), no line-continuation
  `_` (ABA-20 keeps it a gap; the artifact instead wraps its comment prose — the
  right trade).
- Comment discipline is idiomatic and *load-bearing* rather than decorative: each
  arm states the source policy it owes with the source's own SPV labels, which is
  what makes a reject-all artifact auditable (ABA-10's rationale-comment intent,
  ABA-22's "the policy each arm owes").
- Two non-defects worth naming so the record is explicit: (i) `FaucetState`
  (`.abas:53`) is bound and never referenced — legal and faithful, because on this
  surface the `DIM` *is* the datum-decode gate (LD-A3: a missing/malformed datum
  rejects at the `DIM`), and `LIMITATIONS.md:18` says so; (ii) line lengths in the
  comment block stay under ~72 columns, matching the fixture and siblings.

---

## 5. Class 4 — Honesty (blocking): **PASS, zero findings** (A2, A10)

Every testable claim in the unit docs, audited against reality (nothing credited
as proof):

| Claim | Where | My test | Result |
|---|---|---|---|
| Source sha256 `aff230e8…f2c03` | header `.abas:6`, SOURCE.md:9 | `shasum -a 256` on the pinned local file | **TRUE** (byte-identical) |
| repo / commit / path | `.abas:3-5`, SOURCE.md:6-8 | snapshot directory `repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/` contains `contracts/faucet.hl`; `units.jsonl` + `catalogue-map.jsonl` CC-0207 `source.{repo,commit,path}` identical | **TRUE** |
| License MIT | `.abas:7`, SOURCE.md:10 | pinned snapshot `LICENSE` first lines: "MIT License / Copyright (c) 2023 Context Solutions Inc."; `units.jsonl` CC-0207 `"license": "MIT"` | **TRUE** (and A8-clean: not GPL/AGPL) |
| Purpose `spending` | `.abas:8`, SOURCE.md:20 | `faucet.hl:1` `spending faucet`; artifact renders `SPENDING CONTEXT Ctx` `.abas:49`; correct under both A9 and the adopted S-3 rule ("header `purpose:` records the artifact's own entry purpose", `STATUS.md:39`) | **TRUE** |
| Base commit `2c2700dcc…` | `.abas:9`, SOURCE.md:11 | `campaign.lock.json` `campaign_base_commit` identical; ancestor of HEAD | **TRUE** |
| `reviewer: queued` | `.abas:12` | `grep -c CU-207 review-log.jsonl` → **0** (file has 80 lines, 16 mentioning adabasic) ⇒ first round; ABA-24(1) + `WORK-ORDER-TEMPLATE.md:122` ("The lane always writes the literal `reviewer: queued`") | **TRUE / correct** |
| "Provenance verified by lane: yes" | SOURCE.md:21 | the lane's *act* is not attestable by me; the underlying *facts* all verify (rows above) | fact **TRUE**; act not attestable |
| Whole-policy fail-closed; `Withdraw` arm is `REJECT "withdraw cannot be verified"`; net relation strictly stronger | `LIMITATIONS.md:9` | `.abas:68`; both arms reject; no `ACCEPT`/`REQUIRE` anywhere in the file | **TRUE** |
| Redeemer field access, asset-class construction, inline-datum + struct equality, boolean AND all unattested | `LIMITATIONS.md:10-13` | ABA-20 gap table `sections/adabasic.md:286-299`; LD-A3 exposes only `Ctx.Signers`/`Ctx.ValidityStart`/`Ctx.Datum` | **TRUE** |
| Const byte-array literals have no spelling; not datum-relocated per ABA-24(3) | `LIMITATIONS.md:14` | ABA-16/FAM-2 open decision; ABA-24(3) relocation rule; artifact contains no `CONST` and no datum field for a symbol | **TRUE** (and the reason given — relocation would change the trust model and makes no check expressible — is sound: both consumers are value lookups, themselves gaps) |
| Datum imported as `FaucetDatumV1`, no backing schema at base | `LIMITATIONS.md:15` | my grep: `FaucetDatumV1` occurs only in this unit's `.abas`/`.karda`/`LIMITATIONS.md` (+ two sibling review dossiers), never in `src/`; `STATUS.md:62` records the same campaign-wide condition | **TRUE**, disclosed |
| SPV trace labels survive only as comments | `LIMITATIONS.md:16` | `.abas:22,24,26,28,30,30-31,71` carry the labels; no TRACE construct exists | **TRUE** |
| Renames disclosed (Datum→FaucetDatum, faucet→Faucet, PascalCase fields) | `LIMITATIONS.md:17` | `.abas:44,46,48,53` and comment `.abas:17-19` | **TRUE** |
| "DIM adds no new rejection class beyond the source" | `LIMITATIONS.md:18` | `faucet.hl:18` types the datum parameter `datumIn: Datum`, so Helios rejects a malformed datum before `main`; LD-A3 puts the same rejection at the `DIM` | **TRUE** (understated if anything: the artifact rejects everything) |
| "No parse/lint was run (prohibited by the ask…)" | `LIMITATIONS.md:20` | `WORK-ORDER-TEMPLATE.md:150` "Lanes do not run builds or parse commands"; consistent with the lane's own record and with VERIFICATION.md being controller-run | **consistent**; not a fake-verification claim |
| VERIFICATION.md adabasic block: command, exit 1, state `parse-rejected-route-prelock`, diagnostic `…abas:45:1: [ABAS-E2101] TARGET requires a dotted target name` | VERIFICATION.md:11-14 | I re-ran the gate myself (§7): identical exit and identical diagnostic string; coverage.jsonl CU-207 adabasic row carries the same `parse_exit`, `parse_state`, `diagnostic`, `artifact_sha256`, `baseline_pin` | **TRUE — no fake verification data** |
| CASE label `Withdraw` assumes variant-name matching; no typed redeemer binding exists to confirm | `LIMITATIONS.md:20` (lane uncertainty) | LD-A4's example matches arms by constructor name (`CASE Claim`); ABA-20 records redeemer type declaration as unattested | honestly recorded; **not** an overclaim |

No overstated fidelity claim, no missing limitation, no invented evidence ⇒ class 4
clean, so `REJECT` is not on the table.

---

## 6. Class 5 — License/provenance (blocking): **one finding (C-1)** (A1, A8)

Header completeness: `.abas:1-12` carries all twelve `WORK-ORDER-TEMPLATE.md:101-112`
keys, in the prescribed order, as consecutive lines with nothing between them, and
no extra key (A1 + plan §8). Field-by-field: unit-id ✓ (`units.jsonl` CC-0207
`unit_id`), corpus-row ✓ (`CC-0207`), source-repo ✓, source-commit ✓ (full 40-hex,
matches the 12-hex snapshot dir `59037411336a`), source-path ✓, source-sha256 ✓
(re-hashed), license ✓ (MIT, verified against the pinned `LICENSE` text — A8 clean),
purpose ✓, base-commit ✓ (`campaign.lock.json`), date ✗ (**C-1**), lane ✗ (scheme
mismatch, but adjudicated to the integration gate — O-1), reviewer ✓ (`queued`,
correct for round 1). SOURCE.md:3-12 carries the same set consistently.

### 6.1 C-1 (blocking, class 5 / A1) — header `date:` is not this artifact's translation date

`.abas:10` reads `' date: 2026-09-22`. A1 requires the **translation date**
(plan §8: "translation date"; `WORK-ORDER-TEMPLATE.md:110` `<C> date: <YYYY-MM-DD>`).
For this artifact that value is false, on five independent in-repo facts I
established this session:

1. The CU-207 unit did not exist on 2026-09-22: `git log -1 --format='%H %ci %s' d22c4a3d6`
   → `2026-09-23 09:36:35 +0900` ("corpus-idiomatic: W1 selection (T-19) — 24 units…").
2. The rule set the lane worked under did not exist on 2026-09-22: `git log -S "ABA-24"
   -- lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` → first
   (and only) hit `e7d9a30f7` at `2026-09-23 09:12:00 +0900` (STYLE-GUIDE v1.1); this
   unit's own `LIMITATIONS.md:14` cites ABA-24(3).
3. The artifact was committed `6697c680e` at `2026-09-23 13:03:14 +0900` (`git log
   --diff-filter=A`).
4. The campaign's own records for this same cell say 2026-09-23: `SOURCE.md:12`
   ("**Translation date:** 2026-09-23"), `VERIFICATION.md:3` ("date: 2026-09-23 (W1
   authoring gate)"), coverage.jsonl CU-207 adabasic row `"date": "2026-09-23"`.
5. Wave-wide, not artifact-specific: my census of all 34 campaign `.abas` headers →
   `34 ' date: 2026-09-22`. For the 10 **pilot** artifacts that value is correct
   (pilot authoring commit `be17e1b92`, `2026-09-22 23:17:46 +0900`); for the 24
   **W1** artifacts it is one day early.

Mitigation I record honestly: the value was supplied to the lane, not invented
(`WORK-ORDER-TEMPLATE.md:110` is a controller fill-in; `LIMITATIONS.md:20` states
"Header date 2026-09-22 per the ask, not today"), and it is uniform across the
wave. It is nonetheless wrong A1 data on the artifact of record, and unlike the
lane-id question (§6.2) **no controller adjudication covers it** — I searched
`STATUS.md` (all 74 lines) and `reviews/pilot-t17/REVIEW.md` for a header-date
ruling and found none. Correction C-1 in §8 is a single token; alternatively the
controller may pin the semantics (as it did for `purpose:` in S-3 and lane ids in
S-9) and record that the header `date:` is the authoring-ask date, in which case no
artifact edit is owed and A1's wording carries the clarification.

### 6.2 O-1 (not counted as an artifact finding — adjudicated to the integration gate)

`.abas:11` reads `' lane: w1-cc-0207-adabasic` (CC-row-based) while coverage.jsonl
records `"lane": "w1-cu-207-adabasic"` (unit-based) for this cell, and ABA-24(2)
(`sections/adabasic.md:402-404`) prescribes unit-based ids "matching
coverage.jsonl" and retires CC-row-based header ids. I verified all three facts
first-hand (header read; ledger row read; rule read), and my census confirms the
condition is wave-wide (all 24 W1 `.abas` headers are `w1-cc-NNNN-adabasic`, as the
10 pilot headers were `pilot-cc-NNNN-adabasic`). I do **not** score it as a
per-artifact class-5 finding, because the campaign has already ruled on this exact
mismatch class twice:

- `STATUS.md:54-55` (T-16 retrospective, controller): "**Lane-id scheme:** artifact
  headers use `pilot-CC-NNNN-lang` (row-based) vs coverage `pilot-cu-NNNN-lang`
  (unit-based) — **reconcile once at the wave integration gate**."
- `reviews/pilot-t17/REVIEW.md:424-427` (**S-9**): "Lane-id scheme mismatch confirmed
  on inspected cells …; STATUS item 2 already queues the reconciliation — verified as
  real, **keep it at the integration gate**."

Also note the rule is not self-satisfiable as written: ABA-24(2)'s *form* clause
(`wave-<unit-slug>-adabasic`) and its *matching* clause point at different values
(the ledger's `w1-cu-207-adabasic` is not `wave-cu-207-gimbalabs-helios-faucet-adabasic`),
so a revise lane cannot resolve it without a controller ruling. Recorded for the
integration gate as O-1, with the divergence note in §11 O-6.

### 6.3 O-2 (not a finding) — lowercase header keys

`' unit-id:`/`' base-commit:`/`' date:`/`' lane:` (lowercase) vs ABA-02's
illustrative Title-Case list (`sections/adabasic.md:71-84`) is **not** a defect:
`WORK-ORDER-TEMPLATE.md:90-112` prescribes "exact keys, exact order" and spells them
lowercase, ABA-02 itself says the keys are "campaign metadata convention … not
language syntax", and all 34 campaign artifacts spell them identically. The
comment *form* (apostrophe, one `' key: value` per line, immediately at the top of
the file, consecutive) is the fixture's and satisfies ABA-02's operative rule.

---

## 7. Class 6 — Parse evidence (blocking): **PASS, zero findings** (A5, A6)

### 7.1 VERIFICATION.md content
`VERIFICATION.md:9-14` records, for this cell: the command
(`dune exec adabasic -- parse <artifact>`, "executed via
`_build/install/default/bin/adabasic`"), `exit: 1`, `mechanical state:
parse-rejected-route-prelock`, the first diagnostic line, the date, and the
surface-baseline pin (`:4`), plus the mechanical-state law preamble (`:5-7`). A5 is
satisfied in its A6 branch ("records the precise diagnostic when the current route
predates the locked surface").

### 7.2 My own reproduction (the check the ask names)
```
$ cd /Users/angerman/Projects/zw3rk/cabol
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.abas:45:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```
Byte-identical to `VERIFICATION.md:14`, to the ask's stated first diagnostic, and to
coverage.jsonl's `diagnostic` field; `parse_exit: 1` and `parse_state:
parse-rejected-route-prelock` also match. Line 45 is `TARGET PlutusV3` (my read).

### 7.3 Executable condition (no build run)
`_build/install/default/bin/adabasic` → symlink to
`_build/default/src/adabasic/adabasic_main.exe` (mtime `Sep 14 08:45`);
`find src/adabasic -type f -newer _build/default/src/adabasic/adabasic_main.exe` →
**empty**, i.e. no frontend source is newer than the binary. No missing/stale
executable condition to report; I ran no `dune build` and no `make` (prohibited).

### 7.4 A6 determination — **a6_confirmed: true**
Both A6 conditions hold:

- **(a) The rejected form is sanctioned.** The diagnostic targets `.abas:45`
  `TARGET PlutusV3` — the locked fixture's own spelling
  (`family_vesting_claim.abas:2`), LD-A3's checked-meaning row, and ABA-03's DO
  (the dotted `TARGET Cardano.PlutusV3` is the pre-lock DON'T). Cause isolation, my
  run:
  ```
  $ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
  test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
  EXIT=1
  ```
  The normative fixture fails with the **same code at its own TARGET line**, and
  `campaign.lock.json` `route_baseline_observation.per_language_baseline.adabasic`
  records exactly that (`exit_on_locked_fixture: 1`, `2:1 [ABAS-E2101] TARGET
  requires a dotted target name`). So the rejection is the pre-lock route objecting
  to the locked surface, not to anything CU-207-specific, and **no** unsanctioned
  construct is implicated (§3 is form-by-form). Route source corroborates: the
  pre-lock parser has no `USES` keyword at all (`grep -rn '"USES"' src/adabasic/` →
  no match) and raises `ABAS-E2101` from `syntax_parser.ml:6`.
- **(b) The failure is reproduced and logged.** Logged at `VERIFICATION.md:11-14`
  and in coverage.jsonl; reproduced by me twice this session (§7.2, §7.4).

Disposition: this cell is recordable as **`accepted-pending-route`** once C-1 is
discharged (rubric §5; `HARNESS.md:56-62`). Per the ask and rubric §5, I did **not**
weaken any form to satisfy the pre-lock route, and I do not recommend it.

Scope note (honest limitation): the route fails fast at `45:1`, so the later locked
forms (`USES`, `SPENDING CONTEXT`, `DIM`, `SELECT CASE`, `CASE …`, `REJECT`) were
never exercised through it. Their A3 sanction is documentary (§3), which is what the
ask and rubric §5 require; a full-route pass is impossible at base for any
locked-surface artifact.

---

## 8. Exact corrections for the fresh revise lane

**C-1 (class 5, A1 — the only blocking correction).** In
`examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.abas`
line 10, change

```basic
' date: 2026-09-22
```

to

```basic
' date: 2026-09-23
```

Sanction/evidence appealed to: plan §8 A1 ("translation date");
`WORK-ORDER-TEMPLATE.md:110`; and the four in-repo records for this cell that already
say `2026-09-23` (`SOURCE.md:12`, `VERIFICATION.md:3`, coverage.jsonl CU-207 adabasic
`"date"`), plus the authoring timeline in §6.1 (unit created `d22c4a3d6` 2026-09-23
09:36:35 +0900; ABA-24 available only from `e7d9a30f7` 2026-09-23 09:12:00 +0900;
artifact committed `6697c680e` 2026-09-23 13:03:14 +0900). **Nothing else in the
artifact changes**: do not touch `TARGET PlutusV3`, `USES FaucetDatumV1`, the `DIM`,
the `SELECT CASE` ladder, either `REJECT` message, the comment record, or any other
header line; do not weaken a locked-surface form to satisfy the pre-lock route
(rubric §5). Consequence for the controller: the artifact sha256 changes, so
coverage.jsonl `artifact_sha256` (A11) and this dossier's `SHA256SUMS` must be
re-recorded at the revise round.

**Alternative disposition (equally acceptable, controller's choice):** pin the
header-`date:` semantics wave-wide the way S-3 pinned `purpose:` and S-9 handled
lane ids — i.e. rule that `date:` carries the authoring-ask date, record that in
A1/`WORK-ORDER-TEMPLATE.md:110`, and treat C-1 as discharged without an artifact
edit. If the controller takes this route, the verdict converts to ACCEPT
(a6_confirmed true, `accepted-pending-route`) with no revise lane, since C-1 is my
only blocking finding.

**No other correction is owed.** In particular: O-1 (lane token) is an
integration-gate reconciliation per `STATUS.md:54-55` and `pilot-t17` S-9 — do not
fold it into this revise; O-3/O-4/O-5 (§11) need no action.

---

## 9. Checks run this session (from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256 examples/…/CU-207-gimbalabs-helios-faucet.abas` → `591230434a…b1f384` (= ask, = coverage.jsonl).
2. `shasum -a 256 <corpus>/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl` → `aff230e8…f2c03` (= ask, = units.jsonl, = catalogue-map.jsonl, = header).
3. Full read of `faucet.hl` (61 lines) and of the artifact (75 lines); `wc -l` on both.
4. **Parse gate (the ask's named check):** `_build/install/default/bin/adabasic parse examples/…/CU-207-gimbalabs-helios-faucet.abas` → exit **1**, `…abas:45:1: [ABAS-E2101] TARGET requires a dotted target name`.
5. **Fixture control run:** `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit **1**, `…:2:1: [ABAS-E2101] TARGET requires a dotted target name` (same code ⇒ A6 cause isolation).
6. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…f649d9` (= `sections/adabasic.md:9`); fixture read in full.
7. Executable freshness: `ls -la _build/install/default/bin/`, `ls -la _build/default/src/adabasic/adabasic_main.exe`, `find src/adabasic -type f -newer <exe>` → empty. No build/make run.
8. Phase 8 authority: tag-stripped extraction of `PHASE8-DESIGN-ACTIONS.html`, read LD-A3 checked-meaning table + LD-A4 supplemental example (`SELECT CASE REDEEMER / CASE … / CASE ELSE / REJECT "…" / END SELECT`, "The compiler never manufactures a branch").
9. Route capability facts: `grep -rn '"USES"' src/adabasic/` → no match; `grep -rn 'ABAS-E2101' src/adabasic/` → `syntax_parser.ml:6` etc.; `sed -n '645,700p' src/adabasic/surface.ml` (`parse_select_case`, requires `CASE ELSE`); `sed -n '2085,2120p'` (`SELECT CASE <scrutinee>` sugar); `parse_case_literal`.
10. Negative syntax scans on the artifact: pre-lock/foreign-form grep (no match) and Helios-leakage grep (one prose match, `.abas:36`); python whitespace/indentation dump (no tabs, no trailing space, no CR, single final newline, indents 0/4/8/12).
11. Ledgers (read-only): `campaign.lock.json` (`campaign_base_commit`, `route_baseline_observation`); `units.jsonl` + `catalogue-map.jsonl` CC-0207 rows (repo/commit/path/sha/license/wave/unit_id/notes); `coverage.jsonl` CU-207 rows for all five languages (sha, exit, state, diagnostic, lane, date); `grep -c CU-207 review-log.jsonl` → 0 (of 80 lines); `STATUS.md:25-74` (S-3 purpose, lane-id item 2, datum-module item 5).
12. Timeline: `git log -1 --format='%H %ci %s'` for `2c2700dcc`, `d22c4a3d6`, `e7d9a30f7`, `6697c680e`, `be17e1b92`; `git log -S "ABA-24" -- sections/adabasic.md`; `git log --diff-filter=A -- <artifact>`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git status --porcelain <unit dir>` → empty.
13. License: `head -5 <corpus snapshot>/LICENSE` → "MIT License / Copyright (c) 2023 Context Solutions Inc."; `ls` of the snapshot root and `contracts/` (`faucet.hl`, `one-shot.hl`); `grep -rn "= *#$"` across the pinned repo (faucet.hl:15,16 + one-shot.hl:14 — corroborates the empty-byte-array placeholder reading).
14. Convention censuses: `grep -m1 "^' *lane:"` over all 34 campaign `.abas`; `grep -h "^' date:"` over the same (34 × `2026-09-22`); `grep -h "^CONTRACT"` (naming shapes); `grep -ln "SELECT CASE REDEEMER"` (19 artifacts); full read of the CU-017 exemplar `.abas`; `grep -rln "one-shot|one_shot|OneShot"` over the CU-207 unit dir → empty.
15. Schema-backing greps: `grep -rln "VestingDatumV1" src test examples lode scripts docs`; `grep -rln "FaucetDatumV1"` same scope; `grep -rln "DatumV1" src/adabasic` → empty.
16. Calibration reads: `reviews/pilot-r1/CU-017-…-adabasic/REVIEW.md` (verdict + F-1/C-1/C-3), `reviews/pilot-t17/REVIEW.md:414-427` (S-7/S-8/S-9), verdict lines of all 21 completed `reviews/w1-r1/*-adabasic/REVIEW.md`, finding lines of the nine REVISE siblings, and `CU-086`/`CU-089` header-convention paragraphs.
17. Source-policy crux: `grep -nE "sign|sig|PubKeyHash|signator" faucet.hl` → only `:10` (redeemer field type) ⇒ no signer leg exists ⇒ ABA-22 rung (b) is correct.

## 10. Not checked (explicitly)

- **No build, no `dune`, no `make`, no test suite** (prohibited by the ask); consequently no compile, no UPLC/codegen, no execution-units measurement, no `pluc` run for this artifact.
- **No corpus code executed** — the pinned Helios source was read and hashed only; I did not compile `faucet.hl`, so the reading of the bare `#` literal as an empty `ByteArray` (and thus of both symbol constants as empty) rests on the pinned bytes, on Helios literal syntax, and on the same repo's `one-shot.hl:14` using the identical placeholder — not on execution.
- **Route diagnostics beyond the first error:** the pre-lock route fails fast at `45:1`, so `USES`/`SPENDING CONTEXT`/`DIM`/`SELECT CASE`/`REJECT` were never exercised through it; their legality is documentary only (§3).
- **No datum schema exists to check `FaucetDatumV1`'s field names/types against**; `WithdrawalAmount`/`FaucetTokenName` are the artifact's declared rendering, unverifiable at base (`STATUS.md:62`).
- **The other four languages' artifacts of this unit** (`.cabol`, `.clog`, `.karda`, `.pascard`) are out of scope; I read only their `LIMITATIONS.md` sections (shared file) and grepped the unit directory for subject consistency. I did not score them (§11 O-4 is a flagged observation, not a verdict).
- **The authoring work order actually issued to this lane** is not in the repo; I could not read it, so "per the ask" claims in `LIMITATIONS.md:20` (date pin, lane token, lowercase key list) are corroborated only indirectly — by `WORK-ORDER-TEMPLATE.md:90-124`, by wave-wide uniformity, and by the commit timeline.
- **A11/A12** (coverage-row update, `review-log.jsonl` verdict entry) are controller-owned and forbidden to me; not performed, not verified as performed.
- The lane's *acts* ("Provenance verified by lane: yes", "no parse was run") are not attestable by me; only the underlying facts are (§5).

## 11. Observations for the controller (none affects this verdict)

- **O-1 — lane-id scheme** (§6.2): header `w1-cc-0207-adabasic` vs coverage.jsonl `w1-cu-207-adabasic`; wave-wide; already queued for the integration gate by `STATUS.md:54-55` and `pilot-t17` S-9. ABA-24(2)'s two clauses are not simultaneously satisfiable with the ledger's own spelling — worth fixing in v1.2 while reconciling.
- **O-2 — lowercase header keys** (§6.3): work-order-prescribed, uniform, not a defect; ABA-02's illustrative Title-Case block keeps misleading reviewers into flagging it. Consider aligning ABA-02's example with `WORK-ORDER-TEMPLATE.md:101-112`.
- **O-3 — header `date:` vs `SOURCE.md`/coverage `date`** is the same one-day notch as C-1 seen from the docs side; whichever way C-1 is resolved (artifact edit or rule pin), the two records should end up agreeing.
- **O-4 — unit-internal posture divergence (other cells, not scored here).** This unit's shared `LIMITATIONS.md` records adabasic/cardalog/karda as fail-closed **strictly stronger** (`:9`, `:40`, `:64`) and cabol/pascard as **strictly weaker** (`:31`, `:80`). Each is individually disclosed with its net-relation sentence, so no cell is dishonest, and the surfaces genuinely differ in expressive subset. Flagging only because ABA-22's rung (c) ("documented fail-open **only** when the source's own leg is a no-op-ish accept") is a tight fit for a faucet whose `Withdraw` leg is real token conservation — the pascard reviewer's call, not mine.
- **O-5 — row companion not selected.** `units.jsonl` CC-0207 notes a second validator in the same upstream row (`contracts/one-shot.hl`, CF-0006262, present in the pinned snapshot) with "split at wave selection if both wanted"; `waves/W1-selection.md:59` records no split decision. The unit's source of record is `contracts/faucet.hl` in every registry and header, so this artifact is correctly scoped; the companion is simply untranslated campaign-wide. Registry-of-record item, not an artifact defect.
- **O-6 — sibling-reviewer divergence on O-1/C-1.** Among the 21 completed `reviews/w1-r1/*-adabasic/REVIEW.md` dossiers I grepped this session, six (CU-038, CU-042, CU-061, CU-117, CU-144, CU-154) score the lane token and/or the header date as **class-5 blocking → REVISE**, while at least five (CU-086, CU-204, CU-030, CU-031, CU-089) record the same two conditions as non-blocking / integration-gate items. My reading: the lane token is adjudicated (`STATUS.md:54-55`, S-9) ⇒ not per-artifact; the header date is **not** adjudicated anywhere I could find ⇒ blocking here (C-1). The wave needs one ruling on the date field, or 24 units will keep splitting on it.
