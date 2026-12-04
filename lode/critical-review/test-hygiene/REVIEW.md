# Independent review r1 of lane 60 (257316527..cafbfbc54)

Reviewer: Claude Fable (subagent), the campaign reviewer by user decision 2026-11-09. Date 2026-11-10. Verbatim. Probes: scratchpad takeover/hygiene/review-r1/.

Reviewer: Claude Fable (subagent), lane 60 review r1, 2026-11-10

Scope: `git diff 257316527 cafbfbc54` in /Users/angerman/Projects/zw3rk/cabol-test-hygiene (27 files). Read-only; probes under `.../hygiene/review-r1/`. HEAD exe: worktree `_build/default/src/cabol.exe` (dune confirmed up to date against cafbfbc54 sources). MAIN exe: `baseline-r17-wt` (src identical to 257316527, `git diff --stat 10a9b1a18 257316527 -- src/` empty).

**Verdict: ACCEPT** (no blocking findings).

**1. P4 switch safety.** `src/common/check_policy.ml:132-133` is the only read (`Sys.getenv_opt ... = Some "1"`); `src/cps/transform.ml:9250` binds it once per preamble, used at :9488/:9546/:9665. The `else` arms are textually the main lowering; the `then` arms match `333fe80be^` structurally (same primop chain, binders, `TIf`/`TError` messages, `CURRENT-POLICY-ID` bound to the roundtrip value). Spot check, 8 programs (3 minting, 2 certifying, 3 proposing) at default and -O1: unset vs MAIN 16/16 byte-identical; `=true` and `=0` identical to unset 16/16; `=1` changes bytes 16/16. CBL38_r7 (pre-P4 base 88ab611f4) 19/19 with the switch set confirms the restored minting bytes.

**2. Assertion strength.** No weakening found. Every `skip_if` on a missing base is gone (CBL41, CBL41b, CBL42, CBL45, CBL62 matrix/table, CBL77, flows, lift); CBL41 `check_refuse` previously *silently passed* with L40 unset (`None -> ()`), now fails closed. CBL45 fail-closed verified: `CABOL_REF_DIR=<empty>` gives 18 Errors, 0 Skip, message naming `make reference-exes`. Switches are applied only to the HEAD side of `Identical`/`assert_same_outcome`/`ibytes` byte comparisons; refusal pins, base sides, `rules_on`, eval-parity and expected values are untouched (r7:470-479, r8:770-780, r9/r10 same, CBL38 :176-181, homonyms :906-908, matrix :7155-7166). No expected value changed.

**3. Pins.** Checked against suite headers and lane reviews:
- CBL41b R4 `296e470ee`: exactly the documented oracle (`cabol-loop-boundaries/REVIEW-R2.md:79` "R4 = l41-296e470ee"). Justified.
- CBL42 L41 `3b46a4858`: lane-42 R7/R8 cells were pinned against MAINX = `l41-a92a71e7d` (commit 6320f6f6e message); `git diff a92a71e7d 3b46a4858 -- src/` is empty, so the pin is src-identical to the documented oracle. Justified; `79544b4e3` was only the round-1 L41.
- CBL41b BASE3 `2eca8c67b`: not documented anywhere; the lane-41 reviews name BASE3 = `l39-9f2f437af` (REVIEW.md:5, REVIEW-R2.md:79), a lane-39 branch commit with different src. I built 9f2f437af in the probe dir: CBL41b passes 52/52 with either exe, so outcomes are unaffected, but the pin is experiment-chosen (nonblocking note 1).
- Others: binder-scope 0a2b269ac (was the hardcoded path), CBL45 3b46a4858 (= f38025d8b^), L37F 5a5cb013e (unknown_is_main.ml:529), L38 88ab611f4 (header), L40 28097b952 (REVIEW-R2 N10), CBL41 BASE3 02e6dc552 (R13 worktree), CBL59 859baa83d (= lane-59 merge-base), CBL77 88ab611f4 (= L36F per totality-precision reviews). Homonyms 618f03406 is corroborated only by the 36/36 switched byte-identity run.

**4. Base record.** Reran standalone from the dune cwd: CPS producer seams 18/18, flagship-envelope 16/16, blaster_theorem_keywords 7/7. All 8 removed entries pass; kept entries unchanged.

**5. l4 probe.** `mkdir 0o700` then `chmod 0o755`; runner checks `st_perm land 0o777 <> 0o700` (l4_public_route_runner.ml:511). Still a wrong-mode workspace, now umask-independent; 13/13 under umask 077 and 022.

**6. PC-03 re-pin.** `ocamlobjinfo` on the built `cabol_pascard__Pascard.cmi`: `bc0b4ec14dfa61189fb02c6cf887f54f`, Surface_bridge unchanged `24c801bb...`. Caused by the `.mli` addition; justified, matches the file's lane-57 precedent.

**7. Builder.** Paths confined to `$REF_ROOT/<commit>` (case guard + hex check); `rm -rf` only for a commit-named dir without a built exe; builds bounded (`-j 1`, `timeout 3600` each, `14400` overall from make); idempotent. Safe.

**Nonblocking notes**
1. Cite pin provenance in `info_of_pin` (R4 ← REVIEW-R2.md, L41 ← MAINX a92a71e7d, BASE3 ← documented l39-9f2f437af or state why 2eca8c67b stands).
2. Comments claiming the four switches are "the only post-base codegen deltas" overclaim: switched HEAD vs 859baa83d differs on every certifying/proposing program I tried (e.g. conway_dao_propose 20627 vs 28686 B); true only for the cells' shapes.
3. Most suites call `Ref_exe.resolve` at module init, so a missing reference aborts before HEAD pins run (CBL45's per-cell resolution is the better shape).
4. USAGE.md:1439 lists only the four round-1 env overrides; the table has 17. Stale `~/.cache/cabol-ref/79544b4e3` is not a pin.
5. r8-r10 hook/classifier checks run on the switched HEAD output for `Identical` cells; the Identical cells I inspected have `hook = ""`, so no effect today.
