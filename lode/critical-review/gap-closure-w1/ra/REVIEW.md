# R-A lane review — gap-closure W1 (adabasic SELECT CASE redeemer payload binds)

reviewer: GLM-5.3 (gap-closure w1 lane review, fresh context)

Range reviewed: `0de2afb39b6ebe75eaf2eae2b4253ea33d41fb19..HEAD` (8 commits,
`d0cc117ad..59a7d0d9d`), worktree `/Users/angerman/Projects/zw3rk/cabol-ra-gap01`,
branch `family/ra-gap01`.

## Verdict: ACCEPT

No blocking findings. The lane is additive-only by construction and by
measurement, the lowering is fail-closed with located diagnostics, the tests
are value-level through the real compiler and pass replay-free, and the
author's report is honest — every limitation I could find in the diff is
disclosed in it, and every quantitative claim I re-derived myself checked out
(fixture digests, corpus baselines, no-bind diagnostic, FC05/FC06 codegen
byte-identity, the pre-existing a4g-fc05 failure). Three minor findings below.

## A. Law compliance

- **ACL**: changed paths are exactly
  `src/adabasic/*` (8 files), `test/adabasic/*` (3 files), and
  `lode/language-family/gap-closure-2026-10-03/lanes/RA-REPORT.md`
  (`git diff --name-only 0de2afb39..HEAD`). That is precisely WO-RA's ACL.
  No out-of-ACL path exists, so no ACL-amendments entry is required; the
  report correctly claims none. Nothing under `examples/corpus-idiomatic/`,
  the migration ledger, `test/family/locked_fc01/`, or `flake.nix` is
  touched.
- **Fixture pins (run by me, this session)**:
  `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → `e04afa5e…e379e3c`, `3a8ae2ce…ba36196`, `964b9604…f281f649`,
  `ad279f33…5d5a0b6153`→`ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`,
  `a806be07…6f3e22ff5`; identical to the report's recorded set.
  Route exits (mine): `cabol parse`→1, `pascard parse`→1, `adabasic parse`→1,
  `karda check`→1, `cardalog check`→1. The adabasic diagnostic is
  `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`
  — byte-identical to the report's baseline.
- **Commits**: `git log --format='… |%(trailers)>'` over the range shows zero
  trailers on all 8 commits; plain configured identity.
- **No push**: `git remote -v` is empty (no remote exists); branch is local.
- **No weakened tests**: `test/adabasic/dune` diff is a pure addition (new
  suite registration, lines 839-847); `test_adabasic_installed_api.ml` moves
  two `.mli` digest pins only. I verified both pins are the mechanical MD5 of
  the new interfaces: `md5 -q src/adabasic/basic_core.mli` →
  `042e2355ff14470c1c37f3c6189eb5f6` and `md5 -q src/adabasic/syntax_ast.mli`
  → `7c50fc62c17da6074a1c0ec2403f846d`, matching the updated table entries
  (dated comments cite the R-A extension). Not a weakening.

## B. Additive-only

- **Grammar**: the new parser branch fires only on
  `CASE <Identifier> <LParen> …` (`src/adabasic/syntax_parser.ml:782-800`).
  Pre-lane, that shape reached `Expression_parser.parse_literal`, which
  accepts single-token patterns only (`syntax_expression_parser.ml:346-368`,
  multi-token → "CASE expects an integer, boolean, or string literal"), so
  every program the new branch accepts was rejected before, and malformed
  bind lists are still rejected (located parse errors). No positional
  renumbering: `case_arm`/`match_arm` gain record fields; the no-bind path is
  the old code under a guard (`basic_check.ml:1417-1428`:
  `if List.exists (fun arm -> arm.binds <> []) cases then … else` old path).
- **Codegen identity for the existing MATCH route**: `binds = None` lowering
  reproduces the old field list, indexes and the byte-for-byte
  `"redeemer-field"` site name (`basic_context_residual.ml:286-331`). Measured
  by me: `adabasic compile examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas -o …`
  at the pre-lane base and at HEAD → sha256 `7c745e8b7f117300…` both;
  FC06-htlc-hashlock → `aceb5935963f1be8…` both. Matches the report's claim.
- **Corpus spot-check (5 units, run by me at HEAD)**:
  CU-146, CU-111, CU-108, CU-026, CU-045 — all `adabasic parse` exit 1,
  matching each unit's VERIFICATION.md baseline (`exit: 1`,
  `parse-rejected-route-prelock`). Diagnostics compared byte-for-byte for two
  units: CU-146 `…abas:97:1: [ABAS-E2101] TARGET requires a dotted target name`
  and CU-111 `…abas:60:1:` same code — identical to the recorded baselines.
- **No-bind ABA-12 form unchanged, end to end**: I wrote the report's
  no-bind probe to /tmp and ran the pre-lane base CLI on it:
  `…abas:5:13: [ABAS-E2204] undefined name "REDEEMER"` — exactly what the
  HEAD regression test pins (`test_ra_select_case_binds.ml:384-398`).

## C. Implementation correctness

- Checker (`basic_check.ml:1026-1229`) mirrors the attested MATCH route
  (`check_match_as`, lines 912-1014) arm for arm: same redeemer-path gate
  (`path_ends_with`, case-insensitive via `key`, line 565-580), same
  distinct-tag law (new ABAS-E2255), same terminate-on-every-path and
  CASE-ELSE-required laws. Binds are zero-based positional reads typed by the
  CONSTR field type (`same_type`, else ABAS-E2206 at the bind span); arity
  overrun rejects at the offending bind (ABAS-E2254); duplicate/shadowed bind
  names are caught because `check_binds` seeds the outer environment into
  `add_binding` (duplicate_binding/shadowed_binding, lines 98-109). Partial
  binds are allowed and the unread suffix is never decoded
  (`basic_context_residual.ml:282-331` — only `Some binds` indexes get
  `with_redeemer_field` binders), which the semantic test proves with an
  undecodable suffix field. The bare-REDEEMER scrutinee special case
  (`basic_check.ml:1042-1052`) is the same synthetic-Parameter idiom the
  pre-existing DATUM route uses (`check_with_as`, lines 832-838).
- Fail-closed: non-Constr redeemer, unknown tag, wrong arity → arm
  fails/CASE ELSE; unreadable bound field → located reject
  `AdaBasic CONTEXT redeemer field unreadable`. All asserted on concrete Data
  in `test_binds_claim_value_reads` (`test_ra_select_case_binds.ml:163-195`).
- Error codes the report names all resolve in the source: `type_mismatch =
  "ABAS-E2206"` (basic_check.ml:22), `missing_terminal = "ABAS-E2211"`
  (line 31), `narrow_error = "ABAS-E-NARROW"` (line 553), and the new
  E2253/E2254/E2255 (lines 40-42).
- The mid-lane name/type swap bug was real and is genuinely fixed: commit
  `cde585c2f` restores forward order before grouping (`let inner = List.rev
  reversed_elements`, `syntax_parser.ml:856-859`); the shipped tree parses
  `Name AS Type` correctly (parse/format/semantic tests all green at HEAD).

## D. Test quality (run by me)

- Scope target: `test/adabasic` (the directory of both touched test files).
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/adabasic` → exit 1
  with a single failing case: `Error: a4g-fc05-residual:12:source map
  references` (`Failures: 1` of 20 in that suite). **Verified pre-existing at
  the pre-lane base**: clean worktree at `0de2afb39`, built and run the same
  suite exe directly — the identical `a4g-fc05-residual:12:source map
  references` failure is present (my partial base build additionally fails
  two pluc-dependent cases because `pluc` was not built there —
  `WEXITED(127): pluc is missing`, an artifact of my checkout, not the lane).
  This matches the report's §3 claim.
- New suite replay-free:
  `./_build/default/test/adabasic/test_ra_select_case_binds.exe` →
  `............  Ran: 12 tests in: 0.21 seconds.  OK` (exit 0).
  The 12 cases are concrete-case semantics through the real compiler
  (compile → residual UPLC → evaluate on constructed ScriptContext Data),
  located-diagnostic asserts with exact line:col and code, a format
  round-trip, and the no-bind regression pin. Parse positives cover the two
  WO bind shapes (Integer at test line 225-239, PaymentKeyHash at 240-254).
- Goldens: the WO does not demand goldens for R-A and `test/adabasic` has no
  `.uplc` golden convention to extend (verified: no `.uplc` files under
  test/adabasic); the report's `make test-golden-uplc` / `compile-examples`
  zero-delta claims were NOT re-run by me (whole-repo scale, controller's
  merge gate) — stated as not run.

## Findings

1. **minor** — The WO's sanctioned shape shows a REJECT-terminated bind arm
   (`CASE Cancel (RefundTo AS PaymentKeyHash) REJECT "…"`, WO-RA.md:22-23;
   the register's own ABA-12 DO has one too,
   `sections/adabasic.md:194-195`). Such arms parse and check but the CONTEXT
   residual rejects them at lowering with the pre-existing MATCH-worded
   diagnostic (`CONTEXT MATCH arm must end with ACCEPT (rejections belong in
   WHEN OTHER)`, `basic_context_residual.ml:103-111`). Fail-closed and
   located, and honestly disclosed in RA-REPORT §6 item 3 (RA-REPORT.md:189-196)
   with the correct consequence for the register example. Nothing silent;
   the route-landing lane (Q-R) must reconcile the locked-surface spelling.
2. **minor** — The REJECT-arm path has no direct test: the parse-positive
   PaymentKeyHash case (test_ra_select_case_binds.ml:240-254) asserts parse
   only, and no test pins the located `arm_prefix` rejection diagnostic a
   REJECT-armed bind SELECT produces at compile time. Given finding 1, one
   such pin would have locked the disclosed behavior. Coverage nit, not a
   correctness hole.
3. **minor** — `--explain` renders the new SELECT-derived dispatch with the
   MATCH spelling (`MATCH … / WHEN AS <constr>` / `WHEN OTHER`,
   `basic_core_explain.ml:339-350`). A display-fidelity corollary of the
   reported elaboration-to-`Match_as` design (RA-REPORT.md §6 alternative (a)
   and §1 "the same checked shape … as MATCH … WHEN AS"), so it is disclosed
   by design rather than hidden; noting it so the controller can weigh
   explain-output fidelity when the route lands. Related nit: the residual's
   rejection messages for this form speak MATCH/WHEN-OTHER language (same
   source, finding 1).

No hidden limitations found: everything above the diff exhibits that a user
could hit is either tested, guarded by a located fail-closed error, or
explicitly recorded in the report (§6 covers the opt-in recognition rule, the
CONSTR-declaration tag source, the compilable FC05-shaped nest, the rejected
design alternatives, and the digest update rationale).

## Checks run (commands and outcome tails)

- `git -C … log --oneline 0de2afb39..HEAD` → 8 lane commits.
- `git diff --stat/--name-only 0de2afb39..HEAD` → 12 files, all in ACL ∪ report.
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → the five digests quoted in §A, matching the report.
- 5× `DUNE_CACHE=enabled direnv exec . dune exec <cabol|pascard|adabasic|karda|cardalog> -- <parse|check> <fixture>`
  → exits 1,1,1,1,1; adabasic diag `2:1 [ABAS-E2101] TARGET requires a dotted target name`.
- 5× corpus `adabasic parse` (CU-146/111/108/026/045) → exit 1 each; CU-146
  `97:1 [ABAS-E2101]`, CU-111 `60:1 [ABAS-E2101]` — byte-identical to the
  units' VERIFICATION.md baselines.
- `md5 -q src/adabasic/{basic_core,syntax_ast}.mli` → both equal the updated
  digest pins in `test_adabasic_installed_api.ml`.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/adabasic` → exit 1;
  only `a4g-fc05-residual:12:source map references` fails
  (`FAILED: Cases: 20 Tried: 20 Errors: 0 Failures: 1`).
- Base verification (clean worktree at `0de2afb39`, since removed):
  `test_a4g_fc05_residual.exe` → `Error: a4g-fc05-residual:12:source map
  references` present (`Failures: 4`, the other two being pluc-missing
  artifacts of my partial build) — pre-existing.
- `./_build/default/test/adabasic/test_ra_select_case_binds.exe` →
  `Ran: 12 tests in: 0.21 seconds. OK`.
- Base-vs-HEAD `adabasic compile` of FC05/FC06 `port.abas` → sha256
  `7c745e8b7f117300…` / `aceb5935963f1be8…` identical both sides.
- Base CLI on the no-bind probe → `5:13: [ABAS-E2204] undefined name
  "REDEEMER"`, identical to the HEAD regression pin.

Not run by me (stated): `make test-golden-uplc`, `make compile-examples`, the
full-repo `dune test -j 1` (controller's serialized merge gate; the ask scoped
me to the lane's tests), and the report's transient installed-api
bytecode-facade flake (not observed in my scoped run).

## Honesty of the report

Present, complete (all seven mandated sections), and accurate everywhere I
probed: digests, route exits, corpus baselines, the no-bind diagnostic, the
FC05/FC06 hashes, the digest-update rationale, the a4g pre-existing failure,
and the REJECT-arm limitation all verified. The commit-7 wording ("makes the
shipped tree match the state the 12 tests ran in") describes fixing an
intermediate-commit bug the tests caught; the final tree is self-consistent
and green.
