# Lane review — D-S (datum-schema product provisioning) — gap-closure W2

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-ds-gap01`, branch `family/ds-gap01`,
range `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD` (4 commits, 12 files,
+2499/−7). Reviewed against `work-orders/WO-D-S.md` + `work-orders/COMMON-LAWS.md`
(both verified byte-identical to the integration-branch copies — no mid-lane
controller amendments exist, so no ACL-amendments entry was required).

## Verdict: REVISE

The lane is substantively sound: the census is exact (I re-mined it
independently and got a zero-row diff), the library is honest (fail-closed
shape-unrecorded modules, cited shapes, recorded collisions), the cabol hook is
genuinely additive, and the tests are value-level and green (28/28, run by me).
One fixable implementation-vs-claim mismatch on the unknown-module diagnostic
(which the REGISTER PROPOSAL would enshrine verbatim into the style guide), one
report count inaccuracy, and one undisclosed COMMON-LAWS golden requirement gap.
Nothing fundamental — one bounded fix round.

## Findings

1. **BLOCKING (fixable) — the unknown-module "near-miss" suggestion logic is
   dead code; three shipped claims assert behavior the compiler does not have.**
   `src/cps/datum_schema.ml:26-33`: `unknown_module_message` derives `key` from
   `Family_datums.normalize rest` — which CamelCases (first letter uppercase,
   e.g. `"Ves"`) — but `starts_key` compares it against `s.snake_name`'s first
   three chars, which are always lowercase (`"ves"`), so `List.filter starts_key
   all` is always empty and the fallback suggests the alphabetically-first
   module every time. Verified through the real route:
   `dune exec cabol compile` on a probe with `CALL
   "datum-schema-vesting_datum_v2" RETURNING WS-TAG.` emits
   `unknown datum-schema module 'vesting_datum_v2': not a mined corpus datum
   module (known spellings include datum-schema-account_datum_v1)` — an
   unrelated suggestion, not the near-miss `datum-schema-vesting_datum_v1`.
   This contradicts `src/cps/datum_schema.mli:30-31` ("lists the nearest known
   module spellings"), the report's semantics table (DS-REPORT.md §2, "unknown
   module → located file:line:col diagnostic naming near-miss spellings"), and
   the REGISTER PROPOSAL CBL-55 text ("Unknown modules in the family are
   located compile-time errors that name near-miss spellings") — which the
   controller would paste into the style guide as-is, making the false claim
   law. The WO's actual requirement (unknown module → located diagnostic) IS
   met — the error is exact-position and fail-closed; only the suggestion
   quality is wrong. Fix: compare like forms (snake-vs-snake or lowercase both
   sides), or restate the three claims to what is shipped. Add a test asserting
   the near-miss suggestion (the existing
   `test_unknown_module_suggests_known_spelling` only asserts some
   `datum-schema-` string appears, which the fallback satisfies — which is why
   this survived).

2. **MINOR — report count inaccuracy: "38 alternate records in total"
   (DS-REPORT.md:37); the data file carries 39.** Counted two independent ways
   (per-record split and global regex over `src/family_datums/
   family_datums_data.ml`): 39 alternate strings across 23 modules
   (`VestingDatumV1` alone carries 6). Every other number I checked is exact
   (310/124/135 census; 123/90/97 split; 122+5+8 coverage; 18 multi-ctor), so
   this is a prose slip in the lane's core deliverable — correct it.

3. **MINOR — no golden `.uplc` added for the new CALL form, and the omission is
   not in the report's uncertainties.** COMMON-LAWS value-level tests: "If your
   language has an existing golden `.uplc` corpus, add goldens for the new
   forms." Cabol has one (114 files under `test/golden/`, fed from
   `test/contracts/`, per `scripts/check_golden_uplc.sh` — both under the
   lane's `test/` ACL). The lane shipped CPS-layer value pins
   (`test_datum_schema_hook.ml` constant-let assertions, good) and an
   end-to-end compile that only asserts non-empty `uplc_text`
   (`test_compiles_end_to_end`, `test/family_datums/test_datum_schema_hook.ml:125-152`),
   but no golden pair for the form. Note the golden gate is already red
   pre-existing (`always_accept` drift, demonstrated by the author at base and
   consistent with the base-test-failures context), so generation needs care —
   but the requirement was either to be met or disclosed; neither happened.

4. **NIT (non-blocking) — dead fallback:** `src/family_datums/family_datums.ml:133`
   re-tries `find_snake rest` after `find rest` returned None, but `find_snake
   = find` (line 37), so the branch can never succeed. Harmless; tidy or drop.

## Dimension A — law compliance: PASS

- Diff touches exactly: `src/family_datums/` (4 files), `src/cps/{datum_schema.ml,
  datum_schema.mli, dune, transform.ml}`, `test/family_datums/` (3 files),
  `DS-REPORT.md` — all inside the WO ACL; the `src/cps/` change is the hook
  only (one dispatch branch + module wiring), satisfying "keep it minimal".
  `git show integration/...:WO-D-S.md | diff -` → identical; COMMON-LAWS
  identical; no amendments to verify, none cited. Protected paths
  (`locked_fc01`, `examples/corpus-idiomatic/`, migration ledger, `flake.nix`)
  have a 0-line diff in range.
- Fixture pins (run by me at HEAD):
  `e04afa5e…39c` cabol, `3a8ae2ce…196` pascard, `964b9604…9d9` abas,
  `ad279f3…153` karda, `a806be07…ff5` clog — byte-identical to the controller
  repo's copies. Routes (run by me, `dune exec <fe> -- parse|check`): cabol
  exit 1 (`01 SCRIPT-CONTEXT … ^` at 10:36), pascard exit 1
  (`[PASC-E2001] … :2:5`), adabasic exit 1 (`[ABAS-E2101] … :2:1`), karda
  exit 1 (`syntax line 1, column 1 … unexpected character`), cardalog exit 1
  (`CLOG-LC2-E-PARSE …:1:33-1:33: invalid character '['`) — the recorded
  pre-lock rejections, unchanged.
- Commits: `git log --format=%B | grep -i 'co-authored\|generated-by\|assisted-by'`
  → no matches (exit 1); plain author identity on all 4. Branch has no
  upstream, repo has 0 remotes — never pushed.

## Dimension B — additive-only: PASS

- No grammar/parser changes anywhere in the diff (the new form rides the
  existing `CALL "<literal>"` surface, dispatch-table first). The pre-existing
  refusal is preserved verbatim for non-family names and pinned by
  `test_non_family_unknown_call_unchanged` (asserts the exact byte-identical
  `Invalid CALL usage: Unknown function: frobnicate-xyz`).
- No pre-existing program uses the family: `git grep -il 'datum-schema'` over
  examples/test/src finds only a clog comment (CU-094:65), an unrelated karda
  site name (`src/karda/narrowing_impl.ml:2588`), and the lane's own files.
- Corpus spot-check (5 units, cabol route, run by me at HEAD vs each unit's
  VERIFICATION.md recorded exit): CU-005, CU-041, CU-136, CU-169, CU-097 —
  all exit 1, matching the recorded baselines.

## Dimension C — implementation correctness: PASS (except finding 1)

- Census re-mined independently (karda `imports:` backtick lines, abas
  `^USES`, clog `use_module` minus `cardano_plutus_v3`):
  **310 rows / 124 distinct units / 135 distinct modules; set-difference vs
  `census_rows` = 0 in both directions**; split 123/90/97 exact; cabol and
  pascard import 0 datum modules (verified). Loader: 135 unique `module_name`s,
  sorted, pure data, no filesystem/state; `find` case-insensitive dual-spelling;
  `field_at`/`field_named` return None out-of-range/unknown/unrecorded —
  fail-closed throughout.
- Hook lowering mirrors `tx-valid-from` (`transform.ml:2736-2750`):
  `[], Some result` + recorded shape → `TLet (result, VInt tag, VUnit)`;
  USING params / missing RETURNING / shape-unrecorded → located errors.
  `Error.raise_located !Utils.current_stmt_loc` rides the established
  `with_stmt_loc stmt.loc` wrap at `transform.ml:1986-1989` and renders
  `file:line:col:` (`transform_error.ml:44-46`) — verified live: the probe
  diagnostic begins `/tmp/ds_probe.cabol:24:8:`. Malformed-family inputs are
  total (bare `datum-schema-` prefix → empty-rest path, no exception).
- Data honesty spot-checks: `VestingDatumV1` canonical = fixture-attested
  2-field shape with 6 cited divergent alternates; 8 shape-unrecorded modules
  carry empty constructors + disclosed notes; 5 arity-only modules use
  positional `f0..fN`/`T_unrecorded` placeholders with notes; every schema row
  carries a unit-record citation (test-enforced).
- No existing test weakened: the range touches no pre-existing test file.

## Dimension D — test quality: PASS (except findings 1, 3)

- Ran the lane scope myself: `DUNE_CACHE=enabled direnv exec . dune test -j 1
  test/family_datums` → exit 0; both executables directly → `Ran: 18 tests
  … OK` (library) and `Ran: 10 tests … OK` (hook, through parse → transform →
  UPLC backend). Value-level: the hook suite asserts the RETURNING variable is
  bound to the module's declared tag constant (fixture starts WS-TAG at −1 so a
  stale zero cannot pass) for 7 real corpus modules; located-diagnostic tests
  assert the `file:line:col:` prefix via regex. ≥5 real corpus names and the
  exact-position unknown-module diagnostic the WO demands are both covered.
- Full-suite claim check: the report's only-vs-record deviations are
  `a4g-fc05-residual:12` now passing and `reg-c07-lexer-columns` failing. I ran
  that suite 6× at HEAD (3 fail — flipping between `:15:FIX3 … PARSE-038` and
  `:16:FIX3 … PARSE-004` with mirrored 34/11 vs 11/34) and 6× at the base
  commit in a clean temp worktree (3 fail / 3 pass, same flip) — the flake is
  genuinely pre-existing at `ac04a625e` and outside this lane's surface; temp
  worktree removed after. The controller's serialized full-suite merge gate
  remains the authority for the rest of the record.

## Checks run (commands + outcomes)

1. `git -C … diff --name-only ac04a625e..HEAD` → 12 files, all in ACL.
2. `git show integration/…:WO-D-S.md | diff - …WO-D-S.md` (same for COMMON-LAWS) → identical.
3. `git log --format=%B … | grep -i …trailer patterns` → none; `git branch -vv` → no upstream; `git remote -v | wc -l` → 0.
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}` → digests quoted above, equal to controller copies.
5. `dune exec -- cabol|pascard|adabasic parse / karda|cardalog check <locked fixture>` → 5× exit 1 with the recorded pre-lock diagnostics.
6. Independent census mining (shell greps + python set-compare vs `census_rows`) → 310/124/135, zero diff.
7. `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0; `dune test -j 1 test/family_datums` → exit 0; both test executables → 18 OK / 10 OK.
8. `dune exec -- cabol parse <5 corpus .cabol artifacts>` → all exit 1 == VERIFICATION.md baselines.
9. `dune exec -- cabol compile /tmp/ds_probe.cabol` (unknown module `vesting_datum_v2`) → located diagnostic suggesting `account_datum_v1` (finding 1 evidence).
10. `dune exec -j 1 test/reg_C07_lexer_columns.exe` 6× at HEAD and 6× at base (temp worktree at `ac04a625e`, removed after) → flake reproduces on both sides.
11. Data-file invariants via two independent python passes → 135 unique modules, 8 unrecorded, 18 multi-ctor, 5 arity-only, 39 alternates.

## Report honesty

The report is substantially honest and unusually verifiable: its census
commands re-derive exactly; its admitted limitations (shape coverage 122/5/8,
generator not checked in, hook-spelling design choice, WO exemplar path drift —
both drift claims verified true by me) match the code; the full-suite
deviations are demonstrated rather than hidden, and my base-worktree runs
confirm the flake claim. The gaps are the three findings above: a claimed
diagnostic behavior that does not exist (finding 1), one wrong count
(finding 2), and the undisclosed golden omission (finding 3). None of these
are concealment of broken work — the work around them is green — but finding 1
must not reach the style-guide register as written.
