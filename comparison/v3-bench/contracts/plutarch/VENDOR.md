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
| Why not CHaP/Hackage | At this revision these versions are not published on CHaP (see the note formerly in `cabal.project`); `plutus-core`/`plutus-ledger-api`/`plutus-tx` 1.71.0.0 still come from CHaP at the pinned `index-state`. |

## Verification performed for this pin

- The pinned SHA resolves upstream (`GET /repos/Plutonomicon/plutarch-plutus/commits/84f02d5…` returns that commit), and its tree contains `plutarch.cabal`, `plutarch-ledger-api/`, `plutarch-orphanage/`, and `LICENSE`.
- A previously hand-vendored subset of this rev (cabal files + `LICENSE`, tests/docs omitted, since removed from the build) was compared byte-for-byte against the raw files at the pinned rev: `plutarch.cabal`, `plutarch-ledger-api/plutarch-ledger-api.cabal`, `plutarch-orphanage/plutarch-orphanage.cabal`, and `LICENSE` are all **identical** — i.e. the vendored copy carried no local patches. The only patch-shaped file upstream at this rev, `plutus-bytestring.patch`, is upstream's own and was not vendored or applied here.
- `build.sh` fails closed if the pinned SHA is absent from `cabal.project`, so the pin cannot drift silently.

To re-verify manually (network, ~seconds):

```bash
curl -fsSL https://api.github.com/repos/Plutonomicon/plutarch-plutus/commits/84f02d544c10d67084c8a0e304758ec8cfbc5dd7 | head -20
# or: git clone https://github.com/Plutonomicon/plutarch-plutus.git && git -C plutarch-plutus rev-parse 84f02d544c10d67084c8a0e304758ec8cfbc5dd7^{commit}
```
