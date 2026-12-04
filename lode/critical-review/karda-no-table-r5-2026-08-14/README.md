# Karda R5 tabular-dialect removal — Gate 0 boundary

Date: 2026-08-14

Controller branch: `audit/2026-06-17-findings`

Controller and lane base: `77cbb2ed857ee7019cc24b56a0af8f75d317fc43`

## Result

**DEFERRED before implementation.** The public Karda tabular dialect is still
reachable at this boundary. No frontend source, test, example, or public API
changed.

The Luna middle-manager followed
`lode/language-family/m6/WO-KARDA-NO-TABLE-R5.md` in the fresh worktree
`/Users/angerman/Projects/zw3rk/cabol-karda-no-table-r5-20260814`.
The non-model ZCode preflight selected `zai/glm-5.2`. The one read-only provider
identity request also requested `glm-5.2`, but it failed with HTTP 401
`invalid x-api-key` before the provider returned response-model metadata.
Therefore no served model was qualified and the work order correctly forbade
an implementation dispatch.

This is an authentication boundary, not a rejection of the approved language
design. The approved design remains:

- Karda is an APL/K/q-inspired array language.
- Public `TABLE`, `ROW`, `SCHEMA`, table-form
  `THRESHOLD`/`CONSTRAINT`/`ASSERT`, and `SUM(column)` syntax must be rejected
  with the stable `KARD-E1008` CardaSQL migration diagnostic.
- Valid vector `ASSERT <value> IN SIGNERS` and the typed Array IR route must
  remain supported.
- CardaSQL is possible separate future work and is not implemented here.

## Evidence

| Item | Value |
|---|---|
| Requested model | `zai/glm-5.2` |
| Served model | none; authentication failed first |
| Provider result | HTTP 401 `invalid x-api-key` |
| Identity attempts | 1 read-only probe |
| Implementation attempts | 0 |
| Lane tip | `77cbb2ed857ee7019cc24b56a0af8f75d317fc43` |
| Tracked lane changes | none |
| Lane commits | none |
| Push | none |
| Rollout SHA-256 | `0e9325f20e149946ffe77f4d0f5874a1f0db64993cedca7193dde712d46e1ba0` |

The manager-authored Gate 0 record is preserved in
`gate0-identity-evidence.md`. Raw transient evidence was observed at:

- `/tmp/cabol-karda-r5-luna-manager-20260814/response.md`
- `/tmp/cabol-karda-r5-gate0.6lLlHJ/`
- `/tmp/cabol-karda-r5-identity.2hnTI9/`

No secret or credential value is copied into this dossier.

## Resume condition

Refresh the configured ZCode Z.AI authentication. Then start a new bounded
identity probe from the unchanged lane base. Frontend implementation may start
only if response metadata identifies the served model accepted by the current
work order. A client-side requested-model setting alone is not acceptance.
