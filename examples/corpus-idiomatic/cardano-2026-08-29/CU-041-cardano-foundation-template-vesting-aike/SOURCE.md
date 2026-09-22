# SOURCE — CU-041-cardano-foundation-template-vesting-aike

- **Corpus row id:** CC-0041
- **Contract:** Cardano Foundation template — Vesting (Aiken)
- **Source repo (upstream):** cardano-foundation/cardano-templates
  (https://github.com/cardano-foundation/cardano-templates)
- **Pinned commit:** cbc86fc5d5a25daece94666a9e6f1c48368c1c72
- **Source path (in repo):** vesting/onchain/aiken/validators/vesting.ak
- **Source sha256:** 88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
  (`corpus-idiomatic/cardano-2026-08-29/campaign.lock.json`, surface-baseline pin)
- **Translation date:** 2026-09-22
- **Author lane:** smoke-cabol
- **Script purpose (source):** spending (Aiken `validator vesting { spend(...) }`)

## Local resolution (controller could not pre-resolve; lane located the file)

- Corpus root (READ ONLY):
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`
- Row located in `manifest/contract-source-map.jsonl` line 41
  (`contract_id: CC-0041`, repo_id GH-0018, path hint `vesting/onchain/aiken`).
- Pin located in `manifest/pins.lock.json` (repo `GH-0018`, `commit_sha`
  cbc86fc5d5a25daece94666a9e6f1c48368c1c72, `snapshot_path`
  `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2`).
- Local source file:
  `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/onchain/aiken/validators/vesting.ak`
- Verification run in this lane (2026-09-22):
  `shasum -a 256 <local source file>` →
  `88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef` —
  exact match with the expected digest. The corpus was only read and hashed,
  never executed.

## Exercised authorities

- Locked exemplar: `test/family/locked_fc01/family_vesting_claim.cabol`
  (sha256 `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`,
  per `campaign.lock.json`).
- Style rules: `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
  (verified byte-identical inside `STYLE-GUIDE.md`).
- Locked-surface authority:
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (LD-C1..C5, LD-C7, FAM-1/FAM-2).

## Revision record

- Revision 1 (2026-09-22, revise round 1 per L-5): removed line 17 `SCRIPT-PURPOSE. SPENDING.` per senior review F-1 (Phase 8 LD-C3: SCRIPT-PURPOSE cannot accompany the locked tagged LINKAGE; TAG 1 is the one purpose declaration). No other change.
