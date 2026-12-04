# OX-D04 repaired cleared review — APPROVE

**Base:** `ad4e8bf351e701d336f3a1137c9a96548c04143b`  
**Rejected head reviewed previously:** `2d24d9c80c33a7f718444980f7638a10fc45f332`  
**Repaired head:** `833dba0d549fcb4633577733489eb2f9943528d5`

APPROVE. The repaired candidate closes every required change from the cleared rejection. I found no blocking correctness, qualification, API, package-layout, provenance, or scope defect.

## Findings

No findings.

## Required repair verification

- Provenance qualification now uses explicit fail-closed checks. No verification `assert` remains in the dossier verifier.
- The original false-pin bypass was rerun under `python3 -OO`. It failed with an explicit `ValueError` at the first corrupted transaction pin.
- The committed negative gate runs corrupted `RAW_TRANSACTIONS`, `SIGNED_INCLUSIONS`, `CONTEXT_FIXTURES`, and `OFFICIAL_BLOCKS` probes under optimized Python and requires nonzero exit status.
- The certificate loader requires exactly nine certification rows and nine unique transaction hashes before it constructs the result dictionary. Both ten-row and nine-row duplicate mutations are rejected.
- The checked extractor layout is internally consistent: `hs-source-dirs: app`, `main-is: Main.hs`, and `app/Main.hs`. The dossier instructions describe that exact layout.
- Hexadecimal errors now report decoded-byte offsets. Invalid second-byte and whitespace cases report byte 1. Odd input reports the incomplete final byte. The public interface documents the same rule.

## Fresh official-ledger reproduction

The extractor was rebuilt in a fresh checkout at exact official `cardano-ledger` commit `6176e413b2be9880c23cedbdaa899f9752693b22`. The checkout had no tracked changes. Its ignored `cabal.project.local` pointed directly to the repaired candidate's checked extractor package. `cabal check` passed in the pinned Nix environment. The third bounded 600-second build invocation completed after the first two bounded invocations made retained progress.

The built executable had SHA-256 `ebbdc1a4d69730992cc57f6aab4e8bbee4c284342b9acfcac746c0a550c0fff8`. I independently reran the bounded replay with that executable. All five complete extracted fixture sets were present once and were byte-equal to the checked fixtures:

- `a4d04d-spending-0.cborhex`: 2729 bytes, SHA-256 `ae5761f6bb12bfe63bb8256a28ebb31548c618bf2aa928984d3fc6ae7daa7a20`
- `e9b92d-spending-1.cborhex`: 3130 bytes, SHA-256 `abf2e9b1d1a9d6786d8bc04cfd2baf344f98d8bf16ee067c23fedbca93671448`
- `e9b92d-minting-0.cborhex`: 3044 bytes, SHA-256 `5d0547c412a7292fce62587423686d7739274bb3eb61cd3fc9ece215ff3beebd`
- `e9b92d-minting-1.cborhex`: 3044 bytes, SHA-256 `f03201dfcecde1a0901a78c58e32ebadd86282d7a58e7aa75640fa00e937cc00`
- `e9b92d-rewarding-0.cborhex`: 3474 bytes, SHA-256 `e4c82dd722303898d1afc2b2cf53e7b9404e575a58c4b5af04e31e14f56f60ce`

The checked `app/Main.hs` used by the package had SHA-256 `ebac51e94c8cb930f3b4820cbe5ac73ad5e14e56e3699da6a2a9cf4b0c05bd21`.

## Independent commands and outcomes

- `timeout 360 nix develop -c make test-ox-d04-live-chain`: exit 0. Optimized-mode and certificate negatives passed; provenance reported 9 certified bodies, 2 official full transactions, and 5 derived contexts; 5 kernel tests, 2 backend tests, and the installed API consumer passed.
- Original rejection probe under `python3 -OO`: exit 0 for the probe because corrupted pins raised the required `ValueError`.
- `timeout 240 nix develop -c make test-kernel`: exit 0; 5 OX-D04 tests and 71 kernel tests passed.
- `timeout 240 nix develop -c make test-backend`: exit 0; all registered backend suites passed.
- `timeout 240 nix develop -c make test-family-portfolio`: exit 0; 27 tests passed.
- Fresh extractor replay, bounded to 180 seconds: exit 0; all five fixture bytes matched exactly.
- `git diff --check` from base to repaired head: clean.
- Candidate worktree: clean.
- Scope audit: all 33 changed paths are controller-owned substrate, tests, harness, readiness, or dossier paths; no frontend ACL path changed.
- Commit-message audit: no attribution trailer.

The repaired head is ready to integrate and qualify for OX-D04.
