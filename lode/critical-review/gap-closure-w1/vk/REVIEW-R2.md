# LANE REVIEW ROUND 2 — V-K (karda checked value views), gap-closure W1

reviewer: GLM-5.3 (gap-closure w1 round-2, fresh context)
worktree: `/Users/angerman/Projects/zw3rk/cabol-vk-gap01`, branch `family/vk-gap01`
round-1 dossier: `lode/critical-review/gap-closure-w1/vk/REVIEW.md` (commit
`7e6ae2bec`, verdict REVISE). Fix round: commits `0c3acb32a` (the fix) and
`b9b901bf5` (report revision) — both after the dossier commit.
Controller rulings read verbatim at
`/Users/angerman/Projects/zw3rk/cabol/lode/language-family/gap-closure-2026-10-03/workflows/w1-revise.dwf.ts:34-36` (V-K entry).

## Verdict: ACCEPT

The blocking finding is fixed exactly as the ruling demands, with the four
demanded refusal pins real, distinct-branch, and re-derived by me against the
live compiler; the minor finding is satisfied for every assertion this round
added; the waived finding is recorded as waived. The fix diff is tests-only
plus the report; no assertion was weakened; ACL, additive-only, fixture pins,
trailers, and no-push all hold. The report's round-2 claims that I re-derived
were all accurate.

## Per-finding dispositions

### Finding 1 (BLOCKING — per-view located-diagnostic coverage) — FIXED, verified

Ruling demanded `assert_refusal` cases for malformed `asset` on BOTH arity
arms (`src/karda/typed.ml:259` outputs, `:265` mint — distinct match
branches), the mint-domain unknown-key branch (`typed.ml:271`), and one
inputs-side spelling.

Fix (`0c3acb32a`, inside `test_located_diagnostics`,
`test/karda/test_value_views.ml:531-575`):

- `vk-mint-unknown-key` (:533) — E2700 through the mint unknown-key branch.
- `vk-asset-arity-outputs` (:555) — E2701 through the outputs `asset` arm.
- `vk-asset-arity-mint` (:562) — E2701 through the mint `asset` arm.
- `vk-inputs-width` (:571) — E2702 width through an inputs spelling.

Verified really tested, three ways:

1. **The arms are genuinely distinct and the tests discriminate them.** The
   match at `typed.ml:239` dispatches on `side_of domain, key`; `side_of`
   (`typed.ml:222-224`) maps `outputs`/`inputs` to `Some …` and leaves `mint`
   as `None`, so `` tx[`outputs;`asset(…)] `` can only reach the arm at
   `:259` and `` tx[`mint;`asset(…)] `` only the guarded arm at `:265`;
   `count_at` on mint falls past `:265` to `:271`. `arity_error`
   (`typed.ml:226-233`) embeds `domain;key` in the message, and the two pins
   assert different messages (`` `outputs;asset `` vs `` `mint;asset ``),
   so each test fails if its arm's behavior drifts.
2. **I re-derived all four diagnostics from the live compiler** (probe
   programs identical to the test sources, 56-hex `pkh_a`/`cs` per
   `test_value_views.ml:29,31`), byte-for-byte as pinned and as quoted in
   the report §3:
   - `KARD-E2700 line 2, column 18-line 2, column 26: unknown checked-view key `count_at` for `mint`; the sanctioned key is `asset` — unknown keys fail checking, there is no fallback (KRD-06)`
   - `KARD-E2701 line 2, column 22-line 2, column 27: checked view `outputs;asset takes 2 arguments, got 1`
   - `KARD-E2701 line 2, column 19-line 2, column 24: checked view `mint;asset takes 2 arguments, got 1`
   - `KARD-E2702 line 2, column 32-line 2, column 38: checked-view party credential must be exactly 56 hexadecimal characters (28 bytes), got 4 characters`
3. **The suite runs them and passes**: `dune exec
   test/karda/test_value_views.exe` → `Ran: 12 tests in: 0.28 seconds. OK`
   (exit 0); `assert_refusal` (`test_value_views.ml:194-203`) fails the test
   unless `Surface.compile_auto` (the real compiler path, wired at
   `test_value_views.ml:141-143`) returns `Error` containing both the code
   and the exact-span substring.

### Finding 2 (MINOR — exact columns, not line-level) — FIXED for this round's additions

All four new cases pin exact `line L, column C-line L, column C'` spans
(quoted above) rather than line-level substrings, satisfying the ruling's
"replace the line-level substrings for at least the new forms". Residual
observation (non-blocking): the pre-existing cases for other spellings (e.g.
`vk-arity` on `asset_at`, `test_value_views.ml:547-551`) remain message-level
without columns. The ruling's "at least the new forms" wording makes the
implemented reading defensible, and round 1 itself classified this as
optional hardening; recorded here so a future lane can extend if desired.

### Finding 3 (MINOR observation — BE-UPLC-STRUCT-W residual warnings) — WAIVED per ruling, recorded

Ruling: "BE-UPLC-STRUCT-W warning note needs no action (flagged to
optimization lanes)." The report records exactly that disposition
(`VK-REPORT.md` §6.8, third bullet). No code change, correctly.

## Fix-round diff review (scope, hygiene)

- `git diff --name-only 7e6ae2bec..0c3acb32a` → `test/karda/test_value_views.ml`
  only; `git diff --numstat` → `34 1` (matches the report's "+34/−1
  tests-only"). The `1` deletion is a comment relabel
  (`(* malformed identity width *)` becomes `(* malformed identity width on
  the outputs domain *)`) — no assertion touched, no weakening; everything
  else is pure addition.
- Full fix range `7e6ae2bec..HEAD` adds only `VK-REPORT.md` (the report is
  ACL-sanctioned for exactly this file per COMMON-LAWS "Return contract").
- Whole lane range `0de2afb39..HEAD` (merge-base confirmed
  `0de2afb39b6ebe75eaf2eae2b4253ea33d41fb19`, no rebase): every path is
  `src/karda/`, `test/karda/`, the report, or the review-dossier path —
  `grep -v` for those patterns returns nothing (exit 1). Note: the ask's
  `integration/corpus-idiomatic-translation-20260917..HEAD` range is polluted
  by the integration branch's own forward motion (other lanes merged there
  after this lane was cut); the merge-base range is the lane's true diff.
- Commits `0c3acb32a`, `b9b901bf5`: `git log --format=full` — plain author
  (Moritz Angermann), no `Co-authored-by:`/attribution trailers.
- Not pushed: `for-each-ref` shows no upstream for `family/vk-gap01`;
  `config --get branch.family/vk-gap01.remote` → unset.
- Scope creep: none — the four cases are exactly the ruling's list; the
  comment relabel is cosmetic and inside the same test.

## Report accuracy (honesty spot-checks, all re-derived)

1. "`Ran: 12 tests … OK`" — my run: `Ran: 12 tests in: 0.28 seconds. OK`
   (timing varies; the count and verdict are the claim). Accurate.
2. Fixture digests — all five re-hashed at HEAD and against
   `git show 0de2afb39:<fixture>`; identical pairwise and to report §4:
   cabol `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`,
   pascard `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196`,
   abas `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
   karda `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`,
   clog `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`.
   Accurate.
3. "+34/−1 tests-only diff" — `git diff --numstat 7e6ae2bec..0c3acb32a` →
   `34	1	test/karda/test_value_views.ml`. Accurate.
4. The four verbatim probe diagnostics quoted in §3 — reproduced
   byte-for-byte by my probes (quoted under Finding 1). Accurate.

Nit, no action: §3's "Round-2 diff: `git diff --name-only 7e6ae2bec..HEAD` →
`test/karda/test_value_views.ml` only" is accurate as scoped ("at
`0c3acb32a`") but at the report's own commit the same range also contains
the report file — the adjacent commit list discloses this, so no material
inaccuracy.

## Checks run (all in the lane worktree, serialized, DUNE_CACHE=enabled)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0 (no
  diagnostics; tail is the environment's Makefile help banner).
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda/` → exit 0
  (dune silent on success). This is the lane's language scope — the tests
  the rulings demanded live in `test/karda/test_value_views.ml`.
- `DUNE_CACHE=enabled direnv exec . dune exec test/karda/test_value_views.exe`
  → `Ran: 12 tests in: 0.28 seconds.` / `OK`, exit 0.
- COMMON-LAWS fixture pin check — five digests (above, identical before/
  after) and five route exits, all 1 with the recorded baseline diagnostics:
  `cabol -- parse` → `[CABOL-SYNTAX-ERROR] …cabol:10:36`;
  `pascard -- parse` → `…pascard:2:5: error: [PASC-E2001] syntax error near
  unexpected token…`; `adabasic -- parse …abas` → `…abas:2:1: [ABAS-E2101]
  TARGET requires a dotted target name`; `karda -- check` → `karda syntax
  line 1, column 1-line 1, column 1: unexpected character` (byte-identical
  baseline); `cardalog -- check` → `cardalog check: CLOG-LC2-E-PARSE:
  …clog:1:33-1:33: invalid character '['`.
- Four `karda check` probes (Finding 1 above) → all four pinned diagnostics
  reproduced verbatim.

Not run by me: the full-repo `dune test -j 1` (the report's "identical 13
pre-existing failures / 7 suites" claim). Round 1 already verified that
failure set is pre-existing at base and outside this lane; the fix round
touched one karda test file (green above) and no non-karda path, so no
mechanism exists for it to alter non-karda suites; the controller re-runs
full gates at merge. Also not applicable to this lane: the ask's
V-C-specific clause (eleven CALL-name compile probes in both configurations)
— V-K's ruling demands the refusal pins, which I ran. Recorded as such, not
as passed.

## New findings

None blocking. Two observations, both no-action: (a) the finding-2 residual
noted above (pre-existing `asset_at`/`count_at` diagnostic cases remain
message/line-level — a future hardening candidate, not a DoD gap under the
ruling's wording); (b) the §3 diff-range nit (above).

## Summary for the controller

V-K is merge-ready: the blocking coverage gap is closed with four real,
branch-discriminating, exact-span refusal pins that I re-derived against the
live compiler; the gates, pins, ACL, additive-only, and hygiene checks all
pass in the worktree; the report is accurate on every claim I re-derived.
