# REVIEW — CU-064-cardano-ambassador-tool-validators x cardalog (W5 r1)

- **Verdict: ACCEPT** (accepted-pending-route per A6 — the pre-lock cardalog route
  rejects the locked-surface forms; every form used is authority-sanctioned and the
  rejection is reproduced and logged below).
- **a6_confirmed: true**
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md) after the Kimi allowance was exhausted. Date 2026-09-29.
  Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c36f (verified an ancestor
  of HEAD via read-only `git merge-base --is-ancestor`). W5 review round 1
  (campaign plan T-21). Reviewer is not the author lane; the translator self-report
  was not in the repo, not requested, and not reconstructed (plan §9 bias control).

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.clog`
— sha256 recomputed this session:
`887e7a10e07dc5fc5facbe4c1d12421d2ab45a63c2b4f080c9fddb92aae82d5c` (matches the
ask's pinned value; see SHA256SUMS). Corpus source of record
`on-chain/validators/proposal/spend.ak` at repo pin
`cardano-foundation/cardano-ambassador-tool@77297436704b93ba53887a0284203a4b264e64ad`
read in full (30 lines); its sha256 recomputed:
`ca4d7a99de8b90c9f65f2acf550d6bf9f976210bfa80086cf91dc54ef1d22668` — matches the
pinned value in the ask, the artifact header (`.clog:6`), and SOURCE.md:9.

## Six rubric classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing element of `spend.ak` is traced or recorded:

- Parameter `oracle_nft: PolicyId` (spend.ak:7): recorded-not-relocated with
  reasoning (`.clog:112-124`) — datum relocation would fabricate a decode the
  source never performs (the datum is `_datum: Option<ProposalDatum>` bound unused,
  spend.ak:9) and move trusted oracle-NFT selection into transaction data; no
  policy-id literal fabricated (CLG-10). Sound under CLG-19.3's own carve-out
  ("where datum relocation would change the policy…"), and with no clause there is
  no call site, so no deployment fact (CU-201 no-dead-fact record verified at
  CU-0201… see checks: `CU-201-cardano-foundation-template-…` grep hit line 38).
- The four source gates (spend.ak:14-23) are each described accurately and recorded
  as CLG-15 gaps (`.clog:26-46, 62-81`): oracle lookup via
  `get_oracle_nft_datum` (verified in `on-chain/lib/utils.ak:13-33`: the
  `quantity_of(..., oracle_nft, "") == 1` predicate at :17-23, the
  NoDatum/DatumHash-fail/InlineDatum decode at :25-31); `find_input` own-input
  resolution (spend.ak:19); `value_policy_info` token identification
  (spend.ak:21-22, third tuple member ignored — matches source); the burn gate
  `policy_only_minted_token(mint, policy_id, asset_name, -1)` (spend.ak:23) with
  the call-site reading honestly hedged and additionally grounded by the repo's
  own spec (`on-chain/spec/5_proposal/spend.md:16-18`, "Proposal token in own
  input is burnt" — read and verified; the spec's parameter section :3-5 also
  matches `.clog:112-114`).
- `OracleDatum` spans `on-chain/lib/types.ak:19-39` with `proposal_token` at :33,
  and `ProposalDatum` at :102-107 — both verified by reading types.ak.
- The `else(_) { fail }` arm (spend.ak:26-28) is recorded (`.clog:23-24, 107-108`)
  and realized by the empty acceptance set (non-spending purposes reject in both).
- The `use` lines (spend.ak:1-5) are recorded as library plumbing, not translated
  (`.clog:137-140`, A7). The repo test module
  `on-chain/validators/tests/proposal/spend.ak` is mocktail-based test scaffolding
  (read its head: `use mocktail.{complete, mint, mock_tx_hash, …}`) — correctly
  excluded as non-policy.
- Expressibility claims independently re-derived: my own census over all 15
  canonical `examples/family/contracts/*/cardalog/*.clog` plus the locked fixture
  found only signer/validity/redeemer/output/tag relations (tx_signer/2,
  tx_validity_start/2, tx_signatory/1, tx_validity_lower/1,
  tx_validity_strict_after/1, tx_redeemer_constr/1, tx_redeemer_message/1,
  tx_output/2, signatories/2, member/2, validity_from/2, sha256_eq/2,
  authority_spent/2, mints_exactly_one/0) — nothing reads reference inputs, the tx
  input list, output values, or the mint field; FC04's `mints_exactly_one` is a
  pre-lock minting-purpose +1 form, not a -1 burn. The artifact's four
  inexpressibility records (`.clog:62-81`) are therefore correct, and no
  expressible subset exists beyond the entry declaration.
- Purpose preserved (A9): source is a spending handler plus else-fail; artifact
  header `% purpose: spending` (`.clog:8`) — never swapped.
- Posture: whole-policy reject-all, CLG-17 rung (b) (`.clog:83-98`) —
  `export_validator(proposal/1)` with no clause; a solution accepts, no solution
  rejects (LD-D1). The refused alternative (spending-purpose boundary shell, the
  CU-084 library form — verified at `CU-084-transaction-level-minting/
  …clog:44-48, 73-77`) would accept every spending context fail-open; CLG-17
  reserves documented fail-open for no-op-ish source accepts, which this burn
  gate is not. Net acceptance relation stated in the header (`.clog:100-110`):
  strictly STRONGER (empty acceptance set) — correct and CLG-17-conformant.

### 2. Surface legality (blocking) — PASS

Every form in the file is fixture- or authority-sanctioned:

- `:- module(cu064_cardano_ambassador_tool_validators, [proposal/1]).` (`.clog:146`)
  — fixture:1 shape; snake_case module name per CLG-14; naming convention matches
  accepted `cu055_cardano_options`, `cu060_pyth_crosschain_cardano_components`.
- `:- use_module(cardano_plutus_v3).` (`.clog:147`) — fixture:2.
- `:- plutus(v3).` (`.clog:149`) — fixture:5.
- `:- export_validator(proposal/1).` (`.clog:150`) — fixture:6.
- Percent comments only (`.clog:1-144, 152-158`) — CLG-01.
- No datum module import — matches the accepted CU-055/CU-085 skeleton practice
  (verified: their directive blocks import no datum module) and justified at
  `.clog:126-131`; no traversal_bound — correct, no clause enumerates anything and
  unused bounds are located errors (LD-D2); no Mercury syntax, no invented
  accessors, no foreign-language forms, no host imports, no embedded UPLC (A7).
- Zero-clause body: sanctioned by CLG-17 ("reject-all as the entry relation with
  … no satisfying clause"); no tag-fact ladder correctly omitted because the
  source redeemer is a single unnamed `_` (spend.ak:10) with no variant
  structure — the CU-085/CU-089 rule as recorded at CU-060 `.clog:110-114`
  (verified; CU-017's kept tag facts belong to a 3-variant enum, verified at
  `CU-017-cardano-foundation-template-escrow-aiken/…clog:52-54, 63`).
- Route behavior is not the legality test: the route rejects at the module
  export-list `[` — the locked fixture's own first form class (HARNESS.md:74
  baseline `1:33 invalid character '['`; artifact fails at `146:53` — same `[`,
  shifted only by the longer module name; column arithmetic checked).

### 3. Idiomaticity (quality) — PASS (two non-blocking notes → findings F-2, F-3)

Skeleton order, blank-line layout, banner density, module/entry naming, lane id
`w5-cu-064-cardalog` (matches accepted W1–W4 practice: `w4-cu-0055-cardalog`,
`w3-cu-0116-cardalog`, `w1-cu-0117-cardalog`, read directly), and the trailing
reject-all comment all match the locked fixture and the accepted campaign
convention (CU-055/CU-085/CU-116/CU-117 skeletons compared line-by-line).

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md (cardalog
cell) was audited and held: provenance hashes (recomputed both), wave/license
(cross-checked against `waves/W5-selection.md`: CU-064 = row 64, MIT,
complete-source), spec/utils/types/aiken.lock line citations (all read; aiken.lock
pins only stdlib v2.2.0 + vodka 0.1.13, and no cocktail file exists anywhere in
the pinned repo — `find` returned nothing), the "no clause" / "no datum module" /
"no tag ladder" / "not deployable" disclosures (all true of the artifact), and
every prior-artifact line citation opened and verified (see checks). The header's
"Source sha256 recomputed this session" claim is true (I recomputed it
independently). Nothing is overstated: cocktail semantics are explicitly hedged as
call-site reading; the base commit is disclosed as cited-from-siblings (and I
verified ancestry myself). No fabricated evidence found.

### 5. License/provenance (blocking) — PASS

Artifact header `.clog:1-12` carries unit id, corpus row id, repo, pin, path,
source sha256, license MIT, base commit, date 2026-09-29, lane
`w5-cu-064-cardalog`; reviewer field reads `queued (a senior review is pending;
you never self-accept)` — correct for a round-1 artifact (the
queued-plus-reviewer-id form is for artifacts already through an earlier round)
and verbatim the accepted prior-wave convention. SOURCE.md agrees on every field.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cardalog section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and first diagnostic. Reproduced by me this
session from `/Users/angerman/Projects/zw3rk/cabol` with the exact command the
ask names — see check P-1: identical output byte-for-byte.

## Findings

- **F-1 (evidence, not a defect):** Parse gate reproduced — see P-1. The failure
  is at the first locked-surface form in the file (the export-list `[` of
  `module/2`, `.clog:146`), the same form class by which the locked fixture
  itself fails today's route (HARNESS.md:74) → A6 accepted-pending-route.
- **F-2 (non-blocking, controller mirror item):** the cardalog section of the
  unit's LIMITATIONS.md (lines 57-65) states the reject-all posture and
  non-deployability but omits the explicit net-acceptance-relation sentence
  (weaker/stronger classification) that CLG-17 requires of every LIMITATIONS
  language section and that the accepted CU-055 precedent carried
  (`CU-055-cardano-options/LIMITATIONS.md:80`: "net acceptance strictly stronger
  than source, disclosed in header"). The full, correct sentence lives in the
  artifact header (`.clog:100-110`), so the lane's disclosure is complete — this
  is a gap in the controller-assembled mirror, not in the artifact. The
  controller should add the mirror sentence when recording this verdict (a revise
  lane cannot fix it: lanes write one artifact file only, per the recorded
  constraint in the same file).
- **F-3 (nano, non-blocking):** the header cites the spec as
  `spec/5_proposal/spend.md:14-18` etc. without the `on-chain/` prefix (actual
  path `on-chain/spec/5_proposal/spend.md`); the cited line contents are accurate
  (verified). Purely a path-precision nit; the file is uniquely resolvable in the
  pinned repo.
- **F-4 (context note, no action):** the artifact leans on CU-060 as "precedent"
  (e.g. `.clog:87-88, 97-101`). CU-060 is a same-wave W5 sibling, not a
  prior-wave accepted artifact; its own r1 review concluded earlier in this round
  (dossier REVIEW.md present, 2026-09-29 13:41 — I did not import its verdict).
  This does not weaken the artifact: every citation to CU-060's content was
  verified accurate against CU-060's `.clog` directly, and the load-bearing
  precedents are independently prior-wave and verified (CU-055 W4, CU-084 pilot,
  CU-085 W4, CU-116 W3, CU-117 W1, CU-201 pilot, CU-017 pilot).

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

- P-1 Parse gate (the ask's exact command):
  `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.clog`
  → stderr `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.clog:146:53-146:53: invalid character '['`,
  exit 1. Matches VERIFICATION.md's cardalog entry exactly (exit, state, first
  diagnostic).
- H-1 `shasum -a 256` on the artifact → `887e7a10…e82d5c` (matches pin).
- H-2 `shasum -a 256` on the corpus source `…/77297436704b/on-chain/validators/proposal/spend.ak` → `ca4d7a99…d22668` (matches pin; also matches `.clog:6`, SOURCE.md:9).
- R-1 Read in full: the artifact `.clog` (158 lines), `spend.ak` (30 lines),
  `on-chain/lib/utils.ak` (138 lines), style guide `sections/cardalog.md`,
  locked fixture `test/family/locked_fc01/family_vesting_claim.clog`,
  `on-chain/spec/5_proposal/spend.md`, REVIEW-RUBRIC.md, unit SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md.
- R-2 Read regions: `on-chain/lib/types.ak:1-40, 95-115` (OracleDatum 19-39,
  proposal_token :33, ProposalDatum 102-107), `on-chain/aiken.lock:1-30`
  (requirements 4-24: stdlib v2.2.0 + vodka 0.1.13 only),
  `on-chain/validators/tests/proposal/spend.ak:1-20` (mocktail scaffolding),
  FC00/FC01/FC04/FC06 cardalog canonicals in full.
- C-1 Relation census: `grep -hoE '(tx_[a-z_]+(/[0-9]+)?|sha256_eq/2|authority_spent(/[0-9]+)?|count/2|sum/3|signatories(/[0-9]+)?|member/2)' examples/family/contracts/*/cardalog/*.clog test/family/locked_fc01/family_vesting_claim.clog | sort | uniq -c`
  → tx_signatory ×20, tx_validity_lower ×6, tx_redeemer_constr ×6, tx_output ×4,
  signatories ×4, tx_validity_strict_after ×2, tx_redeemer_message ×2,
  tx_validity_start ×1(+directive), tx_signer ×1(+`/2` directive),
  tx_signed_by ×1, tx_redeemer_sha ×1, authority_spent ×1 — no input/value/mint/
  reference-input reader anywhere; confirms the artifact's CLG-15 records.
- C-2 Precedent-citation verification (sed of exact cited ranges, all accurate):
  CU-060 `.clog:69-73, 93-95, 97-101, 110-114, 128-135, 137-141, 152-160,
  168-181`; CU-055 `.clog:93-95, 142-148`; CU-084 `.clog:38-50, 71-79`;
  CU-085 `.clog:103-108`; CU-116 `.clog:61-74`; CU-117 `.clog:73-83`;
  CU-201 `:38` (dead-fact); CU-017 tag ladder `:36-57, 63, 71`.
- C-3 Convention greps: lane ids (`% lane:` → `w4-cu-0055-cardalog`,
  `w3-cu-0116-cardalog`, `w1-cu-0117-cardalog`, pilots) — `w5-cu-064-cardalog`
  consistent; reviewer lines all `queued (…)` pre-review; prior skeletons'
  directive lines (`:-` grep) — no-datum-module and no-traversal_bound both
  precedented (CU-055, CU-085).
- C-4 `find` in the pinned repo for `*cocktail*` → no hits (not vendored;
  matches `.clog:52-58` and LIMITATIONS.md:65).
- C-5 `git merge-base --is-ancestor 2c2700dcc… HEAD` → base commit is an ancestor
  (read-only git).
- C-6 Wave/license cross-check: `waves/W5-selection.md` lists CU-064 (row 64, MIT,
  complete-source, W5) — matches SOURCE.md:5 and header license.
- C-7 HARNESS.md cardalog route/baseline (check subcommand; locked-fixture
  failure `1:33 invalid character '['`) — matches the artifact's failure class.

## What I did NOT check

- The other four languages' cells of this unit (cabol/pascard/adabasic/karda
  artifacts and their VERIFICATION.md entries) — separate review cells; their
  parse gates were not reproduced here.
- The translator self-report — not in the repo, not requested, not reconstructed
  (plan §9); SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims
  and audited, credited as proof for nothing.
- Campaign ledgers (units.jsonl, catalogue-map.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — not read beyond the W5-selection doc; row facts
  taken from the ask and cross-checked against waves/W5-selection.md.
- The controller's "70/70 provenance_ok" claim (SOURCE.md:15) — not verifiable
  from the repo; the cardalog cell's own provenance was independently verified.
- Citations-within-citations to CU-086/CU-087/CU-089/CU-113/CU-026/CU-227/CU-048/
  CU-052/CU-018/CU-050/CU-010 `.clog` files — verified only through the
  intermediate carriers (CU-060/CU-116/CU-117/CU-055), which I read directly.
- No builds, no `dune`, no `make`, no corpus-code execution, no writes outside
  this dossier (REVIEW.md, SHA256SUMS only).
