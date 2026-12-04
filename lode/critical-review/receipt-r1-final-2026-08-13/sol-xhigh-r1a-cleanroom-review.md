VERDICT: **FAIL — do not integrate `febbba2f5e43bc8d463a6877e85171bf200560ad`.**

## Blocking findings

### Critical — the installed package exposes the authority core

`src/family_evidence/dune:8` uses `private_modules`, but Dune installs both core CMIs under `family_evidence/.private` and the core source interfaces. The install manifest confirms this at `_build/default/cabol.install:660-665,685-690`.

A live external probe with the installed `.private` include path successfully:

- imported `Cabol_family_evidence__Route_profile_core`;
- instantiated `Cabol_family_evidence__Receipt_r1_core.Make`;
- called `validate_registry`.

That exposes profile constructors, `seal_profile`, registry injection, and a caller-created receipt authority. It violates the explicit sealed-installed-API stop rule.

The boundary test is a false green:

- `test_receipt_r1_api_boundary.sh:42` searches only the ordinary package directory, not `.private`.
- `test_receipt_r1_api_boundary.sh:121` uses case-sensitive lowercase patterns against capitalized OCaml artifact names.
- It uses `-type f`, while `@install` contains symlinks.

A corrected case-insensitive, symlink-following scan finds both private CMIs.

Required action: redesign so no installed CMI exposes the functor, profile constructors, registry injection, or generic profile sealing. If this pinned Dune toolchain cannot establish that boundary, stop at the documented toolchain frontier as the work order requires.

### High — the profile model cannot represent required map-producing compile routes

`route_profile_core.ml:538` forces every compile profile to:

- have `map_required = false`;
- expose exactly `[Artifact_output]`;
- reject `Map_output`.

A live coherent compile profile with artifact and map output slots, matching capabilities, publication fields, and a recomputed digest was rejected as `publication-operation`.

This conflicts with the prerequisite programme’s map/publication routes. It also means R1-A has not frozen the complete later-D1 model. R1-B would have to change R1-A profile semantics and digests.

Required action: define and positively test all valid publication shapes needed by the accepted prerequisite routes, including map-producing compile bundles.

### High — capability overclaims pass structural validation

`route_profile_core.ml:529` checks only capability uniqueness. Lines 555–559 require a minimum subset but do not reject unrelated extra capabilities.

A live resealed compile profile with an added `Capability_eval` passed `validate_registry`. Thus a profile can claim capabilities unsupported by its operation, roles, and slots.

Required action: validate the exact capability set derived from the operation, roles, case classes, and publication contract. Add overclaim mutation tests, not only missing-capability tests.

## Other gaps

- **Medium:** production authority is duplicated: `route_profile.ml:70` and `receipt_r1.ml:2` use separate empty lists. They agree now, but later enrollment can make public lookup and receipt acceptance diverge. Use one sealed production authority value.
- **Medium:** the installed nominal test has 48 directed probes, not all 56 ordered pairs. It also treats any compiler failure as success without checking that nominal incompatibility caused it.
- **Low:** the required explicit empty-input parser negative is absent, although the implementation appears to reject it as invalid JSON.

## What passed

- Parser phase ordering is correct: all ten types are checked before schema, format, and nominal values.
- Defensive raw/transcript copying is correct.
- The 355-byte raw golden and both required SHA-256 values match.
- Public nominal types are distinct and abstract.
- Profile hashing is domain-separated, fixed-order, length-prefixed, and uses the shared SHA-256 implementation.
- The production count is zero.
- No process, filesystem, environment, timing, random, driver, publication, or parity implementation entered production R1.
- The tracked diff stays within the ACL; no attribution trailer was found.
- Parity files are unchanged.

Independent bounded checks:

- focused build: exit 0
- focused suite: 21/21, exit 0
- API-boundary target: exit 0, but invalidated by the `.private` blind spot
- SHA-256 suite: 3/3, exit 0
- parity self-test/audit/generated checks: exit 0
- completeness: expected exit 2, exactly `0 example / 16 test-only / 0 absent`
- `git diff --check`: pass

## Claim boundary

R1-A remains **DEFERRED / unaccepted**. R1-B and D1 must not start from this commit. The sample matrix remains exactly `0/16/0`. No public route, artifact bundle, runtime claim, or parity cell was established.

**Safe to integrate: NO.**
