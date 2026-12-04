# AdaBasic public-hardening R2 cleared review — REJECT — 2026-08-31

## Review identity

- Verdict: **REJECT**
- Review mode: cleared, independent, read-only, GPT-5.6-sol xhigh
- Candidate branch: `approval/adabasic-public-hardening`
- Candidate base: `61c6a77f32490c133f7e43ba5f833e2565f46ab4`
- Candidate-base tree: `fdbf5f74a98c2a3ef1c1bcc92c026046f494422c`
- Earlier rejected checkpoint: `42ca80e058de672a571f59a593c16900841e677b`
- Candidate head: `b65212cfad357497acd873ba3e97f97c2d8d06f1`
- Candidate tree: `2114f562e68c75f4ba3e6bb8c6f932bbdc95304a`
- Worktree: clean

The review made no source, test, example, or build-system change. ACL,
attribution-trailer, and `git diff --check` checks pass.

## Findings

### HIGH — ambient test fault selection controls the production executable

`adabasic_main.ml` reads `ADABASIC_PUBLIC_PROFILE_TEST_FAULT` without a
separate test-only capability. A production caller can therefore alter the
installed compiler's artifact outcome. A direct valid FC00 probe with
`missing-map` exits 2 with no artifacts, while the same argv succeeds without
the environment variable.

Move fault injection outside the installed executable or behind a
non-installed private `For_test` seam. The production function must always use
the non-injected path.

### HIGH — exact diagnostics recover the native code from presentation text

The canonical API still returns outer code `ABAS-CHECK` for typing failures.
The exact route parses its bracketed human-readable message to recover
`ABAS-E2208`. The retained test explicitly blesses this split between the API
outcome and the CLI wire result.

The wire output is correct—`ABAS-E2208` at `4:9–4:10`—but the one public
compile outcome does not own that native structured code. Add or use an exact
evidence API that carries `Syntax.error.code`, Typing origin, and the original
span directly. Keep compatibility projection outside the exact route.

## Prior findings resolved

- The exact route has no `Surface.parse_and_compile` fallback.
- Retired FC03 returns `ABAS-CLI-LEGACY-RETIRE` at `1:1–1:8`, exit 2, with no
  artifacts.
- Narrowing emits a real backend map with exact source and output identity.
- Missing, fabricated, and incoherent maps are rejected.
- Blueprint fingerprint, title, UPLC length, compiled code, and exact
  double-CBOR coherence are enforced.
- `pluc` uses the contained process boundary.
- The prescribed executable exists and passes 27/27.
- Alias, symlink, destination, rollback, residue, invariance, and mutation
  coverage passes.
- The five published files agree byte-for-byte with one compile outcome.

## Gate evidence

- `dune build @install`: pass.
- Prescribed `test_l4_public_compile.exe`: 27/27.
- `make test-adabasic`: pass; main suite 270/270 and examples pass.
- Family portfolio: 27/27.
- Native identity: 4/4.
- L4 route runner: 12/12.
- Clean archive: `@install` and prescribed 27/27 gate pass.
- Aggregate public compile reaches the unchanged external Karda `--source`
  blocker.
- `git diff --check`, ACL, and trailer checks pass.

## Required R3 boundary

The R3 candidate must remove production fault injection and preserve native
typing diagnostics structurally through the exact evidence API. It must keep
every resolved behavior above and return a clean handoff for a different
cleared reviewer.
