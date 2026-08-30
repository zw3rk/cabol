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

## Independent-review rejection of the first fresh implementation

GPT-5.6-sol xhigh rejected `c1bfbb775..c8854989e` on 2026-08-29. The verbatim
review is retained at
`lode/critical-review/ox-pascard-scalar-pkh-const-review-2026-08-29.md`. Do not
merge that range unchanged. Continue it with a new red review-repair commit
and a green implementation commit that closes all of these defects:

1. Exercise scalar constants in every active v2 `PaymentKeyHash` operand
   family, including the FC05 Claim/Cancel case. The current FC05 validator
   applies `valid_identifier` after resolution and rejects decoded 28-byte
   values with `PASC-P5-E019`. Validate source identifiers before resolution,
   or otherwise distinguish a resolved chain value from an identifier.
2. Resolve scalar names used as bounded-set members. `set(ben)` and
   `set("<ben hex>")` must have identical typed values, artifacts, and
   behavior. Preserve the approval-gated raw teaching meaning only for an
   undeclared bare atom.
3. Preserve the exact successful reference/use span in the typed core and use
   it for diagnostics and source-map sites. The enclosing predicate span is
   not a substitute for the scalar reference span.
4. Preserve related declaration evidence when converting a surface resolver
   error to a public backend diagnostic. Assert the public related note/span,
   not only the error code and primary line.
5. Strengthen unused-constant invariance to pin the same route/mode, a real
   source map where the route promises one, and malformed-context behavior.
   Equality of two absent maps is not source-map evidence.

The review otherwise confirmed that the focused 18 tests, the 9 FC05/FC06
tests, full PasCard gate, and 27-case family portfolio are green; ACL and
trailer rules are clean. Those green gates do not override the semantic
blockers above.

## Independent-review rejection after the first repair

GPT-5.6-sol xhigh rejected `966dc018c..099370c02` on 2026-08-29. The second
verbatim review is appended to the same durable review record. Do not merge
that range unchanged. Continue it with one focused red commit and one focused
green commit that close these remaining defects:

1. Carry exact use spans for every decoded `PaymentKeyHash` operand, not only
   signer operands. FC01 `paid.filter` must map to the beneficiary token. FC05
   `claim.paid.filter` must map to its beneficiary token. Whole-predicate spans
   remain correct only for whole-clause loop sites.
2. Change the typed set representation so each member retains its exact source
   use span. `set(ben)` membership must map to the `ben` token, while its
   signatory-list walk may continue to map to the enclosing requirement.
3. Add committed negative tests for a typed `PaymentKeyHash` scalar initialized
   with an integer, initialized with a Boolean, and followed by extra tokens.
   Assert the current exact located diagnostics and no artifact.
4. Replace the two tests that currently pin whole-predicate paid-filter sites
   with exact beneficiary-token locations. Add a retained FC03 scalar-set map
   probe that distinguishes the member token from the declaration span.

The second review confirmed that FC05 runtime semantics, scalar/set value
equality, duplicate and related evidence, formatter behavior, source
sensitivity, rename and unused-constant invariance, malformed-context behavior,
ACL, trailers, and all requested gates are otherwise correct. Preserve those
properties.

## Independent-review rejection after the exact-span repair

GPT-5.6-sol xhigh rejected `099370c02..0a1554534` on 2026-08-29. The third
verbatim review is appended to the durable review record. Do not merge the
branch unchanged. After the current CardaLog H11 repair, continue PasCard with
one new trailer-free RED commit and one trailer-free GREEN commit:

1. Decoded `PaymentKeyHash` values are opaque bytes. Never pass them through
   identifier case folding. Reserve `String.lowercase_ascii` and similar name
   normalization for source identifiers before resolution. Retain a runtime
   and typed-value regression with two distinct 28-byte keys whose first bytes
   are `0x41` and `0x61`; both must survive as distinct authorized members and
   authorize only their exact signer bytes.
2. Preserve an honest source-map site for every FC03 configured member. A
   three-member set with member tokens at distinct columns must retain all
   three use sites in the generated membership comparisons. Do not map every
   comparison to the first member. If the lowering models the entire set as
   one aggregate operation instead, use the exact aggregate expression span
   and state that semantic choice explicitly; do not claim per-member sites.
3. Strengthen the integer, Boolean, and extra-token initializer negatives to
   assert code, start and end line/column, stable message, no artifacts, and
   no success route. The current starts are `3:29`, `3:29`, and `3:88`, but
   derive complete expected spans from the actual offending tokens rather
   than hardcoding only a line.
4. Rerun the two-key scalar/set equality and runtime probes, the existing
   FC01/FC05 exact beneficiary map pins, three-member FC03 runtime behavior,
   formatter/rename/source-sensitivity/malformed-context tests, full PasCard,
   and family portfolio gates. Verify UPLC/fingerprint changes are explained;
   a map-only change may change only map bytes.

The next cleared review range starts at `0a1554534`.

## Independent-review rejection after the aggregate-map repair

A fourth fresh GPT-5.6-sol xhigh review rejected the full
`966dc018c..7b009c4c1` range on 2026-08-29. Do not merge the branch unchanged.
The production byte identity, aggregate map semantics, exact diagnostics, and
all requested gates are correct, but the public API and test history are not.
The full review is appended verbatim to
`lode/critical-review/ox-pascard-scalar-pkh-const-review-2026-08-29.md`.

After the CardaLog H11 repair reaches a clean checkpoint, continue PasCard:

1. Do not change public `Surface_ast.Set_members` from `expr list` to
   `expr list * span` without explicit user approval. Prefer the reviewed
   non-breaking design: keep the public constructor unchanged; retain the
   exact `set(...)` span in private bridge metadata; pass it through a new
   additive resolver entry point into the existing typed `set_value.span`;
   keep existing public bridge and resolver calls source-compatible.
2. Create a new trailer-free test-only RED commit against `7b009c4c1` that
   states the chosen aggregate contract accurately and still fails until the
   compatibility repair is complete. Do not rewrite the historical commit.
3. Decode every mapping with stable name `pascard.v2.fc03.membership`. For
   both one- and three-member programs, assert that the complete original-site
   set is exactly the aggregate `set(...)` start. Explicitly reject the
   declaration start and every member-token start. Remove the vacuous
   conjunction and rename every function/suite label that still claims
   per-member mapping.
4. Make the compatibility implementation a separate trailer-free GREEN
   commit. Preserve exact `0x41`/`0x61` byte identity, runtime results,
   complete initializer diagnostics, formatter behavior, FC01/FC05 map pins,
   and the existing UPLC/map change explanation.
5. Rerun the focused scalar, threshold, recovery, FC05/06, full PasCard, and
   family portfolio gates. Check installed-library source compatibility with
   a small external client that constructs and pattern-matches
   `Set_members of expr list`.

The next cleared review range starts at `7b009c4c1`.

## Independent approval after the compatibility repair

A fresh GPT-5.6-sol xhigh review approved the complete lane range
`966dc018c..07ef3fe0f` on 2026-08-30. The review independently reproduced the
corrected RED, compiled and ran an external installed-library client, checked
the additive span sidecar, exact aggregate source-map contract, opaque PKH
bytes, diagnostics, retained FC01/FC05 identity pins, all focused and full
gates, ACL, trailers, and worktree cleanliness. No blocking finding remains.
The verbatim approval is retained in
`lode/critical-review/ox-pascard-scalar-pkh-const-review-2026-08-29.md`.

## Broader full-language audit correction

The later four-language GPT-5.6-sol xhigh audit found a separate public API
break that the focused approval did not test. At lane base `966dc018c`, the
installed public record was:

```ocaml
type v2_const_decl = {
  name : ident;
  typ : type_ref;
  elements : expr list;
  span : span;
}
```

The integrated lane replaced `elements` with `init : v2_const_init`. The
`Set_members of expr list` compatibility test protects an API introduced
inside the lane, not the actual controller-base API. Treat the scalar slice as
open until this is repaired without removing scalar semantics.

Commit a new test-only RED and a separate GREEN:

1. Restore the exact public `v2_const_decl` record field and type from
   `966dc018c`, including external construction and pattern matching through
   the installed `cabol.pascard` library. The RED must fail on current
   controller `master` specifically because `elements` is missing.
2. Keep source scalar and set syntax distinct in the located bridge. A typed
   scalar can use a single expression in `elements`; a set uses its complete
   member list. The bridge already knows the declared type before parsing the
   initializer and must reject the wrong grammar there. Do not guess from
   source text later and do not use global state.
3. Retain exact aggregate `set(...)` provenance in the existing per-parse
   sidecar. The compiler path may use additive bridge/resolver APIs, but the
   original `of_v2_string`, `resolve_v2`, and public record shape must remain
   source-compatible.
4. Update the formatter and internal matches to branch from the declared type
   and checked cardinality, not a public initializer variant. Retain exact
   scalar PKH bytes, scalar/set namespace behavior, all negative diagnostics,
   and FC01/FC03/FC05 semantics and map pins.
5. Replace the incorrect lane-local `Set_members` source-compat regression
   with the actual pre-lane `v2_const_decl.elements` client. Prove the external
   client against `dune build @install`, not only an in-tree module.
6. Close the audit's authority-index overflow in the same narrow repair.
   `surface_resolve.ml` currently records `PASC-P5-E010` when the `Z.t` index
   does not fit `int`, then still calls `Z.to_int`. Add an oversized positive
   and negative boundary regression first. The oversized source must return
   one exact located diagnostic, empty success stdout, and no artifacts; it
   must never raise `Z.Overflow`.

The next cleared review starts from controller integration `2c7c50816` and
must compare the public interface directly with `966dc018c`.

## Final full-audit repair closure

The corrective lane `8885d16b6..d85adc1dd` was merged into controller
`master` as `df2ee09a3` on 2026-08-30. It restores the exact public
`v2_const_decl.elements : expr list` record, retains the additive
`v2_const_init`, validates provisional Named `set(...)` constants against the
complete final set table so forward set declarations remain valid, and stops
non-fitting authority indices before `Z.to_int`.

Controller post-merge evidence passes: API 2/2, installed clients 2/2,
authority overflow 6/6, Named non-set refusal 2/2, forward set declarations
3/3, scalar PKH 29/29, portfolio 27/27, native identity 4/4, and
`dune build @install`. `make test-pascard` has only the approval-gated source
map size pin `40357` to `40202`; a fresh reviewer reproduced the same failure
at `8885d16b6`, before this lane.

A fresh read-only GPT-5.6-sol xhigh review returned **APPROVE** with no
findings. It reproduced every RED/GREEN transition, matched the integrated FE
patch to the lane with stable patch ID
`1f664cb664bbfd0865c99618a8dd0693c47abf28`, and found ACL, whitespace,
trailers, and lane cleanliness sound. The verbatim response is appended to
`lode/critical-review/ox-pascard-scalar-pkh-const-review-2026-08-29.md`.
