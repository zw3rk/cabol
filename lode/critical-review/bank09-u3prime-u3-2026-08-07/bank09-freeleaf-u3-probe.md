# U3 free-leaf CEK Halt probe — bank-09 (2026-08-07)

## Verdict: BLOCKED by the same #prep_uplc lake hang as U3′. Not claimed.

A free-leaf CEK Halt witness at pin (no `Success(pin)` hypothesis) requires the
`applied_bank_09_deep` symbol, which is materialized ONLY by the `#prep_uplc`
residualization in `CabolBlaster.Prepared.lean`:

    #prep_uplc applied_bank_09_deep
      bank_09_twin_bank_double_satisfaction_defectObligationValidator
      bank09DeepPinnedSpendingInputs 10000

## Probe (isolated project at /tmp/bank09-freeleaf-probe, nix deps, 300s cap)

Target: `lake build CabolBlaster.Prepared`

- Jobs 278–301 (all dependencies: Blaster C ext, PlutusCore, CardanoLedgerApi,
  CabolBlaster.Spec): all Built successfully in the 300s window.
- Job 302/302 `CabolBlaster.Prepared` (`#prep_uplc ... 10000`): TIMED OUT at
  300s with **0% progress** past the lean invocation — the identical hang
  signature recorded for U1/U3 (bank-09 historically stalls in the
  residualization trampoline at large prep-fuel).

## Consequence

Without `Prepared`, no downstream deep-pin module can elaborate:
`PinSpecModel`, `PinSpecNeg`, `PropSpecDeep`, `TheoremsDeep`, and any new
free-leaf witness all import `CabolBlaster.Prepared` (directly or transitively
via `PinnedConversion`/`applied_bank_09_deep`). So a free-leaf CEK Halt cannot
be productized for bank-09 until the `#prep_uplc` residualization either
(a) completes under a much larger wall-clock budget, or (b) is restructured to
avoid the residualization trampoline stall.

This is an honest block, not an unattempted goal. Existing partial evidence:
- `PinSpecModel.bank09_pin_success_to_model`: `Success(pin) → 0 ≤ balAfter`
  (reverse direction; uses the Success hypothesis — NOT free-leaf).
- `PinSpecNeg.bank09_pin_model_ok`: concrete balAfter=1 Success (positive ctrl).
- `LiftEq.bank09_deep_pin_eq_spendingInputs`: Term-list equality only (rfl),
  explicitly NOT a CEK Halt transfer.

Free-leaf direction (`Success(pin)` derivable, not assumed) remains OPEN.
