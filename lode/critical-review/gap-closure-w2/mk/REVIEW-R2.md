# LANE REVIEW (ROUND 2) — M-K (karda arithmetic: `*` / `/` / `mod`)

Lane M-K, worktree `/Users/angerman/Projects/zw3rk/cabol-mk-gap01`, branch
`family/mk-gap01`. Round 1 (dossier
`lode/critical-review/gap-closure-w2/mk/REVIEW.md`, commit `f5c8e9b86`)
verdicted REVISE. Fix round under review: `f5c8e9b86..015b9e9f9`
(2 commits: `cb676e909` code+pins, `015b9e9f9` report). Whole-lane range
`ac04a625e..015b9e9f9`. Controller rulings read verbatim in
`/Users/angerman/Projects/zw3rk/cabol/lode/language-family/gap-closure-2026-10-03/workflows/w2-revise.dwf.ts`
(M-K at the `LANES` array, line 59).

## Verdict: ACCEPT

The blocking finding is fixed exactly per the ruling and pinned by a real
test I ran; the guard's restored refusal is byte-identical to the base the
round-1 reviewer recorded; the ruling's folded-constant extension (refuse,
never `VInteger`) is implemented on both comparison sides with no bypass
path; the three record-only findings are recorded in the report as the
ruling demanded; the fix-round diff is F1-shaped, in-ACL, additive-only on
tests, trailer-free; the five locked-fixture pins and route rejections are
unchanged (re-derived by me); and every quantitative claim I re-derived
from the round-2 report held. No new findings.

## Per-finding dispositions

### F1 (BLOCKING — additive-only breach: out-of-host-domain literal bounds flipped reject→accept, undisclosed) — VERIFIED FIXED

- Guard restored: `src/karda/value_view.ml:173`
  `| T.Checked_integer_literal n when Z.fits_int n -> Ok (ALit n)`; an
  out-of-domain literal now falls to the arm at `value_view.ml:174-176` —
  the base `KARD-E2704` code (`code_not_comparison`), base message
  ("…this bound is neither"), at the literal's own span.
- Ruling's folded-constant extension implemented: new `domain_refusal`
  (`value_view.ml:230-246`) walks every `ALit` leaf of a FOLDED tree and
  refuses `KARD-E2704` at the comparison's span; `view_atom`
  (`value_view.ml:280-286`) folds both sides (`fold_arith`,
  `value_view.ml:200-214`) then checks both before constructing the only
  `Atom` in the module (`value_view.ml:286` — sole construction site,
  verified by grep). `fold_arith` has no callers outside `value_view.ml`
  (grep across `src/karda/`, zero hits), so no path lowers an
  out-of-domain constant; `emit_arith`'s `ALit` arm
  (`value_view.ml:588-594`) emits `VInteger n` only for in-domain `n`,
  and in-domain `VInteger z` prints identically to base's
  `VInt` (`src/uplc/codegen_textual.ml:213-214`:
  `VInt n -> Constant (Integer (Z.of_int n))` vs
  `VInteger z -> Constant (Integer z)`; `Z.of_int (Z.to_int n) = n`).
- Demanded pin test exists and I ran it: suite
  `host-domain narrowing pins (additive-only)`
  (`test/karda/test_kar_arith_mk.ml:560`, body `:426-477`) — the
  reviewer's exact probe with the exact base span/message (`:429-435`),
  name-bound literal at its own span (`:439`), folded overflow bound-side
  (`:449`) and read-side (`:458`), and an in-range folded control that
  compiles AND evaluates at the 2.5e15 boundary (`:467-476`).
- Ruling-demanded probe re-run by me (worktree, `dune exec karda -- check`):
  `paid >= 99999999999999999999999999999999` → **exit 1**,
  `KARD-E2704 line 3, column 22-line 3, column 54: a tx[...] view compares
  against an integer literal (or a name bound to one); this bound is
  neither` — **byte-identical** to the base `ac04a625e` output the round-1
  dossier recorded (REVIEW.md:44-47), matching code, span, message, and
  exit status character-for-character.
- Controls re-run by me (guard does not over-capture): `paid >= 5000`
  → exit 0 `ok:`; `paid >= 5000000000000 * 5000000000000` → exit 1
  (`this bound folds to the integer constant 25000000000000000000000000,
  which is outside the host integer domain…`);
  `5000000000000 * 5000000000000 * paid >= 0` → exit 1 (same refusal);
  `paid >= 5000000000000 * 500` (in-range folded) → exit 0 `ok:`;
  name-bound `bound: 99999…` → exit 1 at the literal's own span
  (`line 3, column 8-line 3, column 40`).
- Disclosed honestly now: report §2 host-domain paragraph + explicit
  round-2 disclosure ("the §2/§3 claims … were false for it",
  `MK-REPORT.md:122-133`) and §6 finding 9 (`MK-REPORT.md:397-418`).
- Additive-only reasoning for the new folded refusal: any tree containing
  `AMul`/`ADiv`/`AMod` requires the new arithmetic forms (base = parse
  error), and an out-of-domain `ALit` leaf can only come from an
  out-of-domain literal (refused in `arith_of`) or from folding
  (arithmetic). No base-accepted program can newly refuse.

### F2 (minor — existing-program artifacts alpha-drifted, not byte-identical) — WAIVED PER RULING (record only)

Ruling: "F2-F4 … record only, no code change demanded." Recorded as
report §6 finding 10 (`MK-REPORT.md:419-428`) with the mechanism (fresh
name consumed by the `ALit` let-binding; `locate` at the comparison's
span) and the merge-time implication. Waiver recorded in the report. No
code change made — matches the ruling.

### F3 (minor — line-opening `*` changed its rejection diagnostic) — WAIVED PER RULING (record only)

Recorded as §6 finding 11 (`MK-REPORT.md:429-438`). I re-ran the probe at
HEAD: `x: 5\n* 3\n` → **exit 1**,
`karda syntax line 2, column 1-line 2, column 1: expected a binding name`
— still rejected at the same position, as both the round-1 dossier and the
report's "Still rejected" claim state. Rejection preserved; asymmetry
recorded per ruling.

### F4 (minor — negative-divisor sign coverage) — WAIVED PER RULING (record only)

Recorded as §6 finding 12 (`MK-REPORT.md:439-445`) with the untested
combinations named and the identity argument. Matches the ruling; no code
change.

### F5 (observation, not a defect — static runtime zero-guard text, located via the map) — NO ACTION DEMANDED

The ruling orders only the F1 fix and F2-F4 recording; F5 was explicitly
"observation, not a defect" in round 1. Not silently dropped: nothing was
demanded, and the report's §2 documents the located-`TError` guard design
the observation described. No action needed.

## Fix-round diff hygiene (f5c8e9b86..015b9e9f9)

- Paths: `src/karda/value_view.ml`, `test/karda/test_kar_arith_mk.ml`,
  `lanes/MK-REPORT.md` — all inside the WO-M-K ACL (`src/karda/`,
  `test/karda/`, the report file). No out-of-ACL paths; no ACL amendment
  claimed or needed. `git diff --name-only f5c8e9b86..015b9e9f9` returns
  exactly these three.
- Test diff is additive-only: the only removed lines are a comment line
  replaced by its extension; every other hunk adds the new suite and its
  registration. No assertion removed or weakened.
- No attribution trailers: `git log --format='%H%n%B' f5c8e9b86..015b9e9f9
  | grep -iE 'co-authored|generated-by|assisted-by'` → no hits.
- Locked fixtures: `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  at HEAD = `e04afa5e…`, `3a8ae2ce…`, `964b9604…`, `ad279f33…`,
  `a806be07…`, each identical to the same blob at base `ac04a625e`
  (re-derived via `git show base:path | shasum`) and to the report's §4
  table.
- Route rejections (all re-run, all exit 1, recorded baselines):
  cabol `[CABOL-SYNTAX-ERROR] …:10:36`; pascard `[PASC-E2001] …:2:5`;
  adabasic `[ABAS-E2101] …:2:1`; karda byte-identical
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`;
  cardalog `CLOG-LC2-E-PARSE …:1:33-1:33: invalid character '['`.
- No push: branch `family/mk-gap01` has no upstream (`git for-each-ref`
  upstream empty); `git remote -v` empty.
- Scope creep: none — every hunk of `cb676e909` serves F1 (guard,
  folded-constant refusal, comments); `015b9e9f9` touches only the report
  (ruling-mandated honesty corrections + gate evidence).

## Report accuracy spot-checks (re-derived by me)

1. §3 round-2 "Ran: 13 tests … OK" → my run:
   `dune exec test/karda/test_kar_arith_mk.exe` → `Ran: 13 tests in: 0.29
   seconds. OK` (12 round-1 suites + the host-domain suite; count exact).
2. §4 digest table (five fixtures, before/after identical) → re-derived,
   all five match base blobs and the table (above).
3. §3 round-2 CLI probe block (reviewer probe byte-identical refusal,
   name-bound span refusal, folded refusals both sides, in-range control
   accept) → every line re-derived by my own runs (above), outputs match.
4. (Bonus) §4 route-exit table → all five re-run, match.

NOT re-derived by me: the full-tree `dune test -j 1` claim ("exactly the
pre-existing 11-case set", none karda). Same treatment as round 1: the
controller runs the serialized full suite at merge. The karda scope —
everything this lane can affect — is green under my own run, and the fix
round touches only `src/karda/value_view.ml`.

## Checks run (all by me, this session, in the lane worktree)

1. `DUNE_CACHE=enabled direnv exec . dune build -j 1` → **exit 0**.
2. `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda/` →
   **exit 0** (dune prints per-test output only on failure; log contains
   no failures).
3. `DUNE_CACHE=enabled direnv exec . dune exec
   test/karda/test_kar_arith_mk.exe` → `Ran: 13 tests in: 0.29 seconds.
   OK`, exit 0.
4. Ruling-demanded probe + controls (quoted in F1 above): 32-nines
   literal → exit 1 byte-identical base refusal; name-bound → exit 1;
   folded both sides → exit 1; in-range literal and in-range folded →
   exit 0 `ok:`.
5. COMMON-LAWS fixture pin check (digests + five route exits) — quoted
   above; all identical to base and to the recorded baselines.
6. Line-opening `*` probe → exit 1, same position as recorded.
7. Law hygiene: trailer grep clean; diff paths in-ACL; no upstream, no
   remotes; worktree porcelain clean before my dossier commit.

reviewer: GLM-5.3 (gap-closure w2 round-2, fresh context)
