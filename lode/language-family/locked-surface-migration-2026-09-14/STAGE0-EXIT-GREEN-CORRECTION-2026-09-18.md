# Stage 0 exit green correction — 2026-09-18

**Status:** bounded correction order. Stage 1 remains closed.

Authority, in order: CURRENT STEERING in the five-language goal; the finite-red
protocol; the accepted Stage 0 exit finite-red design; and the independent
GREEN review at commit `bad0c21b843d540c31a26da0cc2f07540488a796`.

Immutable correction base: `81f149d87027029a75ba4d03c4661cb78877cbbc`.
The accepted L01–L14 registry, inputs and assertions stay byte-for-byte
unchanged. This package does not add a semantic leaf or reopen the red review.

## Defects to correct

Add focused regression coverage for only the four production-gate defects in
the independent review, then correct them:

1. The CLI must always require the full repository closure. A candidate ledger
   cannot select the small callable fixture scope with `stage0_exit_census`.
2. The full gate must enforce each row's exact path, unique physical paths,
   current tracked discovery and current source identity, plus the exact
   authorized control set with owner, disposition, open impact and committed
   provenance.
3. Every one of the 406 normalized R2 obligations must have all required
   fields. Removing `id`, row binding or provenance must reject.
4. Each of the 330 non-occurrence R2 questions must cite an actual construct or
   source/build/reference edge from its pinned row evidence. Preserve unknown
   route, purpose, ABI, grammar and runtime facts as unknown.

Use the exact bounded reproductions retained in
`/private/tmp/stage0-exit-green-review-astra-20260918/` as test inputs. Do not
turn them into a larger leaf matrix.

## Writer and ACL

The same Luna controller-dependency writer owns the correction in
`/private/tmp/cabol-stage0-exit-green-luna`.

Write only:

- `scripts/test/family/test_locked_surface_stage0_exit_full.py` (new bounded
  production-CLI regression suite);
- `scripts/test/family/check_locked_surface_stage0_exit.py`;
- `lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`;
- `Makefile`, only to bind the new focused regression target.

No existing test, L01–L14 oracle, broad checker, authority/catalog, fixture,
frontend, held-test packet or unrelated file may change.

Commit the regression test and Make binding first. Record its exact failures on
`81f149d87`. Then implement the checker and ledger correction. Use a final
binding commit if control records need the preceding commits' immutable file
identities. Control evidence must name a real Git commit/path/blob and SHA-256;
`working-tree:` is not committed provenance.

## Acceptance

Run sequentially with `PYTHONDONTWRITEBYTECODE=1` and a 60-second timeout per
command:

- the unchanged L01–L14 target;
- the new full-CLI regression target;
- FC01 drift;
- the unchanged 61 ledger tests;
- the normal full-census CLI;
- both broad audits, which must remain strict/open.

Also prove exact ACL, clean diff/status, 3,294 frozen rows, 2,282 historical
rows, 1,012 additions, exactly 406 normalized R2 obligations, and 866 unchanged
occurrences across 76 hosts. Retain red and green transcripts and hashes. A
fresh Astra agent reviews the final immutable candidate. Never push.
