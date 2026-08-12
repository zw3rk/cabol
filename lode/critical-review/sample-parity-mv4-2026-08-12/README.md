# Sample-parity M-V4 review record

Date: 2026-08-12

M-V4 is **DEFERRED** after all three authorized Luna attempts were rejected by
the reviewing manager. No schema-v3 product code was accepted. The controller
therefore remains at the accepted schema-v2 boundary: 0 `example`, 16
`test-only`, 0 `absent`; completeness is intentionally RED. No cell was
promoted, no downstream sample lane was unblocked, and no language-readiness or
product claim changed.

The review files in this directory are verbatim copies of the fresh Sol xhigh
responses. The large Luna stderr logs and rejected diffs remain in their
forensic worktrees and temporary manager evidence roots; this dossier records
their byte counts and digests without treating them as accepted source.

## Frozen scope

- Controller base for every fresh lane:
  `5bf7e9500289562156b4ef9e8b08854ddd848345`.
- Product ACL: `test/family/language_sample_parity.json`,
  `scripts/test/family/check_language_sample_parity.py`,
  `scripts/test/family/test_language_sample_parity.sh`, and
  `lode/language-family/SAMPLE-CONTRACT-PARITY.md` only.
- Each attempt used Luna `gpt-5.6-luna`, mode `impl`, effort `high`, under an
  outer 2,400-second dispatcher timeout in a fresh worktree.
- Dispatcher exit 0 was never acceptance. All three candidate branches still
  point at BASE and contain only uncommitted rejected diffs.
- No candidate implementation was integrated or pushed.

## Preserved evidence index

Every Luna response, manager verdict/reproduction that existed, and independent
Sol response is preserved below. Copies from manager evidence roots were
checked byte-for-byte with `cmp` before commit.

| File | Bytes | SHA-256 |
|---|---:|---|
| [`attempt-1/luna-response.md`](attempt-1/luna-response.md) | 1,161 | `441e3a2ef58827a5c9ff5bbcfd9bcc249954763176737959e3119f5ddeac8af4` |
| [`attempt-1/manager-false-green.log`](attempt-1/manager-false-green.log) | 354 | `3a7912604abb4d4d0a1d95c392f826cc91569b2c417f65e883710113897f10eb` |
| [`attempt-1/manager-verdict.md`](attempt-1/manager-verdict.md) | 2,822 | `c0d27b2a7554005bb9bbf870c8109d33579bfc7bf6f383f7b4c94deaaa97ca22` |
| [`attempt-1/manager_false_green.py`](attempt-1/manager_false_green.py) | 3,901 | `0ab14478b4c8733fe057f67318eb140caed1ecdc50a8d4a7ff305a2f3a930274` |
| [`attempt-2/luna-response.md`](attempt-2/luna-response.md) | 856 | `94f03efabd21ee0bf628e615dd3ab18cb333ca8a00867332c59b9e2f7e75ce01` |
| [`attempt-2/manager-false-green.log`](attempt-2/manager-false-green.log) | 405 | `df4b1f1697c7f54bc01f8f777d567ce76791b858c415a06434c1ed87b19ffbed` |
| [`attempt-2/manager-verdict.md`](attempt-2/manager-verdict.md) | 2,235 | `ef20dc80a035ffe653f5dab50a8eeb300bb181c9aa59ea805489a868d4ef7af3` |
| [`attempt-2/manager_false_green.py`](attempt-2/manager_false_green.py) | 3,127 | `0272031f5b6bdb47f260a66aa27498fdcb2439c6f5e917e874ac161f4a0c2dba` |
| [`attempt-3/luna-response.md`](attempt-3/luna-response.md) | 893 | `fe3b8799b8c84c9481b08d71157ac9e1e788ebdbe589eb32a4f00ad1db514295` |
| [`attempt-3/manager-verdict.md`](attempt-3/manager-verdict.md) | 3,331 | `3e0cbedca14f204cbc9b91d5d1a063aecde90bc741d805b27bbc2948d1c5c480` |
| [`review-attempt-1-response.md`](review-attempt-1-response.md) | 9,771 | `75b83d37df3d391379a533d0d9062877f1eaac5be2408ba959ece7492b56e0b8` |
| [`review-attempt-2-response.md`](review-attempt-2-response.md) | 19,958 | `cb3433c8160474df7f8f382aa8063387105aa7aeff9b14a7769a0b1214411ff3` |
| [`review-attempt-3-response.md`](review-attempt-3-response.md) | 7,491 | `42ccd3146c86442e3b2217172c96d1f4ceaf054f24b25e7b9d30f0afcb931d4b` |

## Attempt record

| Attempt | Worktree / branch | Dispatch UTC | Work-order SHA-256 | Rejected diff bytes / SHA-256 |
|---|---|---|---|---|
| 1 | `cabol-sample-parity-mv4-a1-20260812` / `audit/sample-parity-mv4-a1-20260812` | 05:34:12–06:08:32 | `1b973618280c27838028e1b65b8ee5d87c98cbb933a0b391af7b3dbc2f163da7` | 83,879 / `2f7db170dde9bd9c4a88dbf2f583485add56afbafb7c271d253095d832d34982` |
| 2 | `cabol-sample-parity-mv4-a2-20260812` / `audit/sample-parity-mv4-a2-20260812` | 06:28:56–06:57:33 | `5b9d35990297b89e415d819a943344914d2721632407cccecf4f9460b55ffdce` | 173,654 / `f94c95cbabd61a76f720258bff44aa55d22bd4b1f02f4151020d863ebd72588a` |
| 3 | `cabol-sample-parity-mv4-a3-20260812` / `audit/sample-parity-mv4-a3-20260812` | 07:21:59–07:58:05 | `c89227dbb6ec5ae6853ad4dec87183d08ddce5b192ef38630ec4b41fab5a03b0` | 101,089 / `025919aafd903c1a60e0e438c15934182df54dcd1f4b2a7f704ca6b7e511bc96` |

All three dispatches exited 0. Their raw Luna evidence is:

| Attempt | Response bytes / SHA-256 | Metadata bytes / SHA-256 | Stderr bytes / SHA-256 |
|---|---|---|---|
| 1 | 1,161 / `441e3a2ef58827a5c9ff5bbcfd9bcc249954763176737959e3119f5ddeac8af4` | 234 / `9a2f44e7db147e219a06912867a1abd3e52e31e98c62a3c37174960ab1eec50b` | 15,583,113 / `fcd3b1474492fd531f7a26f96094bedd6ffcda01d233760049b3a0cd424c85db` |
| 2 | 856 / `94f03efabd21ee0bf628e615dd3ab18cb333ca8a00867332c59b9e2f7e75ce01` | 234 / `c4a2ce0ec5593db61c4cd82236ef05f5284af0b0a791959f06e76a42eb87a71d` | 33,295,671 / `2530dbc4b351b829e82eb8136cf8f8bea78a4642a4feb37e47561e5b6c4153d8` |
| 3 | 893 / `fe3b8799b8c84c9481b08d71157ac9e1e788ebdbe589eb32a4f00ad1db514295` | 234 / `cbe35229c4b183fc2598645067954b4422487f85ec49f1a8d7d1c598bbf856eb` | 17,899,310 / `bfe59222a260be95f7e01f5f13921ef0c7c6c9505002a50f5301a291d11674b5` |

## Why the attempts were rejected

### Attempt 1

The first candidate did not establish invalid-source authority, accepted
unrelated implementation lines as Unit parser/consumer evidence, omitted the
group/vector and digest authority from public receipts, and changed authority
when running the supposed opposite-binding control. Its cleanup path could
unregister a process group after failed termination. The manager's executable
counterexamples and the independent review both rejected it.

### Attempt 2

The repair made future promotion private and repository-specific. A valid v3
sample required a fixture bypass, `validate_manifest` hard-coded the current
0/16 count, arbitrary ordered command literals passed as routes, Unit review
still accepted unrelated lines, and the opposite trial had no live execution
path. It also deleted accepted v2 validation surfaces, invented cost and Flat
facts from byte lengths, lacked an exact cross-language FC registry, and did
not supervise process/output mutations at the required granularity.

### Attempt 3

The final candidate retained the accepted base and exposed clearer v3 seams,
but its self-test evidence was ceremonial:

- Receipt-field cases mutated parsed dictionaries in-process. The aggregate
  malformed cases all fed the same `{"bad": true}` object, and the
  noncanonical case compared local serializer output. They did not execute a
  distinct public child through the production parser.
- All ignored-binding and Unit controls ran the same child that exited 3. They
  did not invoke a language route or prove token consumption.
- Exit, signal, timeout, cap, divergence, live-descendant, cleanup, and
  parallel-signal cases reduced to children that exited 1 or 3. The named
  supervisor branches were not exercised.
- Every inventory case created the same unexpected regular file. No named
  symlink, hardlink, same-inode, directory, broken-link, FIFO, socket, absolute,
  or escaping-path condition was constructed.
- The synthetic matrix used one group per cell, arguments for every native
  sample, and an opposite binding for every vector. It did not model separate
  positive/reject source groups for AdaBasic, PasCard, and Karda, their required
  Unit binding, or the rule that Unit has no opposite trial. The printed
  `groups=16` and `opposite_trials=224` expose the mismatch.
- A process-global positive-run cache reused one synthetic run across cases.
  The required per-case evidence was not isolated.
- The single synthetic compiler emitted all three output roles for every
  language. It did not exercise each frozen route's natural sidecar and typed
  Unavailable policy.

The manager rejected attempt 3 before commit. The final independent Sol review
is preserved beside this file and is authoritative for its additional findings.

## Independently observed attempt-3 gates

| Command or check | Result |
|---|---|
| Python syntax, shell syntax, strict duplicate-key JSON, `git diff --check` | PASS |
| `timeout 1200 make test-language-sample-parity-self-test` | exit 0; printed 104 negative, 4 positive, 37 process controls |
| synthetic live report | 16 cells, 16 samples, 16 groups, 56 vectors, 224 opposite trials, 16 invalid routes, 528 processes |
| `timeout 1200 make test-language-sample-parity-audit` | exit 0 |
| `timeout 1200 make check-language-sample-parity-generated` | exit 0 |
| `timeout 1200 make test-family-portfolio` | exit 0; 13 tests |
| `timeout 1200 make test-family-native-identity` | exit 0; 4 tests |
| direct completeness | exit 1; exactly 16 RED cells |
| `make test-language-sample-parity` | exit 2; exactly 16 RED cells |

The green checks show that the rejected candidate reproduced the current RED
boundary. They do not prove that its schema or executor can safely promote a
future sample.

## Exact deferred frontier

M-V4 did not falsify equal sample coverage. It failed to qualify a generic,
promotion-safe evidence checker within three implementation attempts. The
first exact blocker is executable test authority: named controls must reach and
distinguish the real parser, binding, receipt, supervisor, and filesystem
branches. A counterexample name plus a generic exception or exit is not
evidence that the branch was tested.

The next implementation must require new numeric authorization. It should be a
smaller staged design, not a fourth repair of these monoliths:

1. Land generic schema validation and digest rules with table-driven structural
   mutations only after each law has an independent positive and negative.
2. Land the public receipt producer/parser as a separate vertical slice. Each
   receipt mutation must be emitted by a distinct child and rejected by the
   production raw-byte parser.
3. Land one real supervisor/filesystem branch per test with structured branch
   IDs, child PID/PGID evidence, and independent post-run liveness checks.
4. Build the synthetic 16/16 matrix from the approved binding model: FC file
   bindings, AdaBasic/PasCard/Karda source-bound Unit groups with no opposite
   trial, and CardaLog arguments. Do not use a process-global run cache.
5. Only after these slices pass, integrate one engine used unchanged by normal
   audit, completeness, and fixture execution. Then obtain a new cleared-context
   review before any product commit or cell promotion.

Until that happens, the accepted claim remains exactly 0 `example`, 16
`test-only`, 0 `absent`, completeness RED. The downstream native, L-C3D, K2C,
common-FC, and final promotion lanes remain prerequisite-blocked. There is no
M-V4 attempt 4 under the consumed goal.
