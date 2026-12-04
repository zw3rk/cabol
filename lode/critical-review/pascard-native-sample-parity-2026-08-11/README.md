# PasCard native sample parity: deferred public-evidence route

Date: 2026-08-11

Controller base for the implementation attempts: `1814f6ab5f17b61c6b5b563f84a1cd89e0ec08fd`

Evidence dossier base: `50d4a655fe0bb5a41c4ddf2d56e42bf31050ec09`

## Outcome and claim boundary

The PasCard `native-showcase` public-evidence route is **DEFERRED**. It is not Valid, Falsified, or promoted. The two human-authored sample controls are accepted source inventory, but they do not establish a public retained-artifact route, live runtime evidence, cost evidence, or matrix parity.

The rejected candidate code was not committed or copied into this dossier. Both forensic worktrees remain separate. No FC01, FC03, FC05, R0, escaped-descendant, public-evidence, or sample-parity claim changes follow from these attempts. No product counter changes.

The complete independent Sol response is preserved verbatim in [SOL-XHIGH-REVIEW.md](SOL-XHIGH-REVIEW.md). Its source file was 8,030 bytes with SHA-256 `eb9e3e04d2aea8b8672a0feb68c194966a9efc058976a2ebeaa2952e386a731c`; the committed copy is checked against that value below.

## Accepted source-only subset and controller integration

The second attempt produced two independently useful human-authored controls:

- `examples/pascard/wirth_arithmetic_reject.pascard`
- `examples/pascard/invalid/wirth_missing_then.pascard`

The lane committed only these files as `13c6228b34e2fae212830d3f554a3a684bbbfabb`. The controller integrated the same source-only change as `98572b0ba03b7b3dbe19300ccac803665d957dd4` (`test(pascard): add native Wirth sample controls`). Controller commit `50d4a655fe0bb5a41c4ddf2d56e42bf31050ec09` then inventoried those controls in the truthful sample matrix and retained the cell as `test-only`.

Neither commit integrates the rejected `evidence` route, process-runner changes, candidate tests, fake PluC changes, or candidate README text.

## Luna attempt 1

- Model: `gpt-5.6-luna`
- Mode and effort: `impl`, `high`
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-20260811`
- Branch: `family/pascard-sample-native-parity-20260811`
- Started: `2026-08-11T15:40:39Z`
- Finished: `2026-08-11T15:55:02Z`
- Outer exit: `143`, after manager termination
- Acceptance: rejected before review or commit

The manager stopped the attempt when it crossed the exact ACL. It created unauthorized `src/pascard/public_evidence_stubs.c` and an accidental repository-root file through unsafe shell redirection. Its early tests were also weak substring checks. The worktree is forensic only.

Raw directory: `/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-20260811/.manager-pascard/attempt1/`

| Raw file | Bytes | SHA-256 |
|---|---:|---|
| `dispatch.stderr` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `dispatch.stdout` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `finished_at` | 21 | `753c1546cad06b4adc1b1775fcc31fecafcbc66192e274da5bec69397a081a49` |
| `meta.env` | 269 | `50ba3b234bb7406f4a49766d7169a56ca69bff3ea4f7fbd23cd6fb16e2544828` |
| `outer_exit` | 4 | `9d9b18720961e9b4689fd763b85e7b6f36160ccd3a8a1c9ddc5103bb0f66c396` |
| `prompt.md` | 3,640 | `eb41bc9da4c056578af6b1b25519f58c725321f8c097c206a33cc79af63ad93f` |
| `response.md` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `started_at` | 21 | `22c3a10fba799d4ad12ac3058cbe56ee87820767f4dfa7ea14294844a5a3e106` |
| `stderr.log` | 2,545,528 | `77bafeef1f68cf330799fe135ff3d0588b58d9ed71cb9fcb9b330716a9dba01c` |

The exact work order is retained as `prompt.md` in that raw directory. The adapter produced no separate response body; its complete streamed output is `stderr.log`.

## Luna attempt 2

- Model: `gpt-5.6-luna`
- Mode and effort: `impl`, `high`
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811`
- Branch: `family/pascard-sample-native-parity-r2-20260811`
- Started: `2026-08-11T15:56:53Z`
- Finished: `2026-08-11T16:36:53Z`
- Outer exit: `124`, at the exact 2,400-second dispatcher limit
- Acceptance: rejected after manager tests and independent Sol review

Attempt 2 stayed within the frozen FE ACL and produced a candidate implementation. Dispatcher success was not assumed. The manager tested the diff, inspected it, and sent it to a fresh `gpt-5.6-sol` xhigh reviewer. The review found ten blockers. All candidate route, process, test, fake-PluC, and README changes remain uncommitted in the forensic worktree.

Raw directory: `/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/.manager-pascard/attempt2/`

| Raw file | Bytes | SHA-256 |
|---|---:|---|
| `dispatch.stderr` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `dispatch.stdout` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `finished_at` | 21 | `b3a25375927cead3efa6927b80b8089c7fe6b68ba00cfb46b333d7678c5698f9` |
| `meta.env` | 275 | `09b2ac1f80b3bec334bc7ca61e65eda54aae3b249a84fc1b6b360d2f886d3925` |
| `outer_exit` | 4 | `ca2ebdf97d7469496b1f4b78958f9dc8447efdcb623953fee7b6996b762f6fff` |
| `prompt.md` | 4,993 | `b2aa4b7541081ba0fd6cdc474ab256d3e70ec0ce79888349f9e1342dd92a3fe6` |
| `response.md` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `started_at` | 21 | `537b6008b867fd4da40059ef9264fd5fc6ef2e043902e7f63e342d2a8691b464` |
| `stderr.log` | 15,361,455 | `46a711bbe739181a5a0efd548e196941b81cf5f472cb7a7ffa2ea6055d937976` |

The exact final-attempt work order is retained as `prompt.md` in that raw directory. The adapter produced no separate response body; its complete streamed output is `stderr.log`.

## Manager verification

The manager ran these bounded commands against attempt 2 before accepting only the source files:

| Command | Exit | Result | Raw log bytes | Raw log SHA-256 |
|---|---:|---|---:|---|
| `timeout 600 make test-pascard` | 0 | all prior suites plus candidate evidence suite, 7/7 | 15,259 | `960b860166a026a1fc53e2982abb92ebbe751d84e5265b0506954aaba00b5c8f` |
| `timeout 600 make examples-pascard` | 0 | recursive example compilation passed | 11,884 | `b52cf01b41e60a572143c6172b1a19b6dd8ccf97d8f8ba26bd4639de530a4754` |
| `timeout 1200 make test-family-native-identity` | 0 | 4/4 | 4,394 | `f0d32f0de4701976b42f485d74ca3be7431f7d945d8296f886212083c27aa0ee` |
| `timeout 1200 make test-family-portfolio` | 0 | 13/13 | 112 | `e79663a4b61cfe4bd00071c6281f81a62d492ef3273bd07da1a2198734fc63b9` |

The logs are under `/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/.manager-pascard/` as `manager-test-pascard.log`, `manager-examples-pascard.log`, `manager-family-native.log`, and `manager-family-portfolio.log`. `git diff --check`, the exact-ACL scan, and the prohibited-attribution scan also passed.

These green tests did not override the source review. They show that the candidate compiled and its tests passed; they do not establish the missing provenance, publication, cleanup, and negative-test properties.

## Independent Sol xhigh review

- Model: `gpt-5.6-sol`
- Mode and effort: `review`, `xhigh`
- Started: `2026-08-11T16:39:59Z`
- Finished: `2026-08-11T16:51:01Z`
- Dispatcher and metadata exit: `0`
- Review verdict: `FAIL`

Raw directory: `/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/.manager-pascard/sol-review/`

| Raw file | Bytes | SHA-256 |
|---|---:|---|
| `dispatch.stderr` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `dispatch.stdout` | 355 | `52dde825dc97f0e34799fe516e556ffef525e9a4eb3bc3f91b764cd9564f1623` |
| `finished_at` | 21 | `5dbe448e5ceee62c42cb0bc184b5707d29fbbd8df62ad7ab179fa995aed216fb` |
| `meta.env` | 286 | `9905d9280499307bd95e6572d870fab0f2f4c82554c4f3bdc03c99345753edf1` |
| `outer_exit` | 2 | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |
| `prompt.md` | 2,829 | `7dc837b7183ee46653877766df3c3518ea35df2333d0e64e24ae77cc4da16aca` |
| `response.md` | 8,030 | `eb9e3e04d2aea8b8672a0feb68c194966a9efc058976a2ebeaa2952e386a731c` |
| `started_at` | 21 | `31a27271bb8f96eacede3cbdb4aba19aa635b08557c10b27abed7e196d7522bc` |
| `stderr.log` | 534,034 | `11c62e36accd78469f0601c8599ab1fcb4f788a673ba98209d16835552422faa` |

### Blocking findings

1. Public artifact provenance is inverted: the candidate creates the artifact instead of consuming an existing public `compile --source-map` output.
2. Private source provenance is fail-open because a `write_bytes` result is ignored.
3. Exclusive and no-partial publication is unsound; rollback can miss a linked final output and suppress cleanup failure.
4. Compact and map coherence is incomplete; compact output is not retained and exact retained bytes are not all checked.
5. Process containment is not fully bounded or reported; the setup handshake precedes the deadline and group disappearance is not verified.
6. The shared legacy runner regresses by inheriting stdin instead of using `/dev/null`.
7. Output-cap reporting labels a stderr overflow as a stdout cap.
8. The invalid-source diagnostic oracle is circular. The independent public diagnostic is `PC-PARSE`, contains `PASC-E2001`, line 9, column 0.
9. Required negative and legacy-regression gates are absent, including `Unsupported`, non-Unit success, stderr flood, setup and cleanup failures, independent artifact mutations, exact legacy CLI behavior, exact double-CBOR bytes, and real PluC replay.
10. The report overstates determinism because it does not evaluate the second local artifact or compare all Flat and double-CBOR sidecars.

The review also identified sound building blocks: the strict Unit/Failure classifier, process-status dominance for measured cost, and raw-to-validated-to-double-CBOR ordering. These pieces are insufficient for acceptance without the missing gates.

## Matrix native-binding mismatch

The approved PasCard native route evaluates the validator’s typed `Unit` entry and therefore has no ScriptContext/Data fixture. The Phase-0 checker currently requires every positive and negative probe to contain `{runtime_input}` and requires its path under `examples/family/vectors/`. That directory did not exist during the lane.

The current matrix honestly records PasCard native runtime input as `not-executed` because its public route is compile-only. Therefore this FE route cannot promote the final cell under the current checker contract. The controller must decide how the matrix represents typed Unit/no-fixture native inputs. The FE lane must not fabricate a ScriptContext vector or silently weaken the checker.

## Durable next boundary

Keep `pascard/native-showcase` at `test-only`. A future implementation requires a new bounded work order that starts from the public artifact as immutable input, fixes the ten review findings, and follows the controller’s explicit decision for typed Unit/no-fixture matrix binding. The rejected worktrees are evidence, not an implementation base.

No push occurred.
