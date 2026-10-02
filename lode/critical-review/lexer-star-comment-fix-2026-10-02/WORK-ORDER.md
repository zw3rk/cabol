# WORK ORDER — Lexer: `*` before column 20 silently eaten as comment (HIGH, shared substrate)

**Date:** 2026-10-02 · **Implementor:** mus · **Controller:** kimi ·
**No commits.** GAPS.md 2026-10-01 entry (HIGH — silent miscompile
hazard, the Plutus/UPLC line is equally exposed). User-directed fix.

## Defect

`src/parser/lexer.mll:121-131` treats ANY `*` beginning before column
20 as a comment start (a deliberate CABOL leniency beyond COBOL's
column-7 indicator area — see the DEF-C-10 comment). Consequence:
`COMPUTE C = A * B` written at an early column silently becomes
`COMPUTE C = A` — a silent miscompile with no diagnostic.

## Fix rule (precise)

A `*` starts a comment ONLY when it is the FIRST non-whitespace
character on its line (full-line comment), preserving today's comment
usage at any column. A `*` appearing AFTER any token on the same line
is ALWAYS the multiply operator, at any column. (This is the minimal
rule that kills the miscompile without breaking existing corpora;
do NOT restrict comments to column 7 — that would break sources that
use later-column full-line comments.)

Check the same hazard for `/` (COBOL's other indicator-area comment
char) in the same lexer region — if the lexer gives `/` comment
semantics before column 20 after tokens, fix identically; if `/` is
already token-safe, say so with the lexer rule citation.

## Tests

- `COMPUTE C = A * B` at columns 1..20 — every column parses as
  multiply (golden: the multiplication survives end-to-end; pick a
  UPLC-side and a Midnight-side assertion so both consumers of the
  shared lexer are pinned).
- Full-line `* comment` at columns 1, 7, 19, 20+ — still comments.
- Inline `A * B  * trailing comment` — parses as multiply, trailing
  `*` after tokens is NOT a comment (pin the honest behavior; if a
  trailing-comment capability is desired it must come from explicit
  syntax, not position).
- Existing suite green — the corpus itself is the regression net for
  comment usage.

## Acceptance

- Lexer diff minimal and local; DEF-C-10 comment updated to the new
  rule. Tests above green. FULL gate: `test_midnight.exe` suite green
  both configs AND the main suite + property harness (`test/property`)
  green — the lexer is shared substrate, so every consumer runs.
  `dune build -j 1`, load < 40 for full runs.
- Dossier EVIDENCE.md: before/after lexer behavior on the GAPS
  witness, column-matrix test evidence, suite logs; GAPS.md entry
  updated to RESOLVED by controller after verification.

## Boundaries

Writes: `src/parser/**`, test files, `test/golden/**` (only if a
golden genuinely depended on the quirk — each such re-bless needs a
structural audit + dossier line), dossier dir, build scratch. STOP if
the fix needs anything beyond parser/tests. No commits.
