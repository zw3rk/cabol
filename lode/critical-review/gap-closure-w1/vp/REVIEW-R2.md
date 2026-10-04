# V-P lane round-2 review — gap-closure W1 (pascard value/token predicates)

reviewer: GLM-5.3 (gap-closure w1 round-2, fresh context)

Worktree `cabol-vp-gap01`, branch `family/vp-gap01` (local, no upstream, no
tags). Round-1 dossier commit `edbcb88bd` (REVISE, four findings). Fix round
= the 4 commits after it: `098170f9b` (F-1), `548fa53d7` (F-3), `9df81e503`
(F-2), `1c3bcd35a` (report). Fix-round diff: 3 files, +388/−129 —
`src/pascard/value_predicates.ml` (11 hunks), `test/pascard/
test_vp_value_predicates.ml` (purely additive, 124 insertions, 0 deletions),
`VP-REPORT.md` (honesty corrections, mandated deliverable).

## Verdict: ACCEPT

Every round-1 finding is fixed correctly or waived per the controller ruling
with the waiver recorded in the report; every demanded test exists, runs
green on the fixed tree, and I re-derived its non-vacuity against the
round-1 tree myself. The fix-round diff is exactly the findings — no scope
creep, no out-of-ACL path, no weakened assertion, additive-only intact,
fixture pins and recorded route rejections unchanged. The report's
corrected claims all check out (I re-derived four quantitative claims, not
three); no second honesty failure.

## Per-finding dispositions

### F-1 (blocking — declared non-Spending purpose silently ignored on the value route) — VERIFIED FIXED

- **Code.** `effective_purpose`
  (`src/pascard/value_predicates.ml:1287-1293`) computes the source-wins
  effective purpose — declared wins, caller override only when the program
  declares none, default Spending — which is a line-for-line mirror of
  `Canonical_v2.admit_canonical_typed`'s purpose computation
  (`src/pascard/canonical_v2.ml:1515-1520`; convention DEF-H-07, exactly
  what the ruling demanded). `purpose_diagnostics`
  (`src/pascard/value_predicates.ml:1301-1310`) refuses a non-Spending
  effective purpose with located `PASC-P5-E013` at the program span, and is
  consulted on BOTH entry points: `compile_program` (:1368) and
  `check_program` (:1451) — the only entries (route dispatch at
  `canonical_v2.ml:1763` and `:1793`; all other `Value_predicates`
  references in the tree are comments or fail-closed refusal arms, e.g.
  `v2_teaching.ml:67` — no bypass).
- **Demanded test, run by me.** New case `declared purpose source-wins
  (PASC-P5-E013)` (`test/pascard/test_vp_value_predicates.ml:665-692`)
  asserts the located line-1 diagnostic, that `compile_source` yields NO
  artifacts, and a `purpose spending` control that admits and evaluates.
  Inside my full-suite run: `Ran: 12 tests … OK` (exit 0).
- **Non-vacuity, re-derived by me.** Scratch detached worktree at
  `edbcb88bd` with the new test file overlaid → `FAILED: Cases: 12 Tried:
  12 Errors: 0 Failures: 3`, this case failing as
  `declared minting purpose refuses located: expected PASC-P5-E013; got
  [warning: [BE-UPLC-STRUCT-W] …]` — i.e. round 1 silently compiled the
  Spending-gated residual, exactly the round-1 probe.
- **Round-1 CLI probe re-run by me (fresh probes, my own spellings).**
  - `pascard check /tmp/vp-r2-probe-minting.pascard` (shell 2, `purpose
    minting` + `MintsAssetAtLeast`) → `fail: …` with
    `/tmp/vp-r2-probe-minting.pascard:1:1: error: [PASC-P5-E013] v2
    canonical residuals support only Spending purpose`, exit 1.
  - `pascard compile -o …uplc …` → same located refusal, exit 1, and no
    `.uplc` file written (`ls: cannot access …: No such file or directory`).
  - Control `purpose minting` + `Context.Tx.SignedBy(…)` → `ok:`, exit 0
    (teaching route still honors the declared purpose — unchanged).
- **Note (consistent, not a finding):** source-wins means a caller
  override on a program DECLARING `purpose spending` now admits where
  round 1 refused — that is precisely `admit_canonical_typed`'s existing
  convention on the route this fix mirrors, and unobservable through the
  CLI (which passes `None`).

### F-2 (minor — symbol-level duplicate Value entries first-match-wins) — VERIFIED FIXED (reject option)

- **Code.** `value_qty` (`src/pascard/value_predicates.ml:207-397`) now
  threads outer state `(xs, cs_seen, found, matched)`: a cs match with
  `cs_seen` set rejects (:348-349); on the first cs match the inner token
  walk runs and, at the token map's end, RESUMES the outer loop on the
  symbol tail with `cs_seen = true` (:298-303) — so a second cs-identical
  entry is examined and rejects instead of the first match standing. The
  inner walk keeps rejecting a duplicate matching token name (:283-286);
  `done_k` stays bound outside both loops (:382). The `~reject` at the
  output-walk call site is the terminal validator reject
  (`output_existence_leg`, :808 → :832), so a duplicate rejects the
  validator — no accept-by-skip. The implemented law is the backend's
  verbatim documented law ("Unrelated policies in the same mint Value are
  allowed and skipped; a second entry for our own policy is rejected
  rather than merged", `src/backend/residual_sc_fragment.mli:141-143`).
- **Demanded test, run by me.** New case `duplicate Value entries reject
  at both map levels` (`test_vp_value_predicates.ml:417-449`): controls
  (single entries 5/7 accept; unrelated second policy skipped), second
  cs-identical entry rejects, duplicate tn within one map rejects, and the
  same law on the output route. Green in my 12/12 run.
- **Non-vacuity, re-derived by me.** On the round-1 tree:
  `second cs-identical entry rejects: expected failure; got
  Success(unit)` — round 1 accepted the forged duplicate, as the finding
  said.

### F-3 (minor — no negative guard on the two existence legs) — VERIFIED FIXED (extend option)

- **Code.** `output_existence_leg`'s whole walk is now wrapped
  `guard_non_negative b ~bound:quantity_term ~reject (fun () -> …)`
  (`src/pascard/value_predicates.ml:813`), hoisted once before the fix
  loop — the same guard the three sum legs already apply (:880, :973,
  :1014); literal bounds still skip the guard (check-time
  PASC-P5-E009 refusal, `guard_non_negative` :447-448). Both existence
  legs share the builder (:1220, :1244), so the lovelace twin is covered.
- **Demanded test, run by me.** New case `existence legs negative datum
  bound` (`test_vp_value_predicates.ml:455-474`): datum minimum 5 accepts /
  11 rejects (existence semantics preserved), minimum −5 rejects, and the
  lovelace twin rejects at −5. Green in my 12/12 run.
- **Non-vacuity, re-derived by me.** On the round-1 tree:
  `datum minimum -5 rejects: expected failure; got Success(unit)`.

### F-4 (minor — shells 3/4 menhir route lacks the new spellings) — WAIVED per controller ruling, waiver recorded

Ruling verbatim: "F-4: controller ruling — shells 3/4 (menhir/era route)
support is route-landing (Q-R) scope; record it as a disclosed limitation
in the report's findings section, no code change." Recorded at
`VP-REPORT.md` §6 item 6 (:303-312) with the ruling date and rationale;
`src/pascard/parser.mly` is untouched in the fix round (fix diff = 3
files, none of them the grammar) and in the whole lane. The contradicted
§2 semantics-table line is rewritten (:74-81: source-wins effective
purpose, non-Spending refuses located PASC-P5-E013) — I re-derived that
line's truth with the F-1 probes above.

## Fix-round diff audit (scope creep / laws)

- **Paths**: fix round touches only `src/pascard/value_predicates.ml`,
  `test/pascard/test_vp_value_predicates.ml`, `VP-REPORT.md` — all inside
  WO-ACL (src/pascard/, test/pascard/, report path); report edits are the
  mandated honesty corrections. Whole-lane diff (`0de2afb39..HEAD`, 16
  files) likewise: 13 × `src/pascard/`, 2 × `test/pascard/`, 2 × `lode/`
  (report + the round-1 reviewer's own dossier). No `corpus-idiomatic/`,
  no `examples/corpus-idiomatic/`, no `test/family/locked_fc01/`, no
  `flake.nix`, no ledger files. PASS.
- **No weakened assertions**: the test-file diff is 124 insertions, 0
  deletions — three new cases plus their suite registrations; the nine
  round-1 cases are byte-untouched. `test/pascard/dune` untouched this
  round. PASS.
- **Additive-only / behavior**: ledger-legal Values (unique map keys)
  behave identically — pinned by the new controls (single entries 5/7
  accept, unrelated policy skipped) and the unchanged round-1 cases, all
  green.
- **Commits**: 4 plain messages, author `Moritz Angermann
  <moritz.angermann@gmail.com>` throughout; `grep -iE
  "co-authored-by|generated-by|assisted-by"` over the full range body →
  no matches. Branch has no upstream, no tags. PASS.
- **Hunk-level audit**: the 11 `value_predicates.ml` hunks map one-to-one
  onto F-2 (header comment + the five `value_qty` hunks), F-3 (guard
  comment + the two existence-leg hunks), F-1 (effective_purpose /
  purpose_diagnostics hunk). Nothing else. PASS.

## Checks run (this review, in the lane worktree unless noted)

1. **Build gate** — `DUNE_CACHE=enabled direnv exec . dune build -j 1` →
   `BUILD_EXIT=0`. PASS.
2. **Lane suite (ruling-demanded tests inside)** —
   `DUNE_CACHE=enabled direnv exec . dune exec -j 1
   test/pascard/test_vp_value_predicates.exe` →
   `Ran: 12 tests in: 1.72 seconds. / OK`, exit 0. PASS.
3. **F-1 CLI probes** — check / compile / control as quoted in F-1 above;
   compile writes no artifact. PASS.
4. **Language-scoped suite** — `DUNE_CACHE=enabled direnv exec . dune
   test -j 1 ./test/pascard --force` → exit 1; 56 `Ran:` lines, 53 `OK`,
   exactly three failures: `flagship-envelope:5:native artifact and
   sizes`, `threshold-v2:15:v2 size and cost envelopes`,
   `pascard-pc03-installed-api:0:Lower and Pascard CMI digests match
   approved PC-03` — the identical three the round-1 reviewer verified
   failing at base `0de2afb39` (report §3's claim re-derived). PASS with
   pre-existing failures only.
5. **Fixture pin check (COMMON-LAWS)** —
   `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`:
   `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c
   …cabol`, `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196
   …pascard`, `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52f00fab57f8e8f281f649d9
   …abas`, `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153
   …karda`, `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5
   …clog` — all five identical to the report §4 and the round-1 record.
   Route exits (each captured plainly, exit code of the dune exec
   command): `cabol parse`=1, `pascard parse`=1
   (`…pascard:2:5: error: [PASC-E2001] syntax error near unexpected
   token…`), `adabasic parse`=1 (`[ABAS-E2101] TARGET requires a dotted
   target name`), `karda check`=1 (syntax line 1, column 1), `cardalog
   check`=1 (`CLOG-LC2-E-PARSE … invalid character '['`) — all five
   unchanged with the recorded baseline diagnostics. PASS.
6. **Non-vacuity (scratch, /tmp/vp-r1-scratch, removed after)** — `git
   worktree add --detach … edbcb88bd`, overlaid the new test file, built
   (`BUILD_EXIT=0`), ran → `Ran: 12 tests in: 0.63 seconds. / FAILED:
   Cases: 12 Tried: 12 Errors: 0 Failures: 3` — exactly the three new
   cases, each with the round-1 behavior quoted under F-1/F-2/F-3.
   Scratch worktree removed; lane tree clean. PASS.
7. **Report honesty spot-checks** — four quantitative claims re-derived:
   (a) §3 "12 cases … OK 12/12" (check 2); (b) §3 scoped "56 ran / 53 OK
   / 3 FAILED, the identical three" (check 4); (c) §4 five digests + five
   route exits (check 5); (d) §3 non-vacuity "Cases: 12 Tried: 12 …
   Failures: 3, exactly the three new cases" (check 6). All four true.
   §2's corrected purpose paragraph re-derived true via the F-1 probes.
   PASS.

Not run: the round-1 full-project `dune test -j 1 --force` — the report
explicitly marks it standing-not-re-run this round, scoped it out of the
round-2 brief, and the controller runs the full suite serialized at merge;
the round-1 record plus its at-base verification remains the standing
evidence. The V-C-specific instruction in my brief (eleven CALL-name
compile probes in both configurations) is V-C-lane boilerplate — V-P has
no CALL-name surface; its analogue (the three ruling-demanded tests plus
CLI purpose probes, both configurations of concern: check and compile)
was run and passes.

## New findings

None. The fix round did exactly what the rulings demanded, nothing more.
