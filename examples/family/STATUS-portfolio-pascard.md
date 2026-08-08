# PasCard family portfolio coverage (Wave 10)

The family contracts (FC00–FC07) live in the controller repo under
`examples/family/contracts/{FC01-vesting,FC05-vault-claim-cancel,FC07-gift-simple}/pascard/`
(controller commit `f75594bf`). They are **not** vendored into this worktree —
only this `examples/family/` stage note is tracked here.

## FC01 / FC05 / FC07 residual SC ports

These ports use the residual SC surface forms:

```pascard
require-tx-signed-by <pkh>
require-tx-lower-bound <deadline>
require-tx-value-paid-to <addr> <need>
```

which compile in the controller via `src/pascard/residual_sc_surface.ml`
(`Residual_sc_surface.try_compile`, Wave 8/9 — controller commits `8bf41091` /
`34f6ec3c`). That residual SC surface is **not** merged into `family/pascard-dev`
(HEAD `2e5f0455` stops at Wave 7 family merges), so the ports do not yet
compile via `Pascard.compile_source` in this worktree.

## Where the observational tests live

The BE-009 −/+ observational tests for these residual SC ports are owned by the
**controller family harness** `test/family/test_portfolio.ml` (commit
`f75594bf`), which loads each FC pascard port via
`Cabol_pascard.Pascard.compile_source` and evaluates pinned ScriptContext Data
accept/reject scenarios across the four FEs. Run there as:

```
make test-family-portfolio
```

## This worktree's sentinel

`test/pascard/test_pascard.ml :: test_fc07_residual_port_coverage` asserts the
current honest state: the residual SC surface is absent here, so the FC07 port
parse-fails (`PC-PARSE`). When the Wave 8/9 residual SC surface is merged into
`family/pascard-dev`, that sentinel is expected to flip — convert it then to a
full BE-009 −/+ test mirroring the controller harness.
