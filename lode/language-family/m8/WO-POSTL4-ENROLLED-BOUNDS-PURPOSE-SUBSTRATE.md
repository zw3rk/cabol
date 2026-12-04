# WORK ORDER — controller / retained-route bounds and purpose substrate

**Owner:** controller substrate lane
**Planning base:** `0a9a9a4c3`; re-pin to the dispatch commit
**Approval:** `RB-01` in the consolidated post-L4 approval packet
**ACL (write only):** `src/backend`, `src/kernel`, `test/backend`,
`test/kernel`, `test/family`, family test scripts, and the root `Makefile` for
one focused self-documenting target
**Forbidden:** every frontend package and example tree; tracked publication
roots, maps, fingerprints, blueprints, canonical vectors, and cell evidence

## Goal

Create the single shared bound and ScriptInfo-purpose substrate that the four
frontend lanes will consume. This slice must be additive and independently
mergeable before any frontend migrates. It must not change an enrolled
artifact by itself.

The approved profile is exact:

```text
max_signatories = 8
max_outputs      = 8
max_inputs       = 64
max_policies     = 64
```

## RED commit

Add one focused controller test target and fail it against the planning base.
The RED must prove all of the following gaps without modifying an existing
expectation:

1. No single installed backend value currently owns all four approved limits.
2. The strict shared signer route rejects no `S+1` over-bound tail after an
   early match because that route does not exist yet.
3. The strict shared output, input, and outer-policy seams likewise lack the
   exact `N`, `N+1`-late, and early-success-plus-over-bound-tail contracts.
4. No shared canonical catalogue enumerates all six Plutus V3 ScriptInfo
   purposes with their exact tags and arities.
5. A mutation self-check demonstrates that each new assertion fails when its
   strict bound or expected tag/arity is weakened.

The RED test may use `Residual_sc_fragment` directly. It must execute emitted
UPLC for every dynamic assertion; host/reference-only checks do not count.
Commit the coherent failing boundary before implementation.

## GREEN commit

### One installed bound profile

Add one small installed backend module or sealed value with an explicit
record type and the four exact positive limits above. Keep construction
validated. No environment variable, CLI flag, source spelling, or mutable
override may change the enrolled profile.

This is the only source of the four enrolled constants. Frontend work orders
must reference it instead of copying integer literals.

### Strict additive route seams

Add strict bounded entrypoints alongside the existing compatibility/teaching
helpers. Do not change existing call syntax in this substrate-only commit.
The strict entrypoints must require the tracked profile (or required positive
members derived from it) and must thread:

- `max_signatories` to complete-list signer membership and threshold walks;
- `max_outputs` to FC05 Claim payment folds;
- `max_inputs` to FC04 authority-input walks;
- `max_policies` to FC04 outer mint-policy walks.

The old optional/unbounded helpers may remain for teaching and compatibility,
but mark their contract clearly. The later frontend lanes must prove that no
enrolled route calls them. Do not silently make a missing maximum mean the
enrolled default.

### Canonical purpose catalogue

Expose or test one typed catalogue derived from
`Cabol_kernel.Script_context.Layout`, not a second handwritten decoder:

| Purpose | Tag | Arity |
|---|---:|---:|
| Minting | 0 | 1 |
| Spending | 1 | 2 |
| Rewarding | 2 | 1 |
| Certifying | 3 | 2 |
| Voting | 4 | 1 |
| Proposing | 5 | 2 |

Tests must construct all six canonical ScriptInfo values and show that each
purpose gate accepts only its selected purpose and rejects the other five in
emitted UPLC.

### Exact dynamic boundary matrix

For each variable-length walk, execute these three cases against the same
emitted UPLC artifact:

- `N`: the needed item is at position `N`; accept.
- `N+1-late`: the needed item is only at position `N+1`; reject.
- `over-bound-tail`: the semantic condition succeeds in the prefix, followed
  by unrelated elements past `N`; reject.

Use `S=8`, `O=8`, `I=64`, and `P=64`. For the outer policy test, preserve the
current-policy inner map's exact-singleton rule. Add the FC05 noninterference
case: a valid Cancel-like signer condition with nine unrelated outputs must
accept because that branch does not walk outputs.

## Compatibility and API evidence

This work order approves an additive pre-v1 installed backend API and the
resulting one-time rebuild boundary. It does not approve removal or signature
changes of current entries.

The handoff must contain:

- base/head SHA and exact ACL diff;
- old/new installed backend module inventory;
- `ocamlc -i` diff for every changed inferred interface and exact `.mli` diff;
- a source client that uses the new profile and strict seams;
- an old-surface source client that still compiles unchanged;
- exact RED reproduction at the RED commit and GREEN proof at the head;
- `git diff --check` and a clean worktree.

## Required gates

Use one bounded Nix invocation where practical. Prefer the new Make target
for the focused RED/GREEN matrix.

```sh
timeout 1200 nix develop -c make test-enrolled-route-bounds-substrate
timeout 1200 nix develop -c make test-backend
timeout 1200 nix develop -c make test-kernel
timeout 1200 nix develop -c dune build @install
timeout 600 nix develop -c bash scripts/test/family/test_common_findlib_link.sh
timeout 1800 nix develop -c make test-family-l4-route-runner
timeout 1800 nix develop -c make test-family-l4-public-compile
timeout 1800 nix develop -c make test-family-portfolio
timeout 1800 nix develop -c make test-family-native-identity
git diff --check
git status --short
```

The four portfolio gates are baseline-comparison gates in this substrate-only
lane: no retained artifact is expected to change yet. Record any pre-existing
failure exactly; do not edit frontend expectations.

## Review boundary

After the full work order is complete, a different cleared GPT-5.6-sol xhigh
reviewer must inspect the exact candidate head. The implementer cannot sign
its own result. Do not compose this slice or dispatch frontend GREENs before
that review approves it.
