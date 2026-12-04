# C32 census R5 clean-room attempt

Date: 2026-08-14

Status: **REJECTED AT THE FROZEN ACL; DEFERRED BEFORE ACCEPTANCE**

R5 did not produce an integrable census. The bounded Luna implementation
attempt edited two real document directories which the frozen work order had
accidentally omitted. The manager stopped the worker as soon as the mismatch
became material. No product test result, worker exit, or partial source can
override this authorization failure.

## Repository boundary

- Controller base required by the lane:
  `7a7c6756f1eea79258a78522787be9d58e5c6fe2`
- Isolated worktree:
  `/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r5-20260814`
- Branch: `language/c32-census-cleanroom-r5-20260814`
- Lane tip after termination:
  `7a7c6756f1eea79258a78522787be9d58e5c6fe2`
- Product commits: none
- Controller integration: none
- Push/deployment: none

At dispatch the lane was a clean tracked checkout of the required base. The
current controller later advanced independently; the merge base remains the
recorded R5 base.

## Independently rechecked live facts

Before dispatch, the manager recomputed the census from tracked bytes:

- PasCard 49, AdaBasic 22, Karda 19, CardaLog 17;
- 107 frontend sources;
- eight CABOL reference sources and 115 total census rows;
- ten live `comparison/**/*.ak` references;
- eight exact symmetric equal-byte groups, each with two members;
- the required base is an ancestor of the controller state at dispatch.

The four legacy parity files retained their recorded byte locks. No frontend,
optimizer, CABOL, Aiken, receipt, driver, or family-site file was edited.

## Frozen work order defect

The work order called its ACL exact, but named these nonexistent paths:

- `examples/family/contracts/FC04-one-shot-nft/{SPEC,STATUS}.md`
- `examples/family/contracts/FC06-htlc/{SPEC,STATUS}.md`

The tracked paths are:

- `examples/family/contracts/FC04-nft-mint-one-shot/{SPEC,STATUS}.md`
- `examples/family/contracts/FC06-htlc-hashlock/{SPEC,STATUS}.md`

The worker's document generator edited all four tracked files in the latter
two directories. They were therefore outside the literal frozen ACL. The
manager did not amend a live work order, reinterpret the ACL after the fact,
or accept the changes on implied intent. A corrected future order must name
the exact tracked paths before dispatch.

## Dispatch record

Both commands used the required model-fleet Codex adapter, model
`gpt-5.6-luna`, mode `impl`, effort `high`, the isolated R5 cwd, and an outer
1,800-second timeout. The work order began with:

> You are the sole implementation worker. Do not dispatch, poll, or wait for
> another worker; implement the attached work order in this cwd.

Attempt 1 was dispatched at `2026-08-14T09:47Z`. It exited 2 before reaching a
model because the installed Codex CLI rejected the adapter's placement of
`--full-auto`. It made no edit and emitted no response.

Attempt 2 was the one evidence-directed compatibility repair. An untracked
308-byte shim translated only `--full-auto` to the installed CLI's equivalent
`--dangerously-bypass-approvals-and-sandbox`; the adapter, model, mode, effort,
cwd, and prompt remained unchanged. It was dispatched at
`2026-08-14T09:48Z`. The manager terminated the exact dispatcher process tree
at approximately `2026-08-14T10:03Z`, below the outer cap, after the ACL escape
was observed. It therefore has no normal adapter exit or final response.

The manager verified that PIDs 58125, 58126, 58132, 58133, 58275, and 59376
were gone. A subsequent process scan found no R5 Luna/adapter process.

## Partial candidate at termination

The rejected worktree contained:

- 21 modified tracked paths: `Makefile`, the four family overview documents,
  and all sixteen contract `SPEC.md`/`STATUS.md` documents;
- four untracked product paths: the checker, self-test, compact manifest, and
  generated primary report;
- no product commit;
- untracked manager work-order/S0 evidence and a Python cache.

Tracked diff stat was 136 inserted lines across 21 files. The untracked files
measured:

| Path | Lines | Bytes |
|---|---:|---:|
| `scripts/test/family/check_family_contract_coverage.py` | 685 | 44,388 |
| `scripts/test/family/test_family_contract_coverage.py` | 128 | 7,504 |
| `test/family/family_contract_coverage.json` | 2,762 | 55,787 |
| `lode/language-family/FAMILY-CONTRACT-COVERAGE.md` | 26 | 770 |

The combined checker/self-test line count and manifest size were below their
caps. Those measurements do not make the candidate acceptable. The worker had
not completed its implementation, tests, commits, or final report when it was
stopped. The manager ran no product gates after the categorical ACL failure.
No Sol final review was requested.

## Preserved evidence

Raw output and candidate state are preserved as compressed, byte-addressed
evidence. The raw response files are empty because attempt 1 failed before a
model and attempt 2 was manager-terminated before a final response.

| Artifact | Compressed bytes | SHA-256 |
|---|---:|---|
| `evidence/WORK-ORDER-C32-CENSUS-R5-20260814.md.gz` | 6,359 | `8e227c07b12455c008fe12fbfc2ed426c32215c6891cb1ee38cb8368c3ef5592` |
| `evidence/codex-compat-shim.gz` | 229 | `f892df7bb0dca9a6e015e7cbb23b032928a54873864f8761ed95889d87a36e1c` |
| `evidence/r5-s0-untracked.tar.gz` | 4,476 | `65e8b0ed90dd31df2464d416884116e46e1422eb701c1103ea3aa84b130ff404` |
| `evidence/attempt1/prompt.md.gz` | 6,332 | `2779e09aa97949d6fdac364071fdf0eb9004c306b64a254bb78387b1d86f34b1` |
| `evidence/attempt1/response.md.gz` | 32 | `15fdfe6838b84adad82e70991ab97e6a342347e998dc620ca04db7f4c0640bf5` |
| `evidence/attempt1/stderr.log.gz` | 192 | `9478e027aa2301d3b1e4c426b521a4a82f23949e056c9694af9e2ff2014bdbe6` |
| `evidence/attempt1/meta.env.gz` | 201 | `91b3958f193f1c111ab607f11e3727f91e2439049ca897efb5b900376a33a991` |
| `evidence/attempt2/prompt.md.gz` | 6,332 | `1de131d95afeb634bafb41964f2b7aa3910d4dcb29603bd7e0be5d62f535c6a1` |
| `evidence/attempt2/response.md.gz` | 32 | `e6c528588b886dfc3a50d9a1872778d26a19c56e80564532625406164cbeca96` |
| `evidence/attempt2/stderr.log.gz` | 598,080 | `c17c4063c04b1e5cd07cf829c1b3bf15c07fc5798f4204221b79796d9bdd2357` |
| `evidence/attempt2/meta.env.gz` | 196 | `9b2f28902664ae64adef7e966518994ebc75bb78046a4da15825b2209f2527b6` |
| `evidence/candidate/rejected-candidate.diff.gz` | 28,738 | `f0f923215d0c84af7d51c852602997ac7ac35dbb9a0e39c6cba0c3dde1599b1f` |
| `evidence/candidate/rejected-candidate-files.tar.gz` | 42,219 | `17e7cba1fbf4ed0feaa44e3148da423ccf7aa0f867bcd7e3a1aabe462bc323f6` |

The decompressed attempt-2 stderr is 2,574,095 bytes with SHA-256
`f3d88bba957ce04e44f2479c55978b8d9b663d0a5127e672cea43becc84c2d74`.
The decompressed complete candidate patch is 134,119 bytes with SHA-256
`3ff1cad4b14fafe96d055ba2f1bda194082d192e17b458f5b0a921c12f0cf251`.

## Claim boundary and next step

R5 accepts no census and promotes no cell. The accepted C32 census remains
absent. All 32 cells retain their prior classification; Karda's public table
parser blocker is unchanged; optimizer work remains not started.

A fresh R6 must start from the current controller HEAD with a new worktree and
a corrected exact ACL. R5 source is forensic-only and must not be copied,
cherry-picked, or finished. The accepted R4 architecture and its separately
reviewed feasibility facts remain the design authority.
