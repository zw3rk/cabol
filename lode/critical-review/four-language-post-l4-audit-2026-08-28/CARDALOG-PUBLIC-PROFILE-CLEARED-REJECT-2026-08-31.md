# CardaLog public-profile cleared review — REJECT — 2026-08-31

## Review identity

- Verdict: **REJECT**
- Review mode: cleared, independent, read-only
- Reviewed controller head: `c30a7122358ffa2e306574abbc1ab87236a95f88`
- Reviewed controller tree: `211398784c994ff472aebe9b0b26d61151bfb832`
- Candidate base: `7821512c801589b5f88b45de337b3f87f988cd13`
- Candidate-base tree: `0d3a919e52b83aa96806aa2b876d4e4dd0dec10f`
- Integrated RED: `03067853c6252a259d4300c1909e3ea6be648e44`
- Integrated RED tree: `5dcc1af27f943e0a34923720b9367b0da74fbcaf`
- Integrated GREEN: `61c6a77f32490c133f7e43ba5f833e2565f46ab4`
- Integrated GREEN tree: `fdbf5f74a98c2a3ef1c1bcc92c026046f494422c`
- Original lane RED/GREEN identities reported by the implementer:
  `84f9b8ae6` / `761725ad0`
- Earlier pinned controller head: `b20200d15a8f1751d6f18df3f291bbe4c9a4c334`
- Earlier pinned tree: `53ccf19c1163e3368eeb0c9b73dc9f0889a5e045`

`b20200d15..c30a71223` has no diff under `src/cardalog` or
`test/cardalog`. The CardaLog candidate reviewed at the final controller head
is therefore byte-identical to the candidate at the earlier pinned head.

The review made no source, test, example, or build-system change. The existing
untracked `_build_final/`, `_build_iso/`, `_build_iso2/`, and `_build_iso3/`
directories remained unchanged.

## Authoritative boundary

The review applied the complete
`lode/language-family/m8/WO-L4-CARDALOG-PUBLIC-COMPILE.md` boundary, including:

- all ten enrolled source/route variants;
- one parse/check/plan/lower route with final structured phase ownership;
- five distinct exact outputs from one successful compile outcome;
- source/output and complete pairwise output alias rejection before any write;
- lexical, normalized, symlink, and existing inode identities;
- source-byte preservation;
- forced publication failures at rename positions two through five;
- exact real Source Map v3 output identity, mapping, and emitted-text checks;
- real blueprint, compiled-code, and fingerprint coherence;
- bounded contained `pluc` execution;
- empty success stdout and stderr;
- native structured syntax/check/planner/recursion/unsupported diagnostics;
- filename, output-path, predicate-name, comment, and irrelevant-fact
  invariance plus a source-operand semantic mutation;
- legacy CLI and installed CardaLog API compatibility;
- ACL, diff, trailer, and clean-archive checks.

The prior H11 six-rejection history and post-L4 approval rows were one
acceptance checklist, not separate optional work.

## Findings

### 1. CRITICAL — output aliasing can destroy the source

`src/cardalog/cardalog_main.ml:73-95` validates each destination alone.
`publish_outputs_atomically` at lines 130-208 has no source/output or
output/output identity graph before staging and writing. The five raw output
paths reach it at lines 530-545.

Executable evidence against the installed candidate:

- all ten pairwise output aliases returned exit `0`, empty stderr, and only
  four distinct artifact files;
- the normalized alias `out` versus `sub/../out` returned exit `0` and only
  four distinct artifact files;
- existing hard-linked output paths returned exit `0`;
- `--source SOURCE --out SOURCE` returned exit `0` and overwrote the source;
- the copied source SHA-256 changed from
  `9c7d47bca7304262043c45726bf9469b25b09385b83adc6445b22baf3612d0f0`
  to
  `cdfc6ed052712264af7a0313c87822ca0c913396fdec301806ed9b8f2207c088`.

The command under test was exactly:

```sh
_build/install/default/bin/cardalog compile --family-diagnostic \
  --source SOURCE --out PRETTY --compact-out COMPACT --map MAP \
  --fingerprint FINGERPRINT --blueprint BLUEPRINT
```

For the source-alias case, `SOURCE` and `PRETTY` were the same path. For each
pairwise case, the corresponding two output arguments were the same path. For
the normalized case they were `DIR/out` and `DIR/sub/../out`. For the inode
case, `PRETTY` and `COMPACT` were hard links to one existing inode before the
command.

Observed pair matrix:

```text
PAIR pretty/compact       exit=0 unique_artifacts=4 stderr_bytes=0
PAIR pretty/map           exit=0 unique_artifacts=4 stderr_bytes=0
PAIR pretty/fingerprint   exit=0 unique_artifacts=4 stderr_bytes=0
PAIR pretty/blueprint     exit=0 unique_artifacts=4 stderr_bytes=0
PAIR compact/map          exit=0 unique_artifacts=4 stderr_bytes=0
PAIR compact/fingerprint  exit=0 unique_artifacts=4 stderr_bytes=0
PAIR compact/blueprint    exit=0 unique_artifacts=4 stderr_bytes=0
PAIR map/fingerprint      exit=0 unique_artifacts=4 stderr_bytes=0
PAIR map/blueprint        exit=0 unique_artifacts=4 stderr_bytes=0
PAIR fingerprint/blueprint exit=0 unique_artifacts=4 stderr_bytes=0
SOURCE_ALIAS exit=0 stderr_bytes=0 preserved=no
NORMALIZED_ALIAS exit=0 unique_artifacts=4 stderr_bytes=0
INODE_ALIAS exit=0 stderr_bytes=0
```

Evidence root: `/tmp/cardalog-alias.prdbX9`.

### 2. HIGH — the exact route bypasses structured phase ownership

`compile_public_source` at `src/cardalog/cardalog_main.ml:451-461` first calls
`Surface.parse`. Except for a handcrafted FC00 special case, it then calls
`Surface.compile`, which parses again. The typed route in
`src/cardalog/surface.ml:1598-1634` calls `Syntax.parse`, then
`Family_ports.try_compile`. `try_typed_residual` at
`src/cardalog/family_ports.ml:1853-1877` parses and checks again before trying
many recognizers.

This route does not use the reviewed phase ownership in
`Cardalog_tooling.compile_bounded_auth_structured` at
`src/cardalog/cardalog_tooling.ml:1603-1654`. `compile_public_source` catches
`Invalid_argument` and keeps only its string. `cmd_compile_public_profile` then
prints human text at `src/cardalog/cardalog_main.ml:475-477`.

Exact-profile probes used the installed command above with
`--source /dev/stdin`. They produced no output files and empty stdout, but all
four returned generic human text at line 1 instead of one
`cabol.family.diagnostic/v1` object:

```text
DIAG checked     exit=2 artifacts=0 stdout_bytes=0 stderr_bytes=556
DIAG planner     exit=2 artifacts=0 stdout_bytes=0 stderr_bytes=556
DIAG recursion   exit=2 artifacts=0 stdout_bytes=0 stderr_bytes=539
DIAG unsupported exit=2 artifacts=0 stdout_bytes=0 stderr_bytes=556
```

The checked source used `assert(Key)` and should retain native `CLOG-E2812`.
The planner negative self-cycle should retain `CLOG-E2201`. The positive
recursive source should retain `CLOG-E2815`. Instead each stderr began:

```text
cardalog compile: cardalog surface line 1: typed Datalog program: no general typed Datalog compile route exists...
```

Evidence root: `/tmp/cardalog-diag.QxwQqJ`.

### 3. HIGH — only seven of the ten required routes work

The exact installed argv was run for every route named by the work order and
derived from the production source census:

| Source/route | Exit | Files | stdout | stderr |
|---|---:|---:|---:|---:|
| FC00 `port.clog` | 0 | 5 | 0 bytes | 0 bytes |
| FC01 `claim.clog` | 0 | 5 | 0 bytes | 0 bytes |
| FC01 `port.clog` | 2 | 0 | 0 bytes | 56 bytes |
| FC01 `refund.clog` | 0 | 5 | 0 bytes | 0 bytes |
| FC02 `port.clog` | 2 | 0 | 0 bytes | 56 bytes |
| FC03 `port.clog` | 0 | 5 | 0 bytes | 0 bytes |
| FC04 `port.clog` | 2 | 0 | 0 bytes | 150 bytes |
| FC05 `dispatch.clog` | 0 | 5 | 0 bytes | 35 bytes |
| FC06 `dispatch.clog` | 0 | 5 | 0 bytes | 0 bytes |
| FC07 `port.clog` | 0 | 5 | 0 bytes | 0 bytes |

FC01 port and FC02 report:

```text
cardalog compile: public compile produced no source map
```

FC04 first leaks an optimizer line and then reports the same missing-map
failure. FC05 succeeds but leaks:

```text
CPS optimizations: 1 substitutions
```

Thus the route fails both the 10/10 compile requirement and the empty-channel
success requirement.

The retained RED depends only on FC00 and contains three tests at
`test/cardalog/test_public_compile_profile.ml:261-269`. It does not exercise
the complete route matrix.

Evidence root: `/tmp/cardalog-ten-route.J1cqnI`.

### 4. HIGH — published source-map output identity is wrong

`public_source_map` at `src/cardalog/cardalog_main.ml:259-268` rewrites only
source provenance. It does not update the map's generated-file identity to the
exact requested `--out` path.

The successful FC01 claim command requested:

```text
/tmp/cardalog-map.Z7nkTQ/requested.uplc
```

The published map instead contained:

```json
{
  "file": "examples/family/contracts/FC01-vesting/cardalog/claim.clog.uplc",
  "sources": ["examples/family/contracts/FC01-vesting/cardalog/claim.clog"]
}
```

The mapping string was nonempty, but the test checks only `sources` and a
nonempty `mappings` field. It does not validate the requested generated-file
identity or decode mappings against the exact emitted pretty UPLC text.

Evidence root: `/tmp/cardalog-map.Z7nkTQ`.

### 5. HIGH — the required publication and invariance matrix is absent

The only publication-failure test is
`test_publication_failure_preserves_all_destinations` at
`test/cardalog/test_public_compile_profile.ml:226-259`. It causes a destination
preflight failure through a non-writable directory. It does not force a rename
failure after successful installs at positions two, three, four, or five.

The exact-profile RED also has no retained coverage for:

- complete source/output and pairwise output aliases;
- symlink, existing inode, and future normalized identities;
- forced rename failures at positions two through five;
- exact output-byte correspondence with one public structured compile outcome;
- exact decoded Source Map v3 coordinates against emitted text;
- blueprint compiled-code decoding and equality with the published UPLC;
- filename, output-path, predicate-name, comment, and irrelevant-fact
  invariance;
- a beneficiary/source-operand semantic mutation;
- publication, blueprint, and validation failure at each required boundary.

The production rollback code may attempt restoration after a rename failure,
but the required deterministic failure seam and executable evidence do not
exist. This boundary cannot be accepted by inspection alone.

## Correctly retained behavior

- `pluc` runs through bounded `Cabol_backend.Pluc_process.run_contained` with a
  20-second wall limit at `src/cardalog/cardalog_main.ml:270-295`.
- Blueprint construction uses `Cabol_common.Cip57.double_cbor_wrap_hex`.
- The existing H11 structured tooling and legacy tests remain green.
- The exact invalid FC00 probe remains artifact-free and returns the approved
  `CLOG-RESIDUAL-SC` span.
- The existing installed CardaLog API client remains compatible.

These successes do not close the public-profile findings above.

## Commands and results

The integrated bounded gate used one Nix environment and ran these commands:

```sh
dune build @install
dune exec test/cardalog/test_public_compile_profile.exe -- -runner sequential
dune exec test/cardalog/test_ox_h11_prolog_nongoals.exe -- -runner sequential
dune exec test/cardalog/test_ox_h11_derived_precedence.exe -- -runner sequential
dune exec test/cardalog/test_ox_h11_installed_client.exe -- -runner sequential
make test-cardalog
make examples-cardalog
make test-family-portfolio
make test-family-native-identity
dune exec test/family/test_l4_public_route_runner.exe -- -runner sequential
make test-family-l4-public-compile
```

Results:

| Gate | Result |
|---|---|
| `dune build @install` | exit 0 |
| focused public profile | exit 0, 3/3 |
| H11 | exit 0, 60/60 |
| H11 precedence | exit 0, 6/6 |
| installed API client | exit 0, 1/1 |
| `make test-cardalog` | exit 0, 644/644 across 29 suites |
| `make examples-cardalog` | exit 0, five examples |
| family portfolio | exit 0, 27/27 |
| native identity | exit 0, 4/4 |
| L4 route runner | exit 0, 12/12; staging only, does not execute FEs |
| family public compile | exit 2 at external Karda `unknown flag "--source"` |

Integrated gate log:
`/tmp/cardalog-integrated-final-review-gates.log`.

The family public-compile failure is a separate Karda blocker. PasCard,
AdaBasic, and the FC00 CardaLog profile had passed before the driver reached
Karda. It does not explain or hide any CardaLog finding in this report.

### Clean archive

The final reviewed head was also checked from a clean archive:

```sh
review_archive=$(mktemp -d /tmp/cardalog-review-c30a71223.XXXXXX)
git archive c30a71223 | tar -x -C "$review_archive"
cd "$review_archive"
timeout 1200 nix develop -c bash -lc \
  'set -o pipefail; dune build @install && \
   dune exec test/cardalog/test_public_compile_profile.exe -- -runner sequential && \
   make test-cardalog'
```

Result: exit `0`; focused `3/3` and full CardaLog `644/644` pass. This proves
that the retained tests are reproducibly green, but they are materially
incomplete relative to the work order and the executable failures above.

- Clean archive: `/tmp/cardalog-review-c30a71223.zVVbgC`
- Clean log: `/tmp/cardalog-integrated-final-review-clean-c30a71223.log`

An earlier clean archive at the byte-identical CardaLog tree under
`b20200d15` produced the same result. Its log is
`/tmp/cardalog-integrated-final-review-clean-b20200d15.log`.

## ACL, API, diff, and trailers

Candidate changes from `7821512c8..61c6a77f3` are limited to:

```text
M src/cardalog/cardalog_main.ml
M src/cardalog/dune
M test/cardalog/dune
A test/cardalog/test_public_compile_profile.ml
```

- ACL: pass; all candidate files are under the CardaLog lane ACL.
- Public API comparison: no `.mli` changed.
- Installed API compatibility: pass, 1/1.
- `git diff --check 7821512c8..61c6a77f3`: exit `0`.
- Prohibited trailer scan over `7821512c8..61c6a77f3`: no matches.
- Review worktree source status remained unchanged.

The unchanged public API is compatible, but the exact CLI still bypasses the
already-public structured tooling route. API stability does not satisfy phase
ownership.

## Baseline comparison

The candidate improves the verified pre-candidate baseline in three limited
ways:

- the installed executable no longer rejects every `--source` invocation;
- FC00 can publish five nonempty files silently;
- the one retained invalid FC00 and preflight sentinel cases pass.

It does not satisfy the complete public boundary. The executable evidence
shows destructive aliases, only seven working enrolled routes, success-channel
noise, lost structured ownership, a wrong generated-file map identity, and no
forced rollback or invariance matrix.

## Required remediation before another cleared review

1. Validate one complete identity graph before parsing, staging, or writing.
   Reject source/output and all pairwise output collisions across lexical,
   normalized, symlink, and existing inode identities. Preserve source bytes.
2. Make the exact CLI call one structured CardaLog compile route. Parse, check,
   plan, and lower once. Once a phase owns the source, its structured error is
   final.
3. Make all ten production-census routes publish exactly five distinct regular
   files with empty stdout and stderr on success.
4. Retain the real map from the same compile, set exact requested output
   identity, decode its mappings, and prove every generated and source
   coordinate is in range and located against the exact emitted/source text.
5. Prove blueprint compiled code, pretty/compact UPLC, fingerprint, and map
   coherence from one compile outcome. Keep `pluc` contained and bounded.
6. Add deterministic forced-publication-failure tests at rename positions two
   through five. Preserve every sentinel and leave no stage or backup residue.
7. Add all required native diagnostic, invariance, semantic mutation,
   installed-client, and clean-archive evidence.

No external blocker prevents this CardaLog remediation. The later aggregate
Karda failure is separate.

## Final verdict

**REJECT.** The candidate must not be used as evidence that CardaLog satisfies
`WO-L4-CARDALOG-PUBLIC-COMPILE.md` or an honest L4 public compile boundary.
