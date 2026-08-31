REJECT

Reviewed exact candidate:

- Branch: `approval/adabasic-public-hardening`
- Base: `61c6a77f32490c133f7e43ba5f833e2565f46ab4`
- Base tree: `fdbf5f74a98c2a3ef1c1bcc92c026046f494422c`
- Head: `42ca80e058de672a571f59a593c16900841e677b`
- Head tree: `8057369b07990bf57f9acb0b4a93cdb13a7103ba`
- Merge base: exact requested base
- Worktree: clean
- Range: 7 commits, 5 Ada-owned paths, `+979/-97`
- ACL: pass
- Trailer scan: empty
- `git diff --check`: exit 0

## Findings

### Critical — retired `PROGRAM` sources are silently compiled

[adabasic_main.ml:516](/Users/angerman/Projects/zw3rk/cabol-adabasic-public-hardening/src/adabasic/adabasic_main.ml:516) sends both `Narrowing` and
`Legacy_program` to `Surface.parse_and_compile`. This bypasses the corrected
canonical compile route and accepts retired grammar.

Affected production-census routes include FC01 claim/refund, FC02, FC03, FC04,
and FC07. The retained test incorrectly requires all ten routes to succeed.

Direct FC03 installed probe at head:

- Exit 0
- stdout: 0 bytes
- stderr: 0 bytes
- Five artifacts published

The same probe at the base:

- Exit 2
- No artifacts
- Diagnostic: `ABAS-E2101`, exact span `2:22–2:23`

This directly violates the work order’s FC03 rule and truthful-refusal
requirement. It also violates one-pass source ownership: the legacy path routes
again and can parse the source multiple times.

Action: call the corrected
`Adabasic_canonical_cli.compile_source_for_output` exactly once for every
route. Do not use `Surface.parse_and_compile` as an evidence-profile fallback.
Retain located refusal for retired census sources.

### Critical — the profile fabricates a map instead of rejecting it

[adabasic_main.ml:571](/Users/angerman/Projects/zw3rk/cabol-adabasic-public-hardening/src/adabasic/adabasic_main.ml:571) replaces a missing or incoherent backend
map with `public_source_map`.

The generated map contains one synthetic entry:

```json
{
  "names": ["adabasic-public-entry"],
  "mappings": "AAAAA"
}
```

The work order explicitly requires rejection of a missing or fabricated map.
This fallback hides route/output provenance defects instead.

Action: require a nonempty, coherent map from the single backend outcome.
Reject `None` or an incoherent map. Correct the source-truth API so Narrowing
emits the caller-selected output identity.

### High — typing failures still use the forbidden `ABAS-CHECK` relabel

[adabasic_main.ml:603](/Users/angerman/Projects/zw3rk/cabol-adabasic-public-hardening/src/adabasic/adabasic_main.ml:603) unwraps `ABAS-CHECK` only for
Parser-origin failures. Typing failures remain generic. The focused test
explicitly expects this wrong result.

Direct `REQUIRE 1` probe:

- Exit 2
- stdout: empty
- One diagnostic line
- Reported code: `ABAS-CHECK`
- Span: `4:9–4:10`
- Native checker code: `ABAS-E2208`

Action: preserve the native `Syntax.error.code` for Typing failures while
retaining Typing origin and the exact span.

### High — mandatory artifact-coherence rejection is not implemented

[adabasic_main.ml:478](/Users/angerman/Projects/zw3rk/cabol-adabasic-public-hardening/src/adabasic/adabasic_main.ml:478) checks only that the blueprint is non-stub
and `compiledCode` is nonempty. It does not:

- compare `buildFingerprint` with `artifacts.build_fingerprint`;
- verify `compiledCode` is the double-CBOR encoding of the exact UPLC;
- provide seams for missing map, malformed blueprint, empty compiled code, or
  fingerprint mismatch.

A direct positive probe showed the current FC00 blueprint is coherent:
re-encoding the published UPLC produced the exact compiled code, with 260 flat
bytes and 266 wrapped bytes. The missing enforcement remains a work-order
failure.

Action: validate every blueprint field against the same compile outcome before
publication and retain negative tests for each mismatch.

### Medium — prescribed focused gate and required TDD cases are missing

The exact work-order command:

```sh
timeout 1200 nix develop -c dune exec test/adabasic/test_l4_public_compile.exe -- -runner sequential
```

exits 1 because the executable does not exist. The candidate instead provides
`test_public_compile_profile.exe`.

That 21-test suite does not compare the five files with one public API outcome.
It also lacks retained cases for:

- contract-name invariance;
- symlink destinations;
- missing/fabricated map;
- malformed or empty blueprint;
- fingerprint mismatch.

A direct contract-name probe did pass: pretty UPLC, compact UPLC, and
fingerprint were identical after renaming the contract.

## Verification

Passed:

- `timeout 1200 nix develop -c dune build @install` — exit 0
- Actual focused suite — exit 0, 21/21
- `timeout 1200 nix develop -c make test-adabasic` — exit 0; main suite 270/270
- `timeout 1200 nix develop -c make examples-adabasic` — exit 0
- Installed API — exit 0, 4/4
- Installed source-truth client — exit 0, 1/1
- `make test-family-portfolio` sequential rerun — exit 0, 27/27
- `make test-family-native-identity` sequential rerun — exit 0, 4/4
- `make test-family-l4-route-runner` — exit 0, 12/12
- Clean `git archive HEAD`: `@install` exit 0; actual focused suite exit 0,
  21/21
- Source/output and pairwise exact, normalized, and inode alias aggregates —
  pass
- Directory, unwritable-parent, sentinel, and residue aggregates — pass
- Forced publish failures 2–5 — pass through the installer test
- Contained Pluc output-limit and exit-cause tests — pass

Not passed:

- Prescribed `test_l4_public_compile.exe` — exit 1, program absent
- `make test-family-l4-public-compile` — exit 2 because base Karda rejects
  `--source`; this is external to the Ada diff
- Initial parallel portfolio/native attempts exited 2 on Dune lock contention;
  sequential reruns passed

## Baseline comparison

Base clean archive:

- `@install`: exit 0
- Existing public-profile suite: 3/3
- FC03 retired `PROGRAM`: exit 2, no artifacts

Head clean archive:

- `@install`: exit 0
- Actual profile suite: 21/21
- FC03 retired `PROGRAM`: exit 0, five artifacts

The candidate fixes the prior alias and Pluc-containment findings and
suppresses success chatter. It regresses the retired-surface boundary,
publishes synthetic maps, and retains generic checker codes. These are
approval blockers.
