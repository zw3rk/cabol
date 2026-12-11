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
  # plutarch / plutarch-ledger-api / plutarch-orphanage are vendored local
  # packages (see ../vendor/plutarch-plutus/VENDORED.md, ../cabal.project);
  # a modules packages.<name>.src override is not registered with the
  # solver by plan-to-nix, so no module override is used here.
})
