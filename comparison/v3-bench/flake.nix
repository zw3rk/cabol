{
  description = "CABOL v3-bench: seven-compiler Plutus V3 benchmark (separate from the root flake)";

  # This flake is deliberately independent of the repository's root
  # flake.nix: it pins only what the benchmark needs. The nixpkgs rev and
  # the pluc rev below are the ones the root flake.lock pins, so the
  # evaluator is the same store path (see RESULTS.md).
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/9ba04bda9249d5d5e5238303c9755de5a49a79c5";
    pluc.url = "git+ssh://git@github.com/zw3rk/pluc-private?ref=refs/heads/master&rev=d35af1cca52894ca70a53b5a095fe9a1ded8cabd";
  };

  outputs = { self, nixpkgs, pluc }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});
    in {
      # nix develop path:comparison/v3-bench
      #   python3 comparison/v3-bench/run_bench.py --report
      devShells = forAll (system: pkgs: {
        default = pkgs.mkShell {
          name = "v3-bench";
          packages = [
            pkgs.aiken              # 1.1.17 in this nixpkgs
            pkgs.python3
            pluc.packages.${system}.pluc
          ];
          shellHook = ''
            echo "v3-bench shell: $(pluc --version | head -1), $(aiken --version)"
            echo "pluc: $(command -v pluc)"
            echo "CABOL-family compilers: run 'dune build' in the repo root (or pass --bin-dir to run_bench.py)."
          '';
        };
      });

      # Plinth (PlutusTx) cannot share this nixpkgs; its own flake lives in
      # contracts/plinth (see its README and BUILD_STATUS.txt).
    };
}
