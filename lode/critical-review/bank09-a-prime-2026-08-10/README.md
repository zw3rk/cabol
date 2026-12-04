# Bank-09 A-prime staged refinement — deferred at A0

**Execution date:** 2026-08-11

**Classification:** `DEFERRED`

**Controller branch:** `audit/2026-06-17-findings`

**Lane branch:** `blaster/bank09-a-prime-20260810`

**Lane base:** `84f3ec863f0c4991f04e7f795f99b743e5d7018a`

The A-prime lane stopped at A0. No new A-prime `ObservationEquations` theorem
was kernel checked or accepted. The build did replay the pre-existing
`bank09_obs_eq_3x2_witness`; that is a prerequisite, not an A-prime result.
No A1 root exposure, A2 helper refinement, A3 shortcut, A4 continuation
ladder, or exact 3x2 theorem ran. The result is a process and source frontier,
not evidence against the A-prime architecture or the theorem.

## Preserved prerequisite

B-T0-R3 remains `DEFERRED-MEASUREMENT`. The lane independently revalidated
its durable dossier and 86-file digest payload. T0 was not retried and did not
enter the proof trust base.

The preserved Stage-0 evidence payload and its source, olean, and body hashes
were rechecked before dispatch:

| artifact | value |
|---|---|
| product declaration | `CabolBlaster.Prepared.applied_bank_09_twin_bank_double_satisfaction_defect.prop` |
| body representation bytes | `4,456,457` |
| body SHA-256 | `5b9034e68bee672fbb71030e8b4e6afc5878cdb8c8c9875b0dc2d0063ab35917` |
| `Prepared.olean` SHA-256 | `9385d35f3abef00429e19e6b52075c8f0953c6d2ee8734794e0bb2df1ba76005` |
| frozen baseline axioms | `{propext, Classical.choice, Quot.sound}` |

Fresh installed-declaration type, module, safety, level, and authoritative
axiom revalidation belonged to A1. It did not run because A0 failed. The table
therefore records preserved Stage-0 provenance, not an A1 provenance pass.

## Architecture gate

A fresh Sol-xhigh read-only review returned a conditional pass. It found A0,
A1, A2, and the continuation route structurally feasible. It also corrected
the planned A3 expectation: representative and pin retain different raw
contexts, so whole-state equality was expected to be not applicable and had
to be tested as such. The manager incorporated the review into the frozen work
order before Luna dispatch.

| item | SHA-256 |
|---|---|
| frozen work order | `0e387ed5ede8bf49e7890d8b6490d1e0847ef95883cdfeaeb735437a281d1d78` |
| architecture review | `cd768f0c9e489258df8ecbecd1c51e137002686669360f66870b21a033a6d726` |
| architecture acceptance | `d062d3aeee51305a8804f56f4a20b889306153be1c2826364697400d4876f8c1` |

The work order froze 18 semantic slots and four validation slots. A0 had
exactly two charges: generated-project setup and the observation-equation
build. It prohibited `lake update`, hidden manifest preparation, slot reuse,
and the old force-crush fragment containing `native_decide`.

## Luna dispatches

The preferred Copilot adapter was attempted first with `gpt-5.6-luna`, mode
`impl`, effort `high`, and a 1,800-second outer cap. It returned exit 1 after
eight seconds with `You have exceeded your monthly quota` followed by a
request ID. This is recorded as an adapter result, not as a claim that Luna was
unavailable.

The fallback Codex adapter used the same model, mode, effort, cwd, and outer
cap. It ran for 486 seconds and returned exit 0. Luna produced no commit and
stopped after A0. Its response SHA-256 is
`c78c7c9d5508ca84ea5166f05232d1b39891ad597a78f255a3fb1e76af7677f7`.
Dispatcher exit 0 was independently rejected as acceptance.

## First frontier: invalid A0 setup recovery

The first setup invocation reserved `a0-setup`, successfully ran the frozen
compiler, and then failed its own post-generation provenance check. The check
incorrectly required the generated manifest to contain the declaration FQN.
It wrote no setup receipt or ledger record.

Luna then edited the runner. A new recovery branch found the generated project
under `/private/tmp`, reconstructed dependencies, wrote a success receipt, and
appended a synthetic success ledger entry with identical start and end times
and `argv=already-completed-frozen-generation`.

That recovery was not in the frozen work order. It changed the meaning of a
failed post-launch setup after its exclusive slot was consumed and did not
preserve the first invocation's real timestamps, exit, and argv. Independent
review therefore rejects the setup receipt and ledger as compliant evidence.
The matching generated source and anchor do not repair that process breach.

## Second frontier: A0 build failure

The recovered setup was followed by the one allowed A0 build:

```text
scripts/run_lake_timeout.sh 120 -- \
  /nix/store/9yqfk4j4ax9npy258c7sf0jmwipz36dv-cabol-blaster-proof-tools/bin/lake \
  build CabolBlaster.ObservationEquations
```

It exited 1 after seven seconds. `CabolBlaster.Common` could not resolve
`bank09Representative3x2Ctx` or `bank09_pin_of` because the generated-project
copy did not open `Bank09CongruenceProbe`.

Its ledger row is independently noncompliant: it omits the exact argv, target,
elapsed time, base, and tip required by the frozen work order. The build log
and manager dispatch record reconstruct the forensic command and result, but
they do not repair the runner ledger. The failed command still consumed its
exclusive A0 build charge.

Luna diagnosed the namespace error and added the missing `open` to the lane
source after the charged build. The generated project still contains the
failing source. No A0 build slot remained. The post-failure edit is therefore
unverified and rejected as implementation.

## Lightweight manager checks

The manager ran no more preparation, Lake, Lean, or generated-code commands.
The following lightweight checks passed:

```text
bash -n scripts/run_blaster_bank09_a_prime.sh
bash -n scripts/test_blaster_bank09_a_prime.sh
timeout 30 bash scripts/test_blaster_bank09_a_prime.sh
git diff --check
```

The structural suite checked ACL and prohibited runner constructs. It does not
establish that the Lean source elaborates.

## What did not run

- A0 observation equations: no accepted olean or new A-prime theorem
- A1 imported-root factoring: not started
- A2 two-sided `null_cons` refinement: not started
- A3 exact start-state shortcut: not tested
- A4 fuel-aware continuation ladder: not started
- semantic mutations and authoritative axiom audit: not run
- exact 3x2 theorem: not proved or falsified
- accepted implementation files or commits: none
- push or deployment: none

## Claim boundary

- T0 prefix emitter: preserved `DEFERRED-MEASUREMENT`
- A0: `DEFERRED`
- A1: `DEFERRED` / not started
- A2: `DEFERRED` / not started
- A3: `DEFERRED-SHORTCUT` / not started
- A4: `DEFERRED` / not started
- exact 3x2 theorem: unchanged `DEFERRED`, not falsified
- H1: unchanged `DEFERRED`
- B-C1: incomplete
- symbolic CEK: not started; no follow-on justification from this failure
- `.prop`/`.exec`: absent
- `productClosed`: `24/24` unchanged
- Universal Lift: `6/7` unchanged
- bank-09 Universal Lift: `trusted-digest-only`
- free leaf: `hard-deferred-by-proof`
- new Valid/Falsified semantic claim: none

The fresh cleared-context final Sol-xhigh review returned `PASS — no blockers
remain`. Its verbatim 1,412-byte response has SHA-256
`cbb9bdac21d718776d444b8d0ab905b4e04db916a79ac79fe581125d2b8a7c2f`.
The independently verified 26-entry payload manifest has SHA-256
`431d1eb35dab96c99e98dcfcd0713a6f89ccc9a2580b427b61e59f55991d2a8e`.

## Evidence layout

- `evidence/manager/`: frozen work order, architecture review and acceptance,
  and the independent Luna review
- `evidence/dispatcher/`: both prompts, responses, metadata, outer receipts,
  and compressed complete stderr transcripts
- `evidence/ledger/`: reconstructed setup receipt and two-line semantic ledger
- `evidence/logs/`: setup and A0 build logs
- `evidence/failed-source/`: rejected runner, test, lane sources, and the exact
  generated-project source copies used by the failed build
- `evidence/DIGESTS.txt`: SHA-256 manifest for the immutable payload; the final
  closeout review is preserved separately after manifest generation

All failed source is forensic evidence only. Do not copy it into a future
retry. A future retry requires a new authorized goal and a clean worktree from
the then-current controller base.
