{ inputs, pkgs, lib }:

pkgs.haskell-nix.cabalProject' ({ config, pkgs, ... }: {
  name = "plutarch-bench";
  compiler-nix-name = lib.mkDefault "ghc98";
  src = lib.cleanSourceWith {
    src = ../.;
    filter = path: type:
      let b = baseNameOf path; in
      !(builtins.elem b [ "out" "dist-newstyle" "flake.nix" "flake.lock" "nix" ".git" ]);
  };
  flake.variants = {
    ghc98 = { };
  };
  inputMap = { "https://chap.intersectmbo.org/" = inputs.CHaP; };
  # plutarch / plutarch-ledger-api / plutarch-orphanage come from the pinned
  # source-repository-package entries in ../cabal.project (see ../VENDOR.md).
  # Each stanza carries a `--sha256:` fixed-output hash, so haskell.nix plans
  # the shell from a sandboxed fetchgit of the exact rev (checked hash,
  # substitutable, works in restricted/pure evaluation) instead of an
  # eval-time builtins.fetchGit; cabal then re-fetches the same rev itself
  # when build.sh runs in this shell. No vendored tree.
})
