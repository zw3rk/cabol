# Four-language sample-parity Phase 0 review record

Date: 2026-08-11

This dossier preserves the complete independent Sol review sequence for the
Phase 0 sample-parity matrix. The five local response files are verbatim,
byte-identical copies of the raw reviewer responses. The raw prompts, metadata,
and stderr logs remain at the recorded temporary paths; their byte counts and
SHA-256 digests were recomputed when this dossier was written.

## Outcome and claim boundary

Phase 0 passed after four rejected revisions and a fifth Sol xhigh PASS. It
establishes a truthful inventory and an enforceable future acceptance boundary.
It does **not** establish equal public sample coverage.

- Controller implementation base: `204b14f5db67f9f075e0f4434b79fdc6c2c6539f`
- Reviewed lane commit: `f7227af5b275d8ff321146214e8c0bebe8244c66`
- Integrated controller commit: `1814f6ab5f17b61c6b5b563f84a1cd89e0ec08fd`
- Inventory: PasCard 47, AdaBasic 22, CardaLog 17, Karda 19; total 105.
- Required cells: FC01, FC03, FC05, and native-showcase for each language; total 16.
- State: 0 `example`, 16 `test-only`, 0 `absent`.
- Completeness remains intentionally RED for all 16 cells. No product claim or
  language-readiness counter changed.
- The ordered future runtime portfolios contain 3 FC01 vectors, 4 FC03
  vectors, 5 FC05 vectors, and 2 native-showcase vectors.

The 16 RED cells are:

| Language | RED cells |
|---|---|
| PasCard | FC01, FC03, FC05, native-showcase |
| AdaBasic | FC01, FC03, FC05, native-showcase |
| CardaLog | FC01, FC03, FC05, native-showcase |
| Karda | FC01, FC03, FC05, native-showcase |

## Luna implementation record

Both bounded attempts used `gpt-5.6-luna`, mode `impl`, effort `high`, the
Codex dispatcher, the isolated worktree
`/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811`, and an
outer 2,400-second timeout. Dispatcher exit 0 was not treated as acceptance.

### Attempt 1 — rejected

- Dispatch time: `2026-08-11T13:22Z`; dispatcher exit 0.
- Work order: `/tmp/cabol-parity-matrix-manager.5d9bgN/WORK-ORDER.md`, 7,323
  bytes, SHA-256
  `c471503139d44c4a8f14998f38e314d39b7354b44d44f20345d414ebe7bc6986`.
- Raw directory:
  `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/model-fleet-501/codex-gpt-5.6-luna-20260811-202203`.
- `response.md`: 1,942 bytes,
  `b26c6a41f950681cddaa79f31e0b0729798088d5f7117b4188b50f0d4d081548`.
- `meta.env`: 268 bytes,
  `235a2d12c14b0871cf43990b00e7f991df2c871a4dc49253d1c7b46b3741d10c`.
- `stderr.log`: 10,819,297 bytes,
  `c1c3719f28b42f3d0cd0c89b9a55c5e1063a8ef03f889a271f6dbf7438febbcc`.
- Rejection: it falsely labelled 10 cells as examples, used ceremonial
  evidence, and admitted a fake overlay instead of live public routes.

### Attempt 2 — accepted only after manager hardening and review repairs

- Dispatch time: `2026-08-11T13:55Z`; dispatcher exit 0.
- Repair order: `/tmp/cabol-parity-matrix-manager.5d9bgN/REPAIR-ORDER.md`,
  6,112 bytes, SHA-256
  `a91835850e5ad00d9d3f1741c8c502ee5fe4706e65a1aee897eff3951a792c81`.
- Raw directory: `/tmp/cabol-parity-matrix-manager.5d9bgN/luna-attempt2`.
- `response.md`: 2,873 bytes,
  `ee191495283893bd8e28c013bf64557743bc10854afa1ffc4fcc8e50c21379d6`.
- `meta.env`: 221 bytes,
  `f4a031ce373033df2c65ca55108abec50556afe688ecdeb64596f86df53527da`.
- `stderr.log`: 9,343,767 bytes,
  `2327ec361620ab2eb6ed8c5fce393ab97a315a800480e9447114997b3a4aebb9`.
- Luna corrected all 16 cells to `test-only` and added live inventory probes.
  The manager then hardened the implementation against every finding below.

## Independent Sol xhigh review sequence

### Review 1 — FAIL

Verbatim response: [review-1-response.md](review-1-response.md).

Raw directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/model-fleet-501/codex-gpt-5.6-sol-20260811-212810`

| Raw file | Bytes | SHA-256 |
|---|---:|---|
| `response.md` | 5,351 | `f39c829eeb7f44ef1834de7884a6f3cfd7d57e8e1f278a0e693e224d5c4f324d` |
| `meta.env` | 269 | `64413139a90d16e39d77c4d6360a6ab64b0ad3f9843960b5d494fdf15d4b300d` |
| `stderr.log` | 528,755 | `55726f722d25e6559c007e274983b4a274244def6d7b347ca0cf501a2c3f5d3f` |

Findings: the example boundary could false-green; the portfolio collapsed
distinct cases; completeness skipped part of the audit and hard-coded RED; the
baseline record was absent; PasCard's skipped source was omitted; and process,
capture, source-stability, and determinism bounds were incomplete.

Repairs: the manager required empty gaps, exact source roots/extensions, exact
prebuilt public CLI selectors, typed live retained evidence, exact diagnostic
locations, the ordered 3/4/5/2 portfolios, generated identity before
completeness, dynamic RED/GREEN rendering, a dated live baseline, complete
source-omission equality, capped private-process capture, TERM-to-KILL cleanup,
and before/after source checks for both deterministic runs.

### Review 2 — FAIL

Verbatim response: [review-2-response.md](review-2-response.md).

Raw directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/model-fleet-501/codex-gpt-5.6-sol-20260811-215220`

| Raw file | Bytes | SHA-256 |
|---|---:|---|
| `response.md` | 4,049 | `44b4dfa68161425183c1ea91b5975201bf184a084e7335023a73f460b71b7b10` |
| `meta.env` | 269 | `c639d69e62bcb6382d45d83b9b7793b4c4cf2b9219f901dadae70ec75668f6d7` |
| `stderr.log` | 327,602 | `02ccfb22876057a7917f90e66a2024a3495d1460fa302a1ca58db1bf02acd940` |

Findings: wildcard runtime matches and exit-zero negatives could pass; runtime
vectors could be reused; duplicate IDs defeated exact portfolios; invalid
sources could sit outside language roots; test-only diagnostics claimed fake
`:1:1` locations; all-example output remained RED; omission checking was
one-way; and a generated `pyc` escaped the ACL.

Repairs: the manager enforced anchored patterns with named outcomes, positive
exit 0 and negative nonzero, distinct checked-in vector paths and digests,
exact vector order/cardinality, language-rooted invalid sources and extensions,
explicitly unchecked test-only diagnostics, dynamic all-green output,
bidirectional omission equality, and a no-bytecode execution and scan policy.

### Review 3 — FAIL

Verbatim response: [review-3-response.md](review-3-response.md).

Raw directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/model-fleet-501/codex-gpt-5.6-sol-20260811-220731`

| Raw file | Bytes | SHA-256 |
|---|---:|---|
| `response.md` | 2,096 | `84c0e5730b0a390467032f4b9b6bbaf29bbd0b21332d0537decfac13ef4a5242` |
| `meta.env` | 269 | `3626e94e46fcba83f3e721b2cbd80714ddfffc29d4bf31df0647dcdf9ac1fe60` |
| `stderr.log` | 565,274 | `b797341f314e9e073361b02f9140b5ad32833b69b971f23811cdc4fb3a115c1d` |

Findings: non-`make` test-only commands were unrestricted; canonical vectors
could diverge between languages; and the all-green self-test left stale gaps.

Repairs: the manager limited test-only evidence to one existing reviewed Make
target, required cross-language identity of every vector's path, length, and
SHA-256, and made the all-green mutation clear gaps before asserting that no
`Gap codes:` text remained.

### Review 4 — FAIL

Verbatim response: [review-4-response.md](review-4-response.md).

Raw directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/model-fleet-501/codex-gpt-5.6-sol-20260811-221634`

| Raw file | Bytes | SHA-256 |
|---|---:|---|
| `response.md` | 977 | `dd0184939402ecbb0d8ece30fc43442b483edade67b711111b6c491ac94b5ab8` |
| `meta.env` | 269 | `2e1fcaea4def3c242ba7bb834ad93435542976b924123639c1eabc6a344b27fd` |
| `stderr.log` | 964,692 | `2fdf2dd291ec4d7f1186d8cf9911dc1f3a1b931d775eb976efc2dc18e70d82dc` |

Finding: the self-test rejected only the literal `Gap codes: .`; arbitrary
stale `Gap codes:` text could still pass.

Repair: the assertion now rejects any `Gap codes:` occurrence in a GREEN view.

### Review 5 — PASS

Verbatim response: [review-5-response.md](review-5-response.md).

Raw directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/model-fleet-501/codex-gpt-5.6-sol-20260811-222437`

| Raw file | Bytes | SHA-256 |
|---|---:|---|
| `response.md` | 1,557 | `7432cdd9fb467b94717067d5553ab89637bc6b31759695f4c54e2e7c8a991224` |
| `meta.env` | 269 | `c4bb6398f5c174d664bac9421f9415b043f6654fc3d2a0b4edd66cfe0f21cf86` |
| `stderr.log` | 420,684 | `1f5d132091eeb17deed97a82bf7aa843b52821e543ee86e4dfeb7dc886a59a88` |

Verdict: no material false-green or honesty blocker remained. The reviewer
confirmed the six-file implementation ACL, exact census, truthful 16-cell RED,
ordered portfolio, exact public routes, canonical vector identity, exit and
outcome rules, live diagnostics, evidence binding, deterministic execution,
generated-byte identity, duplicate-key rejection, Karda documentation, and
fail-closed completeness order.

## Final manager verification

The manager ran these checks after the final repair and before commit:

| Command or check | Exit / result |
|---|---|
| Python source compilation with `python3 -B` | 0 |
| Strict JSON parse, including duplicate-key guard | 0 |
| `bash -n scripts/test/family/test_language_sample_parity.sh` | 0 |
| `make generate-language-sample-parity` and `make check-language-sample-parity-generated` | 0 / 0 |
| `timeout 1200 make test-language-sample-parity-self-test` | 0; `language sample parity self-tests: PASS` |
| `timeout 1200 make test-language-sample-parity-audit` | 0 |
| `timeout 1200 make test-karda` | 0; 242 core tests and the separate Karda suites passed |
| `timeout 1200 python3 scripts/test/family/check_language_sample_parity.py --completeness` | 1, expected RED with exactly 16 cells |
| `timeout 1200 make test-language-sample-parity` | 2 from Make, expected because the checker returned 1 for the 16-cell RED |
| `git diff --check`; ACL, bytecode, attribution, and prohibited-proof scans | PASS |

Relevant preserved manager logs are under
`/tmp/cabol-parity-matrix-manager.5d9bgN/`. The final completeness output is
7,023 bytes with SHA-256
`8d1f3d90659057412d4722a2d0b15fa9553d172c6f823291bfc969a95c1afe6e`;
the final self-test log is 40 bytes with SHA-256
`850a308c69d956d791c012a12e6a17ed7128c4880e62284743da901b5a5d2af1`;
and the final Karda log is 13,352 bytes with SHA-256
`dc37702b43300c985c297018844a2493a00283c81b17ce0894b4268c16497094`.

No review or implementation lane pushed upstream. No attribution trailer was
added.
