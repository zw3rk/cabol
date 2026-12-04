# Stage 0 EXIT RE-REVIEW (round 2) — corpus-idiomatic campaign (T-11)

## VERDICT: REVISE

Round 1's two blocking findings are fixed **in substance and in the files the
round-1 corrections named for them, with two exceptions**: round-1 correction
#2's second half (`sections/karda.md`, `sections/cardalog.md`) was not applied
and the stale text still propagates verbatim into `STYLE-GUIDE.md` (R2-F1), and
the F-1 re-disposition left a dangling `unit_id` on the now-deferred catalogue
row (R2-F2). Two derived documents still carry the pre-fix counts (R2-F3,
R2-F4). All four are small, exact, mechanical corrections; none is fabricated
evidence, so REJECT criteria are not met. Everything else I re-checked passes,
including all six items the ask named.

Stage 0 may **not** exit on this round. After R2-F1..R2-F4 are applied the exit
is a re-check of four files, not a re-review.

**Reviewer identity:** model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`),
fresh context, reasoning xhigh; date 2026-09-22. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is not the author of any
reviewed artifact (plan I-6, L-5). Provider per the 2026-09-22 review-provider
substitution recorded in the workspace instructions (Astra unavailable).

**Reviewed HEAD:** `15157a702cc110586b45d42e07a903b1c882e71f`
(`integration/corpus-idiomatic-translation-20260917`). HEAD moved **during**
this review: at session start it was `b53220671`, and a concurrent lane
committed `15157a702` ("apply CU-041 revise round 1 (drop SCRIPT-PURPOSE per
LD-C3), regenerate gate evidence") mid-session. I verified
`git diff --name-only b53220671..15157a702` → only
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` and the four CU-041 files
under `examples/corpus-idiomatic/…`, i.e. **no file this ask's items 1–5 depend
on changed under me**; all findings below are stated against `15157a702` and
hold identically at `b53220671` for those files.

**Dossier:** `lode/language-family/corpus-translation-2026-09-17/reviews/stage0-exit-r2-review-qwen38-2026-09-22/`
(this file + `SHA256SUMS`). Round-1 dossier read for context:
`…/reviews/stage0-exit-review-qwen38-2026-09-22/REVIEW.md` (502 lines, read in
full) and `…/reviews/smoke-cu041-review-qwen38-2026-09-22/REVIEW.md` (331
lines, read in full — needed because ask item 4 is the root cause of *that*
review's F-1).

**Writes:** only the two files in this dossier directory. No campaign ledger,
`src/`, `test/`, `Makefile`, `examples/`, migration dossier or
`migration-ledger.json` touched; no corpus code executed; no `dune build` /
`make` run.

---

## Findings

### R2-F1 (BLOCKING — round-1 F-2 only half applied) — `sections/karda.md` and `sections/cardalog.md` still record a nonexistent `parse` route, and `STYLE-GUIDE.md` still carries that text

Round-1 correction #2 required four edits: `HARNESS.md` (done — see P-2),
`sections/karda.md` "Verification note" (**not done**), `sections/cardalog.md`
stratum note (**not done**), and the `campaign.lock.json` command naming (done —
see P-3).

Evidence (read at HEAD `15157a702`):

- `lode/language-family/corpus-translation-2026-09-17/sections/karda.md:239-247`
  ("## Verification note") still reads: `Parse route (HARNESS.md): ``dune exec
  karda -- parse <file>``. At the campaign base commit the route still speaks
  the pre-lock surface and **rejects the locked fixture** (``dune exec karda --
  parse test/family/locked_fc01/family_vesting_claim.karda`` exited 1,
  2026-09-22, HARNESS.md §Baseline parse evidence).`
  Two defects: (a) the command does not exist — I reproduced it (check §5
  below): exit 1 with `karda: unknown command "parse"` + usage block, a **usage
  error**, so "rejects the locked fixture" is false as recorded; (b) the
  cross-reference `HARNESS.md §Baseline parse evidence` is **dangling** — the
  fix renamed that section to `## Baseline route evidence`
  (`HARNESS.md:61`; `grep -n "^#" HARNESS.md` lists no "Baseline parse
  evidence" heading).
- `…/sections/cardalog.md:23-26` still reads: `Today's `dune exec cardalog --
  parse <file>` route still speaks the pre-lock surface and rejects the locked
  fixture (HARNESS.md baseline 2026-09-22: exit 1 with a located diagnostic).`
  Same defect: reproduced `cardalog parse <fixture>` → exit 1 with `cardalog:
  unknown command "parse"`, i.e. **not** "a located diagnostic".
- Propagation: `STYLE-GUIDE.md` contains all five section files verbatim
  (Python substring test → True ×5, check §7), so the stale text is live at
  `STYLE-GUIDE.md:1210`, `:1212`, `:1214` (karda) and `:643` (cardalog).
  `STYLE-GUIDE.md` is the document `WORK-ORDER-TEMPLATE.md` §4 extracts into
  every lane work order, and `WORK-ORDER-TEMPLATE.md:150` states lanes do not
  run parse commands — so the audience for the stale command is the controller's
  T-13 mechanical gate plus every lane reading its style extract. This is
  exactly the harm round-1 F-2 named ("the T-13 mechanical gate scripted from
  HARNESS.md would run a nonexistent subcommand for every karda/cardalog
  artifact; the resulting usage-error exit 1 could be misclassified as
  `parse-rejected-route-prelock` for artifacts of any quality").
- Full sweep for remaining stale sites (check §6): the only `-- parse`
  references left in campaign docs for karda/cardalog are the four sites above
  (`sections/karda.md:241,243`, `sections/cardalog.md:24`, and their
  `STYLE-GUIDE.md` mirrors). Every other `-- parse` reference is
  cabol/pascard/adabasic, which is correct.

**Exact correction:**
1. `sections/karda.md:241` → ``Parse route (HARNESS.md): ``dune exec karda --
   check <file>``.``; `:243-244` → ``dune exec karda -- check
   test/family/locked_fc01/family_vesting_claim.karda``; `:245` → `HARNESS.md
   §Baseline route evidence`; and record the real diagnostic (reproduced this
   session): `karda syntax line 1, column 1-line 1, column 1: unexpected
   character`, exit 1.
2. `sections/cardalog.md:24` → `` `dune exec cardalog -- check <file>` `` and
   record the real diagnostic: `cardalog check: CLOG-LC2-E-PARSE:
   test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid
   character '['`, exit 1.
3. Re-assemble `STYLE-GUIDE.md` so all five sections remain verbatim substrings
   (the cabol-side fix in `b53220671` shows the intended mechanism: identical
   hunks in `sections/cabol.md` and `STYLE-GUIDE.md`).

### R2-F2 (BLOCKING data consistency — F-1 fix incomplete) — deferred CC-0133 still carries its unit id in `catalogue-map.jsonl`

`corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl:133` now reads
(fields quoted from the row): `"contract_id": "CC-0133"`, `"disposition":
"deferred-license-unrecorded-pending-user"`, `"wave": "none"`, **`"unit_id":
"CU-133-plutus-cardano-samples"`** — while `CU-133-plutus-cardano-samples` was
deleted from `units.jsonl` in the same commit (`git diff 29af6b77b..b53220671 --
…/units.jsonl` shows exactly one deletion, the CC-0133 line), and a repo-wide
grep finds no other reference to `CU-133` outside that row (check §4).

Why this is a defect, not a style preference:

- Programmatic sweep of all 240 catalogue rows (check §2): CC-0133 is the
  **only** non-`selected` row with a non-null `unit_id`. The other six rows
  carrying the same disposition (`CC-0208`, `CC-0213`, `CC-0226`, `CC-0227`,
  `CC-0235`, `CC-0236`) all have `"unit_id": null`, as does the neighbouring
  deferred row `CC-0134`.
- The plan defines the file as either/or: `…/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:205`
  — `catalogue-map.jsonl       # 240 rows → unit id or disposition`.
- It breaks the invariant round 1 verified and recorded (`stage0-exit-review…/REVIEW.md:231-232`:
  "`units.jsonl`: 135 units, 1:1 with the 135 selected rows"). At HEAD the
  selected↔units direction still holds exactly (134 = 134, set equality True),
  but the catalogue now advertises a unit that does not exist — a dangling
  reference any downstream consumer keyed on `catalogue-map.unit_id`
  (coverage cells, wave dispatch, the T-18 pilot gate) could resurrect.

**Exact correction:** in `catalogue-map.jsonl:133` set `"unit_id": null`
(leave every other field, and the shard row, untouched — `staging/rows-shard-5.jsonl`
correctly carries no `unit_id` field at all).

### R2-F3 (minor) — `STATUS.md` deferred count is off by one

`corpus-idiomatic/cardano-2026-08-29/STATUS.md:10-11`: "240/240 rows
classified. After Qwen review round 1, **134 selected** (CC-0133
re-dispositioned `deferred-license-unrecorded-pending-user`) / **85 deferred** /
20 excluded."

Exact recount from `catalogue-map.jsonl` at HEAD (check §2): `selected=134
deferred=86 excluded=20 total=240`. The `85` is the pre-fix deferred count
carried over; the fix moved one row *into* deferred, so it is now 86.
**Correction:** `86 deferred`.

### R2-F4 (minor) — `waves/W0-pilot-selection.md` still states the pre-fix unit count and license histogram

- `…/waves/W0-pilot-selection.md:5-7`: "Selected from
  `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (**135 selected units**;
  all `complete-source`, all with recorded `source_sha256`, all permissive
  licenses: MIT 77 / **Apache-2.0 55** / BSD-3-Clause 2 / CC0-1.0 1)."
- `…/waves/W0-pilot-selection.md:32`: "Only native-script-era row in the entire
  **135-unit inventory**".

Recomputed from `units.jsonl` at HEAD (134 lines, check §2): `MIT 77 /
Apache-2.0 54 / CC0-1.0 1 / BSD-3-Clause 2 = 134` — CC-0133 was an Apache-2.0
row, so both the total and the Apache-2.0 bucket are stale. The **10 pilot picks
themselves are unaffected** (round 1 lists them: CU-005, 017, 019, 029, 032,
041, 084, 112, 148, 201; CU-133 was never a pilot pick), so this is a count
correction, not a re-selection. **Correction:** `134 selected units`, `Apache-2.0
54`, `134-unit inventory` — or re-word to cite `units.jsonl` without a
hardcoded total.

### R2-F5 (observation, pre-existing sentence) — `HARNESS.md:39-40` overstates diagnostic uniformity

`HARNESS.md:39-40`: "Each CLI produces a located `file:line:col` diagnostic on
stderr and exits nonzero on syntax errors." My reproductions (check §5) show
karda emits **no file path** and a *range* form (`karda syntax line 1, column
1-line 1, column 1: unexpected character`), and cardalog emits a range too
(`<path>:1:33-1:33`). The sentence is unchanged context in the fix diff (not
introduced by it) and round 1 did not flag it, but it sits in the same section a
T-13 gate would be scripted from, and a `file:line:col` regex would not match
karda. Recommend: "Each CLI produces a located diagnostic on stderr (cabol /
pascard / adabasic: `file:line:col`; karda: `line L, column C-line L, column C`
with no path; cardalog: `CODE: file:L:C-L:C`) and exits nonzero on syntax
errors."

### R2-F6 (observation, cosmetic) — the rewritten shard row uses the catalogue's JSON style

`staging/rows-shard-5.jsonl:13` (the new CC-0133 line) is written with sorted
keys, `", "` separators and `\u2014` escapes — the `catalogue-map.jsonl` style —
while its 29 sibling shard rows are compact with literal em-dashes. Values
agree: a field-by-field comparison of all 240 shard rows against their catalogue
rows returns **0** differences on shared fields, with `row_number`/`unit_id`
present only in the catalogue as before (check §3). No functional impact; noted
so a future byte-style lint is not surprised.

### R2-F7 (observation) — the new reason cites precedents whose disposition *string* differs

CC-0133's new reason ends "…consistent with CC-0061/0062/0161-0167 precedents".
Those nine rows carry `deferred-license-unrecorded` (no `-pending-user` suffix;
verified per-row, check §2). CC-0133 now carries
`deferred-license-unrecorded-pending-user`, which is the string this ask
mandates, which round-1 correction arm 1 named, and which six pre-existing rows
with the *identical* fact pattern already use (CC-0208/0213/0226/0227/0235/0236:
empty `licenses/` record, no LICENSE at the pin). So the **standard** is applied
consistently and the disposition is compliant; only the literal label differs
from the cited rows. No correction required — recorded so the difference is not
mistaken for an error later.

### R2-F8 (observation) — `review-log.jsonl` stage0 row carries no digest

`plan:208` describes `review-log.jsonl` as "every review verdict, reviewer id,
artifact hash". The smoke row does carry one (`pre-revision artifact sha256
4d70be0c…`, which matches round 1's recorded artifact hash). The stage0 row
carries verdict, reviewer model, dossier, findings and resolution but no digest
of the ledgers it judged. For a stage-level review "artifact hash" is arguably
N/A; recording as-is, no correction demanded.

---

## Per-item verification against the ask

### P-1 — ask item 1 (round-1 F-1: CC-0133) — PASS in substance; see R2-F2 for the one inconsistent field

- Disposition is exactly `deferred-license-unrecorded-pending-user` in
  **both** `corpus-idiomatic/cardano-2026-08-29/staging/rows-shard-5.jsonl:13`
  and `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl:133`.
- Reason cites the review, verbatim: `"license recorded in the corpus is absent
  (empty licenses/ record, no LICENSE at pinned commit); only a cabal
  self-declaration outside the row's corpus-attributed files — re-dispositioned
  per Qwen stage0-exit review round 1 finding F-1, consistent with
  CC-0061/0062/0161-0167 precedents"`. `notes` also gained `"| re-dispositioned
  2026-09-22 per review F-1"`, and `wave` moved `W2` → `none`.
- `CU-133-plutus-cardano-samples` is **absent** from `units.jsonl`
  (programmatic scan: no unit with `CU-133` in `unit_id`, no unit with
  `contract_id == CC-0133`).
- Totals: `units.jsonl` = **134** lines / 134 unique unit ids; catalogue
  `selected` = **134**; 240 rows / 240 unique ids / `row_number` 1..240 in
  order; selected↔units `unit_id` set equality **True** (nothing in selected
  missing from units, nothing in units without a selected row); no selected row
  has a null `unit_id`.
- **All other 239 rows byte-identical to the round-1 state.** I compared every
  row of the current files against the `29af6b77b` blobs (the round-1-reviewed
  state — round 1 recorded the ledgers as clean at that commit, its only
  worktree dirt being ` M CLAUDE.md` and `?? .zcode/`):
  `catalogue-map.jsonl` 239/240 rows byte-identical, only CC-0133 changed
  (fields `disposition`, `notes`, `reason`, `wave`); all eight
  `staging/rows-shard-*.jsonl` 30 rows each, shard 5 = 29 byte-identical +
  CC-0133 changed, shards 1-4/6-8 = **30/30 byte-identical, zero changes**;
  `units.jsonl` 135 → 134 with **only** CC-0133 removed and all 134 survivors
  byte-identical. Nothing added anywhere.
- Six other shard-5 rows spot-verified by name (ask minimum 6): **CC-0121**
  (`deferred-source-gap`), **CC-0125** (`deferred-capability-gap-kzg-layer2`),
  **CC-0130** (`selected`), **CC-0134** (`deferred-license-unverified`),
  **CC-0142** (`selected`), **CC-0150** (`selected`) — for each: shard line
  byte-identical to the round-1 blob = True, disposition old == new = True,
  reason old-shard == new-shard = True, reason old-catalogue == new-catalogue =
  True, and shard reason == catalogue reason = True.
- The new reason's factual claims independently re-verified against the
  read-only corpus (never executed): `licenses/ernius/plutus-cardano-samples/`
  → `total 0` (empty); `find …/repositories/ernius/plutus-cardano-samples/3b5476e45725
  -maxdepth 2 -iname 'LICENSE*' -o -iname 'COPYING*'` → no results;
  `.corpus-provenance.json` → `"license_files": []`, `commit_sha
  3b5476e45725578622889114e1b36d9a6cf56535`; `plutus-cardano-samples.cabal:8-9`
  → `License:             Apache-2.0` / `License-files:       LICENSE`;
  `manifest/contract-files.jsonl` repo `GH-0032` → **24** attributed files,
  `contract_ids` union `{CC-0133}`, and **no `.cabal` among them** — so the
  declaring file is indeed outside the row's corpus-attributed set. The reason
  is true as written.

### P-2 — ask item 2 (round-1 F-2: HARNESS.md) — PASS for HARNESS.md; the style sections are R2-F1

- Route table now routes karda/cardalog through `check`:
  `HARNESS.md:24` `| Karda | `.karda` | `dune exec karda -- check <file>` |`,
  `HARNESS.md:25` `| CardaLog | `.clog` | `dune exec cardalog -- check <file>` |`.
  No `parse` remains in the karda/cardalog table rows.
- Correction record present: `HARNESS.md:32-37` ("`parse` is a subcommand of
  cabol, pascard, and adabasic only. Karda and CardaLog expose `check` …
  `dune exec karda -- parse …` exits 1 with `unknown command "parse"` — a usage
  error, not a located diagnostic. (Correction record: Qwen review round 1,
  stage0-exit dossier finding F-2, 2026-09-22 …)") and `HARNESS.md:73-76`
  (the section-level retraction).
- The round-1-flagged false cross-references are gone: the old sentence
  "full transcripts in the session log, digests in
  `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json`" no longer appears
  anywhere in `HARNESS.md` (read in full, 77 lines), and `campaign.lock.json`
  indeed holds no transcript digests — only `command` / `exit_on_locked_fixture`
  / `diagnostic` per language.
- Section renamed `## Baseline route evidence (2026-09-22, base commit)`
  (`HARNESS.md:61`) and now lists all five real per-language diagnostics
  (`:66-71`).
- **All five recorded diagnostics are real — reproduced this session** with the
  installed binaries (no build; see "What I did NOT check" for the binary/HEAD
  provenance argument). Recorded vs reproduced:

  | Language | HARNESS.md:66-71 records | I reproduced (exit, stderr) | Match |
  |---|---|---|---|
  | cabol `parse` | exit 1, `10:36 Error: Unknown keyword '0'` | exit 1, `…family_vesting_claim.cabol:10:36: … Syntax error` / `Error: Unknown keyword '0'` / `Did you mean 'IF'?` | ✓ |
  | pascard `parse` | exit 1, `2:5 [PASC-E2001] syntax error near unexpected token` | exit 1, `…family_vesting_claim.pascard:2:5: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; …` | ✓ |
  | adabasic `parse` | exit 1, `2:1 [ABAS-E2101] TARGET requires a dotted target name` | exit 1, `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` | ✓ |
  | karda `check` | exit 1, `karda syntax line 1, column 1: unexpected character` | exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` | ✓ modulo the documented range-end elision |
  | cardalog `check` | exit 1, `CLOG-LC2-E-PARSE ... 1:33 invalid character '['` | exit 1, `cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['` | ✓ modulo the documented path + range-end elision |

  The ask anticipated both elisions ("actual text is `...line 1, column
  1-line 1, column 1...` and `...<path>:1:33-1:33...`"); my reproductions match
  the ask's stated actual text exactly, and the recorded strings are those
  actual strings with the range-end (and, for cardalog, the path) elided. I
  judge the elision honest — it is presented as a summary line, the section is
  titled "Baseline route evidence", and the fuller form is recoverable by
  running the named command. R2-F5 covers the one place where the elided shape
  is asserted as a general format.
- The correction record's own factual claim is also reproduced: `karda parse
  <fixture>` → exit 1 `karda: unknown command "parse"` + usage; `cardalog parse
  <fixture>` → exit 1 `cardalog: unknown command "parse"` + usage. Source-side
  confirmation at HEAD: `src/karda/karda_main.ml` dispatch has `"compile"`
  (:1270), `"check"` (:1304-1307) and falls through to `karda: unknown command
  %S` (:1337) with no `"parse"` branch; `src/cardalog/cardalog_main.ml` has
  `"check"` (:777, :824-827), `"format"` (:778, :828-829) and `cardalog:
  unknown command %S` (:894), no `"parse"` branch.

### P-3 — ask item 3 (round-1 F-3: `campaign.lock.json`) — PASS

- `route_baseline_observation` names the real per-language commands with the
  correction note: `campaign.lock.json:31` note ("Corrected in Qwen review round
  1 (stage0-exit dossier F-2/F-3): `parse` is a subcommand only of cabol,
  pascard, and adabasic; karda and cardalog have no parse subcommand (exit 1
  'unknown command'), and their real syntax route is `check`, which produces
  located diagnostics on the locked fixtures. …"); `:33-35` cabol/pascard/
  adabasic → `dune exec <cli> -- parse <file>`; `:36` karda → `dune exec karda
  -- check <file>`; `:37` cardalog → `dune exec cardalog -- check <file>`. All
  five `exit_on_locked_fixture: 1` and all five `diagnostic` strings agree with
  my reproductions (same elisions as HARNESS.md).
- Task state: `:44` `"stage0_tasks_done": ["T-01", …, "T-10"]` (ten entries,
  T-01..T-10), `:45` `"stage0_tasks_open": ["T-11"]`, `:46`
  `"stage0_t11_status": "REVISE (qwen3.8-max round 1, 2026-09-22): blocking F-1
  (CC-0133 license-gate inconsistency — re-dispositioned 135->134 units) and F-2
  (HARNESS karda/cardalog parse commands nonexistent — corrected to `check`);
  minors F-3/F-4 applied or queued to T-25. Controller fixes applied
  2026-09-22; focused re-review round 2 pending. Dossier: …"` — i.e. T-11 open
  with a round-1 REVISE status, as required.
- Honesty of ":46"'s "F-4 … queued to T-25": confirmed — the Marlowe rows
  (CC-0168/0173/0177/0178/0179/0180) are byte-identical to their round-1 blobs
  (my whole-file comparison found only CC-0133 changed in any of the ten
  inventory files), so F-4's wording fix is genuinely still pending, as
  `STATUS.md:28-29` and `review-log.jsonl:1` also state. Not a defect: round-1
  correction #4 scoped it to T-25.
- Also re-verified against the lock (no regression): all five
  `locked_fixture_digests` (my `shasum -a 256` = `e04afa5e…` cabol, `3a8ae2ce…`
  pascard, `964b9604…` abas, `ad279f33…` karda, `a806be07…` clog), all five
  `corpus_digests` (`63d5ac3d…`, `3b1e5625…`, `777369bd…`, `3eadc3a4…`,
  `3fbeda7f…`) and `phase8_authority_digest` (`454ed2ab…f9bf4`) — 11/11 exact
  matches. `campaign_base_commit` (`:7`) = `2c2700dcc…` = the base this ask
  names.

### P-4 — ask item 4 (root cause of the smoke review's F-1: CBL-04 carve-out) — PASS

- `sections/cabol.md:66-80` (CBL-04) now carries the carve-out: "State
  `SCRIPT-PURPOSE. SPENDING.` / `. MINTING.` (FC00:3, FC04:6; A9 purpose
  preservation) — **EXCEPT on the locked inline tagged LINKAGE: an artifact
  that uses the locked tagged LINKAGE boundary must NOT emit `SCRIPT-PURPOSE.`**
  Phase 8 LD-C3 is unconditional here: `TAG 1` on SPENDING-INFO is the one
  purpose declaration, and "SCRIPT-PURPOSE cannot accompany this linkage
  description" (the locked fixture LOCK:1-5 carries no SCRIPT-PURPOSE). On the
  locked surface, **state the purpose in the A1 header banner instead
  (`* purpose: spending`) together with the TAG 1 declaration**. Correction
  record: Qwen smoke review round 1 (2026-09-22, finding F-1a) — the earlier
  "DON'T drop SCRIPT-PURPOSE because LOCK omits it" clause misread why LOCK
  omits it." The DON'T tail is now "…or **add SCRIPT-PURPOSE to a
  tagged-linkage artifact**" — the old "drop SCRIPT-PURPOSE because LOCK omits
  it" clause is deleted.
- Correction record present and attributable (round, date, finding id), and it
  names the earlier wrong clause explicitly.
- Consistency with Phase 8 LD-C3 verified against the authority text itself:
  extracting the HTML's text and searching it (check §8) finds
  `"SCRIPT-PURPOSE cannot accompany this linkage description"` (1 occurrence)
  and `"is the one purpose declaration"` (1 occurrence), in the context "…`TAG
  1` on SPENDING-INFO is the one purpose declaration. OPTIONAL on VESTING-DATUM
  accepts exactly Nothing = Constr 1 [] or Just = Constr 0 [payload]. … Renaming
  an item does not change the wire contract. **SCRIPT-PURPOSE cannot accompany
  this linkage description.**" — so the carve-out quotes LD-C3 accurately and
  its "unconditional" characterisation is fair. `LD-C3` appears twice in the
  authority. The locked fixture corroborates: `grep -c "SCRIPT-PURPOSE"
  test/family/locked_fc01/family_vesting_claim.cabol` → **0**, and LOCK:1-5 is
  `IDENTIFICATION DIVISION. / CONTRACT-ID. FAMILY-VESTING-CLAIM. / ENVIRONMENT
  DIVISION. / CONFIGURATION SECTION. / COMPILER-TARGET. CARDANO-UPLC-V3.` — no
  SCRIPT-PURPOSE.
- Plan A9 (purpose stated in the header) remains satisfiable, as the carve-out
  says: the A1 banner field `* purpose: spending` plus TAG 1. (The revised
  CU-041 artifact's own compliance is the smoke round-2 reviewer's call, not
  mine; I only note that the authority for the fix is real.)
- `STYLE-GUIDE.md` reassembled: `sections/cabol.md` is a **verbatim** substring
  of `STYLE-GUIDE.md` at HEAD (Python `in` test → True; CBL-04 appears at
  `STYLE-GUIDE.md:394`), and `git diff 29af6b77b..b53220671` shows **identical
  hunks** in `sections/cabol.md` and `STYLE-GUIDE.md` (+15/-6 lines each side of
  the same text). All five sections test True for verbatim containment.

### P-5 — ask item 5 (round-1 F-5: `review-log.jsonl` + `STATUS.md`) — PASS except R2-F3

- `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` exists with **2** rows
  (both valid JSON, parsed):
  - Row 1 `review_id: "stage0-exit-qwen38-2026-09-22"`, `target: "T-11 Stage 0
    exit review"`, `reviewer_model: "qwen-alibaba-model-studio-intl/qwen3.8-max
    (xhigh, fresh context)"`, `verdict: "REVISE"`, `date: "2026-09-22"`,
    `dossier: "…/reviews/stage0-exit-review-qwen38-2026-09-22/"` (exists — I
    read it), `blocking_findings` = F-1 (CC-0133 license-gate inconsistency) +
    F-2 (nonexistent `karda parse`/`cardalog parse`), `minor_findings` = F-3/F-4
    (fix at T-25)/F-5, `passes_verified` (6 entries, all matching round 1's
    recorded passes), `resolution: "controller fixes applied 2026-09-22
    (CC-0133 re-disposition 135->134 units; HARNESS.md corrected;
    campaign.lock.json corrected; CBL-04 carve-out); F-4 wording queued to
    T-25; focused re-review round 2 pending"`. Every element matches the
    round-1 REVIEW.md I read: verdict, finding numbering and content, dossier
    path, reviewer model, and the resolution matches what I independently
    verified in the tree.
  - Row 2 `review_id: "smoke-cu041-qwen38-2026-09-22"`, `verdict: "REVISE"`,
    `a6_confirmed: false`, `reviewer_model` identical, `dossier:
    "…/reviews/smoke-cu041-review-qwen38-2026-09-22/"` (exists — I read it),
    `target` names the artifact **and its pre-revision sha256
    `4d70be0c5e939bc15ca928361ed220ce75ad6208f3b4a124115f09cda140d218`** —
    equal to the hash round 1 recorded at its `REVIEW.md:338-339`; blocking F-1
    (`SCRIPT-PURPOSE.` vs LD-C3, exact fix "delete line 17"), minors F-1a (root
    cause CBL-04, "controller carve-out applied")/F-2/F-3/F-4/F-5, six
    `passes_verified`, `resolution: "revise round 1 dispatched to a fresh lane
    per L-5 with review notes attached; focused Qwen re-review of the revised
    artifact pending; state remains parse-rejected-route-prelock until ACCEPT"`.
    Faithful to the smoke dossier.
  - Plan law satisfied: `plan:448` "Every review verdict lands in
    `review-log.jsonl` the moment it is received" — both round-1 verdicts are
    there; `plan:257` L-6 concerns REJECT reasons (none issued). See R2-F8 for
    the missing digest field on row 1.
- `STATUS.md` (29 lines, read in full) reflects the round-1 state honestly:
  T-01..T-05 done at `73e1f5603` (:7 — matches `git log`), T-06..T-10 done at
  `29af6b77b` (:8-9 — matches), 134 selected with the CC-0133
  re-disposition named (:10-11 — count defect R2-F3), T-11 **REVISE** round 1
  with F-1/F-2 fixed by the controller and F-3 applied / F-4 queued to T-25
  (:12-14 — matches what I verified), smoke REVISE with `a6_confirmed: false`
  and the CBL-04 root-cause carve-out applied (:15-19 — matches), a Queued
  section naming round 2 (:22-23), the post-ACCEPT sequence (:24-25), the
  user-held license list now including CC-0133 (:26-28), and the T-25 Marlowe
  wording item (:28-29). It does **not** claim Stage 0 has exited and does not
  claim any verdict that was not issued.
- Supporting cross-check (outside my items, done because HEAD moved):
  `coverage.jsonl` (1 row) records `artifact_sha256
  c213b0471bdd14c0a60feca96ffef5a1d4462ecdc51b14364f2ae6fa3116a6a0`, which
  equals my own `shasum -a 256` of the current CU-041 `.cabol`; `state:
  mechanical-gate-passed`, `parse_state: parse-rejected-route-prelock`,
  `parse_exit: 1`, `diagnostic_line: "33:36"`, `review: "queued (round 2
  re-review of revised artifact)"`, `revision: 1`, note "accepted states land
  only after senior review" — no accepted state claimed ahead of review.

### P-6 — ask item 6 (no regression / scope) — PASS

- `git diff 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD --name-only` → **36
  paths**. Mechanical filter against the allowed set (prefixes
  `corpus-idiomatic/`, `examples/corpus-idiomatic/`,
  `lode/language-family/corpus-translation-2026-09-17/`; exact
  `lode/language-family/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.goal`,
  `….plan`, `CLAUDE.md`) → **VIOLATIONS: []**. The 36 are: `CLAUDE.md`; 14
  under `corpus-idiomatic/cardano-2026-08-29/` (STATUS.md, campaign.lock.json,
  catalogue-map.jsonl, coverage.jsonl, review-log.jsonl, units.jsonl,
  staging/rows-shard-1..8.jsonl); 4 CU-041 files under
  `examples/corpus-idiomatic/…`; the two authority files `.goal`/`.plan`; 15
  under `lode/language-family/corpus-translation-2026-09-17/` (HARNESS.md,
  REVIEW-RUBRIC.md, STYLE-GUIDE.md, WORK-ORDER-TEMPLATE.md, sections/{adabasic,
  cabol,cardalog,karda,pascard}.md, waves/W0-pilot-selection.md, and the 6 files
  of the two round-1 review dossiers).
  `git diff --name-only <base>..HEAD -- src/ test/ Makefile` → **0 paths**.
- Commits since base: exactly five — `73e1f5603`, `29af6b77b`, `55d8a0126`
  (CLAUDE.md review-provider substitution record, the file this ask allows),
  `b53220671` (round-1 integration), `15157a702` (CU-041 revise, landed
  mid-review). All campaign-scoped per the filter above.
- Protected migration ledger: `git status --porcelain` → ` M
  lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`
  (leading space = worktree-modified, index clean) plus `?? .zcode/`;
  `git diff --cached --name-only` → **empty** (nothing at all is staged, so the
  ledger is unstaged-modified as required); `git log --name-only <base>..HEAD`
  contains neither `migration-ledger` nor any
  `locked-surface-migration-2026-09-14` path → **in no commit since base**. I-2
  / I-3 hold; I did not touch it.

---

## Checks run (all executed in this review session, 2026-09-22; HEAD `15157a702`)

1. **Read round-1 dossiers in full** — `reviews/stage0-exit-review-qwen38-2026-09-22/REVIEW.md`
   (502 lines) and `reviews/smoke-cu041-review-qwen38-2026-09-22/REVIEW.md`
   (331 lines), to obtain the exact round-1 findings and correction lists this
   round verifies.
2. **Ledger parse + exact counts** (Python `json` over the real files):
   `catalogue-map.jsonl` 240 rows / 240 unique ids / `row_number` == 1..240 in
   order; disposition histogram (27 distinct values) summing to 240;
   `selected=134 deferred=86 excluded=20`; `units.jsonl` 134 lines / 134 unique
   `unit_id`; `CU-133`/`CC-0133` absent from units; selected↔units `unit_id`
   set equality True; `selected-with-null-unit_id: []`;
   `NON-selected rows with non-null unit_id: [('CC-0133',
   'deferred-license-unrecorded-pending-user', 'CU-133-plutus-cardano-samples')]`
   → R2-F2. License histogram from `units.jsonl`: `{'MIT': 77, 'Apache-2.0': 54,
   'CC0-1.0': 1, 'BSD-3-Clause': 2}` sum 134 → R2-F4. Also listed the 7 rows
   with `deferred-license-unrecorded-pending-user` and the 11 with
   `deferred-license-unrecorded`, and printed CC-0061/0062/0161-0167
   dispositions (all `deferred-license-unrecorded`, `wave: none`) → R2-F7; and
   CC-0208/0213/0226 reasons (all "empty licenses/ record, no LICENSE at pin")
   → same fact pattern as CC-0133.
3. **Byte-identity vs the round-1 state** — for each of `catalogue-map.jsonl`,
   `staging/rows-shard-{1..8}.jsonl`, `units.jsonl`: `git show
   29af6b77b:<path>` vs the working file, compared as id-keyed line sets.
   Result: catalogue 239/240 byte-identical (CC-0133 changed in
   `disposition`/`notes`/`reason`/`wave`); shard 5 29/30 (CC-0133); shards
   1-4,6-8 30/30 each, zero changes; units 135→134, removed `['CC-0133']`,
   added `[]`, 134 byte-identical. Plus the full shard↔catalogue field
   comparison at HEAD: 240 shard rows, id set == catalogue id set, **0** shard
   range violations (shard N == CC-(30N−29)..CC-(30N)), **0** value differences
   on shared fields.
4. **Six named shard-5 spot rows** — CC-0121, CC-0125, CC-0130, CC-0134,
   CC-0142, CC-0150: shard line byte-identical to the `29af6b77b` blob, and
   disposition/reason equal old-vs-new in both shard and catalogue, and shard
   reason == catalogue reason. All True (transcript in P-1). Also
   `grep -rn "CU-133\|CC-0133"` over `corpus-idiomatic/`,
   `examples/corpus-idiomatic/`, `lode/language-family/corpus-translation-2026-09-17/`
   (excluding `reviews/`) → hits only in `staging/rows-shard-5.jsonl:13`,
   `catalogue-map.jsonl:133`, `STATUS.md:10,27`, `campaign.lock.json:46`,
   `review-log.jsonl:1` — no resurrected unit reference anywhere else.
5. **Route reproduction (the ask's named check)** — installed binaries, no
   build, exact commands and results:
   - `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
     → **exit 1**, stderr `karda syntax line 1, column 1-line 1, column 1:
     unexpected character`
   - `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
     → **exit 1**, stderr `cardalog check: CLOG-LC2-E-PARSE:
     test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid
     character '['`
   - `_build/install/default/bin/cabol parse …family_vesting_claim.cabol` →
     **exit 1**, `…cabol:10:36: … Syntax error` + caret + `Error: Unknown
     keyword '0'` + `Did you mean 'IF'?`
   - `_build/install/default/bin/pascard parse …family_vesting_claim.pascard` →
     **exit 1**, `…pascard:2:5: error: [PASC-E2001] syntax error near
     unexpected token or incomplete construct; …`
   - `_build/install/default/bin/adabasic parse …family_vesting_claim.abas` →
     **exit 1**, `…abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`
   - `_build/install/default/bin/karda parse <fixture>` → **exit 1**, `karda:
     unknown command "parse"` + usage; `_build/install/default/bin/cardalog
     parse <fixture>` → **exit 1**, `cardalog: unknown command "parse"` + usage.
   - `shasum -a 256` of the five locked fixtures before running →
     `e04afa5e…`/`3a8ae2ce…`/`964b9604…`/`ad279f33…`/`a806be07…`, equal to
     `campaign.lock.json:locked_fixture_digests`, so the runs used the pinned
     fixtures.
   - Source-side: `grep -n 'unknown command\|"check"\|"compile"\|"parse"'
     src/karda/karda_main.ml` and `… src/cardalog/cardalog_main.ml` (results in
     P-2); `git log -1 -- src/karda/` → `2a52e488c 2026-09-13`, `-- src/cardalog/`
     → `c2303a46e 2026-09-13`, both before the base commit;
     `git diff --name-only <base>..HEAD -- src/ test/ Makefile` → 0 paths.
6. **Stale-route sweep** — `grep -rn -- "-- parse"` and `grep -rn "Baseline
   parse evidence"` over `lode/language-family/corpus-translation-2026-09-17/`,
   `corpus-idiomatic/`, `examples/corpus-idiomatic/` (excluding `reviews/`),
   plus `grep -n "parse"` on `WORK-ORDER-TEMPLATE.md` / `REVIEW-RUBRIC.md`, and
   `grep -n "^#"` on `HARNESS.md` → the four stale sites of R2-F1 and nothing
   else (full output quoted in R2-F1).
7. **STYLE-GUIDE reassembly** — Python substring test of each of
   `sections/{cabol,pascard,adabasic,karda,cardalog}.md` against
   `STYLE-GUIDE.md` → **True ×5**; `STYLE-GUIDE.md` 1606 lines; probes
   `'dune exec karda -- parse <file>'`, `'dune exec cardalog -- parse <file>'`,
   `'HARNESS.md §Baseline parse evidence'` all present in `STYLE-GUIDE.md`
   → True (R2-F1 propagation).
8. **CBL-04 carve-out vs the Phase 8 authority** — `git diff
   29af6b77b..b53220671 -- sections/cabol.md STYLE-GUIDE.md` (identical hunks,
   quoted in P-4); Python HTML-tag-strip + `html.unescape` of
   `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   then substring search → `"SCRIPT-PURPOSE cannot accompany this linkage
   description"` present (count 1) with the context quoted in P-4, `"is the one
   purpose declaration"` present (count 1), `"LD-C3"` count 2;
   `sed -n '1,8p'` + `grep -c "SCRIPT-PURPOSE"` on the locked `.cabol` fixture →
   0 occurrences.
9. **Digests (11/11)** — `shasum -a 256` over the five corpus files under
   CORPUS_ROOT (`STATUS.md`, `manifest/pins.lock.json`,
   `manifest/bundle-state.json`, `manifest/contract-source-map.jsonl`,
   `manifest/contract-file-summary.json`), the five locked fixtures, and the
   Phase 8 HTML → all equal to `campaign.lock.json`'s `corpus_digests`,
   `locked_fixture_digests`, `phase8_authority_digest`.
10. **CC-0133 license evidence re-verified in the read-only corpus** —
    `ls -la …/licenses/ernius/plutus-cardano-samples/` → `total 0`;
    `find …/repositories/ernius/plutus-cardano-samples/3b5476e45725 -maxdepth 2
    \( -iname 'LICENSE*' -o -iname 'COPYING*' \)` → no output;
    `.corpus-provenance.json` → `license_files: []`, `commit_sha 3b5476e45725…`;
    `grep -n -i '^license' …/plutus-cardano-samples.cabal` → `8:License:
    Apache-2.0`, `9:License-files: LICENSE`; Python over
    `manifest/contract-files.jsonl` → `repo_id GH-0032` has **24** attributed
    files, `contract_ids` union `{CC-0133}`, `.cabal` among them: `[]` (path
    list printed in P-1). Corpus read and hashed only, never executed.
11. **Scope / interlock** — `git diff --name-only <base>..HEAD` (36 paths) with
    a Python prefix/exact filter → `VIOLATIONS: []`; `git log --oneline
    <base>..HEAD` (5 commits); `git status --porcelain`;
    `git diff --cached --name-only` (empty); `git log --name-only --format=%h
    <base>..HEAD` searched for `migration-ledger` and
    `locked-surface-migration-2026-09-14` → both False; `git diff --name-only --
    …/migration-ledger.json` (worktree) vs `git diff --cached --name-only --
    …/migration-ledger.json` (empty).
12. **Concurrency control** — `git rev-parse HEAD` / `git branch --show-current`
    at start and end; `git diff --name-only b53220671..15157a702` → 5 paths
    (coverage.jsonl + 4 CU-041 files), establishing that no file my items 1–5
    depend on changed mid-review. `shasum -a 256` of the revised CU-041
    `.cabol` → `c213b047…` = `coverage.jsonl:artifact_sha256`.
13. **Read in full**: `HARNESS.md` (77 lines), `campaign.lock.json` (47 lines),
    `STATUS.md` (29 lines), `review-log.jsonl` (2 rows), `coverage.jsonl`
    (1 row), `sections/karda.md:232-247`, `sections/cardalog.md:14-35`,
    `sections/cabol.md:64-82`, `waves/W0-pilot-selection.md:1-12` + its
    license/histogram lines, `plan:200-215` + its T-11 / STYLE-GUIDE /
    review-log / STATUS references.
14. **Dossier** — `mkdir -p` this directory; wrote `REVIEW.md`; computed
    `SHA256SUMS` with `shasum -a 256` over every file I inspected (repo-relative
    paths for repository files, absolute paths for corpus files, resolved
    targets for the five CLI binaries I executed).

## What I did NOT check

- **No `dune build`, no `make`, no `dune exec`** (instructed; `dune exec`
  would trigger a build). All route reproductions used the pre-existing
  installed binaries `_build/install/default/bin/{cabol,pascard,adabasic,karda,cardalog}`
  (symlinks dated Sep 13–14, resolved targets hashed into `SHA256SUMS`). Their
  equivalence to HEAD sources rests on provenance, not a rebuild: `src/karda/`
  and `src/cardalog/` last changed 2026-09-13 (before base), and `git diff
  --name-only <base>..HEAD -- src/ test/ Makefile` is empty, so base == HEAD for
  all five CLIs. A source/binary divergence introduced without a commit cannot
  be excluded by me; per instruction that is recorded, not resolved by building.
  Consequently I verified the *behaviour* the HARNESS/lock rows record, and I
  did **not** verify that the literal strings `dune exec karda -- check <file>`
  resolve under dune (round 1 verified the short public names exist; I re-checked
  the binaries, not the dune target names).
- **No re-review of the artifacts round 1 passed**: templates
  (`WORK-ORDER-TEMPLATE.md`, `REVIEW-RUBRIC.md`), the five style sections'
  rule-by-rule citation audit, the pilot's 10 picks and ladder coverage, the
  240-row inventory's per-row evidence beyond CC-0133 and the six shard-5 spot
  rows, and the 135→134 selected-row hash sweep (round 1's
  `EVIDENCE-selected-135-hashes.txt` records 135/135 MATCH; one of those rows,
  CC-0133, is no longer selected, so that file is now a historical record of
  the pre-fix set — I did not re-run the sweep for the 134).
- **The revised CU-041 artifact** (fidelity / surface legality / idiomaticity /
  the `33:36` diagnostic in `VERIFICATION.md`): that is the concurrent
  `smoke-cu041-r2` reviewer's ask (its dossier directory exists but was empty
  when I looked). I only hashed the artifact, confirmed `coverage.jsonl`'s
  recorded sha matches, and confirmed CBL-04's authority basis (ask item 4).
- **Round-1 F-4** (Marlowe wording) — verified *unchanged and honestly labelled
  queued-to-T-25* (P-3), not applied; the ask did not require its application.
- Plan §4.1 corpus-scale counts (15,447 files / 149 repositories) — not
  recounted. The `.goal` authority's content — not reviewed (round 1 also
  skipped it). Wave-tag correctness for the 124 non-pilot units. Session logs
  referenced by the old HARNESS text (not repo artifacts).
- Whether `deferred-license-unrecorded-pending-user` vs
  `deferred-license-unrecorded` should be unified across the 18 rows now
  carrying one of the two — a taxonomy question for T-25/T-27, recorded as
  R2-F7, not audited further.

## Corrections list for REVISE (exact, in priority order)

1. **R2-F1** — `sections/karda.md:241,243-245`: `parse` → `check` (both
   occurrences), `§Baseline parse evidence` → `§Baseline route evidence`, and
   record the reproduced diagnostic `karda syntax line 1, column 1-line 1,
   column 1: unexpected character` (exit 1). `sections/cardalog.md:24`: `dune
   exec cardalog -- parse <file>` → `dune exec cardalog -- check <file>`, and
   record `cardalog check: CLOG-LC2-E-PARSE: <path>:1:33-1:33: invalid character
   '['` (exit 1) instead of the bare "exit 1 with a located diagnostic". Then
   re-assemble `STYLE-GUIDE.md` (mirrors at `:1210,:1212,:1214` and `:643`) and
   re-run the five substring tests.
2. **R2-F2** — `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl:133`:
   `"unit_id": "CU-133-plutus-cardano-samples"` → `"unit_id": null`. No other
   field, no other row, no shard change (shard rows carry no `unit_id`).
3. **R2-F3** — `corpus-idiomatic/cardano-2026-08-29/STATUS.md:11`: `85
   deferred` → `86 deferred`.
4. **R2-F4** — `…/waves/W0-pilot-selection.md:5-7`: `135 selected units` → `134
   selected units`, `Apache-2.0 55` → `Apache-2.0 54`; `:32`: `135-unit
   inventory` → `134-unit inventory`.
5. **R2-F5 (recommended)** — `HARNESS.md:39-40`: state the three diagnostic
   formats instead of a single `file:line:col` claim, so a T-13 gate does not
   mis-parse karda.

Items 1–4 are the exit gate; item 5 is recommended in the same pass. On a
re-check of those four files (a `grep` for `-- parse` in `sections/`, one JSON
field, and three integers) Stage 0 can exit and the pilot dispatch gate opens.
No re-review of digests, inventory evidence, templates, style-guide citations,
pilot selection or the smoke artifact is needed — those passed in round 1 and
re-passed wherever I re-ran them (P-1, P-3, P-4, P-6).
