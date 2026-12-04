# CABOL Family-site

Dark technical static site for the CABOL language family.

## View Locally

Open `index.html` in a browser:

```
open index.html
```

Or serve:

```
cd docs/family-site
python3 -m http.server 8765
```

Then visit http://localhost:8765

## Files

- `index.html` — main landing page (already designed)
- `matrix.html` — honest feature matrix across the CABOL family
- `portfolio.html` — interactive FC00–FC07 source comparison with language and variant tabs (regenerate with `make generate-family-site`)
- `binding.html` — “Binding the Script Arguments”: six languages × six policies, with a k/q `$` note (regenerate with `make generate-family-site`; originally Claude artifact `91e40df0-3888-45a6-b7b3-1b5380dc3502`)
- `assets/site.css` — dark slate/cyan theme, sticky header, responsive grid
- `assets/highlight.js` — dialect highlighter (`CabolHighlight`); used by language pages and the generated portfolio
- `README.md` — this file

## Honesty Note

The feature matrix (matrix.html) reflects the honest state of the family as of 2026-08-07.
Each language is given fair credit for what it supports and clear marking of what is partial or not yet present.

## Matrix Link

[Open the feature matrix](matrix.html) to see the detailed honest self-assessment.

## Contract Comparison

[Open the contract comparison](portfolio.html) to switch between the tracked
PasCard, AdaBasic, Karda, and CardaLog source for each family contract. The
page keeps partial and missing ports visible; source presence is not presented
as public-example qualification.

## Status Colors

| Status        | Meaning                              |
|---------------|--------------------------------------|
| ✅ Supported  | Fully implemented and tested        |
| 🟡 Partial    | In progress or limited scope        |
| ⬜ Not yet    | Planned, not present                 |
| 🟣 Residual   | Core to the residual framework       |
| 🔵 Teaching   | Exists for teaching/demonstration    |

## Languages Covered

- **PasCard** — refinement of Plutus scripting, ~249 tests
- **AdaBasic** — structured BASIC-inspired (ADA + BASIC), FOR EACH residual, ~158 tests
- **Karda** — Constr-row / biloc focus
- **CardaLog** — FACT / RULE / EXPLAIN + thin CLI
- **CABOL host** — teaching compiler with LSP + Blaster

## Requirements

- Modern browser
- Python ≥ 3.6 (for `http.server` only; not required to view)
