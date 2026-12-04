# Karda serializer prerequisite cleanup: preserved rejection

Date: 2026-08-14

This dossier preserves the exact middle-manager rejection of the Karda
serializer prerequisite candidate. No Karda implementation was accepted or
committed.

## Repository boundary

- Controller repository: `/Users/angerman/Projects/zw3rk/cabol`
- Controller branch: `audit/2026-06-17-findings`
- Controller HEAD when preserved:
  `200f27b60f2d4a0fc897a50477cebdccdd10a560`
- Karda worktree: `/Users/angerman/Projects/zw3rk/cabol-karda`
- Karda branch: `family/karda-dev`
- Karda base and final tip:
  `6c34d334298109ba795a053aaafd3842770f02dd`
- Karda tracked candidate remained dirty in exactly four allowed paths. No
  candidate commit and no push were made.

## Model and dispatcher facts

The lane used the repository `glm-lane` protocol. The implementation worker
was GLM through the headless ZCode adapter:

`/Users/angerman/Projects/zw3rk/cabol-karda/.grok/skills/glm-lane/scripts/glm-dispatch.sh`

The adapter invoked ZCode in `yolo` mode. Its metadata did not record a more
specific service model identifier, so this dossier does not invent one. The
work order was:

`/Users/angerman/Projects/zw3rk/cabol-karda/.glm-wo/WO-KARDA-SERIALIZER-PREREQ-CLEANUP-2026-08-14.md`

That file is 4,764 bytes with SHA-256
`f0d8dd3e8b72e092dd8752850e6a94d8c4715b1f8c8c497bc54300a81f53fae5`.

The first asynchronous adapter launch ended before it emitted model output and
made no additional change. The same work order was then run synchronously as
the single actual GLM repair attempt. `zcode-cli` ran until the outer 1,800
second timeout. It left an in-scope candidate but emitted no captured response.
The manager did not infer acceptance from the partial candidate.

## Verification outcome

Before the repair dispatch, the focused serializer command and full Karda gate
both failed on an unmatched `begin`/`end` syntax error in
`test/karda/test_k1_serializer.ml`; `examples-karda` passed.

After the bounded GLM attempt:

- ACCEPTED check: `timeout 600 nix develop -c dune exec
  test/karda/test_k1_serializer.exe` exited 0; all 11 focused tests passed.
- REJECTED gate: `timeout 600 nix develop -c make test-karda` exited 2;
  241 of 242 tests passed. The existing `K1 syntax duplicate binding location`
  test failed because the candidate accepted duplicate immutable bindings.
- ACCEPTED check: `timeout 600 nix develop -c make examples-karda` exited 0.
- ACCEPTED static check: `git diff --check` exited 0.
- ACCEPTED hygiene checks: only the four allowed tracked paths changed; no
  attribution trailers or surviving Karda serializer/fake-pluc processes were
  found.
- REJECTED overall result: no commit. The candidate contradicted the shipped
  parser rule that a duplicate immutable binding must be rejected at its
  second declaration.

The manager also identified a non-leading risk: the candidate used
`Unix.create_process` and `kill (-pid)` without establishing that the child pid
was a private process-group id. Its cooperative descendant test did not prove
cleanup of an uncooperative descendant. No stronger cleanup claim was accepted.

## Preserved files

The following files are byte-identical copies of the Karda evidence:

| File | Bytes | SHA-256 |
|---|---:|---|
| `MANAGER-DECISION.md` | 3,185 | `26af91844ec496163fa9ee2247793d06745df2eb469debf06c4cdb626a59c238` |
| `karda-serializer-prereq-cleanup-sync-review.md` | 2,251 | `7b5290bd9e975c44c75c3805cc7647cb50e8ff479e2efcdca3ae30eb6db15307` |

## Raw evidence retained outside this dossier

Raw command output and dispatcher records were not copied. Their exact current
locations, byte counts, and SHA-256 digests are listed here for provenance.

| Existing path | Bytes | SHA-256 |
|---|---:|---|
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-20260814/karda-serializer-prereq-cleanup.log` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-20260814/karda-serializer-prereq-cleanup.meta.env` | 493 | `ac7f6caed772d382a5f06733706c9219bb2a39713d5eb6391ddc0cf9e4be985e` |
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-20260814/karda-serializer-prereq-cleanup.pid` | 6 | `f43dcca967e21f2acb8d35700700abee90b0ba24000e960cff76fd56ab698c06` |
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-sync-20260814/karda-serializer-prereq-cleanup-sync.log` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-sync-20260814/karda-serializer-prereq-cleanup-sync.meta.env` | 513 | `834324b00535957d4061f1e2a9a3809597c35ec753e16d4636f4338fa8813258` |
| `/tmp/karda-serializer-manager-tests.QAGWEw/focused.log` | 1,058 | `fa2cb524c3f502d3b03e1d32461c037bab93498e5eacc532f2a891a81e4974b5` |
| `/tmp/karda-serializer-manager-tests.QAGWEw/test-karda.log` | 13,857 | `a6521c4e7124351b578264297f53f53c8f01a77caba500ec240d6d0437bbc4e0` |
| `/tmp/karda-serializer-manager-tests.QAGWEw/examples-karda.log` | 4,111 | `ff2f2837455181da16ea84cebcde7e36db7e93e30a663865ff09893cbff863b8` |
| `/tmp/karda-serializer-manager-tests.QAGWEw/summary.txt` | 90 | `8cb9147c593efd573f080df026e78003779ca385f497e0779ec3304960bb33fd` |
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-sync-20260814/manager-verification/focused.log` | 765 | `b48c28f09c3e586659eb7c6b48077287822cf7d1463ccfa4854e0af6206295d8` |
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-sync-20260814/manager-verification/focused.exit` | 7 | `418a5c17f33c70e99b0cc0a07fce69191489cfedc94164bfa903785777c5bd4b` |
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-sync-20260814/manager-verification/test-karda.log` | 14,788 | `5b1de8678e650a0e4dbb9d5c8696621e1c7e98a8d90267738bd53b3dbad6b53d` |
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-sync-20260814/manager-verification/test-karda.exit` | 7 | `5dd689a3eb3a56c97ce8bc45648b5805c1946fa684e1c6396bc7e9e1e790f5a3` |
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-sync-20260814/manager-verification/examples-karda.log` | 4,111 | `ff2f2837455181da16ea84cebcde7e36db7e93e30a663865ff09893cbff863b8` |
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-sync-20260814/manager-verification/examples-karda.exit` | 7 | `418a5c17f33c70e99b0cc0a07fce69191489cfedc94164bfa903785777c5bd4b` |
| `/Users/angerman/Projects/zw3rk/cabol-karda/.glm-logs/karda-serializer-prereq-cleanup-sync-20260814/manager-verification/static-and-process.log` | 1,782 | `32f8405e201c1cc467768bfeb9817c34c4f2fea11a291ab884dba9cf9ce77962` |

The `/tmp` paths are transient by nature. Their hashes and sizes preserve the
identity of the files that existed when this dossier was written.
