# WORK ORDER — close L2-D001: make the family ports traverse each language's grammar

**Status:** open. **Blocks:** every L2 promotion, in all four languages.
**Opened:** 2026-08-18, after independent review measured the real figure.

## Why this exists

L2 requires "the exact source bytes pass through the public located parser,
checker, typed/domain IR, lowering, and shared backend", and states that no
"privileged line scanner may substitute for the normal route".

Measured at HEAD by `test_cells_accepted_by_the_language_grammar`:

| | cells accepted by the language's own grammar |
|---|---|
| PasCard | 4 of 8 — FC01, FC03, FC05, FC07 |
| Karda | 1 of 8 — FC03 (canonical array syntax, landed 2026-08-18) |
| AdaBasic | 0 of 8 |
| CardaLog | 0 of 8 |
| **total** | **5 of 32** |

The other 27 reach a residual line scanner: before the grammar in AdaBasic
(`surface.ml:2167`) and CardaLog (`surface.ml:1105`), as a fallback in PasCard
(`smoke.ml:809`) and Karda. So the frequently-quoted "32/32 compile through
their own public entry point" is true of the *function* and false of the
*route*.

## Worked precedent — Karda FC03

Already done, and it is the pattern for the rest. The port was rewritten from
the line-scanned `SIGNER-COUNT 2 OF "a1" "a2" "a3"` into canonical array
syntax, which traverses `Syntax.parse` → typed check →
`Semantic_specialization.classify` → FC03 typed plan → shared backend.

Two lessons that will recur:

1. **Verify the policy before switching.** The canonical and line-scanned
   forms were compared on 2-of-3, 3-of-3, 1-of-3, none and an unrelated
   signer, and only then swapped.
2. **Expect to find language gaps.** Canonical Karda accepted no comments at
   all — not `%`, which every checked-in Karda source uses, nor `//` — and
   failed *silently*, falling back to the vector parser and reporting
   "expected SIGNER|PAID-TO|…" with nothing about comments. Fixed as part of
   the port.

It also lowers independently (61,848 bytes vs 5,722), which is the first
partial fix for L3-D001: FC03 is now the one contract where cross-language
agreement is a real result rather than one artifact evaluated four times.

## PasCard — 4 cells, 5 missing keywords

The grammar has exactly four Cardano predicates: `Cardano_signed_by`,
`Cardano_signer_count_at_least`, `Cardano_validity_starts_at_or_after`,
`Cardano_value_paid_to_at_least` (`ast.ml:34`). Missing:

| Cell | Keyword(s) absent from `lexer.mll` / `parser.mly` |
|------|--------------------------------------------------|
| FC00 | `require-always-accept` |
| FC02 | `require-tx-redeemer-message` |
| FC04 | `require-authority`, `require-mints-one` |
| FC06 | `require-tx-redeemer-sha256` |

Each keyword needs, and this is the part that makes it a real change rather
than a patch:

1. a constructor in `ast.ml` **and** `ast.mli`, kept in sync;
2. a token in `lexer.mll` and in `parser.mly`, plus a `simple_require` rule;
3. a `collect` case in `lower.ml:745`, and a plan that can carry it — FC00
   in particular does not fit `Scalar`/`Threshold`, since `lower.ml:797`
   rejects a predicate-free plan with "canonical plan has no predicates";
4. both `pretty.ml` sites (`:64`, `:247`);
5. the exhaustiveness sites CLAUDE.md lists for new AST variants:
   `add_locations*.ml`, `statement_locations.ml`, `lsp_utils.ml`,
   `diagnostics.ml`, `validator.ml`;
6. roughly 13 further sites that match on the lowered plan.

Do **not** shortcut FC00 by deleting `require-always-accept` from the port so
that a bare `accept` parses. That reopens W10-D007: bare `accept` takes the
host path and produces no residual at all.

## Karda — 7 cells

FC01 and FC05 already have canonical routes, but
`Surface.compile_auto` raises `KARD-E2213` for them unless a compile-time
specialization is supplied (`surface.ml:966`), so a checked-in canonical source
cannot compile through plain `compile`. Either the source must be able to
carry its own parameters, or the specialization must be derivable from it.
FC00, FC02, FC04, FC06, FC07 have no canonical route at all
(`Semantic_specialization.classify` returns `Fc01 | Fc03 | Fc05 | None`).

## AdaBasic and CardaLog — 8 cells each, nothing yet

Both try the line scanner *before* their own parser, so every port is
line-scanned today. CardaLog's real grammar is `PREDICATE / COLUMN / FACT /
THRESHOLD`; `tx_signed_by(ben).` is a line pattern, not CardaLog syntax. These
two are the largest share of the remaining 27 and need the most design: decide
what the canonical spelling of each policy is in each language before writing
any ports.

## Definition of done

- `test_cells_accepted_by_the_language_grammar` pins 32 of 32.
- `test_family_cells_share_one_backend_artifact` lists every contract, at
  which point L3-D001 is closed too and cross-language agreement means
  something for all eight.
- Every port keeps its policy: verify against the existing vectors *before*
  swapping, as was done for Karda FC03.
