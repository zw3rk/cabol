# DEF-019 / G2 — Blaster hybrid residual banks gate

**Status:** **done** (explicit non-product gate, 2026-08-07)

Banks **01 / 04 / 05 / 07 / 08** carry `bugInResidual: partial` (hybrid).
They are **not** claimed product-full residual attack localization. Only
**bank-09** is full residual among residual banks.

Product residual-attack claims must not cite hybrid banks as full residual.
Machine registry: `scripts/blaster_status.py` `BUG_IN_RESIDUAL` /
`R4_HYBRID_PARTIAL`.

Full residual migration of hybrid banks is a future Blaster goal, not silent.
