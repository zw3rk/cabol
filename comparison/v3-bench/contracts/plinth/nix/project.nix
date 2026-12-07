{ inputs, pkgs, lib }:

pkgs.haskell-nix.cabalProject' ({ config, pkgs, ... }: {
  name = "plinth-bench";
  compiler-nix-name = lib.mkDefault "ghc967";
  src = lib.cleanSourceWith {
    src = ../.;
    filter = path: type:
      let b = baseNameOf path; in
      !(builtins.elem b [ "out" "dist-newstyle" "flake.nix" "flake.lock" "nix" ".git" ]);
  };
  flake.variants = {
    ghc96 = { };
  };
  inputMap = { "https://chap.intersectmbo.org/" = inputs.CHaP; };
  modules = [{ packages = { }; }];
})
