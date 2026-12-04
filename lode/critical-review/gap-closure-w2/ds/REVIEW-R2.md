# Lane review — round 2 — D-S (datum-schema product provisioning) — gap-closure W2

reviewer: GLM-5.3 (gap-closure w2 round-2, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-ds-gap01`, branch `family/ds-gap01`.
Lane-own range `ac04a625e..HEAD`; fix round = the 4 commits after the round-1
dossier commit `da262a953` (`fbac7989b`, `f6881c468`, `1db65844d`, `7eb1f2b5b`;
7 files, +514/−51). Reviewed against the round-1 dossier
(`lode/critical-review/gap-closure-w2/ds/REVIEW.md`), the controller ruling for
D-S in `lode/language-family/gap-closure-2026-10-03/workflows/w2-revise.dwf.ts`
(apply every dossier finding, each fixed with its demanded test or explicitly
waived with the waiver recorded), the updated `lanes/DS-REPORT.md`, and
`work-orders/COMMON-LAWS.md`.

## Verdict: ACCEPT

All four round-1 findings are fixed correctly, each with its demanded test (or,
for finding 2, a value-level pin beyond what the dossier demanded), all run by
me and green. The report's honesty corrections are accurate — I re-derived its
quantitative claims independently, including the alternates count, where I
confirmed the fix's 37 against both the round-1 report's 38 and the round-1
dossier's own 39 (the dossier's count was escape-naive; see F2). No waivers
were needed or claimed. No new findings. The fix round is tightly scoped to
the findings plus the report deliverable.

## Per-finding dispositions

1. **F1 (blocking — unknown-module near-miss suggestion was dead code): FIXED,
   demanded test present and run.** The comparison is now like-for-like:
   `src/cps/datum_schema.ml:35-41` computes
   `unknown_snake = lowercase_ascii (snake_of_camel rest)` and compares its
   3-letter prefix against `lowercase_ascii s.snake_name` — I read
   `snake_of_camel` (`src/family_datums/family_datums.ml:57-66`) and confirmed
   it passes an already-snake name through unchanged and converts CamelCase
   correctly, so both input spellings reach the same key. Verified through the
   real CLI route (`dune exec -- cabol compile`, valid spending artifact with
   `CALL "datum-schema-vesting_datum_v2" RETURNING WS-TAG.`):
   `CPS transformation error: /tmp/dsr2/probe_snake.cabol:25:8: unknown
   datum-schema module 'vesting_datum_v2': … (known spellings include
   datum-schema-vesting_config_v1, datum-schema-vesting_datum_v1,
   datum-schema-vesting_params_v1, datum-schema-vesting_v1)` — the near-miss
   family, exit 1, located. CamelCase unknown `VestingDatumV2` produces the
   identical family; a far miss (`qqxyzzy_v9`) falls back to the first known
   spelling, still located, exit 1 (the code comment's declared fallback). The
   dossier's demanded test exists ×2 — `test_unknown_module_suggests_near_miss`
   (snake) and `…_near_miss_camel`, `test/family_datums/test_datum_schema_hook.ml:199,205`
   (registered at :270,:272), each requiring the diagnostic to name
   `datum-schema-vesting_datum_v1` — and the pre-existing weak fallback test is
   kept unchanged. Hook suite 12/12 in my run. The three previously-false
   claims (`src/cps/datum_schema.mli:39`, report §2 semantics table, CBL-55
   register text) are now true as written — no rewording was needed.

2. **F2 (minor — alternate-record count): FIXED with the correct number, which
   is neither side's earlier figure: the file carries 37, not the report's 38
   and not the dossier's 39.** I recounted independently with an escape-aware
   OCaml string-literal parser over `src/family_datums/family_datums_data.ml`:
   **37 alternate strings across 23 modules** (VestingDatumV1 6, ConfigV1 3,
   PoolDatumV1 3, AuctionDatumV1/AuctionStateV1/EscrowDatumV1/ListingDatumV1/
   SwapDatumV1 2 each, 15 modules with 1 each). Exactly 2 alternates contain
   backslash escapes (CU-210's `\"st…`, CU-106's `\"Datum…`), which is
   precisely how the round-1 dossier's regex count reached 39 — the dossier's
   own number was the error, and the fix worker's report and commit message
   say so explicitly (DS-REPORT.md §8.2; commit f6881c468). The count is now
   pinned value-level from the compiled library by `test_alternates_counts`
   (`test/family_datums/test_family_datums.ml:212-242`, asserting 37 total,
   23 modules, and the full per-module enumeration) — green in my 19/19 run.
   Report §1 and §6 carry the corrected numbers, including the fixed §6
   mis-enumeration (ConfigV1 three, IdentityDatumV1/LotteryDatumV1/ProxyDatumV1
   one each — all verified by my count).

3. **F3 (minor — no golden `.uplc` for the new CALL form, undisclosed): FIXED.**
   The pair exists: `test/contracts/datum_schema_call.cabol` +
   `test/golden/datum_schema_call.uplc` (the 115th golden — I counted
   `ls test/golden/*.uplc | wc -l` → 115). The contract reads WS-TAG after the
   CALL (`IF WS-TAG < 0`, contract lines 42-45) so the resolved tag constant is
   live — the golden pins `(builtin lessThanInteger) (con integer 0)
   (con integer 0)` at lines 92-95. I regenerated it twice through the gate's
   own invocation (`_build/default/src/cabol.exe compile -I copybooks -o …
   test/contracts/datum_schema_call.cabol`, per `scripts/check_golden_uplc.sh:88`):
   exit 0 both times, the two fresh compiles byte-identical to each other AND
   to the installed golden — the mechanical-generation claim is proven, no
   hand-edit would survive this. I also ran the full gate
   (`DUNE_CACHE=enabled direnv exec . make test-golden-uplc`): SKIP
   aiken_multisig, SKIP aiken_vesting, FAIL always_accept (the pre-existing
   drift, demonstrated at base in round 1), `make: *** [Makefile:602:
   test-golden-uplc] Error 1` — exactly the report's §7 record; the abort
   mechanism is real (`set -euo pipefail` kills the script inside the FAIL
   branch's `diff -u | head | sed` pipeline, `scripts/check_golden_uplc.sh:114`),
   so `datum_schema_call` (alphabetically after `always_accept`) is indeed
   unreachable in the full-corpus run, and the scoped demonstration is the
   correct method. Scoping the regeneration instead of running full-corpus
   `CABOL_GOLDEN_UPDATE=1` (which would have absorbed the `always_accept`
   drift) was the right call and is disclosed in the report and commit message.

4. **F4 (nit — dead `find_snake` re-try): FIXED.**
   `src/family_datums/family_datums.ml:131-133` — `resolve_call_spelling` is
   now a single `Option.map canon (find rest)`; the dead branch is gone, and
   `find_snake` itself remains exported in the public mli
   (`src/family_datums/family_datums.mli:87`) for the consuming lanes.

No findings were waived; the report's §8 records all four as fixed, matching
what I verified. The controller ruling demanded exactly this ("each either
fixed with its demanded test or explicitly waived per the ruling with the
waiver recorded in the report") — satisfied on the fixed arm for all four.

## Fix-round diff hygiene (dimension re-checks)

- **Paths / ACL:** the fix round touches exactly `src/cps/datum_schema.ml`,
  `src/family_datums/family_datums.ml`,
  `test/family_datums/{test_datum_schema_hook.ml,test_family_datums.ml}`,
  `test/contracts/datum_schema_call.cabol`, `test/golden/datum_schema_call.uplc`,
  and `lanes/DS-REPORT.md` — all inside the WO ACL (`src/family_datums/`,
  `src/cps/`, `test/` — the golden pair is the finding-3 deliverable in
  non-FE test dirs, and the round-1 dossier itself asserted `test/contracts/`
  and `test/golden/` are under the lane's `test/` ACL). The lane-own range
  `ac04a625e..HEAD` is 14 files, all in ACL. Protected paths
  (`test/family/locked_fc01/`, `examples/corpus-idiomatic/`, `corpus-idiomatic/`
  ledgers, migration ledger, `flake.nix`) have a **0-line diff** across the
  whole `integration/…..HEAD` range.
- **No weakened assertions:** both test diffs are pure additions (new cases +
  registrations); no pre-existing test file content was modified — the
  round-1-verified suites went 18→19 and 10→12, exactly the added cases.
- **Additive-only:** no parser/grammar change in the fix round (or the lane);
  the non-family CALL refusal is pinned byte-identical by the untouched
  `test_non_family_unknown_call_unchanged` (green in my run);
  `git grep -l 'datum-schema-' -- examples/` → 0 hits (the report's "no
  example uses the family" claim verified; the 5 prose `datum-schema` mentions
  in examples/ are clog comments / LIMITATIONS bullets, not uses).
- **Commits:** `git log --format=%B ac04a625e..HEAD | grep -ic
  'co-authored\|generated-by\|assisted-by'` → 0; `git remote -v | wc -l` → 0
  (never pushed); branch has no upstream.
- **No new diagnostic-text dependents:** the only files mentioning
  `datum-schema` in `src/`+`test/` are the lane's own plus the unrelated
  `src/karda/narrowing_impl.ml` site name (unchanged, per round 1).
- **Scope creep:** none — every fix-round hunk maps to a finding (1, 2, 3, 4)
  or to the report-update deliverable the ruling demands. Nothing from the
  round-1 verified-sound work was refactored.

## Report accuracy (honesty spot-checks, re-derived by me)

1. **37 alternates / 23 modules** — re-derived independently (escape-aware
   parse, above). The report's corrected §1/§6 numbers and its honest note
   that the dossier's 39 was also wrong are accurate.
2. **Census 310 lines** — re-derived by grep over
   `examples/corpus-idiomatic/cardano-2026-08-29/`: karda `imports:` 123 +
   abas `USES` 90 + clog `use_module` (excl. `cardano_plutus_v3`) 97 = 310;
   310/124/135 are pinned value-level in the green library suite
   (`test_family_datums.ml:30-32`).
3. **115 goldens; 19+12 test cases** — counted 115 `.uplc` files; ran the
   suites myself ("Ran: 19 tests … OK", "Ran: 12 tests … OK").
4. **Golden-gate record** — reproduced verbatim (red only at pre-existing
   `always_accept`, aborts before `datum_schema_call`).
5. **Fixture pins** — all five sha256 digests byte-identical to the recorded
   pins and the controller style-guide §0 pin; all five locked-fixture routes
   exit 1 with the recorded diagnostics (cabol `Did you mean 'IF'?`;
   PASC-E2001 at 2:5; ABAS-E2101 at 2:1; karda `unexpected character` 1:1;
   CLOG-LC2-E-PARSE `invalid character '['` 1:33).

No false quantitative claim found in the corrected report.

## Checks run (commands + outcomes)

1. `git -C … log --oneline -- lode/critical-review/gap-closure-w2/ds/REVIEW.md`
   → round-1 dossier commit `da262a953`; fix round = 4 commits after it.
2. `git diff --stat da262a953..HEAD` → 7 files, +514/−51.
3. `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
4. `DUNE_CACHE=enabled direnv exec . dune runtest --force -j 1
   test/family_datums` → exit 0; tails: `Ran: 19 tests in 0.11 seconds. / OK`
   and `Ran: 12 tests in: 0.12 seconds. / OK`. Both executables directly →
   19 OK / 12 OK.
5. Ruling-demanded probe (real CLI route), three variants:
   `dune exec -- cabol compile` on unknown `vesting_datum_v2` → exit 1,
   located `:25:8`, near-miss family of four `datum-schema-vesting_*`
   spellings incl. `datum-schema-vesting_datum_v1`; `VestingDatumV2` →
   identical family; `qqxyzzy_v9` → fallback `datum-schema-account_datum_v1`,
   exit 1, located.
6. Golden regeneration ×2 via the gate's own invocation → exit 0, mutually
   byte-identical, byte-identical to the installed golden;
   `make test-golden-uplc` → SKIP aiken_multisig, SKIP aiken_vesting, FAIL
   always_accept (pre-existing), make Error 1.
7. Escape-aware alternates recount (python OCaml-string-literal scanner) →
   37 strings / 23 modules / per-module 6,3,3,2×5,1×15; 2 escape-containing
   alternates (explains the dossier's 39).
8. Census re-derivation (greps over the corpus) → 123/90/97 = 310.
9. Fixture pin check: `shasum -a 256 test/family/locked_fc01/
   family_vesting_claim.{cabol,pascard,abas,karda,clog}` → the five recorded
   digests; the five routes → 5× exit 1 with the recorded diagnostics.
10. Corpus parse baselines: `cabol parse` on CU-005 and CU-097 `.cabol`
    artifacts → exit 1 each (recorded A6 locked-surface rejections).
11. `git log --format=%B … | grep -i …` → 0 trailer matches; `git remote -v`
    → empty; `git grep -l 'datum-schema-' -- examples/` → 0.
12. Protected-path diff over `integration/…..HEAD` → 0 lines.

Not run by me (and not required for this verdict): the whole-workspace
`dune test -j 1` signature census and `make compile-examples` — the report's
§7 records both, its compile-examples totals are unchanged from round 1, and
the controller's serialized full-suite merge gate remains the authority after
an ACCEPT (same stance as the round-1 dossier). Nothing in the fix round
touches code those gates exercise beyond `unknown_module_message` (an
error-path message for the new form only) and the additive library lookup.
