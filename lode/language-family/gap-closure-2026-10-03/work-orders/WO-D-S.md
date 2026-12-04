# WORK ORDER — Lane D-S (datum-schema product provisioning (library))

Stage W2 (P1). Worktree `/Users/angerman/Projects/zw3rk/cabol-ds-gap01`,
branch `family/ds-gap01`; branch point: the controller HEAD at W2 dispatch (the controller records it in the dispatch notice).
Common laws: `work-orders/COMMON-LAWS.md` (binding — read it first).

## Mission

Close the **datum-schema products** gap (gap-closure census: 24 hits, all cardalog + the family-wide convention; GAP-ANALYSIS §2 cross-cutting gap 2): the `<T>DatumV1` modules every artifact imports are named stand-ins — no module resolves anywhere in src/ today. Provision a shared, machine-readable datum-product library so every language's imports/USES can resolve.

## Design constraints (controller-set)

1. **Mine first**: enumerate the datum modules the 154-unit corpus actually
   imports (grep the artifacts' `USES`/`uses`/`imports:`/`use_module` lines
   under `examples/corpus-idiomatic/cardano-2026-08-29/` — READ ONLY) and
   their field shapes from each unit's SOURCE.md / LIMITATIONS.md records
   and the artifact's own datum usage. The library covers exactly that
   mined set — no speculative modules.
2. **Library shape**: one schema per module as data (module name, Constr
   tag, ordered fields with Plutus types), a loader, and a
   `src/family_datums/` home with a dune library target following the
   repo's library conventions. Deterministic, total, unit-tested.
3. **cabol hook**: wire CHECK/parse-time resolution for cabol artifacts
   that reference a mined module (fail with a located diagnostic on
   unknown module names — additive: today's name-tolerance must not
   regress existing corpus artifacts; spot-check 10 per COMMON-LAWS).
4. **Per-language FE hooks are NOT yours**: the D-P/D-A/D-K/D-L lanes
   consume the library; expose a clean public interface (mli) and record
   it in the report so they can build against it.
5. **Additive-only** per COMMON-LAWS.

## ACL (write only)

- `src/family_datums/` (new directory, your design)
- `src/cps/` (the cabol resolution hook only — keep it minimal)
- `test/` — a new `test/family_datums/` suite (or extend the nearest
  existing substrate test file; do not touch FE test dirs)
- `lode/language-family/gap-closure-2026-10-03/lanes/DS-REPORT.md`

## Exemplars to study first

- `grep -rn "cached_script_credential" src/cps/transform_context.ml` — the
  substrate's caching/idiom style.
- `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-*/LIMITATIONS.md` —
  how datum-module shapes are recorded per unit (read-only).
- `test/family/check_locked_fc01_sources.py` — the campaign's source-truth
  discipline (the library's mined shapes must cite the unit records).

## Definition of done

Per COMMON-LAWS plus: the loader suite is green, the mined-module census in the report matches the artifacts exactly (count them), the cabol hook resolves ≥5 real corpus module names in tests, and unknown-module rejection carries an exact-position diagnostic. REGISTER PROPOSAL amends the record via a new DS entry in your report (controller files it); CBL side-effects noted. Do NOT edit
register files yourself.
