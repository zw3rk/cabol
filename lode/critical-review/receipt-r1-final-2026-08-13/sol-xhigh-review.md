## Verdict: FAIL — do not integrate `fe347bda`

### Blocking findings

1. Validation precedence is wrong.

The work order requires all fixed-order field-type checks before nominal validation. [receipt_r1.ml:318](/Users/angerman/Projects/zw3rk/cabol-receipt-r1-cleanroom-20260813/src/family_evidence/receipt_r1.ml:318) interleaves nominal validation with later field-type checks through line 338.

A live receipt with:

- `language_id = "bad"`
- `language_version = false`

returns `invalid-nominal-value`. It should first finish the fixed-order type stage and reject the Boolean language version. This makes error precedence input-dependent in a way the specification forbids.

Minimal repair: extract and type-check every field first, in fixed order. Only then perform schema/version semantics and nominal validation. Add combined-error precedence tests.

2. The private profile validator admits cwd path literals.

[safe_literal](/Users/angerman/Projects/zw3rk/cabol-receipt-r1-cleanroom-20260813/src/family_evidence/route_profile.ml:346) rejects slashes and some path-related substrings, but accepts both `"."` and `".."`. Therefore [profile_is_complete](/Users/angerman/Projects/zw3rk/cabol-receipt-r1-cleanroom-20260813/src/family_evidence/route_profile.ml:565) accepts an otherwise complete, correctly rehashed profile whose executable literal is the current or parent directory.

This contradicts the explicit no-cwd/path-literal rule.

Minimal repair: reject `"."` and `".."` and add private mutation controls for both.

3. The future-entry registry invariant is incomplete.

[accepted_registry_invariants_hold](/Users/angerman/Projects/zw3rk/cabol-receipt-r1-cleanroom-20260813/src/family_evidence/route_profile.ml:825) checks only `profile_is_complete` for each registry entry plus the synthetic model audit. It does not implement the required per-entry checks that:

- the exact generated identity matches;
- every single nominal mutation fails;
- route-profile IDs are unique.

The test comment describing a future enrollment rule is not an executable invariant.

Minimal repair: make the registry loop enforce unique IDs, exact identity matching, and all nominal/profile-digest mismatch controls for every future entry.

### D1 compatibility

This is separate from the R1 findings. Even after R1 passes its own work order, D1 cannot start against the current API. [route_profile.mli](/Users/angerman/Projects/zw3rk/cabol-receipt-r1-cleanroom-20260813/src/family_evidence/route_profile.mli:57) does not expose:

- typed complete-template binding or argv instantiation;
- source-suffix policy;
- case-class capability;
- typed slot, output-role, path-policy, or exit-policy accessors;
- the complete profile digest.

D1 therefore needs a separate narrow, reviewed R1 API follow-up. D1 must not duplicate these types or use `Receipt_r1.Parsed.t`.

### What passed

The candidate otherwise has strong foundations:

- nominal types are abstract and distinct;
- the input and returned raw/transcript bytes use defensive copies;
- golden raw and identity hashes match;
- `Parsed.t` and `Accepted.t` are separated correctly;
- the compiled registry is literally empty;
- profile hashing is private, domain-separated, fixed-order, and length-prefixed;
- directional argv slots and typed publication/provenance/capability/exit-policy checks exist;
- no process, filesystem, environment, timing, random, R2, execution, or publication code entered production R1;
- tracked changes stay within the ACL;
- no parity-authority drift or attribution trailer was found.

Independent checks:

- focused build: PASS
- focused R1: 23/23 PASS
- `make test-receipt-r1`: PASS
- SHA-256: 3/3 PASS
- `dune build @install`: PASS
- parity self-test, audit, and generated check under Nix: PASS
- completeness: expected exit 2, still `0/16 example`, `16/16 test-only`, `0 absent`
- `git diff --check`: PASS

The initial parallel test launch hit Dune’s build-directory lock. Sequential reruns passed. No files were edited.
