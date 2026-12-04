# WORK ORDER — FLIP: default Midnight backend → official-direct-zkir

**Date:** 2026-10-02 · **Implementor:** mus · **Controller:** kimi ·
**No commits** (controller commits after hard verification).
**User-directed flip (2026-10-02): "Flip; then verify/confirm!"**

## Goal

Flip the default Midnight backend from `compact-managed-zkir` to
`official-direct-zkir`. User decision, post-G5 (preprod direct cycle
PASS) + post-R7-on-direct (all three loop families IrSource Ready).
`compact-managed-zkir` stays selectable and unchanged as a route.

## Changes

- `src/midnight/backend.ml:87` — `default_backend_mode` →
  `Official_direct_zkir`. Update the comment at :90 (records the
  2026-10-01 "default stays" controller decision) to record THIS flip:
  date, authority (user-directed), evidence basis (G5 `c17b9c1a5`,
  R7-on-direct `170908eb4`, Lane X `b9562d6b8`, Lane S `2a4e131b5`,
  Lane V `34a72438e`, G4 `3c6f8ea71`).
- Any doc/status strings that describe compact-managed as "default"
  (e.g. `backend.ml:256` `reference-and-current-production-default`
  vocabulary, `--midnight-backend` help text in `src/cli_args.ml:221`,
  README/docs that name the default) — update honestly: direct is the
  default; compact-managed remains a selectable reference route.
- The fail-closed per-compile gate is UNCHANGED: unsupported shapes
  still refuse loudly with blockers on the direct route; flipping the
  default changes only which route an un-flagged compile takes.

## Suite expectations

Audit the suite for expectations that pin the old DEFAULT (not the
routes themselves): compile-without-`--midnight-backend` tests,
summary/CLI tests, docs tests. Flip those expectations honestly with a
comment citing this WO. NEVER weaken a semantic assertion to make the
flip green — if flipping the default changes a golden's content
(e.g. which artifacts a default compile emits), re-bless only after
structural audit, and record every re-blessed file + reason in the
dossier.

## Verification + acceptance

- Full `test_midnight.exe` suite green BOTH configs (default and
  `CABOL_MIDNIGHT_IR_MINOR=0`), sequential, `dune build -j 1`, load
  < 40 for full runs. Also run the property harness
  (`test/property`) — the flip touches a shared default.
- Demonstrate: `cabol compile` with NO `--midnight-backend` flag now
  produces the direct-zkir package for `privacy_bulletin_board` (same
  bytes as the explicitly-flagged compile, digest-compare); with
  `--midnight-backend compact-managed-zkir` still produces the managed
  package unchanged (digest-compare vs pre-flip golden).
- Dossier EVIDENCE.md: diff summary, every flipped expectation +
  reason, both digests demonstrations, suite logs.

## Boundaries

Writes: `src/midnight/backend.ml`, `src/cli_args.ml`,
`test/test_midnight.ml`, `test/property/**` (expectation flips only),
docs strings, dossier dir, build scratch. STOP if anything beyond
these is needed. Pre-existing failures (`generated-model-positive-
renderers`, lexer quirk) are NOT this lane (separate WOs queued).
