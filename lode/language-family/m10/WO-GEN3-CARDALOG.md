# WO GEN-3 CardaLog

ACL: `src/cardalog` `test/cardalog` `examples/cardalog`

## Do now

GEN-1 generic ports cover signer-only with user names. Paid and
signer+paid+validity still go through named matchers
(`shared_paid_to`, `beneficiary` + `fc05_claim`).

1. A unary paid-sum program whose **head is not** `shared_paid_to` but
   whose body is `sum(tx_output(Payee, Amount), Amount, Paid), Paid >= N`
   must compile (any head name that is not `tx_*`).
2. Signer + paid + validity with user fact/head names (not
   `beneficiary` / `fc05_claim`) must compile. Same slot graph as
   `try_fc05_claim_exact`, names free.
3. Keep `try_fc05_claim_exact` / `try_paid_sum_exact` as fallbacks for
   sources that still use those names.
4. Extra unexplained predicates still fail-close. Distinct
   claim_tag/cancel_tag dispatch stays GEN-2.

## Tests

- − `pred go(integer::out) is semidet.` + paid-sum body (no
  `shared_paid_to`) compiles; eval paid threshold.
- − `payee` fact + `go` head with signatory + paid + validity (no
  `fc05_claim` / `beneficiary`) compiles and evals.
- + existing `fc05_claim` / `beneficiary` / `shared_paid_to` examples
  still compile.
- − extra ghost predicate on that graph fail-closes.

Focused dune tests + commit.
