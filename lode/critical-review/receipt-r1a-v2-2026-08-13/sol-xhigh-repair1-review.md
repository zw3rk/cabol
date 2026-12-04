FAIL — do not integrate `2678fbcd0`. R1-A remains Deferred.

Review boundary:

- Base: `3243e1710c0b9a37b496d25848a13d4bd9ffb9a2`
- Tip: `2678fbcd0bc61a3122f983d8cd3d90b8902863e6`
- Range: five commits, including accepted packaging prerequisites `f796cafe5` and `5345f71d6`
- Repair commit: four authorized paths only
- Branch: `substrate/receipt-r1a-v2-20260813`
- No tracked dirt, trailers, push, or public-cell promotion
- Preserved untracked dirt: `.luna-wo/{WO-RECEIPT-R1A-V2.md,REPAIR1.md,plain_probe.ml,plain_probe.cmi,plain_probe.cmo}`

First exact blocker: the sealed structural audit remains incomplete and partly non-discriminating.

- `structural_mutation_checks` now asserts ten named booleans, so count alone no longer grants acceptance. However, it removed the parent candidate’s explicit `..`, duplicate-slot-ID, coherent map-only, and non-atomic map-publication checks.
- `required_slot_mutation` removes the artifact declaration but leaves its argv slot. It can reject only because the template now references an undeclared slot; it does not independently prove the required output slot/shape rule.
- `same_count_substitution` changes the slot output role to `Map_output` but leaves `output_roles = [Artifact_output]`. It rejects at the role-list mismatch and does not prove that a coherent map-only compile profile rejects.
- The audit still does not individually execute the required undeclared, duplicate, missing, wrong-direction, wrong-role, zero-cardinality, and non-atomic map-profile cases. The `domain_controls` list is explicitly ignored.
- `case_substitution` is `[Positive; Invalid; Invalid]`. It simultaneously duplicates `Invalid` and omits `Negative`, so `case_substitution_rejected` does not independently exercise set substitution. Short-circuit evaluation can reject it at the duplicate check.

This fails the frozen requirement that the sealed audit execute all profile-shape, capability, and path mutations. Product validation appears to reject these cases, but the required non-vacuous executable evidence is absent.

A second acceptance concern is the explicit “no dynamic expectations” rule. The six sealed profiles set `complete_sha256` by calling `calculated_profile_sha256` at construction time, and validation recalculates it with the same function. No fixed complete-profile digest golden exists. Therefore, an unintended transcript change can update both the generated value and its expectation. The raw receipt goldens are fixed; the complete-profile digest semantics are not.

Prior blocker assessment:

1. Nested length framing: PASS. All composite profile fields now use length-framed tagged parts. The delimiter collision profiles produce distinct digests, while argv order remains sensitive.
2. Canonical sets: PARTIAL/FAIL. Case classes and capabilities are sorted before hashing, and valid reordering preserves digest identity. The substitution evidence is conflated with duplicate and omission defects.
3. Internal nominal/provenance validation: PASS in product logic. All internal nominal fields, digest syntax, provenance grammar, and route/provenance equality are checked. The public report covers individual invalid fields and a valid control. Overlap precedence is only implicit in boolean short-circuit order.
4. Registry authorization: PASS. Unknown, duplicate-registry, wrong-identity, and valid-identity cases use `authorize_identity`, which validates then performs lookup.
5. Individually asserted structural mutations: FAIL for the reasons above. The ten retained booleans are individually asserted, but the required mutation set is incomplete and some probes are confounded.
6. Accepted API secrecy: PASS. `Accepted` exposes typed identity and digest accessors only. Installed compile negatives reject raw bytes and transcript access; approved access compiles in bytecode and native modes.

Other results:

- Exact 355-byte raw golden, raw SHA-256, and identity SHA-256: PASS.
- Sealed audit reports six profiles and 48 identity mutations, but its structural coverage is insufficient.
- Production registry is literally empty and public count is zero.
- Installed package has bytecode and native archives.
- `cabol.family_evidence` declares only `cabol.common yojson`; `cabol.common` correctly declares `digestif.ocaml`.
- Exact consumers name only `cabol.family_evidence`; no `digestif.ocaml` workaround remains in the receipt boundary script.
- One installed CMI only: `cabol_family_evidence.cmi`. No `.private` or authority-bearing subordinate CMI exists.
- Original R1-A commits changed exactly the seven authorized paths. Packaging prerequisites changed `src/common/dune`, the common findlib test, and the already-authorized Makefile. Repair `2678fbcd0` changed four authorized R1-A paths.
- Parity inputs, checker, wrapper, and generated report are byte-identical to base. State remains `0 example / 16 test-only / 0 absent`.
- No prohibited runtime imports or attribution trailers found.
- The repair commit contains tests and implementation together. The prior Sol review preserves red counterexamples, but there is no separate repair RED artifact.

Commands and exits:

```text
timeout 1200 nix develop -c dune build @install test/family/test_receipt_r1.exe
  exit 0

timeout 1200 nix develop -c dune exec test/family/test_receipt_r1.exe -- -runner sequential
  exit 0; 12/12

timeout 1200 nix develop -c make test-receipt-r1
  exit 0; 12/12

timeout 1200 nix develop -c make test-receipt-r1-api-boundary
  exit 0

timeout 1200 nix develop -c make test-sha256
  exit 0; 3/3

timeout 1200 nix develop -c dune build @install
  exit 0

timeout 1200 nix develop -c make test-common-findlib-link
  exit 0; fresh-prefix bytecode/native consumers passed;
  intentionally damaged META consumer exited 2

timeout 1200 nix develop -c make test-backend
  exit 0; 36/36, 53/53, and 24/24 groups

timeout 1200 nix develop -c make test-language-sample-parity-self-test
  exit 0

timeout 1200 nix develop -c make test-language-sample-parity-audit
  exit 0

timeout 1200 nix develop -c make check-language-sample-parity-generated
  exit 0

timeout 1200 nix develop -c make test-language-sample-parity
  exit 2 as required; 0 example / 16 test-only / 0 absent

timeout 120 bash -n scripts/test/family/test_receipt_r1_api_boundary.sh
  exit 0

timeout 120 bash -n scripts/test/family/test_common_findlib_link.sh
  exit 0

git diff --check 3243e1710..HEAD
  exit 0
```

The green gates do not override the incomplete sealed audit. No files were edited, committed, saved, or pushed.
