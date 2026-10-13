verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r4 census-class lane review, fresh context)

Scope: lane R4RI (reference-input access census class), worktree
`/Users/angerman/Projects/zw3rk/cabol-r4ri-res01`, branch
`family/r4ri-res01`. Lane side = `e582c2e00..7ce6963e5` (5 commits:
a8f8f5506 cabol probes, f04a401be + 033e3706f karda views/fold,
57d40682a 26-unit census records, 7ce6963e5 report+dispositions) plus the
lane's post-merge report commit 5c1531e11 and the lane side of merge
81fc24223 (landing parent a0cb5da33 = upstream, not under review).
Dimensions: A law compliance, B outcome honesty, C re-base fidelity,
D report + register. Everything load-bearing was re-derived or re-run by
me this session in this worktree (commands and tails below). The one gate
I did NOT run end-to-end is the full `dune test -j 1 --force` failure-set
capture; it is reported as not run and was instead cross-checked against
the lane's logs (item C4).

# Summary of the verdict

The lane is honest and complete on all four dimensions. The census is
reproducible to the bullet (seed 122/26 exact under gap_census.py's own
semantics; all 135 committed record bullets are verbatim quotes of base
bullets at correct per-language indexes; the 10 exclusions all carry
named, correct reasons). Both ships are real, additive, substrate-reusing
surface with genuine value-level tests that I re-ran and re-probed at the
public routes. The re-base preserved both sides byte-exactly outside the
four auto-merged overlap files, and inside them both sides' content is
present and semantically intact. Every report claim I checked matched the
tree or the logs. Five findings, all nits/observations — none revise-grade.

# A. Law compliance — PASS

1. ACL: the lane diff (`git diff --name-status e582c2e00..7ce6963e5`)
   is exactly 65 files: 26 units' LIMITATIONS.md + VERIFICATION.md (52,
   the WO's "derived rows' … LIMITATIONS/VERIFICATION"), the lane report
   + dispositions (2), and 11 code files all inside the WO ACL
   (src/cps/transform.ml, src/cps/transform_v3_helpers.ml{i} = cabol
   substrate src/cps/; src/karda/{typed,typed.mli,value_view,audit_plan}.ml
   = src/<lang>/; test/karda/{installed_api_baseline.json,
   test_karda_validity_upper.ml,test_value_views.ml} = test/<lang>/;
   test/test_call_cps.ml = named in ACL). Nothing else.
2. Zero artifact bytes moved: the corpus part of the diff is 0 deleted
   lines, 1695 added (verified `git show --stat 57d40682a` = "52 files
   changed, 1695 insertions(+)"; pure append). No .cabol/.pascard/.abas/
   .karda/.clog file appears in the lane diff, so accepted-row artifacts
   are byte-frozen by construction.
3. Controller-only paths untouched: no coverage.jsonl/STATUS.md/
   migration-ledger/locked_fc01/flake.nix/style-guide path in the lane
   diff. The 20 changed lines under corpus-idiomatic/ across the whole
   merge range are the LANDING's (cabol fixture pin e04afa5e→8d249a7e +
   phase8 digest, `git diff 81fc24223^2 5c1531e11 -- corpus-idiomatic/` =
   empty — the lane contributed nothing there).
4. No attribution trailers on any lane-side commit (checked a8f8f5506,
   f04a401be, 033e3706f, 57d40682a, 7ce6963e5, 81fc24223, 5c1531e11 via
   `git cat-file commit` + `%(trailers)`); plain user identity throughout.
5. Never pushed: the worktree has no remotes at all (`git remote -v`
   empty).
6. Pinned-test changes are exactly the two disclosed capability flips:
   test/karda/installed_api_baseline.json re-pins only typed.mli's digest
   81e6f5a3… → fa64b52f39b9a8351791f3a2b078f60b (the report §3b names this
   exact digest — surface-keeping re-pin); test_karda_validity_upper.ml
   extends the KARD-E2700 sanctioned-domains assertion string with
   `reference_inputs` — assertion strength unchanged (still pins code +
   full list; the same edit prior domain landings made). No refusal pin
   was touched.
7. Locked fixtures (run this session, merged tree):
   `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` →
   cabol = 8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5
   (the LANDED pin, matches test/family/locked_fc01/manifest.json:15);
   pascard 3a8ae2ce…, abas 964b9604…, karda ad279f33…, clog a806be07… —
   the four non-cabol pins byte-identical to the report's §6c list.
   Five route exits, recorded shape (`dune exec <bin> -- <verb> …`):
   cabol parse 0, pascard parse 0, adabasic parse 0, karda check 0,
   cardalog check 0.

# B. Outcome honesty — PASS

1. Census re-derivation (far beyond the >= 8-row sample): I replicated
   gap_census.py's exact semantics (per-line bullets, IGNORECASE,
   BULLET_RE `^-\s` per scripts/test/family/gap_census.py:82-99, patterns
   at :69-70) over all 154 LIMITATIONS.md at base e582c2e00:
   **seed = 122 bullets / 26 units — exact match to report §2.** My
   4-spelling loose sweep (reference_inputs/reference-inputs/RefInput/
   ref-input) finds 16 seed-negative rows, all present in the report's
   IN/OUT lists with identical per-language indexes. The report's 23-row
   loose sweep necessarily used broader spellings; I read all 7 delta
   rows in full at base (CU-161 cabol #2 findReferenceInputByCS, CU-161
   karda #2 referenceInputs, CU-161 karda #6 positional traversals,
   CU-226 pascard #7 "singleton ref input", CU-053 adabasic #3 utxo_ref,
   CU-060 karda #7 host-side scaffolding, CU-157 pascard #8 dead-code
   disclosure) — every one exists and every adjudication is correct
   under the R4P3 subject test (the reference-input form itself a named
   blocked form), with the 10 OUT reasons all true. Arithmetic closes:
   seed per-language {cabol 22, pascard 24, adabasic 30, karda 17,
   cardalog 29} + the 13 INs by language {+1,+3,+1,+7,+1} = the table
   {23,27,31,24,30} = 135. The committed per-unit records counted
   mechanically: 26 units, 135 bullets, per-language exactly the table;
   and all 135 record bullets equal the base bullet at the claimed
   (language, index) verbatim (0 mismatches).
2. Value-level tests re-run:
   - `DUNE_CACHE=enabled direnv exec . dune exec -j 1 test/test_call_cps.exe`
     → "Ran: 259 tests in: 0.60 seconds. OK" (exit 0). The report's 258
     was at lane HEAD; the landing added test_sp_samples_pass_purpose_
     validation — 258+1 is consistent.
   - `dune exec -j 1 test/karda/test_value_views.exe` → "Ran: 14 tests
     in: 0.25 seconds. OK" (exit 0).
   - `dune runtest -j 1 --force test/karda` → exit 0, 85 suites, 85 OK,
     0 failures.
   The tests are genuinely value-level: test/test_call_cps.ml:13213-13494
   builds real-shaped UPLC TxInInfo/TxOut/TxInfo data (field 1 = the
   reference-input side), lowers through compile_from_cps and evaluates
   with Tc_eval; negatives include a pubkey credential at the SAME hash
   bytes never counting at the script probe (typed tag equality,
   :13429-13443) and the OCCURS-bounded scan (:13445-13457); usage
   refusals located at 18:8 (:13459-13494). Karda
   test/karda/test_value_views.ml pins count/lovelace/asset exact+short,
   foreign-party, empty side, the token SPENT in `inputs NOT satisfying
   the reference read, the party-less fold at another party, and the
   located KARD-E2700 naming `reference_inputs`.
3. Surface probes (probe programs under /tmp, routes this session):
   - cabol accept: `dune exec cabol -- parse` exit 0; `-- cps` exit 0;
     `-- compile` exit 0 ("Wrote /tmp/r4ri-rev/probe.uplc").
   - cabol located refusal (`-- compile` on a USING misuse): exit 1,
     "CPS transformation error: /tmp/r4ri-rev/probe-bad.cabol:16:8:
     count-tx-reference-inputs takes no USING params and requires a
     RETURNING variable".
   - karda accept (`dune exec karda -- check`, count_at + party-less
     asset views): exit 0.
   - karda located refusal (datum_tag_at on the new domain): exit 1,
     "KARD-E2700 line 2, column 28-line 2, column 40: unknown
     checked-view key `datum_tag_at` for `reference_inputs`; sanctioned
     keys are `lovelace_at`, `asset_at`, `count_at`, `asset` …".
4. Recorded postures (pascard 27 / adabasic 31 / cardalog 30 bullets)
   name the exact missing form + unblocking condition (report §4 +
   per-unit records; CU-052's read in full — all five terminals
   verbatim). Grounds verified factual this session:
   - pascard: src/kernel/sc_fixture.ml:336 hard-codes `empty_list` at
     TxInfo field 1 ("1 ref inputs" comment) of data_txinfo_stub
     (:277); src/kernel/ is outside the WO ACL; value_predicates.ml has
     exactly three TxInfo walks (outputs_list :437, mint_value :443,
     inputs_list :447 merged-tree numbering) — no reference-input walk.
   - adabasic: ABA-08 register row exists
     (sections/adabasic.md:145).
   - cardalog: zero `reference_input` matches in
     src/cardalog/cardano_relations.ml.
5. Dispositions: R4RI-dispositions.json is valid JSON, 7 rows, all
   `recorded-gap`, all five contract fields present, all 7 unit_ids
   have exactly one karda row in corpus-idiomatic/…/coverage.jsonl.
   No `accepted` flips (so no flip route evidence owed); note
   refreshes carry real blockers — I re-ran all 7 routes:
   CU-043 exit 1 KARD-E2826 "unknown datum key `marketOpen`"; CU-052/
   CU-060/CU-115/CU-160/CU-161/CU-226 exit 1 KARD-E2832 "this artifact
   applies none" — exactly the recorded diagnostics.

# C. Re-base fidelity — PASS

1. Merge structure: 81fc24223 parents 7ce6963e5 (lane) + a0cb5da33
   (landing); merge-base e582c2e00. Outside the four overlap files the
   merge carries EACH side byte-exactly (per-file patch comparison:
   `git diff 81fc24223^2 81fc24223` ≡ `git diff e582c2e00 7ce6963e5`
   for all 65 files except the four; symmetrically for the landing
   side). The four exceptions are exactly the report's four overlap
   files (src/cps/transform.ml, src/cps/transform_v3_helpers.ml,
   src/karda/value_view.ml, test/test_call_cps.ml) — consistent with
   the report's "no textual conflicts, four overlap files auto-merged".
2. Both sides' content verified present in the merged tree: landing
   markers (is_r1 ctx / lowering_purpose ctx ×2 in transform_v3_
   helpers.ml; unwrap_with / has_data_children in transform.ml;
   TAG SPENDING ×5, SCRIPT-PURPOSE, test_sp_samples_pass_purpose_
   validation in test_call_cps.ml; ledger_context with script_purpose =
   Any_purpose + its two lookup uses in value_view.ml:126,1420,1469)
   and lane markers (count_reference_inputs_lookup :1806,
   count_reference_inputs_at_script_lookup :1889, dispatch entries
   :4276-4277, View_reference_inputs/View_reference_asset arms, 15 r4ri
   test references). Read value_view.ml both-sides: the lane's
   `anywhere_asset_step` refactor preserves the outputs path's exact
   prior residual — txout_flds_of_head ~is_input:false at
   src/karda/value_view.ml:498 emits precisely the old
   `unpack_constr_fields head out_flds (continue out_flds)` with the
   same fresh-var name ("vv_any_oflds"), as the report claims.
3. Report's dated re-base section (§8, dated 2026-10-13, commit
   5c1531e11) documents the merge (conflicts: none textual; four
   overlap files audited both-parents) and every gate re-run on the
   MERGED tree — present and accurate.
4. Gates I re-ran on the merged tree this session:
   - build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` exit 0.
   - sweep: `python3 scripts/test/family/route_sweep.py --langs cabol
     --out /tmp/r4ri-rev/sweep-cabol.jsonl` → "sweep: 154 rows HOLD 154
     IMPROVE 0 REGRESS 0", exit 0 — matches the report's re-base table.
   - driver discrimination (d2/d3 contention class):
     `dune runtest -j 1 --force test/family_driver/` solo at load
     7.61/8.44/12.72 → exit 0, "Ran: 50 tests … OK / Ran: 27 tests …
     OK" — the class does not reproduce un-contended, independently
     confirming the lane's quiet-window discrimination.
   - five route exits + fixture pins (A7 above).
   NOT RUN by me: the full `dune test -j 1 --force` failure-set capture
   (heavyweight; host contended per AGENTS.md serialization law).
   Cross-checked instead against the lane's logs, which are internally
   consistent: /tmp/r4ri-rebase-fulltest-run1.log contains exactly the
   14 still-failing base signatures, ABSENT adabasic-installed-api:
   {0,1,8} and pascard-pc03-installed-api:0 (the 4 upstream-fixed
   landing improvements — absence is a PASS per this wave's review
   law), reg-c07-lexer-columns:15 present (in the 18-record), driver-d2
   ×30 + d3 ×14 distinct identities, all "route exceeded 1.000
   seconds" timing aborts; /tmp/r4ri-rebase-driver-rerun2.log shows
   58+50+27 OK, DRIVER_RERUN2_EXIT:0. Pre-rebase
   /tmp/r4ri-fulltest-run1.log: exactly 18 non-driver signatures + 10
   d2 identities; /tmp/r4ri-d2-rerun.log "Ran: 27 tests … OK". The
   base record (base-test-failures.txt) is the 18-signature record
   including the reg-c07:15 controller ruling.
5. Report §3a line citations verified exact at lane HEAD 7ce6963e5:
   count_reference_inputs_lookup :1795, at-script :1878, bounded
   variant at :1130 (report "1125-1199"), unbounded :1687, dispatch
   transform.ml:2870/2888/4215-4217. (They shift by ~11 lines in the
   merged tree; expected two-parent drift, not an error.)

# D. Report + register — PASS

1. Claims vs diff: 26 units / 52 files / +1695 −0 (exact); 135 bullets
   with the per-language table (exact); 7 dispositions with the units
   named (exact); digest fa64b52f… (exact); "no IMPROVE (expected — no
   corpus artifact was rewritten)" (my sweep: HOLD 154/IMPROVE 0).
2. Admitted limitations (§7 items 1-6) are true and scoped — I verified
   each: the 122/135 vs 126 bracket with adjudications; no accepted
   flips anywhere; the karda reference-side DATUM gap genuinely stands
   (my probe: datum_tag_at on `reference_inputs` refuses KARD-E2700);
   the fixture-ACL boundary for pascard/adabasic (verified in C/B4);
   the structural-pin disclosure for the cabol probes; host
   contention. No hidden limitation found — nothing in the diff
   contradicts any report claim.
3. REGISTER PROPOSAL present (report §8) with verbatim-ready rule text,
   DO examples and DON'T counter-examples. **This lane drafted: CBL-42**
   (cabol reference-input census probes — count-before-read on the read
   side, typed at-script credential equality) **and KRD-30** (karda
   `reference_inputs` checked views — count_at/lovelace_at/asset_at +
   party-less asset fold; explicitly amends KRD-15(5)/(6)). The lane
   takes NO new pascard/adabasic/cardalog rows (terminal = existing
   PAS-15(6)/(8), ABA-08/ABA-25, CLG-15 gap rows). The claimed
   tail-checks exist: CBL-41 ×5, PAS-26 ×5, ABA-36 ×3, KRD-29 ×5,
   CLG-28 ×5 in the sections files.

# Findings (numbered, with severity)

1. (nit, citation) R4RI-REPORT.md §4 cites "the outputs_list/inputs_list/
   mint_value projections at :1666-1684" of src/pascard/
   value_predicates.ml — those functions live at :553-562 at both lane
   HEAD 7ce6963e5 and the merged tree; :1666-1684 is the chaining/
   leg_of_predicate region that consumes them. The substantive claim
   (no reference-input walk exists) is verified true.
2. (nit, count drift) R4RI-REPORT.md §3b "all 80 karda suites green" —
   the merged tree has 85 karda test executables (my forced fresh run:
   85/85 OK, exit 0). No failures either way; the landing added suites.
3. (nit, formatting) R4RI-REPORT.md has two sections numbered "## 8."
   (REGISTER PROPOSAL and the Re-base section appended by 5c1531e11).
4. (observation, pre-existing) the `cabol cps` verb surfaces the located
   transform refusal as an uncaught exception (exit 2, message lost);
   the located diagnostic prints correctly through the `cabol compile`
   route (exit 1, file:16:8). The lane touched no CLI code; behavior is
   inherited. Not a lane defect; noting for the controller's backlog if
   the cps verb's error path ever matters.
5. (note, enumeration completeness) §2's loose-spelling list names four
   spellings (reference_inputs, reference-inputs, RefInput, ref-input)
   but the 23-row sweep clearly also matched broader spellings
   (referenceInputs, findReferenceInputByCS, "ref input", utxo_ref,
   signer_ref_input) — I verified all delta rows real and correctly
   adjudicated, so the faithful-135 result stands; the enumeration is
   just not the full trigger list.

# What would have broken this, and did not

A forced flip or weakened assertion: none (zero artifact bytes; the only
two pinned-test edits are the disclosed digest re-pin and the sanctioned-
list extension, both strength-keeping). A census padded or trimmed to hit
126: no — the seed is exact and the committed 135 are verbatim base
quotes. A merge that silently dropped a side: no — both parents' content
verified present, and the four overlap files are the only places the
merge differs from each side's pure patch. Gates on the old base: no —
§8's gates are all on the merged tree, and my re-runs reproduce them.
An unshippable ship: no — both new forms accept and refuse located at
their public routes this session.

Evidence for this review: all commands and tails above, run in
/Users/angerman/Projects/zw3rk/cabol-r4ri-res01 at 5c1531e11 on
2026-10-13; probe programs and logs under /tmp/r4ri-rev/; the lane's own
evidence files (verified present and consistent) under /tmp/r4ri-*.
