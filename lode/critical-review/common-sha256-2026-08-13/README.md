# Common SHA-256 prerequisite — 2026-08-13

Status: amended candidate implemented, manager-tested, and independently
accepted by Sol after one reviewed repair. It is not yet controller-integrated
or pushed.

## Scope and provenance

- Controller branch: `audit/2026-06-17-findings`
- Initial Luna base: `c49ba19d84632fff2a4e11c3ba9083e6b9a30f6e`
- Clean reconstruction base: `4569b15bd`
- Candidate branch: `substrate/common-sha256-clean-20260813`
- Initial candidate commit: `7caa26a97` — Sol review 1 `FAIL`
- Amended candidate commit:
  `4025098d5948d373e8a45b2df46dbac320c61360` — Sol review 2 `PASS`
- Implementation model: `gpt-5.6-luna`, implementation mode, high effort
- Direct Codex session: `019ff9e8-8330-7f21-8d71-152a12255bc1`
- Outer command limit: 2,400 seconds
- Pushes: none

The normal Codex dispatcher was not used because its installed adapter still
passes an obsolete `--full-auto` option. The manager invoked the same requested
Luna model directly with `codex exec`, `KICKBACKS_TMUX=1`, the required PATH,
and the same outer limit.

The original Luna response and stderr remain in the forensic worktree at:

- `.manager-common-sha256/luna-stdout.log`: 569 bytes,
  SHA-256 `1934647cdd0d1c639c455bb81f8a279fa4bfac624cc31e7d46b69e7b6bffcb89`
- `.manager-common-sha256/luna-stderr.log`: 438,851 bytes,
  SHA-256 `02d522a4717eddcd9e6aee1f831ced1fc1fa3ce6e265e140341cfe5b9f87fa59`

The manager did not accept Luna's worktree directly. A repository-wide
`dune fmt` audit promoted unrelated frontend formatting changes and then failed
because `ocamlformat` was absent. That worktree was rejected as contaminated.
The manager reconstructed only the reviewed nine-path change in a fresh
worktree. No frontend change from the rejected lane is in the candidate.

The initial binary test value had been calculated during development with an
external tool. The manager replaced it with the published byte-oriented NIST
CAVP `SHA256ShortMsg.rsp` vector at `Len = 192`. Product code never invokes a
hashing subprocess and contains no SHA-256 primitive.

## Candidate boundary

The candidate adds only:

```text
Cabol_common.Sha256.hex_string : string -> string
Cabol_common.Sha256.hex_bytes  : bytes -> string
```

Both functions use `Digestif.SHA256`. `digestif` is present in the pinned Nix
package set. The tracked package declaration, Dune library dependency, and
development shell all name it. The repository's `dune-project` remains the
established manager-supplied ignored environment fixture; it is not claimed as
a tracked product artifact.

## Manager verification

All commands were run in the clean candidate worktree with hard limits:

- `timeout 1200 nix develop -c make test-sha256` — exit 0, 3 tests
- `timeout 1200 nix develop -c dune build @install` — exit 0
- `timeout 1200 nix develop -c make test-backend` — exit 0
- `timeout 1200 nix develop -c make test-adabasic` — exit 0
- `timeout 1200 nix flake check --no-build` — exit 0
- `git diff --check` — exit 0 before commit
- forbidden crypto/process scan of `src/common/sha256.{ml,mli}` — clean
- attribution-trailer scan — clean

The tests include the empty, `abc`, FIPS multi-block, and NIST CAVP binary
vectors plus lowercase/length checks for both APIs.

## Independent Sol reviews

- `sol-xhigh-review-1.md`: `FAIL`; 3,769 bytes; SHA-256
  `d0c20458c3942540d5d50e55567364b9a3fa9d000100a1f1b4c436db4ecfafd5`.
  The sole blocker was that the new non-file `test-sha256` target was not in
  Make's `.PHONY` database.
- `sol-xhigh-review-2.md`: `PASS`; 2,456 bytes; SHA-256
  `c31123d620dc8a5013d4fe7cbe81e44ae71f12445a21b2297c4dfc2fdace41c2`.
  The amendment adds only `test-sha256` to the existing `.PHONY` declaration;
  no other byte differs from the first candidate.

Sol independently reran the exact bounded focused, install, backend,
AdaBasic, and flake gates against the amended commit. All passed. `make -qp`
now confirms that `test-sha256` is genuinely phony. Both the base-to-candidate
whitespace check and the amended commit check pass, and the amended candidate
still changes exactly the same nine allowed tracked paths.

## Claim boundary

After controller integration, synchronization of the established ignored
`dune-project` fixture, and the required Nix environment reload, this commit
supplies only the trusted shared host-side SHA-256 prerequisite. It removes the
C-SHA blocker for AdaBasic A-P1 after A-P0 is separately accepted, and it can
support later typed-receipt work. It does not implement or complete AdaBasic
P1, any typed receipt, any public language route, any parity cell, or any
change to the 0/16 matrix.
