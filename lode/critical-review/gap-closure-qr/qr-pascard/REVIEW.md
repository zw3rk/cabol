# QR-pascard lane review — gap-closure 2026-10-03 (W3-QR, route landing)

**verdict: ACCEPT** (no blocking findings; four minor findings + one cosmetic,
none hidden by the author — the one genuine over-acceptance is admitted in the
report and verified harmless against every pinned surface)

reviewer: GLM-5.3 (gap-closure qr lane review, fresh context)

Range reviewed: `b85d086497d7e8ffbf37ca317742a0293412c81f..HEAD` (4 commits,
`230dceedb`, `5069e47e5`, `3c6f9f987`, `eacfafe57`); ancestry verified — first
lane commit's parent is exactly the stated W2-final branch point. Work order
read from the controller-side record
(`git show integration/corpus-idiomatic-translation-20260917:…work-orders/WO-QR-pascard.md`);
the worktree's own `work-orders/` copy predates W3-QR dispatch and contains no
WO-QR file — expected per the dispatch note. The controller-side WO contains
**no mid-lane ACL amendment for this lane**, and none is needed (see A).

---

## A. Law compliance — PASS

- **ACL**: `git diff --name-only b85d0864..HEAD` lists exactly 9 files:
  `src/pascard/{ast.ml,ast.mli,lower.ml,parser.mly,pascard.mli,pretty.ml}`,
  `test/pascard/{dune,test_qr_locked_route.ml}`, and the report
  `…/lanes/QRpascard-REPORT.md`. WO-ACL = `src/pascard/`, `test/pascard/`, the
  report. Diff ⊆ WO-ACL, so no ACL-amendments entry is required and none is
  present; nothing out-of-WO exists to reconcile controller-side.
- **Protected paths**: diff on `migration-ledger.json`, `corpus-idiomatic/`,
  `examples/corpus-idiomatic/`, `test/family/locked_fc01/`, `flake.nix` = 0 lines.
- **Fixture pins** (run myself, COMMON-LAWS commands, with the `--` separator
  dune requires): all five sha256 identical base-blob vs HEAD-blob vs worktree
  file — pascard `3a8ae2ce…36196`, cabol `e04afa5e…e3c`, abas `964b9604…9d9`,
  karda `ad279f33…153`, clog `a806be07…ff5` (match report §4 exactly).
  Route exits: `cabol parse` 1 (`CABOL-SYNTAX-ERROR 10:36`), `adabasic parse`
  1 (`ABAS-E2101 2:1`), `karda check` 1, `cardalog check` 1
  (`CLOG-LC2-E-PARSE 1:33`) — the four unchanged rejections with their recorded
  diagnostics; `pascard parse` **exit 0** with stdout
  `name: FamilyVestingClaim / params: [ctx] / body: [require-cardano; require-cardano; accept]`
  — the lane's purpose, delivered.
- **Commits**: all four messages plain, no `Co-authored-by:`/`Generated-by:`/
  attribution trailers (full `%B` inspected). Branch `family/qr-pascard-gap01`
  has no upstream and no remote ref (`git rev-parse origin/family/qr-pascard-gap01`
  fails) — not pushed. No tags. Worktree `git status --porcelain` clean before
  this review file.

## B. Changed success criterion (route flips by design) — PASS

- **Fixture parse exit 0**: verified through the shipped CLI (above) and pinned
  by the lane test (stdout shape asserted, `test/pascard/test_qr_locked_route.ml:304-318`).
- **Per-form gating, no blanket mode**: grammar inspection + probes confirm —
  `plutus v3;` is a per-spelling production (`parser.mly:2566-2569`); `uses` is
  an IDENT-led header validated per-spelling with located refusal for non-`uses`
  (`parser.mly:2570-2588`); the dotted params/typed var/downcast/require forms
  are **state-gated** on `current_locked` (set only by the locked params line,
  `parser.mly:1240-1287`), with located `PASC-E2321` refusals when the state is
  absent. Base-vs-HEAD probe evidence (binaries built at both commits):
  - P2 `plutus v3; purpose spending; params Context` → exit 1 both; HEAD
    locates `PASC-E2001` at 3:18 (the `purpose` semicolon) vs base 2:11 —
    exactly the report's "no blanket semicolon mode" claim.
  - P3 `var x: Foo.Bar;` without locked params → exit 1 both; HEAD upgrades to
    located `PASC-E2321` 6:1.
  - P4 `require(SignedBy(ctx.TxInfo, d.f));` without locked params → exit 1
    both; HEAD located `PASC-E2321` 6:3.
  - P0 shell-4 (`plutus v3/purpose spending/params Context`) → exit 0 both,
    identical stdout. P6 legacy inline `var x: integer;` → exit 0 both,
    identical stdout.
  - (three malformed spot-checks demanded: P2, P3, P4 above.)
- **Corpus/canonical regression**: route sweep run by me:
  `python3 scripts/test/family/route_sweep.py --langs pascard` →
  `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0`, exit 0. Five corpus
  artifacts parsed at HEAD and compared to each unit's VERIFICATION.md
  recorded exit: CU-001 0=0, CU-016 0=0, CU-041 0=0, CU-012 1=1
  (`PASC-P5-E010` "unknown v2 requirement Datum"), CU-201 1=1
  (`PASC-E2001`) — the two still-rejected rows reproduce the report's §5
  first-error classes; neither fails on a locked form, so IMPROVE 0 is the
  correct pascard-side prediction, not a miss. FC00/FC01-claim parse exit 0
  and FC01-claim compiles exit 0 via direct CLI runs; the lane test pins all
  12 FC00–FC07 files exit 0 plus FC01-claim residual mode.
- **Additive-only for existing surface**: no existing test file modified (the
  only test change is a new file + an appended stanza — extensions only);
  menhir conflict structure identical base vs HEAD (my standalone
  `menhir --explain` runs: 16 conflict blocks both, token sets identical,
  diff = state renumbering only — matches report §3).
- **Substrate note**: the dwfq-2d399863-1 amendment is a cabol-lane ruling and
  does not apply here; this lane needed no substrate edits.

## C. Implementation correctness — PASS

Full diff read. The reuse is sound: `Cardano_signed_by_datum_record` /
`Cardano_validity_datum_record` and `script_datum_field_index` are pre-existing
W1/W2 machinery (verified present at base `ast.ml:67/81`), so declared-record
locked requires lower through the exact residual plan the route register uses
— verified behaviorally by the lane's value-level test (accept on datum
signer + at-deadline; reject on wrong signer; reject at deadline−1, the
inclusive-boundary tick). The new `_ref` variants fail closed at **both**
collect sites (`lower.ml:968-980`, `lower.ml:1317-1329`) — I ran
`pascard_main.exe check` on the exact fixture: exit 1, `PC-LOWER` message
naming `VestingDatum.beneficiary` and the in-file-declaration remedy; the lane
test additionally asserts no artifact is produced. `current_types` timing is
correct: `program_prep`'s action installs header types **before** body items
reduce (`parser.mly:2223-2232`), so in-file record resolution inside
`locked_require_stmt` sees them (confirmed by the compiled declared-record
test). The assignment placeholder is real: `Bind (x, Cardano_always_accept)`
walks the pre-existing `rewrite_cardano_bools` (`parse_checked.ml:172-186`),
which **drops** polarity-carrying lets entirely — "zero runtime presence" is
mechanically accurate, matching the pinned parse output
(`body: [require-cardano; require-cardano; accept]`). The `assert false` arms
in `locked_assignment` are unreachable-by-construction guards, not swallowed
errors. Header-order validation (era required, Spending purpose if declared,
lone params item) and duplicate-uses/var checks all raise located
`PASC-E23xx`/`PASC-E2303` diagnostics; no silent fallbacks found.

## D. Test quality — PASS

`test_qr_locked_route.ml` (453 lines, 11 cases) is what the WO demands:
concrete-case semantic assertions through compile+evaluate (not structural
smoke), four located-diagnostic tests asserting exact `line:col`, fixture
parse pin with pinned stdout, FC00–FC07 regression, FC01-claim residual check.

Checks I ran (all in the worktree, serialized):

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0 (green).
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/pascard/` → exit 1
  with exactly three failing executables, matching
  `base-test-failures.txt:10,11,13` verbatim: `flagship-envelope:5`
  (FC01 ceiling 245323 > 30000, recorded "re-pin deliberately"),
  `threshold-v2:15`, `pascard-pc03-installed-api:0` (CMI-digest "not equal"
  on `Cabol_pascard__Lower` — expected: the lane edited
  `lower.ml`/`ast.mli`/`pascard.mli`; re-pin is the controller's merge job per
  the R-P precedent). **Zero new failing signatures**; dune echoes no output
  for passing actions, so nothing else failed.
- New stanza test: the report's spelling
  `dune test -j 1 test/pascard/test_qr_locked_route.exe` does not resolve as a
  dune target in this tree ("does not match any known test") — I reproduced the
  stanza's action exactly (`PASCARD_PUBLIC_CLI`/`PASCARD_WORKSPACE_ROOT` set,
  run from `test/pascard/`): `Ran: 11 tests in: 0.80 seconds. OK`, exit 0.
  (My env-starved direct runs of other stanzas' executables without their
  injected env vars produce spurious failures — e.g. the QR exe itself exits 2
  unset — so those are not evidence; dune's own run is the gate.)

## Findings

1. **minor (admitted; verified true and harmless)** — The Pascal-layout var
   section (`var` alone on its line, one `name: Type;` per line) is accepted
   for **scalar** `integer`/`boolean` bindings with no locked-surface state.
   Probe P1 (`plutus v3 / purpose spending / params Context / var⏎x: INTEGER;⏎begin
   accept end.`): base exit 1 `PASC-E2001 6:1` → HEAD **exit 0**. Cause:
   `wirth_var_decl_opt`'s new production (`parser.mly:2355`) goes through
   `locked_var_line` (`parser.mly:2359`), whose `var_decl` scalar path emits
   `Bind`s without consulting `current_locked` — only the dotted arm calls
   `locked_register_var` (`parser.mly:2310-2336`). The layout is a
   locked-surface spelling (fixture:6-8) and the report admits exactly this in
   §6.4(b), but the acceptance is broader than the fixture's spellings (dotted
   types only) and ungated by the locked params line, unlike every other
   locked body form. No pinned surface is affected (corpus HOLD 154, FC
   regression, fixture bytes and parse output unchanged). Not blocking; the
   controller may accept the documented generalization or ask a follow-up lane
   to gate scalar entries on `current_locked`.
2. **minor** — Semantics-table row F4 understates the implemented acceptance:
   it declares the form "one `name: Mod.Type;` per line" while scalar entries
   also parse in the layout (finding 1). The admission lives only in §6.4(b);
   the table and the admission should be reconciled when the controller applies
   the REGISTER PROPOSAL.
3. **minor (pre-existing, documented)** — `pascard-pc03-installed-api:0` fails
   as the documented CMI-digest class; `flagship-envelope:5`/`threshold-v2:15`
   reproduce as recorded base signatures. Zero new signatures in
   `test/pascard/` (I verified). Controller re-pins at merge, as recorded for
   R-P.
4. **minor (reporting precision)** — The report's test-evidence command
   `dune test -j 1 test/pascard/test_qr_locked_route.exe` does not resolve as
   a dune test target in this tree; the 11/11 result is real (reproduced via
   the stanza's action) but the command as written is not reproducible
   verbatim.
5. **cosmetic** — The new stanza's comment says the executable "runs
   sequentially", but unlike sibling stanzas it does not set
   `OUNIT_RUNNER=sequential` (`test/pascard/dune:731-748`); `run_test_tt_main`
   is sequential by default, and the observed run was sequential. Comment-only
   imprecision.

**Honesty of the report**: judged high. Every claim I tested reproduced (pins,
sweep numbers, failure signatures, conflict count, the two still-rejected
corpus rows and their diagnostics, the fail-closed fixture refusal, the
ungated scalar layout). The two real limitations (module-imported records
fail-closed at compile; the Menhir-lattice spelling constraint for in-file
records) are admitted, scoped, and genuinely true — the exact fixture parses
but cannot compile by design, which the WO's parse-route mission permits and
the report states plainly. Nothing found in the diff was hidden.

## Operational notes

- The worktree's `work-orders/` directory predates W3-QR dispatch (no
  `WO-QR-*.md` locally); the integration-branch controller copy I reviewed
  against contains no mid-lane ACL amendment for this lane, and the diff needs
  none.
- A temporary detached worktree at `b85d0864` was built in `/tmp` for the
  base-vs-HEAD probes and removed afterwards; the lane branch, its files, and
  the controller repo were not modified by this review. The only file this
  review adds is this dossier.
- Not run (out of reviewer scope, controller's merge gate): the full-repo
  `dune test -j 1` failure-set check and golden regeneration (this WO flags no
  codegen impact; no golden files are touched by the diff).
