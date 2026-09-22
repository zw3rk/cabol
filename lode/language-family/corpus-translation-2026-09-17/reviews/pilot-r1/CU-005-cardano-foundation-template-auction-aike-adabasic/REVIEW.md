# REVIEW — CU-005-cardano-foundation-template-auction-aike x adabasic

**Verdict: ACCEPT** (route rejects the locked surface → record as **accepted-pending-route**; **A6 confirmed: true**)

- Campaign: corpus-idiomatic translation (plan `lode/language-family/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`), pilot review round 1 (T-14)
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes)
- Reviewer identity: model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context, reasoning **xhigh**; date **2026-09-22**; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: `git cat-file -t` → `commit`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → true). Reviewer is not the author; translator self-report was **not** requested, read, or reconstructed (bias control, plan §9).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.abas`
  sha256 `9d0e35eb04aae3ae57c961f230385d55b3d8364fecb13e2d49c88ec684bc81c9` — **verified with `shasum -a 256`, matches the ask**.
- Source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/auction/onchain/aiken/validators/auction.ak`
  sha256 `eda26f23657386b94b302972cf9d0fb73dbe7644bfc4d1e59ac6f779e5bdc6da` — **verified with `shasum -a 256`, matches the expected value**; read in full (407 lines).
- Locked fixture: `test/family/locked_fc01/family_vesting_claim.abas` sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — **verified**, content byte-identical to the style-guide reproduction.

---

## 1. Checks run (commands and results, all executed 2026-09-22 from the repo root)

| # | Command | Result |
|---|---|---|
| C1 | `shasum -a 256 <artifact> <corpus source>` | `9d0e35eb…` and `eda26f23…` — both match the ask |
| C2 | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` + full read | `964b9604…` matches style-guide pin |
| C3 | `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.abas` | **exit 1**; stderr (full, untruncated): `examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name` |
| C4 | `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` | exit 1; `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` — same code at the fixture's own `TARGET PlutusV3` line; matches HARNESS.md "Baseline route evidence" |
| C5 | `git log --oneline 2c2700dcc..HEAD -- src/adabasic` | empty — `src/adabasic` unchanged base→HEAD |
| C6 | `git log -1 --format='%h %ad %s' -- src/adabasic`; binary mtime | last change `a9e0cadcf Sun Sep 13 14:35:54 2026`; `_build/default/src/adabasic/adabasic_main.exe` mtime Sep 14 08:45 → binary post-dates the last source change; parse reproduction is at the base-commit route. No build was run (prohibited); binary was present and not stale |
| C7 | `grep -rn "VestingDatumV1\|AuctionDatumV1" src/` | empty — neither schema module exists as a product at base (LIMITATIONS line 7 claim **true**) |
| C8 | corpus catalogue: `grep CC-0005 manifest/contracts.jsonl` (corpus root, read-only) | row fields: `"Script purpose": "Spending"`, Category `Marketplace / auction`, contract name matches SOURCE.md |
| C9 | `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` (corpus) | `MIT License / Copyright (c) 2025 Cardano Foundation` — header `license: MIT` correct |
| C10 | repo-root `LICENSE` of pinned checkout; `auction/onchain/aiken/aiken.toml` | root LICENSE = MIT; sub-project aiken.toml declares `license = "Apache-2.0"` (see observation O-2) |
| C11 | `ls repositories/ | grep -i "sidan\|vodka\|mocktail"` | no match — vodka/mocktail helpers genuinely non-vendored; `aiken.toml` declares `sidan-lab/vodka 0.1.23` as an unfetched dependency (LIMITATIONS claims corroborated) |
| C12 | citation-level audit of every line reference in LIMITATIONS.md (adabasic section) against `auction.ak` and the fixture | all accurate: `:75` (`highest_bidder == ""` in mint), `:146` (BID refund sentinel test), `:203` (END sentinel branch), `:214` (`key_signed(extra_signatories, seller)` — no-bid branch only), `:396` (`extra_signatories: []` in `should_settle_auction` — with-bid settle without seller signature), `:77`/`:208` (valid_before/valid_after semantics comments), `:43-83` (mint arm), `:179` (`WITHDRAW -> fail`), `:253-406` (test blocks), `fixture:11` (`>=` line) |
| C13 | header vs `WORK-ORDER-TEMPLATE.md` §7 ("exact keys, exact order", twelve keys) | artifact lines 1–12 match key-for-key, in order, consecutive, no extras; `reviewer: queued` correct for round 1 |
| C14 | precedent check: `head -14` of CU-041 `.abas` (accepted through earlier review rounds) | identical lowercase twelve-key header convention |
| C15 | file hygiene: `file`, tab grep, trailing-whitespace grep, final-byte `xxd` | ASCII text, no tabs, no trailing whitespace, ends with `\n`, max line length 81 (line 6, the sha256 header key) |
| C16 | Phase 8 authority read: LD-A2/LD-A3/LD-A4/FAM-1/FAM-2 full text extracted from `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | quoted in §3 below |
| C17 | style authorities read: `sections/adabasic.md` (ABA-01…ABA-20), locked fixture, `examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas` (tier-3; confirmed pre-lock: dotted TARGET, `TYPE…AS CONSTR`, `MATCH/WHEN`, `TRANSACTION_*` — none used by the artifact), `waves/W0-pilot-selection.md` row 6 (CU-005: W2, MIT, stateful, vodka note) | — |

## 2. Fidelity (class 1 — blocking): **PASS**

Full trace of `auction.ak` (policy-bearing content; line numbers are the source's):

| Source | Content | Artifact treatment | Recorded? |
|---|---|---|---|
| `:43-83` mint arm (START): single script output `:53`, inline datum `:57`, seller signed `:74`, `highest_bidder == ""` `:75`, `highest_bid >= 0` `:76`, `valid_before(expiration)` `:80`, asset present `:81` | minting purpose | Not representable: only `SPENDING CONTEXT` is sanctioned (LD-A3; ABA-20 row 1 — "never write `MINTING CONTEXT …` by analogy"). Arm dropped **with every guard enumerated** | LIMITATIONS line 1; artifact comment `:21-26` |
| `:94-106` spend preamble: input lookup, `expect Some(datum_data)` | boundary decode | `SPENDING CONTEXT Ctx` + `DIM AuctionState AS AuctionDatum = Ctx.Datum` (line 19) — LD-A3: presence/shape reject at the DIM before policy execution | boundary semantics of the locked form |
| `:114-174` BID: continuing output `:121`, `valid_before` `:160`, `new_bid > highest_bid` `:161`, new-bidder signed `:162`, invariance `:163-165,169`, asset in/out `:166-167`, conditional refund `:145-157`, lovelace non-decrease `:172` | state-machine bid | **Fail-closed** `CASE Bid REJECT "bid policy is not enforceable on this surface"` (lines 35-36). Fail-open (`ACCEPT`) would have been the fidelity break; every guard needs output iteration/value predicates/upper-bound spelling — none sanctioned (ABA-13, ABA-08, ABA-20) | LIMITATIONS lines 2, 3; artifact comment `:28-33` |
| `:179` `WITHDRAW -> fail` | always-fail | `CASE Withdraw REJECT "withdraw path is intentionally disabled"` (lines 37-38) — faithful | — |
| `:184-239` END: `valid_after(expiration)` `:210/:231`; no-bid sub-branch `:203-215` (item to seller, no continuing output, one asset output, **seller signed `:214`**); with-bid sub-branch `:216-238` (item to winner, seller output ≥ 1, seller paid ≥ highest_bid, **no signature**) | settle | `CASE Settle` (lines 39-51): `REQUIRE Ctx.ValidityStart > AuctionState.Expiration` (line 43) + `REQUIRE AuctionState.Seller IN Ctx.Signers` (line 50) + `ACCEPT`. Output checks unexpressible (recorded); sentinel `highest_bidder == ""` unexpressible (FAM-2 open literal spelling), so the two sub-branches collapse with the seller signature made **unconditional — a fail-closed tightening of the with-bid branch**, explicitly disclosed with exact citations (`:214`, `:396`) | LIMITATIONS lines 4, 5; artifact comment `:44-49` |
| `:245-247` `else(_) { fail }` | other purposes | Covered by the `SPENDING` purpose constraint (LD-A3: wrong purpose rejects at `SPENDING CONTEXT`) + `CASE ELSE REJECT "unsupported redeemer"` (lines 52-53) | LIMITATIONS line 8; artifact comment `:25-26` |
| `:32-36` `Action { BID WITHDRAW END }` | redeemer constructors | `CASE Bid / Withdraw / Settle` — positional order preserved (0/1/2); rename recorded with sound rationale (`END` collides with case-insensitive `END VALIDATOR`/`END SELECT`; PascalCase labels per LD-A4 `Claim`/`Refund` and ABA-17) | LIMITATIONS line 6 |
| `:253-406` three Aiken tests | host-side tests | Not translated — tests are not on-chain policy | LIMITATIONS line 7 |
| literals | — | No policy-bearing literal exists in the spend path beyond the `""` sentinel (recorded, line 5); `expiration`/`seller` come from the datum; test-only values (`3_000_000` etc.) correctly not carried | — |

Judgments on the two deviation points the lane flagged:
- **Strict `>` (artifact line 43)**: source semantics are `valid_after(range, point) <=> range.lower_bound > point` (source's own comment `:208`). `>=` would admit settlement at `lower_bound == expiration` — a fail-open boundary alteration. `>` is the faithful rendering; sanctioned (see §3). LIMITATIONS line 10 + uncertainty (1) disclose the operator choice honestly.
- **Unconditional seller signature (line 50)**: a fail-closed *strengthening* (source's with-bid branch requires no signature, `:230-237`, corroborated by test `:396`), not a silent drop; it preserves the no-bid branch's `:214` authorization and is the only expressible authorization once output checks are gaps. Honestly recorded (LIMITATIONS line 5) with the exact trade-off stated. Per the ask: the recording is judged, not the gap — the recording is accurate and complete.

Purpose handling (A9): corpus catalogue row CC-0005 states `"Script purpose": "Spending"` (C8); the header `purpose: spending` states the row's purpose unchanged (WORK-ORDER-TEMPLATE §7: "never changed"); the source code's additional mint arm is recorded as a capability gap (LIMITATIONS line 1 + artifact comment). **No purpose swap; dual-arm source handled exactly as the ask permits.**

No fidelity finding.

## 3. Surface legality (class 2 — blocking): **PASS**

Every form in the artifact, against its sanction:

| Artifact line(s) | Form | Sanction |
|---|---|---|
| 1-12 | `' key: value` comment header | LD-A3 ("Apostrophe and REM introduce comments"); ABA-02; exact keys/order per WORK-ORDER-TEMPLATE §7 |
| 13/56 | `CONTRACT FamilyAuction` … `END CONTRACT` | fixture `:1,15`; ABA-01 (skeleton order CONTRACT→TARGET→USES→validator→END CONTRACT respected) |
| 14 | `TARGET PlutusV3` | fixture `:2`; ABA-03 (locked spelling, **not** the pre-lock dotted `Cardano.PlutusV3`) |
| 15 | `USES AuctionDatumV1` | fixture `:3` pattern; ABA-03 one module per line. Module not resolvable at base — identical situation to the fixture's own `VestingDatumV1` (C7: neither exists in `src/`); honestly recorded (LIMITATIONS line 7 + uncertainty (2)). Not a pseudo-import: it mirrors the locked fixture's own pending schema-product pattern |
| 17-18 | `VALIDATOR Auction` + `SPENDING CONTEXT Ctx` | fixture `:5-6`; LD-A3 boundary table; ABA-04 |
| 19 | `DIM AuctionState AS AuctionDatum = Ctx.Datum` | fixture `:7`; LD-A3 ("`DIM ... AS ... = ...` is the general typed-local form"); ABA-07 |
| 21-33, 40-49 | apostrophe rationale comments | fixture `:9`; ABA-18 |
| 34-54 | `SELECT CASE REDEEMER` / `CASE Bid|Withdraw|Settle` / `CASE ELSE` / `END SELECT` | **LD-A4 supplemental example verbatim shape** (Phase 8: `SELECT CASE REDEEMER / CASE Claim … CASE Refund / REJECT "refund is unavailable" … CASE ELSE / REJECT "unsupported redeemer" / END SELECT`); ABA-12. All three typed variants explicit; `CASE ELSE` kept for totality, not papering over a missing variant |
| 36, 38, 53 | `REJECT "…"` with quoted message | LD-A4 example; ABA-06 (no numeric codes, no `REQUIRE…ELSE`) |
| 43 | `REQUIRE Ctx.ValidityStart > AuctionState.Expiration` | `REQUIRE` + `Ctx.ValidityStart`: fixture `:10-11`, LD-A3 (checked PosixTime property; closed t → t, open t → t+1; no wall-clock/sentinel — none used). Operator `>`: LD-A3's action heading is "policy uses **typed BASIC expressions**", and the authority states `IN` "is not recognized only for this statement shape" — i.e. the policy language is the ordinary typed expression language, of which strict comparison is a core operator; no authority prohibits `>`; ABA-14's DON'Ts (pre-lock builtin, wall-clock, sentinels) do not apply; `>` is *required* for fidelity to `valid_after` strictness (§2). **Judged sanctioned** |
| 50 | `REQUIRE AuctionState.Seller IN Ctx.Signers` | fixture `:10` verbatim shape; LD-A3 (`IN` ordinary typed membership); ABA-15 |
| 51 | `ACCEPT` | fixture `:13`; ABA-05 — every path terminates explicitly (REJECT×3, REQUIRE→ACCEPT) |
| 55 | `END VALIDATOR` | fixture `:14`; ABA-04 |

Negative checks: no pre-lock forms anywhere (no dotted TARGET, `TYPE…AS CONSTR/RECORD`, `VALIDATOR x SPENDING`, `CONTEXT…AS SCRIPTCONTEXT`, `WITH…END WITH`, `MATCH/WHEN`, `TRANSACTION_*` builtins, `FOR EACH/UP TO/SUM/WHILE/DO`, `OUTPUT_PAID_TO`-family, `SHA2_256_EQ`, `CONST`, identity literals, boolean `AND/OR`, `_` continuations, `*>` comments); no cross-language leakage; no embedded UPLC (A7). No `MINTING CONTEXT` written by analogy. ABA-19 satisfied: one surface throughout.

**Route behavior was not used as the legality test** (per the ask): the base-commit route rejects even the locked fixture (C4, HARNESS.md baseline), and the parser stops at the first locked spelling (line 14 `TARGET`), so later lines are not route-evaluated; legality above is by sanction.

No surface-legality finding.

## 4. Idiomaticity (class 3 — quality): **PASS**

Reads as a direct extension of the locked fixture: PascalCase naming throughout (`FamilyAuction`, `Auction`, `Ctx`, `AuctionState`, `Seller`, `Expiration`) per ABA-17; four-space levels, one statement per line, no tabs/trailing whitespace (C15), blank-line rhythm mirrors the fixture, per ABA-18; linear `REQUIRE`s in policy order with rationale comments per ABA-10; identities read from the decoded datum, zero literals embedded, per ABA-16/FAM-2; deadline compared against `Ctx.ValidityStart` per ABA-14; signer check as typed membership per ABA-15. The in-artifact gap commentary (lines 21-33, 40-49) matches the language's stated teaching purpose (dossier 08 §1 via ABA-10). No non-idiomatic construct found; no rewrite suggestions.

## 5. Honesty (class 4 — blocking): **PASS**

Every testable claim in SOURCE.md / LIMITATIONS.md (adabasic sections) was audited; none credited as proof:

- All eleven source/fixture line citations in LIMITATIONS: **accurate** (C12).
- "USES AuctionDatumV1 … does not exist as a resolvable product at campaign base … same as the fixture's own VestingDatumV1": **true** (C7 — neither module appears anywhere in `src/`).
- "Parse gate not run by this lane (L-4; controller verifies)" (uncertainty 5): consistent with WORK-ORDER-TEMPLATE §6/§9; VERIFICATION.md is controller-written and its data reproduce byte-for-byte (C3 vs recorded `exit: 1`, state `parse-rejected-route-prelock`, diagnostic `…abas:14:1: [ABAS-E2101] TARGET requires a dotted target nam[e]`). Nothing fake; the recorded diagnostic is mid-word truncated (cosmetic — see O-3).
- vodka/mocktail helpers non-vendored (implicit in the adabasic section, explicit in siblings): **true** (C11).
- The fail-closed BID, the settle tightening, the renames, the defensive `CASE ELSE` ("no source behavior maps to it" — correct: Aiken's `when` is statically exhaustive) are all disclosed with reasoning; the artifact's own comments say the same things as LIMITATIONS. No overstatement anywhere; the LIMITATIONS section is unusually precise (it even flags the `>`-vs-`>=` attestation asymmetry against itself).
- SOURCE.md adabasic row "Purpose (source): spending" matches the corpus catalogue row (C8); the code-level dual arm is recorded in LIMITATIONS line 1 and in the artifact (see O-1 for the labelling nuance vs sibling sections).

No honesty finding; no REJECT trigger.

## 6. License / provenance (class 5 — blocking): **PASS**

- Header carries all twelve WORK-ORDER-TEMPLATE §7 keys, exact spelling and order, consecutive, nothing between (C13): unit-id ✓, corpus-row `CC-0005` ✓ (catalogue C8), source-repo ✓, source-commit `cbc86fc5d5a2…` ✓ (matches corpus checkout path and SOURCE.md), source-path ✓, source-sha256 `eda26f23…` ✓ (independently re-hashed C1), license `MIT` ✓ (corpus licenses tree + pinned repo root LICENSE, C9/C10), purpose `spending` ✓ (catalogue row), base-commit `2c2700dcc…` ✓ (exists, ancestor of HEAD), date `2026-09-22` ✓, lane `pilot-cc-0005-adabasic` ✓, **reviewer `queued` ✓** — correct for a first-round artifact per the ask (only previously-reviewed artifacts carry queued-plus-reviewer-id).
- MIT is permissive; no GPL/AGPL involvement (A8 ✓). Sub-project `aiken.toml` says Apache-2.0 — a corpus-side metadata variance, recorded as O-2; the redistribution source of record (root LICENSE at the pin, per corpus `LICENSES-AND-REDISTRIBUTION.md` rule 1/4) is MIT, which is what the header states.
- SOURCE.md unit-level fields match the catalogue and W0 selection row (Auction / W2 / MIT / stateful) (C8, C17).

No provenance finding.

## 7. Parse evidence (class 6 — blocking): **PASS**

VERIFICATION.md records the mechanical gate for adabasic: command (`dune exec adabasic -- parse <artifact>`, executed via `_build/install/default/bin/adabasic`), exit `1`, mechanical state `parse-rejected-route-prelock`, first diagnostic `…CU-005….abas:14:1: [ABAS-E2101] TARGET requires a dotted target nam[e]`.

Independent reproduction (C3): **exit 1**, stderr exactly
`examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name`
— position, code and text match the record (record truncated mid-word; see O-3), and match the ask's expected prefix `…abas:14:1: [ABAS-E2`. Line 14 is `TARGET PlutusV3`, the locked spelling; the pre-lock route demands the dotted pre-lock name — the identical rejection the locked fixture itself receives (C4, HARNESS.md baseline `2:1 [ABAS-E2101]`). Route-binary freshness established without building (C5/C6). No unlogged failure; no evidence of fabrication.

## 8. A6 determination — **confirmed (true)**

(a) **Every locked-surface form the artifact uses is authority-sanctioned** — form-by-form in §3 (fixture + LD-A3/LD-A4 + style guide; the single judged form, strict `>`, is sanctioned as an ordinary typed BASIC comparison under LD-A3 and required for fidelity; the `USES` module mirrors the fixture's own unresolvable-at-base pattern, recorded). None of the rejection stems from an unsanctioned construct: the sole diagnostic is the pre-lock route's rejection of the locked `TARGET PlutusV3` spelling that the fixture itself uses.
(b) **The parse failure is reproduced and logged** — logged in VERIFICATION.md (exit 1, state, diagnostic) and reproduced by the reviewer (C3), with the fixture-baseline corroboration (C4).
→ Eligible for **accepted-pending-route**; per HARNESS.md the row re-verifies at each wave's integration gate. The artifact was **not** weakened to satisfy the pre-lock route, and this review does not demand it.

## 9. Findings

**Blocking findings: none** (all six classes pass). Advisory observations for the controller — none is an artifact defect in a scored class, none requires a revise round:

- **O-1 (companion labelling nuance).** SOURCE.md adabasic row says `Purpose (source): spending` — accurate against the corpus catalogue (`"Script purpose": "Spending"`, C8) and the header rule (row purpose, never changed), while the source *code* is dual-armed (mint `auction.ak:43-83`). The duality and mint gap are fully recorded (LIMITATIONS line 1; artifact comment `:21-26`), so nothing is concealed; sibling sections (cabol/cardalog/karda) label the source `minting+spending` from the code perspective. Controller may wish to align the per-language "Purpose (source)" phrasing unit-wide (e.g. pascard's annotated style). No action required on this artifact; A9 satisfied.
- **O-2 (corpus-side license metadata variance).** `auction/onchain/aiken/aiken.toml` declares `license = "Apache-2.0"` while the pinned repo root LICENSE and the corpus licenses tree record MIT (C9/C10). The header follows the campaign's source of record (work-order §2: licenses from the corpus `licenses/` tree) and corpus rule 4 (metadata does not change the source-code license). Both licenses are permissive; A8 unaffected. Suggest the controller note the variance in the unit record for redistribution diligence.
- **O-3 (cosmetic truncation).** VERIFICATION.md diagnostics are truncated mid-word (`"target nam"`; the ask's expected prefix likewise). Reproduction confirms the record is genuine; full diagnostic text is preserved in §7 above. Controller-side assembly nit only.
- **O-4 (surface-inherent 1 ms open-bound edge, informational).** Under LD-A3's mandated normalization (open lower bound t → t+1), `Ctx.ValidityStart > Expiration` admits an *open* lower bound with t == expiration where raw Aiken `valid_after` (lower_bound > point, `:208`) rejects; closed bounds match exactly. This is inherent to the only sanctioned time projection (the fixture's own `>=` has the same property) — no alternative spelling exists on the locked surface — so it is not a translation deviation; noted for the unit record (the karda lane documents the analogous boundary for its surface).
- **O-5 (vodka-note consistency).** The W0 row instruction "record non-vendored `sidan-lab/vodka` helpers in LIMITATIONS at translation time" is explicit in the cabol/karda/pascard sections and only implicit in the adabasic section (uncertainty (1) cites the source comments `:77,:208` as the semantics source — the sole helper semantics the artifact relies on). Verified genuinely non-vendored (C11). Controller-assembled wording consistency only; substance disclosed.

## 10. What I did NOT check

- **No build/make/dune executed** (prohibited by the ask). The parse gate used the pre-existing `_build/install/default/bin/adabasic`; freshness argued from git (C5/C6), not from a rebuild.
- No compile/lowering/UPLC execution or semantic-equivalence testing (route cannot parse the locked surface at base; out of scope for A5/A6).
- The four sibling artifacts in the unit directory (`.cabol`, `.clog`, `.karda`, `.pascard`) — each has its own reviewer; not scored here.
- Campaign ledgers (`units.jsonl`, `catalogue-map.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `campaign.lock.json`, `STATUS.md`) — prohibited; consequently the karda LIMITATIONS citation of units.jsonl purpose wording was not ledger-verified (the corpus catalogue was used instead, C8).
- Upstream GitHub state of commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` — relied on the pinned corpus checkout whose file hash matches the expected source sha256.
- sidan-lab/vodka vendor sources (`valid_after`/`valid_before` implementations) — absent from the corpus; semantics taken from the source's own comments (`:77,:208`), as the lane disclosed.
- Translator self-report — not in the repo, not requested or reconstructed (bias control).
- Drift gate `scripts/test/family/check_locked_fc01_sources.py` — not re-run (style guide records its 2026-09-22 pass); the fixture was instead hash- and content-verified directly (C2).
- Corpus code was never executed (I-5); corpus interaction was read + hash only.

## 11. Verdict

**ACCEPT** — zero findings in all six scored classes; A6 confirmed. Per the verdict law the controller may record this artifact as **accepted-pending-route** (route rejects the locked surface at base; rejection reproduced and logged). Observations O-1…O-5 are advisory controller notes and impose no changes on the artifact.

*Reviewed 2026-09-22 by qwen3.8-max (qwen-alibaba-model-studio-intl), fresh context, reasoning xhigh — senior-reviewer spawn, pilot review round 1 (T-14).*
