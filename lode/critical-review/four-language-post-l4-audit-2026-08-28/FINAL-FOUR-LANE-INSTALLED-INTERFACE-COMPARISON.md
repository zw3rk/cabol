# Final four-lane installed-interface comparison

**Measurement result:** all 167 installed CMIs and all 106 installed MLIs at clean final `33e070788278e87b6b47f7fd66416b512d15ea4b` are byte-identical to their corresponding exact lane installs. There are no added/removed public or private CMIs, no self-CRC deltas and no imported-interface deltas against those lane candidates. This is equality evidence, not a new approval or whole-candidate qualification.

## Build and measurement provenance

The controller-owned `timeout --kill-after=30s 900s dune build -j1 @install` finished exit 0 in 250.093055 seconds before final installed files were read. The retained manifest reports head `33e070788278e87b6b47f7fd66416b512d15ea4b`; its build-log SHA256 is `c39d7a98d102fd510a1a291f8fb2652189988be1903bca9d393916415fd121ac`. All reference worktrees and the final worktree were clean before and after measurement. No repository changes, builds, tests or client compilation were performed by this measurement task.

Each CMI was read using `timeout 30 ocamlobjinfo <absolute-installed-CMI-path>`, with exact argv, exit, elapsed time, raw stdout/stderr, full SHA256, self CRC and complete import table retained. All 385 calls succeeded. Raw installed files were subsequently copied and rehashed against the snapshots. In total 626 installed CMI/MLI files are retained across the four lane references, final composition, and original Karda baseline, plus all corresponding tracked source MLI files.

## Exact lane comparisons

| Lane | Reference commit | Public CMIs | Private CMIs | Installed MLIs | CMI/MLI differences |
|---|---|---:|---:|---:|---|
| adabasic | `969d5ef5acd98749e6a06bb28bb5a7566dd8fe94` | 29 | 12 | 27 | None |
| cardalog | `ee3f54085858f0ad95faec7b2d816faba3499837` | 40 | 3 | 26 | None |
| pascard | `a6ca07392f739c47e35081d5cb082a3babcc58e8` | 21 | 11 | 24 | None |
| karda | `c74fed19dcd48ad145ebf5783a1280f3206d5692` | 34 | 17 | 29 | None |

These counts distinguish top-level public CMIs from the `.private` inventory. Equality includes full CMI bytes, not only the CRC recorded for the compilation unit itself. It also includes all imports, including imported private and substrate interfaces. This directly verifies composition against the installed reviewed lane candidates; it does not compare all candidates to an old placeholder API oracle.

PasCard explicit expected self CRCs all match:

- `Cabol_pascard__Lower`: `b77c16ebed4391b52a2b7e254b2893ee`.
- `Cabol_pascard__Pascard`: `374cc50e0d31225fd8e8cfbef6d318ef`.
- `Cabol_pascard__Surface_bridge`: `cccb474bea8a15b423e51365169cf088`.

## Source equality

| Lane | Tracked source files | Source MLIs | Source tree | Tests | Examples |
|---|---:|---:|---|---|---|
| adabasic | 72 | 28 | Exact | Exact | Exact |
| cardalog | 70 | 26 | Exact | Exact | Exact |
| pascard | 62 | 24 | Exact | Exact | Exact |
| karda | 84 | 30 | Exact | Three approved patch files differ | Exact |

All 108 tracked source MLI files match the exact lane versions in inventory and full content. All 288 tracked production source files match. Karda production `src/karda` is also identical between exact reviewed source `50c3` and final head, as independently checked with `git diff --name-only 50c3 HEAD -- src/karda`.

At the measured final head, the approved Karda test-only commit `c74fed19d` has not yet been composed. The only lane test differences are `test/karda/audit_fc05.json.golden`, `test/karda/audit_fc05.text.golden` and `test/karda/public_compile_profile_suite.ml`. This does not affect the measured source/interface equality. A later controller merge must be identified by its actual head; this report does not silently retarget to that future commit.

## Original Karda baseline: actual retained differences

Separately compared actual installed baseline `/Users/angerman/Projects/zw3rk/cabol-karda-api-baseline-20260908` at `969d5ef5acd98749e6a06bb28bb5a7566dd8fe94` to both Karda candidate `c74fed19d` and final composition. Both comparisons produce the same CMI differences. The 34 public/17 private inventory and 29 installed MLI files are unchanged. There are **two changed public CMI bytes/self CRCs**, and **eight changed private CMI files, seven with changed self CRCs**. These historical changes are not newly approved here.

| CMI | Visibility | Original self CRC | Candidate/final self CRC |
|---|---|---|---|
| `.private/cabol_karda__Array_live_impl.cmi` | private | `72db45bc6afd07499dceab30974f0e6c` | `c9606509f35b7cf6527f60241bb52dfc` |
| `.private/cabol_karda__Fc01_cps.cmi` | private | `a459e353bb1bee5930d6f537bfabb021` | `3b4fbcdf1ddf873f38da62fa984eba98` |
| `.private/cabol_karda__Fc01_live_core.cmi` | private | `186c51203841c3b8b76b81af825a22ef` | `667221da5cab424b129c085ababaeb1b` |
| `.private/cabol_karda__Fc03_live_core.cmi` | private | `2656b36a1ef5b96c3b779216eb467b0e` | `b9e7c0664f81ff11e25ab9156cc1efcc` |
| `.private/cabol_karda__Fc03_residual_core.cmi` | private | `2c9a9eea1949a8f1033d6ccb396204bf` | `798ca9d4078e3eeca453a91b8bb8bff3` |
| `.private/cabol_karda__Fc05_live_core.cmi` | private | `7a69ec5360cf4e163208e64ee9c1729c` | `740b80c37bcd0001666a5c700ae97bb6` |
| `.private/cabol_karda__Narrowing_impl.cmi` | private | `a2f1a3a16200f4d8120ee873ccb73ffd` | `293a97bd72ed723846b5f9ab0defbd43` |
| `.private/cabol_karda__Single_route_internal_test.cmi` | private | `60c9c586de61f4fbfa9adf1fc63a50eb` | `60c9c586de61f4fbfa9adf1fc63a50eb` |
| `cabol_karda__Fc05_cps.cmi` | public | `87ee8251e9d7adb97be0d8be5325e0bf` | `641d631b29343921087a0047a2f8c267` |
| `cabol_karda__Smoke.cmi` | public | `14dc3d1d4c509916909876bfb5a362ea` | `61900a4748c1dd1b64b5caf3d340773a` |

Complete import changes for these ten files (no removed imports in this comparison):

- `.private/cabol_karda__Array_live_impl.cmi`: added `Cabol_backend__Enrolled_sc_fragment`, `Cabol_cps__Optimize`, `Stdlib__Set`; changed `Cabol_karda__Array_live_impl` (`72db45bc6afd07499dceab30974f0e6c` → `c9606509f35b7cf6527f60241bb52dfc`).
- `.private/cabol_karda__Fc01_cps.cmi`: added `Cabol_karda__Syntax`, `Cabol_karda__Typed`; changed `Cabol_karda__Fc01_cps` (`a459e353bb1bee5930d6f537bfabb021` → `3b4fbcdf1ddf873f38da62fa984eba98`).
- `.private/cabol_karda__Fc01_live_core.cmi`: added `Cabol_backend__Enrolled_sc_fragment`, `Cabol_backend__Residual_line_dsl`, `Cabol_cps__Optimize`, `Cabol_karda__Array_live_impl`, `Cabol_karda__Family_policy`, `Cabol_karda__Hex_literal`, `Stdlib__Set`; changed `Cabol_karda__Fc01_live_core` (`186c51203841c3b8b76b81af825a22ef` → `667221da5cab424b129c085ababaeb1b`).
- `.private/cabol_karda__Fc03_live_core.cmi`: added `Cabol_backend__Enrolled_sc_fragment`, `Cabol_cps__Optimize`, `Cabol_karda__Array_live_impl`, `Cabol_karda__Family_policy`, `Stdlib__Set`; changed `Cabol_karda__Fc03_live_core` (`2656b36a1ef5b96c3b779216eb467b0e` → `b9e7c0664f81ff11e25ab9156cc1efcc`), `Cabol_karda__Fc03_residual_core` (`2c9a9eea1949a8f1033d6ccb396204bf` → `798ca9d4078e3eeca453a91b8bb8bff3`).
- `.private/cabol_karda__Fc03_residual_core.cmi`: added `Cabol_backend__Enrolled_sc_fragment`, `Cabol_backend__Residual_sc_fragment`, `Cabol_cps__Optimize`, `Cabol_karda__Array_live_impl`, `Cabol_karda__Family_policy`, `Stdlib__Bytes`, `Stdlib__Set`; changed `Cabol_karda__Fc03_residual_core` (`2c9a9eea1949a8f1033d6ccb396204bf` → `798ca9d4078e3eeca453a91b8bb8bff3`).
- `.private/cabol_karda__Fc05_live_core.cmi`: changed `Cabol_karda__Fc05_live_core` (`7a69ec5360cf4e163208e64ee9c1729c` → `740b80c37bcd0001666a5c700ae97bb6`).
- `.private/cabol_karda__Narrowing_impl.cmi`: added `Cabol_backend__Enrolled_sc_fragment`; changed `Cabol_karda__Narrowing_impl` (`a2f1a3a16200f4d8120ee873ccb73ffd` → `293a97bd72ed723846b5f9ab0defbd43`).
- `.private/cabol_karda__Single_route_internal_test.cmi`: added `Cabol_backend__Enrolled_sc_fragment`, `Cabol_backend__Residual_line_dsl`, `Cabol_cps__Optimize`, `Cabol_karda__Array_live_impl`, `Cabol_karda__Hex_literal`, `Stdlib__Set`; changed `Cabol_karda__Fc01_live_core` (`186c51203841c3b8b76b81af825a22ef` → `667221da5cab424b129c085ababaeb1b`).
- `cabol_karda__Fc05_cps.cmi`: added `Cabol_karda__Fc01_cps`, `Cabol_karda__Syntax`, `Cabol_karda__Typed`; changed `Cabol_karda__Fc05_cps` (`87ee8251e9d7adb97be0d8be5325e0bf` → `641d631b29343921087a0047a2f8c267`).
- `cabol_karda__Smoke.cmi`: changed `Cabol_karda__Smoke` (`14dc3d1d4c509916909876bfb5a362ea` → `61900a4748c1dd1b64b5caf3d340773a`).

`Single_route_internal_test` keeps its self CRC while its complete CMI bytes/import table change; it is not counted among the seven private self-CRC changes. The two public changes remain the distinct Fc05_cps/Smoke evidence already under independent review. This measurement neither infers that these deltas are benign nor authorizes changing a protected API pin.

## Retained evidence and limits

- Machine comparison: `/private/tmp/cabol-completion-20260908/FINAL-FOUR-LANE-INSTALLED-INTERFACE-COMPARISON.json`.
- Full inventories, per-file hashes, import tables, raw `ocamlobjinfo` output, raw CMI/MLI copies, source MLI copies and repeatable measurement scripts: `/private/tmp/cabol-completion-20260908/final-installed-interface-comparison/`.
- `lane-*.json`, `karda-original.json` and `final.json` carry exact worktree/head/status provenance and every measured CMI/MLI/source file. `comparison.json` records all source-file/hash and interface deltas, including historical Karda changes.

No copied-client check was necessary to establish the requested byte/inventory equality; none was run. No old-binary compatibility, source semantic identity, final full-gate success, final D123, PREP_CEK, Wave 6, or publication approval is inferred from this result. The task prepares exact evidence for concrete supervisor decisions.

## Explicit post-controller-merge attestation

After the original measurement and report were prepared, the controller advanced the composition to clean `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`. Exact `33e070788..f7c6e047` changes only the three approved Karda test files listed above; no `src` file changed. I then rehashed all 273 final installed CMI/MLI files: every file still matches the original measured snapshot. All four tracked `src/<lane>`, `test/<lane>` and `examples/<lane>` trees now match their exact lane candidate commits, including Karda `c74fed19d`.

This is an explicit second attestation, retained in `post-controller-merge-attestation.json`; the original successful install and per-CMI import readings remain attributed to `33e070788`. No new build or whole-composition test gate was run for this addendum.
