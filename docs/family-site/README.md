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

- `index.html` — main landing page, with the v0.2.0 open-world status banner
- `matrix.html` — honest feature matrix across the CABOL family (rows are the 2026-08-07 snapshot; a v0.2.0 status note sits above them)
- `pascard.html`, `adabasic.html`, `karda.html`, `cardalog.html` — one page per sibling frontend, each with a v0.2.0 status banner
- `vault.html` — “Vested Vault stages”: a **historical** multi-frontend showcase (S1 host fold → S2 fixture residual → S3 residual SC composite) written before the locked surface; its retired spellings are not release surface
- `portfolio.html` — interactive FC00–FC07 source comparison with language and variant tabs (regenerate with `make generate-family-site`)
- `binding.html` — “Binding the Script Arguments”: six languages × six policies, with a k/q `$` note (regenerate with `make generate-family-site`; originally Claude artifact `91e40df0-3888-45a6-b7b3-1b5380dc3502`)
- `assets/site.css` — dark slate/cyan theme, sticky header, responsive grid
- `assets/highlight.js` — dialect highlighter (`CabolHighlight`); used by language pages and the generated portfolio
- `README.md` — this file

## Honesty Note

The status vocabulary (supported / partial / absent / residual / teaching) is the
residual honesty bar set on 2026-08-07. The matrix rows (matrix.html) are still
that snapshot and were not re-scored for v0.2.0; they show pre-locked spellings.

## v0.2.0 Open-World Status (2026-12-14)

All five compilers (CABOL, PasCard, AdaBasic, Karda, CardaLog) lower through the
shared `Cardano_ir` → CPS → `compile_from_cps` path. Figures quoted on the site:

- Recorded corpus ledger labels (FAITHFUL / PARTIAL / RECORDED GAP over 155 units;
  labels, not fresh measurements): PasCard 142 / 2 / 11, AdaBasic 127 / 3 / 25,
  CardaLog 129 / 15 / 11, Karda 131 / 16 / 8, CABOL 113 / 17 / 42. The union is
  155 of 155 units FAITHFUL in at least one language
  (computed from the ledgers by `scripts/gen_benchmark_dashboard.py`).
- All 735 measured O3 deployments from 720 compiled units are below 16,384 Flat
  bytes (`lode/STATE.md`, "Corpus size limits").

Related pages outside this site: [12-language shootout](../language-shootout.html),
[benchmark dashboard](../benchmark-dashboard.html) and
[v0.2.0 language changes](../v0.2.0-language-changes.html) (a mid-Wave-3 snapshot).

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

- **PasCard** — Wirthian Pascal lineage (`.pascard`)
- **AdaBasic** — structured BASIC lineage (`.abas`)
- **Karda** — pure APL/K vector algebra (`.karda`)
- **CardaLog** — Prolog Horn clauses (`.clog`)
- **CABOL** — COBOL-85 lineage (`.cabol`) with LSP + Blaster

## Requirements

- Modern browser
- Python ≥ 3.6 (for `http.server` only; not required to view)
