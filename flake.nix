{
  description = "CABOL - Cardano Business Oriented Language Compiler";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.05";
    flake-parts.url = "github:hercules-ci/flake-parts";
    pluc.url = "git+ssh://git@github.com/zw3rk/pluc-private";
    plutus-core-blaster = {
      url = "github:input-output-hk/PlutusCoreBlaster/0cc9b4604afc33eb3df9c1d44faeeadf63044869";
      flake = false;
    };
    cardano-ledger-api-blaster = {
      url = "github:input-output-hk/CardanoLedgerApiBlaster/577e3eb03b5be09354cfdb1c0d0c12e9e16541a0";
      flake = false;
    };
    lean-blaster = {
      url = "github:input-output-hk/Lean-blaster/402f6d22c1fc42e6e26255faac77e15b2450e4ab";
      flake = false;
    };
  };

  outputs = inputs@{ self, nixpkgs, flake-parts, pluc, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];

      perSystem = { config, self', inputs', pkgs, system, ... }: {
        checks.blaster-requirements = pkgs.runCommand "cabol-blaster-requirements" {
          nativeBuildInputs = with pkgs; [
            elan
            git
            gnumake
            cvc5
            z3
          ];
        } ''
          command -v elan >/dev/null
          command -v lake >/dev/null
          command -v git >/dev/null
          command -v make >/dev/null
          command -v cvc5 >/dev/null
          command -v z3 >/dev/null
          mkdir -p "$out"
          touch "$out/ok"
        '';

        checks.blaster-source-pins = pkgs.runCommand "cabol-blaster-source-pins" {
          nativeBuildInputs = with pkgs; [
            jq
          ];
        } ''
          grep -q "0cc9b4604afc33eb3df9c1d44faeeadf63044869" ${./src/blaster_gen.ml}
          grep -q "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0" ${./src/blaster_gen.ml}
          grep -q "402f6d22c1fc42e6e26255faac77e15b2450e4ab" ${./src/blaster_gen.ml}
          jq -e '
            .nodes."plutus-core-blaster".locked.rev == "0cc9b4604afc33eb3df9c1d44faeeadf63044869" and
            .nodes."cardano-ledger-api-blaster".locked.rev == "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0" and
            .nodes."lean-blaster".locked.rev == "402f6d22c1fc42e6e26255faac77e15b2450e4ab"
          ' ${./flake.lock} >/dev/null
          mkdir -p "$out"
          touch "$out/ok"
        '';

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
            ocamlPackages.qcheck
            ocamlPackages.qcheck-ounit
            
            # Plutus VM (for testing UPLC output)
            pluc.packages.${system}.pluc

            # Build tools
            gnumake
            elan
            cvc5
            z3

            # Version control
            git

            # Development utilities
            rlwrap
            entr
            jq

            # Crypto tooling for pluc-fixture signature generation.
            # PyNaCl is libsodium's bindings — gives us ed25519 sign
            # for the oracle_feed positive-path test (#122) and
            # other ed25519 use cases. coincurve covers secp256k1
            # (Phase 4 Wormhole VAA verifier fixtures). py-ecc is
            # the Ethereum-Foundation Python implementation of
            # BLS12-381 + the eth2 BLS aggregate-signature scheme;
            # it unblocks the Phase 7 v2 Groth16-style verifier
            # test vectors and BLS aggregate-sig demos.
            (python3.withPackages (ps: with ps; [
              pynacl
              coincurve
              cryptography
              py-ecc
            ]))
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
            echo "  - make: Build automation"
            echo "  - elan/lake: Lean toolchain manager for Blaster verification"
            echo "  - cvc5/z3: SMT solvers for Blaster/Lean proof backends"
            echo "  - python3 (+ pynacl, coincurve, cryptography, py-ecc): test-fixture signing"
            echo ""
            echo "Run 'make help' for available build targets"
          '';
        };
      };
    };
}
