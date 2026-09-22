# Stage 0 EXIT round-3 RE-CHECK — corpus-idiomatic campaign (T-11)

## VERDICT: ACCEPT

All five round-2 corrections (R2-F1 … R2-F5) are verifiably applied in the
tree; every count re-computed from the ledgers is exact; no new dishonesty was
found in any touched file; the scope and protection invariants hold. Per the
round-2 verdict law, **Stage 0 may EXIT and the pilot-dispatch gate opens**
(plan T-18 go/no-go with the user).

**Reviewer identity:** model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`),
fresh context, reasoning xhigh; date 2026-09-22. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Focused round-3 re-check per the
round-2 statement that after R2-F1..F4 "the exit is a re-check of four files,
not a re-review" (`…/reviews/stage0-exit-r2-review-qwen38-2026-09-22/REVIEW.md:15-16,672-677`).
Reviewer is not the author of any reviewed artifact. Provider per the
2026-09-22 review-provider substitution recorded in the workspace instructions.

**Reviewed HEAD:** `6e405f1edcb362632b6300512f4f83e76684f095`
(`integration/corpus-idiomatic-translation-20260917`), the round-2
integration commit ("integrate Qwen review round 2 (smoke ACCEPT
accepted-pending-route; exit-review corrections R2-F1..F5)"). HEAD did **not**
move during this session (`git rev-parse HEAD` identical at start and end).

**Dossier:** `lode/language-family/corpus-translation-2026-09-17/reviews/stage0-exit-r3-recheck-qwen38-2026-09-22/`
(this file + `SHA256SUMS`). Prior dossiers used as context: round-2
`…/stage0-exit-r2-review-qwen38-2026-09-22/REVIEW.md` (read in full, 678
lines) and round-1 `…/stage0-exit-review-qwen38-2026-09-22/REVIEW.md` (not
re-read in full this session; its findings are quoted completely inside the
round-2 dossier, which is what the corrections are defined against).

**Writes:** only the two files in this dossier directory. No campaign ledger,
`src/`, `test/`, `Makefile`, `examples/`, migration dossier or
`migration-ledger.json` touched; no corpus code executed; no `dune build` /
`make` run; git used read-only.

---

## Per-correction verification

### R2-F1 — APPLIED (sections route karda/cardalog through `check`; STYLE-GUIDE reassembled)

- `sections/karda.md:239-252` ("## Verification note") now reads: `Syntax
  route (HARNESS.md): ``dune exec karda -- check <file>``` and records the
  real reproduction: ``dune exec karda -- check
  test/family/locked_fc01/family_vesting_claim.karda`` "exited 1 with ``karda
  syntax line 1, column 1-line 1, column 1: unexpected character``,
  2026-09-22, HARNESS.md §Baseline route evidence". The cited heading exists:
  `HARNESS.md:64` `## Baseline route evidence (2026-09-22, base commit)`.
  Correction record present (`karda.md:250-252`: "Correction record: Qwen
  round-2 review R2-F1, 2026-09-22 — this note originally recorded the
  nonexistent `parse` route"), plus the honest negative note "`parse` is not a
  karda subcommand (exits 1 with `unknown command "parse"` usage error, not a
  diagnostic)" (`karda.md:246-248`).
- `sections/cardalog.md:23-31` now reads: "Today's `dune exec cardalog --
  check <file>` route still speaks the pre-lock surface and rejects the locked
  fixture (HARNESS.md baseline 2026-09-22: exit 1 with `CLOG-LC2-E-PARSE:
  <path>:1:33-1:33: invalid character '['`)" — the real diagnostic recorded as
  the round-2 correction text itself prescribed (with the `<path>` placeholder),
  the same negative `parse` note, and the correction record
  ("Correction record: Qwen round-2 review R2-F1, 2026-09-22 — this item
  originally recorded the nonexistent `parse` route", `cardalog.md:30-31`).
  The "HARNESS.md baseline 2026-09-22" reference lands on the renamed section
  (its full title carries the date); it is not a dangling heading reference.
- **No `-- parse` claim anywhere in either section.** `grep -rn -- "-- parse"
  …/sections/` → hits only in `pascard.md:377`, `adabasic.md:29,304`,
  `cabol.md:25,283,285` — all correct languages. The only `parse` strings in
  karda.md/cardalog.md are the negative notes and correction records
  (`karda.md:246,247,251`; `cardalog.md:26,27,31`).
- **No dangling `Baseline parse evidence` reference in any live document.**
  `grep -rn "Baseline parse evidence"` over `lode/language-family/corpus-translation-2026-09-17/`,
  `corpus-idiomatic/`, `examples/corpus-idiomatic/` → hits only inside the two
  historical review dossiers (round-1 `REVIEW.md:95`; round-2
  `REVIEW.md:65,69,559,652`) where they quote the old defective state — which
  is proper historical record, not a live cross-reference.
- **STYLE-GUIDE.md reassembled** (1614 lines): Python substring test → all
  five `sections/{cabol,pascard,adabasic,karda,cardalog}.md` are verbatim
  substrings (True ×5). Corrected-text probes present: `dune exec karda --
  check <file>`, the karda fixture command split across lines, the karda
  diagnostic string, `HARNESS.md §Baseline route evidence`, the round-2
  correction-record line, `dune exec cardalog -- check <file>`, and
  `CLOG-LC2-E-PARSE: <path>:1:33-1:33: invalid character '['` (True ×7).
  Negative probes `karda -- parse`, `cardalog -- parse`, `Baseline parse
  evidence` → all False. The `-- parse` occurrences that remain in
  STYLE-GUIDE.md (`:35,310` adabasic; `:353,611,613` cabol; `:1605` pascard)
  are the correct languages.
- **Independent reproduction (supporting, this session, no build):** the
  installed binaries were run against the pinned locked fixtures (fixture
  digests hashed first: karda `ad279f33bf5d…b6153`, clog
  `a806be07e029…2ff5` = the pins recorded at `karda.md:5` / `cardalog.md:7`):
  - `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
    → **exit 1**, stderr `karda syntax line 1, column 1-line 1, column 1:
    unexpected character` — byte-identical to the string now recorded in
    `sections/karda.md:245`.
  - `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
    → **exit 1**, stderr `cardalog check: CLOG-LC2-E-PARSE:
    test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid
    character '['` — identical to the recorded string modulo the `<path>`
    placeholder the round-2 correction text itself specified.
  - Binary/source provenance as in round 2: `git log -1 -- src/karda/` →
    `2a52e488c` 2026-09-13; `-- src/cardalog/` → `c2303a46e` 2026-09-13, both
    before base; `git diff --name-only 2c2700dcc..HEAD -- src/ test/ Makefile`
    → empty. So the recorded diagnostics are real as recorded.

### R2-F2 — APPLIED (CC-0133 `unit_id` null; sweep clean; 134↔134 set equality)

Programmatic sweep (Python `json` over the real files, this session):

- `catalogue-map.jsonl`: 240 rows / 240 unique `contract_id`s. Row CC-0133:
  `"disposition": "deferred-license-unrecorded-pending-user"` and
  **`"unit_id": null`** (`unit_id is None` → True).
- **Non-selected rows with non-null `unit_id`: `[]`** — none in all 240 rows.
- Selected rows: **134**, none with null `unit_id`. `units.jsonl`: **134**
  lines / 134 unique `unit_id`s. Selected↔units set equality: **True**
  (in-selected-not-in-units `[]`, in-units-not-in-selected `[]`).
- `CU-133` appears nowhere in `units.jsonl` ids (False).

### R2-F3 — APPLIED (STATUS.md counts exact; no exit claim; honest round-2 state)

- `STATUS.md:11-13`: "**134 selected** (CC-0133 re-dispositioned
  `deferred-license-unrecorded-pending-user` in Qwen round 1; catalogue unit_id
  nulled in round 2) / **86 deferred** / 20 excluded" — my independent recount
  from `catalogue-map.jsonl`: `selected=134, deferred=86, excluded=20,
  total=240`. Exact match.
- **No Stage 0 exit claim.** `STATUS.md:18-19`: "round-3 micro-recheck
  pending; on ACCEPT, T-11 exits." `:35`: "Round-3 Qwen micro-recheck of the
  four corrected files → T-11 exit recording" is still in the Queued section.
  `:36` keeps the user go/no-go (T-18) ahead of wave dispatch.
- Round-2 state described honestly: `:14-19` names round 1 REVISE (F-1/F-2,
  fixed) and round 2 REVISE with R2-F1..F4 characterized exactly as the
  round-2 dossier states, then "all corrections applied" — which this
  re-check confirms for R2-F1..F5. `:20-25` (smoke round 2 ACCEPT,
  `a6_confirmed true`, coverage `accepted-pending-route`, wave-gate
  re-verification) matches `review-log.jsonl` row 4 and `coverage.jsonl`
  (verified below). `:29` "review-log.jsonl: 4 rows" — parsed: exactly 4 rows.
  `:30-31` names four dossiers — all four directories exist under `reviews/`.

### R2-F4 — APPLIED (W0-pilot-selection counts + histogram + pilot ids)

- `waves/W0-pilot-selection.md:5-9`: "(134 selected units; … all permissive
  licenses: MIT 77 / **Apache-2.0 54** / BSD-3-Clause 2 / CC0-1.0 1; counts
  updated 2026-09-22 after the Qwen round-1 re-disposition of CC-0133 moved
  the inventory from 135 to 134 units — the ten picks below are unaffected)" —
  the update note is present. `:34`: "the entire **134-unit** inventory".
- **Recomputed license histogram from `units.jsonl`** (this session):
  `{'MIT': 77, 'Apache-2.0': 54, 'CC0-1.0': 1, 'BSD-3-Clause': 2}`, sum 134 —
  exactly the required MIT 77 / Apache-2.0 54 / BSD-3-Clause 2 / CC0-1.0 1.
- **All ten pilot unit_ids exist in `units.jsonl`** (missing list `[]`):
  CU-029-cardano-foundation-template-simple-trans,
  CU-041-cardano-foundation-template-vesting-aike, CU-112-opshin-example-vesting,
  CU-148-plutus-apps-use-case-pubkey, CU-017-cardano-foundation-template-escrow-aiken,
  CU-005-cardano-foundation-template-auction-aike, CU-084-transaction-level-minting,
  CU-201-nft-mint, CU-019-cardano-foundation-template-factory-aike,
  CU-032-cardano-foundation-template-simple-walle.

### R2-F5 — APPLIED (HARNESS.md diagnostic-form sentence softened)

`HARNESS.md:39-43` now reads: "Each CLI exits nonzero on syntax errors with a
located diagnostic on stderr; the exact form varies — cabol/pascard/adabasic
point at `line:col`, karda emits a `line 1, column 1-line 1, column 1` range
without a file path, and cardalog prefixes the path with a `:1:33-1:33` range.
A scripted gate should match per-language, not one `file:line:col` regex."
The uniform `file:line:col` claim is gone; the per-language variation matches
my reproductions (karda: no path, range form; cardalog: path + range). The
round-1 correction records (`HARNESS.md:32-37`) and the renamed evidence
section (`:64-79`) remain intact.

### Item 6 — PASS (scope + protected ledger)

- `git diff HEAD~1..HEAD --name-only` → **15 paths**; mechanical
  prefix/exact filter (allowed prefixes `corpus-idiomatic/`,
  `examples/corpus-idiomatic/`,
  `lode/language-family/corpus-translation-2026-09-17/`) → **VIOLATIONS: []**.
  The 15: STATUS.md, catalogue-map.jsonl, coverage.jsonl, review-log.jsonl;
  the CU-041 `.cabol` + `LIMITATIONS.md`; HARNESS.md, STYLE-GUIDE.md,
  sections/karda.md, sections/cardalog.md, waves/W0-pilot-selection.md; and
  the 4 files of the two round-2 review dossiers.
- `git diff --name-only 2c2700dcc..HEAD -- src/ test/ Makefile` → **empty**.
- Protected migration ledger: `git status --porcelain` → ` M
  lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`
  (worktree-modified) + `?? .zcode/`; `git diff --cached --name-only` →
  **empty** (nothing staged, so the ledger modification is unstaged as
  required); `git log --name-only 2c2700dcc..HEAD | grep -i
  "migration-ledger\|locked-surface-migration"` → **no hits** (grep exit 1) —
  in no commit since base. I did not touch it.

### Carried observation (non-blocking) — smoke-cu041-r2 ACCEPT: coverage row and header reviewer line are consistent

- Round-2 dossier `…/smoke-cu041-r2-review-qwen38-2026-09-22/REVIEW.md`:
  `:3` "**VERDICT: ACCEPT** — as `accepted-pending-route` … **a6_confirmed:
  true**"; `:9` artifact reviewed at sha256
  `c213b0471bdd14c0a60feca96ffef5a1d4462ecdc51b14364f2ae6fa3116a6a0`; `:66`
  `* reviewer: queued` placeholder "the controller fills it per A11/A12 after
  recording this verdict"; `:111,:181-183` the fill + coverage transition are
  the sanctioned post-ACCEPT controller actions.
- `review-log.jsonl` row 4 (`smoke-cu041-r2-qwen38-2026-09-22`): verdict
  ACCEPT, `a6_confirmed: true`, target names the reviewed sha `c213b047…`,
  `post_accept_integrations` includes "header reviewer field filled per
  A11/A12 (final artifact sha recorded in coverage)" and the R2-N1
  LIMITATIONS range fix.
- `coverage.jsonl` (1 row): `state: "accepted-pending-route"`,
  `artifact_sha256: 6831cf796f3f6634729c1bd678460e5b5d2f2efe656ec44f8b2e53e91e6f3f19`
  — **equal to my own `shasum -a 256` of the current artifact**; `review:
  "ACCEPT (round 2, a6_confirmed true)"`; `reviewer:
  "qwen3.8-max/smoke-cu041-r2-review-qwen38-2026-09-22"`; `parse_state:
  parse-rejected-route-prelock`, `parse_exit: 1`, `diagnostic_line: "33:36"`,
  `revision: 1`; note records the A6 re-verification at each wave gate and the
  post-ACCEPT reviewer-field fill.
- The `6831cf79…` sha is the reviewed artifact **plus exactly the sanctioned
  fill**: `git show HEAD~1:<artifact> | shasum -a 256` → `c213b047…a6a0` (the
  reviewed sha), and `git diff HEAD~1..HEAD -- <artifact>` is the single line
  `* reviewer: queued` → `* reviewer: qwen3.8-max/smoke-cu041-r2-review-qwen38-2026-09-22
  (ACCEPT, a6 confirmed)`. The header reviewer line matches the coverage row's
  `reviewer` field (plus the verdict annotation, consistent with the ACCEPT +
  a6_confirmed true in the review-log row and dossier).
- The other touched artifact-side file, `LIMITATIONS.md`, carries exactly the
  R2-N1 fix the review-log claims: ranges `77-79`→`76-78` and `80-85`→`79-84`;
  `sed -n '74,86p'` of the current artifact confirms lines 76-78 are IF
  SIGNATORY…CONTAINS / OWNER-PKH / ACCEPT and 79-84 are ELSE / VALIDATE
  SIGNATURE / USING / VALIDATE TIME-RANGE / IS AT OR AFTER / ACCEPT — the
  corrected references are true.

---

## Checks run (all executed in this session, 2026-09-22; HEAD `6e405f1ed`, unmoved)

1. Read round-2 dossier `…/stage0-exit-r2-review-qwen38-2026-09-22/REVIEW.md`
   in full (678 lines) — the corrections list this re-check verifies.
2. `git rev-parse HEAD`, `git branch --show-current`, `git status --porcelain`,
   `git log --oneline 2c2700dcc..HEAD` (6 commits), `git diff HEAD~1..HEAD
   --name-only` (15 paths) + Python allowlist filter → VIOLATIONS: [].
3. Read in full: `sections/karda.md` (252 lines), `sections/cardalog.md` (349
   lines), `HARNESS.md` (79 lines), `STATUS.md` (43 lines),
   `waves/W0-pilot-selection.md` (93 lines).
4. Grep sweeps: `-- parse` over `sections/` and `STYLE-GUIDE.md`; `parse`
   inside karda.md/cardalog.md; `Baseline parse evidence` over the campaign
   tree; `karda -- parse|cardalog -- parse` over STYLE-GUIDE.md (results
   quoted per-correction above).
5. Python substring/probe battery: five sections verbatim in STYLE-GUIDE.md
   (True ×5), 7 corrected-text probes (True ×7), 3 negative probes (False ×3).
6. Python JSON sweep of `catalogue-map.jsonl` (240 rows, disposition
   histogram, CC-0133 row, non-selected-non-null-unit_id sweep, selected↔units
   set equality), `units.jsonl` (134 rows, license histogram, pilot-id
   membership, CU-133 absence), `review-log.jsonl` (4 rows; rows 3-4 printed
   in full), `coverage.jsonl` (row printed in full).
7. `shasum -a 256` of the CU-041 artifact (= `6831cf79…f19` = coverage row);
   `git show HEAD~1:<artifact> | shasum -a 256` (= `c213b047…a6a0`);
   `git diff HEAD~1..HEAD -- <artifact>` (one-line reviewer fill);
   `git diff HEAD~1..HEAD -- …/LIMITATIONS.md` (two R2-N1 ranges);
   `sed -n '74,86p'` of the artifact (range contents).
8. Protection/scope: `git diff --cached --name-only` (empty); `git log
   --name-only 2c2700dcc..HEAD | grep -i migration-ledger|locked-surface-migration`
   (no hits); `git diff --name-only` and `git diff --cached --name-only` on
   the ledger path (worktree-modified / index-clean); `git diff --name-only
   2c2700dcc..HEAD -- src/ test/ Makefile` (empty); `git log -1 -- src/karda/`
   → `2a52e488c` 2026-09-13; `-- src/cardalog/` → `c2303a46e` 2026-09-13.
9. Supporting reproduction (not an ask-named check; labeled as supporting):
   `shasum -a 256` of the karda/clog locked fixtures (= pins `ad279f33…`,
   `a806be07…`), then `_build/install/default/bin/karda check <fixture>` →
   exit 1 `karda syntax line 1, column 1-line 1, column 1: unexpected
   character`; `_build/install/default/bin/cardalog check <fixture>` → exit 1
   `cardalog check: CLOG-LC2-E-PARSE: …clog:1:33-1:33: invalid character '['`.
   Installed pre-existing binaries (symlinks dated Sep 13), no build, no make,
   no dune exec; corpus code never executed.
10. `grep -n` over `…/smoke-cu041-r2-review-qwen38-2026-09-22/REVIEW.md` for
    VERDICT / shas / A11-A12 / reviewer-field / a6_confirmed lines (184-line
    file; relevant lines quoted above).
11. Dossier: `mkdir -p` this directory; wrote `REVIEW.md`; `SHA256SUMS` via
    `shasum -a 256` over every file inspected (repo-relative paths; resolved
    targets for the two CLI binaries executed).

## What I did NOT check

- Round-1 dossier not re-read in full (its correction list is quoted inside
  the round-2 dossier I read; the ask scoped this round to the round-2
  corrections).
- No re-review of anything round 1/2 passed: the 11 lock digests beyond the
  two karda/clog fixtures, the 240-row inventory evidence beyond the sweeps
  named here, templates, the pilot picks' ladder rationale, CU-041 fidelity /
  surface legality (the r2 reviewer's ACCEPT), plan/goal authorities.
- R2-F6 (shard JSON style), R2-F7 (label taxonomy, queued to T-25), R2-F8
  (stage0 review-log digest field): round 2 demanded no correction; I verified
  only that `STATUS.md:40-41` honestly carries the T-25 taxonomy item.
- The literal string `dune exec karda -- check <file>` was not resolved under
  dune (no build permitted); I reproduced via the installed binaries, whose
  base==HEAD provenance rests on the unchanged-source argument (check 8), as
  in round 2. A source/binary divergence introduced without a commit cannot be
  excluded by me.
- `git log` for the two `check`-route spellings in WORK-ORDER-TEMPLATE.md /
  REVIEW-RUBRIC.md — untouched by this commit (not in the 15 paths) and round
  2 verified them clean.

## Conclusion

R2-F1, R2-F2, R2-F3, R2-F4, R2-F5: all applied, exact, and corroborated by
independent recounts and reproductions this session. Counts: 240 = 134 + 86 +
20; units 134; MIT 77 / Apache-2.0 54 / BSD-3-Clause 2 / CC0-1.0 1; ten pilot
ids all present. No stale `-- parse` claim for karda/cardalog survives in any
live document; STYLE-GUIDE.md reassembles all five sections verbatim. Scope
and protection invariants hold; the carried smoke-cu041-r2 ACCEPT state
(coverage row, header reviewer line, `6831cf79…` final sha) is internally
consistent and matches the reviewer's dossier and the sanctioned A11/A12
post-ACCEPT fill. No new dishonesty found.

**ACCEPT — Stage 0 (T-11) may exit; the pilot-dispatch gate opens for the
user's T-18 go/no-go.**
