# LANE REVIEW — V-K (karda checked value views), gap-closure W1

reviewer: GLM-5.3 (gap-closure w1 lane review, fresh context)
worktree: `/Users/angerman/Projects/zw3rk/cabol-vk-gap01`, branch `family/vk-gap01`
range: `0de2afb39b6ebe75eaf2eae2b4253ea33d41fb19..HEAD` (4 commits:
`6f886c520`, `ab71835dd`, `0d52875ff`, `241fc2611`)

## Verdict: REVISE

The implementation is correct, additive-only held everywhere I could
attack it, the ACL is clean, and the report is honest (every limitation
in it that I could check verified true). One blocking finding keeps this
from ACCEPT: the WO's definition of done requires, per view, "(c) a
located diagnostic test for a malformed key/structure", and two of the
four key spellings — `asset` (both domains) — plus the `mint`-domain
key-set branch have no malformed-use test pinning their refusals. I
probed those branches myself and they behave correctly, so this is
regression insurance, not broken surface — but the DoD is the contract
and the fix is ~3 test assertions.

## Findings

1. **BLOCKING (fixable, tests only) — per-view located-diagnostic
   coverage incomplete against WO-VK DoD (c).**
   `test/karda/test_value_views.ml:518-597` (`test_located_diagnostics`)
   pins malformed uses for `lovelace_at` (E2702 width at :544, E2703
   shadowing at :552), `asset_at` (E2701 arity at :538), `count_at`
   (E2705 script party at :548), unknown key/domain (E2700 at :520/:526),
   plus consumption/unit/parse refusals. Not pinned anywhere: a
   malformed use through `` tx[`outputs;`asset(...)] `` (the arity arm
   `src/karda/typed.ml:259`), one through `` tx[`mint;`asset(...)] ``
   (arm `src/karda/typed.ml:265`), and the mint-domain unknown-key
   branch (`src/karda/typed.ml:271`); no inputs-side spelling appears in
   a diagnostic test either (inputs share the side-parameterized arms
   with outputs, so that half is defensible, but the two `asset` arms
   are distinct match branches). I ran the branches by hand and both
   refuse correctly with located spans:
   `KARD-E2700 line 2, column 17-…: unknown checked-view key `count_at`
   for `mint`…` and `KARD-E2701 line 2, column 24-…: checked view
   `outputs;asset takes 2 arguments, got 1` — so the finding is
   coverage, not behavior. Fix: add ~3 `assert_refusal` cases
   (`asset` arity on outputs, `asset` arity/width on mint, and ideally
   one inputs-side malformed spelling) to
   `test_located_diagnostics`.

2. **MINOR — diagnostic position assertions are line-level, not exact
   columns.** `assert_refusal` (`test/karda/test_value_views.ml:194-203`)
   checks the KARD code plus a `"line 2, column"` substring; COMMON-LAWS
   ("value-level tests") asks for exact `file:line:col` positions. The
   errors do carry exact spans (my probes show
   `KARD-E2700 line 2, column 11-line 2, column 19` on the domain's own
   span), so pinning e.g. `"line 2, column 11"` for one case per new
   form would harden against span regressions.

3. **MINOR (observation, no action required this lane) — the emitted
   residual trips two backend structure warnings.**
   `dune exec karda -- compile` on a minimal lovelace view prints
   `warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 50
   levels (recommended max: 20)` and `Excessive builtin applications:
   59`. The residual is a fix-point walk (the substrate's own shape),
   stamps `[RESIDUAL-SC] ok`, and evaluates correctly; recording so the
   optimization lanes see it.

Non-findings I attacked and cleared: route ownership by mention cannot
silently drop a require — `Typed.validate_checked_program_layout`
(`src/karda/typed.ml:1416`) refuses multiple requires (KARD-E2204) and
`require_always_accept` (KARD-E2624) before fusion; a flagship-vocabulary
program mixed with a view refuses fail-closed (probe below, E2015) rather
than producing an artifact; an unused extra view binding compiles (a
binding is a pure read — semantically inert); comparison polarity
`PLt/PLte literal, view` is correct (strict boundary tests: `> 999`
accepts at 1000, `> 1000` rejects); the lane's address/credential walk
mirrors the substrate's `value_paid_to_pubkey_lookup`
(`src/cps/transform_v3_helpers.ml:1014-1110`) field-for-field, and
inputs resolve TxOut at TxInInfo field 1 exactly as the substrate does
(`src/cps/transform_v3_helpers.ml:895-897`); the commit-2→3 "input-walker
WF fix" repaired a real defect (the non-match branch recursed with an
accumulator bound only on the match branch) and the final shape recurses
once outside the branch, matching the substrate.

## Checks run (all in the lane worktree, serialized, DUNE_CACHE=enabled)

- **ACL scope**: `git diff --name-only 0de2afb39..HEAD | grep -v
  '^(src/karda/|test/karda/|…VK-REPORT.md$)'` → "NO out-of-ACL paths".
  The report claims no ACL amendments and needs none; no controller
  ruling to cross-check.
- **Fixture pins**: `shasum -a 256` on the five locked fixtures at HEAD
  equals both the report §4 table and `git show 0de2afb39:<fixture> |
  shasum -a 256` (e.g. karda
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`,
  cabol `e04afa5e…`, pascard `3a8ae2ce…`, abas `964b9604…`, clog
  `a806be07…`). Route exits, all 1:
  `cabol -- parse` → `[CABOL-SYNTAX-ERROR] …:10:36`;
  `pascard -- parse` → `[PASC-E2001] …:2:5`;
  `adabasic -- parse` → `[ABAS-E2101] …:2:1`;
  `karda -- check` → `karda syntax line 1, column 1-line 1, column 1:
  unexpected character` (byte-identical to the HARNESS baseline);
  `cardalog -- check` → `CLOG-LC2-E-PARSE …:1:33: invalid character '['`.
- **Commits/push**: `git log --format=full` over the range — 4 commits,
  plain author, no `Co-authored-by:`/attribution trailers;
  `git branch -vv` → `family/vk-gap01` with no upstream; no
  `branch.family/vk-gap01.remote` config. Not pushed.
- **Additive-only, parser**: base `src/karda/syntax.ml` (git show
  0de2afb39) has no `Ident "tx"` case — `tx` fell to
  `parse_primary_after_ident` → `Name "tx"`, and a following `[` hit
  `unexpected text after expression` (base line 636); the hyphen-lexer
  rationale for underscore keys is real (`src/karda/syntax.ml:212-222`
  reads `-` as a signed-integer start). `tx[`validity;`from]` (parse
  refusal at base) now refuses at typing `KARD-E2700` at the domain's
  own span — still a rejection, fail-closed.
- **Corpus spot-checks** (read-only, exits vs each unit's
  VERIFICATION.md): `karda -- check` on CU-005, CU-026, CU-045, CU-084,
  CU-116 → all exit 1 with the recorded baseline diagnostic `karda
  syntax line 1, column 1-line 1, column 1: unexpected character`
  (`parse-rejected-route-prelock`). Route behavior unchanged.
- **Lane tests**: `DUNE_CACHE=enabled direnv exec . dune test -j 1
  test/karda/` → exit 0 (dune silent on success; I re-ran it to confirm
  the empty output was not a filter artifact). Direct:
  `dune exec test/karda/test_value_views.exe` →
  `Ran: 12 tests in: 0.26 seconds. / OK`. I did not run the whole-repo
  suite (controller's job at merge); the report's 13 non-karda
  pre-existing failures are consistent with the diff scope — the lane
  changed no non-karda path, and the karda scope is green.
- **Probes**: minimal view module `karda check` → exit 0;
  flagship-vocabulary + view mix → exit 1 `KARD-E2015 … lovelace'
  requires scalar Value` (fail-closed, no artifact);
  `tx[`validity;`from]` → exit 1 `KARD-E2700 line 2, column 11-line 2,
  column 19: unknown checked-view domain` (fail-closed);
  `mint;`count_at(p)` → E2700 mint-key refusal; `outputs;`asset(cs)`
  (1 arg) → E2701 arity refusal; `karda compile … -o … --map-output …`
  → exit 0, `stamp=[RESIDUAL-SC] ok`, UPLC `(program 1.1.0 (lam ctx_0
  …v3txInfo…`), Source Map `"version": 3` emitted;
  `karda eval` on a view program → exit 3 (exactly as report finding 6
  records).
- **Goldens**: `ls test/karda/*.golden` → only `audit_fc0{1,3,5}.{json,text}.golden`
  (audit rows, no `.uplc` golden corpus) — report finding 5 accurate.

## Report honesty

The report is accurate and complete on every point I could verify: file
list matches the diff; the semantics table matches the code (short-
circuit composition, absent-asset-0, fail-closed-on-access, no-cap
walks, negative burn reads); the own-script refusal (E2705) is shipped
and pinned by test rather than approximated (WO constraint 4); the
locked-skeleton deviation in DoD (a) is reasoned from COMMON-LAWS' own
fixture-pin law (the locked fixture must keep rejecting; the skeleton
route is Q-R's) and CLI-verified instead; eval-not-wired (finding 6),
no-goldens (finding 5), and pre-existing non-karda breakage (finding 3)
all check out. No hidden limitations found in the diff.

## Summary for the controller

Merge-blocking only on the test-coverage finding (1); findings 2–3 are
optional hardening/records. The register proposal (KRD-20 + KRD-15(5)/(6)
amendment) is consistent with what shipped and with the KRD-06/KRD-09/
KRD-10/KRD-16 register rows it cites.
