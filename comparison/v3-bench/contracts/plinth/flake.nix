{
  # Standalone Plinth (PlutusTx plugin) build for the v3-bench workloads.
  # Isolated from the repo root flake; derived from IntersectMBO/plinth-template
  # (haskell.nix + CHaP, GHC 9.6.7, plutus 1.73). Inputs are pinned by flake.lock.
  description = "v3-bench Plinth validators";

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
      variant = project.projectVariants.ghc96;
      # Minimal shell: GHC + cabal only (no HLS/hlint/fourmolu, which would be built from source).
      shell = variant.shellFor {
        name = "plinth-bench-ghc96";
        tools.cabal = "latest";
        buildInputs = [ pkgs.git pkgs.which pkgs.bash pkgs.curl pkgs.cacert pkgs.python3 ];
        withHoogle = false;
      };
    in {
      devShells.default = shell;
      devShells.ghc96 = shell;
    });

  nixConfig = {
    extra-substituters = [ "https://cache.iog.io" ];
    extra-trusted-public-keys = [ "hydra.iohk.io:f/Ea+s+dFdN+3Y/G+FDgSq+a5NEWhJGzdjvKNGv0/EQ=" ];
    allow-import-from-derivation = true;
    accept-flake-config = true;
  };
}
