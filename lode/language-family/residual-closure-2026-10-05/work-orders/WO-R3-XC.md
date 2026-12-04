# WORK ORDER — Lane R3-XC/cabol (certifying, voting, proposing wave)

Stage R3 wave 2 (goal §0.3, the remaining three purposes). Worktree
`/Users/angerman/Projects/zw3rk/cabol-xc-res01`, branch `family/xc-res01`;
branched from the controller HEAD at dispatch. Common laws:
`work-orders/COMMON-LAWS.md` (binding — read first).

## Mission

Close cabol's CERTIFYING, VOTING, and PROPOSING purposes to terminal
states per the goal §0.3 law, using the wave-1 minting idiom your
language just landed (the mc lane's machinery is the template — read
lanes/MC-REPORT.md and its register row first):

- **CERTIFYING** — CertifyingScript = Constr 3 [Integer, TxCert]
  (src/cps/transform.ml:5409): the policy leg reads the certificate
  (which cert kind, its key/datum), per-purpose gated, FAM-2,
  fail-closed wrong-purpose.
- **VOTING** — VotingScript = Constr 4 [Voter] (:5410): the policy reads
  the voter (which committee/role voted).
- **PROPOSING** — ProposingScript = Constr 5 [Integer, ProposalProcedure]
  (:5411): the policy reads the proposal (governance action, deposit).

Per purpose: either SHIP the sanctioned boundary (the register names the
carrier idiom — your wave-1 lane shows it) or RECORD the terminal
posture naming the exact missing form. Where a purpose has no corpus
class and no register-surface appetite, the recorded posture is the
honest terminal.

## Design constraints

Same laws as wave 1: additive-only (language's 154 rows hold vs
sweep-r3w1-final.jsonl); per-purpose gating (a wrong-purpose program
against the surface rejects located); FAM-2 (identity from context only);
pinned-test updates only as disclosed capability flips with identical
assertion strength; the failure-set gate (--force; the driver flake
classes one-rerun-discriminated); value-level accept/reject on concrete
V3 fixtures per purpose (accept + wrong-purpose reject + malformed
ScriptInfo reject); located diagnostics.

## ACL (write only)

`src/parser/`, `src/cps/`, `src/test_move_parse.ml`, `test/test_call_cps.ml`, `test/test_call_statement.ml`, `test/test_features.ml`, your report
`lode/language-family/residual-closure-2026-10-05/lanes/XC-REPORT.md`.

## Definition of done

Per COMMON-LAWS (no coverage rows owned — dispositions N/A) plus the
per-purpose evidence above; REGISTER PROPOSAL (check the tail first:
CBL-39/ABA-31/KRD-27/CLG-26/PAS-24 are current).
