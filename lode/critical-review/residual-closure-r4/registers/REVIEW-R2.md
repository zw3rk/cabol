verdict: ACCEPT
# R4 register application: round-2 narrow re-review
reviewer: gpt-6.1-sol (codex CLI, fresh context, round-2 narrow re-review of F1 to F6; assigned by the user on 2026-10-13)

## scope

Read round 1's complete F1–F6 section and `git show 39a69fc07`. Reviewed clean `family/rc-registers` at `39a69fc075f9b9c7c1ba037f718bdcb9f0695752`. The commit changes only the five registers (`adabasic.md`, `cabol.md`, `cardalog.md`, `karda.md`, `pascard.md`) under `lode/language-family/corpus-translation-2026-09-17/sections/` and `lode/language-family/residual-closure-2026-10-05/lanes/R4-CENSUS-REGISTER-NUMBERS.md`; no file modes change. Reversing exactly F1–F6 and the two moved table cells restores every parent file byte for byte. Nothing else changed; existing provenance is retained.

Evidence root:

```sh
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/registers-r2-probes
BIN=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin2
python3 "$P/text_checks.py"
python3 "$P/truth_probes.py"
```

Both commands exit 0. Exact comparisons, commands, supplied data and fresh outputs are in `text-results.json`, `truth-results.json`, and the probe sources under `$P`.

## F1 to F6

Character comparison: F1's two sentences each contain five Markdown soft newlines in place of the required quotation's spaces; F2 contains one between `Reserved` and `definition`. These are physical wrapping differences only, consistent with round 1's quoted current text also joining register soft wraps. Joining only those newlines yields character-for-character equality, without other whitespace normalization. F3/F4 code lines and all nine F5/F6 sentences match raw bytes.

| Finding | Applied exactly | True | Evidence |
|---|---|---|---|
| F1 | Yes, sentence text; wrapping disclosed above | Yes | `cardalog.md:1560–1571`; `cardano_relations.ml:1254–1262,2553–2557,2633–2666` counts rows from the shared decoded fixture. Fresh library: case-equivalent names → 2; identical rows → 2; repeated names plus burns → 3; burn alone → 1; absent policy/fixture → no result. Unbound input → CLOG-E2301. |
| F2 | Yes, sentence text; wrapping disclosed above | Yes | `cardalog.md:1571–1572`; source enforcement at `cardano_relations.ml:1002–1007,3268–3272`. Fresh source Fact and Rule probes both return CLOG-E2508. Standing status is unchanged. |
| F3 | Yes | Yes | Exact current DO at `cardalog.md:1579`, with only the documented 56-hex placeholder expanded and ordinary tx_signatory declaration added, passes the actual library checker/reference executor: one row → `one_name rows=()`; two rows/absent fixture → no solution. Literal output still returns CLOG-E2301. |
| F4 | Yes | Yes | Exact register example extracted to `$P/krd34-do.karda`; `"$BIN/karda" check krd34-do.karda` → exit 0, `ok: krd34-do.karda`; `"$BIN/karda" compile krd34-do.karda -o krd34-do.karda.uplc` → exit 0, `stamp=[RESIDUAL-SC] ok`. Fresh `pluc --timeout 5` evaluation of that emitted artifact: 4 bytes → exit 1/error term; 5 bytes → exit 0/unit; 3 bytes → exit 1/error term. Caption retained. |
| F5 | Yes, all seven sentences | Yes | Exact provenance append comparison; inspected only the seven named title/layout/pointer differences against their R4MV/R4RI/R4PI/R4BS proposal passages. They describe the retained edits accurately; the expanded R4BS dispositions path exists. |
| F6 | Yes, both sentences | Yes | CLG-29/KRD-34 provenance describes the freshly verified corrections; all prior provenance bytes remain. Only the two moved table references change. |

Library evidence uses the existing `cabol/_build/install/default/lib/cabol/cardalog/cabol_cardalog.cma` through `ocaml`, without a build. All ten relevant CMT source digests match this worktree, including `cardano_relations`: source and compiled `a8773b29d7b951b1b50f32d6ea5cf354`. Thirteen focused checked/reference or rejection probes pass. Compiler/interpreter subprocesses were bounded to 30 seconds; evaluator subprocesses to 10 seconds with `pluc --timeout 5`.

## table check

All 20 `Register file and line` cells point at their entry's title line. Only CLG-30 moves `cardalog.md:1588` → `:1589`, and CLG-31 moves `:1603` → `:1604`; every other cell and all non-cell table bytes are unchanged. Exact title strings are retained in `text-results.json`.

## findings

None requiring revision. The disclosed soft wrapping changes no required sentence text. The register application can be merged.

## what you did not check

Did not reopen numbering, other entries' fidelity, KRD-33/CBL-47 corrections, or the citation rewrite. No new review dimensions, full suites, historical requalification, public CardaLog census-route claim, or release qualification. No dune, lake, build, commit, or source edit. New probes/output exist only under `$P`; this dossier is the only worktree change.
