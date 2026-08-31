# WORK ORDER — Karda exact public compile route

## Goal

Make the installed `karda` executable implement the enrolled D1 compile
profile exactly. This is Karda's part of `FL-W-1-02`, `FL-W-1-04`,
`FL-W-1-12`, `FL-W2-01`, `FL-W2-02`, and `OX-A07`.

Start only after the Karda source-truth P0 branch has passed independent
review and has been integrated into the controller baseline.

## Ownership

Work only in an isolated Karda worktree. Write only:

- `src/karda/**`
- `test/karda/**`

Do not change the production route registry, family driver, family evidence,
portfolio sources, family tests, checked-in goldens, or controller documents.

## Exact installed command

The following token sequence is authority. Preserve its order and spelling:

```text
karda compile --family-diagnostic --source SOURCE \
  --out PRETTY --compact-out COMPACT --map MAP \
  --fingerprint FINGERPRINT --blueprint BLUEPRINT
```

This additive evidence route must not change the existing interactive CLI
forms. Do not select semantics from filenames, output paths, or flags.

## Required behavior

For a valid enrolled family source:

- exit `0`;
- write no stdout or stderr;
- compile through the same current parser, checker, owned lowerer, and public
  source-truth route as the normal installed command;
- publish exactly five regular files at the requested paths;
- bind `PRETTY`, `COMPACT`, `MAP`, and `FINGERPRINT` to the exact fields of the
  one successful backend artifact;
- make `BLUEPRINT` a real blueprint for that same artifact. It must contain
  the real compiled code and fingerprint. A stub, empty compiled code,
  fallback map, or copied placeholder is an error;
- publish the group transactionally. A failure preserves every pre-existing
  destination byte-for-byte and leaves no new artifact or temporary file.

For an invalid source:

- exit `2` (`Evidence_error` in the enrolled profile);
- write no stdout;
- write exactly one LF-terminated `cabol.family.diagnostic/v1` JSON object to
  stderr;
- use the native structured Karda code and exact primary span;
- create no output or temporary artifact.

Do not recover codes or spans by parsing `Invalid_argument` text. Remove the
remaining `compile_located` message-salvage path. A compatibility wrapper may
raise only after the structured result exists.

## TDD requirements

Land one meaningful RED commit before production changes. The retained tests
must cover:

1. the exact argv above through the installed executable;
2. every enrolled Karda route: FC00; FC01 claim, port, and refund; FC02;
   FC03; FC04; FC05; FC06; and FC07. The test must obtain this set from the
   production route/source authority or fail when that authority changes;
3. exact pretty, compact, map, fingerprint, and blueprint bytes/properties;
4. one syntax error, one checked error, and one unsupported owned-lowering
   error with exact code and span;
5. empty stdout and the single diagnostic-line rule;
6. no artifacts on every invalid/error path;
7. pre-existing sentinels, a directory destination, aliased destinations,
   unwritable parent, and forced second-through-fifth publication failures;
8. no temporary residue after success or failure;
9. filename, output-path, comment, and unused-binding mutations cannot select
   semantics;
10. a semantic operand mutation changes the artifact/behavior or gets the
    exact owned lowering refusal;
11. clean-archive execution with no skipped case.

## Verification

All commands need a wall-clock bound:

```sh
timeout 1200 nix develop -c dune exec test/karda/test_l4_public_compile.exe -- -runner sequential
timeout 1200 nix develop -c make test-karda
timeout 1200 nix develop -c make examples-karda
timeout 1200 nix develop -c dune build @install
git diff --check
```

Also repeat the focused gate from a clean `git archive HEAD`. Report every
command, exit status, case count, commit SHA, and remaining limitation. Do not
add attribution trailers.
