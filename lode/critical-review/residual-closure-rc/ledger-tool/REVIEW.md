verdict: ACCEPT

# Residual-closure ledger tool review

reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13)

## Scope

Read the complete `git diff 8a40d44ae..HEAD` on `family/rc-ledger`:
`f225fcaba`, `6e58b884b`; only `apply-dispositions.py` and its new unit tests.
Acceptance covers the supplied `apply-command.txt` without `--dry-run`, using
the reviewed ledger and six disposition files. The merged R4BS file must match
the supplied file. No real-ledger apply was performed.

## Findings with severity

None blocking for this command and these inputs.

- **Informational:** `--only-recorded-gap` filters current row eligibility;
  it does not freeze state. A separate probe confirmed that an `accepted`
  disposition can promote a gap and change parse fields (lines 158–161,
  263–275). Here, all 33 applicable entries specify `recorded-gap`.
- **Informational:** every row is JSON re-serialized (lines 107, 280–281).
  A probe confirmed normalization of a skipped, noncanonical accepted row.
  This actual ledger round-trips byte-identically, including key order,
  escaping, separators and final LF. All accepted rows remain byte-identical.
- **Format:** all lane note text and provenance survive verbatim, in command
  order, with clear `[LANE]` and ` || ` boundaries; no boundary collisions
  occur in these inputs. `[prior]` clearly identifies the five retained notes.
  The other 19 previous notes are replaced as requested. The format preserves
  separate lane assertions; it does not reconcile their substantive claims.

## Your runs

Python 3.12.10; all commands exited 0:

- `PYTHONDONTWRITEBYTECODE=1 python3 -m unittest scripts/test/family/test_apply_dispositions.py`:
  21 tests passed. Bytecode generation was disabled to preserve the worktree.
- Ran the exact command in the supplied `apply-command.txt` with `--dry-run`:
  stdout equals `plan2.txt` byte for byte; 24 gap rows, 187 skipped entries,
  five separately listed conflicts, none applied.
- Ran `PYTHONDONTWRITEBYTECODE=1 python3 <probe-dir>/prove_apply.py` and
  `PYTHONDONTWRITEBYTECODE=1 python3 <probe-dir>/discriminating_probes.py`,
  where `<probe-dir>` is the scratch directory below. Six differential
  legacy-invocation cases match the base implementation, including promotions,
  rejection, repeated stamps and the inherited honest-residual marker rule.
  The new filter also skips accepted rows carrying that marker.

## The apply proof

Copied the ledger and six files into
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/rc-ledger-probes/`.
Ran the supplied command without `--dry-run`, with copied lane names and
`--ledger` / `--lanes-dir` overrides. Independent assertions established:

- Exactly the planned 24 Karda rows differ: note and revision on all 24,
  date on six. Every other field, including state, parse fields and artifact
  hash, is unchanged. All remain `recorded-gap`.
- The other 746 rows, including all 717 accepted rows, retain identical bytes
  and order. All 33 lane parts and five prior notes are preserved in full.
- A second identical apply changes no byte. File mode is preserved.
- Before the single same-directory `os.replace`, the original remains intact
  and the temporary file contains the complete expected result. Injected
  serialization, chmod and replace failures preserve the original and clean
  up the temporary file.

Evidence: `proof.json`, both independent probe scripts, captured argv and
stdout/stderr, before/after ledgers, and `discriminating-results.txt` in that
scratch directory. SHA-256:

```text
ledger before: 9d772286bc97efeade08a19823cc151944d52b7b78cfad8848dd25743d90ed62
apply 1 = 2:   5d9b253dcfe6ae175a6634ccc4a9f8d9bf13371d60ba061544e31416957518fd
R4BS input:    e095629e642ab069821f5ab282074318e7c877a2476df7bcafc5d387d2e530a1
```

## What you did not check

Compiler routes, `--verify`, lane claims' semantic correctness, future edited
inputs, concurrent writers or power-loss durability. No dune, lake, build,
commit or real-ledger write. The worktree was clean before the review; its
only review modification is this dossier.
