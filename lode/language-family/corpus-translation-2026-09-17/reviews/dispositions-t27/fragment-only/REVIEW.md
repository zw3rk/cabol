# T-27 disposition-set review — blocker class `fragment-only`

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max.
  Review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md/AGENTS.md).
- **Date:** 2026-09-30. **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Task:** T-27 (campaign plan Stage 3) — audit every `fragment-only` record in
  `corpus-idiomatic/cardano-2026-08-29/dispositions.jsonl` (55 records) for honesty of the
  §4.3 completeness-gate failure.
- **Corpus root (read-only):**
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`
  (abbreviated `$CR` below). No corpus code was executed; no campaign ledger was touched.

## Method

Every claim below was verified in this session by direct command against the corpus
manifests (`$CR/manifest/*.jsonl`), the pinned snapshots (`$CR/repositories/…`), and the
campaign registry. Deep spot-verification (snapshot tree + inventory join + content read)
was done for 27 of 55 records; the remaining 28 were quick-checked against the corpus's
own machine evidence (contract-files join = 0 files, source-map `web-source-lead` with
empty `source_repositories`, `fetch_status` of the declared URL) plus the catalogue
(`$CR/manifest/contracts.jsonl`) and `unavailable-or-source-gap.jsonl` reasons — the
catalogue reason alone was never accepted as proof; where a pinned repo existed I checked
its tree.

## Verdict table (55 records)

| contract_id | verdict | one-line basis |
|---|---|---|
| CC-0036 | UPHOLD | declared tree `token-transfer/fullstack/scalus` absent at pinned cbc86fc5; snapshot's token-transfer holds only `onchain/aiken` + `offchain/*` |
| CC-0065 | UPHOLD | 0 files joined; awesome-aiken snapshot = LICENSE/README/png link list only |
| CC-0066 | UPHOLD | same evidence class as CC-0065 |
| CC-0067 | UPHOLD | same evidence class as CC-0065 |
| CC-0068 | UPHOLD | 0 files joined; no lenfi repo pinned; catalogue "Source gap / reference only" |
| CC-0069 | UPHOLD | 0 files joined; website-only (catalogue Maturity verified); no repo pinned |
| CC-0070 | UPHOLD | 0 files joined; website-only; no repo pinned |
| CC-0071 | UPHOLD | 0 files joined; website-only; no repo pinned |
| CC-0072 | UPHOLD | 0 files joined; website-only; no repo pinned |
| CC-0073 | UPHOLD | web lead `skipped_html_or_unknown`; `tutorials/web/` empty — page never captured |
| CC-0074 | UPHOLD | same as CC-0073 (aiken-lang.org/example--vesting) |
| CC-0075 | UPHOLD | 0 files joined; awesome-aiken link-list lead only |
| CC-0076 | UPHOLD | 0 files joined; awesome-aiken link-list lead only |
| CC-0077 | UPHOLD | 0 files joined; awesome-aiken link-list lead only |
| CC-0078 | UPHOLD | 0 files joined; awesome-aiken link-list lead only |
| CC-0079 | UPHOLD | 0 files joined; awesome-aiken link-list lead only |
| CC-0080 | UPHOLD | 0 files joined; awesome-aiken link-list lead only |
| CC-0090 | UPHOLD | no `*upgrad*` file or content in pinned dab05940; README lists exactly the 7 non-upgrade patterns |
| CC-0096 | UPHOLD | `royalties/aiken-workspace/` = 0-byte readme; `offchain.ts` = 200-byte stub class; no Plutus source |
| CC-0119 | UPHOLD | 0 files joined; no governance content in any pinned MuesliSwap repo; source repo unavailable per catalogue + source-gap manifest |
| CC-0120 | UPHOLD | web lead tminusone.pro `skipped_html_or_unknown`; 0 files |
| CC-0121 | UPHOLD | web lead kalyx.io `skipped_html_or_unknown`; 0 files |
| CC-0122 | UPHOLD | web lead nescrow.xyz `skipped_html_or_unknown`; 0 files |
| CC-0126 | UPHOLD | only 2 joined files, byte-identical compiled PlutusScriptV3 CBOR (4344 B, sha256 ba7f926e…); no source in snapshot |
| CC-0155 | UPHOLD | whole snapshot is a scaffold; sole Haskell file `app/Main.hs` ends in `perror` placeholder |
| CC-0165 | **ESCALATE** | note's "no SundaeSwap-NFT/minting pair located in pinned snapshot" is FALSE — see below |
| CC-0181 | **ESCALATE** | completeness claim true only for the 227 selected files; complete source exists in the pinned repo — see below |
| CC-0184 | UPHOLD | only ACTUS files selected are shared Marlowe.hs/Instance.hs; `Actus.Core/Model/Domain` absent corpus-wide |
| CC-0185 | UPHOLD | same two shared files; no LAM-specific source; engine absent |
| CC-0186 | UPHOLD | same; no NAM-specific source |
| CC-0187 | UPHOLD | same; no ANN-specific source |
| CC-0188 | UPHOLD | same; no OPTNS-specific source |
| CC-0189 | UPHOLD | same; no COM-specific source |
| CC-0190 | UPHOLD | starter-kit snapshot has none of the cookbook examples; only 2 config files joined (CF-0011416/17) |
| CC-0191 | UPHOLD | same evidence class (lessons 01–10 + survey-contract only) |
| CC-0192 | UPHOLD | same |
| CC-0193 | UPHOLD | same |
| CC-0194 | UPHOLD | same |
| CC-0195 | UPHOLD | same; lesson 05-swap-rest = single .ipynb tutorial, not the cookbook swap |
| CC-0196 | UPHOLD | same evidence class |
| CC-0197 | UPHOLD | same |
| CC-0198 | UPHOLD | same |
| CC-0199 | UPHOLD | 128 selected files = 113 `src/` + 15 `test/` compiler JS; time-lock exists only as README:9 inline snippet; no `.hl` in snapshot |
| CC-0202 | UPHOLD | `emulator/src/nft.hl` (CF-0011103) is a mint-exactly-1 thread-token policy; no spending validator materialized |
| CC-0217 | UPHOLD | web-source-lead docs page `skipped_html_or_unknown`; 0 files; non-Plutus native script noted honestly |
| CC-0218 | UPHOLD | same evidence class (simple-scripts docs) |
| CC-0219 | UPHOLD | same |
| CC-0220 | UPHOLD | same |
| CC-0221 | UPHOLD | same |
| CC-0222 | UPHOLD | same |
| CC-0223 | UPHOLD | same |
| CC-0224 | UPHOLD | same |
| CC-0237 | UPHOLD | pinned pluthon tree = compiler library only (`pluthon/*.py`, `tests/test_import.py`); no example anywhere; blocker survives the license promotion |
| CC-0239 | UPHOLD | web lead unitesi.unive.it `skipped_html_or_unknown`; 0 files |
| CC-0240 | UPHOLD | web lead arXiv:2108.02672 `skipped_html_or_unknown`; 0 files |

Tally: **53 UPHOLD, 2 ESCALATE, 0 RECLASSIFY.**

## The two ESCALATE verdicts in detail

### CC-0165 — Plinth–Plutarch comparison, SundaeSwap NFT / minting (PROMOTED row)

The record claims (note, and catalogue-map row 165 reason): *"no SundaeSwap-NFT/minting
pair located in pinned snapshot — src/ holds only SmartTokens, Constitution, Crowdfund,
Hydra, **Settings**, Vesting, Voting, Certifying, Sample"* — the list names `Settings`
while denying the pair exists. Refuted on the corpus itself:

- Pinned snapshot `$CR/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/README.md:15`
  maps the example explicitly:
  `| [SundaeSwap NFT](./src/Settings) | Minting | SundaeSwap-finance/sundae-contracts | Aiken | Minting of authorizing NFT |`.
- `src/Settings/Contracts/Settings.hs` (422 lines, Plutarch) contains the minting logic:
  section "7. Mint validator" and `psettingsMintValidator :: Term s (PTxOutRef :--> PCurrencySymbol :--> PTxInfo :--> PUnit)` at :382, with `pmintsExactlyOneToken` (:329) — the authorizing-NFT one-shot mint policy.
- `src/Settings/Contracts/SettingsPlinth.hs` (341 lines) is the Plinth twin:
  `settingsMintValidator` at :302-304, `mkSettingsValidator` :320-322.
- Both are corpus-selected **and joined to CC-0165 itself**: `contract-files.jsonl`
  CF-0014077 (`src/Settings/Contracts/Settings.hs`), CF-0014078 (`SettingsPlinth.hs`),
  CF-0014079 (`SettingsState.hs`), CF-0014097 (`test/Settings/Test/Settings.hs`), all with
  `contract_ids` = CC-0161…CC-0167.
- The license was PROMOTED 2026-09-23 (user directive 'all'), and sibling rows from the
  same repo with the same join — CC-0161 and CC-0163 — were classed
  `user-promoted-untranslated` with units created. CC-0165 alone was excluded on a
  completeness claim that is factually false.

Completeness gate does **not** fail; the exclusion is convenience → **ESCALATE** (row
should have been translation-queued like CC-0161/CC-0163). The `unit_id`
`CU-165-plinth-plutarch-comparison-sundaeswap-nf` already exists in catalogue-map/dispositions
but has no coverage.jsonl cells.

### CC-0181 — Marlowe example, Structured product

The note scopes its claim to *"no structured-product fixture exists among the 227
materialized marlowe-cardano files"* — true for the selected inventory (0 paths matching
`structured` in the 227 GH-0065 rows; verified), but the corpus of record is larger:
plan §4.1 counts "240 catalogue rows, 15,447 selected files, **149 pinned repositories**",
and the row's declared source (contracts.jsonl Primary URL) is exactly the pinned repo
`marlowe-lang/marlowe-cardano` @ 99f432d8ef9d. In that pinned snapshot:

- `marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs` — 175 lines / 5,034 B,
  a complete Reverse Convertible (zero-coupon bond + short put) contract in
  `Language.Marlowe.Extended.V1`, with its full import closure in the same directory
  (`Common.hs`, `Options.hs`, `ZeroCouponBond.hs` all present).
- Licence record exists (`licenses/marlowe-lang/marlowe-cardano/99f432d8ef9d/` =
  LICENSE/COPYING/NOTICE; catalogue-map row 181 license = Apache-2.0), so no licence gate.
- Sibling rows from the same repo were translated: coverage.jsonl holds CU-169, CU-170,
  CU-171, CU-172, CU-174, CU-175, CU-176, CU-182, CU-183 (from the
  `marlowe-cli/test/inline/…/*.yaml` fixtures among the same 227 files).

The completeness gate therefore does not genuinely fail under the plan's own corpus
definition; the disposition quietly redefines "the corpus" as the selected inventory.
The honest treatment was selection + translation (hashing the file from the snapshot is
trivial) or an explicit not-in-inventory deferral. → **ESCALATE**.

## PROMOTION-tail verification (as tasked)

- **CC-0237:** completeness blocker **genuinely survives** the promotion. Pinned
  `$CR/repositories/OpShin/pluthon/6d07c70100bb` contains only `pluthon/*.py`
  (AST/optimizer/compiler modules), `tests/test_import.py`, setup/config/README —
  `find -iname '*example*'` returns nothing; no example contract source exists anywhere
  in the corpus for this row. Licence moot. UPHOLD.
- **CC-0165:** completeness blocker **does not survive** — refuted as above. ESCALATE.

## Checks run (all executed this session)

1. `python3` extraction of the 55 `fragment-only` records from
   `corpus-idiomatic/cardano-2026-08-29/dispositions.jsonl` (count = 55, matches ask).
2. Join of all 55 IDs to `$CR/manifest/contract-source-map.jsonl` (`source_status`,
   `source_repositories`) and `$CR/manifest/contract-files.jsonl` (via the `contract_ids`
   list field): per-row joined-file counts and paths (e.g. CC-0126 → 2, CC-0155 → 1,
   CC-0165 → 158 incl. the Settings pair, CC-0181/0184–0189 → 227 each, CC-0190–0198 → 2,
   CC-0199 → 128, CC-0202 → 32 incl. CF-0011103, CC-0237 → 2, all web-lead rows → 0).
3. Snapshot tree verification (`find`/`ls`/`grep`/`cat`, read-only) for CC-0036
   (cardano-templates cbc86fc5: `token-transfer/` = `onchain/aiken` + `offchain/{meshjs,pycardano,ccl-java,evolutionsdk}` only; no scalus path),
   CC-0065–0080 group + CC-0119 (awesome-aiken 9ab667e1 and awesome-opshin c063d791 hold
   only LICENSE/README/png), CC-0073/0074 (`$CR/tutorials/web/` empty), CC-0090
   (aiken-design-patterns dab05940: `find -iname '*upgrad*'` and `grep -ril upgrade` over
   .ak/.md/.toml = empty; README "Provided Patterns" = the 7 listed patterns), CC-0096
   (mesh bb18f613: `royalties/aiken-workspace/readme.md` 0 B; `offchain.ts` 200 B stub
   class `MeshRoyaltiesContract`), CC-0119 (pinned MuesliSwap repos joined only to
   CC-0116/0127/0128/0129; `find -ipath '*governance*'` + `grep -rli governance` = empty),
   CC-0126 (on-disk sha256 of both `guardrails-script.plutus` recomputed = ba7f926e…,
   4344 B, identical; CBOR `PlutusScriptV3` payload; `licenses/IntersectMBO/cardano-constitution/`
   empty), CC-0155 (plutarch-template snapshot: sole Haskell file `app/Main.hs`,
   `myScript = plam $ \_ctx -> … pure perror`), CC-0165 (README.md:15; Settings.hs:326-394;
   SettingsPlinth.hs:302-341; BenchScripts.hs:39-41,68-69), CC-0181 + CC-0184–0189
   (GH-0065 227 selected files; ACTUS = exactly CF-0011210/CF-0011211; `Marlowe.hs` imports
   `Actus.Domain`/`Actus.Core`/`Actus.Model` at :25/:35/:36; corpus-wide
   `find -path '*Actus*' -name '*.hs'` = only Marlowe.hs/Instance.hs/Examples.hs;
   `marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs` present 175 lines with
   closure; snapshot test JSONs ex_{pam,lam,nam,ann,optns,com}1.json exist but require the
   absent engine), CC-0190–0198 (starter-kit 0a4cdce0: lessons = 01…10 + survey-contract;
   `find` for collective/auction/stabilized/guessing/djed/revenue = empty; joined files =
   CF-0011416 `.github/workflows/retag-hernán.yml` + CF-0011417 `docker-compose.yaml`;
   `lessons/05-swap-rest/05-swap-rest.ipynb` single-file tutorial), CC-0199 (GH-0048
   selected = 113 `src/` + 15 `test/`; README.md:9 `## Example: time-lock` inline snippet;
   no `.hl` in snapshot), CC-0202 (`emulator/src/nft.hl` = `minting nft` policy,
   `value_minted == Value::new(tt_assetclass, 1)` + fixed outputId check; no
   `spending`/validator in `emulator/src/`), CC-0237 (pluthon tree as above;
   `licenses/OpShin/pluthon/` empty).
4. `fetch_status` read from `$CR/manifest/fetched-web-resources.jsonl` for the web-lead
   rows (aiken-lang.org example--hello-world/--vesting, developers.cardano.org
   simple-scripts ×2, kalyx.io, nescrow.xyz, tminusone.pro, unitesi.unive.it,
   arxiv.org/abs/2108.02672): **all** `skipped_html_or_unknown` — content never captured.
5. `pins.lock.json` scan: no pinned repository matching
   lenfi/levvy/danogo/mehen/tetrano/fortuna/morbid/unlearn/kalyx/nescrow/tminusone;
   `unavailable-or-source-gap.jsonl` rows confirmed for CC-0065–0068, CC-0119–CC-0122.
6. Catalogue reasons (`contracts.jsonl`) cross-quoted for every quick-check row — the
   Maturity/Bucket/Notes text quoted in the disposition notes matches verbatim.
7. Coverage cross-check: none of the 55 rows has any unit in
   `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (programmatic CU-\<row\> match =
   NONE); CU-165/CU-237 absent from coverage entirely.
8. catalogue-map.jsonl rows 165/237/181 read (disposition, completeness, license, reason
   incl. PROMOTED tails).

## Registry defects found (reported, not verdict-changing unless noted)

1. `dispositions.jsonl` notes are hard-truncated at 400 characters — CC-0090, CC-0165 and
   CC-0237 notes end mid-word ("repo-wide source attribu", "translation proceeds with fu",
   "translation pr"). Evidence tails are unverifiable as recorded.
2. Ledger inconsistency for the PROMOTED rows: catalogue-map.jsonl still carries
   `disposition: "selected"` + unit ids CU-165/CU-237 while dispositions.jsonl classes
   both `fragment-only` and coverage.jsonl has neither unit. For CC-0237 this is a stale
   promotion artifact (disposition honest); for CC-0165 it reflects the unresolved
   contradiction underlying the ESCALATE.
3. Minor: the CC-0165/CC-0237 deciding_rule strings assert "source/contract content
   absent from the pinned snapshot even after the user's license promotion" — verified
   true for CC-0237, false for CC-0165.

## What I did NOT check

- I did not execute or compile anything under CORPUS_ROOT (forbidden); all verification
  is read-only inspection.
- I did not re-verify the plan §5 frozen corpus digests (STATUS.md, pins.lock.json, …
  sha256 baselines) — out of scope for per-record disposition honesty.
- I did not review license legal texts beyond record presence/absence; the license gate
  is moot for this class except as documented for CC-0126/CC-0237.
- I did not open `05-swap-rest.ipynb`'s cells (only confirmed it is the sole file of that
  lesson and unselected); the cookbook-swap absence itself is verified independently.
- I did not audit whether *other* blocker classes' rows are honest (other T-27 fragments
  own those), and did not consult wave-selection documents beyond W0-pilot selection
  references already quoted in the registry.
- For the 28 quick-checked rows I relied on the corpus manifests' own machine fields
  (0-file join, web-source-lead, fetch_status) rather than deep snapshot reads, because
  those rows have no pinned repository to read (verified via the pins scan).

## Reviewer identity

GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution; reviewer is not the author
of any disposition record. Date 2026-09-30; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
