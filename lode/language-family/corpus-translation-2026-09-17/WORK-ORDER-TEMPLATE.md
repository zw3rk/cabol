# Work order — corpus idiomatic translation lane (TEMPLATE)

Authority: `lode/language-family/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`
(§3 non-goals, §6 layout, §7 lane laws, §8 acceptance checklist).
Companion docs: `HARNESS.md` (verification commands — lanes do not run builds, L-4),
`REVIEW-RUBRIC.md` (review is a separate agent and never sees your self-report before
its verdict).

**Usage (controller):** one filled copy of this template = one translation lane =
one (unit × language) pair = one fresh worker spawn (plan L-1). Fill every
`<ANGLE-BRACKET>` slot from `corpus-idiomatic/cardano-2026-08-29/units.jsonl` and the
corpus manifests before dispatch. Delete nothing from the non-goals section (§8
below). The lane receives only this work order — never another lane's output or
review history (L-1).

---

## 1. Unit identification

- **Unit id:** `<UNIT-ID>` (form `CU-<row, zero-padded 3>-<slug>`, e.g.
  `CU-012-vesting`; row splits use `CU-012a-…`, plan §6)
- **Corpus row id:** `<ROW-ID>` (row number in the corpus catalogue
  `manifest/contracts.jsonl`)
- **Target language:** `<LANGUAGE>` (one of CABOL, PasCard, AdaBasic, Karda, CardaLog)

## 2. Source excerpt(s) with provenance

All provenance values come from the corpus catalogue and source map
(`manifest/contracts.jsonl`, `manifest/contract-source-map.jsonl`,
`manifest/pins.lock.json`); licenses from the corpus `licenses/` tree and
`LICENSES-AND-REDISTRIBUTION.md`.

- **Source repo (upstream):** `<SOURCE-REPO>`
- **Pinned commit:** `<PINNED-COMMIT>`
- **Source path (in repo):** `<SOURCE-PATH>`
- **Source sha256:** `<SOURCE-SHA256>` (from `units.jsonl`, computed at T-07)
- **License identifier:** `<LICENSE-ID>`

Excerpt(s) pasted verbatim by the controller (the lane never fetches anything):

```
<VERBATIM SOURCE EXCERPT — every policy-bearing literal, branch, deadline,
amount, hash, and state transition the translation must account for>
```

## 3. Locked-surface exemplar (style authority for this language)

- **Exemplar path:** `test/family/locked_fc01/family_vesting_claim.<ext>`
  where `<ext>` is `.cabol` | `.pascard` | `.abas` | `.karda` | `.clog`
- Digests are pinned in `test/family/locked_fc01/manifest.json` and
  `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json`; further sanctioned
  style sources: the Phase 8 authority
  (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`)
  and `STYLE-GUIDE.md` (§4 below).
- **Surface-baseline caveat:** the public routes may still speak the pre-lock
  surface and reject locked-surface forms (`HARNESS.md`). Never weaken your
  artifact to satisfy today's route; locked-surface forms stay (plan §2.2, A6).

## 4. Style-guide extract (controller fills from `STYLE-GUIDE.md`)

> <STYLE-GUIDE EXTRACT FOR <LANGUAGE> — concrete do/don't rules distilled from
> the locked fixture, the FC00–FC07 canonical examples under
> `examples/family/contracts/`, and dossier `<NN>-<LANGUAGE>-PLAN.md`>

## 5. Dossier extract (optional — include only when the unit needs it)

> <DOSSIER EXTRACT — e.g. `lode/language-family/dossier/<NN>-<LANGUAGE>-PLAN.md`
> capability notes relevant to this unit; omit the section entirely when not needed>

## 6. Output contract — exact paths

The lane's outputs land **only** under its unit directory (non-goal 8.6). With
`<ext>` the language's extension:

| Output | Exact path |
|---|---|
| Artifact | `examples/corpus-idiomatic/cardano-2026-08-29/<UNIT-ID>/<UNIT-ID>.<ext>` |
| Provenance | `examples/corpus-idiomatic/cardano-2026-08-29/<UNIT-ID>/SOURCE.md` |
| Limitations | `examples/corpus-idiomatic/cardano-2026-08-29/<UNIT-ID>/LIMITATIONS.md` |

- `SOURCE.md` records the unit provenance of §2: corpus row id, repo, pinned
  commit, source path, license, source sha256 (plan §6). It is unit-scoped;
  write only your language's contribution and let the controller integrate
  (I-6: no two lanes write the same file).
- `LIMITATIONS.md` records expressibility gaps and fidelity notes for your
  language; it exists even when empty — write explicitly "none" (A10).
- `VERIFICATION.md` is **not** yours: the controller runs the parse gate and
  writes it (L-4, A5).

## 7. Artifact header template (exact keys, exact order)

The artifact file **begins** with the provenance header: the twelve keys below,
each on its own comment line, as **consecutive** lines — same order, no extra
keys, none omitted, nothing between the lines (plan A1). The controller pins the
language's comment prefix at generation time from the locked fixture / canonical
examples (observed: CABOL full-line `*` in column 7 or trailing `*>`; AdaBasic
`'`; Karda `/`; CardaLog `%`; the PasCard locked fixture contains no comment
line — use only the controller-supplied prefix, never an invented one).

```
<C> unit-id: <UNIT-ID>
<C> corpus-row: <ROW-ID>
<C> source-repo: <SOURCE-REPO>
<C> source-commit: <PINNED-COMMIT>
<C> source-path: <SOURCE-PATH>
<C> source-sha256: <SOURCE-SHA256>
<C> license: <LICENSE-ID>
<C> purpose: <SCRIPT-PURPOSE>
<C> base-commit: <CAMPAIGN-BASE-COMMIT>
<C> date: <YYYY-MM-DD>
<C> lane: <LANE-ID>
<C> reviewer: queued
```

Key rules:

- `purpose:` is the source contract's Plutus script purpose from the corpus row
  (e.g. `spending`, `minting`); it is never changed (A9, non-goal 8.3).
- `base-commit:` is the campaign surface-baseline pin — currently
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (`corpus-idiomatic/cardano-2026-08-29/campaign.lock.json`).
- `reviewer:` is filled by the controller after senior review. **The lane always
  writes the literal `reviewer: queued`.**

## 8. Non-goals (hard, plan §3 and §2.3 — included in every work order)

1. **No compiler, parser, backend, test, or route changes.** The lane never
   edits `src/**`, `Makefile`, `test/**`, `flake.nix`, or any path outside §6
   (plan §3; interlock I-1).
2. **No invented syntax.** Use only forms sanctioned by the locked fixture, the
   Phase 8 authority, and the style guide for the language; no new language
   features to make a contract fit; no cross-language imports (plan §3; A3, A7).
3. **No purpose swaps.** A Spending validator stays spending, a Minting policy
   stays minting; the header `purpose:` states the source's purpose (A9).
4. **Capability gaps are recorded, not silenced.** If the locked surface cannot
   express a source behavior, record the gap in `LIMITATIONS.md` and translate
   the expressible subset faithfully — never invent syntax, never silently drop
   policy (plan §3; A2).
5. **Never execute corpus code.** The corpus is evidence, not trusted software:
   only read corpus text and hash it (plan §2.3 I-5).
6. **The lane writes nothing outside its unit directory.** No registry files
   (`corpus-idiomatic/` ledgers are controller-only, L-7); never stage, commit,
   or modify `lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`
   (interlock I-2).

## 9. Return contract (plan L-4)

The lane returns the artifact text plus a self-report: a feature map (which
source constructs map to which artifact forms) and explicit uncertainties.
**Lanes do not run builds or parse commands** — the controller performs
mechanical verification (`HARNESS.md`, A5/A6) and dispatches an independent
senior reviewer (`REVIEW-RUBRIC.md`, L-5). Expect up to two revise rounds
carried by a **fresh** worker lane with the review notes attached (L-5).
