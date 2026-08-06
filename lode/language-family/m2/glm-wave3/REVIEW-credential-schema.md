# Adversarial Review — `kernel/credential` + `kernel/schema` (KERN-006 / KERN-007a)

**Scope:** `src/kernel/credential.{ml,mli}`, `src/kernel/schema.{ml,mli}`, with
`src/kernel/types.ml` read for underlying-hash semantics. Lens: **PasCard
readiness** (and, by extension, the other family frontends that will reuse these
host types).

**Reviewer stance:** find what breaks when a second language frontend actually
relies on these as the host value model for on-chain credential equality and
datum/redeemer ABI identity.

---

## Strengths

1. **Genuine role separation.** `payment_credential` and `stake_credential` are
   *distinct* types (`credential.ml:5-11`). A call site cannot pass a stake
   credential where a payment one is expected — this is a real type-level guard,
   not a convention, and it survives the fact that both wrap the same
   `Pub_key_hash.t` / `Script_hash.t`. This is the single best decision in the
   slice.

2. **Total, documented orderings.** `payment_credential_compare` /
   `stake_credential_compare` define `PubKey < Script` then hash-lex order
   (`credential.ml:33-38`, `46-51`), and `address compare` is lexicographic over
   payment → stake-option → network-option (`credential.ml:71-77`). The
   cross-variant equality arms are explicit (`PubKey _, Script _ | … -> false`),
   so matches are exhaustive with no hidden partiality.

3. **Honest provisional labelling.** `schema.mli` clearly marks identity fields
   provisional and *explicitly* excludes script hash from ABI identity
   (`schema.mli:13-16`). The field-order-is-ABI rationale
   (`schema.mli:18-27`, echoed at `schema.ml:18-20`) is correct for Plutus Data
   and well argued. No silent assumptions.

4. **`equal` is total and structural.** `schema.ml:38-42` length-checks before
   `List.for_all2`, so no `Invalid_argument` from mismatched lists.

---

## Issues

### H1 — `content_fingerprint` is **not** injective; `equal` ⇔ fingerprint equivalence is **false** (schema)

`schema.mli:60-63` claims:

> Structural equality … Equivalent to fingerprint equality for values built via
> `make`.

This is provably wrong. The canonical form (`schema.ml:21-30`) renders each
field as `name ^ "\t" ^ typ` and joins lines with `\n`, with **no escaping and
no per-component length prefix**. The field count line is a length prefix for
the *number* of fields, but not for the *contents* of `name`/`typ`. A literal
`\t` inside a name or typ is indistinguishable from the separator:

```
Schema A: fields = [("x", "y\tz")]      (* field_line = "x\ty\tz" *)
Schema B: fields = [("x\ty", "z")]      (* field_line = "x\ty\tz" *)
```

Both have `count = 1`, identical canonical strings, **identical
`content_fingerprint`** — yet `field_equal` / `equal` return `false`, because
the two are structurally different field declarations.

Consequence for the identity policy in `schema.mli:10-12` ("Two schemas are the
same ABI only when fingerprints match"): two *different* ABIs are declared the
*same*. For a host experiment this is latent; the moment PasCard (or any
frontend) emits a schema lock keyed on this fingerprint, an honest user who
names a field `"a\tb"` collides with `"a"` / `"b"`. The fix is a length-prefixed
or hex-escaped canonical form (e.g. `<len>:<bytes>` per component), not a
different hash.

**Block for PasCard** the moment schemas become deployment-identity-bearing.

### H2 — MD5 used as an **identity** (schema)

`schema.ml:33` uses `Digest.string` (stdlib MD5) + `Digest.to_hex`. MD5 is
collision-broken and `schema.mli:54-56` honestly disclaims cryptographic use.
But the same doc then makes the fingerprint the **identity** of an ABI
(`schema.mli:10-12`). Identity-by-broken-hash is the wrong primitive even as a
"provisional" choice, because it bakes collision-forgeable semantics into the
type's contract rather than into a clearly throwaway cache key. At minimum,
identity should be the canonical *string* (or a structured key), with the hash
as an optimization layer that must be verified against `equal` on hit.

Also: the hex rendering (length, case) is an undocumented stability surface —
golden tests pin it implicitly. State it as a guarantee or abstract it.

### M1 — `address` cannot represent a Plutus `StakingPtr` (credential)

Plutus `StakingCredential = StakingHash Credential | StakingPtr Integer Integer
Integer`. `address.stake : stake_credential option`
(`credential.ml:15`) models only the `StakingHash` case. The mli even calls it
"optional stake **pointer**" (`credential.mli:33`), which is a terminology
error: there is no pointer here at all. Real mainnet addresses (reward
withdrawal targets, governance/delegation reads) carry `StakingPtr (slot, txIx,
certIx)`. A PasCard validator that inspects stake pointers — common in rewards /
governance scripts — cannot be expressed. Either rename the field/doc to
"staking hash" honestly, or promote to a `staking_credential` sum with `Ptr of
int * int * int`.

### M2 — No validation on credential hashes (credential, root cause in types)

`Pub_key_hash.t` and `Script_hash.t` are `Make_string ()` — i.e. bare `string`
with `of_string = Fun.id` (`types.ml:44-45`, functor at `types.ml:24-30`). So
`payment_pubkey "banana"` is a legal value. Credential equality is
security-critical on-chain; stringly-typed, unvalidated hashes are a footgun
the credential layer could guard with a validating smart constructor (length /
charset) even if the nominal type stays permissive upstream. For PasCard this
means a malformed hash reaches UPLC and fails opaquely at validation time
rather than at parse/binding time.

### M3 — No pretty-printers on either module

Neither `credential` nor `schema` exposes `pp` / `to_string`. This project's own
bar (memory: "high quality error messages … point to the exact location") is
violated the instant a credential or schema appears in a diagnostic: the user
sees an abstract type with no rendering. For PasCard users debugging failing
validators, unprintable credentials are a real UX regression. Cheap to add.

### L1 — Duplicated credential equality/compare (credential)

`payment_credential_equal` and `stake_credential_equal` are byte-identical
modulo the type annotation (`credential.ml:27-31` vs `40-44`); same for the two
`_compare` functions (`33-38` vs `46-51`). ~24 lines of copy-paste. A small
functor over a phantom role tag, or a single polymorphic helper exposed under
two typed wrappers, removes the drift risk (if someone later tweaks one
`compare` and not the other, the two orderings silently diverge).

### L2 — `network : int option` is unvalidated (credential)

Admitted as a stub (`credential.mli:34-36`), but worth flagging: Cardano
network ids are a single header bit (0=testnet, 1=mainnet); `network = 999` is
accepted today. Harmless while it's fixture-only; becomes a real bug if it ever
flows into address serialization. Keep flagged.

### L3 — `schema.version : int` unconstrained (schema)

Negative or zero versions are legal (`schema.ml:8-11`). No monotonicity policy.
Not a bug today; worth a one-line invariant or a `version : positive` type if
versions become comparable across schemas.

---

## Verdict

**Not yet PasCard-ready; one hard blocker, fixable in-slice.**

The credential layer is a clean, well-typed host value model with correct role
separation and total orderings — good bones. It is held back by an **honest but
incomplete** modeling of staking (M1: no `StakingPtr`), the absence of
validation and printing (M2/M3), and upstream stringly-typed hashes.

The schema layer has a **demonstrable correctness bug** (H1) — the fingerprint
is not injective over the very field type it accepts, directly contradicting its
documented equivalence with `equal` and its stated role as ABI identity. H2
(MD5-as-identity) compounds this. These two must be fixed before any frontend
relies on schema fingerprints as deployment locks.

**Recommended path to PasCard readiness:**
1. **H1 (blocker):** length-prefix or hex-escape each canonical component; add a
   golden test asserting `equal a b <=> content_fingerprint a = content_fingerprint b`
   over a tab/newline-laden corpus.
2. **H2:** make identity the canonical string (or structured key); demote the
   hash to a verified cache.
3. **M1:** decide — either rename to "staking hash" (honest minimum) or model
   `StakingPtr`. Required if PasCard touches rewards/governance.
4. **M2/M3:** add a validating smart constructor for credential hashes and `pp`
   for both modules.
5. L1–L3: tidy in the same pass.

With H1 fixed and M1 decided, this slice is a sound substrate for PasCard's
credential/address surface; schema needs the full H1+H2+lock-format work
(KERN-007b / ADR-038) before it can carry identity.
