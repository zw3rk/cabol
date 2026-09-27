# Senior re-review (W2 round 2, FINAL) — CU-024-cardano-foundation-template-lottery-scal × CardaLog

**VERDICT: ACCEPT** — the single round-1 blocking finding (F-1, class 3: `module/2`
name de-truncated the unit slug) is corrected **exactly as prescribed**, and nothing
else in the artifact changed. All six rubric classes pass on the revised bytes.
Coverage: **`accepted-pending-route`** (a6_confirmed = true — every locked-surface
form is authority-sanctioned and the pre-lock route's exit-1 rejection of the locked
`module/2` export-list bracket is reproduced and logged, §6 check 2).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.clog` — 172 lines, sha256 `b5415635d32cb7470a382482a1184ec2d606308e2a88ec9b70e61772a7ebbea7` (my `shasum -a 256`, §6 check 1) = **the hash the ask names**. Working tree clean (`git status --short -- <unit dir>` empty); committed at `811403f23` (W2 revise round 1).
- **Round-1 dossier:** `reviews/w2-r1/CU-024-cardano-foundation-template-lottery-scal-cardalog/REVIEW.md` — read in full; its SHA256SUMS pin the as-then-reviewed artifact bytes `ec0da089…`. One blocking finding (F-1); classes 1/2/4/5/6 passed round 1.
- **Companions re-audited as claims, none credited as proof:** SOURCE.md (sha256 `b3c7cf66…`, **unchanged** from round 1), LIMITATIONS.md (sha256 `9220212b…`, **unchanged** from round 1), VERIFICATION.md (sha256 `c1d235df…`, **regenerated 2026-09-26** per the ask; cardalog section :23-28).

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**; review date **2026-09-26**; review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (named in the ask; artifact header:9 agrees). **W2 re-review round 2** (campaign plan L-5: revise round 1 of ≤2) — **final round** for this artifact. Reviewer is not the author lane and not the round-1 reviewer (fresh context).
- Repo HEAD at review time `811403f2302c007aac0c33f40d6bf8dfb0af1e23`, branch `integration/corpus-idiomatic-translation-20260917` (**not switched**; git used read-only).
- **Bias control:** the translator's self-report is not in the repo and was **not requested or reconstructed**. Companions were audited as claims; none credited as proof.
- **Writes:** only this dossier directory (`…/reviews/w2-r2/CU-024-cardano-foundation-template-lottery-scal-cardalog/`: `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No campaign ledger touched. No `src/`, `test/`, `examples/`, `Makefile`, or migration-dossier file modified. **The artifact and companions are unmodified by this review.** Corpus not touched beyond the round-1 hash record. **No `dune build`, no `make`** — the parse route was run via the pre-built `_build/install/default/bin/cardalog`.

---

## Round-1 correction verification (the ask's step 1)

**F-1 (class 3; CLG-02, CLG-14) — module name de-truncates the unit slug.**
Round-1 prescribed, verbatim: at `.clog:145` change
`:- module(cu024_cardano_foundation_template_lottery_scalus, [lottery_spend/1]).`
to
`:- module(cu024_cardano_foundation_template_lottery_scal, [lottery_spend/1]).`

**Verification: APPLIED EXACTLY.** Three independent confirmations:

1. **Full read of the revised artifact:** `.clog:145` now reads
   `:- module(cu024_cardano_foundation_template_lottery_scal, [lottery_spend/1]).`
   — the unit id `CU-024-cardano-foundation-template-lottery-scal` lowercased to
   snake, slug-verbatim, truncation preserved.
2. **Diff against the round-1 reviewed bytes** (`git diff 908fdbacc HEAD -- <artifact>`):
   exactly one line changed — the prescribed `:145` substitution, no other hunk. Every
   policy-bearing byte round 1 audited is intact.
3. **Diagnostic-span prediction confirmed:** round 1 predicted the parse-route span
   would shift from `:145:61` to `:145:59` (module atom shrinks `scalus`→`scal`, 2
   chars). My reproduction (§6 check 2) yields `:145:59-145:59` — confirmed. Column
   arithmetic: `:- module(` (10) + 46-char atom + `, ` (2) = 58, so `[` sits at
   column 59.

Convention census re-run (§6 check 4): CU-024 now sits inside the accepted
slug-verbatim family — CU-006 `…_auction_scal`, CU-042 `…_vesting_scal`, CU-025
`…_payment_spli`, CU-024 `…_lottery_scal` — and matches this unit's own pascard
sibling `CardanoFoundationTemplateLotteryScal` (VERIFICATION.md:42).

No other round-1 findings existed (classes 1/2/4/5/6 passed round 1; observations
O-1/O-2 were non-blocking and required no correction — O-1's header date `2026-09-24`
remains, which round 1 explicitly recorded as in-range with no correction demanded).

## Re-scored rubric classes (the ask's step 2)

1. **Fidelity (blocking) — PASS.** The diff (above) proves the revise touched no
   policy content; round 1's full source trace (its §1 table, 19 rows) stands on the
   revised bytes verbatim. My full re-read of the artifact confirms: reject-all
   posture (`lottery_spend/1` exported :150, zero clauses), four tag facts
   :169-172 in source declaration order, every inexpressible element disclosed in
   header/LIMITATIONS with source line citations, net-relation sentence present
   (:125-132). No silent simplification introduced by the revise.
2. **Surface legality (blocking) — PASS.** Same form inventory round 1 sanctioned
   (fixture `module/2`/`use_module`/`plutus`/`export_validator` skeleton, LD-D3
   directives, FC05 tag-fact idiom, percent comments only, no pseudo-imports); the
   correction changed an atom argument, not a form. Forbidden-form scan re-run by me
   on the revised bytes (§6 check 3): zero matches outside `%` comments; the code
   lines (:145-150, :156-167, :169-172) are clean. A7 clean.
3. **Idiomaticity (quality) — PASS.** F-1 resolved: module name is now slug-verbatim
   per CLG-02 and the campaign convention (§6 check 4). Directive order, tag-predicate
   naming, percent comments, one-module-per-file, header-first all as round 1 found
   idiomatic — unchanged by the revise.
4. **Honesty (blocking) — PASS.** VERIFICATION.md was regenerated (new sha256) and
   its cardalog record (:23-28: exit 1, `parse-rejected-route-prelock`,
   `…:145:59-145:59: invalid character '['`) is **byte-identical to my own
   reproduction** (§6 check 2) — the revise lane re-ran the gate and recorded the
   true new diagnostic rather than editing the old span by hand without verification
   (either way the record is accurate). No fabricated evidence; the round-1 honesty
   findings stand on unchanged bytes.
5. **License/provenance (blocking) — PASS.** Header (:1-12) unchanged: unit-id,
   corpus-row CC-0024, source-repo/commit/path/sha256, license MIT, purpose spending,
   base-commit `2c2700dc…`, date, lane `w2-cu-0024-cardalog`, reviewer `queued` —
   all present and consistent with SOURCE.md. The module-name correction does not
   touch provenance fields.
6. **Parse evidence (blocking) — PASS; a6_confirmed = true.** (a) Every locked-surface
   form is authority-sanctioned (class 2, judged by sanction not route behavior).
   (b) The parse failure is reproduced and logged: my run (§6 check 2) exits 1 with
   `CLOG-LC2-E-PARSE …:145:59-145:59: invalid character '['` — the pre-lock route
   choking on the locked `module/2` export-list bracket, the same rejection the
   HARNESS baseline records for the locked fixture itself; the ask's recorded
   mechanical state `parse-rejected-route-prelock` with first diagnostic line
   `:145:59-145:59` matches byte-for-byte. Both rubric §5 conditions hold →
   **a6_confirmed = true**, coverage `accepted-pending-route`.

## Checks run this session (all from `/Users/angerman/Projects/zw3rk/cabol`)

1. **Hash verification.** `shasum -a 256` on the artifact →
   `b5415635d32cb7470a382482a1184ec2d606308e2a88ec9b70e61772a7ebbea7` = the ask's
   recorded hash. Companions hashed for SHA256SUMS: SOURCE.md/LIMITATIONS.md
   unchanged from round 1; VERIFICATION.md regenerated.
2. **A6 reproduction** (the check the ask names):
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.clog`
   → exit **1**, diagnostic `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.clog:145:59-145:59: invalid character '['`
   — byte-identical to VERIFICATION.md:28 and to the ask's recorded mechanical state.
3. **Forbidden-form scan** over the revised artifact: grep for `/\*`, `#`, `->`,
   `;`, `!`, `once(`, `findall`, `forall`, `\+`, `not(`, `assert`, `retract`,
   `call(`, `=..`, `within `, `closure `, `max_depth`, `bagof`, `setof`, `::`,
   `is nondet`, `is semidet` → matches only inside `%` comment prose (semicolons and
   `===` in source-citation sentences); **zero matches on any code line**.
4. **Convention census:** `grep -h ":- module("` over CU-006/CU-042/CU-025/CU-024
   `.clog` artifacts → all slug-verbatim, truncations preserved; CU-024 now conforms.
5. **Revise-scope diff:** `git diff 908fdbacc HEAD -- <artifact>` → the single
   prescribed line; `git status --short -- <unit dir>` → empty; HEAD
   `811403f2302c007aac0c33f40d6bf8dfb0af1e23`.

## What I did NOT check

- The other four languages' artifacts in this unit (out of scope — one artifact
  under review).
- Scalus compiler behavior (corpus code never executed; the declaration-order tag
  assumption remains the disclosed, unverified precedent round 1 accepted).
- Campaign ledgers (read/write forbidden to this review).
- Round-1 observations O-1 (header date 2026-09-24) and O-2 (CU-023 datum-module
  name collision, already disclosed in header:41-44 and LIMITATIONS:50) stand as
  non-blocking; no action demanded by round 1, none taken, none required.

## Dossier files

- `REVIEW.md` — this file.
- `SHA256SUMS` — hashes of the revised artifact and the three companions as read by
  this review.
