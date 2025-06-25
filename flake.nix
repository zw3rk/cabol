{
  description = "CABOL - Cardano Business Oriented Language Compiler";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.05";
    flake-parts.url = "github:hercules-ci/flake-parts";
    gtd.url = "github:zw3rk/gtd";
    gtd.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs@{ self, nixpkgs, flake-parts, gtd, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      
      perSystem = { config, self', inputs', pkgs, system, ... }: {
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            # OCaml development tools
            ocaml
            opam
            dune_3
            ocamlPackages.findlib
            ocamlPackages.merlin
            ocamlPackages.ocp-indent
            ocamlPackages.utop
            
            # OCaml libraries for parsing
            ocamlPackages.menhir
            ocamlPackages.ppx_deriving
            ocamlPackages.ppx_sexp_conv
            ocamlPackages.sexplib
            
            # OCaml libraries for UPLC
            ocamlPackages.zarith
            
            # LSP and JSON-RPC libraries
            ocamlPackages.linol
            ocamlPackages.linol-lwt
            ocamlPackages.jsonrpc
            # lsp is included via linol
            ocamlPackages.yojson
            ocamlPackages.ppx_yojson_conv
            ocamlPackages.ppx_yojson_conv_lib
            ocamlPackages.logs
            ocamlPackages.fmt
            ocamlPackages.lwt
            
            # Testing libraries
            ocamlPackages.ounit2
            
            # Build tools
            gnumake
            
            # Version control
            git
            
            # Task management
            gtd.packages.${system}.default
            
            # Development utilities
            rlwrap
            entr
            jq
          ];

          shellHook = ''
            echo "CABOL Development Environment"
            echo "============================="
            echo "OCaml version: $(ocaml -version)"
            echo "Dune version: $(dune --version)"
            echo ""
            echo "Available tools:"
            echo "  - ocaml: OCaml interpreter"
            echo "  - dune: OCaml build system"
            echo "  - utop: Enhanced OCaml REPL"
            echo "  - gtd: Task management system"
            echo "  - make: Build automation"
            echo ""
            echo "Run 'make help' for available build targets"
          '';
        };
      };
    };
}
