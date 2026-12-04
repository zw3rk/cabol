# Karda public-profile R2 cleared review — REJECT — 2026-08-31

## Review identity

- Verdict: **REJECT**
- Review mode: cleared, independent, read-only, GPT-5.6-sol xhigh
- Candidate branch: `approval/karda-public-profile-r2`
- Candidate base: `8268df20fba5019b4320a767c29a20b5b010bea3`
- Candidate head: `cdb3f86decfac4e645e3220a69983b022e946730`
- Candidate tree: `34dfc365fe87c8cdfcfd29b9cef6ca4a68df1282`
- Worktree: clean

The review made no source, test, example, or build-system change.

## Findings

### HIGH — the exact public route parses twice and checks five times

The installed CLI calls `Surface.compile_located_for_output`. A probe linked
to the existing private `Compile_stage_probe` recorded this sequence for the
enrolled FC00 source:

```text
Canonical_parse
Canonical_parse
Check
Check
Check
Check
Check
event_count=7
```

The retained handshake measures other APIs, not the output-aware function
used by the installed route. Make that function consume one prepared
parse/check/route result and retain exact stage-probe coverage for one parse,
one owning check, and one lowering.

### HIGH — four files are not the exact backend artifact fields

The CLI and private publisher add a trailing LF to pretty UPLC, compact UPLC,
the map, and the fingerprint. A direct FC00 comparison produced:

```text
cli_lengths pretty=3257 compact=3037 map=2345 fingerprint=33
api_lengths pretty=3256 compact=3036 map=2344 fingerprint=32
```

Publish the backend strings byte-for-byte. Retain direct comparisons between
one `compile_located_for_output` outcome and all four files.

### MEDIUM — retained coherence coverage is incomplete

The named suite now exists and shares its 20 cases correctly. It still omits:

- direct byte comparison for the four backend fields;
- decoding blueprint `compiledCode` and proving that it contains the exact
  published UPLC;
- direct structured phase/code/origin/span comparison for syntax, check, and
  lowering failures; and
- stage instrumentation around the exact output-aware route.

## Verified improvements

- The focused gate derives and executes all ten production-census routes.
- All ten positive routes are silent and publish five regular files.
- Source Map v3 has requested source/output identity and located mappings.
- Exact, normalized, inode, directory, and unwritable-parent cases pass.
- Publication failures 2–5 restore sentinels without residue.
- Production has no environment-controlled rename-failure switch.
- `pluc` uses the bounded contained boundary.
- The private publisher is not installed.
- Only `Surface.compile_located_for_output` is additive in the installed API.
- The compact no-Git manifest correctly pins the base and all interfaces.
- ACL, TDD ordering, diff, and trailer checks pass.

## Gate evidence

- Prescribed focused gate: 20/20.
- Publication gate: 2/2.
- `dune build @install`: pass.
- Installed client/API: 7/7.
- Full Karda and five examples: pass.
- Family portfolio: 27/27.
- Native identity: 4/4.
- L4 route runner: 12/12.
- Clean archive: `@install`, 20/20, 2/2, and 7/7 pass.
- Aggregate public compile reaches the external CardaLog `--source` blocker.
- `git diff --check`, ACL, and trailer checks pass.

## Required R3 boundary

The next candidate must close every finding above while retaining each
verified improvement. It must return a clean fixed handoff for a different
cleared reviewer.
