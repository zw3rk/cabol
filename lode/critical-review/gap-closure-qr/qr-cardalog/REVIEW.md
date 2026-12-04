# Lane review — QR-cardalog (gap-closure 2026-10-03, stage W3-QR)

reviewer: GLM-5.3 (gap-closure qr lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-qr-cardalog-gap01`, branch
`family/qr-cardalog-gap01`, diff `b85d08649..HEAD` (4 commits, 11 files,
+3270/−13). WO read controller-side
(`git show integration/corpus-idiomatic-translation-20260917:...work-orders/WO-QR-cardalog.md`;
the worktree's own `work-orders/` copy is the pre-W3 set and has no
`WO-QR-cardalog.md` — expected, per the dispatch note).

## Verdict

**REVISE** — one blocking finding (a new failing test signature introduced by
the lane, masked in the author's warm-cache evidence and mis-reported as "no
new failing signature"), plus two minor findings. The route-landing work itself
is sound and well tested: fixture bytes pinned, the flip is exactly the
sanctioned direction (134 IMPROVE / 0 REGRESS, reproduced), dispatch is
per-form gated, and the new 35-case suite is genuinely value-level.

## Findings

### F1 — BLOCKING: the new public module breaks the pinned installed-API inventory test

`src/cardalog/dune:10` registers `locked_surface` as a **public** module of
`cabol.cardalog` (it is not added to `private_modules`). That adds
`cabol_cardalog__Locked_surface.cmi` to the installed library, and
`test/cardalog/test_ox_h11_installed_client.ml:243-287` (`baseline_public_cmis`)
pins the exact public CMI inventory — which does not list it. The assertion at
`test/cardalog/test_ox_h11_installed_client.ml:378-379` ("complete public
CardaLog CMI inventory") therefore fails. This test is in the lane's own ACL
scope (`test/cardalog/`), is untouched by the lane (0 diff lines), and is not
in `lode/language-family/gap-closure-2026-10-03/base-test-failures.txt` — so it
is a **new failing signature** at the WO's gate 6 ("persistent new signatures
FAIL").

Reproduction (all run by me in this review):

- `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force test/cardalog/` →
  exit 1, sole failure `ox-h11-installed-client:1:exact public API delta …
  complete public CardaLog CMI inventory not equal` (57 suites ran, 56 OK).
- `dune build @install -j 1` then
  `OUNIT_RUNNER=sequential direnv exec . _build/default/test/cardalog/test_ox_h11_installed_client.exe`
  → exit 1, same signature (deterministic; the compile-client subtest passes,
  so it is not an ocamlfind/PATH artifact).
- Inventory diff actual-vs-pinned: the sole real delta is
  `cabol_cardalog__Locked_surface.cmi` (the three `private_modules` CMIs and
  `cabol_cardalog.cmi` live elsewhere and are checked separately).
- **Base control**: scratch worktree at `b85d08649`, same procedure
  (`dune build @install -j 1`, build the test exe, run it directly inside the
  dev shell) → exit 0, `Ran: 2 tests … OK`. The regression is introduced by
  this lane, not pre-existing.
- Cache masking (why the author missed it): plain
  `direnv exec . dune runtest test/cardalog -j 1` exits 0 in this worktree even
  with the install tree populated — dune serves a stale up-to-date/cached
  result for the test action. Only forced or cold execution shows the failure.
  The controller's serialized merge gate must assume the cold behavior.

Consequence for the report: QRcardalog-REPORT.md §3 ("Full tree … exit 1 with
the recorded base failure set, and nothing else", "no new failing signature")
and §6.7 ("no suite in this lane's ACL … fails anywhere") do not reproduce
under cache-bypassed execution. I could not run the full-tree suite myself
(controller runs it at merge, per the dispatch); the scoped evidence above is
sufficient because the failing suite lives in `test/cardalog/`.

Fix (within ACL, precedented): add `cabol_cardalog__Locked_surface.cmi` to
`baseline_public_cmis` exactly as the R-L lane did for
`cabol_cardalog__Constr_redeemer_head.cmi`
(`test/cardalog/test_ox_h11_installed_client.ml:251-253`, "R-L approved public
addition"), and correct the report's test-evidence section.

### F2 — MINOR: bare atoms are accepted in positions the locked register does not attest

- `src/cardalog/locked_surface.ml:964` — in `purpose_walk`, `| Atom _ -> Ok ()`
  accepts any bare atom as `script_context`'s third field
  (`claim(script_context(T, R, minting))` checks clean). The WO's per-form law
  gates acceptance on "the locked-surface spellings"; the attested purpose
  spellings are `spending_script(_TxOutRef, just(...))` and the named ignore
  (CU-111). A corpus scan I ran over all 223 `script_context(` occurrences in
  `examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` finds 218
  `spending_script` + 5 named ignores and **zero** bare-atom purposes — so the
  branch accepts surface no ground-truth artifact uses. The report's semantics
  table (§2, last row) says other purposes "still rejected", so this is also
  undisclosed.
- `src/cardalog/locked_surface.ml:1082` (`check_arguments`) and
  `:1307` (`check_facts`) accept `Atom _` as a relation argument without any
  type pinning (the 56-hex check runs only on `String_literal`s), so e.g.
  `tx_signer(T, someatom)` checks clean where the register's constant spellings
  are integers, strings, and `pkh('…')`.

Check-route only (no lowering; `compile` refuses locked modules), no existing
program affected, no corpus row impacted — hence minor. Fix: reject bare atoms
in the purpose position and type-pin atom arguments (or keep them and disclose
+ propose them in the register, controller's call).

### F3 — MINOR: recursion diagnostic's span-rewrite heuristic is fragile

`src/cardalog/locked_surface.ml:1690-1717` creates the recursion error at a
synthetic `point_span … 1 1` sentinel and rewrites it while unwinding,
keying on `error.span.start_pos.line = 1` to recognize its own sentinel. A
genuine call site on line 1 of a compact module would be re-attributed (wrong
span/relation). The located behavior is tested and correct for realistic
layouts (`test_locked_route.ml:572-590` pins `CLOG-E3016` at 14:5); this is a
robustness note only.

## Checks run (with outcomes)

Environment: worktree at lane head `579b86feb`, serialized `-j 1`,
`DUNE_CACHE=enabled` throughout.

1. **ACL / law compliance**
   - `git diff --name-only b85d08649..HEAD` → exactly 11 files:
     `src/cardalog/{cardalog_main.ml,cardalog_tooling.ml,cardalog_tooling.mli,dune,locked_surface.ml,locked_surface.mli,syntax.ml,syntax.mli}`,
     `test/cardalog/{dune,test_locked_route.ml}`, and the report. All inside
     the WO ACL (`src/cardalog/`, `test/cardalog/`, report path). No
     out-of-WO paths ⇒ no ACL-amendments entry is required; none is present.
     No corpus/ledger/`test/family/locked_fc01/`/`flake.nix` paths touched.
   - Commit messages: `git log --format='%B'` grep for
     co-authored/generated-by/assisted-by/signed-off → no matches.
   - `git remote -v` → empty (nothing pushed; branch is local).
   - Test-file diff is extensions only: `git diff --stat -- test/` →
     `test/cardalog/dune | 13 +` and `test_locked_route.ml | 789 ++`, 802
     insertions, 0 deletions.
2. **Fixture pins** (COMMON-LAWS check, run by me):
   `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
   → `e04afa5e…`, `3a8ae2ce…`, `964b9604…`, `ad279f33…`, `a806be07…` —
   byte-identical to `fixture-pins-stage0.txt` and to the report. Route exits:
   `cabol parse` **1**, `pascard parse` **1**, `adabasic parse` **1**,
   `karda check` **1** (all four diagnostics located and unchanged in shape),
   `cardalog check` **0** with the `cardalog.locked.manifest.v1` manifest —
   the WO's sanctioned flip for this lane only.
3. **Build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
4. **Lane suite (scoped, as dispatched)**:
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/cardalog/` → exit 0
   (warm). Forced re-execution `… dune test -j 1 --force test/cardalog/` →
   exit 1 with exactly one failure — see F1. Direct run of the new suite:
   `OUNIT_RUNNER=sequential direnv exec . dune exec test/cardalog/test_locked_route.exe`
   → `Ran: 35 tests in 0.48 seconds. OK`, exit 0.
   Full-tree suite: **not run** (controller runs it at merge, per dispatch).
5. **Route sweep**: `python3 scripts/test/family/route_sweep.py --langs cardalog`
   → exit 0, `sweep: 154 rows HOLD 20 IMPROVE 134 REGRESS 0` — exactly the
   report's numbers; IMPROVE is the expected direction, REGRESS 0.
6. **Corpus spot-checks** (read-only): all 154 cardalog rows are recorded
   `parse-rejected-route-prelock` exit 1 in their VERIFICATION.md (there are no
   currently-clean cardalog rows — the flip set is the whole corpus by design).
   Individually re-run: CU-111, CU-010, CU-104 → exit 0 with manifests
   (IMPROVE); CU-204 (`<`), CU-018 (`+`), CU-032 (`count`), CU-136/CU-212
   (`CLOG-E3009` unbound-In) → exit 1 with located first errors, matching the
   report's four HOLD classes.
7. **Malformed / pre-lock probes** (my own, outside the lane's tests):
   a pre-lock typed program with `From > 1000` → exit 1
   `CLOG-LC2-E-PARSE …4:10-4:11: expected '>=` or `<=` comparison operator,
   found `>``; `bar[X]` → exit 1 located at 2:14; a malformed locked module
   (`:- module(m, [run/1].`) → exit 1 located at 1:21; `FC00 … port.clog` →
   exit 1 `CLOG-E2001` (recorded code); the typed bounded-auth fixture →
   exit 0. Non-locked-surface rejections still reject, located.
8. **Additivity of the lexer** (base control): at `b85d0864` the shared lexer's
   fallback is `| c -> lex_fail … "invalid character %C"` — `[`, `]`, `/`, `'`,
   and lone `>` were all lexical refusals; the lane only adds tokens there.
   `>=`/`<=` keep their tokens (constructors renamed
   `Greater_equal_token`/`Less_equal_token` — the type was unexported at base,
   so no external consumer can break; `comparison_operator` is untouched), and
   `<` handling is unchanged (its pinned diagnostic
   `test_comparison_goal.ml:95-102` still passes). No positional renumbering;
   existing forms keep their meaning.
9. **Gate scope**: `has_module_skeleton`
   (`src/cardalog/locked_surface.ml:623-650`) fires only when the first
   content line is `:- module(` with `module` the complete directive name; a
   repo-wide scan found that spelling only in the locked fixture and the 154
   corpus locked-surface artifacts — no canonical FC00–FC07 file, no test
   fixture. No env-var/CLI mode flag anywhere in the diff (grep for
   `getenv`/`Sys.env` → none). Per-form gating confirmed.
10. **Base control for F1**: scratch worktree at `b85d0864` (COMMON-LAWS
    method), `dune build @install`, build + directly run
    `test_ox_h11_installed_client.exe` → exit 0, `Ran: 2 tests … OK`;
    worktree removed afterwards.

## Report honesty

The report is present, well-structured, and its §6 uncertainties match the
diff (token de-collision, CLG-17(b) acceptance, strict In-mode reading, `<`
left pending-route with the `test_comparison_goal.ml:101` pin cited correctly,
undeclared-helper leniency, datum by-use typing). Its fixture-pin, sweep, and
per-form claims all reproduce exactly. The one materially wrong claim is the
test-evidence statement "no new failing signature / no suite in this lane's
ACL fails anywhere" (§3, §6.7): it holds only for the warm incremental run and
is false under forced/cold execution (F1). Given the failure is genuinely
masked by dune's incremental cache in this worktree (I reproduced the passing
warm run twice), this reads as an honest measurement of a warm run rather than
concealment — but the claim must be corrected alongside the F1 fix. F2's
bare-atom acceptance is a small undisclosed surface widening (report §2 asserts
non-spending purposes are rejected).

## Required for the next round

1. F1: add `cabol_cardalog__Locked_surface.cmi` to `baseline_public_cmis`
   (R-L precedent) and re-verify with `dune test -j 1 --force test/cardalog/`
   plus a cold full-tree failure-set check; correct the report's §3/§6.7.
2. F2: reject or register bare atoms in the purpose position; type-pin or
   document atom arguments.
3. F3 (optional): replace the line-1 sentinel heuristic with an explicit
   sentinel marker.
