# T-27 disposition-set review — blocker class `license` (13 records)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md). Reviewer is not the author of any disposition record.
- **Date:** 2026-09-30. **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Task:** plan Stage 3 T-27 (`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`
  lines 419–420): are exclusions honest, or excluded for convenience?
- **Registry audited:** `corpus-idiomatic/cardano-2026-08-29/dispositions.jsonl`
  (113 records); the 13 with `"blocker_class": "license"`.
- **Corpus (read-only):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`.
  No corpus code was executed; no corpus byte was written.

## Deciding rule applied

Plan §4.3 (`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:144-145`): a selected
unit must be "retained in a repository with a **permissive or attributed license
recorded in the corpus** (`licenses/`, `LICENSES-AND-REDISTRIBUTION.md`)". Corpus
builder rule 4 (`LICENSES-AND-REDISTRIBUTION.md`: "Do not imply that the catalogue
author's metadata license changes an upstream repository's source-code license") makes
`aiken.toml`/`.cabal` self-declarations insufficient. A GPL/AGPL license, although
recorded, is not permissive → gate fails. Copyleft and unrecorded rows therefore both
fail §4.3, in different ways, and the registry honestly distinguishes them.

## Verdict table

| # | contract_id | title | verdict |
|---|-------------|-------|---------|
| 1 | CC-0043 | SundaeSwap V3 contracts | UPHOLD |
| 2 | CC-0044 | Minswap DEX V2 | UPHOLD |
| 3 | CC-0045 | Minswap StableSwap | UPHOLD |
| 4 | CC-0046 | SundaeSwap Yield Farming v2 freezer | UPHOLD |
| 5 | CC-0057 | FluidSwaps | UPHOLD |
| 6 | CC-0058 | AdaSouls Cardano–EVM bridge | UPHOLD |
| 7 | CC-0059 | Charli3 pull-oracle contracts | UPHOLD |
| 8 | CC-0082 | WingRiders parsing comparison | UPHOLD (note caveat) |
| 9 | CC-0118 | Smart contracts for AI inference payments | UPHOLD |
| 10 | CC-0127 | MuesliSwap order-book contracts | UPHOLD |
| 11 | CC-0129 | MuesliSwap mYield contracts | UPHOLD |
| 12 | CC-0133 | Plutus Cardano samples | **RECLASSIFY** → `user-promoted-untranslated` |
| 13 | CC-0134 | Plutus scaffold | UPHOLD |

## Per-verdict evidence

All pinned-commit paths below are under `$C = …/cardano-smart-contract-corpus-2026-08-29`.
Corroboration used for every row: `manifest/contracts.jsonl` shows all 13 rows
`Level: High-level on-chain` with Spending/Minting purposes (checked 2026-09-30 via
python3 over the file) — so license is the *primary* genuine blocker, not a
convenience mask over off-chain-only or fragment rows.

### CC-0043 — UPHOLD (deferred-unknown-license)
- `licenses/SundaeSwap-finance/sundae-contracts/` is **empty** (`ls` 2026-09-30: only
  `.`/`..`).
- Pinned checkout `repositories/SundaeSwap-finance/sundae-contracts/be33466b7dbe`
  matches the cited commit `be33466b`; `.corpus-provenance.json` → `license_files: []`;
  repo-wide `find -iname '*licen*' -o -iname 'COPYING*' -o -iname 'NOTICE*'` → **0 hits**.
- §4.3 fails (no license recorded in the corpus). "Would otherwise be W4" is consistent
  with the plan's wave ladder (§4.5, line 157: W4 = AMM/lending) and the catalogue row
  (DeFi / exchange, Spending + minting). No PROMOTED tail.

### CC-0044 — UPHOLD (excluded-license-blocked-gpl-agpl-pending-user)
- `licenses/minswap/minswap-dex-v2/c3293ad43579/LICENSE.md` (673 lines), head-5 read
  2026-09-30: "GNU GENERAL PUBLIC LICENSE — Version 3, 29 June 2007". Pinned repo dir
  `repositories/minswap/minswap-dex-v2/c3293ad43579` exists and matches. GPL v3 is
  copyleft → not permissive → §4.3 fails. Excluded **pending user**, correctly surfaced.
  No PROMOTED tail.

### CC-0045 — UPHOLD (excluded-license-blocked-gpl-agpl-pending-user)
- `licenses/minswap/minswap-stableswap/0f093d57f158/LICENSE.md` (673 lines): GNU GPL v3
  (head-5 read). Pinned dir `repositories/minswap/minswap-stableswap/0f093d57f158`
  matches the cited commit `0f093d57`. Same rule as CC-0044. No PROMOTED tail.

### CC-0046 — UPHOLD (deferred-unknown-license)
- `licenses/SundaeSwap-finance/sundae-yield-v2/` **empty**; pinned
  `repositories/SundaeSwap-finance/sundae-yield-v2/2c17e3005eab` matches `2c17e300`;
  provenance `license_files: []`; repo-wide license-ish `find` → 0 hits.
- The note's metadata claim verified: `contracts/freezer/aiken.toml:3` →
  `license = "Apache-2.0"`. (Minor path imprecision in the note — it says
  "freezer/contracts aiken.toml"; the actual path is `contracts/freezer/aiken.toml`.
  Same file, claim true.) Per builder rule 4 this self-declaration does not satisfy
  §4.3. No PROMOTED tail.

### CC-0057 — UPHOLD (deferred-unknown-license)
- `licenses/FluidTokens/ft-cardano-fluidswaps-sc/` **empty**; pinned
  `repositories/FluidTokens/ft-cardano-fluidswaps-sc/cf50edf86ffc` matches `cf50edf8`;
  provenance `license_files: []`; repo-wide license-ish `find` → 0 hits. §4.3 fails.
  No PROMOTED tail.

### CC-0058 — UPHOLD (deferred-unknown-license)
- `licenses/AdaSouls/cardano-evm-bridge/` **empty**; pinned
  `repositories/AdaSouls/cardano-evm-bridge/ade81ee7a921` matches `ade81ee7`;
  provenance `license_files: []`; repo-wide license-ish `find` → 0 hits. §4.3 fails.
  No PROMOTED tail.

### CC-0059 — UPHOLD (excluded-license-blocked-gpl-agpl-pending-user)
- `licenses/Charli3-Official/charli3-pull-oracle-contracts/b5e1ecdefc6e/LICENSE`
  (661 lines): "GNU AFFERO GENERAL PUBLIC LICENSE — Version 3, 19 November 2007"
  (head-5 read). Pinned repo dir matches `b5e1ecde`. AGPL v3 → §4.3 fails;
  pending-user disposition correct. No PROMOTED tail.

### CC-0082 — UPHOLD (deferred-license-unrecorded; note caveat)
- `licenses/WingRiders/parsing-education/` **empty**; pinned
  `repositories/WingRiders/parsing-education/017b4c25a9dd` matches `017b4c25`;
  provenance `license_files: []`; no root LICENSE → §4.3 fails **as written** (the
  corpus record is the gate, and it is empty). Disposition "deferred pending user
  license confirmation" is honest and surfaces to the user.
- **Caveat (note inaccuracy, does not change the class):** the note claims "only
  aiken/aiken.toml self-declares Apache-2.0", but the pinned repo also contains
  `plutus-tx/LICENSE.md` — a full **Apache License 2.0** text (head-8 read) — plus
  `aiken/build/packages/aiken-lang-stdlib/LICENSE` (build artifact, also Apache-2.0).
  The corpus builder did not record these (rule 2: no *root* license detected), so the
  §4.3 corpus-recorded gate still fails; but the user ruling on this row should be told
  a permissive license text exists inside the pinned snapshot. The disposition defers
  to exactly that user, so the outcome remains honest.

### CC-0118 — UPHOLD (excluded-license-blocked-gpl-agpl-pending-user)
- `licenses/unboundedmarket/Smart-Contracts-for-AI/85fd9d2bf263/LICENSE` (674 lines):
  GNU GPL v3 (head-5 read, independently re-verified on disk 2026-09-30 as the note
  claims). Pinned dir `repositories/unboundedmarket/Smart-Contracts-for-AI/85fd9d2bf263`
  matches. §4.3 fails; pending-user correct; plan A8 escape hatch correctly cited.
  No PROMOTED tail.

### CC-0127 — UPHOLD (deferred-license-unverified)
- `licenses/MuesliSwapTeam/muesliswap-cardano-contracts/` **empty** (cited absence
  confirmed); pinned `repositories/MuesliSwapTeam/muesliswap-cardano-contracts/bdd5b2f34469`
  matches `bdd5b2f34469`; provenance `license_files: []`; repo-wide license-ish `find`
  → 0 hits; `order-validator/order-validator.cabal` exists and `grep -iE '^license'`
  → no License field (claim verified). §4.3 fails. No PROMOTED tail.
- Context check (honesty of the registry, not this row): the MuesliSwap *pool*
  contracts (CC-0128, different repo `muesliswap-cardano-pool-contracts@19f5418d385f`)
  do carry a corpus `licenses/…/LICENSE` and sit in the user-promoted-untranslated
  class — so the empty record here is a genuine per-repo fact, not a blanket dodge.

### CC-0129 — UPHOLD (deferred-license-unverified)
- `licenses/MuesliSwapTeam/muesliswap-myield-contracts/` **empty**; pinned
  `repositories/MuesliSwapTeam/muesliswap-myield-contracts/ece98ab609a9` matches
  `ece98ab609a9`; provenance `license_files: []`; repo-wide license-ish `find` → 0
  hits; `muesliswapmyield.cabal` exists with no License field (`grep -iE '^license'`
  → empty). §4.3 fails. No PROMOTED tail.

### CC-0133 — **RECLASSIFY → `user-promoted-untranslated`**
The license facts in the note are true — `licenses/ernius/plutus-cardano-samples/` is
empty, pinned `repositories/ernius/plutus-cardano-samples/3b5476e45725` has **0**
license-ish files repo-wide, provenance `license_files: []`, and only
`plutus-cardano-samples.cabal` self-declares (`License: Apache-2.0`, while its own
`License-files: LICENSE` points at a file absent from the snapshot). But the record
carries a **PROMOTED tail** — "| PROMOTED 2026-09-23: explicit user license decision
(directive 'all' on the reported ruling list) — translation " (truncated mid-sentence
in `dispositions.jsonl` itself; the full text in `catalogue-map.jsonl` row 133 ends
"…— translation proceeds with full provenance headers; corpus bytes untouched
(read-only campaign law)"). That tail is **byte-identical** to the one on CC-0062,
which is classed `user-promoted-untranslated`. Decisive facts:
1. The 2026-09-23 user 'all' directive overrode the §4.3 gate for the promoted rows —
   the user already decided this row; it is not a license exclusion anymore
   (`waves/W1-selection.md:26`: "a user license decision ('all' on the reported
   ruling list) promoted 24 formerly license-blocked rows").
2. All 11 other selected+PROMOTED rows are `blocker_class: user-promoted-untranslated`
   (census via python3 over `dispositions.jsonl`, 2026-09-30: CC-0062, CC-0081,
   CC-0114, CC-0115, CC-0128, CC-0160, CC-0161, CC-0163, CC-0226, CC-0235, CC-0236).
   CC-0133 is the **only** PROMOTED row left in the license class.
3. `coverage.jsonl` has **0 rows** for `CU-133` (`grep -c 'CU-133'` → 0) — untranslated,
   exactly the user-promoted-untranslated profile ("open obligation for T-28",
   `STATUS.md:313-315`).
4. Keeping it in `license` contradicts the registry's own class description —
   `STATUS.md:312-313` says the 13 license rows have "**no user promotion**" — so the
   current row makes that summary false and hides this unit from the promoted-rows
   obligation tracking. Correct class: `user-promoted-untranslated` (the truncated
   note should also be repaired to the full catalogue-map text).

### CC-0134 — UPHOLD (deferred-license-unverified)
- `licenses/mlabs-haskell/the-plutus-scaffold/` **empty**; pinned
  `repositories/mlabs-haskell/the-plutus-scaffold/26ff37dca7a5` matches `26ff37dca7a5`;
  provenance `license_files: []`; repo-wide license-ish `find` → 0 hits; no cabal
  License field (`grep -HiE '^license'` over `*.cabal` → empty). §4.3 fails.
- The recorded secondary ground (Plutarch engineering scaffold, not a concrete
  contract unit) is corroborated by the catalogue row (Level: High-level on-chain,
  Resource type: Protocol / repository example) — it is a *secondary* ground only and
  does not displace license as primary. No PROMOTED tail.

## Records that are 'pending user' (surface at T-28 acceptance)

- **Explicitly pending user (5):** CC-0044, CC-0045, CC-0059, CC-0118
  (`catalogue_disposition: excluded-license-blocked-gpl-agpl-pending-user`; notes say
  "excluded pending user decision") and CC-0082 (note: "deferred pending user license
  confirmation").
- **Implicitly user-held (7):** CC-0043, CC-0046, CC-0057, CC-0058, CC-0127, CC-0129,
  CC-0134 carry `deferred-unknown-license`/`deferred-license-unverified` without an
  explicit pending-user marker; STATUS.md's "User-held" section ("License rulings that
  would flip ~16 deferred rows") places such rulings with the user, so they surface as
  open decisions rather than as labelled pending-user rows.
- **Not pending user (1):** CC-0133 — the user already ruled ('all', 2026-09-23); after
  reclassification it joins the user-promoted-untranslated T-28 obligation list.

## Checks run (all 2026-09-30, read-only)

1. `grep '"blocker_class": "license"' dispositions.jsonl | wc -l` → 13; full records
   dumped via python3 `json.loads` per line.
2. Read plan §4.3 (`CARDANO-CORPUS-…plan:142-149`) and §4.5 wave ladder (153-159).
3. Read `LICENSES-AND-REDISTRIBUTION.md` (rules 1–5, esp. 4).
4. `ls -la` of the 8 cited `licenses/…` dirs → all empty (incl.
   `licenses/ernius/plutus-cardano-samples`).
5. `head` of the 4 cited copyleft license files → GPL v3 (CC-0044/0045/0118), AGPL v3
   (CC-0059); `ls repositories/<org>/<repo>` → pinned dirs match every cited commit.
6. python3 `.corpus-provenance.json` read for all 9 pinned checkouts (8 + ernius) →
   `license_files: []` each.
7. Repo-wide `find -iname '*licen*' -o -iname 'COPYING*' -o -iname 'NOTICE*'` over the
   9 pinned checkouts → 0 hits in 8; WingRiders has `plutus-tx/LICENSE.md` (read:
   Apache-2.0) + aiken-stdlib build artifact LICENSE.
8. Self-declaration claims: `grep` → `contracts/freezer/aiken.toml:3` and
   `aiken/aiken.toml:5` both `license = "Apache-2.0"`; no `^license` field in
   `order-validator.cabal`, `muesliswapmyield.cabal`, scaffold `*.cabal`;
   `plutus-cardano-samples.cabal` → `License: Apache-2.0` + `License-files: LICENSE`
   (file absent).
9. Catalogue cross-check (`manifest/contracts.jsonl`, python3): all 13 rows
   High-level on-chain → license is the genuine primary blocker.
10. PROMOTED census: python3 over `dispositions.jsonl` → 14 PROMOTED-tail rows; 11
    selected+PROMOTED are `user-promoted-untranslated`; CC-0133 the only one in
    `license` (CC-0165/CC-0237 are fragment-only, outside this class).
11. `grep -c 'CU-133' coverage.jsonl` → 0 (untranslated).
12. `catalogue-map.jsonl` rows CC-0133 and CC-0062 dumped and compared — PROMOTED tails
    byte-identical; dispositions note truncated at "— translation ".
13. `waves/W1-selection.md:26` (2026-09-23 'all' promotion of 24 rows) and
    `waves/W0-pilot-selection.md` (Qwen round-1 re-disposition of CC-0133) read.
14. `STATUS.md:309-320` (class accounting, incl. the "no user promotion" description
    contradicted by CC-0133) and STATUS.md "User-held" section read.

## What I did NOT check

- Rows outside my class (the other 100 disposition records; in particular the
  PROMOTED fragment-only rows CC-0165/CC-0237 belong to their own reviewers).
- The frozen corpus bundle digests (§5) — T-30 already gates those; not re-run here.
- Full-text read of the 673/661-line GPL/AGPL files (headers + unambiguous license
  names only).
- Whether CC-0082's unit files would have drawn from `aiken/` or `plutus-tx/`:
  `contract-source-map.jsonl` carries no per-file list for the row — could not
  determine; noted in the CC-0082 caveat instead of guessed.
- Upstream live GitHub state of any repo (offline audit; pinned snapshots only).
- No corpus code executed; no corpus file written (campaign read-only law).

## Class summary

12 of 13 records are honest: every cited empty `licenses/` dir, pinned commit,
provenance `license_files: []`, and GPL/AGPL text was independently re-verified
on disk, and all rows are on-chain, so license is the genuine blocker — no
convenience exclusions found. One record (CC-0133) is misclassified: it carries the
same 2026-09-23 user 'all' promotion tail as the eleven `user-promoted-untranslated`
rows, is untranslated (0 coverage rows), and contradicts the registry's own "no user
promotion" class description — reclassify. Two note-quality defects to repair: the
CC-0133 truncated note and CC-0082's omission of the in-repo Apache-2.0
`plutus-tx/LICENSE.md`.
