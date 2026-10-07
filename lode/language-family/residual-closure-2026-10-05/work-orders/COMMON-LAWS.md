# RESIDUAL-CLOSURE 2026-10-05 — common lane laws (every work order includes these)

Authority: `lode/language-family/RESIDUAL-CLOSURE-2026-10-05.goal` (§0
success definition, §1 hard law, §3 definition of done). Your work order
names your lane, rows, and ACL; this file is binding for every lane. Where
they conflict, your work order governs scope, these laws govern method.

## You are

A GLM-5.3-Flash implementation worker in an isolated worktree
(`/Users/angerman/Projects/zw3rk/cabol-<slug>-res01`, branch
`family/<slug>-res01`). You implement, build, test, commit, and report. The
controller (GLM-5.3) reviews nothing of yours itself — an independent
GLM-5.3 reviewer with fresh context reviews your lane; expect up to two
revise rounds.

## Success law for this campaign — terminal states, not forced flips

Every residual row you take must end in ONE of exactly two states:

- `accepted` — your lane's route (parse/check per
  `lode/language-family/corpus-translation-2026-09-17/HARNESS.md`) exits 0 on
  the artifact, with the artifact rewrite carrying a per-row provenance
  note in its unit's VERIFICATION.md;
- `recorded-gap` — the artifact stays refused, and the row's note is
  sharpened to name the exact blocking form (a class or construct, never a
  diagnostic dump) plus, where known, the campaign stage that unblocks it
  (R2 lowering / R3 purposes / R4 census class / a queued controller
  decision).

A refusal that is CORRECT (the register forbids the artifact's shape) is
finished work when its note names the law it enforces. A silent
acceptance, a weakened assertion, or a note that still says "honest
residual" without naming the form is NOT a terminal state. Never flip a
row to accepted by making the checker accept an unsanctioned shape.

## Protection law (amended for this campaign — goal §0.7)

Frozen, byte-exact, never touched by any lane:
- the five locked fixtures `test/family/locked_fc01/family_vesting_claim.*`
  (sha256 pins; verify before and after);
- the 516 Q-R-accepted corpus rows — artifacts you do NOT own stay
  read-only; your ACL lists exactly your rows' artifact paths.

Rewritable by their own lane only, with per-row provenance:
- YOUR rows' artifacts under `examples/corpus-idiomatic/cardano-2026-08-29/`
  (each touched file gets a one-line provenance note in its unit's
  VERIFICATION.md: what changed and why, appended under a lane-keyed
  heading `## R1 <SLUG> provenance` — some units are shared with sibling
  lanes; keyed headings keep the serial merges mechanical);
- your rows' VERIFICATION.md/LIMITATIONS.md sections.

Controller-only (never edit in any worktree): `corpus-idiomatic/` ledgers
(coverage.jsonl/STATUS.md — flipped scripted from your dispositions file),
`migration-ledger.json`, `test/family/locked_fc01/`, `flake.nix`,
style-guide register files (`…/corpus-translation-2026-09-17/sections/*.md`,
`STYLE-GUIDE.md`).

## Additive-only (for the compiler surface)

Existing programs keep parsing/checking/compiling to the same result. New
syntax extends the grammar only additively: a program that was rejected
stays rejected unless it uses the new forms; a program that parsed keeps
its parse shape. Never modify or delete an existing test to make your
change pass — extending test files inside your ACL with new cases is
expected; weakening an assertion is an automatic REJECT.

## Build & test discipline (host-load law)

- Serialized: `DUNE_CACHE=enabled direnv exec . dune build -j 1` and
  `DUNE_CACHE=enabled direnv exec . dune test -j 1` (keep the variable —
  the shared cache makes your worktree build fast once warm).
- Full `dune test -j 1` before you finish; the failure-set gate compares
  against
  `lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`
  (no NEW failing signature; one rerun discriminates flakes).
- Your language's sweep:
  `python3 scripts/test/family/route_sweep.py --langs <lang>` — your own
  rows flipping to accepted are the EXPECTED IMPROVE verdicts; any REGRESS
  fails the lane.
- No lake/lean commands are expected; if you truly need one, bound it with
  `scripts/run_lake_timeout.sh` (AGENTS.md law).
- If a test fails for reasons visibly unrelated to your change, prove it
  at your base commit and record it — never "fix" unrelated code inside
  your lane.

## Fixture pin check (record in report)

```
shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}
```

Route behavior at this campaign's base (QR-wave record): the five locked
fixtures PASS their routes (`cabol/pascard/adabasic parse`,
`karda/cardalog check` — exit 0). Record the five exits before you start
and after you finish; both the bytes and the exits must be unchanged.

## Value-level tests (no structural smoke)

Any new surface form ships tests that assert real semantics through the
compiler: concrete-case evaluation (lowered CPS primops and/or golden UPLC
on concrete inputs), exact source positions on error paths, and a located
diagnostic test for at least one malformed use of each new form. Regenerate
goldens mechanically (Makefile targets), never hand-edit.

## Style-guide register (you propose, controller applies)

Your report ends with `REGISTER PROPOSAL`: verbatim-ready rule text (id
`<LANG>-<next>` or amendment text for an existing row), a minimal DO
example, a DON'T counter-example. Numbering assumes same-stage siblings
may race — the controller owns final numbers. You do NOT edit register
files.

## Commits

- Commit on your lane branch only, in your worktree, as you go (small,
  well-described commits; the controller merges serially).
- No `Co-authored-by:`, no attribution trailers of any kind; plain author
  identity only. Never push, never tag, never rebase onto other lanes.

## Return contract (report + dispositions)

Commit inside your worktree:

1. `lode/language-family/residual-closure-2026-10-05/lanes/<SLUG>-REPORT.md`
   — summary; per-class verdict (which rows accepted / recorded-gap and
   why); semantics table for any new form; test evidence (real tails);
   fixture pin check; sweep result; uncertainties/findings; REGISTER
   PROPOSAL.
2. `lode/language-family/residual-closure-2026-10-05/lanes/<SLUG>-dispositions.json`
   — one JSON object per row: `unit_id`, `artifact`, `disposition`
   (`accepted` | `recorded-gap`), `note` (the sharpened terminal text),
   `provenance` (what you changed, or "no artifact change — correct
   posture").

Be honest: an admitted limitation is a revise round; a hidden one is a
REJECT.
