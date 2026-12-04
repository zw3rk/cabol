# D-L lane review — cardalog output-datum / continuation reads (gap-closure W2, round 1)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-dl-gap01`, branch `family/dl-gap01`,
diff range `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD` (4 commits:
d8f66a4d8, 2d9763a5e, 1541b9212, 48ce66a58). Reviewed against COMMON-LAWS.md,
WO-D-L.md, and DL-REPORT.md.

## Verdict: REVISE

The lane's core semantics — the three checked datum-read relations, their
fail-closed read behavior, the concrete-value test evidence, and the law
discipline (ACL, fixture pins, additive-only, no trailers, no push) — are
sound and honestly reported. One blocking defect: the CLOG-E2632
"more datum rows than outputs for a party" fixture check is
**order-dependent** (a party's datum rows are only counted per contiguous
run, never summed across the fixture list), so the invariant the report
states unconditionally is not actually upheld. It is fixable in a few lines
and is not concealed (the report discusses this exact walk's history in
§6.5 but misses the residual order-dependence), hence REVISE, not REJECT.

## Findings

1. **[blocking] CLOG-E2632 walk is order-dependent — the stated
   fail-closed fixture invariant does not hold for interleaved fixtures.**
   `src/cardalog/cardano_relations.ml:807-823` (`per_party` inside
   `datum_fixture_rows`): when the walk reaches a row of a different party
   it closes out the current party (`per_party party datum_count []`) and
   restarts the *same* party from zero if it reappears later; per-party
   totals are never accumulated across runs. `validated` preserves input
   order (`List.rev acc`), so with party `aaa` having one output and two
   datum rows split by `bbb`'s row — `[(aaa,0,..), (bbb,0,..), (aaa,1,..)]`
   — each aaa run counts 1 ≤ 1 and the fixture is **accepted**, while the
   identical grouped fixture `[(aaa,0,..), (aaa,1,..), (bbb,0,..)]` is
   correctly rejected with CLOG-E2632. Verified two ways:
   (i) verbatim replication of the walk logic (only `Pub_key_hash.equal`
   → structural string equality, `Z` → int arithmetic) run in the env
   toplevel:
   `RESULT interleaved (aaa: 1 output, 2 datum rows split by bbb) = OK`
   `RESULT grouped control (identical rows, aaa contiguous) = E2632-REJECTED`
   (an end-to-end reproduction through `analyze_source` in a toplevel was
   blocked by the environment — `dune utop` pipe mode mishandles list
   literals, and `#load` of `cabol_common.cma` fails on a C-stub dlopen
   ABI error — so the replication plus the code trace above is the
   evidence); (ii) the committed test exercises only the contiguous shape
   (`test/cardalog/test_output_datum_relations.ml:559-563`). The report
   claims the law unconditionally (DL-REPORT.md §2, "more datum rows than
   outputs for a party CLOG-E2632 (an output carries at most one datum)")
   and the commit message repeats it. Consequence of the hole: an API
   caller can model an impossible chain state (two datums on one output)
   without the promised located diagnostic. Fix: aggregate datum counts
   per party first (order-insensitive fold), then compare against
   `party_output_count`; add the interleaved ordering as a test case.

2. **[minor] `validate_datum_read_goals` walks only rule bodies, not
   queries.** `src/cardalog/cardano_relations.ml:882-915`, filter at :911
   (`Checked.Rule rule -> Some rule.body`; `Query` → `None`). A negative
   tag/index literal in a Query-statement goal of a datum field read skips
   the located CLOG-E2633/E2634 diagnostic. Execution still fails closed
   (fixtures reject negative tags at E2628, so a negative key matches no
   row), so this is a diagnostic-coverage gap, not a soundness gap.

3. **[minor] Malformed-fixture diagnostics lose their span when only the
   field-read relations are declared.** `src/cardalog/cardano_relations.ml:1281-1285`:
   the `datum_fixture_rows` span is taken from `registry.output_datum`'s
   declaration, falling back to `default_span` when a module declares only
   `tx_output_datum_integer`/`_bytes`; E2628-E2635 then point at the
   default span rather than the declared datum-family relation. (Still
   better than the V-L precedent, which uses `default_span` unconditionally
   for asset fixtures.) Diagnostic-quality nit.

4. **[minor, not the lane's] CU-057-fluidswaps cardalog baseline is stale
   by one line.** Recorded: `114:29`
   (`examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/VERIFICATION.md`,
   cardalog section); the current artifact + the lane-built binary give
   `CLOG-LC2-E-PARSE ... CU-057-fluidswaps.clog:115:29-115:29: invalid
   character '['` (exit 1, same mechanical state). The artifact bytes were
   last touched by campaign W7 commits (`0851e64b7`, `0a6db8879`) and the
   lane touches no parser and no `examples/` path, so this predates the
   lane entirely — a controller-side record-refresh candidate, flagged
   here for awareness only.

5. **[note, no action] Reserved-name family growth.** Adding
   `tx_output_datum{,_integer,_bytes}` to `reserved_kind`
   (`src/cardalog/cardano_relations.ml:202-205`) means a hypothetical
   pre-existing user-defined predicate with one of those exact names would
   now reject with CLOG-E2508. This is the established campaign pattern
   (V-L did the same for `tx_output_value` etc.; the mli comment recording
   that precedent is at the base commit) and is additive in the campaign's
   sense; recorded here so the merge decision sees it.

## Positive verifications (checks run this review)

- **ACL / law compliance — PASS.** `git diff --stat ac04a625e..HEAD`:
  exactly 7 files — `src/cardalog/{cardano_relations.ml,.mli,reference_runtime.ml}`,
  `test/cardalog/{test_output_datum_relations.ml (new), dune, test_ox_h11_installed_client.ml}`,
  and `lanes/DL-REPORT.md`. All inside WO-ACL ∪ the report file; no
  ledger/corpus/flake/locked-fc01 path touched; no out-of-WO ACL
  amendments exist or are needed. No attribution trailers in the four
  commits (`git log --format=fuller` + grep for co-authored-by/
  generated-by/assisted-by → none). No push: the worktree has **no
  remotes** and no upstream config for the branch. Report exists and
  follows the COMMON-LAWS §return-contract order (all 7 sections).
- **Fixture pin — PASS.** `shasum -a 256` of the five locked fixtures now
  vs `git show ac04a625e:<path>` — identical digests
  (`e04afa5e…clog a806be07…`; all five match base byte-for-byte, and match
  the report's recorded digests). Five route commands via
  `DUNE_CACHE=enabled direnv exec . dune exec -- <lang> <verb> <fixture>`:
  `cabol parse` exit 1; `pascard parse` exit 1 (PASC-E2001 at 2:5);
  `adabasic parse` exit 1 (ABAS-E2101 at 2:1); `karda check` exit 1
  (syntax line 1, column 1: unexpected character); `cardalog check` exit 1
  (CLOG-LC2-E-PARSE …:1:33-1:33: invalid character '[') — the recorded
  pre-lock baseline, unchanged.
- **Additive-only / corpus spot-check — PASS.** Zero grammar/parser
  changes in the diff (no `syntax.ml`/parse-table edits; all new surface
  is reserved `pred` declarations + goals on the existing checkable
   surface). Six cardalog corpus artifacts run read-only from the
  controller corpus with the lane-built binary, exit 1
  CLOG-LC2-E-PARSE each: CU-017 (14:59 ✓), CU-026 (109:59 ✓), CU-116
  (121:57 ✓), CU-146 (149:49 ✓), CU-061 (98:44 ✓) match their
  VERIFICATION.md baselines exactly; CU-057 differs by one line (finding 4,
  pre-lane). No positional renumbering: `relation_kind` constructors are
  appended, records gain named fields, `analyze_source` gains an optional
  labeled argument.
- **Lane-scoped tests — PASS.** `DUNE_CACHE=enabled direnv exec . dune
  test -j 1 test/cardalog --force` → exit 0 (all targets, forced re-run);
  new suite `dune exec test/cardalog/test_output_datum_relations.exe` →
  `Ran: 22 tests in: 0.15 seconds. OK`; `dune exec
  test/cardalog/test_ox_h11_installed_client.exe` → `Ran: 2 tests in:
  2.28 seconds. OK`. The 22 cases are genuinely value-level (concrete
  escrow-ladder continuation, 2500-vs-2000 bound, `match_count 0`
  evidence, `External_typed` provenance, exact line+col on E2633/E2634),
  not structural smoke. The full-repo suite was NOT run by this review
  (controller runs it serialized at merge, per the dispatch); the report's
  full-suite claim (11 failing signatures, all pre-existing) is consistent
  with the controller's `base-test-failures.txt` (13 recorded signatures;
  the 11 are a subset — zero new).
- **OX-H11 re-pin — legitimate.** `md5 -q src/cardalog/cardano_relations.mli`
  = `1dfcf3609267a639c6caac10bd533743`, exactly the new pin; the OX-H11
  test recomputes it through its own pipeline and passes. The V-L/R-L
  re-pin precedent is present verbatim at the base commit (old pin
  `9ab3d030e872451a4459a5875894a711` with the same comment shape). The
  existing-test edit is a digest swap + comment only — no assertion
  weakened (`git diff` on the file is 6 lines).
- **Report cross-checks — PASS.** Census `output-datum-continuation`
  cardalog = 86 of 375 total (`gap-closure-2026-10-03/census-stage0.json:36-42`),
  matching the report and WO. `src/family_datums/` does not exist at base
  (raw-Constr fallback per the WO's dependency clause — report §6.1
  honestly scoped). `materialize_typed` enforces the finite bound
  (CLOG-E2511) and Set-collapse with duplicate provenance
  (`cardano_relations.ml:994-1038`), matching the semantics table;
  `datum_fields_equal` uses exact `Z.equal`/`String.equal`
  (`cardano_relations.ml:787-797`), avoiding polymorphic compare on `Z.t`.

## Required for round 2

Fix finding 1 (order-insensitive per-party datum count + interleaved test
case), and update DL-REPORT.md §2/§6 accordingly. Findings 2-3 are
optional polish (fix or explicitly scope in the report); finding 4 is
controller-side; finding 5 needs no action.
