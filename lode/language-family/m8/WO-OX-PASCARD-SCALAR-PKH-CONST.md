# WORK ORDER — reviewed PasCard scalar `PaymentKeyHash` constant

**Lane:** PasCard  
**Fresh worktree:** `/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const`  
**Branch:** `family/pascard-ox-scalar-const`  
**Base:** controller `master` at dispatch time  
**ACL (write only):** `src/pascard`, `test/pascard`, `examples/pascard`  
**Decision authority:** approved additive typed `PaymentKeyHash` binding under
FL-W-1-13; strict family-wide unknown-name semantics remain approval-gated

## Goal

Add a sound, readable fixed-identity binding to active PasCard v2:

```pascal
const ben: PaymentKeyHash =
  "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";

begin
  require Context.Tx.SignedBy(ben);
```

The checked source value, not the constant name, must determine the artifact
and signer behavior.

## Rejected predecessor

Do not cherry-pick `4a7aa507c..cf12bc1cb` wholesale. Independent GPT-5.6-sol
xhigh review rejected that range:

- its committed FC00/01/02/07 suite failed four of six groups;
- `make test-family-portfolio` failed 5/27;
- pretty-printing removed quotes and produced source that did not reparse;
- one unused constant changed FC00 routing and bypassed its fail-closed decoder;
- undeclared bare names still compiled as teaching bytes.

Use the old commits only as code-reading input. Reimplement this additive slice
from current controller `master` and retain current main behavior outside it.

## Required semantics

1. Parse only the exact typed scalar declaration above. The initializer must
   be a quoted 56-hex/28-byte `PaymentKeyHash`. Reject bare identifiers,
   integers, Booleans, wrong lengths, non-hex text, and extra tokens with a
   located `PASC-P5-*` diagnostic and no artifact.
2. Resolve a declared scalar name in every active v2 operand position that
   expects a `PaymentKeyHash`. Preserve the reference/use span for diagnostics
   and source mapping. Store decoded bytes in the typed core.
3. Keep scalar and bounded-set constants in one value namespace. Reject a
   duplicate scalar/set name and a collision with an entry parameter at the
   second declaration, with the original declaration as related evidence when
   the diagnostic model supports it. Type and action namespaces remain out of
   this bounded slice.
4. Pretty-print the initializer with quotes. Require
   `parse -> pretty -> parse` semantic identity and pretty idempotence.
5. A one-byte/one-nibble source change in the configured hash must change the
   artifact and observed signer behavior. Renaming the constant consistently
   must not change the artifact or behavior.
6. An unused scalar constant must not change route selection, artifact bytes,
   source map, or behavior of an otherwise identical program. Include a bare
   `accept` regression. Do not pull the separate FC00 hardening commit into
   this slice.
7. Do not migrate FC01/FC02/FC07 family sources here. Several represent datum-
   supplied identities, and the rejected predecessor proved that replacing
   those semantics with fixed constants was wrong.

## Explicit residual decision

Today, an undeclared bare atom such as `bne` is still the legacy teaching
literal, not an identifier error. The deeper audit identifies this as unsafe,
but the family-wide strict-name migration is still approval-gated. Do not hide
or expand that behavior in this slice. Add a clearly named characterization
test and report the residual; do not describe this row as full lexical-binding
closure.

## TDD and commits

- Make a trailer-free **red** commit for formatter round-trip, route
  invariance, source sensitivity, namespace errors, and required negatives.
- Make a trailer-free **green** implementation commit.
- Add a narrow `examples/pascard` example only if it has an honest fixed
  configured identity and retained semantics. Do not add an example only to
  advertise syntax.

## Required gates

Run with wall-clock bounds:

```sh
timeout 300 nix develop -c dune exec test/pascard/test_scalar_pkh_const.exe -- -runner sequential
timeout 300 nix develop -c dune exec test/pascard/test_contract_context_fc00010207.exe -- -runner sequential
timeout 1200 nix develop -c make test-pascard
timeout 600 nix develop -c make test-family-portfolio
git diff --check
```

If the current controller base does not contain the FC00/01/02/07 executable,
state that fact and run the strongest equivalent family and ABI gates. The
final worktree must be clean.

## Non-goals

- Strict unknown-name migration across existing PasCard source
- General scalar constants (`Integer`, `Boolean`, `Lovelace`, `PosixTime`)
- FC00 fail-closed decoder work from `cda67df46`
- Family-source ABI migration, frozen-vector changes, or fallback retirement
- Any frontend or substrate edit outside the PasCard ACL
