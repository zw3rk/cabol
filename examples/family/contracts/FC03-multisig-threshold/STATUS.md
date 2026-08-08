# FC03-multisig-threshold status (Wave 11)

See [`../../PORTFOLIO.md`](../../PORTFOLIO.md) and
[`../../DEFECTS.md`](../../DEFECTS.md).

All four FEs contain a real FC03 residual smart-contract program. The
programs implement 2-of-3 authorization, and the family harness observes both
the positive `[a1; a2]` case and the negative `[a1]` case for every FE.

Run: `make test-family-portfolio`.

W10-D002 is **closed**. The hardened matrix is green: backend 46/46; PasCard
285/285; AdaBasic 200/200; Karda 199/199; CardaLog 163/163; family portfolio
13/13 after a PasCard fixture comment fix; optional C01 agreement 16/16.
This W11 flagship
demonstrates the residual route and its observations; it is not a claim that
FC03 has been lowered through each FE's complete normal parser/AST pipeline.

The residual smart-contract route remains privileged line handling, with the
hard-error protections recorded in W11-A.

Adversarial hardening is closed: residual routing is order-independent and
fail-closed; duplicate validity and payment clauses are rejected; backend
N-of-M preconditions are enforced; and PasCard and CardaLog strictly validate
signer-count tokens.
