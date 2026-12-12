{
  # Standalone Plutarch build for the v3-bench workloads.
  # Isolated from the repo root flake; GHC 9.8.4, plutus-core 1.71.0.0,
  # plutarch-plutus fetched by cabal from the pinned source-repository-package
  # tag in cabal.project (its packages are not on CHaP at this rev; see
  # VENDOR.md). Mirrors contracts/plinth's sub-flake shape.
  description = "v3-bench Plutarch validators";

  inputs = {
    haskell-nix = {
      url = "github:input-output-hk/haskell.nix";
      inputs.hackage.follows = "hackage";
    };
    nixpkgs.follows = "haskell-nix/nixpkgs";
    hackage = {
      url = "github:input-output-hk/hackage.nix";
      flake = false;
    };
    CHaP = {
      url = "github:IntersectMBO/cardano-haskell-packages?ref=repo";
      flake = false;
    };
    iohk-nix = {
      url = "github:input-output-hk/iohk-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = inputs: inputs.flake-utils.lib.eachSystem [ "aarch64-darwin" "x86_64-darwin" "x86_64-linux" "aarch64-linux" ] (system:
    let
      pkgs = import ./nix/pkgs.nix { inherit inputs system; };
      lib = pkgs.lib;
      project = import ./nix/project.nix { inherit inputs pkgs lib; };
      variant = project.projectVariants.ghc98;
      # Minimal shell: GHC + cabal only (no HLS/hlint/fourmolu, which would be built from source).
      shell = variant.shellFor {
        name = "plutarch-bench-ghc98";
        tools.cabal = "latest";
        buildInputs = [ pkgs.git pkgs.which pkgs.bash pkgs.curl pkgs.cacert pkgs.python3 pkgs.aiken ];
        withHoogle = false;
      };
    in {
      devShells.default = shell;
      devShells.ghc98 = shell;
    });

  nixConfig = {
    extra-substituters = [ "https://cache.iog.io" ];
    extra-trusted-public-keys = [ "hydra.iohk.io:f/Ea+s+dFdN+3Y/G+FDgSq+a5NEWhJGzdjvKNGv0/EQ=" ];
    allow-import-from-derivation = true;
    accept-flake-config = true;
  };
}
