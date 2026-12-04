# Stage 0 EXIT REVIEW — corpus-idiomatic campaign (T-11)

## VERDICT: REVISE

Stage 0 may NOT exit yet. Two blocking, precisely fixable defects (F-1, F-2)
and three minor items (F-3..F-5). No fabricated evidence, no dropped row, no
ledger dishonesty found — REJECT criteria are not met. All eleven pinned
digests match, the 240-row inventory is structurally sound and its dispositions
are evidence-backed except one row (F-1), templates and style guides are
complete and accurately cited, the smoke unit is honestly stated, the pilot
selection verifies, and all interlocks hold.

**Reviewer identity:** model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`),
fresh context, reasoning xhigh; date 2026-09-22. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is not the author of any
reviewed artifact (plan I-6, L-5). Provider per the 2026-09-22 review-provider
substitution recorded in the workspace instructions (Astra unavailable).

**Dossier:** `lode/language-family/corpus-translation-2026-09-17/reviews/stage0-exit-review-qwen38-2026-09-22/`
(this file + `SHA256SUMS` + `EVIDENCE-selected-135-hashes.txt`).

**Dossier conventions:** `SHA256SUMS` (93 entries) holds my own `shasum -a 256`
of every file whose content I inspected or hash-verified — repo-root-relative
paths for repository files, absolute paths for corpus files. The per-source
hashes of all 135 selected corpus rows are recorded per-row in
`EVIDENCE-selected-135-hashes.txt` (all MATCH) instead of being duplicated
into `SHA256SUMS`. The two drift scripts under `scripts/test/family/` were
executed (command + output + exit code recorded below) but not
content-reviewed, so they are deliberately absent from `SHA256SUMS`.

---

## Findings

### F-1 (BLOCKING, fixable) — CC-0133 selected under a license standard that identical rows were deferred under

`corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` row CC-0133
(`ernius/plutus-cardano-samples`, CU-133, wave W2) is `selected` with
`license: Apache-2.0`, while its own reason discloses: "license permissive but
recorded only in retained source — plutus-cardano-samples.cabal declares
'License: Apache-2.0' while no LICENSE file was captured and
licenses/ernius/plutus-cardano-samples/ is empty".

Verified facts (commands in "Checks run" below):

- `licenses/ernius/plutus-cardano-samples/` exists and is **empty** (`total 0`).
- The pinned snapshot `repositories/ernius/plutus-cardano-samples/3b5476e45725/`
  contains **no** LICENSE file; its `.corpus-provenance.json` records
  `"license_files": []`.
- The declaring file `plutus-cardano-samples.cabal` (`License: Apache-2.0`,
  `License-files: LICENSE`) exists in the raw snapshot but is **not** among the
  24 corpus-attributed files for CC-0133 in `manifest/contract-files.jsonl`
  (attributed set = 23 `.hs` + `mathbounty.plutus`; no `.cabal`).
- Factually identical or **stronger** patterns were deferred elsewhere:
  - CC-0061/CC-0062 (shard 3, `Anastasia-Labs/aiken-upgradable-multisig`,
    `payment-subscription`): `deferred-license-unrecorded` — empty licenses
    record, no root LICENSE, `license_files=[]`, only `aiken.toml`
    self-declares Apache-2.0. For CC-0061 the declaring `aiken.toml` **is**
    corpus-attributed (`extracted-contracts/GH-0005/aiken.toml`), i.e. its
    in-corpus license evidence is stronger than CC-0133's — yet it was deferred.
  - CC-0161..CC-0167 (shard 6, `seungheonoh/plinth-plutarch-comparison`):
    `deferred-license-unrecorded` — no LICENSE/COPYING anywhere in the pinned
    snapshot (verified: `find` returns none), empty manual-review licenses
    record, only a cabal `license: BSD-3-Clause` declaration; the `.cabal` is
    **not** in the attributed set either (verified).
- Plan §4 selection gate requires the license be "recorded in the corpus
  (`licenses/`, `LICENSES-AND-REDISTRIBUTION.md`)". `LICENSES-AND-REDISTRIBUTION.md`
  is generic builder guidance with no per-repo entries (read in full).

Assessment: the row **discloses** its basis honestly (reason + notes: "Confirm
Apache-2.0 declaration against upstream before publication (see shard
warning)"), so this is a rule-application inconsistency across shards, not
fabrication. But the disposition is not backed by the §4 license gate as the
campaign applied it to CC-0061/0062/0161–0167, and it biases one row toward
selection. Verdict law requires "every checked row's disposition is
evidence-backed" for ACCEPT.

**Correction (either arm, controller's choice, recorded in the ledger):**

1. Re-disposition CC-0133 to `deferred-license-unrecorded-pending-user` in
   `catalogue-map.jsonl` **and** `staging/rows-shard-5.jsonl`, and remove
   `CU-133-plutus-cardano-samples` from `units.jsonl` (135 → 134 units); or
2. Record an explicit adjudication standard (in the campaign STATUS/lock or a
   disposition note) stating why a snapshot-only metadata self-declaration
   satisfies §4 for ernius, and re-adjudicate CC-0061, CC-0062, CC-0161..0167
   under the same standard (they would become selected, with the same
   pre-publication confirmation caveat).

### F-2 (BLOCKING, fixable) — HARNESS.md records a `parse` invocation that does not exist for karda and cardalog; the baseline-evidence sentence is not reproducible as recorded

`lode/language-family/corpus-translation-2026-09-17/HARNESS.md`:

- lines 24–25 give the canonical gate invocations `dune exec karda -- parse
  <file>` and `dune exec cardalog -- parse <file>`;
- lines 56–59 ("Baseline parse evidence") claim that command "exited `1` for
  all of cabol, pascard, adabasic, karda, cardalog, **each with a located
  diagnostic** (stderr captured during Stage 0; full transcripts in the
  session log, **digests in `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json`**)".

Verified against the tree (no builds run — instruction):

- `grep -rn '"parse"' src/karda/` → **no matches**. `src/karda/karda_main.ml:24-51`
  usage block lists exactly: `version`, `compile`, `check`, `eval`, `cost`,
  `plan`, `audit-normalize`, `help`. There is no `parse` command at HEAD.
- `grep -rn '"parse"' src/cardalog/` → only `cardalog_tooling.ml:895
  | Phase_parse -> "parse"` (internal phase label); `cardalog_main.ml` dispatch
  (lines 777–894) has `check`, `format`, `plan`, bounded-auth variants — no
  `parse` branch, and falls through to `cardalog: unknown command` + usage.
- Both CLIs' sources last changed 2026-09-13 (`git log -- src/karda/`,
  `-- src/cardalog/`), before the base commit (2026-09-18); the campaign diff
  base..HEAD touches no `src/` path — so base == HEAD for these CLIs.
- Reproduction with the installed binaries (`_build/install/default/bin/…`,
  behaviorally matching HEAD sources):
  - `karda parse <fixture>` → exit 1, `karda: unknown command "parse"` + usage.
    Exit 1 is real but it is a **usage error**, not "a located diagnostic" on
    the fixture.
  - `cardalog parse <fixture>` → exit 1, `cardalog: unknown command "parse"` + usage.
    Same.
- The **substantive** baseline claim is nonetheless true via the real commands,
  reproduced in this review:
  - `karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1,
    `karda syntax line 1, column 1-line 1, column 1: unexpected character`
    (located diagnostic).
  - `cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
    `cardalog check: CLOG-LC2-E-PARSE: …clog:1:33-1:33: invalid character '['`
    (located diagnostic).
- `campaign.lock.json` contains **no transcript digests** (read in full;
  `route_baseline_observation` carries only per-language exit codes) — the
  "digests in campaign.lock.json" cross-reference is inaccurate.

The defect propagates to `sections/karda.md` ("Verification note":
`dune exec karda -- parse …` exited 1) and `sections/cardalog.md` ("today's
`dune exec cardalog -- parse <file>` route … exit 1 with a located
diagnostic"). Consequence if unfixed: the T-13 mechanical gate scripted from
HARNESS.md would run a nonexistent subcommand for every karda/cardalog
artifact; the resulting usage-error exit 1 could be misclassified as
`parse-rejected-route-prelock` for artifacts of any quality.

**Correction:** amend `HARNESS.md` (lines 24–25 and the Baseline parse
evidence section) to the real invocations — `dune exec karda -- check <file>`,
`dune exec cardalog -- check <file>` — with the reproduced located diagnostics
above (or the controller's actual Stage 0 transcripts, if the commands used
differed from what was recorded); fix the two style-section verification notes
to match; correct or drop the "digests in campaign.lock.json" sentence; and
when the lock is next amended (F-3), name the actual per-language command in
`route_baseline_observation`. cabol/pascard/adabasic `parse` invocations are
correct and were reproduced (see Checks run §5/§8).

### F-3 (minor) — campaign.lock.json task state is stale

`corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:44-45` records
`stage0_tasks_done: [T-01..T-05]`, `stage0_tasks_open: [T-06..T-11]`, but
T-06..T-10 landed in commit `29af6b77b` ("Stage 0 authoring, 240-row
inventory, pilot selection, CABOL smoke (T-06..T-10)"). The lock file was last
modified in `73e1f5603` only (`git log --follow -- …/campaign.lock.json`).
Correction: at Stage 0 exit, move T-06..T-10 to done and record the T-11
outcome.

### F-4 (minor) — Marlowe duplicate/gap exclusion wording overstates the search scope

CC-0173's reason says "no covered-call fixture in pinned marlowe-cardano
@99f432d"; CC-0177's says "no token-airdrop fixture"; CC-0168's says "no
notify-then-close fixture … (search over the 227 corpus-attributed files finds
no notify example)". The raw pinned snapshot (1360 files) **does** contain
unattributed `marlowe-test/reference/data/covered-call.contract`,
`marlowe-cli/test/templates/*/covered-call.yaml`, and
`marlowe-test/reference/data/nft-airdrop.contract` (verified via `find`).
The dispositions are nonetheless §4.2-consistent: the corpus-attributed file
set for CC-0168..0189 is exactly 227 files (verified in
`manifest/contract-files.jsonl`, repo_id GH-0065, shared by all 22 rows), its
only inline example fixtures are the six families CC-0169's note lists, and
CC-0169's recorded sha matches the manifest sha of
`marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml`
(`f805644888af…`). Correction: at T-25 disposition records, qualify "in pinned
marlowe-cardano" as "among the row's 227 corpus-attributed files" so the claim
is literally true; the exclusion decisions themselves stand.

### F-5 (observation) — registry files not yet created; worktree dirt outside the campaign

- `corpus-idiomatic/cardano-2026-08-29/` contains `campaign.lock.json`,
  `catalogue-map.jsonl`, `coverage.jsonl`, `units.jsonl`, `staging/` — but no
  `review-log.jsonl` and no `STATUS.md` (plan §6 lists both). Expected at this
  point: the first verdict (this review) is what opens `review-log.jsonl`, and
  STATUS.md updates at the stage transition (§11). Controller should create
  both at exit.
- `git status --porcelain` also shows ` M CLAUDE.md` and `?? .zcode/` —
  uncommitted, outside campaign roots, not in any commit since base; not an
  interlock violation (the interlock is commit-scoped), noted for hygiene.

---

## Checks run (all executed in this review session, 2026-09-22)

### 1. Digests — PASS (11/11 exact matches vs campaign.lock.json)

- `shasum -a 256` over the five corpus files under CORPUS_ROOT
  (`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`):
  `STATUS.md` `63d5ac3d…`, `manifest/pins.lock.json` `3b1e5625…`,
  `manifest/bundle-state.json` `777369bd…`,
  `manifest/contract-source-map.jsonl` `3eadc3a4…`,
  `manifest/contract-file-summary.json` `3fbeda7f…` — all equal to
  `campaign.lock.json:corpus_digests` and plan §5.
- `shasum -a 256` over `test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`:
  `e04afa5e…`, `3a8ae2ce…`, `964b9604…`, `ad279f33…`, `a806be07…` — all equal
  to `locked_fixture_digests`.
- `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  → `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` =
  `phase8_authority_digest`.
- `python3 scripts/test/family/check_locked_fc01_sources.py` → exit 0,
  `locked FC01 sources match the Phase 8 authority` (matches lock
  `t02_drift_checks`).
- `python3 scripts/test/family/check_plutus_v3_abi_pin.py` → exit 0,
  `Plutus V3 ABI pin matches cardano-ledger 6176e413b2be9880c23cedbdaa899f9752693b22`
  (matches lock). Scripts executed, not content-reviewed.

### 2. Inventory structure — PASS

Python parse of `catalogue-map.jsonl`: 240 rows; 240 unique `contract_id`; id
set == {CC-0001..CC-0240} exactly; `row_number` == 1..240 in order; every row's
disposition matches `selected | deferred-* | excluded-*`; every row has a
non-empty `reason`. Histogram (sums to 240): **135 selected**, **85
deferred-*** across 20 distinct sub-reasons (largest: source-gap 18,
source-not-in-corpus 17, license-unrecorded 11, missing-corpus-source 10),
**20 excluded-*** (duplicate ×9: CC-0009/0015/0168/0173/0177/0178/0179/0180/0215;
license-blocked-gpl-agpl-pending-user ×6; off-chain-only ×5).
Staging: 8 files × 30 rows = 240, no duplicate ids, id set == catalogue id
set, shard ranges contiguous (shard N = CC-(30N−29)..CC-(30N)); field-by-field
comparison of all 240 shard rows vs catalogue rows: **zero** value differences
on shared fields; the only asymmetry is `row_number` + `unit_id` present only
in the catalogue (merge-time derived), consistent with staging→merge.
`units.jsonl`: 135 units, 1:1 with the 135 selected rows (unit_id and
source_sha256 equal per row; no unit without a selected row).

### 3. Selected-row evidence — PASS at 135/135 scale (ask minimum was 12)

- Full sweep: for every one of the 135 selected rows, the source file exists at
  `CORPUS/repositories/<org>/<repo>/<commit[:12]>/<path>` and hashes
  (hashlib.sha256) to the recorded `source_sha256` — 0 failures. Per-row
  results: `EVIDENCE-selected-135-hashes.txt` in this dossier.
- License records: every selected repo has a non-empty
  `CORPUS/licenses/<org>/<repo>/` record **except** ernius (F-1). License
  *content* read for the 12 spot rows and matches the claim: MIT
  (cardano-templates, zklogin-aiken, plutarch-design-patterns, helios-examples),
  MIT-text (OpShin LICENSE.txt), Apache-2.0 (jpg-store, plinth-template,
  pebble, scalus), CC0-1.0 (spectrum-finance), BSD-3-Clause text (PiotrNap,
  "Redistribution and use in source and binary forms…").

### 4. Spot checks — 33 rows across all 8 shards, mixed dispositions (ask minimum: 12)

- **Selected, deep-verified (12):** CC-0001, CC-0041, CC-0047, CC-0063,
  CC-0098, CC-0123, CC-0130, CC-0156, CC-0201, CC-0210, CC-0211, CC-0228 —
  each: file exists at the 12-hex-pin path, sha256 matches, license record
  exists and its text matches the claimed identifier. Shard spread 1,2,2,3,4,5,5,6,7,7,8,8.
- **Duplicate exclusions (9):** CC-0009→CC-0010 and CC-0015→CC-0016:
  byte-identical files on disk, recorded shas equal (verified by re-hash).
  CC-0215→CC-0211: GH-0044 plu-ts and GH-0043 pebble both pinned at
  `9f1ee2edb7d8`; 229 attributed files each in `manifest/contract-files.jsonl`;
  sha256 **set equality** verified True; CC-0215's own recorded source sha
  (`8a7e46f4…` vesting.ts) matches disk and manifest. Marlowe
  CC-0168/0173/0177/0178/0179/0180→CC-0169: shared 227-file attributed set
  (GH-0065), CC-0169's ZCB yaml sha matches manifest and disk — see F-4 for
  the wording caveat; the exclusion basis (fixture absent from the attributed
  set) is verified true.
- **Off-chain exclusions:** CC-0002 — `grep -c "@Compile"` on the Scalus source
  → 0; the quoted sentence "implemented with **zero on-chain execution** …
  requires no smart contract" found verbatim in the source header comment and
  the sibling README. Honest.
- **License exclusions (copyleft):** CC-0044 (minswap-dex-v2 LICENSE.md =
  "GNU GENERAL PUBLIC LICENSE Version 3"), CC-0045 (minswap-stableswap, same),
  CC-0059 (Charli3 = "GNU AFFERO GENERAL PUBLIC LICENSE Version 3"), CC-0081
  (cardano-ctf = GPL v3), CC-0118 (Smart-Contracts-for-AI = GPL v3), CC-0128
  (muesliswap pool = GPL v3) — all license texts read; plan §4/A8 "no GPL/AGPL
  without recorded user decision" honestly applied; each row names its would-be
  wave, i.e. not convenience-dropped.
- **License deferrals:** CC-0043 (sundae-contracts licenses dir empty —
  verified `total 0`), CC-0061 (licenses dir empty + snapshot root has no
  LICENSE + aiken.toml declares Apache-2.0 — all verified; see F-1), CC-0161
  (no LICENSE/COPYING in snapshot per `find`; licenses dir empty; cabal
  declares BSD-3-Clause) — conservative, promotion path recorded.
- **Capability/completeness deferrals:** CC-0100 (bitwise.py verified to use
  `bytes_big_from_unsigned_int` + bitwise AND/XOR; no bitwise surface form in
  dossiers 06–10 grep, none in the five locked fixtures; STATE.md:34's
  "bitwise" is the reference evaluator's builtin table, not language surface —
  deferral honest, recorded as T-26 near-miss); CC-0125 (`Head.hs` line 38 =
  `import Hydra.Contract.KZGTrustedSetup qualified as KZG`, line 586 =
  "Verify a fanout transaction using a KZG membership proof" — exact
  line-number match to the reason); CC-0155 (`app/Main.hs:13-15` =
  `myScript = plam $ \_ctx -> … pure perror` placeholder — verified);
  CC-0238 (`Glow/Contract.hs:56-70` transition over
  `variableMap/functionMap/datatypeMap` in `GlowDatum` — generic-interpreter
  claim verified); CC-0036 (`token-transfer/` snapshot contains only
  `offchain`, `onchain`, `README.md` — no `fullstack/scalus`, verified);
  CC-0181 (no structured-product fixture among the 227 attributed Marlowe
  files — verified); CC-0240 (manifest `contract-source-map.jsonl` row:
  `source_repositories: []`, `source_status: "web-source-lead"`, primary_url
  arXiv:2108.02672 — matches the reason exactly).

### 5. Smoke honesty (CU-041) — PASS

- `coverage.jsonl` (single row): `state: mechanical-gate-passed`,
  `review: queued`, `parse_state: parse-rejected-route-prelock`,
  `parse_exit: 1`, `gate_verdict: OK`, `baseline_pin: 2c2700dcc…`, note "T-08
  smoke draft row; accepted states land only after senior review" — every
  state honestly named; `parse_exit: 1` == `campaign.lock.json
  route_baseline_observation.per_language_parse_exit.cabol`.
- `SOURCE.md` claims verified: corpus source re-hashed
  `shasum -a 256 …/vesting/onchain/aiken/validators/vesting.ak` →
  `88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef` = the
  sha recorded in SOURCE.md, the artifact header, and catalogue row CC-0041;
  `manifest/contract-source-map.jsonl` line 41 = CC-0041/GH-0018/path hint
  `vesting/onchain/aiken` (verified); `pins.lock.json` GH-0018 `commit_sha
  cbc86fc5…` + snapshot_path (verified).
- Artifact `.cabol` read: 12-token header block consecutive lines 1–12 with
  `reviewer: queued`; LINKAGE tagged positional forms match the locked fixture
  byte-shape; policy maps faithfully to the Aiken source
  (`expect Some(datum)` → `IF VESTING-DATUM IS NOT OMITTED … ELSE REJECT
  BECAUSE "SPENDING DATUM IS REQUIRED"`; owner clawback `or`-branch →
  `CONTAINS OWNER-PKH` accept; beneficiary+`valid_after` → `VALIDATE SIGNATURE
  OF BENEFICIARY …` + `VALIDATE TIME-RANGE … IS AT OR AFTER LOCK-UNTIL …`).
  Cited precedents exist: fixture line 54 = `REJECT BECAUSE "SPENDING DATUM IS
  REQUIRED"`; `FC03-multisig-threshold/cabol/ref.cabol:54` = `IF TX-SIGNATORY
  CONTAINS SIGNATORY(WS-IDX)`. Full per-artifact fidelity/surface review is the
  queued senior review, not this exit review.
- `LIMITATIONS.md` present and non-trivial (test-harness non-translation,
  CONTAINS-vs-VALIDATE mixed idiom flagged with grammar §6 citation, REJECT
  literal addition disclosed, layout risks flagged). `VERIFICATION.md` records
  command, binary path, `parse exit: 1`, and the located diagnostic `34:36
  … Error: Unknown keyword '0'`.
- **Independent reproduction** (installed binary, no dune/build):
  `_build/install/default/bin/cabol parse <artifact>` → exit 1 with diagnostic
  byte-identical to VERIFICATION.md (`34:36`, `Unknown keyword '0'`);
  `cabol parse <locked fixture>` → exit 1 at `10:36`, same diagnostic class —
  matching the lock's route baseline and `sections/cabol.md`.
- **Artifact sha256 recorded for the controller's A11 integration** (not
  previously recorded anywhere — verified: `grep -rn 4d70be0c corpus-idiomatic/
  examples/corpus-idiomatic/ lode/language-family/corpus-translation-2026-09-17/`
  → no match outside this dossier):
  `4d70be0c5e939bc15ca928361ed220ce75ad6208f3b4a124115f09cda140d218
  examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol`

### 6. Templates — PASS

- `WORK-ORDER-TEMPLATE.md`: all plan L-3 slots present — unit id (§1), source
  excerpt with provenance (§2), locked fixture (§3), style-guide extract (§4),
  dossier extract (§5), output path (§6), header template (§7), non-goals (§8,
  plan §3 + I-1/I-2/I-5/A2/A3/A7/A9). §7 contains **exactly** the 12 header
  tokens in the required order (lines 101–112): unit-id, corpus-row,
  source-repo, source-commit, source-path, source-sha256, license, purpose,
  base-commit, date, lane, reviewer — and the queued law at lines 122–123:
  "The lane always writes the literal `reviewer: queued`."
- `REVIEW-RUBRIC.md`: six classes verbatim-structured from plan §9 — fidelity
  (blocking), surface legality (blocking), idiomaticity (quality), honesty
  (blocking, REJECT outright), license/provenance (blocking), parse evidence
  (blocking) → five blocking + one quality; verdicts `ACCEPT | REVISE |
  REJECT` (§2); bias control (§3: reviewer never sees the self-report before
  the verdict; self-report checked in step 6 by the controller; reviewer ≠
  author); ≤ 2 revise rounds then `REJECT` + escalation to the user (§4); L-6
  verbatim-recording of REJECT reasons; A6 pending-route discipline (§5).

### 7. Style guides — PASS

- `sections/` contains all five languages (adabasic.md, cabol.md, cardalog.md,
  karda.md, pascard.md); `STYLE-GUIDE.md` (1596 lines) contains each of the
  five section files **verbatim** (Python substring test: True ×5).
- Citation audit (all sections read in full): every DO/DON'T sampled resolves
  to the locked fixture, the FC00–FC07 examples under
  `examples/family/contracts/FC00-always-accept … FC07-gift-simple` (all eight
  dirs present), the Phase 8 authority, or is explicitly labelled
  dossier/pre-lock/gap. Verified verbatim against sources: CABOL (LOCK:10-22,
  45-51; FC01:1-12,35,41; FC03:52-53,63-67; FC04:5; FC05:68-72; FC06:45-48,56;
  FC07:33-37), PasCard (fixture:1-8,17-18; FC00:1-5; FC01 claim:8-10; FC03:3-6;
  FC04:3,5-6; FC05 vault:13,15-26; FC06:14,18,23), Karda (fixture:1-16 full;
  FC03 port.karda:28-32; FC06 refund.karda:8-13), CardaLog (fixture:1-20 full;
  FC03 port.clog:8-10,13; FC05 dispatch.clog:1-3,17-23; FC06 refund.clog:2-4,12),
  AdaBasic (fixture:1-15 full; FC00 port.abas:2; FC01 claim.abas:7-15; FC05
  claim.abas:8-14; FC05 port.abas:15-26). Authority quotes grep-verified in
  the HTML ("Capitalization alone never creates a type" @959 vs cited 956–958;
  "No entry is selected from the spelling" @442 vs cited 441–443;
  "plan-shaped route and percent comments" @1042 vs cited 1040–1041; "does not
  treat percent as a comment" @1209 vs cited 1208; "never hashes a label to
  invent an identity" @183; "remain open decisions outside the locked FC01"
  @192 + §"Open decisions outside the locked fixtures" @1279; "locked AdaBasic
  fixture is the normative spelling" @715) — all within HTML line-wrap
  tolerance of ±2 lines.
- No invented syntax presented as sanctioned: each section carries an explicit
  "never write" register (CBL-25, PAS-15, KRD-13/15, CLG-15, ABA-19/20) that
  separates locked surface, pre-lock route forms, and dossier design drafts,
  and routes unexpressible behavior to `LIMITATIONS.md` gaps.

### 8. Pilot selection — PASS

`waves/W0-pilot-selection.md`: exactly 10 units; each unit_id found in
`units.jsonl` and mapped 1:1 to a `selected` catalogue row (CC-0005, 0017,
0019, 0029, 0032, 0041, 0084, 0112, 0148, 0201 = the claimed row numbers
5,17,19,29,32,41,84,112,148,201); all `complete-source`; all with non-empty
`source_sha256`; per-unit wave tags match the doc (W0-candidate ×6: CU-029,
CU-041, CU-148, CU-017, CU-084, CU-201; CU-112 W1, CU-032 W1, CU-005 W2,
CU-019 W3). All five T-09 ladder rungs covered with named primaries
(signer-time: CU-041 + CU-029/112/148; stateful: CU-017 + CU-005; minting:
CU-084 + CU-201; multi-validator: CU-019; native-script-era: CU-032) and a
per-unit rationale column, a smoke-unit rationale section, selection-property
counts, and deliberate exclusions. License histogram claim verified exactly:
MIT 77 / Apache-2.0 55 / BSD-3-Clause 2 / CC0-1.0 1 = 135. "Only
native-script-era row in the inventory" verified: CU-032 is the sole unit
whose ledger JSON mentions "native".

### 9. Route baseline reproduction (supporting F-2) — cabol/pascard/adabasic PASS as recorded; karda/cardalog PASS only via `check`

Installed binaries (`_build/install/default/bin/`, no build run):
- `cabol parse <locked fixture>` → exit 1, `10:36 Unknown keyword '0'`
  (matches HARNESS.md line 42–43 and cabol.md).
- `pascard parse <fixture>` → exit 1, `2:5 [PASC-E2001]` (matches HARNESS.md
  line 44 and pascard.md parse-gate note).
- `adabasic parse <fixture>` → exit 1, `2:1 [ABAS-E2101] TARGET requires a
  dotted target name` (located; consistent with the baseline claim).
- `karda parse <fixture>` → exit 1, `unknown command "parse"` (usage error —
  F-2). `karda check <fixture>` → exit 1, located syntax diagnostic.
- `cardalog parse <fixture>` → exit 1, `unknown command "parse"` (usage error —
  F-2). `cardalog check <fixture>` → exit 1, `CLOG-LC2-E-PARSE … 1:33 invalid
  character '['`.

### 10. Interlocks — PASS

- `git diff --name-only 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD` → 28
  paths; filter against the allowed roots (`corpus-idiomatic/`,
  `examples/corpus-idiomatic/`,
  `lode/language-family/corpus-translation-2026-09-17/`,
  `lode/language-family/CARDINO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.goal|.plan`)
  → **NO VIOLATIONS**. The `.goal`/`.plan` entries were **added** (new files,
  575 insertions, 0 deletions, in `73e1f5603`; `git cat-file -e` confirms the
  plan is absent at base) — first branch commit of the authorities, allowed.
- Commits since base: exactly `73e1f5603` (T-01..T-05 freeze) and `29af6b77b`
  (T-06..T-10), both campaign-scoped.
- `git status --porcelain` → ` M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`
  (leading space = worktree-modified, index clean → **not staged**); nothing at
  all is staged. `git log --name-only 2c2700dcc..HEAD | grep migration-ledger`
  → **not in any commit since base**. I-2 holds. (Also ` M CLAUDE.md`,
  `?? .zcode/` — see F-5.)
- This reviewer wrote only inside the dossier directory; no ledger, src/,
  test/, Makefile, examples/ (except CU-041 reads), FAMILY-CONTRACT-COVERAGE.md,
  LANGUAGE-READINESS.md, migration dossier, or migration-ledger.json touched;
  no corpus code executed; no `dune build`/`make` run.

---

## What I did NOT check

- No `dune build`/`make` (instructed). Parse reproductions used the installed
  binaries dated Sep 13–14; for karda/cardalog I confirmed the binaries match
  HEAD sources behaviorally (usage/dispatch identical; `src/` unchanged since
  2026-09-13 and untouched by campaign commits), but I did not rebuild from
  HEAD, so a source/binary divergence newer than Sep 13 cannot be fully
  excluded by me. Per instruction this is recorded rather than resolved by
  building.
- The per-artifact senior review of the CU-041 `.cabol` (fidelity/surface/
  idiomaticity verdict) — it is `review: queued` and belongs to a separate
  reviewer dispatch; I verified smoke **honesty** (states, hashes, reproduced
  diagnostic, precedent citations), not final acceptance.
- Plan §4.1 corpus-scale counts (240 rows ✓ verified via catalogue; "15,447
  selected files, 149 pinned repositories") were not recounted against
  `bundle-state.json`/`contract-files.jsonl`.
- `CARDINO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.goal` content (added at
  73e1f5603; not among the numbered checks).
- Wave-tag correctness (W1..W6 category-ladder assignment) for the 125
  non-pilot units, beyond the pilot rows and the dispositions spot-checked.
- Dossier capability lists (06–10) beyond the bitwise grep relevant to CC-0100;
  the CABOL grammar/spec docs beyond the forms cited in checked rules.
- The remaining 101 non-selected rows' reasons beyond the 21 deferred/excluded
  rows deep-verified (the other 84 were checked structurally: valid
  disposition + non-empty reason; their reason classes mirror verified ones —
  e.g. the other `deferred-source-not-in-corpus`, `deferred-missing-corpus-source`,
  `deferred-license-*` rows — but were not individually re-evidenced).
- The "full transcripts in the session log" referenced by HARNESS.md — session
  logs are not repo artifacts and were not available to me (part of F-2's
  correction).
- The 240-row catalogue's upstream derivation from `manifest/contracts.jsonl`
  row-by-row (titles/categories sampled only via the rows checked).

## Corrections list for REVISE (exact)

1. **F-1:** re-disposition CC-0133 to a `deferred-license-*` state in
   `catalogue-map.jsonl` + `staging/rows-shard-5.jsonl` and drop CU-133 from
   `units.jsonl` — **or** record an explicit §4 adjudication standard for
   snapshot-only metadata license declarations and re-adjudicate CC-0061,
   CC-0062, CC-0161..CC-0167 under it, keeping shard files and `units.jsonl`
   consistent (135 vs 134+ units as applicable).
2. **F-2:** correct `HARNESS.md` lines 24–25 and 54–59 (real commands
   `karda check` / `cardalog check`, with the reproduced located diagnostics or
   the actual Stage 0 transcripts), correct `sections/karda.md` "Verification
   note" and `sections/cardalog.md` stratum note accordingly, and fix/remove
   the "digests in campaign.lock.json" cross-reference.
3. **F-3:** amend `campaign.lock.json` `stage0_tasks_done/open` for T-06..T-10
   at exit and record the T-11 outcome; while amending, name the actual
   per-language baseline command in `route_baseline_observation`.
4. **F-4:** tighten the Marlowe exclusion wording to "among the row's 227
   corpus-attributed files" (T-25 disposition records at minimum).
5. **F-5:** create `review-log.jsonl` (with this verdict, per L-6/§11) and
   `STATUS.md` at the stage transition.

After corrections 1–3 (4–5 recommended in the same pass), Stage 0 can exit on
a re-check of the amended ledgers; no re-review of the style guides,
templates, pilot, or smoke artifact is required — those passed as recorded.
