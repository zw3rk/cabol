FAIL — do not integrate `18aa92dc`; R1-A remains Deferred.

First product blocker: `cabol_family_evidence.ml:486` serializes argv tokens with unescaped `String.concat "|"`, despite allowing `|` and `:` in literals. An independent probe produced:

```text
[Fixed "cmd"; Fixed "a|fixed:b"]
[Fixed "cmd"; Fixed "a"; Fixed "b"]
```

Both profiles passed `profile_is_complete`, while their transcripts and complete SHA-256 digests were identical. This violates the required length-framed, unambiguous complete-profile digest.

Other blockers:

- `cabol_family_evidence.ml:569` does not validate internal nominal fields or `route_provenance_id`. Probes with `language_id = "not-a-language"` and `route_provenance_id = "INVALID/ROUTE"` both passed `validate_registry`.
- `cabol_family_evidence.ml:697` tests direct `identity_matches`; it does not execute deterministic lookup and authorization through the candidate registry.
- `cabol_family_evidence.ml:851` discards several structural mutation results. The audit later accepts only a mutation count. It therefore does not prove all slot, path, publication, provenance, missing-capability, and overclaim mutations.
- Reordering valid case classes changes the digest, contrary to canonical set ordering.
- `cabol_family_evidence.mli:140` exposes raw bytes and the transcript from `Accepted`, although the frozen API permits only accepted identity and digest accessors.

The findlib residual is a pre-existing substrate packaging defect, but it still blocks this candidate. `src/common/dune:15` generates `requires = "digestif"` for the empty virtual umbrella. Both exact plain bytecode and native commands exit 2 with “No implementation provided … Digestif.” `test_receipt_r1_api_boundary.sh:81` masks this by adding `digestif.ocaml`.

Classification: existing substrate blocker outside the frozen ACL, and an unconditional candidate acceptance blocker. Prefer a narrow prerequisite packaging repair/ACL expansion at `src/common/dune`, followed by the exact plain consumer commands. Do not waive the gate or treat the script workaround as acceptance.

Verified strengths:

- Exactly seven tracked ACL paths and two expected commits.
- One installed root CMI, with bytecode/native archives and no `.private` or authority-bearing subordinate CMI.
- All 56 ordered nominal failures and same-type controls pass through real and symlinked paths.
- Strict JSON, ten-field precedence, limits, goldens, defensive copies, six profiles/48 reported identity mutations, empty production authority, and parity-byte identity pass their current tests.
- Required gates exit 0; completeness exits 2 at exactly `0 example / 16 test-only / 0 absent`.
- No trailers; tracked status is clean. Current preserved untracked files are the work order and `plain_probe.ml`.
