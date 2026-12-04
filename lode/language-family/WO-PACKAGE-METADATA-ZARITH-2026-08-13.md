# Work order: reconcile the Zarith package dependency

Date: 2026-08-13
Base: `ec8d181899ddd4e985bdad5f97d6038c64a6cff8`
Branch: `substrate/package-metadata-zarith-20260813`
Worktree: `/Users/angerman/Projects/zw3rk/cabol-package-metadata-zarith-20260813`

## Purpose

Repair the pre-existing tracked package-metadata omission identified by the
accepted S-Z review. Public installed CABOL libraries use and expose `Z.t`, and
their Dune stanzas directly depend on `zarith`, but tracked `cabol.opam` does
not declare `zarith`. `digestif` is already integrated and must remain present.

The established ignored `dune-project` is an environment fixture. It must be
updated locally to declare `zarith` so Dune can regenerate and compare the
tracked package metadata, but it must not be force-added or committed.

## Frozen write ACL

- `cabol.opam`
- this work-order/evidence file
- ignored local `dune-project`, as a test fixture only

Do not change frontend, Blaster, product source, tests, Makefiles, Nix files,
locks, or any other tracked path. Do not add other package dependencies unless
the repository proves that one is a direct missing dependency of an installed
public CABOL library and the manager explicitly expands this work order. No
such expansion is expected.

## Implementation

Use TDD:

1. Show that the public library Dune graph directly names `zarith` while
   `cabol.opam` and the ignored package declaration omit it.
2. Add `zarith` to the ignored `dune-project` package dependencies.
3. Regenerate `cabol.opam` with Dune, or make the exact corresponding tracked
   one-line metadata repair and prove regeneration is byte-stable.
4. Keep `digestif` unchanged. Do not reorder or rewrite unrelated metadata.

## Acceptance gates

Run every command with the stated outer limit and preserve exact outcomes:

- `timeout 300 nix develop -c dune build @install`
- rerun package generation/build and prove `git diff --exit-code -- cabol.opam`
  after the accepted one-line change is staged or committed
- `timeout 1200 nix develop -c make test-backend`
- `timeout 1200 nix develop -c make test-pascard`
- `timeout 1200 nix develop -c make test-adabasic`
- `timeout 1200 nix develop -c make test-karda`
- `timeout 1200 nix develop -c make test-cardalog`
- `timeout 1200 nix flake check --no-build`
- if practical, prove package resolution/build in a clean environment that
  does not rely on ambient Zarith; otherwise record the exact limitation
- `git diff --check`
- ACL, attribution-trailer, and prohibited-path scans

The manager must independently inspect the complete Luna diff and rerun the
material gates. Luna output and exit status are not acceptance. Do not push.

## Claim boundary

An accepted candidate establishes only that tracked `cabol.opam` and the
established ignored package fixture declare the direct `zarith` dependency
already required by installed CABOL libraries. It does not change compiler
semantics, complete a language prerequisite, promote a sample cell, change the
0/16 parity matrix, or resolve any unrelated packaging debt.

## Execution evidence

Implemented by Luna, then independently reviewed by the manager in this
worktree.

### Implementation provenance

- Model: `gpt-5.6-luna`, implementation mode, high effort.
- Direct Codex session: `019ffa19-e3ec-7c53-a60b-c5f5e5de4a3f`.
- Outer Luna command limit: 2,400 seconds; exit 0.
- Luna candidate commit: `bf2d78e7e414c43f73905b915102a4c772af7f2c`.
- The manager inspected the complete candidate diff and did not accept the
  model exit status as evidence by itself.

### Initial proof

- Base and `HEAD`: `ec8d181899ddd4e985bdad5f97d6038c64a6cff8`.
- The installed public-library Dune graph directly names `zarith` in
  `src/cps/dune`, `src/uplc/dune`, `src/kernel/dune`, `src/backend/dune`,
  `src/adabasic/dune`, `src/pascard/dune`, `src/cardalog/dune`, and
  `src/midnight/dune`.
- Before the change, ignored `dune-project` declared `digestif` but not
  `zarith`, and tracked `cabol.opam` likewise declared `digestif` but not
  `zarith`.
- `dune-project` is ignored by `.gitignore`; `git ls-files --stage
  dune-project` returned no entry.

### Change and metadata regeneration

- Added `zarith` to ignored `dune-project` immediately after `digestif`.
- Ran `timeout 300 nix develop -c dune build @install`: exit 0. Dune emitted
  only pre-existing Menhir conflict/unused-token warnings.
- Dune generated exactly one tracked metadata insertion: `"zarith"` after
  `"digestif"` in `cabol.opam`; no unrelated metadata was reordered.
- Staged `cabol.opam`, reran `timeout 300 nix develop -c dune build @install`:
  exit 0.
- Reran `git diff --exit-code -- cabol.opam`: exit 0, proving regeneration is
  byte-stable relative to the staged one-line repair.
- Ran `timeout 300 nix develop -c opam lint cabol.opam`: exit 0 (`Passed.`).

### Acceptance gates

All commands below were run with the required outer timeout and exited 0:

- `timeout 1200 nix develop -c make test-backend`
- `timeout 1200 nix develop -c make test-pascard`
- `timeout 1200 nix develop -c make test-adabasic`
- `timeout 1200 nix develop -c make test-karda`
- `timeout 1200 nix develop -c make test-cardalog`
- `timeout 1200 nix flake check --no-build` (`all checks passed!`)
- `git diff --check`
- `git diff --cached --check`

The test commands reported `OK` for every executed test group. Their output
also contained existing fixture/cost notes and compiler warnings; none caused
failure.

The manager independently reran these material gates against the committed
candidate. Each command again exited 0:

- `timeout 300 nix develop -c dune build @install`
- `timeout 300 nix develop -c opam lint cabol.opam`
- `timeout 1200 nix develop -c make test-backend`
- `timeout 1200 nix develop -c make test-pascard`
- `timeout 1200 nix develop -c make test-adabasic`
- `timeout 1200 nix develop -c make test-karda`
- `timeout 1200 nix develop -c make test-cardalog`
- `timeout 1200 nix flake check --no-build`

### Isolated package resolution/build

- In a fresh temporary opam root and switch, with no installed package
  dependencies, `opam install . --dry-run --confirm-level=unsafe-yes` exited 0
  and selected `zarith 1.14 [required by cabol]`, together with the other
  declared package dependencies.
- An actual build was attempted with
  `timeout 1200 nix develop -c sh -c 'unset OCAMLPATH OCAMLFIND_DESTDIR;
  OPAMROOT=/tmp/cabol-opam-zarith.k6Df10 opam install .
  --confirm-level=unsafe-yes'`. It exited 31 while compiling
  `conf-pkg-config.5`: `"pkg-config": command not found`. The clean build is
  therefore not claimed; package resolution itself succeeded and the exact
  limitation is the missing clean-environment tool.

### Scope and provenance scans

- Final allowed diff contains only `cabol.opam` and this work-order/evidence
  file.
- Ignored `dune-project` is the only ignored path changed and remains
  untracked.
- No agent attribution trailers were added.
- No frontend, Blaster, product source, test, Makefile, Nix, lock, or other
  prohibited path changed.
- No push was performed.

### Claim boundary

This candidate establishes only that tracked `cabol.opam` and the established
ignored package fixture declare the direct `zarith` dependency already
required by installed CABOL libraries. It does not change compiler semantics,
complete a language prerequisite, promote a sample cell, change the 0/16
parity matrix, or resolve unrelated packaging debt.
