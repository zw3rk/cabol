# CABOL per-purpose evidence (lane 86 r31, ADDENDUM 12(4))

Seven tracked programs, one per Plutus V3 purpose CABOL claims plus
the R1 no-purpose row. Each purpose program tests a REAL condition of
its purpose on AUTHENTIC Plutus V3 contexts (built from the tracked
`scripts/cost/contexts.py` builders): it accepts with the right
condition and rejects (pluc exit 6) with the wrong one.

Run: `make test-cabol-purpose-evidence` (release CLI from this tree,
approved pluc, default and `-O1`, always-accept / always-reject
mutants of every row, R1 CBL-W87 warning). 82 checks, 0 failures.

| Purpose | Program | Real condition | Accept | Reject (exit 6) | Value |
|---|---|---|---|---|---|
| SPENDING | ev-spending-utxo.cabol | TxOutRef index = 3 | index 3 | index 4 | 3 |
| MINTING | ev-minting-policy.cabol | exactly 1 asset of policy, qty 1 | qty 1 | qty 2 | 1 |
| REWARDING | ev-rewarding-cred.cabol | script credential r*28 | tag 1 + hash | pubkey tag 0 | 1 |
| CERTIFYING | ev-certifying-reg.cabol | RegStaking (tag 0) at index 7 | tag 0, idx 7 | tag 1, idx 7 | 7 |
| VOTING | ev-voting-committee.cabol | CommitteeVoter (tag 0) | tag 0 | DRep tag 1 | 0 |
| PROPOSING | ev-proposing-deposit.cabol | deposit (PP field 0) >= 1000000 | 2000000 | 0 | 2000000 |
| R1 | ev-r1-always-accept.cabol | none (ACCEPT) + CBL-W87 warning | any ctx | reject mutant | unit |

Notes:

- The proposing deposit is read from ProposalProcedure field 0, NOT
  ScriptInfo field 0 (which is the proposal index): the accept
  context has index 5 with deposit 2000000, so a field-0 mixup would
  return 5, not 2000000.
- Rewarding accepts both credential tags at the preamble (tags [0;1]
  per Plutus V3); the program pins the expected script credential
  (tag 1) and its exact 28-byte hash.
- Certifying accepts any well-formed TxCert at the preamble (tag
  bound 11); the program pins RegStaking (tag 0) and the index.
- R1 has no condition block: the accept mutant is vacuous (it IS the
  program) and is skipped with a note; the reject mutant must fail.
- Mutant construction: the `EVIDENCE-CONDITION-BEGIN/END` comment
  markers delimit the condition block; the harness swaps it with
  `ACCEPT.` / `REJECT BECAUSE "mutant".` and requires the verdict to
  flip on the opposite context.
