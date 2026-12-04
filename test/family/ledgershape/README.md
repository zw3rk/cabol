# Ledger-shape survey programs (lane 61)

Purpose-specific validators whose bodies read nothing from the
ScriptInfo payload (they only `accept`). One per language per Plutus V3
purpose, plus the Karda locked-combinator spending validator whose datum
type is pinned but whose body ignores everything.

- `cabol-unused-<purpose>.cabol` — `SCRIPT-PURPOSE. <P>.` + body `ACCEPT`.
  The spending one reuses the locked vesting `LINKAGE SECTION` verbatim.
- `pascard-unused-<purpose>.pascard` — `Si := ctx.ScriptInfo as
  PlutusV3.<P>Script; accept` (`<P>Script`: `SpendingScript`,
  `MintingScript`, `RewardingScript`, `CertifyingScript`, `VotingScript`,
  `ProposingScript`).
- `adabasic-unused-<purpose>.abas` — `WITH CTX.SCRIPT AS <P> ACCEPT END
  WITH` (`PLUTUS V3`, `CONTEXT CTX AS SCRIPTCONTEXT`).
- `karda-unused-spending.karda` — `PlutusV3.spendingValidator[...]` with a
  trivially-true body (datum type pinned, outref unread).
- `karda-unused-<purpose>-always.karda` — `purpose: <purpose>` header +
  `require_always_accept["unused"]` (GEN-10 array route).
- `karda-unused-spending-fc00.karda` — bare `require_always_accept`
  (Spending default).
- `cardalog-unused-<purpose>.clog` — `main(script_context(_Tx, _R,
  <head>)).` with the purpose head fully wild
  (`spending_script(_Ref, _Datum)`, `minting_script(_P)`,
  `rewarding_script(_C)`, `certifying_script(_I, _C)`,
  `voting_script(_V)`, `proposing_script(_I, _P)`).

Valid controls: every program accepts its purpose's well-formed context
from `scripts/cost/contexts.py` (`purpose_context`), except
`karda-unused-spending.karda`, which pins `Just VestingDatum` and takes
the `vesting_claim` context.

Driver: `scripts/test/family/ledgershape_survey.py`.
