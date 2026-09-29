# Compact toolchain pin + managed comparison fixtures (MUS-R12 Item 3)

**Date:** 2026-09-29
**Toolchain:** compactc 0.31.1 (aarch64-darwin), Compact language 0.23.0,
ledger-8.0.2, runtime 0.16.0.
**Result:** managed-reference fixture family committed (12 files);
`Direct_zkir_comparison` wired test executes to a real per-circuit
byte-mismatch (advisory). Gate stays advisory
(`enforcedForOfficialSuccess:false`).

## 1. Recorded toolchain

- URL:
  `https://github.com/midnightntwrk/compact/releases/download/compactc-v0.31.1/compactc_v0.31.1_aarch64-darwin.zip`
  (release `compactc-v0.31.1`, published 2026-06-25; asset naming
  `compactc_v<ver>_<arch>.zip` — the pre-0.31 `compactc-macos-*.zip`
  form 404s on this tag).
- Zip sha256:
  `57af9b0449aa96b2905ea3d7a175b6b42ab38d725612a9cb2d73eb4ef253cce2`
- Location: `build/midnight-tools/compact-0.31.1/` (gitignored scratch;
  zip + `compactc`, `compactc.bin`, `fixup-compact`, `format-compact`,
  `zkir`, `zkir-v3`).
- Probes (from the recorded location):
  - `compactc --version` → `0.31.1`
  - `compactc --language-version` → `0.23.0`
  - `compactc --ledger-version` → `ledger-8.0.2`
  - `compactc --runtime-version` → `0.16.0`
- Fixture outputs self-report the same triple:
  `compiler/contract-info.json` carries `"compiler-version": "0.31.1"`,
  `"language-version": "0.23.0"`, `"runtime-version": "0.16.0"`.

## 2. Why not the dispatched 0.30.0 (rejected by design)

The dispatch pinned compactc 0.30.0, which was fetched and verified
first (URL `.../compactc-v0.30.0/compactc_v0.30.0_aarch64-darwin.zip`,
sha256
`026aa49d9f6af40c81e492578958f7186cf389ac5989d1ba72aa15d7abc5b95b`,
probes 0.30.0 / 0.22.0 / ledger-8.0.2 / 0.16.0; dir
`build/midnight-tools/compact-0.30.0/` retained as probe evidence).
It rejects the CABOL-emitted source:

```
Exception: contract.compact line 1 char 1:
  language version 0.22.0 mismatch
(exit 255)
```

CABOL emits `pragma language_version >= 0.23;` (required by
`lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md`; CABOL's own managed-handoff
compat check, `compact_language_compatibility_problem`, fails any
probe below 0.23.0 even on toolchain exit 0). The toolchain has no
override flag for the language check (`--help` audited). Controller
ratified 0.31.1: same ledger-8.0.2, same runtime 0.16.0, language
0.23.0 satisfying the pragma.

Diagnostic isolation (read-only probes, `/private/tmp/r12-bulletin/`):
a pragma-only edit (`>= 0.23` → `>= 0.22`, nothing else) compiles
under 0.30.0 with exit 0 (2 circuits, full artifact set) — the
emitted code is 0.22-clean and the pragma line was the sole blocker.
No fixtures were taken from edited source.

## 3. Ledger patch note (8.0.2 vs 8.0.3), honestly

- The recorded toolchain bundles ledger-8.0.2 (`--ledger-version`
  probe; there is no separate ledger version field in
  contract-info.json — its `ledger` key is the state layout).
- 8.0.2 vs 8.0.3 differ at patch level within major line 8.
- Release-notes basis (verified): the 0.30.0 notes state the toolchain
  "targets Midnight ledger version 8" and that ledger-8 chains should
  use "Compact toolchain 0.30 or later" — 0.31.1 is inside that
  supported line. (0.31.1 notes body is empty; 0.31.0 notes cover
  language/runtime changes only.)
- "Key/circuit formats are major-version stable": recorded per
  controller direction; consistent with the 0.30.0 "0.30 or later"
  guidance but not verified verbatim in release-note text.
- Registry resolution attempted, unresolved: no 8.0.3 found among
  `@midnight-ntwrk/ledger` (4.0.0), `compact-runtime` (0.19.0),
  `midnight-js-contracts` (4.1.1), `zswap` (4.0.0) on npm, and no
  `midnight-ledger` / `midnight-zkir` crates on crates.io (Midnight
  ledger is not registry-published; the campaign builds it from the
  pinned git tree). The 8.0.3 elsewhere in this campaign is the Item 4
  `midnightntwrk/proof-server:8.0.3` docker tag. If "npm-8.0.3" names
  a specific package, controller to confirm; the patch-level
  major-line-8 reading stands regardless.

## 4. Fixture provenance (input → toolchain → fixtures)

Input — fresh CABOL emit at HEAD (no toolchain invocation):

```
_build_midnight/default/src/cabol.exe compile \
  examples/midnight/privacy_bulletin_board.cabol \
  -o /private/tmp/r12-item3/emit \
  --midnight-backend experimental-direct-handoff
# exit 0; contract.direct-zkir-comparison.json says
# "status": "waiting-for-managed-zkir-reference" (pre-fixture posture)
```

The emitted `contract.compact` (1416 B, `pragma language_version >=
0.23;`) is byte-identical (`cmp`) to the suite-pinned
`test/golden/midnight/privacy_bulletin_board/contract.compact.golden`
(`test_midnight_bulletin_board_matches_golden` pins the emit bytes),
so the fixture input is reproducible from committed repo bytes.

Toolchain run (recorded toolchain, unmodified emit):

```
build/midnight-tools/compact-0.31.1/compactc \
  /private/tmp/r12-item3/emit/contract.compact /private/tmp/r12-item3/managed
# exit 0, "Compiling 2 circuits:"
```

Complete artifact set per `required_artifact_problems`
(`src/midnight/backend.ml`, currently ~line 1746; the dispatch's
`:1858-1878` line anchor has drifted): `compiler/contract-info.json`,
`contract/index.js`, `contract/index.d.ts`, `contract/index.js.map`,
and per circuit (`post_message`, `clear_message`) `zkir/<c>.zkir`,
`zkir/<c>.bzkir` (`midnight:ir-source[v2]:` magic),
`keys/<c>.prover`, `keys/<c>.verifier`.

Committed family:
`test/golden/midnight/privacy_bulletin_board/managed-reference-compact-0.31.1-ledger-8.0.2/`
(12 files):

| File | Size | sha256 |
|---|---|---|
| `compiler/contract-info.json` | 1478 B | `c7271d0f58fe7b304daa1055abe4403c5417983f5c977291afadf217ac8e9067` |
| `contract/index.d.ts` | 1869 B | `952d46e2ca4266a4f1bca42470fc04a6362b0a549d66ddd7ef839889db1d22ea` |
| `contract/index.js` | 31389 B | `efe35f22a562e35ba5bf8500a563fb72672104a2ac6c37b4ccce3f3d5a5b134b` |
| `contract/index.js.map` | 1266 B | `da4634c829e9b89b93853522b72cdceb5aa997083ba3c3efdbba4ea8e62dbb58` |
| `keys/clear_message.prover` | 2817421 B | `b9aa68132729436ee402f837788282d2f91c2186a4eda105770634b7b3238c40` |
| `keys/clear_message.verifier` | 2119 B | `6dfa0da8388aa56bd8afae88da797d09ffe834c40e5c38793bb2b79b72b4e46f` |
| `keys/post_message.prover` | 2817680 B | `4552c3e8149a3eb5a5c651a78046b174c3ad8bbc2b725d51507d1473e6f42dcc` |
| `keys/post_message.verifier` | 2119 B | `d7a3bc3eb38b218953acb599fffb9d89060e35e958c6e2e99571c37c94297796` |
| `zkir/clear_message.bzkir` | 279 B | `a771adad964bc9987a5d178fb24d939de2372f9ee257049b2aa134330e45293b` |
| `zkir/clear_message.zkir` | 4662 B | `81c3f63e7bb21227334aa740191c0f84ae3231b1b7ae54c801e89afa1653186c` |
| `zkir/post_message.bzkir` | 242 B | `a8ff5f23cca0ff5d8214f4f789597359637ae41e53000e294e338f44af2c712c` |
| `zkir/post_message.zkir` | 3963 B | `7346a6e4c55595276dd1bf2be6ac69e4a926918aff6e8caa9210683153123797` |

## 5. Wired test + advisory result

`test_midnight_direct_comparison_uses_committed_managed_fixtures`
(`test/test_midnight.ml`, registered "direct zkir comparison uses
committed managed fixtures"): compiles the bulletin program
(`~invoke_toolchain:false`), stages the 8 proof files
(`zkir/*.zkir|.bzkir`, `keys/*.prover|.verifier`) into a temp managed
root, and renders the comparison with a `test-reference` manifest
(honest label: the test stages the bytes; they are not live toolchain
output of the test run — genuineness is established by §4 above).

Result (all assertions pass): per-circuit
`comparisonState: ready-for-byte-comparison` with
`comparisonResult: byte-mismatch` (`directRawArtifactMatchesManaged
TextZkir: false` — the experimental direct raw artifacts, comment-
headed draft text, do not byte-match real Compact ZKIR v2.0 JSON);
top `status: byte-mismatch-present`; `byteComparisonAvailable: true`;
`byteComparisonMatchCount: 0`, `byteComparisonMismatchCount: 2`;
`machineDiagnosticCount: 2` (`MIDNIGHT-COMPARISON-BYTE-MISMATCH`);
provenance `controlled-test-reference`,
`controlled-reference-release-ineligible`, `releaseComparisonEligible:
false`; managed fixture digests pinned; `waiting-for-managed-zkir-
reference` absent. The suite-pinned `contract.compact.golden`
equality (input bytes) + this dossier (input → toolchain → fixtures)
+ the test (fixtures → comparison) form the complete provenance
chain. `backend.ml` untouched — the gate stays advisory and the
pre-existing bundle-manifest test still pins
`enforcedForOfficialSuccess:false`.

Inventory: `g-comparison-fixtures` Blocked → Green (blocker was
"zero fixture files in tree"); `lode/MIDNIGHT_NEXT.md` S5 §1 carries
the progress note. The advisory→required flip remains a controller
decision.

## 6. Deviations from the dispatch

1. Toolchain 0.31.1 instead of the pinned 0.30.0 — controller-ratified
   (§2); 0.30.0 cannot satisfy CABOL's `>= 0.23` contract.
2. Dispatch names the example
   `examples/midnight/privacy_bulletin_board.midnight`; the shipped
   file is `examples/midnight/privacy_bulletin_board.cabol`
   (extension `.cabol`). Fixtures were produced from the shipped file.
3. Dispatch cites `backend.ml:1858-1878` for
   `required_artifact_problems`; the function now lives at ~line 1746
   (same required set, verified against the managed output).
