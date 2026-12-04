# WORK ORDER — PasCard exact public compile route

## Goal

Make the installed `pascard` executable implement its enrolled D1 compile
profile exactly. This is the PasCard part of `FL-W-1-02`, `FL-W-1-04`,
`FL-W-1-12`, `FL-W2-05`, and `OX-A07`.

Start from a controller commit that contains the independently approved
purpose/leg and scalar-constant source-truth repairs. Work only in a fresh
isolated PasCard worktree.

## Ownership

Write only:

- `src/pascard/**`
- `test/pascard/**`

Do not change family sources, the production route registry, family drivers,
evidence, controller tests, checked-in goldens, or generated documents. Do not
push or add attribution trailers.

## Exact installed command

The token sequence below is authority. Preserve its order and spelling:

```text
pascard compile --family-diagnostic --source SOURCE \
  --out PRETTY --compact-out COMPACT --map MAP \
  --fingerprint FINGERPRINT --blueprint BLUEPRINT
```

Add this as a distinct evidence-profile branch. Preserve the existing
interactive form:

```text
pascard compile [--family-diagnostic] SOURCE -o OUT \
  [--source-map] [--cost-report] [--blueprint]
```

Flags, filenames, output paths, comments, and contract/program names must not
select policy semantics.

## Verified baseline gaps

- The installed binary rejects `--source` with exit `1`.
- The legacy route writes only pretty UPLC and a derived `.map` path.
- It prints status and optional blueprint text to stdout.
- Its optional blueprint path can silently publish empty `compiledCode` with
  `pascardStub:true` when `pluc` is unavailable.
- `Cli_atomic_publish` covers only a UPLC/map pair and derives one destination
  from the other. It does not provide a five-file transaction or full alias
  preflight.
- Successful family examples can emit warnings or optimizer chatter.

Do not weaken optimization or the source-truth compiler to obtain channel
silence. Contain incidental chatter at this CLI boundary.

## Required behavior

For a valid enrolled source:

- exit `0` with empty stdout and stderr;
- parse, check, and lower once through the current public source-truth route;
- publish exactly five caller-selected regular files;
- take pretty UPLC, compact UPLC, source map, and fingerprint from the same
  successful backend artifact, byte-for-byte and without added newlines;
- build a real CIP-57 blueprint for that same artifact. It must contain the
  real compiled code and the exact separately published fingerprint;
- fail instead of producing a stub when `pluc`, encoding, validation, or any
  mandatory artifact is unavailable;
- publish all five outputs atomically. Preserve every pre-existing
  destination byte-for-byte on any failure and leave no stage or backup file.

For invalid or unsupported current source:

- make the owning parser/checker/lowerer error final;
- exit `2`, write no stdout, and write exactly one LF-terminated
  `cabol.family.diagnostic/v1` object to stderr;
- preserve the native code and exact primary span;
- publish no artifact or temporary file.

Keep the legacy optional-stub blueprint API unchanged. Add a separate
required-real blueprint path for this evidence profile.

## TDD requirements

Land one meaningful RED commit before production changes. Retained tests must
cover:

1. the exact installed argv above;
2. every enrolled PasCard route: FC00; FC01 claim, port, and refund; FC02;
   FC03; FC04; FC05; FC06; and FC07. Derive the set from production
   route/source authority or fail on authority drift;
3. exact correspondence between all five published files and one public API
   result, including real blueprint compiled code and fingerprint;
4. exact native syntax, checking, and unsupported-lowering diagnostics and
   spans; the shared invalid probe currently reaches `PASC-P5-E010`, but the
   retained test must bind the final owning route rather than a wrapper;
5. empty success and failure stdout plus the single diagnostic-line rule;
6. no outputs on all compile, blueprint, validation, or publication failures;
7. pre-existing sentinels, directories, symlinks, source/output and pairwise
   output aliases, existing inode aliases, future normalized aliases,
   unwritable parents, and forced second-through-fifth rename failures;
8. complete rollback and no temporary residue;
9. filename, output-path, program-name, comment, and unused-binding
   invariance, plus a checked semantic-operand mutation;
10. clean-archive installed execution with no skipped case.

## Implementation boundary

- Add the exact-profile parser branch in `pascard_main.ml`; do not overload or
  reinterpret the legacy argv.
- Compile once through `Pascard.compile_file` or its exact current public
  source-truth equivalent. Do not reparse an error through a legacy scanner.
- Extend private `src/pascard/cli_support/**` publication support to five
  explicit destinations. Preflight the complete source/output alias graph
  before staging or renaming anything.
- Use the bounded shared `Cabol_backend.Pluc_process.run_contained` boundary
  and `Cabol_common.Cip57.double_cbor_wrap_hex` for a mandatory real
  blueprint. Do not add shell execution or an unbounded subprocess.
- Preserve installed OCaml signatures and the legacy CLI behavior.

## Verification

Run with wall-clock bounds:

```sh
timeout 1200 nix develop -c dune exec test/pascard/test_l4_public_compile.exe -- -runner sequential
timeout 1200 nix develop -c make test-pascard
timeout 1200 nix develop -c make examples-pascard
timeout 1200 nix develop -c dune build @install
timeout 600 nix develop -c make test-family-portfolio
timeout 600 nix develop -c make test-family-native-identity
git diff --check
```

Repeat `@install` and the focused exact-profile test from a clean
`git archive HEAD`. Do not require the four-language controller gate until
all four lanes are integrated. Report commands, exits, case counts, commits,
ACL audit, trailer scan, and limitations.
