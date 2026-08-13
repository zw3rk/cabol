## Verdict

FAIL. The cryptographic slice is correct, but one acceptance defect remains.

### Blocking issue

`test-sha256` is a non-file target but is absent from `.PHONY` (`Makefile:34,107`). `make -qp` confirms it is not phony. A same-named file could silently suppress the focused gate.

Precise fix: add `test-sha256` to the `.PHONY` declaration, amend the candidate, then rerun the bounded focused, backend, AdaBasic, install, flake, and whitespace gates.

### Review findings

- Commit `7caa26a97` changes exactly the nine allowed tracked paths. There is no frontend or Blaster drift, attribution trailer, remote branch, or `flake.lock` change.
- The public API is exactly:
  - `Cabol_common.Sha256.hex_string : string -> string`
  - `Cabol_common.Sha256.hex_bytes : bytes -> string`
- Both functions directly call `Digestif.SHA256`. There is no copied Midnight implementation, custom round logic, hashing subprocess, or process API.
- `digestif` is declared consistently in tracked `cabol.opam`, `src/common/dune`, and `flake.nix`. The candidate’s ignored `dune-project` fixture also declares it, and `dune build @install` leaves `cabol.opam` unchanged. The pinned Nix package resolves to Digestif 1.3.0.
- The vector tests are strong and independent. Empty, `abc`, and the two-block message match NIST data. The byte test exactly matches NIST CAVP `SHA256ShortMsg.rsp`:
  - `Len = 192`
  - `Msg = 47991301156d1d977c0338efbcad41004133aefbca6bcf7e`
  - `MD = feeb4b2b59fec8fdb1e55194a493d8c871757b5723675e93d3ac034b380b7fc9`
  
  The 24-byte OCaml literal is exact and includes both NUL and non-ASCII octets. Sources: [NIST CAVP SHA page](https://csrc.nist.gov/projects/cryptographic-algorithm-validation-program/secure-hashing), [official byte-oriented archive](https://csrc.nist.gov/CSRC/media/Projects/Cryptographic-Algorithm-Validation-Program/documents/shs/shabytetestvectors.zip).
- Lowercase 64-hex shape is checked for both APIs, and the binary test checks agreement between the bytes and string entry points.
- Independent reruns all passed:
  - `timeout 1200 nix develop -c make test-sha256` — exit 0, 3 test cases
  - `timeout 1200 nix develop -c dune build @install` — exit 0
  - `timeout 1200 nix develop -c make test-backend` — exit 0, 106 tests
  - `timeout 1200 nix develop -c make test-adabasic` — exit 0, suite and examples
  - `timeout 1200 nix flake check --no-build` — exit 0 on `aarch64-darwin`; other systems were explicitly omitted by Nix
  - `git show --check 7caa26a97` — exit 0
- The forensic Luna log sizes and SHA-256 values match the dossier. They record the requested model, high effort, worktree, TDD red failure, and bounded gates. The rejected source worktree does contain unrelated frontend Dune formatting drift; the clean reconstruction does not.
- The review dossier is still untracked and must be preserved separately before integration.
- The ignored-project boundary is real and accurately described. A clean archive cannot run Dune until the established `dune-project` fixture is supplied. The current main and AdaBasic fixtures do not yet contain `digestif`. Integration must synchronize that ignored fixture and reload the Nix environment before downstream gates. This is an environment step, not a reason to track `dune-project`.

FAIL — exact claim boundary: after the `.PHONY` fix, durable review preservation, fixture synchronization, and Nix reload, this slice supplies only the trusted shared host-side SHA-256 prerequisite. It removes the C-SHA blocker for AdaBasic A-P1 after A-P0 is separately accepted, and it can support later typed-receipt work. It does not implement or complete AdaBasic P1, any typed receipt, any public language route, any parity cell, or any change to the 0/16 matrix.
