verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)

Lane CD — cabol defect: uncaught `int_of_string` on 2^63-1 literal (CU-130).
Range reviewed: c28eeb4ee044e34706779015c5a73eda0e7ca6da..HEAD
(3 commits, HEAD 60676ab3e). All checks below were run by the reviewer in
the worktree on 2026-10-07; nothing is taken from the author's report
without re-execution except where explicitly noted.

## Findings

1. **minor** — Citation offset in the report/dispositions: the Z-parse
   blocker is cited as `src/common/ast.ml:33,98`; `type integer = int` is
   line 33 but `OpInteger of integer` is line 102 (line 98 is the
   `and operand =` declaration head). Verified by grep this session.
   Substance of the claim (carrier is a 63-bit int; `src/common/` outside
   the lane ACL per WO-CD.md:45-46) is correct; only the line number is
   off. Similarly `codegen_textual.ml:214` resolves to
   `src/uplc/codegen_textual.ml:214` — path prefix elided, content exact.
2. **minor** — The symmetric bound refuses `-4611686018427387904` (-2^62)
   although the 63-bit carrier could hold it. This is NOT a regression:
   before the fix that literal crashed (`int_of_string "4611686018427387904"`
   raises Failure since 2^62 > max_int), so no previously-parsing program
   is newly refused (additive-only law holds — verified live: boundary
   values parse, first-out-of-range on both sides refuse). The lane records
   this deliberately with the one-line fix path
   (CD-REPORT.md "Uncertainties/findings" item 1); final bound choice is a
   controller decision, and the class card's sanctioned range is the
   symmetric ±(2^62-1) (residuals-report.html class card, quoted verbatim
   below). Not blocking.
3. **observation** — VERIFICATION.md keeps the historical exit-1 cabol
   parse record above the `## R1 CD provenance` heading; the provenance
   note explicitly marks it "the pre-fix historical record, not the
   current route". Correct under the lane-keyed append discipline (the
   unit file is shared; overwriting sibling waves' records would be worse).
4. **observation** — The lane's base-commit proof of the reg-c07 flake
   (detached checkout at c28eeb4ee, 6 runs, fired twice) was NOT
   independently re-run by this reviewer (it would require a base rebuild
   in a second checkout). It is corroborated by mechanism (fixed temp-file
   path `<tmp>/reg-c07-fix3.cabol` written by both FIX3 tests,
   test/reg_C07_lexer_columns.ml:620-631; the failing assertion is a
   PARSE-004 grammar-action location, unrelated to integer literals; the
   test file is untouched by this lane) and by live discrimination below.

No blocking findings.

## Dimension A — law compliance (all re-run)

- **ACL**: diff touches exactly 8 files — own-row artifact + unit
  VERIFICATION.md/LIMITATIONS.md, CD-REPORT.md, CD-dispositions.json,
  `src/parser/lexer.mll`, `src/cps/transform.ml`, `test/test_features.ml`.
  All inside WO-CD.md:45-56 ACL (`src/parser/`, `src/cps/`, root cabol
  test file, own-row artifacts/docs, report, dispositions). Nothing else
  under `examples/` or `corpus-idiomatic/` touched (git diff --name-status).
- **Fixture pins**: `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  = e04afa5e…379e3c / 3a8ae2ce…36196 / 964b9604…649d9 / ad279f33…6153 /
  a806be07…2ff5 — byte-identical to
  `residual-closure-2026-10-05/fixture-pins-stage0.txt` and to the report.
- **Fixture routes** (run by reviewer): `dune exec cabol/pascard/adabasic
  -- parse` and `dune exec karda/cardalog -- check` on the five fixtures →
  exits 0, 0, 0, 0, 0. (First attempt used wrong exe names `abas`/`clog`
  → exit 1 was the reviewer's invocation error; corrected runs exit 0.)
- **No attribution trailers**: git log over the 3 lane commits greps clean
  for co-authored/generated-by/assisted-by. Worktree clean at HEAD;
  no push/tag/rebase artifacts.
- **516 accepted rows untouched**: the only artifacts in the diff are
  CU-130's own files (the lane's single WO row).
- **Tests extended, never weakened**: `git diff --numstat` on
  test/test_features.ml = 168 insertions, 0 deletions.
- **Register**: sections/*.md untouched; report ends with REGISTER
  PROPOSAL CBL-36 (verbatim rule text + DO/DON'T).

## Dimension B — terminal-state correctness (all re-run)

- **CU-130, disposition accepted**: `DUNE_CACHE=enabled direnv exec . dune
  exec cabol -- parse examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.cabol`
  → "Successfully parsed … Contract: CU-130-SPECTRUM-POOL", exit 0.
- **Not a forced flip**: `git show c28eeb4ee:<artifact>` compared — the
  only code change is `MOVE 9223372036854775807` →
  `MOVE 4611686018427387903` plus a banner deviation note; every
  validation arm (redeemer decode, tag pins, field checks) is untouched.
  The class card's sanctioned interim form is verbatim "a literal within
  ±(2^62-1), or the value read from a datum/redeemer operand"
  (gap-closure-2026-10-03/residuals-report.html), and WO-CD.md:39-41
  prescribes exactly this rewrite. Deviation stated in banner +
  LIMITATIONS.md arithmetic-width entry.
- **Provenance**: `## R1 CD provenance` heading present in the unit's
  VERIFICATION.md with the what/why line and re-route evidence.
- **Dispositions file** (1 row: unit CU-130…, accepted) matches the
  report and the diff; note names the exact fix and the Z-parse unblock
  path; no touched row omitted.

## Dimension C — implementation correctness (diff read in full + probes)

- **Bound logic** (src/parser/lexer.mll:111-180): magnitude bounded by
  exact decimal string comparison against "4611686018427387903" — length
  first, then lexicographic on equal-length digit strings (= numeric
  order). `normalize_int_digits` strips `_` separators and leading zeros
  ("" ⇒ value 0), so leading zeros cannot false-positive — verified live:
  `MOVE 000004611686018427387903` → exit 0. `max_int` verified = 
  4611686018427387903 in this environment, so the post-check
  `int_of_string` (lexer.mll:173) cannot fail and negation cannot
  overflow inside the symmetric bound. Both former crash sites wired
  (digit-run rule; '-' digit-run rule) with the refusal raised at the
  literal's first character.
- **Live CLI probes** (minimal contract, `dune exec cabol -- parse`):
  ±4611686018427387903 → exit 0; ±4611686018427387904 → exit 1 with
  `[CABOL-LEXICAL-ERROR] p.cabol:12:9` naming the literal, both bounds,
  and the datum/redeemer alternate; ±9223372036854775807 (the exact
  CU-130 regression literal, both signs) → same located refusal;
  `9_223_372_036_854_775_807` → refused (separators cannot dodge).
- **Same-class guard** (src/cps/transform.ml:4735-4760):
  `check_pic_value_mismatch`'s `pic_width` now uses `int_of_string_opt`
  with a located `Error.raise_located` naming the PIC, the count and the
  bound; the regexp guarantees digits-only so None can only mean
  out-of-range.
- **Crash-site audit re-run**: raw `int_of_string` remaining under
  src/parser + src/cps = lexer.mll:173 (pre-checked, cannot fail),
  transform.ml:35 (try…with None helper), transform.ml:2483/2488 and
  transform_expr.ml:2304 (all inside `try … with Failure _`). No
  uncaught site on source text found.
- **Z-parse justification verified**: `type integer = int`
  (src/common/ast.ml:33), `OpInteger of integer` (:102) — the frontend
  carrier cannot hold 2^63-1 and `src/common/` is outside this lane's
  ACL; the backend path the note names exists (`VInteger of Z.t`
  src/cps/cps_ast.ml:22; `VInteger z -> Constant (Integer z)`
  src/uplc/codegen_textual.ml:214). The located-refusal alternative is
  the WO's sanctioned second choice (WO-CD.md:32-38).
- **Additive-only**: in-range lexing is unchanged (same token, same
  positions); what crashed now refuses; nothing that parsed before is
  newly rejected (−2^62 never parsed before — it crashed).

## Dimension D — test quality + honesty (suite re-run)

- **New tests are value-level**: refusal tests assert diagnostic_code
  `CABOL-LEXICAL-ERROR`, line 13 / column 9 (exact literal position), and
  message content (digit run, bound, alternate) through
  `Parse.parse_string`, requiring an Error result, never a raise; the
  compile test drives parse → CPS →
  `generate_validator_program_with_field_info` and asserts
  `(con integer 4611686018427387903)` / `(con integer
  -4611686018427387903)` in the rendered UPLC term; the PIC test asserts
  the typed `Transform_error.Located` and explicitly fails on a bare
  `Failure` (the old crash). 6 tests registered at suite indices 28-33.
- **Suite run**: `DUNE_CACHE=enabled direnv exec . dune exec
  test/test_features.exe -- -verbose true` → "Ran: 34 tests … Errors: 0.
  Failures: 0." (tail recorded).
- **Full gate run by reviewer**: `DUNE_CACHE=enabled direnv exec . dune
  test -j 1` → failure signatures extracted and diffed against
  `base-test-failures.txt`: 18 signatures, 17 = base ledger exactly; the
  one extra is `reg-c07-lexer-columns:16`. Discriminated live as a flake:
  `dune exec test/reg_C07_lexer_columns.exe` (default parallel runner)
  failed 2 of 4 runs, passed 2; `-runner sequential` passed 2/2 — the two
  FIX3 tests write the same fixed temp file
  (`temp_file "reg-c07-fix3"`, test/reg_C07_lexer_columns.ml:620-631) and
  race; the assertion is a PARSE-004 grammar-action location unrelated to
  integer literals, and the lane did not touch that file. The lane's
  base-commit reproduction was not re-run by the reviewer (see finding 4)
  but the mechanism + nondeterminism + untouched-file evidence supports
  the pre-existing-flake classification. No NEW failure signature
  attributable to this lane.
- **Route sweep re-run**: `python3 scripts/test/family/route_sweep.py
  --langs cabol --out /tmp/cd-sweep.jsonl` → "sweep: 154 rows HOLD 153
  IMPROVE 1 REGRESS 0", exit 0; the single IMPROVE row is exactly the
  CU-130 cabol artifact (recorded parse exit 1 → current exit 0), the
  expected flip; 0 REGRESS.
- **Report honesty**: the report's re-runnable claims (route exits,
  boundary probes, 34/34, fixture pins, sweep counts) all reproduced
  exactly. Uncertainties section records the symmetric-bound choice, the
  column-rendering nuance, the flake, and the untouched siblings — no
  hidden limitation found in the diff that the report omits.

## Checks run (commands + outcomes)

1. `git diff --name-status c28eeb4ee..HEAD` — 8 files, all in ACL.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` — 5/5
   digests identical to fixture-pins-stage0.txt.
3. Five fixture routes (correct exe names) — exits 0/0/0/0/0.
4. `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0.
5. `dune exec cabol -- parse <CU-130 artifact>` — exit 0, contract
   CU-130-SPECTRUM-POOL.
6. Eight CLI literal probes — boundary ±(2^62-1) exit 0; first
   out-of-range each side, ±2^63-1, underscore-overflow → located
   refusals at 12:9; leading-zeros in-range exit 0.
7. `dune exec test/test_features.exe -- -verbose true` — Ran: 34,
   Errors: 0, Failures: 0.
8. `dune test -j 1` (full) — 18 signatures = 17 base + reg-c07:16;
   reg-c07 discriminated flaky (2/4 fail default, 0/2 fail sequential).
9. `python3 scripts/test/family/route_sweep.py --langs cabol` — 154
   rows, HOLD 153, IMPROVE 1 (CU-130), REGRESS 0, exit 0.
10. `grep -rn 'int_of_string' src/parser/ src/cps/` — all remaining raw
    sites pre-checked or guarded.
11. `ocaml` max_int probe — 4611686018427387903.
12. Class card extracted from residuals-report.html — sanctioned interim
    form verbatim "a literal within ±(2^62-1), or the value read from a
    datum/redeemer operand".

## Verdict rationale

The one row is driven to a genuine terminal state by the WO's sanctioned
path: the compiler crash became a located refusal at the exact bound the
class card sanctions, the artifact literal was pinned in-range with the
deviation stated in three places, and the route exits 0 on real evidence
re-run by this reviewer. The fix is fail-closed (exact decimal string
comparison, no bignum dependency added), positions are exact, tests are
value-level including exact UPLC constants, existing tests are
additions-only, fixtures are byte- and route-frozen, the sweep shows only
the expected IMPROVE, and the full-suite gate matches the base ledger
modulo a discriminated pre-existing flake. The report is honest to the
point of quoting its own representable-but-refused value. Findings 1-4
are minor/observational and none blocks merge.
