# WO CardaLog W9 — surface rules slice or residual NAF stand-in

**Lane:** cardalog · ACL: `src/cardalog` `test/cardalog` · `make test-cardalog`

## Deliverable

Either:

**A.** Surface line: `RULE ok :- payment(X), X >= 10.` host resolve finite + residual sum of matching — honest host-filter residual-sum, or

**B.** Residual NAF stand-in: residual require sum(bag) ≥ thr AND residual fail if forbidden bag non-empty (second list walk null check).

Prefer B if surface rules large. Ship tests + AUDIT note.

Commit `cardalog(W9): …`. No goal-complete.

## Verify

`make test-cardalog`
