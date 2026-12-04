verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r3 MP round-2 focused re-review, fresh context)
lane: MP (pascard minting, era-clause mint views per PAS-11 amendment)
worktree: /Users/angerman/Projects/zw3rk/cabol-mp-res01, branch family/mp-res01
range re-reviewed: the single fix commit 05ebf9ef3 (child of the round-1
dossier commit 873a16178); round-1 dossier at
lode/critical-review/residual-closure-r3/mp/REVIEW.md (verdict REVISE,
one required disclosure-only fix, one optional)
date: 2026-10-08

# Scope

This is the bounded round-2 re-review of the disclosure-only fix round. I
did NOT re-adjudicate the lane's implementation (round-1 already verified
every gate and found the code ACCEPT-grade and WO-sanctioned); I verified
that the fix commit is exactly what the REVISE required, that the
corrected text states the base truth accurately against the round-1
dossier, that no behavior changed, and that the recorded suite evidence
reproduces.

# The required fix is made, and it is disclosure-only

1. **Diff shape — verified.** `git show 05ebf9ef3 --stat` → exactly two
   files: `lode/language-family/residual-closure-2026-10-05/lanes/MP-REPORT.md`
   (+80/−3 across three hunks) and `test/pascard/test_r3_mint_views.ml`
   (−3/+8, ONE hunk). The test-file hunk is entirely inside the
   `(** … *)` doc comment over `test_declared_spending_legacy_mints_refused`;
   the function body, its assertions, every other test, every fixture,
   and all of `src/` are untouched (0 src/ paths in the commit).
   `git diff 873a16178..05ebf9ef3 --stat` shows the same two files —
   the shipped code is byte-identical to what round-1 ACCEPT-graded.

2. **Evidenced-flip correction (:114-133) — accurate to the dossier.**
   The false round-1 sentence ("Declared non-minting purposes keep
   refusing — … same direction, sharper text; pinned") is replaced in
   place by a marked *(R3 fix-round correction)* that QUOTES the original
   sentence verbatim (history preserved, not silently rewritten), cites
   the round-1 dossier finding 1, and states the base truth exactly as
   round-1 measured it (finding 1 + check 13): at base `b23ed9314`,
   `purpose spending` + `require-mints-one` COMPILED (exit 0, 11159-byte
   artifact byte-identical to the undeclared spelling's) because the base
   gate (`effective_purpose … <> Some Spending → refuse`) passed a
   Spending declaration straight through — a wrong-purpose acceptance
   hole (Spending-declared source shipping a Minting-guarded validator)
   that this lane CLOSED; at HEAD the same source refuses PC-LOWER with
   the minting-law message, pinned by
   `test_declared_spending_legacy_mints_refused`, per the WO fail-closed
   law (`WO-R3-MP.md:23-24`). Every element matches the dossier.

3. **"Still refuses" bullet (:167-170) — corrected with marker.** Now
   reads "refuses with the minting-law message — *(R3 fix-round
   correction: not "still refuses" — at base this COMPILED (the
   wrong-purpose acceptance hole this lane closed) …)*". Accurate.

4. **Test doc comment (test_r3_mint_views.ml:386-397) — corrected,
   comment-only.** States the second evidenced flip per the dossier:
   base exit 0, artifact byte-identical to the undeclared spelling's,
   hole closed at HEAD with the minting-law refusal. Comment text only;
   the test's assertions were already correct (they pin HEAD's refusal).

5. **Fix-round section appended (:359-412) — round-1 text kept.** The
   section identifies itself, names the two corrected spots, repeats the
   full base measurement with `cmp`-clean-both-ways provenance
   (measured by the round-1 reviewer in a scratch base worktree), and
   explicitly records that nothing behavioral changed. I checked the
   REST of the report for stale continuity claims: the remaining
   "still refuses" occurrences (:40 datum-bound case, :103 datum-bound
   case, :270 pre-existing Minting-plan composition law) are all other,
   TRUE claims untouched by round-1; no uncorrected false claim remains.

# Suite evidence reproduced by me (this worktree, serialized)

`DUNE_CACHE=enabled direnv exec . dune test -j 1 test/pascard/` → exit 1
with EXACTLY the 3 recorded pascard base signatures, 0 NEW, none missing:

```
Error: flagship-envelope:5:native artifact and sizes.
Ran: 16 tests in: 6.41 seconds.
FAILED: Cases: 16 Tried: 16 Errors: 0 Failures: 1 Skip:  0 Todo: 0 Timeouts: 0.
Error: threshold-v2:15:v2 size and cost envelopes.
Ran: 19 tests in: 0.47 seconds.
FAILED: Cases: 19 Tried: 19 Errors: 0 Failures: 1 Skip:  0 Todo: 0 Timeouts: 0.
Error: pascard-pc03-installed-api:0:Lower and Pascard CMI digests match approved PC-03.
Ran: 3 tests in: 1.49 seconds.
FAILED: Cases: 3 Tried: 3 Errors: 0 Failures: 1 Skip:  0 Todo: 0 Timeouts: 0.
```

The mint-views suite itself (silent under `dune test` because passing
suites promote silently; run explicitly):

```
$ OUNIT_RUNNER=sequential ./_build/default/test/pascard/test_r3_mint_views.exe
............
Ran: 12 tests in: 0.01 seconds.
OK
→ EXIT=0
```

12/12 OK — matches the fix-round section's recorded re-run. (INFO: the
fix-round section's quoted dune tail is elided — it omits the stack
traces and the CMI digest dump dune actually prints, and its final
"Ran: 12 tests … OK" line is the suite's own runner output, which dune
hides for passing suites; every substantive number reproduces exactly as
above, so this is presentational, not a misstatement.)

# Optional round-1 finding 2 — NOT addressed (allowed, noted, not blocking)

`MP-REPORT.md:278-285` (uncertainty #4) still says a hybrid file
spelling a mint view BEFORE its purpose line "would dodge the eager gate
at parse and be caught at the plan gate instead (PC-LOWER, unlocated,
same direction)" — round-1 measured it refuses LOCATED at `:5:11`
(dossier finding 2, LOW, conservative direction, harmless). The fix
commit did not touch it. Round-1 marked it optional; carried forward as
a residual wording understatement for the next report touch, not a
merge blocker.

# Integrity

- HEAD is exactly 05ebf9ef3 — no commits beyond the fix (range
  b23ed9314..HEAD = 6 commits, the 5 round-1 reviewed plus the fix).
- No `Co-authored-by` / attribution trailers in any range commit
  (`git log --format='%B' b23ed9314..HEAD` grepped; `%(trailers)` empty
  on the fix commit).
- Working tree clean of tracked modifications (`git status --porcelain`
  empty).

# Verdict

The single required fix from round-1 is made exactly as specified:
disclosure-only, accurate to the dossier's base measurement, history
preserved via markers, the test comment corrected without touching
assertions, and the recorded suite evidence reproduces (12/12 mint-view
OK; exactly the 3 base signatures, 0 NEW). The optional finding 2
remains open by permission. **ACCEPT.**
