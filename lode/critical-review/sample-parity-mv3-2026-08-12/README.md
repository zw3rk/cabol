# Sample-parity M-V3 review record

Date: 2026-08-12

M-V3 is **DEFERRED** after two bounded Luna attempts and two independent Sol
xhigh FAIL reviews. No schema-v3 product code was accepted. The controller
remains at the accepted schema-v2 boundary: 0 `example`, 16 `test-only`, 0
`absent`; completeness is intentionally RED. This result promotes no cell and
changes no language-readiness or product claim.

The two local review files are verbatim, byte-identical copies of the raw Sol
responses:

| Review | Verdict | File | Bytes | SHA-256 |
|---|---|---|---:|---|
| Attempt 1 | FAIL | [review-attempt-1-response.md](review-attempt-1-response.md) | 10,274 | `a7fe85dfff084ae4fdc2366b3a175977588ecd7b127864c1c7d58961cb741479` |
| Attempt 2 | FAIL | [review-attempt-2-response.md](review-attempt-2-response.md) | 11,312 | `47556230c0dfef7aeae7a5ee5dc2de5cbb97552a8362d676fef41c1d63275157` |

The rejected implementation diffs and large dispatcher stderr logs are not
copied into this dossier.

## Frozen scope and attempt record

- Controller base for both fresh implementation lanes:
  `e27a7ef2389ed5ceba51bb5a68e29bff504e43cb`.
- Product ACL: `test/family/language_sample_parity.json`,
  `scripts/test/family/check_language_sample_parity.py`,
  `scripts/test/family/test_language_sample_parity.sh`, and
  `lode/language-family/SAMPLE-CONTRACT-PARITY.md` only.
- Every Luna and Sol dispatch used the Codex dispatcher, the exact requested
  model, mode, and effort, and an outer 2,400-second timeout. Dispatcher exit 0
  was never acceptance.
- No rejected implementation was integrated or pushed.

### Attempt 1 — rejected

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812`.
- Branch: `audit/sample-parity-mv3-20260812`.
- Dispatch started `2026-08-12T01:47Z`; Luna `gpt-5.6-luna`, mode `impl`,
  effort `high`; dispatcher exit 0.
- Work order: 10,541 bytes; SHA-256
  `0e630b72bf6072b3e6b5fdf7f35fefa4c8b9d9fd1c732579a73ff4e420b27678`.
- Rejected forensic commit:
  `704fe921d1da589101aa316217e7622e813724b3`.
- Luna raw response: 973 bytes,
  `326a993ca941d0cdfe684b9b7eea1758eb1857a5e0f4fadfd61d2dc2c5f23054`.
- Luna metadata: 265 bytes,
  `bbbbba00ea3be71d95689324a3b7abb017803ab4b480e1aad94f1ba11fe5fc76`.
- Luna stderr: 9,451,155 bytes,
  `fee3a59ddf886e377139d2b4f7231e64cfe8c0b78c0227a83da31608d3d672ae`.
- Sol prompt: 3,985 bytes,
  `2fb02839177bbf280b867dabbacb7370d34871db819888865ec0f52d5ccec201`.
- Sol metadata: 266 bytes,
  `487405ba17c4b8e7dc58c343c7fe9073b310f2c0ab176ea605c2f84810a352aa`.
- Sol stderr: 613,531 bytes,
  `96c5996b111db75f2a1d3844531e5be7e8001cb70c78190ac06b3c3b74d3dfd3`.
- Manager mutations proved that a mismatched source/input/route could false
  green and that the arguments binding could not reach the live executor.
- Sol found a disconnected probe, non-executable argument/Unit bindings,
  ceremonial artifact/cost/Flat evidence, missing strict binding consumption,
  unsafe cleanup, and incomplete mutations.

### Attempt 2 — materially changed repair, rejected

- Fresh worktree:
  `/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812`.
- Branch: `audit/sample-parity-mv3-r2-20260812`.
- Dispatch started `2026-08-12T02:25Z`; Luna `gpt-5.6-luna`, mode `impl`,
  effort `high`; dispatcher exit 0.
- Repair order: 12,573 bytes; SHA-256
  `d3813cfed253d29f792d84f6d5022ea8195e0bc637f7dd74730d05d9a24ba201`.
- Luna raw response: 592 bytes,
  `c99fb84ac39e397d95eb4316166c4299015aa662bb25d4dd9b31e372e40ed12a`.
- Luna metadata: 268 bytes,
  `af637014be94a73badd4556d8836f85ef3569a847152cce720107b0b55ad84ea`.
- Luna stderr: 23,019,726 bytes,
  `da998e3d7eb8bc3a5d2eee589bbfd9af0c080fd02cbd603b2de8c3e0a6218a3e`.
- Sol prompt: 4,624 bytes,
  `44e92a1f68fd4307b4ade9debaaea931459c0a8813f3df6669e94b12d1d7fd57`.
- Sol metadata: 269 bytes,
  `a460afb10c6e4c040e24dd41e0f39fbc5ae6d498e5c40f9a14576cb6becd3609`.
- Sol stderr: 540,271 bytes,
  `b5872270586ccdd305bf5083b6bbc8a24908999e7db9de23f7c63e2a249460bb`.
- Luna could not commit inside its sandbox. The manager reviewed the resulting
  three-path product diff directly and rejected it; no product commit exists.

## Independently run gates

Both candidates reached the same visible current-boundary results:

| Command or check | Result |
|---|---|
| `timeout 1200 make test-language-sample-parity-self-test` | exit 0 |
| `timeout 1200 make test-language-sample-parity-audit` | exit 0 |
| `timeout 1200 make check-language-sample-parity-generated` | exit 0 |
| `timeout 1200 make test-family-portfolio` | exit 0; 13/13 |
| `timeout 1200 make test-family-native-identity` | exit 0; 4/4 |
| direct completeness checker | exit 1; exactly 16 RED cells |
| `make test-language-sample-parity` | exit 2 from the expected RED checker |
| Python AST, shell syntax, strict JSON, ACL, bytecode, attribution, and `git diff --check` checks | PASS |

These gates show that each rejected candidate could reproduce the current RED
boundary. They do not prove that schema v3 could safely accept a future example.

## First exact frontier

Attempt 2 made future promotion structurally impossible: generic manifest
validation required exactly 0 examples and 16 test-only cells. The same checker
also rejected frozen valid native shapes: a shared explicit Unit token in two
distinct source groups, CardaLog's one-group/two-argument portfolio, and the
pinned PasCard diagnostic at column 0.

The opposite-binding control only reran the already-declared opposite vector.
It did not hold the original vector authority fixed while substituting only the
binding. The fixture carried authority in private environment variables rather
than deriving it from the public command line. Cost and Flat facts were
checker-defined formulas rather than public observations. Group/vector identity,
source membership, output alias rejection, descendant cleanup, signal cleanup,
runtime mutations, and accepted schema-v2 inventory controls were incomplete.

This is an architectural DEFERRED boundary, not falsification of equal sample
coverage and not permission to weaken the 16-cell contract.

## Smallest sound next architecture

1. Separate generic promotable schema validation from the current-phase
   assertion that the accepted repository remains 0/16.
2. Restore all accepted schema-v2 inventory, portfolio, omission, baseline,
   capability, retained-evidence, and generated-report controls.
3. Bind exact group and vector IDs into digests and canonical receipts. Require
   complete source membership, reference-set equality, and real output identity.
4. Make the fixture parse the rendered public argv. Private environment data may
   inject failures only; it may not carry authority.
5. Run the opposite control under the original group/vector route and change
   only the typed binding. Compare complete bindings, so the same Unit token may
   remain valid in different source groups.
6. Obtain cost, Flat, fingerprint, and route/version facts from the public tool
   or sidecars. Otherwise record typed `Uncosted` or `Unavailable`; never invent
   evidence in the checker.
7. Supervise every process group from the main thread with bounded TERM, KILL,
   direct-child reap, and group-disappearance verification.
8. Add the complete runtime mutation matrix before another candidate can pass.

M-V3 consumed its authorized 2/2 Luna attempts. The M-V3-dependent native,
L-C3D, K2C, and common FC01/03/05 lanes were not started in this continuation.
They remain prerequisite-blocked. Another implementation attempt requires a
new, explicit numeric authorization and a materially different work order based
on the architecture above.
