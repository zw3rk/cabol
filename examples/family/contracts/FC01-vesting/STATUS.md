# FC01 vesting status (Wave 11)

See [`../../PORTFOLIO.md`](../../PORTFOLIO.md) and
[`../../DEFECTS.md`](../../DEFECTS.md).

FC01 has separate claim and refund residual smart-contract programs in each
FE. Claim checks the beneficiary signer and validity lower bound; refund checks
the custodian signer. These are not a single redeemer-dispatched UPLC
program: claim and refund are compiled and tested as separate artifacts.

The family harness checks residual mode and pinned ScriptContext observations
for all four FEs. Claim has positive, wrong-signer, and early-bound cases;
refund has positive and wrong-signer cases.

Run: `make test-family-portfolio`.

The residual surface remains a privileged line route, not a claim that every
residual form has passed through the normal parser/AST pipeline. The deadline
is a teaching constant in these FE ports; datum projection remains W10-D008.

The hardened evidence closes adversarial routing concerns: residual routing is
order-independent and fail-closed, while duplicate validity and payment
clauses are rejected. Textual character caps are measured; ExUnits CPU and
memory remain unmeasured.
