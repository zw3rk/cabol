# Receipt R1-A final-repair trust-boundary review

VERDICT: **FAIL — do not integrate `99b992da6..cb0e4e162`.**

Safe to integrate: **NO**. R1-A remains Deferred. The final authorized repair
is exhausted.

## Blocking findings

1. **Critical — the required installed `cabol.family_evidence` package no
   longer exists.**

   `src/family_evidence/dune` removes `public_name cabol.family_evidence` and
   manually installs only a root CMI and CMA. Consequently:

   - `_build/default/cabol.install:660-661` contains only those two artifacts.
   - `cabol/META` has no `family_evidence` entry.
   - `OCAMLPATH="$PWD/_build/install/default/lib" ocamlfind query
     cabol.family_evidence` exits 2: package not found.
   - External `ocamlfind ocamlopt -package cabol.family_evidence -linkpkg ...`
     exits 2.
   - Direct native linking also fails because no
     `cabol_family_evidence.cmxa` is installed.

   Manual `-I` plus explicit `.cma` linking works, but that is not the required
   wrapped, installed `cabol.family_evidence` package contract. Later
   consumers cannot use the declared package by name.

2. **High — the strict raw JSON parser accepts non-JSON comments.**

   `receipt_r1_core.ml` uses permissive `Yojson.Safe.from_string` defaults. An
   external probe showed:

   ```text
   golden=ACCEPTED
   trailing_line_comment=ACCEPTED
   trailing_block_comment=ACCEPTED
   leading_comment=ACCEPTED
   ```

   Thus `golden ^ "//not-json"`, `golden ^ "/*not-json*/"`, and
   `"/*not-json*/" ^ golden` are accepted. Comments are not JSON whitespace.
   This violates strict JSON and exact-single-value parsing.

3. **High — a coherent `Invalid` case profile is impossible to validate.**

   `route_profile_core.ml` derives `Capability_invalid_source` once from the
   required `Invalid_source` slot and again from the `Invalid` case class. The
   exact-capability comparison then sees a duplicate expected capability.
   Supplying the duplicate is also forbidden by the uniqueness check.

   A separately compiled profile with:

   - `Positive`, `Negative`, and `Invalid`;
   - a typed `Invalid_source` slot;
   - declared `Invalid_source` input role;
   - exactly one `Capability_invalid_source`;
   - a recomputed digest;

   produced:

   ```text
   consistent_invalid_case_profile=REJECTED:capabilities
   ```

   The candidate therefore cannot freeze profiles for the required
   located-invalid-source routes.

No gate rationalization can accept this candidate honestly. Even if the
missing findlib package were treated as packaging policy, the comment
acceptance and unrepresentable invalid-source profile are semantic failures.

## Verified strengths

- Installed `.private`, symlink, core-module, nested-core, functor,
  registry-injection, profile-constructor, and nominal-constructor attacks
  fail.
- The installed boundary test produces all 56 ordered mismatches among the
  eight nominal types and checks the expected type names.
- All ten raw fields have duplicate, missing, wrong-type, and precedence
  coverage.
- Map-producing and artifact-only compile profiles are represented and tested.
- Unrelated extra capabilities reject.
- Lookup, count, invariants, and receipt acceptance use one production
  authority.
- Golden length and both required digests pass; raw and transcript accessors
  copy defensively.
- Production R1 remains process/filesystem/environment/time/random free.
- Candidate paths match the current raw clean-room ACL. The three Luna work
  orders document the initial attempt and two authorized repairs.
- Parity JSON, checker, wrapper, and generated report are byte-identical to the
  base.
- Only untracked manager evidence remains: `.luna-wo/`.

## Commands and outcomes

```text
timeout 1200 nix develop -c dune build @install test/family/test_receipt_r1.exe
exit 0

timeout 1200 nix develop -c dune exec test/family/test_receipt_r1.exe -- -runner sequential
exit 0 — 24/24

timeout 1200 nix develop -c make test-receipt-r1
exit 0 — 24/24

timeout 1200 nix develop -c make test-receipt-r1-api-boundary
exit 0 — external exploit rejected; 56 directed nominal probes

timeout 1200 nix develop -c make test-sha256
exit 0 — 3/3

timeout 1200 nix develop -c make test-language-sample-parity-self-test
exit 0

timeout 1200 nix develop -c make test-language-sample-parity-audit
exit 0

timeout 1200 nix develop -c make check-language-sample-parity-generated
exit 0

timeout 1200 nix develop -c make test-language-sample-parity
exit 2 — exactly 0 example / 16 test-only / 0 absent

OCAMLPATH="$PWD/_build/install/default/lib" ocamlfind query cabol.family_evidence
exit 2 — package not found

external findlib native compile using -package cabol.family_evidence
exit 2 — package not found

direct native link against installed cabol_family_evidence.cmxa
exit 2 — file absent

external nested-core, nested-functor, and nominal-constructor compile attacks
exit 2 each — rejected

external permissive-JSON probe
compile/run exit 0 — leading and trailing comments accepted

external coherent Invalid-case profile probe
compile/run exit 0 — profile rejected with capabilities

bash -n scripts/test/family/test_receipt_r1_api_boundary.sh
exit 0

git diff --check 99b992da6..cb0e4e162
exit 0
```

A plain, non-Nix parity self-test was also attempted and exited 2 because
`digestif` was unavailable; its required Nix-shell rerun passed.

Scoped claim: the candidate has a hidden bytecode facade, strict nominal
types, correct digest goldens, an empty production authority, and strong
internal tests. It does **not** provide the installed
`cabol.family_evidence` package, strict raw JSON parsing, or a complete profile
model. It closes no R1, R1-B/D1, route, receipt bundle, runtime, cost/Flat, or
parity claim.
