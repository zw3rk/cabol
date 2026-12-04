# AdaBasic native sample parity: bounded no-go

- Date: 2026-08-11
- Controller base: `b4a2a2b513870978cc6240d3611b25ddb19afc73`
- Rejected lane: `family/adabasic-sample-native-parity-20260811` in `/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811`

## Outcome and claim boundary

**DEFERRED.** Two bounded Luna implementation attempts did not produce an acceptable AdaBasic native-sample parity change. The second candidate restored the core semantic files and passed the manager's selected tests, but the independent Sol xhigh review found six acceptance blockers. No candidate code, tests, sample matrix change, or product change was accepted or committed. No coverage claim changed. Flat bytes were produced, but independent Flat validation remained unavailable. Nothing was pushed.

The complete independent review is preserved byte-for-byte in [SOL-XHIGH-REVIEW.md](SOL-XHIGH-REVIEW.md).

## Dispatch record

Both Luna attempts used:

```text
PATH="/etc/profiles/per-user/$USER/bin:$PATH" KICKBACKS_TMUX=1 timeout 2400 \
  /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
  --model gpt-5.6-luna --mode impl --effort high \
  --cwd /Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811 \
  --prompt-file <work-order>
```

Both dispatcher exits were `0`; this was transport success, not acceptance.

Attempt 1 used `.manager-adabasic-native/WORK-ORDER.md`. It modified the semantic residual path to manufacture a source map, did not provide complete controls, and produced Flat that PluC did not validate. The manager rejected it before acceptance.

Attempt 2 used `.manager-adabasic-native/WORK-ORDER-ATTEMPT2.md`. It restored the semantic core files and passed selected tests, but the cleared-context Sol xhigh review returned `FAIL`.

Sol review command:

```text
PATH="/etc/profiles/per-user/$USER/bin:$PATH" KICKBACKS_TMUX=1 timeout 2400 \
  /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
  --model gpt-5.6-sol --mode review --effort xhigh \
  --cwd /Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811 \
  --prompt-file /Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/.manager-adabasic-native/SOL-REVIEW.md
```

The dispatcher exit was `0`; the semantic verdict was `FAIL`.

## Raw evidence manifest

Paths are the original local model-fleet and manager evidence locations. SHA-256 values and byte counts were recomputed before this dossier was committed.

- Luna attempt 1: `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/model-fleet-501/codex-gpt-5.6-luna-20260811-220710/`
- Luna attempt 2: `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/model-fleet-501/codex-gpt-5.6-luna-20260811-222854/`
- Sol xhigh review: `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/model-fleet-501/codex-gpt-5.6-sol-20260811-224742/`

| Run | File | Bytes | SHA-256 |
|---|---|---:|---|
| Luna 1 `.../codex-gpt-5.6-luna-20260811-220710` | `prompt.md` | 5,225 | `52a15c3377487bd1c331c8ddce23ec015fefa9e7e2f16b4860858d40a986c38f` |
| | `response.md` | 1,546 | `1c65d40582610a0413824536894b9812875424ded034b09f9ec3bf0276d23c76` |
| | `meta.env` | 277 | `7b88371e0e77499f7eec549500de43e393f06401aa8a0bf85fd3c99b57f76852` |
| | `stderr.log` | 3,006,248 | `fb006e955419b6232f85e52bd8f152ad2d0e4062d61075213b9303e67d190e54` |
| Luna 2 `.../codex-gpt-5.6-luna-20260811-222854` | `prompt.md` | 4,577 | `b786c9a3ca8f91f48e47e1ccf83cd8c32575d23b69360f28bb054684922cfd0d` |
| | `response.md` | 1,895 | `e959ad71278d6c9ceca0d363751c280122f6507fef55b750c29c41bb8a4513cb` |
| | `meta.env` | 277 | `4be0de64455684a705e59586cc84407204f2ef2426d90a7a9f9519fff1cecf65` |
| | `stderr.log` | 4,482,861 | `2f345f527946f7eb93d7910f3fadb7b0d6a8b900a141066b2f394b8b87e127c0` |
| Sol xhigh `.../codex-gpt-5.6-sol-20260811-224742` | `prompt.md` | 3,125 | `ce7054aea2577867ea9ab0eb9438413fcd01139ea8c368f78cbaa1e2009d7eef` |
| | `response.md` | 5,328 | `e9364a0fd31b61192b9213124d224ec0c5bb92256ceea4b48fa8fb7aea405dc7` |
| | `meta.env` | 278 | `1211f36666566a8c764746b448e8d6293e1266b5f63bef7349cfd8859c449d83` |
| | `stderr.log` | 380,511 | `9febdda44d744b219e67abc85c19b423c5e08047f09edfe85b6d1ab810f29df4` |

Manager evidence is under `/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/.manager-adabasic-native/`. Important manager files were also revalidated:

- `OUTCOME.md`: 3,800 bytes, `09a0a8d200fba4c6f81ceca953ad5a433c785ac4f9d9f5b306608792d50117db`
- `WORK-ORDER.md`: 5,226 bytes, `c9bae5ea2cca9935446301a9379bf4d30ee18bed01c8b99f0de331388d11ebf3`
- `WORK-ORDER-ATTEMPT2.md`: 4,578 bytes, `b57c548d1e05567951c8e1f0df7e279721d9c6638fa3489122cf33d08d4ad34f`
- `SOL-REVIEW.md`: 3,126 bytes, `d4a33f8897ed6b7a12dbbde1ca81abc54a59d5fd563919aaf5bee7ce5fa01de8`
- `manager-native-gate.log`: 1,663 bytes, `47251017fcb6c93fef16a2cc0c08d6e5031a9a0df1248d5c5741dc4c6f26d5ec`
- `manager-examples.log`: 147 bytes, `e91dcc422bbd607cf3f0f91a877a8a4002c83700220f32a88ceeb1350b6ce22e`
- `manager-test-adabasic.log`: 6,108 bytes, `9e42081041fd1b99e7852e9e0c7c9bf0f696b1abceec44c747ce0363dfc4abc8`
- `manager-family-pluc.log`: 12,158 bytes, `452f88de3d3792597662dadd13ce3bf2873f4f40bbfe9ea7449ada45658bab51`

## Manager verification

These independent commands ran against attempt 2:

| Command | Exit | Elapsed/result |
|---|---:|---|
| `timeout 1200 make test-adabasic-native-examples` | 0 | about 4.2 s |
| `timeout 1200 make examples-adabasic` | 0 | about 0.9 s |
| `timeout 1200 make test-adabasic` | 0 | about 10.5 s |
| `timeout 1200 make test-family-portfolio test-family-native-identity test-validity-arity-pluc test-pluc-parse` | 0 | about 4.3 s; 13 portfolio, 4 native identity, 1 validity, 114 PluC parse cases |
| `git diff --check` and ACL scan | 0 | clean |

These green checks did not override the six review failures.

## Exact sample and artifact measurements

CLI identity: `adabasic 0.0.0 (language_id=adabasic)`.

| Source | Bytes | SHA-256 |
|---|---:|---|
| `map_sum.abas` | 653 | `f338bf025fbb7c8d58d00c2f99394d6e602bf5baf9cd3e133b2a1393ffd268d3` |
| `map_for_each.abas` | 604 | `5702d23c3a0751afb29dfaa12df58c4790a084c1513f3106c0cf2ae2404d5b77` |
| `structured_property_gate.abas` | 626 | `9e538e26490d04c1a2a7eb293e8ffa6e924a277e84a71c66591d0c369800dc23` |
| invalid `located_syntax.abas` | 113 | `c6b6891702188ace252d0c86d618ec66609fd1f7a1a5141fda79c6a924557ce9` |

Map-sum candidate: pretty UPLC 1,559 bytes, `fe6736078cf498dbc49626eb2de75d44f529d97ebf11242012d9e1402039041a`; compact UPLC 709 bytes, `3b6d21148baa6016b55b0f4cef70e74263f5d1199f76b893c3e593fad12c4986`; raw Flat 84 bytes, `948b49f820ccea8781b32a4c17e7d6bd457484b2f82309c21cffc05b404d78ff`; double-CBOR hex 176 bytes, `e1458a51a10a45455e1d6072055956b192711a6f6c4f9109e66546a758cdd4e7`; fingerprint `e1e4996c952ef221417ea6f7810695eb`. Its source map was honestly absent.

Structured candidate: pretty UPLC 42 bytes, `23839e2983dcb74c9097ddecf646d01e5659b8746d88949ec30704da3814484d`; compact UPLC 39 bytes, `552660ef1a126b6d30c71c16e68ad6aad735827edb727dfab5423a6dedf1a552`; source map 150 bytes, `ba6876b40a62fa462e27aa8e2685237df9f1292cda9aaeb000d948ef948cc498d`; raw Flat 5 bytes, `0db7099f2f9fbf24d097fad67c6c2ccba3757ac2683a803642e7c75fc92f6d3d`; double-CBOR hex 14 bytes, `9cfa3b496d81441e34ce48cbb5d145eb8dec3335eb9f6b7a6cdf85ab49a2a6dd`; fingerprint `aa78c9d8edddf59ab6cb2da031f9815e`.

Exact runtime observations:

- `map_sum` evaluation: exit 0; stdout `eval: accept (Success(unit))\n`; stderr `CPS optimizations: 1 substitutions\n`.
- `map_for_each` evaluation: exit 2; stdout `eval: reject (Failure("error term"))\n`; stderr `CPS optimizations: 1 substitutions\n`.
- `map_sum` cost: exit 0; stdout `cost: cpu=16100 mem=200 (mode=residual stamp=[RESIDUAL-SC])\n`; stderr `CPS optimizations: 1 substitutions\n`.

PluC `0.2.0` rejected its own minimal UPLC `1.0.0` and `1.1.0` raw-Flat round trips, and the candidate Flat, with `Parse error: Extra data after program`. Therefore this lane did not establish independent Flat validity.

## Six acceptance blockers

1. Legacy CLI behavior regressed when the new evidence flags were absent.
2. Multi-file bundle publication was neither rollback-safe nor collision-safe.
3. Receipts omitted required source, route, version, runtime, fingerprint, and validation bindings.
4. Runtime and diagnostic tests used weak substring or filename-sensitive checks.
5. PluC and CLI identity were spoofable, the Flat encoder was unbounded, and the exact emitted Flat lacked an independent comparison.
6. Signal cleanup did not protect process groups started by threaded test workers.

## Materially different follow-up architecture

A future attempt must not patch the rejected candidate. Start again from the accepted controller state and keep the legacy output path byte-for-byte and side-effect compatible unless a new evidence option is explicitly present. Build the evidence path around the repository's existing rollback-tested installer. Add an exclusive bundle lock, `lstat`-based symlink rejection, rollback after injected late failures, and concurrent producers with distinguishable generations. State the honest guarantee as fail-closed bundle installation, not filesystem-wide atomicity.

Generate one complete machine-readable receipt that binds the exact source path, source bytes and SHA-256, language identity/version, compiler route, runtime input and exact output, every artifact digest/size, fingerprint, and explicit Flat-validation state. Use a pinned real PluC executable and the existing bounded measurement helper. Compare emitted Flat with an independently produced encoding when the pinned tool permits it; otherwise preserve `validation unavailable` as the result. Install process-group signal handlers once in the main thread and maintain a synchronized registry for worker-launched processes. Require exact runtime bytes, numeric costs, exact normalized diagnostics, mutation controls, symlink and failure-injection controls, and mixed-generation concurrency detection.

This is a new architecture and acceptance surface. It is not a repair of either rejected Luna diff.
