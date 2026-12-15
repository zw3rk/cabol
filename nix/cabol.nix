# The five locked forward compiler executables and their Midnight product
# closure. Usable outside a source checkout.
{ lib, pkgs, ocamlPackages, makeWrapper, bash, python3, midnightTools, midnightRuntime }:
let
  # Bitcoin Core libsecp256k1 0.6.0, static-only: backs the reference
  # evaluator's ECDSA + BIP-340 Schnorr builtins via the thin stubs in
  # src/backend (no dynamic /nix/store dylib reference in the binaries).
  secp256k1Static = pkgs.secp256k1.overrideAttrs (_: {
    configureFlags = [ "--enable-benchmark=no" "--disable-shared" "--enable-static" ];
  });
in
ocamlPackages.buildDunePackage {
  pname = "cabol";
  version = "0.1.0-midnight-product";
  duneVersion = "3";
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [ ../src ../dune-project ../cabol.opam ];
  };
  nativeBuildInputs = [ makeWrapper ocamlPackages.menhir ];
  buildInputs = with ocamlPackages; [
    digestif zarith yojson ppx_deriving ppx_sexp_conv sexplib
    ppx_yojson_conv ppx_yojson_conv_lib
    bls12-381 hacl-star
  ] ++ [ secp256k1Static ];
  # The five public compilers share the same native Midnight runtime and tools.
  # Keep unrelated project tools outside this installed product closure.
  # Build all five locked forward compiler executables with the release
  # profile. Release builds ignore every CABOL_DEBUG_* diagnostic/behaviour
  # knob (see src/common/debug_env.mli), so the installed compilers are pure
  # functions of their inputs. Other project tools have separate workflows
  # and do not belong to the Midnight product closure.
  # ADDENDUM 13(5): the release build uses the release profile, in which
  # the compiler ignores every compiler debug env var (CABOL_DEBUG_* and
  # friends); `dune test` builds keep them. See src/common/debug_env.mli.
  buildPhase = ''
    runHook preBuild
    export CABOL_SECP256K1_INCLUDE="${secp256k1Static}/include"
    export CABOL_SECP256K1_LIB="${secp256k1Static}/lib"
    dune build -j 1 --profile release \
      src/cabol.exe \
      src/pascard/pascard_main.exe \
      src/karda/karda_main.exe \
      src/cardalog/cardalog_main.exe \
      src/adabasic/adabasic_main.exe \
      src/dap/cabol_dap_main.exe
    runHook postBuild
  '';
  doCheck = false; # Controller gates exercise the assembled installed product.
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin"
    install -m755 _build/default/src/cabol.exe "$out/bin/cabol"
    install -m755 _build/default/src/pascard/pascard_main.exe "$out/bin/pascard"
    install -m755 _build/default/src/karda/karda_main.exe "$out/bin/karda"
    install -m755 _build/default/src/cardalog/cardalog_main.exe "$out/bin/cardalog"
    install -m755 _build/default/src/adabasic/adabasic_main.exe "$out/bin/adabasic"
    install -m755 _build/default/src/dap/cabol_dap_main.exe "$out/bin/cabol-dap"
    for frontend in cabol adabasic pascard karda cardalog; do
      wrapProgram "$out/bin/$frontend" \
        --prefix PATH : ${lib.makeBinPath [ python3 bash ]} \
        --set-default CABOL_MIDNIGHT_RUNTIME_RUNNER ${midnightRuntime}/bin/cabol-midnight-runtime \
        --set-default CABOL_MIDNIGHT_INSTALLED_TOOLS ${midnightTools}/share/cabol/midnight/tools.json \
        --set-default CABOL_MIDNIGHT_DEFAULT_PROFILE ${midnightTools}/share/cabol/midnight/profiles/preprod.json
    done
    runHook postInstall
  '';
  meta = {
    description = "CABOL compilers (cabol, pascard, karda, cardalog, adabasic) with the pinned Midnight product runtime";
    license = lib.licenses.asl20;
    mainProgram = "cabol";
    platforms = lib.platforms.unix;
  };
}
