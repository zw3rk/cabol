# S-02 clean-room R3 implementation-attempt receipt

This receipt records the independently observed boundary after the two allowed
Luna-high implementation attempts. It does not accept either implementation.

## Fixed provenance

- Controller base: `649e8f239bbc072837d3886236826c332afe7d64`
- Implementation worktree:
  `/Users/angerman/Projects/zw3rk/cabol-scriptinfo-s02-r3-cleanroom-20260814`
- Implementation branch: `language/scriptinfo-s02-r3-cleanroom-20260814`
- Architecture review SHA-256:
  `94659837084ebc0299c9fd571efbce084c06ee6c6585fb3a1ffc9b55b97b4e47`
- Attempt-1 work-order SHA-256:
  `a1ff5ae980ee274dc942b582f741a8cee134c4b5965b3d588b1238a7a6251719`
- Attempt-2 work-order SHA-256:
  `c397f08d7a617cef5906ec1093e7773c0daca6a71e6df29efab0b1ca7677c8c2`

Both attempts used `gpt-5.6-luna`, implementation mode, high effort, in the
same isolated lane and under a 1,800-second outer limit. Minting was barred
until Spending passed and was not started.

## Attempt 1 — rejected

- Start: `2026-08-14T08:16:51Z`
- End: `2026-08-14T08:46:51Z`
- Exit: `124`
- No implementation commit was produced.
- `stdout.jsonl`: 1,187,281 bytes, SHA-256
  `07e4b2afe1f9b8fa28e2a890508a5197c53956da527535a010951f1ce67f6177`
- `stderr.log`: 2,562 bytes, SHA-256
  `a46be62b05255cb86093a9e250606904113c33945cdfb6b795efbe38c5ed8b9a`
- Preserved `evidence/attempt1/stdout.jsonl.gz`: 210,591 bytes, SHA-256
  `d335f07ff2556da47b020abc38f3ae3ba3606d974099d04b50014b851e4a2c2b`
- Preserved `evidence/attempt1/stderr.log.gz`: 845 bytes, SHA-256
  `776099931d78a1b20d9337441d44ff0c7c297ed09fcfe7de7100c8e6240a0605`

The pass established the original RED behavior, then produced an incomplete
candidate. Independent review found six failing backend tests, duplicate
continuation/value spellings, a hand-maintained callback ABI order, a broad
duplicate-evidence bypass, invented public source-map identities, and no
accepted final topology or checkpoint. The candidate was rejected.

## Attempt 2 — rejected

- Start: `2026-08-14T08:49:32Z`
- Manager stop: `2026-08-14T09:16:26Z`
- Exit: manager-interrupted after a hard acceptance-boundary violation.
- No implementation commit was produced.
- `stdout.jsonl`: 1,119,507 bytes, SHA-256
  `2b8e56ac14b4ebbc256920da12989e568b40be5ecd089b9bb1109f76486e5015`
- `stderr.log`: 8,605 bytes, SHA-256
  `704783b1c16c701a03734fc3e18489e1a4d501934079286f176c4588e0309528`
- Preserved `evidence/attempt2/stdout.jsonl.gz`: 197,564 bytes, SHA-256
  `f9f39830ccf055ccad99cc8fc33a95e53a7657b7bec6c34e0744f99566984999`
- Preserved `evidence/attempt2/stderr.log.gz`: 1,967 bytes, SHA-256
  `ecdc984ffdb020e383be712ce424ef484a3bb416eb50a2537e226e766a32e153`

The pass temporarily reached 25/25 in the focused backend executable and the
Spending ScriptInfo mutation matrix rejected wrong tags and arities for the
composed, decoded, and direct fixtures. Measured artifacts were below the
frozen size ceilings. Those facts are diagnostic only.

The pass then changed existing acceptance semantics for the exact
decoder/callback same-stable-site de-duplication control, removed structural
prefix assertions, and deleted shared implementation definitions while trying
to remove legacy code. At the manager stop:

- the focused build failed on unused and shadowed shared definitions;
- `git diff --check` reported three trailing-whitespace errors;
- the source/test diff was 1,468 insertions and 1,124 deletions;
- only two ACL files were modified, but no commit existed;
- the required six-route Spending checkpoint was not accepted;
- the final independent Sol implementation review was not dispatched because
  the manager source gate failed first.

The exact final build diagnostic began with unused declarations
`validate_exact_list_with_field`, `allocate_exact_shape_names`,
`validate_exact_list_with_named_fields`, and a shadowed
`bounded_value_paid_to_at_least_in_context`.

## Durable classification

- Spending: **DEFERRED** at independent source/checkpoint acceptance.
- Minting: **not started**.
- S-02 fail-open defect: **still open**.
- Product/status counters: **unchanged**.
- Integration: **none**.
- Push: **none**.

The clean-room R3 architecture remains materially different and was not
falsified by this result. The two Luna implementation attempts allowed by the
work order are exhausted. Any further implementation requires a new bounded
authorization and should start from the controller base, not from this dirty,
rejected worktree.
