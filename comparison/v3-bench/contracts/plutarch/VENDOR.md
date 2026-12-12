# Plutarch dependency pin (no vendored sources in this repo)

`cabal.project` fetches Plutarch with Cabal `source-repository-package`
entries pinned to one exact upstream commit. A clean checkout therefore
builds without any local `vendor/` tree; nothing upstream is copied into
this repository, and Cabal checks the fetched tree out under
`dist-newstyle/src/` from the pinned tag.

| Item | Value |
|---|---|
| Upstream | `https://github.com/Plutonomicon/plutarch-plutus.git` |
| Pinned rev | `84f02d544c10d67084c8a0e304758ec8cfbc5dd7` (full SHA, the `tag:` in all three entries) |
| Packages | `plutarch` 1.15.0 (repo root), `plutarch-ledger-api` 3.8.0 (`subdir: plutarch-ledger-api`), `plutarch-orphanage` 1.4.0 (`subdir: plutarch-orphanage`) |
| Licence | MIT — the `LICENSE` file at the pinned rev (Ardana Labs et al., 2021–2022). It travels with the fetched checkout; this repo's own `LICENSE.md` covers `plutarch-bench` only. |
| Nix tree hash | `07n97ji79rnxnjpbfq69q9hpff9k1b13d9gn4mgbpjghg8mza7gg` — the `--sha256:` comment in each `cabal.project` stanza. haskell.nix uses it to fetch the tree with sandboxed `fetchgit` (fixed-output, hash-checked) at plan time; without it the shell used an eval-time `builtins.fetchGit` (`WARNING: No sha256 found for source-repository-package … download may fail in restricted mode`), which pure/restricted evaluation refuses and no binary cache can substitute. Cabal ignores the comment line and checks out the same rev itself. Recompute with `nix-prefetch-git https://github.com/Plutonomicon/plutarch-plutus.git 84f02d5…` if the rev ever moves. |
| Why not CHaP/Hackage | At this revision these versions are not published on CHaP (see the note formerly in `cabal.project`); `plutus-core`/`plutus-ledger-api`/`plutus-tx` 1.71.0.0 still come from CHaP at the pinned `index-state`. |

## Verification performed for this pin

- The pinned SHA resolves upstream (`GET /repos/Plutonomicon/plutarch-plutus/commits/84f02d5…` returns that commit), and its tree contains `plutarch.cabal`, `plutarch-ledger-api/`, `plutarch-orphanage/`, and `LICENSE`.
- A previously hand-vendored subset of this rev (cabal files + `LICENSE`, tests/docs omitted, since removed from the build) was compared byte-for-byte against the raw files at the pinned rev: `plutarch.cabal`, `plutarch-ledger-api/plutarch-ledger-api.cabal`, `plutarch-orphanage/plutarch-orphanage.cabal`, and `LICENSE` are all **identical** — i.e. the vendored copy carried no local patches. The only patch-shaped file upstream at this rev, `plutus-bytestring.patch`, is upstream's own and was not vendored or applied here.
- `build.sh` fails closed if the pinned SHA is absent from `cabal.project`, so the pin cannot drift silently.
- Clean-copy shell check (follow-up to `792fc166a`): `nix develop --no-write-lock-file path:$PWD -c cabal build --dry-run -j1 exe:gen-uplc` in a copy with no `vendor/`, `dist-newstyle/` or `out/` evaluated and planned through haskell.nix (the pinned rev fetched and `plan-to-nix` built), but emitted the "No sha256 found for source-repository-package" warning with the exact `--sha256:` suggestion above and timed out (480s, host contended) while building shell packages — `cabal --dry-run` itself was not reached. Adding the `--sha256:` lines (the suggested hash, recomputed from the fetched tree) removes the eval-time fetch; `build.sh` and `test_run_bench.PlutarchPinTest` now fail closed if any stanza loses it.

To re-verify manually (network, ~seconds):

```bash
curl -fsSL https://api.github.com/repos/Plutonomicon/plutarch-plutus/commits/84f02d544c10d67084c8a0e304758ec8cfbc5dd7 | head -20
# or: git clone https://github.com/Plutonomicon/plutarch-plutus.git && git -C plutarch-plutus rev-parse 84f02d544c10d67084c8a0e304758ec8cfbc5dd7^{commit}
```
