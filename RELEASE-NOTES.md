# Release notes — CABOL per-purpose evidence (lane 86 r31)

Scope: the CABOL slice of ADDENDUM 12(4) per-purpose evidence and the
r31 red-pin re-pins. This file records the CABOL rows; other
languages record their own.

## Per-purpose evidence (ADDENDUM 12(4))

Harness: `make test-cabol-purpose-evidence` (82 checks, 0 failures).
Release CLI (`dune build --profile release`, debug env ignored),
approved pluc, authentic Plutus V3 contexts built from the tracked
`scripts/cost/contexts.py` builders. Every row: accept with the right
condition (exact value pinned), reject with exit 6 on the wrong one,
at default and `-O1`; always-accept and always-reject mutants flip
the verdict on the opposite context (the harness fails otherwise).

| Purpose | Program (`examples/cabol-purpose-evidence/`) | Condition | Accept value | Reject |
|---|---|---|---|---|
| SPENDING | ev-spending-utxo.cabol | TxOutRef index = 3 | 3 | index 4 |
| MINTING | ev-minting-policy.cabol | exactly 1 asset of policy, qty 1 | 1 | qty 2 |
| REWARDING | ev-rewarding-cred.cabol | script credential r*28 | 1 | pubkey tag 0 |
| CERTIFYING | ev-certifying-reg.cabol | RegStaking (tag 0) at index 7 | 7 | tag 1 at index 7 |
| VOTING | ev-voting-committee.cabol | CommitteeVoter (tag 0) | 0 | DRep tag 1 |
| PROPOSING | ev-proposing-deposit.cabol | deposit (PP field 0) >= 1000000 | 2000000 | deposit 0 |
| R1 | ev-r1-always-accept.cabol | none; CBL-W87 warning pinned | unit | reject mutant |

Row notes: the proposing deposit is read from ProposalProcedure field
0, not ScriptInfo field 0 (accept ctx has index 5 / deposit 2000000).
Rewarding/certifying preambles accept both credential tags / any
well-formed TxCert by design; the programs pin the expected shapes.
R1 has no condition block, so the accept mutant is vacuous (skipped
with a note) and only the reject mutant is required.

## Governance field audit (lane 86 r31)

Every CABOL purpose/governance field read verified value-correct on
authentic encodings at default and `-O1` (preamble tables
`T/l86-sizeerr/r31/audit/`): ScriptInfo tags/arities for all six
purposes, TxOutRef (raw 32-byte TxId), credential tags, Maybe datum,
TxCert bound, Voter tags, ProposalProcedure fields, GovernanceAction
bound, CURRENT-CERT-INDEX / CURRENT-PROPOSAL-INDEX field-0 reads, and
the deposit-trap check. No wrong index found; no compiler fix needed.
Three ledger-impossible shapes accept by design (kind-only checks):
31-byte TxId, 27-byte currency symbol, short credential hashes —
see `lode/GAPS.md` 2026-11-26 (same disclosure class as ADDENDUM
13(7)).

## Red-pin re-pins (release gate)

CBL44 `n4_writefree` 4→44 and `exit_unthreadable_located`
refusal→42 (COBOL oracles from the r30 join repair; MAIN keeps the
pre-fix record); CBL38 r7 GIVING cells re-pinned to the decided
PARSE-001 diagnostic (r25 ROUNDED grammar); CBL38 r4/r5/homonyms/
write_precision (+r6) byte legs moved to the lane-60-r3 standard
switch set with an all-checks-on HEAD-rc guard (drill: decided
preamble/optimization changes post-date the lane-36 BASE).
`make test-cabol-38-44-pins`: 108/33/14/25/10/19/15 OK, no hand-set
env (bases via `test/ref_exe.ml` + `make reference-exes`).
