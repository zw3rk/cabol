# OX-D04 cleared review — REQUEST CHANGES

**Base:** `ad4e8bf351e701d336f3a1137c9a96548c04143b`  
**Head:** `2d24d9c80c33a7f718444980f7638a10fc45f332`

Do not integrate this head yet. The evidence itself checks out independently, but two high-severity defects prevent reproducible, fail-closed qualification.

## Findings

### HIGH — provenance verification disappears under Python optimization

[verify_provenance.py](/Users/angerman/Projects/zw3rk/cabol-ox-d04-live-chain-r1/lode/critical-review/ox-d04-live-chain-conformance-2026-09-02/verify_provenance.py:280) uses Python `assert` for the block-header hash, block-body commitment, transaction reconstruction, all transaction/body pins, certification equality, slot/time trace, genesis fields, protocol parameters, and fixture hashes.

`PYTHONOPTIMIZE=1` or `python3 -O` removes these checks. The Make target does not reject or sanitize that environment.

Reproduction:

```sh
PYTHONOPTIMIZE=1 python3 - <<'PY'
import importlib.util
from pathlib import Path

p = Path(
    "lode/critical-review/"
    "ox-d04-live-chain-conformance-2026-09-02/"
    "verify_provenance.py"
)
s = importlib.util.spec_from_file_location("v", p)
v = importlib.util.module_from_spec(s)
s.loader.exec_module(v)

v.RAW_TRANSACTIONS = {
    k: (n, "00" * 32) for k, (n, _) in v.RAW_TRANSACTIONS.items()
}
v.SIGNED_INCLUSIONS = {}
v.CONTEXT_FIXTURES = {
    k: (n, "00" * 32) for k, (n, _) in v.CONTEXT_FIXTURES.items()
}
v.OFFICIAL_BLOCKS = {
    k: ("00" * 32, 0, 0, "00" * 32, i)
    for k, (_, _, _, _, i) in v.OFFICIAL_BLOCKS.items()
}
v.verify()
print("PYTHONOPTIMIZE bypass reproduced: deliberately false pins accepted")
PY
```

Outcome:

```text
PYTHONOPTIMIZE bypass reproduced: deliberately false pins accepted
```

The certificate loader also folds rows into a dictionary without first requiring exactly nine unique transaction hashes. Duplicate certified rows can therefore disappear during comparison.

Required fix:

- Replace verification `assert` statements with explicit fail-closed checks.
- Require exactly nine certification rows and nine unique transaction hashes.
- Add a negative test that runs under `PYTHONOPTIMIZE=1` or `python3 -O` with corrupted pins.
- Ensure the optimized-mode test cannot report success.

### HIGH — checked official-ledger extractor package cannot build as documented

[ox-d04-extract.cabal](/Users/angerman/Projects/zw3rk/cabol-ox-d04-live-chain-r1/lode/critical-review/ox-d04-live-chain-conformance-2026-09-02/official-ledger-extractor/ox-d04-extract.cabal:8) declares:

```text
hs-source-dirs: app
```

The checked directory contains `Main.hs` beside the Cabal file. It has no `app/` directory. This contradicts the documented instruction to add the checked extractor directory directly to `cabal.project.local`.

Reproduction:

```sh
timeout 300 nix develop /var/tmp/cabol-ox-d04-cardano-ledger -c \
  sh -c \
  'cd lode/critical-review/ox-d04-live-chain-conformance-2026-09-02/official-ledger-extractor && cabal check'
```

Outcome: exit `1` with:

```text
Error: [unknown-directory] 'hs-source-dirs: app' specifies a directory which
does not exist.
```

Required fix:

- Move `Main.hs` to `official-ledger-extractor/app/Main.hs`, or change `hs-source-dirs` to `.`.
- Build from a fresh, clean `cardano-ledger` checkout at exactly `6176e413b2be9880c23cedbdaa899f9752693b22`.
- Re-run both extractor commands and require byte equality for all five fixtures.
- Correct the dossier instructions if the package layout changes.

### LOW — hexadecimal errors do not always report the claimed byte offset

The public interface says errors contain the “exact zero-based byte offset.” However, [plutus_data_cbor.ml](/Users/angerman/Projects/zw3rk/cabol-ox-d04-live-chain-r1/src/kernel/plutus_data_cbor.ml:222) reports the compact hexadecimal digit index as a byte index.

For example, an invalid nibble in the second encoded byte starts at compact index `2`, but the formatter reports “CBOR byte 2” instead of byte `1`. Odd-length input reports the digit count as a byte offset.

Required fix: report `index / 2`, define the odd-nibble location precisely, and add whitespace and second-byte regressions.

## Independently verified evidence

The substantive authority chain is valid:

- `mithril-client 0.13.20+23e124d` independently re-certified exactly the nine requested transaction IDs.
- It returned the documented block hashes, block numbers, and slots, with `non_certified_transactions: []`.
- The asset SHA-256 is the documented `70da55e23b31e3a422459b1ae4ca1f848b950b858d036e870cc3eac6ffc94879`.
- The checked certificate `0f2d5cac…` is data-equal to the aggregator response and has Merkle root `a346635e…`.
- Both checked genesis files are byte-identical to the official preprod files.
- Both checked block byte strings occur exactly in the restored ChainDB:
  - `a4d04d-block.cborhex`: `blocks-2.dat`, offset `532545`
  - `e9b92d-block.cborhex`: `blocks-2.dat`, offset `678621`
- Normal provenance verification confirms:
  - exact target header hashes;
  - block numbers and slots;
  - official segregated-witness block-body commitments;
  - target indices `0` and `8`;
  - valid transaction flags;
  - exact reconstruction of both transported full target transactions.
- The clean ledger checkout is exactly `6176e413b2be9880c23cedbdaa899f9752693b22`.
- The producing `Main.hs` and checked `Main.hs` both have SHA-256 `ebac51e94c8cb930f3b4820cbe5ac73ad5e14e56e3699da6a2a9cf4b0c05bd21`.
- The exact official extractor reproduced all five checked fixture bytes and documented input classifications.

Fixture inspection confirmed:

- `a4d04d…`: 2 regular inputs, 0 reference inputs, 2 outputs, one signer, finite interval `[1788271252000, 1788271883000)`, Spending purpose, matching datum and redeemer, and exact nested multi-asset values.
- `e9b92d…`: 2 regular inputs, 4 reference inputs, 5 outputs, empty signatories, negative-infinite lower bound and strict upper `1788276501000`, two Minting purposes, one Spending purpose, one Rewarding purpose, four redeemers, withdrawal and mint maps, inline datums, and exact resolved values.
- Transaction IDs and input references preserve ledger byte order.
- The five extractor outputs match the checked fixtures byte-for-byte.

The authority boundary is stated correctly. Mithril certifies the nine transaction bodies and therefore the source outputs used for UTxO resolution. It does not authorize unrelated source witnesses. Only the two targets receive full witness/datum/redeemer authority through exact ChainDB reconstruction.

The decoder is structurally total within its stated bounds:

- `Z.t` prevents integer overflow.
- Length conversion is checked against `max_int`.
- Byte ranges fail on truncation.
- Nesting is capped at 512.
- Definite and indefinite arrays, maps, and byte strings are handled.
- Constructor alternatives `121–127`, `1280–1400`, and tag `102` are correct.
- Bignums use the correct big-endian and negative `-1-n` rules.
- Unknown tags, text, simple values, malformed containers, and trailing bytes fail closed.
- No cryptographic primitive was added to the product decoder. Provenance uses the standard `hashlib` BLAKE2 implementation.

## Commands and outcomes

```sh
timeout 1800 nix develop -c make test-ox-d04-live-chain
```

Passed: provenance, 4 kernel conformance tests, 2 backend verdict tests, and installed client.

```sh
timeout 900 nix develop -c make test-ox-d04-installed-api
```

Passed: external installed-package consumer.

```sh
timeout 1800 nix develop -c make test-kernel
```

Passed: 71 kernel tests plus 4 OX-D04 tests.

```sh
timeout 1800 nix develop -c make test-backend
```

Passed all registered backend suites, including the 2 live-chain verdict tests.

```sh
timeout 1800 nix develop -c make test-family-portfolio
```

Passed: 27 tests.

The deliberate RED commit `072ddd259c3f86eedeeb7b542de266fbd8a219f5` was independently archived and built. It failed as intended:

```text
Error: Unbound module "Cabol_kernel.Plutus_data_cbor"
```

Repository checks passed:

- `git diff --check`: clean.
- Worktree: clean.
- ACL: all 31 files are within controller-owned substrate, test, harness, or dossier paths.
- No frontend ACL changes.
- No attribution trailers.
- No credential-like material found.
- No hand-written cryptographic primitive added.

## Public API comparison

The change is additive:

- New installed module `Cabol_kernel.Plutus_data_cbor`.
- New `Kernel.Plutus_data_cbor` facade alias.
- New abstract `error` type.
- New functions:
  - `error_to_string`
  - `decode`
  - `bytes_of_hex`
  - `decode_hex`

No existing public type, value, or module was removed or narrowed. The installed bytecode client passed.

## Integration handoff

Keep OX-D04 unqualified and do not merge/cherry-pick this head until:

1. All provenance assertions become explicit checks.
2. An optimized-Python corrupted-pin regression passes by rejecting the mutation.
3. Certification cardinality and uniqueness are enforced.
4. The checked Cabal package builds from its documented location.
5. A fresh exact-ledger build reproduces all five fixture bytes.
6. The hexadecimal offset defect is fixed or the API claim is narrowed.
7. Focused, kernel, backend, installed-client, portfolio, diff, ACL, trailer, and clean-worktree checks are rerun.
8. A new cleared reviewer signs the repaired head.
