# WORK ORDER — AdaBasic exact public compile route

## Goal

Make the installed `adabasic` executable implement its enrolled D1 compile
profile exactly. This is the AdaBasic part of `FL-W-1-02`, `FL-W-1-04`,
`FL-W-1-12`, `FL-W2-05`, and `OX-A07`.

Start only after the AdaBasic source-truth P0 branch has passed independent
review and has been integrated into the controller baseline. Do not build the
evidence route on the contract-name dispatch that ignores validator bodies.

## Ownership

Work only in a fresh isolated AdaBasic worktree. Write only:

- `src/adabasic/**`
- `test/adabasic/**`

Do not change family examples, the route registry, family driver/evidence,
controller tests, checked-in goldens, or generated documents. Do not push or
add attribution trailers.

## Exact installed command

The token sequence below is authority:

```text
adabasic compile --family-diagnostic --source SOURCE \
  --out PRETTY --compact-out COMPACT --map MAP \
  --fingerprint FINGERPRINT --blueprint BLUEPRINT
```

Add a distinct evidence-profile branch. Preserve the existing form:

```text
adabasic compile [--family-diagnostic] SOURCE -o OUT \
  [--source-map] [--blueprint] [--mode MODE]
```

## Verified baseline gaps

- The installed binary rejects `--source` with exit `1`.
- Legacy FC00 can write UPLC and then fail because no map exists, leaving a
  partial output.
- The current diagnostic wrapper relabels native lexer/checker failures as
  `ABAS-CHECK` with Parser origin. The exact route must preserve native code,
  origin, and span; the shared invalid probe is intended to reach
  `ABAS-E-UNSUPPORTED-CHAR`.
- Successful routes can write status or optimizer text to stdout/stderr.
- The legacy optional blueprint can be a stub.
- `Adabasic_contract_install` supplies an N-file transaction base but still
  needs complete alias/destination preflight for this profile.
- The family FC03 `port.abas` still uses retired `PROGRAM` syntax. Do not make
  the current compiler accept that historical grammar in this lane.

## Required behavior

For a valid enrolled current source:

- exit `0` with empty stdout and stderr;
- parse, check, and lower once through the corrected
  `Adabasic_canonical_cli.compile_source` route;
- publish exactly five caller-selected regular files;
- bind pretty UPLC, compact UPLC, map, fingerprint, and real blueprint to the
  same successful backend artifact;
- reject a missing/fabricated map, stub blueprint, empty compiled code, or
  fingerprint mismatch;
- publish all outputs transactionally and preserve every sentinel on failure.

For invalid or unsupported current source:

- make the first owning failure final;
- exit `2`, emit no stdout, and emit exactly one LF-terminated
  `cabol.family.diagnostic/v1` object with its native code and exact span;
- publish no artifact or temporary file.

Do not change the legacy optional-stub blueprint API. Add a separate required
real-blueprint path for the exact profile.

## TDD requirements

Land a meaningful RED commit before implementation. Retained tests must cover:

1. the exact installed argv;
2. every enrolled AdaBasic route: FC00; FC01 claim, port, and refund; FC02;
   FC03; FC04; FC05; FC06; and FC07, derived from production authority;
3. a truthful expected refusal for any enrolled source that is not yet current
   AdaBasic. Do not silently fall back to retired `PROGRAM` syntax;
4. byte-exact agreement between the five files and one public API outcome;
5. native syntax/check/lower codes, origins, and exact spans, with no
   `ABAS-CHECK` relabeling on the evidence path;
6. empty channels on success and the one-line diagnostic contract on failure;
7. missing map/blueprint/pluc/validation failures with no partial output;
8. sentinels, directories, symlinks, source/output and output/output aliases,
   existing inode and future normalized aliases, unwritable parents, and
   forced rename failures two through five;
9. rollback and no temporary residue;
10. filename, output-path, contract-name, comment, and unused-binding
    invariance, plus one checked semantic mutation;
11. clean-archive installed execution with no skip.

## Implementation boundary

- Add the exact-profile branch in `adabasic_main.ml`; preserve legacy argv.
- Use the corrected source-truth API once. Do not rerun a rejected source
  through teaching or name-dispatch fallbacks.
- Preserve native structured diagnostics on this path. Compatibility wrappers
  may retain their old surface outside it until separately approved.
- Reuse and harden `Adabasic_contract_install` for five explicit outputs and a
  complete alias graph.
- Generate the mandatory blueprint with the bounded shared
  `Cabol_backend.Pluc_process.run_contained` boundary and
  `Cabol_common.Cip57.double_cbor_wrap_hex`.
- Preserve installed public types and the legacy optional-stub API.

## Verification

Run with wall-clock bounds:

```sh
timeout 1200 nix develop -c dune exec test/adabasic/test_l4_public_compile.exe -- -runner sequential
timeout 1200 nix develop -c make test-adabasic
timeout 1200 nix develop -c make examples-adabasic
timeout 1200 nix develop -c dune build @install
timeout 600 nix develop -c make test-family-portfolio
timeout 600 nix develop -c make test-family-native-identity
git diff --check
```

Repeat `@install` and the focused gate from a clean `git archive HEAD`. Report
exact exits/counts, commits, ACL audit, trailer scan, and any enrolled source
that still receives a truthful located refusal. Do not regenerate controller
evidence or family sources in this lane.
