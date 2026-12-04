# WO GEN-10 Karda

ACL: `src/karda` `test/karda` `examples/karda`

## Do now

Karda has no purpose keyword on the canonical array surface. Minting is
inferred from mint/authority legs (GEN-5/7). `require_always_accept`
is Spending always-accept.

**Prefer a purpose spelling** if it is one keyword, not a flagship
name. Suggested:

```
purpose: certifying
require_always_accept["ok"]
```

Mirror PasCard `purpose certifying`. Parser cost must stay small: one
header line, values = the six Plutus V3 purposes (`spending` /
`minting` / `certifying` / `rewarding` / `voting` / `proposing`).
Unknown purpose fail-closes located. Do **not** accept `fc00` /
`purpose: fc05`.

If that spelling lands:

1. `purpose: certifying` + `require_always_accept` compiles; matching
   Certifying accepts; Spending rejects.
2. `purpose: proposing` (or voting/rewarding) same.
3. `purpose: minting` + mint-exactly-one still compiles (GEN-5).
4. Mixed `purpose: spending` + mint/authority still fail-closes
   (must not drop a leg).
5. Tautology `x: 1; require x >= 1` stays KARD-E2213.
6. `sha256' + validity` may stay KARD-E2216 (honest, not this slice
   unless an enrolled residual already exists).

If the spelling is too large for this slice: **keep inference** and
**prove** (do not only comment):

- mint-only / authority-only still infer minting (GEN-5/7).
- mixed spending signer + mint/authority still fail-closes.
- `require_always_accept` without mint/authority stays Spending
  always-accept (GEN-7).
- There is still no way to state certifying always-accept; document
  that as a residual in the test, do not silently compile a certifying
  program as Spending.

Prefer the spelling.

## Tests

Dedicated stanza `test_gen10_context_purpose` (library
`compile_auto`; no CLI setenv required unless you add one).

- − (if spelling) certifying always-accept compiles and purpose-gates.
- + GEN-5 minted/ok still compiles; GEN-7 nested spent still compiles.
- − mixed spending signer + authority fail-closes (GEN-7).
- − tautology E2213; unknown `purpose: wat` errors if spelling landed.

Focused dune tests + commit.
