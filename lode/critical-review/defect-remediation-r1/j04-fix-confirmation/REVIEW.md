# DEF-J-04 karda grammar fix — focused confirmation review

**Verdict: ACCEPT** (5/5 ask checks verified by reading the range diff and
the fix-commit tree; gates not executed — this review ran build-free per its
instructions; findings below are non-blocking notes)

- Reviewed commit: `01e369b170279410e2ff07217aa954ab8b8046c6`
  (`fix(karda): DEF-J-04 -o flag grammar fix (breaking change,
  user-approved)`) on `family/karda-j04-fix`, worktree
  `cabol-karda-j04-fix` (clean at HEAD = `01e369b1`).
- Parent verified: `git rev-parse 01e369b1^` →
  `d339b78948f80a45d02cd6af20c86c936a000380` (the karda defect-r1 head
  carrying the J-04 revert, per the r1 WO-J review).
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28
  direction (fourth substitution, CLAUDE.md); date 2026-09-30.
- Provenance of the breaking change: the ask states it is user-approved
  under packet rule 5; packet
  `lode/DEFECT-REMEDIATION-PACKET-2026-09-27.md:45-48` (rule 5) requires
  user review plus a commit-message record — the commit subject says
  "(breaking change, user-approved)" and the body explains the grammar
  change. Rule satisfied as far as a build-free review can check.
- Method: full range diff read (`git diff d339b7894..01e369b1`); source
  and tests read at the fix commit via `git show 01e369b1:<path>`;
  parent-tree comparisons via `git show d339b7894:<path>`; no builds, no
  test runs (instructions forbade them).

## Check 1 — only the two named files changed: PASS

Command: `git -C …/cabol-karda-j04-fix diff --stat d339b7894..01e369b1`:

```
 src/karda/karda_main.ml         |  6 +++++-
 test/karda/test_k1f_fc05_cli.ml | 36 +++++++++++++++++++++++++++++---------
 2 files changed, 32 insertions(+), 10 deletions(-)
```

Exactly `src/karda/karda_main.ml` and `test/karda/test_k1f_fc05_cli.ml`,
both inside the karda lane ACL (`src/karda` `test/karda`).

## Check 2 — the is_flag guard: PASS

At `01e369b1:src/karda/karda_main.ml:1020`, inside
`parse_legacy_compile_args`:

```ocaml
let is_flag value = String.length value > 0 && value.[0] = '-' in
```

and the `-o` arm at `:1056-1059`:

```ocaml
| "-o" :: out_path :: rest ->
    if is_flag out_path then missing_value "-o"
    else if out <> None then Error "karda compile: duplicate -o"
    else loop path (Some out_path) map_output beneficiary minimum deadline mode rest
```

`missing_value` (`:1015-1016`) yields
`Error "karda compile: -o requires an argument"`. The guard fires before
consumption and before the duplicate-`-o` check, so a dash-leading token
after `-o` is reported as a missing value instead of being swallowed as
the output path. The helper mirrors the newer parser's pre-existing
`is_flag` (parent `d339b7894:karda_main.ml:1126`; unchanged at the fix
commit as `:1130`) — the new comment at `:1017-1019` says exactly this.

## Check 3 — updated tests pin the new grammar: PASS

At `01e369b1:test/karda/test_k1f_fc05_cli.ml`:

- Non-dash output paths work:
  - `with_legacy_token_cli` (`:205-240`) now compiles with
    `-o x.uplc` plus `--beneficiary -x --minimum 5 --deadline 10`
    (`:225-226`); `test_legacy_token_compatibility` (`:360-386`) asserts
    exit 0, stdout `stamp=[RESIDUAL-SC] ok\n`, the CPS stderr note, and a
    byte-identical artifact vs the in-process `Surface.compile_auto`
    specialized with beneficiary `"-x"` (`:370-377`) — single-dash values
    in non-`-o` slots stay legal and pinned.
  - `with_legacy_flagship_output_cli` (`:242-273`) now uses
    `-o flagship.uplc` (`:263`);
    `test_fc03_flagship_output_compatibility` (`:388-397`) asserts exit 0,
    empty stderr, and the byte-identical artifact.
- Dash-leading value after `-o` refused, end-to-end through the shipped
  binary: new block at `:378-386` runs
  `with_cli ~source:fc01_source ~args:[ "-o"; "--x" ] ~output:false`,
  which shells out to the built `src/karda/karda_main.exe`
  (`Sys.command`, `:167-171`) with `compile <src> -o --x` — the legacy
  route, no newer-flag tokens present. It asserts exit status 1, stdout
  exactly `""`, stderr exactly
  `"karda compile: -o requires an argument\n"`, and no artifact at the
  default output path. Pre-fix behavior for the same argv consumed
  `--x` as the path and exited 0 with a nonempty stdout stamp, so these
  assertions genuinely distinguish old from new grammar.

## Check 4 — A1 header tokens untouched: PASS (with a scoping note)

The term "A1 header tokens" is not defined in the defect packet (none of
DEF-J-01..09 mentions it; `DEFECT-REMEDIATION-PACKET-2026-09-27.md:1170-1219`);
I read it against the corpus A1 provenance-header convention
(`lode/language-family/corpus-translation-2026-09-17/STYLE-GUIDE.md`,
checklist item A1) and, locally, any header/provenance/stamp tokens.
Verified on every reading:

- `git grep -n 'A1' 01e369b1 -- src/karda test/karda` → zero matches: no
  A1 tokens exist in either changed package at the fix commit, so none
  could be touched.
- The complete range diff (read in full) contains no change to any
  header banner, provenance field, or honesty-stamp token; the artifact
  assertions that survive (`stamp=[RESIDUAL-SC] ok\n`, byte-identical
  `assert_artifact`) keep their tokens unchanged — only output filenames
  and assertion message strings were updated.

## Check 5 — no effect on non-(-o) flag handling: PASS

- Inside `parse_legacy_compile_args`, `is_flag` is referenced at exactly
  one arm — `:1057`, the `-o` arm (`git grep -n 'is_flag' 01e369b1 --
  src/karda/` lists only `:1020` def and `:1057` use inside this
  function; every other hit at `:1130+` belongs to the newer parser).
- The other value-consuming arms keep their pre-existing inline guards,
  unchanged by the diff (read in full at `:1062-1085`): `--map-output`
  rejects any leading `-` (`:1063`), while `--mode`/`--beneficiary`/
  `--minimum`/`--deadline` reject only `--`-prefixed tokens. The
  deliberate asymmetry the r1 review documented — `--beneficiary -x`
  still accepts a single-dash value — is preserved and still pinned by
  the updated `test_legacy_token_compatibility`.
- The newer parser's `is_flag` pre-existed (parent `:1126`); the fix adds
  the helper only to the legacy parser. Fallback arms (unknown flag,
  positional file) and the trailing-`-o` singleton arm (`:1060`) are
  untouched.

## Gates — NOT RUN

The ask ran build-free, so I executed neither `dune build` nor the karda
test suite. The commit message records: `direnv exec . dune build -j 1`
exit 0; `make test-karda` (sequential OUnit runner) exit 0, k1f-fc05-cli
14/14, Failures: 0. That is commit-message evidence only, not something
this review verified.

## Non-blocking notes

- Scope of the refusal: `-o -x` (single dash) is now refused too,
  matching `--map-output`'s legacy guard semantics — consistent within
  this parser, and a legitimate consequence of the user-approved
  breaking change: dash-leading output filenames now need a `./` prefix.
- Precedence: `compile a.karda -o foo -o --bar` now reports the
  missing-value error rather than "duplicate -o" (flag guard first at
  `:1057`). Sensible; the error still names `-o`.
- The new rejection block asserts `rejected.artifact = None` at
  `<source>.uplc` (the default output path with `~output:false`);
  pre-fix that check alone would also have passed (output went to a file
  named `--x`), but the exit-1/stdout-empty/exact-stderr assertions
  carry the discrimination, so the pin is sound.
