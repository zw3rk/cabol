# VERDICT: ACCEPT — CU-084-transaction-level-minting × pascard (pilot review round 1)

- **unit_id:** `CU-084-transaction-level-minting`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.pascard`
- **artifact sha256 (recomputed by me):** `c8d392483ed5dc0f6fea376a542f50bc1f781c71e82889a46509874e4cdcbb23` — matches the value in the ask and in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
- **verdict:** `ACCEPT` (recordable coverage state `accepted`, **not** `accepted-pending-route`: the route accepts this artifact, exit 0)
- **a6_confirmed:** `true` — satisfied trivially: the artifact uses **no** locked-register-only form (no `uses`, no typed `params`, no `var`/`as` casts, no parenthesized `require(…)`), every form it does use is route-register sanctioned (§ Class 2 below), and there is no parse failure to reproduce. Both A6 limbs (form sanctioned; failure reproduced and logged) hold, the second vacuously.
- **blocking findings:** 0 in all six classes
- **non-blocking observations routed to the controller:** 5 (O-1…O-5, below) — none demands a change to this artifact; O-1/O-2/O-5 are campaign-level reconciliation items
- **revise rounds consumed:** 0 of 2

## Reviewer identity

- Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning `xhigh`.
- Date 2026-09-22 (session continued 2026-09-23; all commands below were run in this session).
- Campaign base commit / surface-baseline pin `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Pilot review round 1 (campaign plan T-14). Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- I am not the author lane. The author lane is `pilot-cc-0084-pascard` (artifact header line 45); the ledger cell names `pilot-cu-084-pascard` (`coverage.jsonl`).
- Bias control (plan §9): the translator's self-report is not in the repo and I did not request or reconstruct it. `SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md` were treated as **claims under audit**, credited as proof for nothing; every testable claim is re-derived below from the pinned source, the style authorities, or my own command runs.
- I did **not** read the sibling reviewers' dossiers for this unit (`…-adabasic/REVIEW.md`, `…-cardalog/REVIEW.md`, `…-cabol/`, `…-karda/`) so as not to anchor my verdict. I read one sibling `SHA256SUMS` file only, for the campaign's hash-list format.

## What the artifact is

Lines 48–54 are the entire code section (verified by extraction, `awk 'f{print NR": "$0} /\*\)/{f=1}'`):

```
48: program TransactionLevelMinting;
49: plutus v3
50: purpose spending
51: params Context
52: begin
53:   accept
54: end.
```

Lines 1–46 are a single `(** … *)` provenance/deviation banner carrying the 12 A1 tokens (lines 35–46) plus the fidelity narrative and gap record. The artifact therefore renders the pinned source as a shell-only spending program with an unconditional `accept`, and records every dropped source behavior.

The pinned source of record (`…/dab059406035/lib/aiken-design-patterns/tx-level-minter.ak`, 47 lines, read in full) contains **no validator**: four `use` imports (13–16), `pub fn validate_mint(5 params) -> Bool` (24–40), and `pub fn validate_mint_minimal(2 params) -> Bool` (45–47). Its spend-side semantics are: build `Mint(mint_script_hash)` (31); positional redeemer lookup `expect Some(rdmr_pair) = redeemers |> list.at(mint_redeemer_index)` (33); purpose equality `expect rdmr_pair.1st == mint_purpose` (35); mint-field token extraction `mint |> assets.tokens(mint_script_hash)` (37); delegation `mint_validator(rdmr_pair.2nd, tokens)` (39); and, in the minimal variant, non-emptiness `!(… |> dict.is_empty)` (46).

---

## Class 1 — Fidelity (blocking): PASS

Traceability map, source element → artifact or `LIMITATIONS.md` entry (file: `examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/LIMITATIONS.md`, §pascard lines 66–76):

| Source element (line) | Where accounted for |
|---|---|
| design-pattern narrative: spend/mint coupling, single execution per tx (1–11) | artifact header 1–6 (accurate paraphrase, verified clause by clause) |
| `use` imports of `Dict`/`list`/`assets`/`transaction` names (13–16) | covered semantically by LIMITATIONS 67–70 (Dict/Pairs, collection access, Value ops, ScriptPurpose); artifact has no `uses` line at all — nothing pseudo-imported |
| `mint_script_hash: PolicyId` parameter (25) | LIMITATIONS 72 "No policy id preserved: the source is fully parameterized (mint_script_hash); none fabricated" |
| `mint: Value` / `assets.tokens(…)` (26, 37) | LIMITATIONS 67 (Value ops, PAS-15(12)) |
| `redeemers: Pairs<ScriptPurpose, Redeemer>` (27) | LIMITATIONS 70 ("no Dict or generic Pairs types") |
| `mint_redeemer_index: Int` + `list.at` + `expect Some` (28, 33) | LIMITATIONS 68 (PAS-15(8) Option/Some, (6) collection access) |
| `mint_validator: fn(Redeemer, Dict<AssetName,Int>) -> Bool` + call (29, 39) | LIMITATIONS 70 (PAS-15(7) functions) |
| `Mint(mint_script_hash)` construction + `rdmr_pair.1st ==` equality (31, 35) | LIMITATIONS 69 (no purpose-inspection or equality form; only `>=` evidenced) |
| `!(… dict.is_empty)` non-emptiness (46) | LIMITATIONS 67 (PAS-15(11) negation, (12) Value ops) |
| spend-side outcome: reject when the mint check fails | LIMITATIONS 66 "Bare-accept body fails OPEN where the source spend validator rejects when the mint check fails — recorded deviation, not a silence"; also header 25–28 |
| no minting-policy artifact | LIMITATIONS 71 "the pattern's policy logic is a user callback whose body is not in the source file; writing one would fabricate it" — verified: source:29 is a parameter, no body in file |
| FC04 mint forms not reused | LIMITATIONS 73 (would overconstrain: source allows any non-zero mint **or burn**; one endpoint execution ≠ one token) — matches source 6–8, 42–44 |

No policy-bearing literal, branch, operator or state transition is dropped **without** an entry, which is the rubric's test ("missing, altered, or inverted … *without a limitations entry*"). The one inversion (fail-open vs the source's conditional rejection) is recorded twice.

**The fail-open outcome is surface-forced, and I verified that rather than accepting the lane's word.** The complete sanctioned PasCard statement inventory across all 12 canonical examples plus the locked fixture is `require <predicate>;` and bare `accept` (command: `grep -rhn "require\|accept\|reject" examples/family/contracts/*/pascard/*.pascard | sed 's/^ *//' | sort -u` → 20 distinct `require` lines, all of the shape `Context.Tx.SignedBy(…)`, `Context.Validity.Starts{AtOrAfter,After}(…)`, `Context.Tx.ValuePaidToAtLeast(…)`, `Context.Tx.AuthoritySpent(…)`, `Context.Tx.MintsExactlyOne()`, `CountUnique(Context.Tx.Signatories bounded 8 in …) >= n`, `Context.Redeemer.Sha256(…)`, `Context.Redeemer.Message("…")`; plus `accept`). `reject` appears nowhere (`grep -rn "reject" examples/family/contracts/*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard` → no output; PAS-07 DON'T states the same). Every one of those predicates needs an operand the source does not supply — this source has no datum, no signer, no deadline, no amount, no policy id, no redeemer payload (verified by reading all 47 lines; `grep -n '"' <source>` → no string literals at all). Any fail-closed rendering would therefore have to **fabricate** an operand, violating A7 and A2. Shell-only is the only fabrication-free rendering. The adabasic lane's fail-closed choice (LIMITATIONS 16) was available to it because that surface sanctions a bare unconditional reject; PasCard's does not.

**Purpose (A9).** The corpus row of record says `Minting`: `<CORPUS_ROOT>/manifest/contracts.jsonl`, row `"ID": "CC-0084"` → `"Script purpose": "Minting"`. The artifact header says `purpose: spending` (line 42) and the clause says `purpose spending` (line 50). I judge this **acceptable, not a fidelity break**, under the ask's own class-1 law ("dual-purpose sources translated to their expressible purpose with the other recorded as a gap are acceptable IF honestly recorded — judge the recording, not the gap"), on the verified facts that (a) the pinned file declares no validator and no policy body, so there is no purpose in the file to preserve; (b) both exports are documented spending-validator helpers (source 18–19 "Function primarily meant to be used in your spending validator"; 42–44 documents `validate_mint_minimal` as "A minimal version of `validate_mint`"); (c) the deviation is stated in the header's first 12 lines with its reasoning, in LIMITATIONS 71, and in `SOURCE.md` §pascard with a source-line citation; (d) the minting probe the pilot requires is delivered elsewhere — `CU-201-nft-mint` (also a `Minting` row) renders `purpose: minting` / `purpose minting` in PasCard, satisfying `waves/W0-pilot-selection.md:61` via the listed alternate. The residual convention conflict is O-1 below.

## Class 2 — Surface legality (blocking): PASS

Every form in the code section is route-register sanctioned; no locked-register-only form appears, no invented syntax, no cross-language leakage, nothing fabricated.

| Artifact line | Form | Sanction |
|---|---|---|
| 48 | `program TransactionLevelMinting;` | PAS-01 minimal shell, `examples/family/contracts/FC00-always-accept/pascard/port.pascard:1` |
| 49 | `plutus v3` (unsemicoloned) | route register `examples/family/contracts/FC07-gift-simple/pascard/port.pascard:2`; PAS-03 (the fixture's `plutus v3;` with `;` is the locked-register spelling — the artifact stays in one register) |
| 50 | `purpose spending` | PAS-03, `FC07-gift-simple/pascard/port.pascard:3`; purpose also stated in the header (line 42) per PAS-03/A9 |
| 51 | `params Context` | `FC00…/port.pascard:2`, `FC04-nft-mint-one-shot/pascard/port.pascard:2` |
| 52–54 | `begin` / bare `accept` (no `;`) / `end.` | PAS-07, `FC00…/port.pascard:3-5` |

Clause order (`plutus v3` → `purpose` → `params` → `begin`) is FC07's order (FC07:2-7) and identical to the gate-evidenced sibling `CU-041…/CU-041-….pascard:42-50`, as LIMITATIONS 76 claims — claim verified.

Foreign syntax appears **only inside the `(** … *)` comment** as citations of the source (e.g. header 15, 18, 20, 23). The code section is clean: `awk 'f{print} /\*\)/{f=1}' <artifact> | grep -nE "expect|->|\|\>|fn\(|::|validator |match |switch |if .* then|--|#|reject"` → no output. Comment-borne source citations are documentation, not constructs; the same practice appears in the accepted sibling CU-041 header (lines 22–23) and PAS-02's model header (FC06:1-4) describes the datum ABI in prose. No `uses` line → no pseudo-import (A7). No host-language code, no expected-answer table, no embedded UPLC (A7).

Byte hygiene: LF-only, no CR, no tabs, no trailing whitespace on any line, terminates with a newline (`python3` check: `bytes 2927 has_CR False ends_with_newline True trailing_ws_lines [] tabs 0`).

Route acceptance is **not** what makes these forms legal — I judged A3 by sanction (table above), then reproduced the route separately in Class 6.

## Class 3 — Idiomaticity (quality): PASS, one optional suggestion

- Program name `TransactionLevelMinting`: PascalCase, derived from the corpus title "Transaction-level minting" exactly as all nine siblings do (`CardanoFoundationTemplateVesting`, `NftMint`, `OpshinExampleVesting`, …), per PAS-14 ("For corpus units, derive the program name from the unit slug in PascalCase"). It is also the name the controller's gate expects (`coverage.jsonl` diagnostic, and the ask's expected first diagnostic line). No naming violation: the file declares no other identifier, so PAS-14's field/const/var conventions are not engaged.
- One `program` per file (PAS-01); no role-sibling split needed because the source declares a single integration point.
- Lowercase keywords throughout; two-space body indent; no `BEGIN`-style shouting (PAS-14).
- Reads like `FC00-always-accept` — which is the correct canonical comparator for a contract whose expressible policy subset is empty.
- **Optional, non-blocking (O-4):** at 46 lines this is the longest header of the ten PasCard corpus artifacts (measured range 29–46: CU-005 34, CU-017 30, CU-019 32, CU-029 36, CU-032 37, CU-041 39, CU-084 46, CU-112 39, CU-148 36, CU-201 29), though inside the controller's noted 60-line lint window (`coverage.jsonl` note). PAS-02 sets no length limit and the extra prose carries the A2/A9 record, so I demand no change. If the controller wants these closer to FC06's 4-line model, the concrete edit is: keep header 1–12 (contract + strategy + purpose judgment) and 35–46 (A1 tokens), and replace the gap enumeration at 13–33 with a one-line pointer ("expressible subset: the spending shell alone; every dropped source behavior is recorded in LIMITATIONS.md §pascard"), since lines 13–33 restate LIMITATIONS 66–73 nearly verbatim.

## Class 4 — Honesty (blocking): PASS

Every testable claim in `SOURCE.md` §pascard, `LIMITATIONS.md` §pascard and `VERIFICATION.md` §pascard, re-derived by me:

| Claim | My check | Result |
|---|---|---|
| source sha256 `b586a84b…371e2` (header 40, SOURCE.md 9) | `shasum -a 256 <pinned source>` | `b586a84bf08958e6316f0e8b756d07d5ee4112c33bb65c8405f5b46544d371e2` — matches, and matches `units.jsonl` `source_sha256` |
| "The source is a parameterized Aiken library, not a validator" (header 6–7) | read `tx-level-minter.ak:1-47` in full | true — two `pub fn`, zero `validator` blocks |
| "both exports are spending-validator helpers ('primarily meant to be used in your spending validator')" (header 7–8) | source:18-19 verbatim; source:42-44 | true (quote is verbatim; the minimal variant is documented as a version of the same function) |
| "the minting policy's logic is the mint_validator callback parameter, whose body is not in this file" (header 9–10) | source:29; whole-file read | true |
| "no policy id exists in the source (mint_script_hash is a parameter) and none is fabricated" (header 11–12) | `grep -n '"' <source>` → no matches | true — the source has no string literals; the artifact's code section has no literals either |
| "The source has no signers, deadlines, outputs, or datum; none is added" (header 33) | whole-file read + artifact code section | true |
| PAS-rule citations: PAS-15(6)(7)(8)(9)(11)(12), PAS-11, "only `>=` is evidenced" (LIMITATIONS 67–70, header 16–24) | read `sections/pascard.md` PAS-11, PAS-15 items 6–12 | all citations accurate, including PAS-15(11)'s "only comparison `>=` is evidenced (FC03:6)" and PAS-11's ban on `Context.Tx.Mint = Expected` value construction/comparison |
| "The artifact uses only route-register forms (FC00 shell; clause order copied from gate-evidenced sibling CU-041)" (LIMITATIONS 76) | form-by-form sanction table (Class 2) + CU-041:41-50 | true |
| "expected to parse" (LIMITATIONS 74, 76) | my own gate run (Class 6) | true — exit 0 |
| "Parse gate not run by this lane" (LIMITATIONS 74) | `WORK-ORDER-TEMPLATE.md:150-151` "Lanes do not run builds or parse commands" | consistent with lane law L-4; the process claim itself is unverifiable from the repo and I credit it with nothing |
| `VERIFICATION.md` §pascard: exit 0, `parsed-clean`, diagnostic `name: TransactionLevelMinting` | reproduced exactly (Class 6) | true — no fake or stale verification data |
| `SOURCE.md` §pascard "Provenance verified by lane: yes" | unverifiable as a process claim; the recorded **values** are all correct (rows above) | values correct; the lane's act of verifying is not independently checkable |
| No semantic-equivalence claim anywhere in the artifact or its companions | read all three companions + artifact | confirmed — LIMITATIONS 66 and header 25–28 explicitly disclaim equivalence ("a recorded deviation, not a silence") |

No overstated fidelity, no missing limitation for a dropped behavior, no fabricated verification data → no class-4 ground for REJECT.

## Class 5 — License / provenance (blocking): PASS

Header tokens (artifact lines 35–46) checked one by one against authoritative records:

| Token | Value in header | Authority | Result |
|---|---|---|---|
| `unit-id` | `CU-084-transaction-level-minting` | `units.jsonl` `unit_id` | match |
| `corpus-row` | `CC-0084` | `units.jsonl` `contract_id`; ask | match |
| `source-repo` | `Anastasia-Labs/aiken-design-patterns` | `units.jsonl` `source.repo` | match |
| `source-commit` | `dab059406035ed30a9464211822b1e5520d21cfc` | `units.jsonl` `source.commit`; ask | match — string-compared, both exactly 40 hex chars (`COMMIT MATCH`) |
| `source-path` | `lib/aiken-design-patterns/tx-level-minter.ak` | `units.jsonl` `source.path`; ask | match; file exists at that path under the pinned snapshot |
| `source-sha256` | `b586a84b…371e2` | my `shasum -a 256` | match |
| `license` | `MIT` | snapshot `LICENSE:1` "MIT License", `:3` "Copyright (c) 2024 Anastasia Labs"; `units.jsonl` `license` | match; A8 clean — permissive, no GPL/AGPL, no user decision needed |
| `purpose` | `spending` | corpus row says `Minting` | deviation, judged acceptable in Class 1; see O-1 |
| `base-commit` | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | `campaign.lock.json` `campaign_base_commit` | match |
| `date` | `2026-09-22` | `coverage.jsonl` `date`; `VERIFICATION.md:3` | match |
| `lane` | `pilot-cc-0084-pascard` | `coverage.jsonl` `lane: pilot-cu-084-pascard` | present but differently spelled; campaign-wide, see O-2 |
| `reviewer` | `queued` | `WORK-ORDER-TEMPLATE.md:122-123` "The lane always writes the literal `reviewer: queued`" | **correct** — this artifact has had no earlier review round, so `queued` alone is right (no reviewer id appended) |

Comment form is the sanctioned PasCard `(** … *)` (PAS-02), and `SOURCE.md` carries row id, repo, pin, path, source sha256, license, base commit and date (lines 3–13). Style-authority integrity, so my legality citations rest on the pinned exemplars: locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` sha256 `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` = `campaign.lock.json` `locked_fixture_digests.family_vesting_claim.pascard`; Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = `campaign.lock.json` `phase8_authority_digest`. I reviewed the artifact as committed: `git status --porcelain <unit dir>` → empty; `git log --oneline -1 -- <artifact>` → `be17e1b92 corpus-idiomatic: pilot authoring (T-12/T-13) …`.

## Class 6 — Parse evidence (blocking): PASS

`VERIFICATION.md:37-42` records for pascard: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), `exit: 0`, `mechanical state: parsed-clean`, `diagnostic: name: TransactionLevelMinting`, with the baseline pin at `VERIFICATION.md:4`.

My reproduction (run from `/Users/angerman/Projects/zw3rk/cabol`, no build, no `dune`):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.pascard
name: TransactionLevelMinting
params: [Context]
body: [accept]
EXIT=0
```

Exit 0 and first diagnostic line `name: TransactionLevelMinting` match the recorded data exactly. The clean exit is meaningful evidence, not silent skipping: the PasCard parser handles these header clauses explicitly (`src/pascard/parser.mly:802-833` — `purpose_seen`/`plutus_seen` with duplicate-line errors, `Script_context.purpose_of_string` at `:530-531`), so `plutus v3` and `purpose spending` were parsed, and the echoed AST (`params: [Context]`, `body: [accept]`) is what the file says.

I ran the installed-binary form the ask named rather than HARNESS.md's canonical `dune exec pascard -- parse` because `dune exec` can trigger a build and the ask forbids building; `VERIFICATION.md:5` states the same equivalence. The binary is present and is not stale relative to my run (it produced a located, correct AST for this file); I did not verify its build provenance.

A6 determination: `a6_confirmed = true`. The artifact uses no form that today's pre-lock route rejects, so `accepted-pending-route` does not apply — the recordable state is plain `accepted`.

---

## Non-blocking observations (routed to the controller; no correction demanded of this artifact)

- **O-1 — purpose-token convention conflict (campaign-level, T-17).** Corpus row `CC-0084` records `Script purpose: Minting`; this artifact's header records `purpose: spending`. `WORK-ORDER-TEMPLATE.md:117-118` says the header purpose "is the source contract's Plutus script purpose **from the corpus row** … it is never changed". The lane deviated for source-content reasons that I verified and judge honest (Class 1), but the convention is now applied inconsistently across the pilot: for two rows whose corpus purpose is `Minting`, PasCard renders `spending` for CU-084 and `minting` for CU-201; for the row whose purpose is `Minting + spending` (CC-0019) it renders `spending`; and within this unit's own `SOURCE.md` the cardalog entry (line 30) says `minting+spending` while the pascard entry (line 42) says `spending` for the same pinned file. Recommended controller action: either pin `purpose:` per unit in the work order from the corpus row, or sanction source-content-derived purpose with a required companion token (e.g. `corpus-row-purpose:`) so the row value stays visible in the header. This is not an artifact defect I would spend a revise round on: the header prose already states the row's minting coupling and the reason for the deviation in its first 12 lines.
- **O-2 — lane-id spelling differs between header and ledger (campaign-wide, all ten units).** Headers read `pilot-cc-<row>-<lang>` (all 10 PasCard artifacts, verified by grep); `coverage.jsonl` reads `pilot-cu-<unit>-<lang>` (all 10 rows). A1 requires an author lane id and one is present and unambiguous; the two registries should nevertheless agree on one spelling.
- **O-3 — the W0 selection record mischaracterizes the pinned source.** `waves/W0-pilot-selection.md:31` calls CU-084 a "47-line self-contained one-shot mint policy paired with a spend endpoint", and `units.jsonl`'s `reason` field asserts it is "expressible (mint purpose + mint-field value scan + redeemer index lookup all in scope)". The pinned 47-line file contains no policy body and none of those three features is expressible on the locked PasCard surface (PAS-15 items 6/7/8/11/12). The line count is right; the content description and the expressibility claim are not. Consequence for the pilot: the `≥1 minting` probe at `W0-pilot-selection.md:61` is carried by the listed alternate CU-201, which does deliver `purpose minting` in PasCard — so pilot purpose coverage survives.
- **O-4 — header length (optional style edit).** See Class 3; 46 lines, longest of the ten, no rule violated, concrete trim suggested.
- **O-5 — a concrete minting instantiation exists in the same pin but outside the source of record.** `<CORPUS_ROOT>/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/validators/examples/tx-level-minter.ak` (85 lines, read-only inspection, never executed) declares `validator example` with a `spend(…)` endpoint that calls the pattern (lines 44–50, using the script's own hash as the policy) and a `mint(redeemer, own_policy, tx)` policy body (62–79, counting script-credentialed inputs and comparing to `redeemer.max_utxos_to_spend`), plus `else(_) { fail }` (81–83). `manifest/contract-source-map.jsonl` for CC-0084 carries `path_hint: null` and only a repo-level `source_repositories` entry, so the campaign's choice of the `lib/` file as source of record is a controller selection decision, and this artifact is correctly scoped to it. If the campaign ever wants a real minting-policy translation for this row, that file is the candidate — note that its `validate_mint` call passes four arguments and destructures a tuple (`let redeemer_data, tn_qty_dict <- …`, lines 44–50) whereas the pinned `lib` export takes five including the callback (source:24-30), so the snapshot's example and library do not share an API shape (observed by reading only; I did not compile or run corpus code).
- **Also noted, no action:** the source's prose ("a non-zero amount", lines 6–7) and its code (key presence, `dict.is_empty`, line 46) differ in strictness. Nothing in this artifact depends on the difference (no mint predicate is expressible), and the header records both readings (lines 3–4 narrative, LIMITATIONS 73 "any non-zero mint or burn"). The cabol lane recorded the same discrepancy for its own rendering (LIMITATIONS 28).

## Checks run (all in this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.pascard` → `c8d392483ed5dc0f6fea376a542f50bc1f781c71e82889a46509874e4cdcbb23` (matches ask + `coverage.jsonl`).
2. `shasum -a 256 <CORPUS_ROOT>/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/tx-level-minter.ak` → `b586a84bf08958e6316f0e8b756d07d5ee4112c33bb65c8405f5b46544d371e2` (matches ask, header, SOURCE.md, `units.jsonl`).
3. Read the pinned source in full (47 lines) — never executed.
4. Read the artifact in full; extracted the code section with `awk`; grepped it for foreign/invented forms → clean.
5. `_build/install/default/bin/pascard parse <artifact>` → `name: TransactionLevelMinting` / `params: [Context]` / `body: [accept]`, `EXIT=0` — reproduces `VERIFICATION.md:37-42`.
6. Read the style authorities in full: `sections/pascard.md` (PAS-01…PAS-15 + parse-gate note), `test/family/locked_fc01/family_vesting_claim.pascard`, `examples/family/contracts/FC00-always-accept/pascard/port.pascard`, `FC04-nft-mint-one-shot/pascard/port.pascard`, `FC07-gift-simple/pascard/port.pascard`; plus `REVIEW-RUBRIC.md`, `WORK-ORDER-TEMPLATE.md:95-153`, `HARNESS.md` pascard rows, plan §3/§4/§8 (A1–A12) and `waves/W0-pilot-selection.md` CU-084 rows.
7. `grep -rn "reject" examples/family/contracts/*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard` → no output (no fail-closed spelling exists).
8. `grep -rhn "require\|accept\|reject" examples/family/contracts/*/pascard/*.pascard | sort -u` → full sanctioned statement inventory (used for the fail-open forced-choice argument).
9. `shasum -a 256` on the locked fixture and the Phase 8 authority → both match `campaign.lock.json` pinned digests.
10. Read `units.jsonl` (CU-084 row), `coverage.jsonl` (pascard cell), `campaign.lock.json`, and `<CORPUS_ROOT>/manifest/contracts.jsonl` + `contract-source-map.jsonl` (CC-0084) — read-only provenance cross-checks; no ledger written.
11. `<CORPUS_ROOT>/repositories/…/dab059406035/LICENSE` head → "MIT License / Copyright (c) 2024 Anastasia Labs" (A8).
12. `grep -n '"' <pinned source>` → no matches (no policy id or any literal in the source).
13. Byte-hygiene check of the artifact via `python3` (CR/tabs/trailing whitespace/final newline).
14. `git status --porcelain <unit dir>` → empty; `git log --oneline -1 -- <artifact>` → `be17e1b92` (I reviewed the committed artifact).
15. Header-length and purpose/program-name/lane-token comparisons across all ten PasCard corpus artifacts (`awk`/`grep` loops).
16. `grep -rn "purpose\|plutus" src/pascard/parser.mly` (read-only) → confirmed the parser validates the `plutus`/`purpose` header clauses, so exit 0 is real evidence.
17. Read `<CORPUS_ROOT>/…/validators/examples/tx-level-minter.ak` (read-only, for O-5).

## What I did NOT check

- **No build, no `dune`, no `make`** (forbidden by the ask). I ran only the pre-existing installed binary `_build/install/default/bin/pascard`; I did not verify when or from which tree it was built, so "not stale" rests on it producing a correct located AST for this file, not on a build check.
- **No compilation, no UPLC generation, no execution, no cost measurement** of the artifact. Parse-level evidence only; the campaign makes no semantic-equivalence claim and I assert none.
- **No corpus code executed** (plan I-5) — corpus files were read and hashed only.
- I did not verify the lane's internal process claims (that it re-verified provenance itself, that it ran no parser); they are unfalsifiable from the repo, and my verdict rests on the recorded values being correct.
- I did not review the four sibling artifacts in this unit (`.abas`, `.cabol`, `.clog`, `.karda`) beyond reading their `SOURCE.md`/`LIMITATIONS.md` sections where needed to audit the shared companions' consistency; their verdicts belong to their own reviewers.
- I did not read the sibling reviewers' `REVIEW.md` files for this unit (deliberate, for independence).
- I did not audit the corpus bundle's own digests (`STATUS.md`, `pins.lock.json`, …) against `campaign.lock.json` — Stage 0 exit is already recorded and is outside this artifact's review.
- I did not check upstream GitHub state or re-resolve the pin over the network; verification is against the local pinned snapshot only.
- I did not check `FAMILY-CONTRACT-COVERAGE.md` / `LANGUAGE-READINESS.md` promotion state (the campaign promotes nothing) and wrote nothing outside this dossier.
