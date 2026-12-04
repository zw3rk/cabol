VERDICT: FAIL

BLOCKERS:

- Caller-copy control is false-positive. `parse_case` creates a new buffer at [test/family/test_receipt_r1.ml:16](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/test/family/test_receipt_r1.ml:16). The test passes `Bytes.to_string input`, then mutates the original, unpassed buffer at [test/family/test_receipt_r1.ml:215](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/test/family/test_receipt_r1.ml:215).
- Empty authority is inferred, not directly proved. [test/family/test_receipt_r1.ml:121](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/test/family/test_receipt_r1.ml:121) calls only `authorize` and `parse_accepted`. The entire test file contains no direct `Route_authority.count` or `Route_authority.lookup` call.
- The successful nominal-swap oracle is contaminated. Every generated receipt gets `"native.demo"` specialization from [test/family/test_receipt_r1.ml:383](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/test/family/test_receipt_r1.ml:383) and [test/family/test_receipt_r1.ml:409](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/test/family/test_receipt_r1.ml:409), but it is compared with the null-specialization compact receipt at [test/family/test_receipt_r1.ml:426](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/test/family/test_receipt_r1.ml:426). Identity inequality can therefore pass without proving the swap.
- Exact transcript evidence is incomplete. The test checks only transcript length and its domain prefix at [test/family/test_receipt_r1.ml:148](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/test/family/test_receipt_r1.ml:148), not the complete required transcript.
- Required parser precedence and negative matrices are incomplete. Individual type cases at [test/family/test_receipt_r1.ml:311](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/test/family/test_receipt_r1.ml:311) do not prove every later field type precedes an invalid schema. Individual nominal cases at [test/family/test_receipt_r1.ml:344](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/test/family/test_receipt_r1.ml:344) do not prove nominal field order. They also omit the required unknown and mixed-case controls for each closed nominal.
- Installed diagnostic controls remain susceptible to echoed-source matches. The required `expected of type <Right>.t` relation is split across unrelated greps at [test_receipt_r1_api_boundary.sh:153](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/scripts/test/family/test_receipt_r1_api_boundary.sh:153), while `<Right>.t` already appears in the echoed source at line 152. Alias probes repeat this at [test_receipt_r1_api_boundary.sh:177](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/scripts/test/family/test_receipt_r1_api_boundary.sh:177). Record and surface probes do not require the diagnostic to name the intended field or symbol at [test_receipt_r1_api_boundary.sh:196](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/scripts/test/family/test_receipt_r1_api_boundary.sh:196) and [test_receipt_r1_api_boundary.sh:230](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/scripts/test/family/test_receipt_r1_api_boundary.sh:230).
- META validation does not assert exact archive/plugin values. It accepts any nonempty assignment at [test_receipt_r1_api_boundary.sh:69](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-r2-20260814/scripts/test/family/test_receipt_r1_api_boundary.sh:69), so a wrong plugin/archive name can pass the validator.

PERMITTED CLAIMS:

Source inspection supports a candidate strict ten-field receipt parser with eight abstract nominals, opaque compound types, defensive returned-byte copies, and one literal empty authority array. That array drives `count`, `lookup`, `authorize`, and `parse_accepted`. No route or receipt is accepted.

The slice cannot claim R1-A0 integration acceptance, S-03 closure, an accepted route/receipt, or parity promotion. Frozen parity remains `0 example / 16 test-only / 0 absent`.

COMMITS REVIEWED:

- `8ac7cf2db24c32102810376730c209ce20cfd46a`
- `7fb885201277ce3d6762ca85446a640c5cccf730`
- `1791cc4d5fca945263c47a2c4fa152621d6efbb0`

CHECKS RERUN:

- Exact tip, ancestry, three-commit chain, and seven committed ACL paths: confirmed.
- `bash -n scripts/test/family/test_receipt_r1_api_boundary.sh`: exit 0.
- `git diff --check 62afc303b..HEAD`: exit 0.
- Prebuilt focused executable, synchronized with current implementation/test sources: exit 0; 15 tests; positive 1,137; negative 141; nominal swaps 28; allocation delta 1,096 bytes.
- Prebuilt SHA tests: exit 0; 3 tests.
- Prebuilt backend executables: exit 0; 53, 24, and 36 tests.
- Independent goldens: raw length 355; raw SHA-256 `7c9d98f4d8e7a8ca878061dd77f4d80eb3ba5717e589214519c17c61c63fd9ff`; transcript length 437; identity SHA-256 `b1b1f57b88020b757edfc86823d51b676484a97f867b2dd77d6af4fef2501b83`.
- Four frozen parity hashes: exact matches. JSON state: 16 test-only, zero other states.
- Static production/API, attribution-trailer, installed-artifact, META, ACL, and remote-ref scans: clean. No fetched remote ref contains the tip; the branch has no upstream.
- Poison source proof inspected: both fake packages resolve and the shared validator returns family status 41 before querying common.

CHECKS NOT RERUN:

- The mandated Nix commands could not start because the read-only sandbox denied Nix’s fetcher lock under `~/.cache/nix`; the first command exited 1 before its target.
- Fresh `dune build`/`@install` could not run because `_build/log` writes were denied.
- The fresh-prefix API boundary, byte/native consumer compilation, poison execution, and broken-META execution were therefore not rerun.
- Parity self-test, audit, generated-identity, and completeness targets could not create temporary files. The completeness command exited 2 for the sandbox error, so that was not the required semantic exit 2.