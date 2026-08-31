# AdaBasic integrated candidate — cleared review rejection

**Reviewed:** 2026-08-31  
**Reviewer:** cleared GPT-5.6-sol xhigh  
**Verdict:** REJECT

## Findings

### 1. Critical — the installed profile can overwrite its source and accepts aliased outputs

Paths: `src/adabasic/adabasic_main.ml:454-513` and
`src/adabasic/adabasic_contract_install.ml:72-83`.

`cmd_compile_public_profile` sends the five caller paths directly to
`install`. It never calls the existing source-alias guards. `install` checks
only whether each destination is a writable regular file. It does not reject
source/output, pairwise output/output, existing-inode, or normalized-future
aliases.

Direct installed evidence at the pinned candidate:

- `--out SOURCE` exited 0 with empty stdout/stderr and changed the source
  SHA-256 from `d0811d5d...` to `2d283209...`.
- Using one path for both `--compact-out` and `--map` exited 0 with empty
  stdout/stderr and created only four unique output files.

This violates byte-preserving refusal, exact five-file publication, and atomic
preflight.

### 2. High — the profile parses/checks twice and corrupts diagnostic ownership

Paths: `src/adabasic/adabasic_main.ml:439-470` and
`src/adabasic/adabasic_canonical_cli.ml:445-448,493-515`.

The CLI calls `check_source`, then calls `compile_source_for_output`, which
parses and checks canonical source again. Every error from the first call,
including `Basic_check` failures, goes through
`emit_public_syntax_diagnostic` and is stamped `Parser`.

The canonical-only precheck also prevents the route-aware compiler from
seeing current Narrowing input. In a direct ten-route sweep, enrolled FC01
`PLUTUS V3` exited 2 with `ABAS-E2101` at `1:1` instead of reaching the
Narrowing branch.

### 3. High — silent success and enrolled-route acceptance are incomplete

Path: `test/adabasic/test_public_compile_profile.ml:22-24,119-198`.

The checked-in installed suite has three cases and exercises positive FC00
only. It does not cover FC01 claim/port/refund, FC02--FC07, aliases, forced
rename failures 2--5, or the complete work-order matrix.

Direct ten-route sweep:

- FC00, FC05, and FC06 published five files.
- FC05 wrote `CPS optimizations: 1 substitutions` to stderr, so success was
  not silent.
- FC01 claim/port/refund, FC02, FC03, FC04, and FC07 returned artifact-free
  structured refusals.

The FC00-only test concealed the current-source failures.

### 4. High — mandatory blueprint generation uses an unbounded shell process

Path: `src/adabasic/smoke.ml:80-90`.

`pluc_flat_encode` constructs a shell command and calls `Sys.command`. It has
no internal timeout or contained-process policy. This is the mandatory
installed-profile blueprint path through `Adabasic.blueprint_json`. The work
order requires the existing `Cabol_backend.Pluc_process.run_contained`
boundary. An outer test timeout does not bound the installed command for
users.

## Reviewed identity

- Controller commit: `7821512c801589b5f88b45de337b3f87f988cd13`
- Exact tree: `0d3a919e52b83aa96806aa2b876d4e4dd0dec10f`
- Recent Ada post-L4 range: `b79132610..7821512c8`
- Range size: 28 Ada-owned paths, `+3705/-570`
- Installed public-profile RED/GREEN: `28fab12be` / `d1c6ef86d`
- Later controller commit `61c6a77f3` changes only CardaLog; no reviewed Ada
  path or shared harness changed.

## Accepted evidence

The following bounded gates passed at the exact reviewed candidate:

- `dune build @install`
- source truth: 20/20
- purpose/overflow: 23/23
- generic atomic legacy route: 11/11
- critical source truth: 6/6
- mandatory `END IF`: 13/13
- checked-in public profile: 3/3
- installed source-truth client: 1/1
- `make examples-adabasic`
- `make test-adabasic` including main 270/270
- family portfolio: 27/27
- native identity: 4/4
- family L4 route runner: 12/12
- FC03/FC04 exact binding with required Dune environment: 4/4
- installed retirement/API boundary: 4/4
- exact clean archive: `@install`, installed API 4/4, installed source client
  1/1, and public profile 3/3
- ACL and `git diff --check`
- attribution/sign-off trailer scan is empty

The public compile gate passed Ada FC00 and then stopped at the external
CardaLog `--source` blocker that existed at the reviewed identity.

The public MLI delta since `b79132610` is additive only:
`typing_error_outcome`, `compile_source_for_output`, and
`Basic_context_residual.compile_source_for_output`. The public-profile commits
themselves change no MLI.

The reviewer made no edits or commits. AB-05 controller census parity is an
external pending controller item, not an Ada frontend finding.

## Required remediation

Use one source-owned parse/check/lower outcome; preserve Parser, Typing, and
Lowering ownership; reject the complete alias graph before compilation or
publication; test all enrolled sources and forced rollback positions; keep
both success channels empty; and use bounded contained `pluc` blueprint
generation. Obtain a fresh independent review only after all four findings
and the complete work-order matrix are green.
