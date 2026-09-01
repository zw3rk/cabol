# WORK ORDER — Karda G07A / one contained process boundary

**Lane:** `karda`
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-karda-g07a-process-r1`
**Branch:** `family/karda-g07a-process-r1`
**Planning base:** accepted `WO-OX-KARDA-G07S-OS-SUBSTRATE` tip; re-pin before
dispatch
**Test target:** `make test-karda`

The implementation worker does not commit. The lane manager reviews, runs the
full lane gate, and commits accepted work.

## ACL

- `src/karda/dune`
- `src/karda/karda_process_adapter_core.ml` (new, preprocessed functional core;
  not a Dune module)
- `src/karda/karda_tooling.ml`
- `src/karda/array_core.ml`
- `src/karda/array_core.mli`
- `src/karda/flagship_envelope.ml`
- `test/karda/test_tooling_cli.ml`
- `test/karda/test_karda.ml`
- `test/karda/test_process_boundary.ml` (new)
- `test/karda/test_process_api_boundary.sh` (new)
- `test/karda/dune`
- `test/karda/test_flagship_envelope.ml`
- `test/karda/test_k1a_serializer_core.ml`

## Goal

Route every Karda serializer, Flat validator, PluC cost probe, and PluC version
probe through the accepted shared, shell-free
`Cabol_backend.Pluc_process.run_contained` boundary. Preserve every successful
public byte and every current compatibility behavior. Do not add a Karda
process module, public API, or installed fault authority.

## Required behavior

1. Use argv execution without a shell. Each value, especially a complete
   `--arg` Data/application, is exactly one argv item. Remove `Sys.command`,
   `Unix.open_process*`, and direct process calls outside the shared boundary.
2. Use only `Cabol_backend.Pluc_process.run_contained`. Pass the exact inherited
   environment and current cwd. The accepted controller prerequisite creates
   the private session/group atomically before exec, verifies it before
   returning, uses monotonic deadlines, drains both streams, reaps the root,
   and performs group cleanup. It sends TERM to the verified group for at most
   two seconds, then KILL for at most two seconds, reaps the root, and requires
   the verified normal group to be absent before return. Never duplicate or
   weaken that machinery in Karda. A payload that creates a new session remains
   an explicit limit.
3. Capture stdout and stderr separately. Flat bytes come only from stdout.
   Bounded stderr may inform a stable failure but never contaminate bytes or
   expose an exception.
4. Keep hard defaults and ceilings of 20 seconds and 4 MiB combined output.
   Parse `KARDA_TOOLING_SERIALIZER_TIMEOUT_MS` as a positive decimal integer;
   a valid value selects `min(value / 1000 seconds, 20 seconds)`. Parse
   `KARDA_TOOLING_SERIALIZER_OUTPUT_LIMIT` as a positive decimal integer; a
   valid value selects `min(value, 4 MiB)`. Missing, empty, invalid, overflow,
   zero, and negative values select the hard default. The output cap covers
   stdout plus stderr, and the boundary fails before a read would make the
   total exceed the cap.
5. Process status dominates output. Nonzero, signal, timeout, output limit,
   cleanup failure, or a detected surviving member of the verified normal
   process group can never become a measured result, even if stdout contains a
   cost-looking line.
6. Replace `Array_core.pluc_on_path` shell probing with pure PATH executable
   lookup. Route `Karda_tooling`, `Array_core`, and `Flagship_envelope` probes
   through the one boundary.
7. Preserve successful stdout/stderr, report JSON/text, UPLC, compact UPLC,
   map, fingerprint, residual stamp, and current missing-PluC/no-fixture cost
   skip. K2C owns the later strict `--fixture` routes.
8. Put the common Karda result adaptation in
   `karda_process_adapter_core.ml`. Dune preprocesses that source into each
   owning existing module; it is not a separately compiled or installed
   module. The functional core accepts an immutable `run_contained` operation
   and releases captured bytes only for the exact accepted completed status.
   A typed spawn, timeout, output-limit, supervision, or cleanup failure always
   dominates captured bytes and cost-looking text. Production instantiates the
   real shared operation. `test_process_boundary` instantiates deterministic
   fake outcomes, including cleanup failure plus a valid cost line. No global
   hook or installed test constructor is permitted.

## TDD and killed mutants

Start with public/focused reds for:

- quote/metacharacter shell injection and split `--arg`;
- nonzero with a valid-looking cost line;
- missing, partial, duplicate, negative, invalid-zero, overflow, prefixed, and
  suffixed cost lines;
- stdout, stderr, and combined floods;
- TERM-ignoring timeout;
- direct-root exit while a grandchild holds either pipe;
- grandchild marker write after command return, direct-PID-only kill, and
  unreaped root;
- verified private group birth, parent/sibling survival, TERM then KILL group
  cleanup, root reap, and final group absence;
- missing/empty/invalid/overflow/zero/negative and above-ceiling timeout and
  output overrides;
- missing and non-executable program;
- serializer stderr mixed into Flat stdout;
- adapter-classified spawn/read/descriptor-close/supervision/cleanup failures,
  including each failure with otherwise valid-looking output.

PID checks must prove normal descendants are gone. A short elapsed time is not
containment evidence.

The API-boundary script compiles normal installed Karda bytecode and native
clients, then proves no new Karda process module, operation constructor, or
fault hook is nameable. It scans the resolved installed Karda library tree for
exposed process source, interface, public CMI, or test authority. Private
implementation symbols inside existing archives are not a public API failure.

## Structural and bounded gates

```sh
! rg -n 'Sys\.command|Unix\.open_process|Unix\.create_process(?:_env)?|Unix\.fork|Unix\.exec[a-z_]*|Pluc\.create_process|Pluc_process\.create_(?:timeout_)?process\b' \
  src/karda -g '*.ml'
rg -n 'Pluc_process\.run_contained' src/karda -g '*.ml'
timeout 1200 nix develop -c dune build \
  @install \
  src/karda/karda_main.exe \
  test/karda/test_process_boundary.exe \
  test/karda/test_tooling_cli.exe \
  test/karda/test_karda.exe \
  test/karda/test_flagship_envelope.exe \
  test/karda/test_k1a_serializer_core.exe
! find -L _build/install/default/lib/cabol/karda -type f | \
  rg -i 'process_boundary|test_process_boundary|karda_process'
timeout 1200 nix develop -c bash test/karda/test_process_api_boundary.sh
timeout 1200 nix develop -c dune exec test/karda/test_process_boundary.exe
timeout 1200 nix develop -c dune exec test/karda/test_tooling_cli.exe
timeout 1200 nix develop -c dune exec test/karda/test_flagship_envelope.exe
timeout 1200 nix develop -c dune exec test/karda/test_k1a_serializer_core.exe
timeout 1200 nix develop -c make test-karda
timeout 1200 nix develop -c make examples-karda
git diff --check
```

Stop on a surviving normal descendant, false measured result, shell call,
changed successful byte, installed API expansion, or ACL drift.

## Non-goals

- CLI grammar, stamp stream, map-byte, package, executable, version, label, or
  default-route changes
- `eval|cost --fixture`, manifests, receipts, or new artifacts
- Editing shared controller substrate or another frontend
- Co-authored-by or generated attribution trailers
