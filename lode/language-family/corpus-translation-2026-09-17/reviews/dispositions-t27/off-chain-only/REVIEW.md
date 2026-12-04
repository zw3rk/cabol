# T-27 disposition-set review — blocker class `off-chain-only`

- **Reviewer:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth review-provider
  substitution (CLAUDE.md). Reviewer is not the author of any audited record.
- **Date:** 2026-09-30. **Task:** T-27 disposition-set review (campaign plan Stage 3).
- **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to exist:
  `git cat-file -t` → `commit`).
- **Registry under audit:** `corpus-idiomatic/cardano-2026-08-29/dispositions.jsonl`
  (113 rows), filtered to `blocker_class == "off-chain-only"` → **5 records**:
  CC-0002, CC-0004, CC-0200, CC-0206, CC-0216 (file lines 1, 3, 93, 95, 98).
- **Corpus root (read-only):**
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`.
  No corpus code was executed; no file inside it was written.
- **Deciding rule audited:** plan §4.3 (`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`
  lines 142–149): a selected unit must be "on-chain Plutus-relevant per catalogue row
  (skip pure-off-chain rows with an explicit disposition record)".

## Verdict table

| contract_id | title | verdict | one-line basis |
|---|---|---|---|
| CC-0002 | CF template — Anonymous data (Scalus) | **UPHOLD** | Scalus source is a pure TxBuilder datum-hash helper, zero `@Compile` validators; the template's on-chain Aiken validator is sibling row CC-0001 → CU-001, translated (5 accepted artifacts). |
| CC-0004 | CF template — Atomic transaction (Scalus) | **UPHOLD** | Scalus source is a pure `batchPay` helper, zero validator markers; on-chain Aiken validator is sibling row CC-0003 → CU-003, `selected` in units.jsonl. |
| CC-0200 | ADA transfer | **UPHOLD** | `transfer-ada/` has zero `.hl`/`.plutus`/`.cbor`, no validator code, no script flags in its cardano-cli script; none of its files are in the corpus inventory; every on-chain `.hl` of the repo maps to other rows. |
| CC-0206 | Contract event monitoring | **UPHOLD** | Row subject is a Next.js monitoring app; the only real on-chain artifact in its tree (`events/*/donation.hl`) is disclosed in both notes and differs from the translated CU-205 validator only by a dead `version` constant + a comment typo. |
| CC-0216 | plu-ts emulator examples | **UPHOLD** | Pinned 5a40defa tree (22 files) is a pure TS emulator/queue/types library: zero validator/plutus/script matches, no script-source extensions; `Emulator.ts` sha256 matches the catalogue pin exactly. |

All five dispositions are **UPHELD**. No RECLASSIFY, no ESCALATE.

## Per-verdict evidence

### CC-0002 — Cardano Foundation template, Anonymous data (Scalus) — UPHOLD

- Registry row: `dispositions.jsonl` line 1; catalogue row `catalogue-map.jsonl` row 2 —
  source `anonymous-data/fullstack/scalus/AnonymousDataTransactions.scala`,
  repo cardano-foundation/cardano-templates @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`.
- **Pin verified:** `manifest/pins.lock.json` GH-0001 → commit
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, snapshot
  `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2` (exists on disk).
- **Source read in full** (80 lines): `AnonymousDataTransactions.scala` defines
  `commitment`/`commitmentHash` (pure hashing), `store` = `TxBuilder … .payTo(owner,
  Value(ada), commitmentHash(nonce, data))` (lines 63–67) and `open` = pure datum-hash
  verification (lines 76–79). Docstring line 14: "On Cardano this needs no validator at
  all." Command run:
  `grep -n '@Compile\|Validator\|validator\|mintingPolicy\|ScriptPurpose'` over
  `anonymous-data/fullstack/scalus/` (main file, `test/AnonymousDataTest.scala`,
  `build.sbt`) → only the docstring hit; **zero validator code**.
- **Negative control (grep is not broken):** `grep -rln '@Compile'` over the whole
  `cbc86fc5d5a2` snapshot returns **22 files** in *other* templates
  (`auction/`, `htlc/`, `escrow/`, `vesting/`, `crowdfund/`, `factory/`, `lottery/`,
  `vault/`, `pricebet/`, `simple-transfer/`, `storage/`, `editable-nft/`,
  `payment-splitter/`, `upgradable-proxy/`, `constant-product-amm/`, `bet/`,
  `decentralized-identity/`) and **nothing under `anonymous-data/` or
  `atomic-transaction/`** — the zero-validator claim is a real property of these two
  templates, not a search artifact.
- **On-chain half not dropped:** `anonymous-data/onchain/aiken/validators/anonymous-data.ak`
  is catalogue row **CC-0001** (`selected`, unit `CU-001-cardano-foundation-template-anonymous-da`,
  W1); `coverage.jsonl` shows 5 accepted language artifacts for CU-001
  (`.abas/.cabol/.clog/.karda/.pascard`). The exclusion of the Scalus row therefore
  removes only genuinely off-chain code.

### CC-0004 — Cardano Foundation template, Atomic transaction (Scalus) — UPHOLD

- Registry row: `dispositions.jsonl` line 3; catalogue row 4 — source
  `atomic-transaction/fullstack/scalus/AtomicTransactions.scala`, same repo/commit.
- **Source read in full** (36 lines): single method `batchPay` = `senderUtxos.foldLeft(
  TxBuilder(env))(… .spend(Utxo(entry))).payTo(recipient, Value(amount)).complete(…)
  .sign(…)`. Docstring lines 11–12: "'batching' needs no contract — it is just spending
  several UTxOs in one transaction." Command run:
  `grep -rn '@Compile\|Validator\|mintingPolicy\|ScriptPurpose\|plutusV'` over
  `atomic-transaction/fullstack/scalus/` → **NO MATCHES**.
- **On-chain half:** `atomic-transaction/onchain/aiken/validators/atomic.ak` is row
  **CC-0003** (`selected`, unit `CU-003-cardano-foundation-template-atomic-trans`,
  wave W0-candidate, per `units.jsonl`). Progress note (not a classification defect):
  CU-003 artifacts are not yet in `coverage.jsonl` (0 hits) — the pilot translation has
  not landed/been recorded yet; the row is selected, not silently dropped.

### CC-0200 — ADA transfer (lley154/helios-examples) — UPHOLD

- Registry row: `dispositions.jsonl` line 93; catalogue row 200 — repo pinned at
  `186166e1a8dff66b1ddc6a064bc28f322e57150d` (pins.lock.json GH-0062; snapshot
  `186166e1a8df` exists). Row source path is empty — the row's subject is the
  `transfer-ada/` Next.js project.
- **No on-chain artifact in the project.** Commands run over
  `repositories/lley154/helios-examples/186166e1a8df/transfer-ada/`:
  - `find … -name '*.hl' -o -name '*.plutus' -o -name '*.cbor'` → empty
    (`hl-count: 0`). The project is 19 files: Next.js pages/components/styles/config.
  - `grep -rn 'validator\|Validator\|minting\|spendScript\|Plutus'` over
    `components/TransferAda.tsx`, `pages/index.tsx`, `package.json` → no hits.
    `TransferAda.tsx` is a plain React address/amount form; `package.json:12`
    `"@hyperionbt/helios": "^0.11.2"` is the off-chain tx-building library, as the
    note states.
  - `scripts/transfer-tx.sh` is a plain cardano-cli wallet payment:
    `--tx-in <utxo> --tx-out <addr>+2000000`, sign, submit (lines 36–52).
    `grep -rn 'script-file\|script-hash\|reference-tx\|execution-unit'` over the whole
    project → **NO FLAGS**. (Line 51's echo "Submit the tx with plutus script…" is a
    copy-paste leftover string; the tx it submits carries no script input.)
- **Inventory claim verified:** `manifest/contract-files.jsonl` contains exactly **32**
  GH-0062 rows, covering `donation/ emulator/ events/ nft/ nft-multisig/ vesting/
  vitest/` only — **no `transfer-ada/` path**, exactly as the note's "32-file join"
  states. (The corpus's own repo-level join stamps `contract_ids CC-0200…CC-0206` on
  all 32 files; the campaign's catalogue then split per use-case.)
- **No on-chain content hidden behind this row:** every on-chain file of the repo is
  attributed to another row — `nft/contracts/nft.hl` → CC-0201 (selected, CU-201,
  accepted), `vesting/contracts/vesting.hl` → CC-0204 (selected, CU-204, accepted),
  `donation/contracts/donation.hl` → CC-0205 (selected, CU-205, accepted),
  `emulator/src/nft.hl` → CC-0202 (`deferred-source-incomplete-in-corpus`, a different
  blocker class audited by its own reviewer).

### CC-0206 — Contract event monitoring (lley154/helios-examples) — UPHOLD

- Registry row: `dispositions.jsonl` line 95; catalogue row 206. Same pin as CC-0200.
- **Row subject is off-chain:** `events/` is a Next.js monitoring app. Its
  validator-keyword hits decompose into non-Plutus material:
  - `events/pages/api/events.ts:5` — `express-validator` (npm form-validation package);
    line 45 invokes `spend-tx.sh` (off-chain submission against an already-deployed
    script).
  - `events/pages/index.tsx:215–216` — `Address.fromValidatorHash(…)` address
    derivation for monitoring.
  - `events/src/helios.js` (812,142 B) — the vendored Helios compiler distribution
    (library, identical by hash to `donation/src/helios.js` and `vesting/src/helios.js`,
    CF-0011102/CF-0011121).
- **The one real on-chain artifact is disclosed, and its logic is already translated:**
  `events/contracts/donation.hl` = inventory **CF-0011104** and `events/src/donation.hl`
  = **CF-0011110** (both 2527 B, sha256 `4cced438f5a3…`) — exactly the "variant
  donation.hl (CF-0011xxx, 2527B) in the inventory" the note discloses. Diff versus the
  translated `donation/contracts/donation.hl` (CF-0011095, 2548 B, sha256
  `51c0f129b3ac…`, translated as CU-205 with 5 accepted artifacts):
  ```
  -// Increment version number for the contract if needed
  -const version = 2
  +// Increment version if requried
  +const version = 01
  ```
  — the only changes. `grep -n 'version' events/contracts/donation.hl` shows the
  constant is declared and never used (dead), so the variant carries **zero new
  on-chain semantics** relative to CU-205. Both catalogue notes (CC-0205: "divergent
  variant, not byte-identical (no dedup group)"; CC-0206: "that on-chain logic belongs
  to the donation use case") state this accurately. Honest exclusion, not convenience:
  translating the 21-byte-different copy would reproduce CU-205 modulo a dead constant.

### CC-0216 — plu-ts emulator examples (HarmonicLabs/pluts-emulator) — UPHOLD

- Registry row: `dispositions.jsonl` line 98; catalogue row 216 — repo pinned at
  `5a40defa6b043376e9054a394f55b646e2d689aa` (pins.lock.json GH-0045; snapshot
  `5a40defa6b04` exists).
- **Source pin exact:** `shasum -a 256 src/Emulator.ts` →
  `c665c01ffe0bad3548045c4b88a7f60b6816f637cbb33f50169e2b51891629fe` — matches the
  catalogue row's `source_sha256` character-for-character.
- **Whole-tree census:** `find <snapshot> -type f | wc -l` → **22 files**:
  11 `.ts`, 4 `.json`, 3 `.md`, 2 `.cjs`, 1 LICENSE, 1 .gitignore. Contents:
  `src/{Emulator,experiment,index,queue}.ts`, `src/types/`, `src/utils/`,
  `tests/{emulator,experiments,helper,queue}.test.ts` — an emulator/queue/types
  library, as claimed.
- **No validator anywhere:** case-insensitive
  `grep -ri 'validator\|plutus\|script'` over `src/` and `tests/` → after discarding
  self-referential `pluts-emulator`/`plu-ts` strings, **zero remaining matches**; and
  `grep -rln 'mkValidator\|mintingPolicy\|SpendingPurpose\|MintingPurpose\|
  validatorHash\|ScriptContext\|spendScript\|mintScript'` → **no files**. No
  script-source extensions exist in the tree (`.hl/.ak/.plutus/.aesir/.scala` absent
  from the extension census).

## Checks run (all executed this session)

1. `grep -n 'off-chain-only' dispositions.jsonl` → exactly 5 rows (lines 1, 3, 93, 95, 98).
2. Plan §4 read (lines 134–161) — on-chain gate is §4 selection bullet 3.
3. pins.lock.json lookups for GH-0001/GH-0062/GH-0045 — all three commits match the
   catalogue rows; snapshot dirs exist.
4. Full reads: `AnonymousDataTransactions.scala`, `AtomicTransactions.scala`.
5. Greps for validator markers over both CF-template scalus dirs (no code hits) and the
   whole-templates `@Compile` census (22 files elsewhere, none in these two templates).
6. Sibling-row checks in `catalogue-map.jsonl`/`units.jsonl`/`coverage.jsonl`:
   CC-0001 → CU-001 selected/accepted (5 artifacts); CC-0003 → CU-003 selected
   (artifacts pending); CC-0201/0204/0205 selected+accepted; CC-0202 deferred (other
   class).
7. `transfer-ada/`: file census, `.hl`/`.plutus`/`.cbor` find (0), validator grep (0),
   `transfer-tx.sh` read, script-flag grep (0).
8. `events/`: app-code validator-hit decomposition; shasum + wc of the four
   `donation.hl` copies; full `diff -u` canonical vs events variant; dead-`version`
   grep.
9. `pluts-emulator/5a40defa6b04`: 22-file census by extension; validator/plutus/script
   greps over src+tests (0); `Emulator.ts` sha256 == catalogue `source_sha256`.
10. `contract-files.jsonl` GH-0062 join census: 32 rows, no `transfer-ada/` path.
11. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`.

## What I did NOT check

- The corpus bundle digests of plan §5 (STATUS.md, pins.lock.json, bundle-state.json,
  contract-source-map.jsonl, contract-file-summary.json) were **not** recomputed; I
  relied on `pins.lock.json` as shipped for the snapshot↔commit binding. Record-level
  honesty did not require a bundle re-verification, and none was asked for.
- Other blocker classes (`capability-gap`, `fragment-only`, and CC-0202's
  `deferred-source-incomplete-in-corpus`) are **out of scope** — sibling reviewers
  audit those; I only confirmed CC-0202 exists so no on-chain file of GH-0062 is
  unaccounted for.
- Whether CU-003's (CC-0003) pilot translation eventually lands: not verifiable from
  the current registry (0 coverage hits). Recorded as a campaign-progress observation,
  not a disposition defect.
- Runtime behavior of any corpus code — never executed (hard law).
- License fields (MIT/Apache-2.0) were read from the registry but not independently
  re-verified against `licenses/`; license is not load-bearing for the on-chain gate.
- The `offchain/` sibling trees of the CF templates (meshjs/pycardano/ccl-java/
  evolutionsdk) were not individually inspected; they are self-described off-chain
  variants and none is the subject of an audited row.

## Class summary

The `off-chain-only` class is honest. All 5 records survive direct verification against
the pinned corpus trees: the two Scalus CF-template rows contain zero validator code
(controlled against 22 `@Compile` files elsewhere in the same repo) with their on-chain
halves carried by selected sibling rows; `transfer-ada/` has no on-chain artifact at all
and none of its files entered the inventory; the `events/` row's only on-chain artifact
is a disclosed, logically identical (dead-constant diff) copy of the validator already
translated as CU-205; and the plu-ts emulator tree is validator-free with an exact
source-hash pin. The disposition notes' specific factual claims (grep results, hashes,
sizes, inventory joins) all reproduced exactly. No exclusions of convenience found.
