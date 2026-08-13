# S-02 canonical ScriptInfo review evidence

## First review — rejected candidate

- Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813`
- Reviewed base: `4144ea43729d21211735d19b40c7ccde04d66ce7`
- Reviewed tip: `5d2ffa509a032044397d50be251d3c59413b4437`
- Reviewer model: `gpt-5.6-sol`
- Reasoning effort: `xhigh`
- Review mode: cleared-context and read-only; the reviewer made no candidate edits
- Verdict: `FAIL` before stacking
- Blocking defect: the public `context_var` can equal the reserved free gate-hole marker, so final substitution captures and corrupts the real ScriptContext reference
- Review file: `sol-xhigh-review-1.md`
- Review SHA-256: `90a049740e5ba12b5057e4c249cec593a2a6c17a43fbfe637c1a973e8a187d22`
- Review byte count: `7421`

## Second review — repaired source candidate

- Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813`
- Reviewed base: `4144ea43729d21211735d19b40c7ccde04d66ce7`
- Repaired tip: `44e12c6a078851ae9cd9dfb29fa0445db2074920`
- Reviewer model: `gpt-5.6-sol`
- Reasoning effort: `xhigh`
- Review mode: cleared-context and read-only; the reviewer made no candidate edits
- Verdict: `PASS-SOURCE-CANDIDATE`
- Review file: `sol-xhigh-review-2.md`
- Review SHA-256: `c73fc2ff954adbdcb4e81f28167cb8dcbbb35811634f1ec9835c2e1afdb0f6af`
- Review byte count: `8635`
- Integration boundary: staging only; do not integrate the S-02 source candidate alone
- Dependent-migration boundary: integrate S-02 with the required canonical CardaLog and Karda fixture migrations, the controller-owned Karda family-native helper migration, and separately reviewed PasCard, AdaBasic, and CardaLog baseline migrations as one green stack

## Dependent staging red probes

- Evidence file: `staging-red-probes.md`
- SHA-256: `e194191cb6aee49aca0902c91b1b43d7ed634150d5deedbf172fd606629d691f`
- Byte count: `2873`
- Result: CardaLog and Karda fail at the expected retired ScriptInfo fixture
  sites, with CardaLog's two known baseline changes kept separate
- Claim boundary: red staging evidence only; S-02 remains unaccepted and no
  parity cell changed

## Fixture-architecture review

- Review file: `sol-xhigh-fixture-architecture-review.md`
- Reviewer model: `gpt-5.6-sol`
- Reasoning effort: `xhigh`
- Review mode: cleared-context and read-only
- Verdict: `FAIL-WORK-ORDERS`; the backend source candidate remains sound
- SHA-256: `469f6ca21023bb1874f64f7e6ba80caf6168241e743ba4c3c343aa04fa5b420a`
- Byte count: `3689`
- Corrections applied before dispatch: CardaLog FC05 malformed coverage,
  strict outcome classification for all edited matrices, committed-diff and
  tracked-dirt gates, and an explicit combined-stack acceptance stop
- Corrected CardaLog work-order SHA-256:
  `348324c1e625061c5c50f461611a1eb2b75e1d06f33cbda4bfc31ccf421ec558`
- Corrected Karda work-order SHA-256:
  `1d11b0d0dc453fce7d21c74a127e8cfc832daa044a9a0b0d5bae07f3f789cef3`

### Corrected-work-order re-review

- Review file: `sol-xhigh-fixture-architecture-review-2.md`
- Verdict: `PASS-WORK-ORDER-ARCHITECTURE`
- SHA-256: `c75a8e49bc5016f523af3e750e4d11cc5ac3ff4f21e40d95f9e5fc7824151f53`
- Byte count: `1699`
- Boundary: implementation, manager reproduction, and final combined-stack
  acceptance remain required

## CardaLog fixture implementation review

- Candidate worktree:
  `/Users/angerman/Projects/zw3rk/cabol-cardalog-s02-fixtures-20260813`
- Candidate commit: `648bac8f8c2b3c25839c9faf0799515befc77c5b`
- Reviewer model: `gpt-5.6-sol`, reasoning effort `xhigh`
- Review mode: cleared-context and read-only
- Verdict: `PASS`
- Verbatim review: `sol-xhigh-cardalog-fixture-implementation-review.md`
- Bytes: `1553`
- SHA-256:
  `4c670b58fc6f663e628b4e89bdf6f7c0597528f0f5c5b8a9637b29d7f85b6f1b`
- Boundary: the four-file fixture migration is independently accepted, but it
  remains staged until the full writable S-02 integration stack passes. It
  changes no S-02 or parity claim by itself.
