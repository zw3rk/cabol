# WORK ORDER — CardaLog exact public compile route

## Goal

Make the installed `cardalog` executable implement its enrolled D1 compile
profile exactly. This is the CardaLog part of `FL-W-1-02`, `FL-W-1-04`,
`FL-W-1-12`, `FL-W2-03` through `FL-W2-06`, and `OX-A07`.

Start only after the CardaLog source-truth/H11 repair has passed independent
review and has been integrated. Do not build this route on owned-error
fallthrough or the hard-coded paid-to beneficiary.

## Ownership

Work only in a fresh isolated CardaLog worktree. Write only:

- `src/cardalog/**`
- `test/cardalog/**`

Do not change family examples, route registry, family driver/evidence,
controller tests, goldens, or generated documents. Do not push or add
attribution trailers.

## Exact installed command

The following token sequence is authority:

```text
cardalog compile --family-diagnostic --source SOURCE \
  --out PRETTY --compact-out COMPACT --map MAP \
  --fingerprint FINGERPRINT --blueprint BLUEPRINT
```

Add a distinct evidence-profile branch. Preserve the legacy form:

```text
cardalog compile SOURCE [-o OUT] [--source-map] [--flagship MODE]
```

## Verified baseline gaps

- The installed binary rejects `--source` with exit `1`.
- `--family-diagnostic` is currently removed before normal option parsing.
- Success writes status/optimizer text and publishes outputs directly.
- The CLI discards structured failures and reruns another route to fabricate
  `CLOG-CHECK` at `1:1`.
- Tooling can stringify `Invalid_argument`, fabricate compact UPLC or a map,
  and discard an earlier checked/planner error before fallback.
- `Surface.compile` already returns `compile_outcome`, but controlled source
  paths can still escape as `Invalid_argument`.
- There is no real CardaLog blueprint path or five-file transaction.
- The current invalid FC00 probe naturally reaches `CLOG-RESIDUAL-SC` at
  line 4, column 1. The final exact test must pin the owning native route; it
  must not preserve fabricated `CLOG-CHECK` merely for compatibility.

## Required behavior

For a valid enrolled current source:

- exit `0` with empty stdout and stderr;
- parse, check, plan, and lower once through one owned source route;
- after a phase owns the source, make its error final;
- publish exactly five regular files from one successful artifact;
- use the artifact's real pretty, compact, map, and fingerprint bytes and a
  real blueprint with matching compiled code/fingerprint;
- never substitute fallback compact text, a generated placeholder map, an
  empty blueprint, or a copied artifact;
- publish all outputs transactionally and roll back every sentinel on failure.

For invalid or unsupported current source:

- return a structured diagnostic from the owning phase without changing the
  existing public `compile_outcome` result type;
- exit `2`, write no stdout, and write exactly one LF-terminated
  `cabol.family.diagnostic/v1` object with native code and exact Horn/source
  span;
- publish no artifact or temporary file.

Keep any needed existing string-result entry point as a compatibility wrapper
over the new structured result. Do not parse exception messages.

## TDD requirements

Land one meaningful RED commit before production changes. Retained tests must
cover:

1. the exact installed argv;
2. every enrolled CardaLog route: FC00; FC01 claim, port, and refund; FC02;
   FC03; FC04; FC05; FC06; and FC07, derived from production authority;
3. exact byte correspondence between five outputs and one public structured
   compile outcome;
4. real blueprint compiled code and exact fingerprint agreement;
5. typed Horn syntax, checking, planner, residual whitespace, and unsupported
   lowering failures with exact native code/origin/span across library and CLI;
6. an owned recursive/unsafe-negation error that cannot compile through a
   family recognizer;
7. empty channels on success and the single diagnostic-line rule on failure;
8. no outputs for compilation, blueprint, validation, or publication failure;
9. sentinels, directories, symlinks, source/output and pairwise output
   aliases, existing inode/future normalized aliases, unwritable parents, and
   forced rename failures two through five;
10. rollback and no temporary residue;
11. filename, output-path, predicate-name, comment, and irrelevant-fact
    invariance, plus a beneficiary/source-operand mutation;
12. clean-archive installed execution with no skipped case.

## Implementation boundary

- First make controlled `Surface.compile` paths total and structured. Preserve
  its public result type.
- Add an additive structured tooling route; compatibility string functions
  must wrap it rather than rerun or select another compiler.
- Remove compact/map fabrication from the exact path.
- Add exact-profile parsing in `cardalog_main.ml`; preserve legacy argv.
- Add private CardaLog CLI support for a real blueprint and five explicit
  atomic destinations with complete alias preflight.
- Use bounded `Cabol_backend.Pluc_process.run_contained` and
  `Cabol_common.Cip57.double_cbor_wrap_hex`; do not shell out or run unbounded.
- Do not edit controller `emit_l4_facts.ml` or `emit_cell_evidence.ml` in this
  lane. They are repaired after the native route integrates.

## Verification

Run with wall-clock bounds:

```sh
timeout 1200 nix develop -c dune exec test/cardalog/test_l4_public_compile.exe -- -runner sequential
timeout 1200 nix develop -c make test-cardalog
timeout 1200 nix develop -c make examples-cardalog
timeout 1200 nix develop -c dune build @install
timeout 600 nix develop -c make test-family-portfolio
timeout 600 nix develop -c make test-family-native-identity
git diff --check
```

Repeat `@install` and the focused gate from a clean `git archive HEAD`.
Report commands, exits, counts, commits, ACL audit, trailer scan, and remaining
truthful refusals. Do not run the synthetic evidence emitter.
