# AdaBasic public-hardening R3 cleared review — APPROVE — 2026-09-01

## Review identity

- Verdict: **APPROVE**
- Review mode: cleared, independent, read-only, GPT-5.6-sol xhigh
- Lineage base: `61c6a77f32490c133f7e43ba5f833e2565f46ab4`
- R3 base: `b65212cfad357497acd873ba3e97f97c2d8d06f1`
- R3-base tree: `2114f562e68c75f4ba3e6bb8c6f932bbdc95304a`
- Approved head: `cb1874fd961e3fde1e056b48a46854540a1b29bb`
- Approved tree: `d7f5f8cbe9803de3e93012945c2b7e2e9aa0fd94`
- Worktree: clean

The review made no source, test, example, or build-system change. Parent and
ancestry checks are exact.

## Findings

No blocking findings.

- `ADABASIC_PUBLIC_PROFILE_TEST_FAULT` no longer affects production.
- Fault injection requires the private `For_test` seam. The private library
  has no installed file, metadata, or findlib entry.
- Production never calls `For_test`.
- `compile_source_for_output` carries the native `Syntax.error.code`, origin,
  and span directly; it does not parse presentation text.
- The installed exact route emits that diagnostic unchanged.
- `compile_source` and both legacy CLI output paths retain the approved
  `ABAS-CHECK` compatibility envelope.
- Public `.mli` bytes and the 27-interface installed inventory are exact
  against the R3 base.
- The public profile uses one canonical compile outcome with no teaching,
  name-dispatch, or `Surface.parse_and_compile` fallback.
- Four enrolled routes compile. Six retired routes receive the located
  `ABAS-CLI-LEGACY-RETIRE` refusal.
- Maps, real blueprints, five exact files, aliases, rollback, residue,
  contained `pluc`, invariance, and semantic mutation all pass.

## TDD history

- RED `9fa6a0bc3` retains exactly the two intended failures.
- GREEN `5f3892353` moves fault injection private and preserves native evidence.
- Follow-up `cb1874fd9` keeps exact evidence on the existing public API.

## Gate evidence

- Prescribed focused gate: 27/27.
- `dune build @install`: pass.
- Installed API: 4/4.
- Installed source-truth client: 1/1.
- `make test-adabasic`: 632 total cases; pass.
- Three examples: pass.
- Family portfolio: 27/27.
- Native identity: 4/4 with zero skips.
- L4 route runner: 12/12.
- Clean archive: `@install` and focused 27/27 pass with no skip.
- R3 base and head both reach the identical external Karda `--source`
  blocker after AdaBasic passes.
- ACL, `git diff --check`, and prohibited-trailer scans pass.

## Decision

Approve `cb1874fd961e3fde1e056b48a46854540a1b29bb` for controller integration.
