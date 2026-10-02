# FLIP default backend to official-direct-zkir — EVIDENCE

Date: 2026-10-02. Lane 1 of the six-lane post-flip order. No commits
(controller hard-verifies and commits).

Verdict: **PASS** — default is `Official_direct_zkir`; unflagged
compile is byte-identical to flagged-direct (48 files); managed route
byte-identical pre/post except the two default-describing metadata
fields; suite green both configs + property harness.

## The flip

`src/midnight/backend.ml:87`: `default_backend_mode` is now
`Official_direct_zkir` (was `Compact_managed_zkir`), with the
provenance comment updated (prior 2026-10-01 "default stays" decision
superseded by the user direction, kept quoted for history). Evidence
basis cited in the comment, all verified present: G5 `c17b9c1a5`,
R7-on-direct `170908eb4`, Lane X `b9562d6b8`, Lane S `2a4e131b5`,
Lane V `34a72438e`, G4 `3c6f8ea71`.

Default-describing strings updated:

- `backend.ml` decision vocabulary `compactToolchainRole`:
  `"reference-and-current-production-default"` →
  `"reference-route"` (no test/golden pinned the old value).
- `cli_args.ml:221` `--midnight-backend` help: now ends
  `(default: official-direct-zkir)`.
- `lode/STATE.md`: flip record appended to the chronological
  narrative (the Lane X "default stays" passage is history and is
  left intact).

Untouched by design: `supported_backend_modes` (all three still
selectable), the fail-closed per-compile gate
(`official_direct_success`: serializer promotion + proof-tool
lifecycle + verified proof-runner replay + digest binding — no
changes), `backend_mode_status`, `effective_backend_mode`, the
managed route's emission code.

## Digest demonstrations

1. **Unflagged == flagged-direct** (`build/midnight-flip/stage1` vs
   `stage2`, privacy_bulletin_board, identical relative `-o pkg/`):
   `diff -r` clean over 48 files including stderr — byte-identical.
   Both exits 1 (the pre-existing product-gate failure, same as
   pre-flip direct compiles). Digests: `unflagged-direct.sha256`.
2. **Managed unchanged** (pre-flip binary from a `/tmp` worktree at
   `996f95a1f` vs post-flip binary, same shared input path, flagged
   `compact-managed-zkir`, both exits 0): `diff -r` shows EXACTLY 12
   changed lines in 2 manifest files
   (`contract.midnight-artifacts.json`,
   `contract.proof-artifacts.json`) — one `defaultMode` +
   `compactToolchainRole` occurrences each. Every other byte
   (compact, ZKIR, keys, proofs, exec, index.js) identical.
   Preserved: `preflip-managed/`, `postflip-managed/`,
   `managed-pre-post.diff`, per-file sha256 lists.

## Expectation flips (all honest, all WO-cited)

First full run: 708/750 — 42 failures, every one a test compiling
through the old default and asserting managed-route success/content
(`contract.compact` text, toolchain lifecycle, managed reference
roots, diagnostic counts). None tested the default itself except
E-30's default leg. Disposition:

- **~50 `compile_to_directory` call sites** across artifacts, CLI
  summary (×6), map/manifest/handoff (×12), disclosure/branch (×8),
  comparison (×3 incl. helper), toolchain (×15 incl. bootstraps),
  E-30 (2 legs), MZK-N (×3), MZK-O S1, private-condition: explicit
  `~backend_mode:Compact_managed_zkir` + FLIP comment. Each test's
  subject (route/diagnostic content) is preserved; only the
  default-dependence is removed.
- **js_package_emitted**: explicit `~backend_mode:Official_direct_zkir`
  (the midnight-js package is the direct route's Lane X artifact) +
  re-blessed 4 contract-info goldens (2 families × 2 minors) after
  structural audit: each diff is exactly one line,
  `"midnightBackendMode": "compact-managed-zkir"` →
  `"official-direct-zkir"`; no embedded paths; `index.js` goldens
  unchanged (backend-independent).
- **New `flip default direct` group** (3 tests): default mode value +
  name; managed stays selectable (compiles clean, labels managed);
  unflagged bboard compile labels direct end to end.
- Second full run: 748/753 — 5 remaining, all second-leg/multi-leg
  sites missed in the first pass (witness-boundary, disclose-bytes,
  ledger-bytes + preemptive field leg, compactc-failure main,
  missing-artifacts bootstrap+main). Fixed the same way; targeted
  re-runs green.

Re-bless record: exactly the 4 contract-info goldens above, one-line
audited diffs each. No other golden touched.

## Suite results

- Default config (5-min load 24.57 at launch, 13:45→14:15): **753/753
  OK** in 1795.79 s, sequential runner.
- `CABOL_MIDNIGHT_IR_MINOR=0` config (5-min load 11.96 at launch,
  14:15→14:44): **753/753 OK** in 1750.68 s, sequential runner.
- Property harness (`test_generated_properties.exe`): green except
  the WO-listed pre-existing `generated-model-positive-renderers`
  (seed 51888) failure — verified byte-identical on the pre-flip
  worktree binary (same seed, same
  `fixed-byte LENGTH OF renderer ... load_imm ... 0000000000000020`
  message). Recorded, not chased; LANE 6 root-causes it.
- All builds `dune build -j 1`. No STOP triggered. No commits.
  Writes: `src/midnight/backend.ml`, `src/cli_args.ml`,
  `test/test_midnight.ml`, 4 contract-info goldens, `lode/STATE.md`
  (flip record), `build/midnight-flip/`, this dossier.
  `migration-ledger.json` untouched.
