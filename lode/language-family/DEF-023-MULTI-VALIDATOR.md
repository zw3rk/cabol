# DEF-023 — multi-validator blueprint residual (wontfix)

**Status:** **wontfix** under residual product bar (2026-08-07)

## Claim under review
Multi-validator CIP-57 blueprints compose over residual SC.OUTPUTS with
negative tests for conflicting validators.

## Product policy
Single-validator residual + CIP-57-shaped blueprint (PasCard / AdaBasic when
pluc present) is the shipped bar. Multi-validator composition, registry of
conflicting validators, and residual SC.OUTPUTS cross-script proof is
**out of residual product-hard scope**.

## Negative evidence (shipped)
- AdaBasic A5: blueprint stub when pluc absent; non-stub when pluc present
  (skip_if no pluc — see SKIP-MANIFEST).
- Family residual SC is single residual program + Data blob (BE-009), not a
  multi-script composition machine.

## Reopen when
Commercial multi-script product goal explicitly requires multi-validator
blueprint registry + residual composition tests.
