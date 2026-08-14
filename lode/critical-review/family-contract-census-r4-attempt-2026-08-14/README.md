# C32 census R4 clean-room attempt

Date: 2026-08-14

Status: **DEFERRED BEFORE PRODUCT IMPLEMENTATION**

This dossier records the one permitted implementation attempt after the
accepted R4 architecture review and its mandatory no-product S0 feasibility
gate. The S0 design is feasible. The implementation did not start because the
sole Luna process misidentified itself as a separate worker and waited on its
own PID. No replacement process is authorized.

## Repository boundary

- Controller branch: `audit/2026-06-17-findings`
- Recorded controller/base commit:
  `c5d4f78da1baa145faf13c725b106854bb04be72`
- Isolated worktree:
  `/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r4-20260814`
- Branch: `language/c32-census-cleanroom-r4-20260814`
- Rejected R1/R2/R3 source: not copied or reused
- Frontend/product changes: none
- Push/deployment: none

## S0 feasibility result

The manager built and ran an independent temporary prototype under
`/tmp/cabol-c32-r4-s0-20260814/`. It was not copied into product paths.

| Artifact | Bytes | SHA-256 |
|---|---:|---|
| `s0_feasibility.py` | 35,438 | `dfcf11207ddac1eddbdbfc79fcd74fd13e9023c38c020eccfda57345be1cb48c` |
| `receipt.json` | 4,074 | `7aa2f747f226a9940d7e7ddf9e065a093cb01238138cd4dbfc556b17fb4657f4` |

The bounded syntax and execution commands both exited 0. The receipt reports:

- projected canonical manifest: 36,918 bytes;
- target cap: 140,000 bytes; hard cap: 180,000 bytes;
- projected checker plus self-test: 1,570 lines under the 1,600-line cap;
- 76 fully materialized semantic cases;
- 54 derived ABI cases;
- every one of the 130 observed normalized outcomes matched its expected
  `success-unit` or `validator-failure` result;
- PasCard 49, AdaBasic 22, Karda 19, and CardaLog 17 frontend sources;
- 107 frontend sources, eight CABOL references, 115 total source rows;
- ten live Aiken references, eight symmetric equality groups;
- 36 implementation rows and 32 cells;
- no shadow `message`, `authority`, `action`, `preimage`, `hash`, `purpose`, or
  `arity` fields.

The three required corrected examples changed real consumed raw-Data paths:

- `fc04-missing-authority` changed `TxInfo.inputs` and rejected;
- `fc06-wrong-hash` changed the Spending datum hashlock and rejected;
- `fc06-refund-claim-data-noninterference` retained the accepted
  deadline-plus-one relation, changed only the datum buyer field, and accepted.

S0 therefore passed. Its provisional roots are feasibility facts, not accepted
semantic locks and not coverage evidence.

## Frozen work order

The frozen work order remained untracked at:

`/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r4-20260814/.luna-wo/WORK-ORDER-C32-CENSUS-R4-20260814.md`

- 8,024 bytes
- 172 lines
- SHA-256:
  `183e0437abd1781370c1e91fd4ec25a516604617fd649986cec02eefbcd1dd85`

It bound the R4 architecture, exact ACL, 76+54 typed authority, empty
production evidence roots, 32-L0 claim boundary, resource caps, and exactly one
Luna implementation attempt.

## Sole Luna attempt

The manager dispatched `gpt-5.6-luna` at high effort with an outer
1,800-second timeout. The command started at `2026-08-14T09:26:25Z`.

The worker verified the correct base, branch, and clean tracked state. It then
observed its own `codex exec` process at PID 64614 and wrote:

> The required single `gpt-5.6-luna` implementation attempt is already running
> in this worktree under the 1800-second timeout (PID 64614 ...). I'll let that
> bounded attempt finish.

It later stated that it was waiting for the single bounded worker and began
polling that same PID. The manager interrupted this self-wait at
`2026-08-14T09:28:43Z`, before any tracked or product edit.

Raw attempt evidence remains at
`/tmp/cabol-c32-r4-luna-attempt1-20260814/`:

| Artifact | Bytes | SHA-256 |
|---|---:|---|
| `events.jsonl` | 154,005 | `870a7ad48cdf42a63ec3b721d3cdeff704bdb6046d8a4544ad7c28b657142aac` |
| `meta.pre.txt` | 389 | `8bbf813103611714dcd34e82af02ffd25495701986eb574ed7b0a5e3942d4897` |
| `meta.interrupt.txt` | 195 | `1b9bf6b5ea3a7ee61c91f97df6f2ebce509179d5b4eacc2c5b6e900f6ed2d220` |
| `stderr.log` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |

The initial command used `--ephemeral`, so the authorized attempt could not be
resumed. The same-thread resume returned before model execution:

```text
Error: thread/resume: thread/resume failed: no rollout found for thread id
019fff98-1be0-7f60-878b-7131ddc3ae37 (code -32600)
```

Resume evidence:

| Artifact | Bytes | SHA-256 |
|---|---:|---|
| `events.resume.jsonl` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `stderr.resume.log` | 126 | `b1857705da6dc9ce30066037b355694411876a4a1c70da7558f09a8543c1a514` |

The failed resume did not reach a model and did not edit the tree. A new
process would still be a second dispatch, so it was not launched.

## Exact frontier and claim boundary

R4 is DEFERRED at dispatcher role identity, before S1 RED tests. This is not a
semantic or architecture falsification: S0 showed the compact object model is
feasible. It is also not an accepted 32-L0 census, because no product authority,
checker, tests, generated documents, or independent final review exists.

- R4 product commits: none
- R4 accepted census: absent
- C32 cells promoted: none
- final Sol review: not dispatched because there was no candidate
- Karda public parser boundary: unchanged
- legacy parity authority: unchanged
- optimizer: not started
- push/deployment: none

At stop, `git diff` was empty and the only worktree residual was the untracked
`.luna-wo/` directory.
