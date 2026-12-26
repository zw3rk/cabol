{
  description = "CABOL - Cardano Business Oriented Language Compiler";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.05";
    flake-parts.url = "github:hercules-ci/flake-parts";
    pluc.url = "git+ssh://git@github.com/zw3rk/pluc-private";
    # Pinned Lean toolchain (v4.24.0) for the Tier-2 nix dependency build.
    # nixpkgs only ships Lean 4.30; the Blaster deps require 4.24.0 and oleans
    # are version-locked, so we source the exact toolchain via lean4-nix.
    lean4-nix.url = "github:lenianiva/lean4-nix";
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
    # nixos-25.05 currently ships z3 4.15.0, while Blaster requires
    # z3 >= 4.15.2 for theorem proving. Keep this input narrow: only the
    # proof-runner z3 binary comes from here.
    nixpkgs-z3.url = "github:nixos/nixpkgs/567a49d1913ce81ac6e9582e3553dd90a955875f";
    # Keep the edition-2024 proof adapter on the Rust MSRV required by its
    # locked dependency graph, without changing the default shell's compiler.
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ self, nixpkgs, flake-parts, pluc, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];

      perSystem = { config, self', inputs', pkgs, system, ... }:
      let
        # Lean v4.24.0 toolchain (lean + lake) sourced via lean4-nix. nixpkgs
        # only ships 4.30; the Blaster deps require 4.24.0 and oleans are
        # version-locked. We use this SAME toolchain to build the deps here
        # AND to consume them in the harness (run_blaster_manifest.sh honours
        # a LAKE override), so the built oleans are reused, not rebuilt.
        # tags."v4.24.0" is { lean = <build-from-source overlay>; lean-bin =
        # <official-release-binary overlay> }. We use lean-bin: it fetches the
        # SAME release binaries elan downloads, so the resulting oleans are
        # bit-compatible and the harness (on elan or this toolchain) reuses
        # them rather than rebuilding.
        leanPkgs = import nixpkgs {
          inherit system;
          overlays = [
            inputs.lean4-nix.tags."v4.24.0".lean-bin
            # The prebuilt darwin lean dylibs lack headerpad, so nixpkgs'
            # fix-darwin-dylib-names hook fails (install_name_tool can't grow
            # the load commands). The dylibs already load via @rpath, so the
            # rewrite is unnecessary — skip fixup on the toolchain components.
            (final: prev: {
              lean = prev.lean // {
                lean = prev.lean.lean.overrideAttrs (_: { dontFixup = true; });
                lake = prev.lean.lake.overrideAttrs (_: { dontFixup = true; });
                lean-all = prev.lean.lean-all.overrideAttrs (_: { dontFixup = true; });
              };
            })
          ];
        };
        leanToolchain = leanPkgs.lean.lean-all;
        solverPkgs = import inputs.nixpkgs-z3 { inherit system; };
        proofZ3 = solverPkgs.z3;
        rustPkgs = import nixpkgs {
          inherit system;
          overlays = [ inputs.rust-overlay.overlays.default ];
        };
        midnightProofRust = rustPkgs.rust-bin.stable."1.95.0".minimal;

        # A minimal path-dep workspace: the three pinned source inputs vendored
        # as path requires (git requires can't resolve offline in the nix
        # sandbox — Lake re-clones them), plus a probe lib that imports all
        # three so `lake build` compiles the whole dependency closure.
        # Requires MUST be leaf-first (Blaster -> PlutusCore ->
        # CardanoLedgerApi). Lake resolves depth-first, so a dependency must be
        # registered (as a path dep) BEFORE any package whose lakefile has a
        # nested `require <it> from git` — otherwise lake tries to fetch that
        # git rev, which hangs in the no-network nix sandbox. Leaf-first order
        # makes every nested git require dedup to an already-registered path dep.
        blasterDepsLakefile = builtins.toFile "lakefile.lean" ''
          import Lake
          open Lake DSL
          package «cabol_blaster_deps» where
          require Blaster from "vendor/Blaster"
          require PlutusCore from "vendor/PlutusCore"
          require «CardanoLedgerApi» from "vendor/CardanoLedgerApi"
          @[default_target] lean_lib «DepsProbe» where
        '';
        blasterDepsProbe = builtins.toFile "Basic.lean" ''
          import CardanoLedgerApi
          import PlutusCore
          import Blaster
        '';
        # Pre-resolved all-path manifest (generated by `lake update` on the
        # path-dep workspace). Baking it in means lake reads it and SKIPS
        # resolution entirely — no "creating manifest from scratch", hence no
        # git fetch and no reservoir-registry lookup, both of which would hang
        # in the no-network nix sandbox.
        blasterDepsManifest = builtins.toFile "lake-manifest.json" ''
          {"version": "1.1.0",
           "packagesDir": ".lake/packages",
           "packages":
           [{"type": "path", "scope": "", "name": "CardanoLedgerApi",
             "manifestFile": "lake-manifest.json", "inherited": false,
             "dir": "vendor/CardanoLedgerApi", "configFile": "lakefile.lean"},
            {"type": "path", "scope": "", "name": "PlutusCore",
             "manifestFile": "lake-manifest.json", "inherited": false,
             "dir": "vendor/PlutusCore", "configFile": "lakefile.lean"},
            {"type": "path", "scope": "", "name": "Blaster",
             "manifestFile": "lake-manifest.json", "inherited": false,
             "dir": "vendor/Blaster", "configFile": "lakefile.lean"}],
           "name": "cabol_blaster_deps",
           "lakeDir": ".lake"}
        '';
      in {
        # Tier-2: build the Blaster Lean dependency closure (PlutusCore +
        # CardanoLedgerApi + Blaster) once, in the nix store, content-addressed
        # by {3 source revs, toolchain}. Consumed by the harness via
        # BLASTER_NIX_DEPS to skip the ~34-min per-machine local dep build.
        packages.blaster-lean-deps = pkgs.stdenv.mkDerivation {
          pname = "cabol-blaster-lean-deps";
          version = "v4.24.0";
          dontUnpack = true;
          nativeBuildInputs = [ leanToolchain pkgs.coreutils pkgs.patch ];
          # Pure offline build: sources come from the pinned flake inputs.
          buildPhase = ''
            runHook preBuild
            export HOME="$TMPDIR/home"; mkdir -p "$HOME"
            mkdir -p ws/vendor
            cp -R ${inputs.lean-blaster}             ws/vendor/Blaster
            cp -R ${inputs.plutus-core-blaster}      ws/vendor/PlutusCore
            cp -R ${inputs.cardano-ledger-api-blaster} ws/vendor/CardanoLedgerApi
            chmod -R u+w ws/vendor
            # Keep the named CEK API used by our preparation proofs.
            (cd ws/vendor/PlutusCore && patch -p1 < ${./scripts/blaster_pv11.patch})
            (cd ws/vendor/CardanoLedgerApi && patch -p1 < ${./scripts/blaster_txout_pv11.patch})
            for d in Blaster PlutusCore CardanoLedgerApi; do
              rm -rf "ws/vendor/$d/.lake" "ws/vendor/$d/.git"
            done
            # Rewrite the deps' OWN nested `require X from git` lines to sibling
            # path requires. Lake resolves manifests depth-first and would try
            # to FETCH those git revs while "creating the manifest from
            # scratch" — which hangs in the no-network nix sandbox. With every
            # require (root + nested) pointing at a vendored path, resolution is
            # fully offline. The vendor dirs are siblings, so ../<Name>.
            for f in PlutusCore CardanoLedgerApi; do
              lf="ws/vendor/$f/lakefile.lean"
              sed -e 's#require Blaster from git.*#require Blaster from "../Blaster"#' \
                  -e 's#require PlutusCore from git.*#require PlutusCore from "../PlutusCore"#' \
                  "$lf" > "$lf.tmp" && mv "$lf.tmp" "$lf"
            done
            cp ${blasterDepsLakefile} ws/lakefile.lean
            cp ${blasterDepsManifest} ws/lake-manifest.json
            mkdir -p ws/DepsProbe
            cp ${blasterDepsProbe} ws/DepsProbe/Basic.lean
            printf 'import DepsProbe.Basic\n' > ws/DepsProbe.lean
            printf 'leanprover/lean4:v4.24.0\n' > ws/lean-toolchain
            cd ws
            lake build Blaster PlutusCore CardanoLedgerApi
            runHook postBuild
          '';
          installPhase = ''
            runHook preInstall
            mkdir -p "$out"
            cp -R lakefile.lean lean-toolchain vendor "$out/"
            [ -f lake-manifest.json ] && cp lake-manifest.json "$out/" || true
            runHook postInstall
          '';
        };

        # The matching toolchain, so the harness can consume the deps above
        # with the exact lake/lean they were built with (LAKE override).
        packages.blaster-lean-toolchain = leanToolchain;

        # Direct compilation needs ZKIR key generation, without Compact.
        packages.midnight-tools = pkgs.callPackage ./nix/midnight-tools.nix {};
        packages.midnight-runtime = pkgs.callPackage ./nix/midnight-runtime.nix {};
        packages.cabol = pkgs.callPackage ./nix/cabol.nix {
          midnightTools = config.packages.midnight-tools;
          midnightRuntime = config.packages.midnight-runtime;
        };
        packages.default = config.packages.cabol;
        # Standalone static/portable release binaries (no wrapProgram, no
        # pluc input): `nix build --override-input pluc path:./nix/no-pluc
        # .#cabol-static` works on runners without pluc-private SSH access.
        packages.cabol-static = pkgs.callPackage ./nix/cabol-static.nix { };
        packages.release-tarball = pkgs.callPackage ./nix/release-tarball.nix {
          cabolStatic = config.packages.cabol-static;
        };
        # The unified thirteen-compiler release package: bin/ holds cabol,
        # pascard, adabasic, cardalog, karda, cardaql, uplcc, spada,
        # forthano, lamada, linada, adatalk and objuplc plus cabol-lsp/cabol-dap
        # (all built --profile release). The five original compilers carry
        # the Midnight wrapper env (the symlink views below inherit it
        # from packages.cabol).
        packages.compilers = config.packages.cabol;
        # Single-binary views over the unified package, so each compiler
        # is individually installable/runnable without rebuilding. These
        # are symlinks into packages.cabol, not separate builds.
        packages.pascard = pkgs.runCommand "pascard-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/pascard" "$out/bin/pascard"
        '';
        packages.karda = pkgs.runCommand "karda-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/karda" "$out/bin/karda"
        '';
        packages.cardalog = pkgs.runCommand "cardalog-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/cardalog" "$out/bin/cardalog"
        '';
        packages.adabasic = pkgs.runCommand "adabasic-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/adabasic" "$out/bin/adabasic"
        '';
        apps.cabol = {
          type = "app";
          program = "${config.packages.cabol}/bin/cabol";
        };
        apps.pascard = {
          type = "app";
          program = "${config.packages.pascard}/bin/pascard";
        };
        apps.karda = {
          type = "app";
          program = "${config.packages.karda}/bin/karda";
        };
        apps.cardalog = {
          type = "app";
          program = "${config.packages.cardalog}/bin/cardalog";
        };
        apps.adabasic = {
          type = "app";
          program = "${config.packages.adabasic}/bin/adabasic";
        };
        packages.cardaql = pkgs.runCommand "cardaql-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/cardaql" "$out/bin/cardaql"
        '';
        packages.uplcc = pkgs.runCommand "uplcc-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/uplcc" "$out/bin/uplcc"
        '';
        packages.spada = pkgs.runCommand "spada-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/spada" "$out/bin/spada"
        '';
        packages.forthano = pkgs.runCommand "forthano-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/forthano" "$out/bin/forthano"
        '';
        packages.lamada = pkgs.runCommand "lamada-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/lamada" "$out/bin/lamada"
        '';
        packages.linada = pkgs.runCommand "linada-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/linada" "$out/bin/linada"
        '';
        packages.adatalk = pkgs.runCommand "adatalk-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/adatalk" "$out/bin/adatalk"
        '';
        packages.objuplc = pkgs.runCommand "objuplc-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/objuplc" "$out/bin/objuplc"
        '';
        packages.cabol-lsp = pkgs.runCommand "cabol-lsp-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/cabol-lsp" "$out/bin/cabol-lsp"
        '';
        packages.cabol-dap = pkgs.runCommand "cabol-dap-0.9.2-midnight-product" {} ''
          mkdir -p "$out/bin"
          ln -s "${config.packages.cabol}/bin/cabol-dap" "$out/bin/cabol-dap"
        '';
        apps.compilers = config.apps.cabol;
        apps.cardaql = {
          type = "app";
          program = "${config.packages.cardaql}/bin/cardaql";
        };
        apps.uplcc = {
          type = "app";
          program = "${config.packages.uplcc}/bin/uplcc";
        };
        apps.spada = {
          type = "app";
          program = "${config.packages.spada}/bin/spada";
        };
        apps.forthano = {
          type = "app";
          program = "${config.packages.forthano}/bin/forthano";
        };
        apps.lamada = {
          type = "app";
          program = "${config.packages.lamada}/bin/lamada";
        };
        apps.linada = {
          type = "app";
          program = "${config.packages.linada}/bin/linada";
        };
        apps.adatalk = {
          type = "app";
          program = "${config.packages.adatalk}/bin/adatalk";
        };
        apps.objuplc = {
          type = "app";
          program = "${config.packages.objuplc}/bin/objuplc";
        };
        apps.cabol-lsp = {
          type = "app";
          program = "${config.packages.cabol-lsp}/bin/cabol-lsp";
        };
        apps.cabol-dap = {
          type = "app";
          program = "${config.packages.cabol-dap}/bin/cabol-dap";
        };
        apps.default = config.apps.cabol;

        # The proof runner also needs the SMT solvers on PATH. Keep a single
        # store-backed tool surface for the nix proof targets so they do not
        # accidentally depend on ambient z3/cvc5 installs.
        packages.blaster-proof-tools = pkgs.symlinkJoin {
          name = "cabol-blaster-proof-tools";
          paths = with pkgs; [
            leanToolchain
            proofZ3
            cvc5
            git
            coreutils
          ];
        };

        checks.blaster-requirements = pkgs.runCommand "cabol-blaster-requirements" {
          nativeBuildInputs = with pkgs; [
            elan
            git
            gnumake
            cvc5
            proofZ3
          ];
        } ''
          command -v elan >/dev/null
          command -v lake >/dev/null
          command -v git >/dev/null
          command -v make >/dev/null
          command -v cvc5 >/dev/null
          command -v z3 >/dev/null
          z3_version="$(z3 -version | awk '{print $3}')"
          z3_major="''${z3_version%%.*}"
          z3_rest="''${z3_version#*.}"
          z3_minor="''${z3_rest%%.*}"
          z3_patch="''${z3_rest#*.}"
          z3_patch="''${z3_patch%%[^0-9]*}"
          if [ "$z3_major" -lt 4 ] || \
             { [ "$z3_major" -eq 4 ] && [ "$z3_minor" -lt 15 ]; } || \
             { [ "$z3_major" -eq 4 ] && [ "$z3_minor" -eq 15 ] && [ "$z3_patch" -lt 2 ]; }; then
            echo "z3 $z3_version is older than Blaster's required 4.15.2" >&2
            exit 1
          fi
          mkdir -p "$out"
          touch "$out/ok"
        '';

        checks.blaster-source-pins = pkgs.runCommand "cabol-blaster-source-pins" {
          nativeBuildInputs = with pkgs; [
            jq
          ];
        } ''
          grep -q "0cc9b4604afc33eb3df9c1d44faeeadf63044869" ${./src/blaster_scaffold_internal.ml}
          grep -q "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0" ${./src/blaster_scaffold_internal.ml}
          grep -q "402f6d22c1fc42e6e26255faac77e15b2450e4ab" ${./src/blaster_scaffold_internal.ml}
          jq -e '
            .nodes."plutus-core-blaster".locked.rev == "0cc9b4604afc33eb3df9c1d44faeeadf63044869" and
            .nodes."cardano-ledger-api-blaster".locked.rev == "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0" and
            .nodes."lean-blaster".locked.rev == "402f6d22c1fc42e6e26255faac77e15b2450e4ab"
          ' ${./flake.lock} >/dev/null
          mkdir -p "$out"
          touch "$out/ok"
        '';

        devShells.default = pkgs.mkShell {
          # Null-tolerant: with the hermetic no-pluc stub
          # (--override-input pluc path:./nix/no-pluc) the private pluc
          # package is absent, and the shell still evaluates for the
          # static-release build. Nulls are filtered, never installed.
          buildInputs = builtins.filter (x: x != null) (with pkgs; [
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
            ocamlPackages.digestif
            ocamlPackages.zarith
            # Wave 2 Part B: established crypto libraries for the in-tree
            # reference evaluator (eval_reference) — BLS12-381 (blst),
            # Ed25519 (HACL* via hacl-star), and secp256k1 (Bitcoin Core
            # libsecp256k1 0.6.0 built static-only, for ECDSA + BIP-340
            # Schnorr through the thin stubs in src/backend). The static
            # variant keeps the portable-release binaries free of dylib
            # /nix/store references; its include/lib paths are exported
            # to dune via CABOL_SECP256K1_INCLUDE/LIB in the shellHook.
            ocamlPackages.bls12-381
            ocamlPackages.hacl-star
            (secp256k1.overrideAttrs (_: {
              configureFlags = [ "--enable-benchmark=no" "--disable-shared" "--enable-static" ];
            }))
            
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
            
            # Plutus VM (for testing UPLC output; absent under the
            # hermetic no-pluc stub, filtered above)
            (pluc.packages.${system}.pluc or null)

            # Aiken (for cross-implementation equivalence tests in
            # test/equivalence; pkgs.aiken is in nixos-25.05)
            aiken

            # Build tools
            gnumake
            elan
            cvc5
            proofZ3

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
          ]);

          shellHook = ''
            export CABOL_SECP256K1_INCLUDE="${pkgs.secp256k1.overrideAttrs (_: { configureFlags = [ "--enable-benchmark=no" "--disable-shared" "--enable-static" ]; })}/include"
            export CABOL_SECP256K1_LIB="${pkgs.secp256k1.overrideAttrs (_: { configureFlags = [ "--enable-benchmark=no" "--disable-shared" "--enable-static" ]; })}/lib"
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

        # Browser-engine shell (v0.5.0 Lane C Part 2, src/wasm): the full
        # native toolchain (reused verbatim from devShells.default so the
        # native build is byte-for-byte the same environment) plus the
        # browser compilers. nixpkgs 25.05 ships both
        # ocamlPackages.wasm_of_ocaml-compiler and js_of_ocaml-compiler,
        # zarith_stubs_js (BigInt-backed Zarith for js_of_ocaml), binaryen
        # and nodejs; src/wasm/README.md records which one is the shipped
        # bundle path and why. The src/wasm browser stanzas are enabled
        # only under `dune build --profile=browser` (dune enabled_if on
        # %{profile}; %{env:} would need lang dune 3.15, which breaks
        # the existing tree). Without that profile (default shell) they
        # are disabled and the native build is untouched.
        devShells.wasm = pkgs.mkShell {
          buildInputs = config.devShells.default.buildInputs ++ (with pkgs; [
            ocamlPackages.wasm_of_ocaml-compiler
            (ocamlPackages.js_of_ocaml-compiler or null)
            (ocamlPackages.js_of_ocaml-ppx or null)
            (ocamlPackages.js_of_ocaml or null)
            (ocamlPackages.zarith_stubs_js or null)
            binaryen
            nodejs
            # Standalone-Wasm C crypto toolchain for
            # src/wasm/crypto_wasm/cabol_crypto.wasm (zero JS glue):
            # unwrapped clang --target=wasm32 + wasm-ld -nostdlib is
            # the primary path in build.sh (truly zero imports; the
            # nix cc-wrapper clang injects flags wasm32 rejects, hence
            # *unwrapped*, exported as CABOL_CRYPTO_CLANG below); emcc
            # -sSTANDALONE_WASM=1 with a writable seeded EM_CACHE is
            # the fallback.
            # Sources are the locked
            # nixpkgs derivations below (bls12-381/blst, secp256k1,
            # hacl-star-raw, digestif), so the build needs no network.
            emscripten
            llvmPackages.clang-unwrapped
            llvmPackages.lld
          ]);
          shellHook = config.devShells.default.shellHook + ''
            export CABOL_CRYPTO_BLST_SRC="${pkgs.ocamlPackages.bls12-381.src}"
            export CABOL_CRYPTO_SECP256K1_SRC="${pkgs.secp256k1.src}"
            export CABOL_CRYPTO_HACL_SRC="${pkgs.ocamlPackages.hacl-star-raw.src}"
            export CABOL_CRYPTO_DIGESTIF_SRC="${pkgs.ocamlPackages.digestif.src}"
            export CABOL_CRYPTO_CLANG="${pkgs.llvmPackages.clang-unwrapped}/bin/clang"
            echo "CABOL browser-engine environment (src/wasm)"
            echo "  wasm_of_ocaml: $(command -v wasm_of_ocaml || echo MISSING)"
            echo "  js_of_ocaml:   $(command -v js_of_ocaml || echo MISSING)"
            echo "  node:          $(node --version)"
            echo "Build: dune build --profile=browser -j 1 src/wasm/cabol_browser_worker.bc.js"
            echo "Crypto: bash src/wasm/crypto_wasm/build.sh && node src/wasm/crypto_wasm/test_crypto_wasm.mjs"
          '';
        };

        # The proof adapter is an edition-2024 Rust crate and intentionally
        # stays out of the default OCaml development shell.
        devShells.midnight-proof-adapter = pkgs.mkShell {
          packages = with pkgs; [
            midnightProofRust
            stdenv.cc
            cmake
            pkg-config
          ];

          shellHook = ''
            rustc_version="$(rustc --version | awk '{print $2}')"
            rustc_major="''${rustc_version%%.*}"
            rustc_rest="''${rustc_version#*.}"
            rustc_minor="''${rustc_rest%%.*}"
            if [ "$rustc_major" -lt 1 ] || \
               { [ "$rustc_major" -eq 1 ] && [ "$rustc_minor" -lt 85 ]; }; then
              echo "Rust 1.85 or newer is required for edition 2024 (found $rustc_version)" >&2
              return 1
            fi
            echo "CABOL Midnight proof-adapter Rust environment ($rustc_version)"
          '';
        };
      };
    };
}
